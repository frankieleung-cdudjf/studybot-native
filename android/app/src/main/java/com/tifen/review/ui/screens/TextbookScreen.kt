@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)

package com.tifen.review.ui.screens

import android.content.Context
import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.UiTokens
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * 教材：书架（SAF 导入 PDF/Word，异常捕获友好提示不崩溃）+ PDF 阅读器（PdfRenderer）。
 * Word（.doc/.docx）不做原生渲染：导入后提示用系统应用打开，避免假装能读。
 */
@Composable
fun TextbookScreen(onNavigate: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var books by remember { mutableStateOf(listBooks(context)) }
    var notice by remember { mutableStateOf<String?>(null) }

    val importLauncher = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri: Uri? ->
        if (uri == null) return@rememberLauncherForActivityResult
        scope.launch {
            val result = importBook(context, uri)
            notice = result
            books = listBooks(context)
        }
    }

    Column(Modifier.fillMaxSize()) {
        ScreenTitle("教材 · 书架")
        Row(Modifier.padding(horizontal = 16.dp)) {
            Button(
                onClick = { importLauncher.launch(arrayOf("application/pdf", "application/msword", "application/vnd.openxmlformats-officedocument.wordprocessingml.document")) },
                modifier = Modifier.heightIn(min = 48.dp)
            ) { Text("导入 PDF / Word") }
        }
        if (notice != null) {
            Text(notice ?: "", style = MaterialTheme.typography.bodyMedium, modifier = Modifier.padding(16.dp, 8.dp, 16.dp, 0.dp))
        }
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)) {
            item { SectionTitle("已导入（${books.size} 本，存在应用私有目录）") }
            if (books.isEmpty()) item { EmptyHint("书架还是空的，点上方“导入 PDF / Word”从文件里选一本。") }
            items(books, key = { it.absolutePath }) { file ->
                Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp)) {
                    Text(file.name, style = MaterialTheme.typography.titleSmall)
                    Text("${file.length() / 1024} KB", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        if (file.name.endsWith(".pdf", ignoreCase = true)) {
                            Button(
                                onClick = { onNavigate("pdf?path=${Uri.encode(file.absolutePath)}") },
                                modifier = Modifier.heightIn(min = 44.dp).padding(end = 8.dp)
                            ) { Text("阅读") }
                        } else {
                            Button(
                                onClick = {
                                    val intent = android.content.Intent(android.content.Intent.ACTION_VIEW).apply {
                                        val uri = androidx.core.content.FileProvider.getUriForFile(
                                            context, "com.tifen.review.fileprovider", file
                                        )
                                        setDataAndType(uri, "application/vnd.openxmlformats-officedocument.wordprocessingml.document")
                                        addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                    try {
                                        context.startActivity(intent)
                                    } catch (e: Exception) {
                                        notice = "没有能打开 Word 的应用，请先安装 WPS 或 Office。"
                                    }
                                },
                                modifier = Modifier.heightIn(min = 44.dp).padding(end = 8.dp)
                            ) { Text("用系统应用打开") }
                        }
                        Button(
                            onClick = { if (file.delete()) books = listBooks(context) },
                            modifier = Modifier.heightIn(min = 44.dp)
                        ) { Text("删除") }
                    }
                }
            }
        }
    }
}

private fun booksDir(context: Context): File = File(context.getExternalFilesDir(null), "books").apply { mkdirs() }

private fun listBooks(context: Context): List<File> =
    booksDir(context).listFiles()?.sortedByDescending { it.lastModified() } ?: emptyList()

