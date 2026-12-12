package com.tifen.review.data

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import com.tifen.review.ui.Latex
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * 合成套题 / 单题 PDF 导出（v9.50 Lane F）：系统 PdfDocument 生成 A4 PDF，
 * 存入应用私有「合成套题」目录。排版分区：标题/元信息 → 试题（题号+题型+
 * 题干+选项）→ 另起一页「参考答案与解析」（答案+解析逐题）。mode 可只出
 * 题目卷（QUESTIONS_ONLY，不含任何答案）或只出答案卷（ANSWERS_ONLY，
 * 答案+解析逐题、不含题干），默认 COMBINED 与旧行为一致。公式经
 * Latex.renderMixed 转 Unicode 可读文本；逐行折行分页，长题干/长解析跨页
 * 不截断；文件名用重命名后的标题（清洗非法字符）+ 时间戳防重名。
 */
object PdfExport {

    /** 导出内容模式：题目卷 / 答案卷 / 题目+答案合订（默认，兼容旧调用）。 */
    enum class Mode { QUESTIONS_ONLY, ANSWERS_ONLY, COMBINED }

    /** 批量套卷导出（考点匹配勾选多题后「生成套卷」）。 */
    fun exportSyntheticSet(
        context: Context,
        title: String,
        questions: List<DoableQuestion>,
        mode: Mode = Mode.COMBINED
    ): Result<File> = exportQuestions(context, title, questions, mode)

    /** 单题导出：与套卷同一生成器，标题带题型与题目 id 由调用方给出。 */
    fun exportSingleQuestion(
        context: Context,
        title: String,
        question: DoableQuestion,
        mode: Mode = Mode.COMBINED
    ): Result<File> = exportQuestions(context, title, listOf(question), mode)

    fun exportQuestions(
        context: Context,
        title: String,
        questions: List<DoableQuestion>,
        mode: Mode = Mode.COMBINED
    ): Result<File> {
        if (questions.isEmpty()) return Result.failure(IllegalArgumentException("没有可导出的题目"))
        return try {
            val dir = DownloadDirs.syntheticDir(context)
            val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.getDefault()).format(Date())
            val safe = title.replace(Regex("[\\\\/:*?\"<>|\\n\\r\\t]"), "_")
                .trim().ifBlank { "合成套题" }.take(60)
            val file = File(dir, "$safe-$stamp.pdf")
            val doc = PdfDocument()
            val paint = Paint().apply { textSize = 13f; isAntiAlias = true }
            val titlePaint = Paint().apply { textSize = 20f; isFakeBoldText = true; isAntiAlias = true }
            val sectionPaint = Paint().apply { textSize = 16f; isFakeBoldText = true; isAntiAlias = true }
            val smallPaint = Paint().apply { textSize = 11f; isAntiAlias = true }
            val pageWidth = 595
            val pageHeight = 842
            val margin = 40f
            var pageNo = 0
            lateinit var page: PdfDocument.Page
            lateinit var canvas: Canvas
            var y = 60f

            fun newPage() {
                if (pageNo > 0) doc.finishPage(page)
                pageNo += 1
                page = doc.startPage(
                    PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNo).create()
                )
                canvas = page.canvas
                y = 56f
                val footer = "第 $pageNo 页"
                canvas.drawText(
                    footer,
                    (pageWidth - smallPaint.measureText(footer)) / 2f,
                    pageHeight - 28f,
                    smallPaint
                )
            }

            // 逐字折行（中文无空格分词；尊重原文换行），逐行绘制、跨页续排。
            fun drawWrapped(text: String, indent: Float, p: Paint, lineHeight: Float) {
                val maxWidth = pageWidth - margin * 2 - indent
                for (paragraph in text.split("\n")) {
                    if (paragraph.isEmpty()) {
                        y += lineHeight
                        continue
                    }
                    var line = StringBuilder()
                    var lineWidth = 0f
                    fun flush() {
                        if (line.isEmpty()) return
                        if (y > pageHeight - 56) newPage()
                        canvas.drawText(line.toString(), margin + indent, y, p)
                        y += lineHeight
                        line = StringBuilder()
                        lineWidth = 0f
                    }
                    for (ch in paragraph) {
                        // 增量累加单字宽度，避免整行反复测量（百题套卷时 O(n²) 卡顿）。
                        val chWidth = p.measureText(ch.toString())
                        if (lineWidth + chWidth > maxWidth && line.isNotEmpty()) {
                            flush()
                            line.append(ch)
                            lineWidth = chWidth
                        } else {
                            line.append(ch)
                            lineWidth += chWidth
                        }
                    }
                    flush()
                }
            }

