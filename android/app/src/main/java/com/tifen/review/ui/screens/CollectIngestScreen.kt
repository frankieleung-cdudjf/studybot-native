@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)

package com.tifen.review.ui.screens

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color as AndroidColor
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.Image
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.tifen.review.data.COLLECT_SUBJECTS
import com.tifen.review.data.CollectIngest
import com.tifen.review.data.IngestReport
import com.tifen.review.data.LocalBank
import com.tifen.review.data.LocalQuestion
import com.tifen.review.data.PhotoSolveProtocol
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.ui.CapsuleSearchField
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.GroupedCard
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.SegmentedControl
import com.tifen.review.ui.StatusBanner
import com.tifen.review.ui.UiTokens
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import com.tifen.review.ui.pageSpring
import com.tifen.review.ui.pressable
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
 *
 * 2026-12-15 优化：文件扫描/题库统计/缩略图全部后台；回页自动刷新（浏览器下载后
 * 不用手点）；多选导入；转录进度条+可取消+异常兜底不卡死；删除先确认；
 * 待入库缩略图预览、本机题展开看答案解析；分组卡/胶囊搜索/分段科目苹果风。
 */

/** 待入库文件快照：大小/日期/来源在后台预格式化，组合期不碰磁盘、不建格式化器。 */
private data class PendingInfo(
    val file: File,
    val metaText: String,
    val isPdf: Boolean
)

private fun humanSize(bytes: Long): String = when {
    bytes >= 1024 * 1024 -> String.format(Locale.getDefault(), "%.1f MB", bytes / 1024.0 / 1024.0)
    bytes >= 1024 -> "${bytes / 1024} KB"
    else -> "$bytes B"
}

/** 后台生成小缩略图：PDF 首页 / 图片降采样；失败返回 null（UI 用图标砖兜底）。 */
private fun loadThumbnail(file: File): Bitmap? = try {
    if (file.extension.lowercase() == "pdf") {
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                if (renderer.pageCount <= 0) null else renderer.openPage(0).use { page ->
                    val scale = 320f / maxOf(page.width, page.height).coerceAtLeast(1)
                    val bmp = Bitmap.createBitmap(
                        (page.width * scale).toInt().coerceAtLeast(1),
                        (page.height * scale).toInt().coerceAtLeast(1),
                        Bitmap.Config.ARGB_8888
                    )
                    bmp.eraseColor(AndroidColor.WHITE)
                    page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    bmp
                }
            }
        }
    } else {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.absolutePath, bounds)
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= 320) sample *= 2
        BitmapFactory.decodeFile(
            file.absolutePath,
            BitmapFactory.Options().apply { inSampleSize = sample }
        )
    }
} catch (e: Exception) {
    null
}