private suspend fun importBook(context: Context, uri: Uri): String {
    return withContext(Dispatchers.IO) {
        try {
            val name = queryDisplayName(context, uri) ?: "未命名教材"
            val ext = when {
                name.endsWith(".pdf", ignoreCase = true) -> ".pdf"
                name.endsWith(".docx", ignoreCase = true) -> ".docx"
                name.endsWith(".doc", ignoreCase = true) -> ".doc"
                else -> ""
            }
            val safe = name.replace(Regex("[\\\\/:*?\"<>|]"), "_").ifBlank { "教材$ext" }
            // 异常防护：文件过大（>100MB）直接友好提示，不复制、不崩溃。
            val size = queryFileSize(context, uri)
            if (size != null && size > 100L * 1024 * 1024) {
                return@withContext "文件过大（约 ${size / 1024 / 1024}MB），超过 100MB 上限，请换一个较小的文件重试。"
            }
            val target = File(booksDir(context), safe)
            context.contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: return@withContext "导入失败：无法读取该文件。"
            "已导入：$safe"
        } catch (e: Exception) {
            "导入失败：${e.message ?: "未知错误"}，文件未损坏的话请换一个文件再试。"
        }
    }
}

private fun queryFileSize(context: Context, uri: Uri): Long? {
    return try {
        context.contentResolver.query(uri, arrayOf(android.provider.OpenableColumns.SIZE), null, null, null)?.use { c ->
            if (c.moveToFirst()) c.getLong(0) else null
        }
    } catch (e: Exception) {
        null
    }
}

private fun queryDisplayName(context: Context, uri: Uri): String? {
    return try {
        context.contentResolver.query(uri, arrayOf(android.provider.OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) c.getString(0) else null
        }
    } catch (e: Exception) {
        null
    }
}

// ---------------- PDF 阅读器（PdfRenderer，缩放只在阅读器内允许） ----------------
@Composable
fun PdfViewerScreen(path: String) {
    val context = LocalContext.current
    var pageCount by remember { mutableStateOf(0) }
    var pageIndex by remember { mutableStateOf(0) }
    var bitmap by remember { mutableStateOf<Bitmap?>(null) }
    var error by remember { mutableStateOf<String?>(null) }
    val file = remember(path) { File(path) }
    val scope = rememberCoroutineScope()

    suspend fun renderPage(index: Int) {
        val result: Pair<Int, Bitmap?> = withContext(Dispatchers.IO) {
            try {
                ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                    PdfRenderer(pfd).use { renderer ->
                        val count = renderer.pageCount
                        if (index in 0 until count) {
                            renderer.openPage(index).use { page ->
                                val bmp = Bitmap.createBitmap(page.width * 2, page.height * 2, Bitmap.Config.ARGB_8888)
                                page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                count to bmp
                            }
                        } else {
                            count to null
                        }
                    }
                }
            } catch (e: Exception) {
                error = "PDF 打开失败：${e.message ?: "文件损坏或格式不支持"}"
                0 to null
            }
        }
        pageCount = result.first
        if (result.second != null) bitmap = result.second
    }

    androidx.compose.runtime.LaunchedEffect(file) { renderPage(0) }

    Column(Modifier.fillMaxSize()) {
        Text(file.name, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onBackground, modifier = Modifier.fillMaxWidth().padding(16.dp, 12.dp, 16.dp, 4.dp))
        if (error != null) {
            EmptyHint(error ?: "")
        } else {
            FlowRow(Modifier.fillMaxWidth().padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Button(
                onClick = { if (pageIndex > 0) { pageIndex -= 1; scope.launch { renderPage(pageIndex) } } },
                enabled = pageIndex > 0,
                modifier = Modifier.heightIn(min = 44.dp)
            ) { Text("上一页") }
            Text("第 ${pageIndex + 1} / $pageCount 页", modifier = Modifier.padding(horizontal = 12.dp))
            Button(
                onClick = { if (pageIndex < pageCount - 1) { pageIndex += 1; scope.launch { renderPage(pageIndex) } } },
                enabled = pageIndex < pageCount - 1,
                modifier = Modifier.heightIn(min = 44.dp)
            ) { Text("下一页") }
        }
        Text("阅读器内可双指缩放查看（系统图片缩放）；退出阅读器后恢复默认（全局禁缩放）。", style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp))
        val bmp = bitmap
        if (bmp != null) {
            Image(
                bitmap = bmp.asImageBitmap(),
                contentDescription = "PDF 第 ${pageIndex + 1} 页",
                modifier = Modifier.fillMaxSize().padding(8.dp)
            )
        } else {
            Text("正在渲染…", modifier = Modifier.padding(16.dp))
        }
        }
    }
}