            newPage()
            drawWrapped(title, 0f, titlePaint, 28f)
            y += 2f
            val modeLabel = when (mode) {
                Mode.QUESTIONS_ONLY -> "题目卷（不含答案）"
                Mode.ANSWERS_ONLY -> "答案卷（答案与解析）"
                Mode.COMBINED -> "合成套题"
            }
            drawWrapped("StudyBot $modeLabel · 共 ${questions.size} 题 · $stamp", 0f, smallPaint, 16f)
            y += 14f

            // 试题部分：只含题干与选项，答案解析在后面分区，避免做题时瞥见答案。
            // ANSWERS_ONLY 跳过整段（答案卷不带题干）。
            if (mode != Mode.ANSWERS_ONLY) questions.forEachIndexed { idx, q ->
                drawWrapped("${idx + 1}. （${q.type}）${Latex.renderMixed(q.stem)}", 0f, paint, 20f)
                // 题图矢量绘制（2026-12-12 修复：PDF 此前无图）
                if (q.figure.isNotBlank()) {
                    val figW = minOf(pageWidth - margin * 2, 420f)
                    val figH = figW / SvgFigureDrawer.aspect(q.figure)
                    if (y + figH > pageHeight - 56) newPage()
                    SvgFigureDrawer.draw(
                        canvas, q.figure,
                        margin + (pageWidth - margin * 2 - figW) / 2f, y, figW, figH)
                    y += figH + 8f
                }
                if (q.figureNote.isNotBlank()) {
                    drawWrapped(q.figureNote, 16f, smallPaint, 16f)
                }
                q.options.forEach { opt ->
                    drawWrapped(Latex.renderMixed(opt), 16f, paint, 20f)
                }
                if (q.source.isNotBlank()) {
                    drawWrapped("来源：${q.source}", 16f, smallPaint, 16f)
                }
                y += 10f
            }

            // 参考答案与解析：合订时另起一页逐题分区；QUESTIONS_ONLY 整段不出
            // （题目卷绝不夹带答案）；ANSWERS_ONLY 紧随标题之后出。
            if (mode != Mode.QUESTIONS_ONLY) {
                if (mode == Mode.COMBINED) newPage()
                drawWrapped("参考答案与解析", 0f, sectionPaint, 24f)
                y += 8f
                questions.forEachIndexed { idx, q ->
                    val answer = q.answer.trim()
                    drawWrapped(
                        "${idx + 1}. 答案：${if (answer.isEmpty()) "见解析" else Latex.renderMixed(answer)}",
                        0f, paint, 20f
                    )
                    val analysis = q.analysis.trim()
                    drawWrapped(
                        "解析：${if (analysis.isEmpty()) "本题暂无解析。" else Latex.renderMixed(analysis)}",
                        16f, paint, 20f
                    )
                    y += 10f
                }
            }
            doc.finishPage(page)
            file.outputStream().use { doc.writeTo(it) }
            doc.close()
            Result.success(file)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    /**
     * 用其他应用打开 / 分享 PDF（FileProvider 授权读）。调用方用
     * startActivity(Intent.createChooser(...)) 弹出系统选择器。
     */
    fun sharePdfIntent(context: Context, file: File): Intent? {
        return try {
            val uri: Uri = FileProvider.getUriForFile(
                context, "com.tifen.review.fileprovider", file
            )
            Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, file.name)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        } catch (e: Exception) {
            null
        }
    }

    /**
     * 本地保存到系统「下载」目录：Android 10+ 走 MediaStore（无需存储权限）；
     * 更低版本无权限写公共目录，退回应用外部 Download 目录并如实返回路径。
     * 成功返回用户可见的保存位置描述，失败返回 null。
     */
    fun saveToDownloads(context: Context, file: File): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, file.name)
                    put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                }
                val uri = context.contentResolver.insert(
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI, values
                ) ?: return null
                val out = context.contentResolver.openOutputStream(uri) ?: return null
                out.use { file.inputStream().use { input -> input.copyTo(it) } }
                "已保存到系统「下载」目录：${file.name}"
            } else {
                val dir = File(
                    context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), ""
                ).apply { mkdirs() }
                val target = File(dir, file.name)
                file.copyTo(target, overwrite = true)
                "已保存到应用下载目录：${target.absolutePath}"
            }
        } catch (e: Exception) {
            null
        }
    }
}

