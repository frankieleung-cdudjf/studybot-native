package com.tifen.review.data

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** 合成套题导出：系统 PdfDocument 生成 A4 PDF，存入“合成套题”目录。 */
object PdfExport {
    fun exportSyntheticSet(
        context: Context,
        title: String,
        questions: List<DoableQuestion>
    ): Result<File> {
        return try {
            val dir = DownloadDirs.syntheticDir(context)
            val stamp = SimpleDateFormat("yyyyMMdd-HHmm", Locale.getDefault()).format(Date())
            val safe = title.replace(Regex("[\\\\/:*?\"<>|]"), "_").ifBlank { "合成套题" }
            val file = File(dir, "${safe}-$stamp.pdf")
            val doc = PdfDocument()
            val paint = Paint().apply { textSize = 13f; isAntiAlias = true }
            val titlePaint = Paint().apply { textSize = 20f; isFakeBoldText = true; isAntiAlias = true }
            val smallPaint = Paint().apply { textSize = 11f; isAntiAlias = true }
            val pageWidth = 595
            val pageHeight = 842
            var pageNo = 1
            var page = doc.startPage(PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNo).create())
            var canvas: Canvas = page.canvas
            var y = 60f
            canvas.drawText(title, 40f, y, titlePaint); y += 26f
            canvas.drawText("StudyBot 合成套题 · 共 ${questions.size} 题 · $stamp", 40f, y, smallPaint); y += 30f

            fun newPage() {
                doc.finishPage(page)
                pageNo += 1
                page = doc.startPage(PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNo).create())
                canvas = page.canvas
                y = 50f
            }

            fun drawWrapped(text: String, indent: Float) {
                val maxWidth = pageWidth - 80f - indent
                var line = StringBuilder()
                for (ch in text) {
                    val test = line.toString() + ch
                    if (paint.measureText(test) > maxWidth && line.isNotEmpty()) {
                        if (y > pageHeight - 60) newPage()
                        canvas.drawText(line.toString(), 40f + indent, y, paint)
                        y += 20f
                        line = StringBuilder(ch.toString())
                    } else {
                        line.append(ch)
                    }
                }
                if (line.isNotEmpty()) {
                    if (y > pageHeight - 60) newPage()
                    canvas.drawText(line.toString(), 40f + indent, y, paint)
                    y += 20f
                }
            }

            questions.forEachIndexed { idx, q ->
                if (y > pageHeight - 120) newPage()
                y += 8f
                drawWrapped("${idx + 1}. （${q.type}）${q.stem}", 0f)
                q.options.forEach { opt ->
                    drawWrapped(opt, 16f)
                }
                y += 6f
            }
            // 答案页（另起一页，与试题分离）
            newPage()
            canvas.drawText("参考答案", 40f, y, titlePaint); y += 30f
            questions.forEachIndexed { idx, q ->
                drawWrapped("${idx + 1}. ${q.answer}", 0f)
            }
            doc.finishPage(page)
            file.outputStream().use { doc.writeTo(it) }
            doc.close()
            Result.success(file)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}
