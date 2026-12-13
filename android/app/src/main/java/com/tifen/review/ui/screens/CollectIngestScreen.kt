package com.tifen.review.ui.screens

import android.content.Intent
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.items as lazyItems
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import com.tifen.review.data.COLLECT_SUBJECTS
import com.tifen.review.data.CollectIngest
import com.tifen.review.data.IngestReport
import com.tifen.review.data.LocalBank
import com.tifen.review.data.PhotoSolveProtocol
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * 搜集入库（方案 A，入口在搜索页）：选科目 → 内置浏览器预填搜索词找公开试卷 →
 * 下载进浏览器下载目录 / 文件选择器导入待入库 → 一键转录入库（用自己的 API Key
 * 两遍复核）→ 结果逐题明示入库/跳过原因。入库题进考点匹配、习题池与套卷 PDF；
 * 图依赖无随题图的题排除匹配并明示。只收数学/英语/物理/化学/生物。
 */
@Composable
fun CollectIngestScreen(onNavigate: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val savedSubject by Store.collectSubjectFlow(context).collectAsState(initial = "数学")
    var subject by remember { mutableStateOf<String?>(null) }
    val currentSubject = subject ?: savedSubject
    var searchQuery by remember(currentSubject) {
        mutableStateOf("2026 高三${currentSubject}模拟卷 PDF")
    }
    val apiKey by Store.apiKeyFlow(context).collectAsState(initial = "")
    val provider by Store.apiProviderFlow(context).collectAsState(initial = "DeepSeek")
    val model by Store.apiModelFlow(context).collectAsState(initial = "")
    val hasRealKey = apiKey.isNotBlank() && apiKey != PhotoSolveProtocol.MOCK_SENTINEL_KEY

    var pending by remember { mutableStateOf<List<File>>(emptyList()) }
    var localCount by remember { mutableStateOf(0) }
    var localExcluded by remember { mutableStateOf(0) }
    var recentLocal by remember { mutableStateOf(Repo.localQuestions.take(20)) }
    var notice by remember { mutableStateOf<String?>(null) }
    var running by remember { mutableStateOf(false) }
    var progress by remember { mutableStateOf("") }
    var reports by remember { mutableStateOf<List<IngestReport>>(emptyList()) }

    fun refresh() {
        pending = LocalBank.pendingFiles(context)
        val local = LocalBank.load(context)
        localCount = local.size
        localExcluded = local.count { it.matchExcluded }
        recentLocal = local.take(20)
    }
    LaunchedEffect(Unit) { refresh() }

    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri: Uri? ->
        if (uri == null) return@rememberLauncherForActivityResult
        scope.launch {
            notice = withContext(Dispatchers.IO) { LocalBank.importPending(context, uri) }
            refresh()
        }
    }

    fun ingest(files: List<File>) {
        if (running || files.isEmpty()) return
        if (!hasRealKey) {
            notice = "尚未配置可用的 API Key：转录入库要用你自己的 Key，" +
                "请先到“我的 → 设置”填写 DeepSeek / 豆包 API Key，再回来一键转录入库。"
            return
        }
        running = true
        reports = emptyList()
        scope.launch {
            val done = mutableListOf<IngestReport>()
            for (file in files) {
                progress = "正在处理 ${file.name}…"
                done += CollectIngest.ingestFile(
                    context, file, currentSubject, provider, apiKey, model
                ) { msg -> progress = msg }
                reports = done.toList()
            }
            progress = ""
            running = false
            refresh()
        }
    }

    fun shareFile(file: File) {
        try {
            val uri = FileProvider.getUriForFile(
                context, "com.tifen.review.fileprovider", file
            )
            val mime = when (file.extension.lowercase()) {
                "pdf" -> "application/pdf"
                "png" -> "image/png"
                "webp" -> "image/webp"
                else -> "image/jpeg"
            }
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mime
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, file.name)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            context.startActivity(Intent.createChooser(intent, "分享 / 导出待入库文件"))
        } catch (e: Exception) {
            notice = "分享失败：${e.message ?: "未知错误"}"
        }
    }

    LazyColumn(Modifier.fillMaxSize()) {
        item {
            ScreenTitle(
                "搜集入库",
                "在内置浏览器找到公开试卷下载下来，或从文件导入，一键转录进本机题库，" +
                    "立刻能被考点匹配、习题与套卷 PDF 使用。只收数学/英语/物理/化学/生物。"
            )
        }
        item { SectionTitle("1. 选科目（记住上次）") }
        item {
            LazyRow(Modifier.padding(horizontal = 16.dp)) {
                lazyItems(COLLECT_SUBJECTS) { subj ->
                    FilterChip(
                        selected = currentSubject == subj,
                        onClick = {
                            subject = subj
                            scope.launch { Store.setCollectSubject(context, subj) }
                        },
                        label = { Text(subj) },
                        modifier = Modifier.padding(end = 8.dp).height(44.dp)
                    )
                }
            }
        }
        item { SectionTitle("2. 去搜试卷") }
        item {
            Column(Modifier.padding(horizontal = 16.dp)) {
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    label = { Text("搜索词（可改，预填到内置浏览器）") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                Row(Modifier.padding(top = 8.dp)) {
                    Button(
                        onClick = {
                            onNavigate("browser?q=${Uri.encode(searchQuery.trim())}")
                        },
                        modifier = Modifier.height(48.dp).padding(end = 8.dp)
                    ) { Text("去搜试卷") }
                    TextButton(
                        onClick = { refresh() },
                        modifier = Modifier.height(48.dp)
                    ) { Text("刷新待入库列表") }
                }
                Text(
                    "在浏览器里点下载后，文件会进“浏览器下载”，回到本页点刷新即可在下方看到。" +
                        "试卷与答案在同一 PDF 里时会自动按题号对照；无答案的题会自做参考答案并标注。",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 6.dp)
                )
            }
        }
        item { SectionTitle("3. 待入库文件（${pending.size} 个）") }
        item {
            Row(Modifier.padding(horizontal = 16.dp)) {
                Button(
                    onClick = {
                        importLauncher.launch(
                            arrayOf("application/pdf", "image/jpeg", "image/png", "image/webp")
                        )
                    },
                    modifier = Modifier.height(48.dp).padding(end = 8.dp)
                ) { Text("从文件导入") }
                Button(
                    onClick = { ingest(pending) },
                    enabled = !running && pending.isNotEmpty(),
                    modifier = Modifier.height(48.dp)
                ) { Text("一键转录入库（全部）") }
            }
            if (!hasRealKey) {
                Card(
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp),
                    colors = glassCardColors(), border = glassCardBorder(),
                    elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Text(
                            "转录入库需要先填你自己的 API Key",
                            style = MaterialTheme.typography.titleSmall
                        )
                        Text(
                            "搜集与下载不用 Key；转录、独立求解复核与打标会调用你在设置里填的 " +
                                "DeepSeek / 豆包 Key（费用走你自己的账户）。没填 Key 时不会假装能免费转录。",
                            style = MaterialTheme.typography.bodySmall,
                            modifier = Modifier.padding(vertical = 6.dp)
                        )
                        Button(
                            onClick = { onNavigate("settings") },
                            modifier = Modifier.height(44.dp)
                        ) { Text("去设置填 API Key") }
                    }
                }
            } else {
                Text(
                    "当前服务商：$provider。转录分两遍：逐题转录 → 只给题干独立求解与原答案对照；" +
                        "不一致/印刷错误/转录不清/重复的题跳过并在结果里写明原因。",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
                )
            }
            if (running) {
                LinearProgressIndicator(
                    Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp)
                )
                Text(
                    progress.ifBlank { "正在转录入库…" },
                    style = MaterialTheme.typography.bodyMedium,
                    modifier = Modifier.padding(horizontal = 16.dp)
                )
            }
            if (notice != null) {
                Text(
                    notice ?: "",
                    style = MaterialTheme.typography.bodyMedium,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp)
                )
            }
        }
        if (pending.isEmpty()) {
            item {
                EmptyHint("待入库是空的。点上方“去搜试卷”在浏览器下载 PDF/图片，或点“从文件导入”。")
            }
        }
        items(pending, key = { it.absolutePath }) { file ->
            Card(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp),
                colors = glassCardColors(), border = glassCardBorder(),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Column(Modifier.padding(16.dp)) {
                    Text(file.name, style = MaterialTheme.typography.titleSmall)
                    Text(
                        "${if (LocalBank.isInCollectDir(context, file)) "待入库" else "浏览器下载"} · " +
                            "${file.length() / 1024} KB · " +
                            SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.getDefault())
                                .format(Date(file.lastModified())),
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Row(Modifier.padding(top = 6.dp)) {
                        Button(
                            onClick = { ingest(listOf(file)) },
                            enabled = !running,
                            modifier = Modifier.height(44.dp).padding(end = 6.dp)
                        ) { Text("转录入库") }
                        TextButton(
                            onClick = { shareFile(file) },
                            modifier = Modifier.height(44.dp)
                        ) { Text("分享导出") }
                        TextButton(
                            onClick = {
                                if (file.delete()) {
                                    notice = "已删除 ${file.name}"
                                    refresh()
                                } else {
                                    notice = "删除失败：${file.name}"
                                }
                            },
                            enabled = !running,
                            modifier = Modifier.height(44.dp)
                        ) { Text("删除") }
                    }
                }
            }
        }
        if (reports.isNotEmpty()) {
            item { SectionTitle("转录结果") }
            itemsIndexed(reports, key = { index, report -> "$index-${report.fileName}" }) { _, report ->
                Card(
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp),
                    colors = glassCardColors(), border = glassCardBorder(),
                    elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Text(report.fileName, style = MaterialTheme.typography.titleSmall)
                        if (report.error != null) {
                            Text(
                                "失败：${report.error}",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.error,
                                modifier = Modifier.padding(top = 6.dp)
                            )
                        } else {
                            Text(
                                "入库成功 ${report.acceptedCount} 题 / 跳过 ${report.skippedCount} 题",
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.padding(top = 6.dp)
                            )
                            report.items.forEach { item ->
                                Text(
                                    "${if (item.accepted) "✓ 入库" else "✗ 跳过"} ${item.title}\n${item.reason}",
                                    style = MaterialTheme.typography.bodySmall,
                                    modifier = Modifier.padding(top = 8.dp)
                                )
                            }
                            if (report.items.isEmpty()) {
                                Text(
                                    "没有转录出任何题目，未入库。",
                                    style = MaterialTheme.typography.bodySmall,
                                    modifier = Modifier.padding(top = 6.dp)
                                )
                            }
                        }
                    }
                }
            }
        }
        item {
            SectionTitle("本机题库（$localCount 题，其中 $localExcluded 题图依赖无图、已排除考点匹配）")
        }
        if (recentLocal.isEmpty()) {
            item { EmptyHint("本机题库还是空的，转录入库成功后题目会出现在这里，并能被考点匹配搜到。") }
        }
        items(recentLocal, key = { it.id }) { q ->
            Card(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp),
                colors = glassCardColors(), border = glassCardBorder(),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Column(Modifier.padding(16.dp)) {
                    Text(
                        "${q.subject} · ${q.type}${if (q.selfMadeAnswer) " · 自做参考答案" else ""}" +
                            if (q.matchExcluded) " · 已排除考点匹配" else "",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Text(
                        q.stem.replace(Regex("\\s+"), " ").take(90) + "…",
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.padding(top = 4.dp)
                    )
                    Text(
                        "来源：${q.source} · " +
                            SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
                                .format(Date(q.ingestedAtEpochMs)) +
                            if (q.checkpointTags.isNotEmpty())
                                "\n考点：${q.checkpointTags.joinToString("、")}" else "",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(top = 4.dp)
                    )
                    TextButton(
                        onClick = {
                            scope.launch {
                                withContext(Dispatchers.IO) { LocalBank.delete(context, q.id) }
                                Repo.refreshLocalQuestions(context)
                                refresh()
                            }
                        },
                        modifier = Modifier.height(44.dp)
                    ) { Text("删除这道本机题") }
                }
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}