/**
 * 题图 SVG 矢量绘制（PDF 用，2026-12-12 图示缺陷修复）。
 * 支持补图引擎产出的 SVG 子集: line/circle/ellipse/rect/polyline/polygon/
 * path(M L H V C Q Z)/text。未知元素跳过，不中断 PDF 生成。
 */
object SvgFigureDrawer {
    fun aspect(svg: String): Float {
        val m = Regex("""viewBox="([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)"""").find(svg)
            ?: return 360f / 260f
        val w = m.groupValues[3].toFloatOrNull()?.takeIf { it > 0 } ?: return 360f / 260f
        val h = m.groupValues[4].toFloatOrNull()?.takeIf { it > 0 } ?: return 360f / 260f
        return w / h
    }

    private fun parseColor(s: String?): Int? {
        if (s.isNullOrBlank() || s == "none") return null
        return when (s.lowercase()) {
            "black" -> android.graphics.Color.BLACK
            "white" -> android.graphics.Color.WHITE
            "red" -> android.graphics.Color.RED
            "blue" -> android.graphics.Color.BLUE
            "gray", "grey" -> android.graphics.Color.GRAY
            else -> try {
                android.graphics.Color.parseColor(s)
            } catch (e: Exception) {
                android.graphics.Color.BLACK
            }
        }
    }

    fun draw(canvas: Canvas, svg: String, left: Float, top: Float, width: Float, height: Float) {
        val vb = Regex("""viewBox="([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)"""").find(svg)
        val minX = vb?.groupValues?.get(1)?.toFloatOrNull() ?: 0f
        val minY = vb?.groupValues?.get(2)?.toFloatOrNull() ?: 0f
        val vbW = vb?.groupValues?.get(3)?.toFloatOrNull()?.takeIf { it > 0 } ?: 360f
        val vbH = vb?.groupValues?.get(4)?.toFloatOrNull()?.takeIf { it > 0 } ?: 260f
        val scale = minOf(width / vbW, height / vbH)
        canvas.save()
        val bg = Paint().apply { color = android.graphics.Color.WHITE }
        canvas.drawRect(left, top, left + width, top + height, bg)
        canvas.translate(left - minX * scale, top - minY * scale)
        canvas.scale(scale, scale)

        val tagRe = Regex("""<(line|circle|ellipse|rect|polyline|polygon|path|text)\b([^>]*?)(/>|>([^<]*)</\1>)""")
        val attrRe = Regex("""([\w-]+)="([^"]*)"""")
        for (m in tagRe.findAll(svg)) {
            val name = m.groupValues[1]
            val a = attrRe.findAll(m.groupValues[2])
                .associate { it.groupValues[1] to it.groupValues[2] }
            fun num(k: String, d: Float = 0f) = a[k]?.toFloatOrNull() ?: d
            val strokeColor = if (a["stroke"] == "none") null
                else parseColor(a["stroke"]) ?: android.graphics.Color.BLACK
            val fillColor = parseColor(a["fill"])
            fun paint(fill: Boolean): Paint? {
                val c = if (fill) fillColor else strokeColor
                return c?.let {
                    Paint().apply {
                        color = it
                        style = if (fill) Paint.Style.FILL else Paint.Style.STROKE
                        strokeWidth = a["stroke-width"]?.toFloatOrNull() ?: 1.5f
                        isAntiAlias = true
                        strokeCap = Paint.Cap.ROUND
                        strokeJoin = Paint.Join.ROUND
                        a["stroke-dasharray"]?.let { dash ->
                            val parts = dash.split(',', ' ')
                                .mapNotNull { p -> p.toFloatOrNull() }.toFloatArray()
                            if (parts.isNotEmpty()) {
                                pathEffect = android.graphics.DashPathEffect(parts, 0f)
                            }
                        }
                    }
                }
            }
            fun drawPath(path: android.graphics.Path) {
                paint(true)?.let { canvas.drawPath(path, it) }
                paint(false)?.let { canvas.drawPath(path, it) }
            }
            when (name) {
                "line" -> paint(false)?.let {
                    canvas.drawLine(num("x1"), num("y1"), num("x2"), num("y2"), it)
                }
                "circle" -> {
                    paint(true)?.let { canvas.drawCircle(num("cx"), num("cy"), num("r"), it) }
                    paint(false)?.let { canvas.drawCircle(num("cx"), num("cy"), num("r"), it) }
                }
                "ellipse" -> {
                    val rect = android.graphics.RectF(
                        num("cx") - num("rx"), num("cy") - num("ry"),
                        num("cx") + num("rx"), num("cy") + num("ry"))
                    paint(true)?.let { canvas.drawOval(rect, it) }
                    paint(false)?.let { canvas.drawOval(rect, it) }
                }
                "rect" -> {
                    val rect = android.graphics.RectF(
                        num("x"), num("y"), num("x") + num("width"), num("y") + num("height"))
                    paint(true)?.let { canvas.drawRect(rect, it) }
                    paint(false)?.let { canvas.drawRect(rect, it) }
                }
                "polyline", "polygon" -> {
                    val nums = (a["points"] ?: "").split(',', ' ')
                        .mapNotNull { it.toFloatOrNull() }
                    if (nums.size >= 4) {
                        val path = android.graphics.Path()
                        path.moveTo(nums[0], nums[1])
                        var i = 2
                        while (i + 1 < nums.size) {
                            path.lineTo(nums[i], nums[i + 1]); i += 2
                        }
                        if (name == "polygon") path.close()
                        drawPath(path)
                    }
                }
                "path" -> {
                    val tokens = (a["d"] ?: "")
                        .replace(Regex("([MLHVCQZmlhvcqz])"), " $1 ")
                        .split(',', ' ').filter { it.isNotBlank() }
                    val path = android.graphics.Path()
                    var i = 0
                    var curX = 0f; var curY = 0f
                    fun nextNum(): Float =
                        if (i < tokens.size) tokens[i++].toFloatOrNull() ?: 0f else 0f
                    fun hasNum() = i < tokens.size && tokens[i].toFloatOrNull() != null
                    while (i < tokens.size) {
                        when (tokens[i++]) {
                            "M" -> {
                                curX = nextNum(); curY = nextNum(); path.moveTo(curX, curY)
                                while (hasNum()) {
                                    curX = nextNum(); curY = nextNum(); path.lineTo(curX, curY)
                                }
                            }
                            "L" -> while (hasNum()) {
                                curX = nextNum(); curY = nextNum(); path.lineTo(curX, curY)
                            }
                            "H" -> while (hasNum()) {
                                curX = nextNum(); path.lineTo(curX, curY)
                            }
                            "V" -> while (hasNum()) {
                                curY = nextNum(); path.lineTo(curX, curY)
                            }
                            "C" -> while (hasNum()) {
                                val c1x = nextNum(); val c1y = nextNum()
                                val c2x = nextNum(); val c2y = nextNum()
                                curX = nextNum(); curY = nextNum()
                                path.cubicTo(c1x, c1y, c2x, c2y, curX, curY)
                            }
                            "Q" -> while (hasNum()) {
                                val cx = nextNum(); val cy = nextNum()
                                curX = nextNum(); curY = nextNum()
                                path.quadTo(cx, cy, curX, curY)
                            }
                            "Z", "z" -> path.close()
                        }
                    }
                    drawPath(path)
                }
                "text" -> {
                    // SVG 文本实体必须解码再绘制（B&#x27; → B′、pH&lt;4.6 → pH<4.6），
                    // 此前原样 drawText 是合成套题 PDF 顶点乱码的根源。
                    val content = Latex.decodeEntities(m.groupValues[4])
                        .replace(Regex("([A-Za-z])'"), "$1′")
                    if (content.isNotBlank()) {
                        val p = Paint().apply {
                            color = parseColor(a["fill"]) ?: android.graphics.Color.BLACK
                            textSize = a["font-size"]?.toFloatOrNull() ?: 13f
                            isAntiAlias = true
                            textAlign = when (a["text-anchor"]) {
                                "middle" -> Paint.Align.CENTER
                                "end" -> Paint.Align.RIGHT
                                else -> Paint.Align.LEFT
                            }
                        }
                        canvas.drawText(content, num("x"), num("y"), p)
                    }
                }
            }
        }
        canvas.restore()
    }
}