@Composable
private fun PendingThumbnail(info: PendingInfo) {
    val thumb by produceState<Bitmap?>(
        initialValue = null, info.file.absolutePath, info.file.lastModified()
    ) {
        value = withContext(Dispatchers.IO) { loadThumbnail(info.file) }
    }
    Box(
        Modifier
            .size(width = 56.dp, height = 72.dp)
            .clip(RoundedCornerShape(10.dp))
            .background(MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.7f)),
        contentAlignment = Alignment.Center
    ) {
        val bmp = thumb
        if (bmp != null) {
            Image(
                bitmap = bmp.asImageBitmap(),
                contentDescription = "${info.file.name} 预览",
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize()
            )
        } else {
            Icon(
                if (info.isPdf) Icons.Filled.Description else Icons.Filled.Image,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.size(26.dp)
            )
        }
    }
}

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

    var pending by remember { mutableStateOf<List<PendingInfo>>(emptyList()) }
    var localCount by remember { mutableStateOf(0) }
    var localExcluded by remember { mutableStateOf(0) }
    var recentLocal by remember { mutableStateOf<List<LocalQuestion>>(emptyList()) }
    var notice by remember { mutableStateOf<String?>(null) }
    var noticeError by remember { mutableStateOf(false) }
    var refreshing by remember { mutableStateOf(false) }
    var importing by remember { mutableStateOf(false) }
    var running by remember { mutableStateOf(false) }
    var cancelRequested by remember { mutableStateOf(false) }
    var progress by remember { mutableStateOf("") }
    var progressFraction by remember { mutableStateOf(0f) }
    var reports by remember { mutableStateOf<List<IngestReport>>(emptyList()) }
    var confirmDeleteFile by remember { mutableStateOf<PendingInfo?>(null) }
    var confirmDeleteLocal by remember { mutableStateOf<LocalQuestion?>(null) }
    var expandedLocalId by remember { mutableStateOf<String?>(null) }

    fun showNotice(text: String, isError: Boolean = false) {
        notice = text
        noticeError = isError
    }

    /** 刷新待入库+本机题库统计：全部 IO 后台，失败保留旧列表并明示。 */
    suspend fun refresh() {
        if (refreshing) return
        refreshing = true
        try {
            val snapshot = withContext(Dispatchers.IO) {
                val dateFmt = SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.getDefault())
                val infos = LocalBank.pendingFiles(context).map { file ->
                    PendingInfo(
                        file = file,
                        metaText = "${if (LocalBank.isInCollectDir(context, file)) "待入库" else "浏览器下载"} · " +
                            "${humanSize(file.length())} · " +
                            dateFmt.format(Date(file.lastModified())),
                        isPdf = file.extension.lowercase() == "pdf"
                    )
                }
                val local = LocalBank.load(context)
                Triple(infos, local, local.count { it.matchExcluded })
            }
            pending = snapshot.first
            recentLocal = snapshot.second.take(20)
            localCount = snapshot.second.size
            localExcluded = snapshot.third
        } catch (e: Exception) {
            showNotice("刷新待入库列表失败：${e.message ?: "未知错误"}", isError = true)
        } finally {
            refreshing = false
        }
    }

    LaunchedEffect(Unit) { refresh() }
    // 从内置浏览器下载回来（或切回 App）自动刷新，不用再手点「刷新」
    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) scope.launch { refresh() }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenMultipleDocuments()
    ) { uris: List<Uri> ->
        if (uris.isEmpty()) return@rememberLauncherForActivityResult
        importing = true
        scope.launch {
            try {
                val results = withContext(Dispatchers.IO) {
                    uris.map { LocalBank.importPending(context, it) }
                }
                val ok = results.count { it.startsWith("已导入") }
                val failures = results.filter { !it.startsWith("已导入") }
                showNotice(
                    buildString {
                        append("导入完成：成功 $ok 个")
                        if (failures.isNotEmpty()) {
                            append("，失败 ${failures.size} 个。")
                            append(failures.first())
                        } else append("，已进待入库列表。")
                    },
                    isError = ok == 0
                )
            } catch (e: Exception) {
                showNotice("导入失败：${e.message ?: "未知错误"}", isError = true)
            } finally {
                importing = false
                refresh()
            }
        }
    }

    fun ingest(files: List<File>) {
        if (running || files.isEmpty()) return
        if (!hasRealKey) {
            showNotice(
                "尚未配置可用的 API Key：转录入库要用你自己的 Key，" +
                    "请先到“我的 → 设置”填写 DeepSeek / 豆包 API Key，再回来一键转录入库。",
                isError = true
            )
            return
        }
        running = true
        cancelRequested = false
        reports = emptyList()
        progressFraction = 0f
        scope.launch {
            val done = mutableListOf<IngestReport>()
            try {
                for ((index, file) in files.withIndex()) {
                    if (cancelRequested) break
                    progress = "正在处理 ${file.name}（第 ${index + 1}/${files.size} 个文件）…"
                    progressFraction = index.toFloat() / files.size
                    done += try {
                        CollectIngest.ingestFile(
                            context, file, currentSubject, provider, apiKey, model,
                            onProgress = { msg -> progress = msg },
                            shouldContinue = { !cancelRequested }
                        )
                    } catch (e: Exception) {
                        // 单文件异常不拖垮整批、更不卡死 running
                        IngestReport(file.name, error = e.message ?: "转录失败（未知错误）")
                    }
                    reports = done.toList()
                    progressFraction = (index + 1).toFloat() / files.size
                }
                val accepted = done.sumOf { it.acceptedCount }
                val skipped = done.sumOf { it.skippedCount }
                val failed = done.count { it.error != null }
                showNotice(
                    when {
                        cancelRequested -> "已取消转录。已完成 ${done.size} 个文件：入库 $accepted 题 / 跳过 $skipped 题。"
                        failed > 0 -> "转录完成：入库 $accepted 题 / 跳过 $skipped 题，$failed 个文件失败（原因见下方结果）。"
                        else -> "转录完成：入库 $accepted 题 / 跳过 $skipped 题，详情见下方结果。"
                    },
                    isError = failed > 0 && accepted == 0
                )
            } finally {
                progress = ""
                running = false
                cancelRequested = false
                refresh()
            }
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
            showNotice("分享失败：${e.message ?: "未知错误"}", isError = true)
        }
    }

    fun previewFile(info: PendingInfo) {
        if (info.isPdf) {
            onNavigate("pdf?path=${Uri.encode(info.file.absolutePath)}")
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                context, "com.tifen.review.fileprovider", info.file
            )
            val mime = when (info.file.extension.lowercase()) {
                "png" -> "image/png"
                "webp" -> "image/webp"
                else -> "image/jpeg"
            }
            context.startActivity(
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, mime)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            )
        } catch (e: Exception) {
            showNotice("打开预览失败：${e.message ?: "没有可打开图片的应用"}", isError = true)
        }
    }

    LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(bottom = UiTokens.detailBottomPadding)) {
        item(key = "header") {
            ScreenTitle(
                "搜集入库",
                "在内置浏览器找到公开试卷下载下来，或从文件导入，一键转录进本机题库，" +
                    "立刻能被考点匹配、习题与套卷 PDF 使用。只收数学/英语/物理/化学/生物。"
            )
            GroupedCard(
                Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
            ) {
                Row(
                    Modifier.fillMaxWidth().padding(UiTokens.cardPadding),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    StatCell("待入库", "${pending.size} 个")
                    StatCell("本机题库", "$localCount 题")
                    StatCell("已排除匹配", "$localExcluded 题")
                    StatCell("转录 Key", if (hasRealKey) provider else "未配置")
                }
            }
            StatusBanner(
                text = notice,
                isError = noticeError,
                onDismiss = { notice = null },
                modifier = Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
            )
        }
        item(key = "step1") {
            SectionTitle("1. 选科目（记住上次）")
            SegmentedControl(
                options = COLLECT_SUBJECTS,
                selectedIndex = COLLECT_SUBJECTS.indexOf(currentSubject).coerceAtLeast(0),
                onSelect = { idx ->
                    val subj = COLLECT_SUBJECTS[idx]
                    subject = subj
                    scope.launch { Store.setCollectSubject(context, subj) }
                },
                modifier = Modifier.padding(horizontal = UiTokens.screenPadding)
            )
        }
        item(key = "step2") {
            SectionTitle("2. 去搜试卷")
            GroupedCard(
                Modifier.padding(horizontal = UiTokens.screenPadding)
            ) {
                Column(Modifier.padding(UiTokens.cardPadding)) {
                    CapsuleSearchField(
                        value = searchQuery,
                        onValueChange = { searchQuery = it },
                        placeholder = "搜索词（预填到内置浏览器，可改）"
                    )
                    Row(
                        Modifier.padding(top = 12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Button(
                            onClick = {
                                val q = searchQuery.trim()
                                    .ifBlank { "2026 高三${currentSubject}模拟卷 PDF" }
                                onNavigate("browser?q=${Uri.encode(q)}")
                            },
                            modifier = Modifier.heightIn(min = 48.dp)
                        ) { Text("去搜试卷") }
                        Spacer(Modifier.width(8.dp))
                        TextButton(
                            onClick = { scope.launch { refresh() } },
                            enabled = !refreshing,
                            modifier = Modifier.heightIn(min = 48.dp)
                        ) {
                            if (refreshing) {
                                CircularProgressIndicator(
                                    Modifier.size(16.dp), strokeWidth = 2.dp
                                )
                                Spacer(Modifier.width(6.dp))
                            }
                            Text(if (refreshing) "刷新中…" else "刷新待入库")
                        }
                    }
                    Text(
                        "在浏览器里点下载后，文件会进“浏览器下载”，回到本页会自动刷新出现在下方。" +
                            "试卷与答案在同一 PDF 里时会自动按题号对照；无答案的题会自做参考答案并标注。",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(top = 8.dp)
                    )
                }
            }
        }
        item(key = "step3-head") {
            SectionTitle("3. 待入库文件（${pending.size} 个）")
            FlowRow(
                Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Button(
                    onClick = {
                        importLauncher.launch(
                            arrayOf("application/pdf", "image/jpeg", "image/png", "image/webp")
                        )
                    },
                    enabled = !importing && !running,
                    modifier = Modifier.heightIn(min = 48.dp)
                ) { Text(if (importing) "导入中…" else "从文件导入（可多选）") }
                Spacer(Modifier.width(8.dp))
                Button(
                    onClick = { ingest(pending.map { it.file }) },
                    enabled = !running && pending.isNotEmpty(),
                    modifier = Modifier.heightIn(min = 48.dp)
                ) { Text("一键转录入库（全部）") }
            }
            if (!hasRealKey) {
                Card(
                    modifier = Modifier.fillMaxWidth()
                        .padding(horizontal = UiTokens.screenPadding, vertical = 8.dp),
                    shape = RoundedCornerShape(UiTokens.groupRadius),
                    colors = glassCardColors(), border = glassCardBorder(),
                    elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
                ) {
                    Column(Modifier.padding(UiTokens.cardPadding)) {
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
                            modifier = Modifier.heightIn(min = 44.dp)
                        ) { Text("去设置填 API Key") }
                    }
                }
            } else {
                Text(
                    "当前服务商：$provider。转录分两遍：逐题转录 → 只给题干独立求解与原答案对照；" +
                        "不一致/印刷错误/转录不清/重复的题跳过并在结果里写明原因。",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
                )
            }
            AnimatedVisibility(
                visible = running,
                enter = expandVertically(pageSpring()) + fadeIn(pageSpring()),
                exit = shrinkVertically(pageSpring()) + fadeOut(pageSpring())
            ) {
                GroupedCard(
                    Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
                ) {
                    Column(Modifier.padding(UiTokens.cardPadding)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            CircularProgressIndicator(Modifier.size(18.dp), strokeWidth = 2.5.dp)
                            Spacer(Modifier.width(10.dp))
                            Text(
                                progress.ifBlank { "正在转录入库…" },
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.weight(1f)
                            )
                            TextButton(
                                onClick = { cancelRequested = true },
                                enabled = !cancelRequested,
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text(if (cancelRequested) "取消中…" else "取消") }
                        }
                        LinearProgressIndicator(
                            progress = { progressFraction.coerceIn(0f, 1f) },
                            modifier = Modifier.fillMaxWidth().padding(top = 10.dp)
                        )
                        Text(
                            "取消会在当前页/当前批结束后生效；已入库的题不会回滚。",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(top = 6.dp)
                        )
                    }
                }
            }
        }
        if (pending.isEmpty()) {
            item(key = "pending-empty") {
                EmptyHint("待入库是空的。点上方“去搜试卷”在浏览器下载 PDF/图片，或点“从文件导入”。")
            }
        }
        items(pending, key = { it.file.absolutePath }, contentType = { "pending" }) { info ->
            Card(
                modifier = Modifier.fillMaxWidth()
                    .padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
                    .animateItem(
                        fadeInSpec = pageSpring(), fadeOutSpec = pageSpring(),
                        placementSpec = pageSpring()
                    ),
                shape = RoundedCornerShape(UiTokens.groupRadius),
                colors = glassCardColors(), border = glassCardBorder(),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Row(Modifier.padding(UiTokens.cardPadding)) {
                    Box(Modifier.pressable { previewFile(info) }) {
                        PendingThumbnail(info)
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text(
                            info.file.name,
                            style = MaterialTheme.typography.titleSmall,
                            maxLines = 2, overflow = TextOverflow.Ellipsis
                        )
                        Text(
                            info.metaText,
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(top = 2.dp)
                        )
                        FlowRow(Modifier.padding(top = 6.dp), horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Button(
                                onClick = { ingest(listOf(info.file)) },
                                enabled = !running,
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text("转录入库") }
                            TextButton(
                                onClick = { previewFile(info) },
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text("预览") }
                            TextButton(
                                onClick = { shareFile(info.file) },
                                enabled = !running,
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text("分享") }
                            TextButton(
                                onClick = { confirmDeleteFile = info },
                                enabled = !running,
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) {
                                Text("删除", color = MaterialTheme.colorScheme.error)
                            }
                        }
                    }
                }
            }
        }
        if (reports.isNotEmpty()) {
            item(key = "reports-head") {
                SectionTitle(
                    "转录结果（入库 ${reports.sumOf { it.acceptedCount }} 题 / " +
                        "跳过 ${reports.sumOf { it.skippedCount }} 题）"
                )
            }
            itemsIndexed(
                reports,
                key = { index, report -> "$index-${report.fileName}" },
                contentType = { _, _ -> "report" }
            ) { _, report ->
                Card(
                    modifier = Modifier.fillMaxWidth()
                        .padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
                        .animateItem(
                            fadeInSpec = pageSpring(), fadeOutSpec = pageSpring(),
                            placementSpec = pageSpring()
                        ),
                    shape = RoundedCornerShape(UiTokens.groupRadius),
                    colors = glassCardColors(), border = glassCardBorder(),
                    elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
                ) {
                    Column(Modifier.padding(UiTokens.cardPadding)) {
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
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier.padding(top = 6.dp)
                            )
                            report.items.forEach { item ->
                                Text(
                                    "${if (item.accepted) "✓ 入库" else "✗ 跳过"} ${item.title}",
                                    style = MaterialTheme.typography.bodySmall,
                                    fontWeight = FontWeight.SemiBold,
                                    color = if (item.accepted) MaterialTheme.colorScheme.tertiary
                                    else MaterialTheme.colorScheme.error,
                                    modifier = Modifier.padding(top = 8.dp)
                                )
                                Text(
                                    item.reason,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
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
        item(key = "local-head") {
            SectionTitle("本机题库（$localCount 题，其中 $localExcluded 题图依赖无图、已排除考点匹配）")
        }
        if (recentLocal.isEmpty()) {
            item(key = "local-empty") {
                EmptyHint("本机题库还是空的，转录入库成功后题目会出现在这里，并能被考点匹配搜到。")
            }
        }
        items(recentLocal, key = { it.id }, contentType = { "local" }) { q ->
            val stemPreview = remember(q.id) {
                q.stem.replace(Regex("\\s+"), " ").take(90) + "…"
            }
            val dateText = remember(q.id) {
                SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
                    .format(Date(q.ingestedAtEpochMs))
            }
            val expanded = expandedLocalId == q.id
            Card(
                modifier = Modifier.fillMaxWidth()
                    .padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)
                    .animateItem(
                        fadeInSpec = pageSpring(), fadeOutSpec = pageSpring(),
                        placementSpec = pageSpring()
                    ),
                shape = RoundedCornerShape(UiTokens.groupRadius),
                colors = glassCardColors(), border = glassCardBorder(),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Column(Modifier.padding(UiTokens.cardPadding)) {
                    Text(
                        "${q.subject} · ${q.type}${if (q.selfMadeAnswer) " · 自做参考答案" else ""}" +
                            if (q.matchExcluded) " · 已排除考点匹配" else "",
                        style = MaterialTheme.typography.labelLarge,
                        color = MaterialTheme.colorScheme.primary
                    )
                    Text(
                        stemPreview,
                        style = MaterialTheme.typography.bodyMedium,
                        modifier = Modifier.padding(top = 4.dp)
                    )
                    Text(
                        "来源：${q.source} · $dateText" +
                            if (q.checkpointTags.isNotEmpty())
                                "\n考点：${q.checkpointTags.joinToString("、")}" else "",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(top = 4.dp)
                    )
                    AnimatedVisibility(
                        visible = expanded,
                        enter = expandVertically(pageSpring()) + fadeIn(pageSpring()),
                        exit = shrinkVertically(pageSpring()) + fadeOut(pageSpring())
                    ) {
                        Column(Modifier.padding(top = 8.dp)) {
                            if (q.options.isNotEmpty()) {
                                Text(
                                    q.options.joinToString("\n"),
                                    style = MaterialTheme.typography.bodyMedium
                                )
                                Spacer(Modifier.height(6.dp))
                            }
                            Text(
                                "答案：${q.answer.ifBlank { "（无）" }}",
                                style = MaterialTheme.typography.bodyMedium,
                                fontWeight = FontWeight.SemiBold
                            )
                            if (q.analysis.isNotBlank()) {
                                Text(
                                    q.analysis,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    modifier = Modifier.padding(top = 4.dp)
                                )
                            }
                            if (q.figureNote.isNotBlank()) {
                                Text(
                                    q.figureNote,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.error,
                                    modifier = Modifier.padding(top = 4.dp)
                                )
                            }
                        }
                    }
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        TextButton(
                            onClick = { expandedLocalId = if (expanded) null else q.id },
                            modifier = Modifier.heightIn(min = 44.dp)
                        ) {
                            Text(if (expanded) "收起预览" else "预览答案解析")
                            Icon(
                                if (expanded) Icons.Filled.ExpandLess
                                else Icons.Filled.ExpandMore,
                                contentDescription = null
                            )
                        }
                        TextButton(
                            onClick = { confirmDeleteLocal = q },
                            modifier = Modifier.heightIn(min = 44.dp)
                        ) {
                            Text("删除这道本机题", color = MaterialTheme.colorScheme.error)
                        }
                    }
                }
            }
        }
    }

    confirmDeleteFile?.let { info ->
        AlertDialog(
            onDismissRequest = { confirmDeleteFile = null },
            title = { Text("删除待入库文件？") },
            text = { Text("「${info.file.name}」将被删除，无法恢复。已入库的题目不受影响。") },
            confirmButton = {
                Button(onClick = {
                    confirmDeleteFile = null
                    scope.launch {
                        val deleted = withContext(Dispatchers.IO) {
                            try { info.file.delete() } catch (e: Exception) { false }
                        }
                        showNotice(
                            if (deleted) "已删除 ${info.file.name}"
                            else "删除失败：${info.file.name}",
                            isError = !deleted
                        )
                        refresh()
                    }
                }) { Text("删除") }
            },
            dismissButton = {
                TextButton(onClick = { confirmDeleteFile = null }) { Text("取消") }
            }
        )
    }
    confirmDeleteLocal?.let { q ->
        AlertDialog(
            onDismissRequest = { confirmDeleteLocal = null },
            title = { Text("删除这道本机题？") },
            text = {
                Text(
                    "删除后它将不再出现在考点匹配、习题与套卷 PDF 中，无法恢复。\n" +
                        q.stem.replace(Regex("\\s+"), " ").take(60) + "…"
                )
            },
            confirmButton = {
                Button(onClick = {
                    confirmDeleteLocal = null
                    scope.launch {
                        try {
                            withContext(Dispatchers.IO) { LocalBank.delete(context, q.id) }
                            Repo.refreshLocalQuestions(context)
                            showNotice("已删除这道本机题。")
                        } catch (e: Exception) {
                            showNotice("删除失败：${e.message ?: "未知错误"}", isError = true)
                        }
                        refresh()
                    }
                }) { Text("删除") }
            },
            dismissButton = {
                TextButton(onClick = { confirmDeleteLocal = null }) { Text("取消") }
            }
        )
    }
}

@Composable
private fun StatCell(label: String, value: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(
            value,
            style = MaterialTheme.typography.titleMedium,
            color = MaterialTheme.colorScheme.onSurface,
            fontWeight = FontWeight.Bold,
            maxLines = 1, overflow = TextOverflow.Ellipsis
        )
        Text(
            label,
            style = MaterialTheme.typography.labelSmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}
