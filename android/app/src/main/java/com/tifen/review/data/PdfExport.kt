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
 * 题干+选项）→ 另起一页「参考答案与解析」（答案+解析逐题）。公式经
 * Latex.renderMixed 转 Unicode 可读文本；逐行折行分页，长题干/长解析跨页
 * 不截断；文件名用重命名后的标题（清洗非法字符）+ 时间戳防重名。
 */
object PdfExport {

    /** 批量套卷导出（考点匹配勾选多题后「生成套卷」）。 */
    fun exportSyntheticSet(
        context: Context,
        title: String,
        questions: List<DoableQuestion>
    ): Result<File> = exportQuestions(context, title, questions)

    /** 单题导出：与套卷同一生成器，标题带题型与题目 id 由调用方给出。 */
    fun exportSingleQuestion(
        context: Context,
        title: String,
        question: DoableQuestion
    ): Result<File> = exportQuestions(context, title, listOf(question))

    fun exportQuestions(
        context: Context,
        title: String,
        questions: List<DoableQuestion>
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
            drawWrapped("StudyBot 合成套题 · 共 ${questions.size} 题 · $stamp", 0f, smallPaint, 16f)
            y += 14f

            // 试题部分：只含题干与选项，答案解析在后面分区，避免做题时瞥见答案。
            questions.forEachIndexed { idx, q ->
                drawWrapped("${idx + 1}. （${q.type}）${Latex.renderMixed(q.stem)}", 0f, paint, 20f)
                q.options.forEach { opt ->
                    drawWrapped(Latex.renderMixed(opt), 16f, paint, 20f)
                }
                if (q.source.isNotBlank()) {
                    drawWrapped("来源：${q.source}", 16f, smallPaint, 16f)
                }
                y += 10f
            }

            // 参考答案与解析：另起一页逐题分区。
            newPage()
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
