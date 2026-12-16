@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)

package com.tifen.review.ui.screens

import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.tifen.review.data.DoableQuestion
import com.tifen.review.data.StructuredPaper
import com.tifen.review.data.StructuredQuestion
import com.tifen.review.data.DownloadDirs
import com.tifen.review.data.PaperIndex
import com.tifen.review.data.PdfExport
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.data.toDoable
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.LatexText
import com.tifen.review.ui.QuestionCard
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Inbox
import androidx.compose.runtime.produceState
import com.tifen.review.data.LocalBank
import com.tifen.review.ui.CapsuleSearchField
import com.tifen.review.ui.GroupedCard
import com.tifen.review.ui.GroupedRow
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SegmentedControl
import com.tifen.review.ui.UiTokens
import com.tifen.review.ui.SectionTitle
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Serializable
data class SyntheticSet(
    val name: String, val file: String, val count: Int, val createdAt: Long,
    // v9.52 备份跨端字段（旧数据缺省兼容）：题目 id 列表与稳定 id
    val questionIds: List<String> = emptyList(), val id: String = ""
)

private val synthJson = Json { ignoreUnknownKeys = true }

@Composable
fun SearchScreen(onNavigate: (String) -> Unit) {
    var tab by remember { mutableStateOf(0) } // 0 真题搜索 1 真题演练 2 考点匹配
    val context = LocalContext.current
    // 待入库角标：文件计数走后台，不在组合期碰磁盘
    val pendingCount by produceState(initialValue = 0) {
        value = withContext(Dispatchers.IO) {
            try { LocalBank.pendingFiles(context).size } catch (e: Exception) { 0 }
        }
    }
    Column(Modifier.fillMaxSize()) {
        ScreenTitle("搜索")
        SegmentedControl(
            options = listOf("真题搜索", "真题演练", "考点匹配"),
            selectedIndex = tab,
            onSelect = { tab = it },
            modifier = Modifier.padding(horizontal = UiTokens.screenPadding)
        )
        // 搜集入口：分组卡整行可点（苹果风），待入库数一眼可见
        GroupedCard(
            Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 10.dp)
        ) {
            GroupedRow(
                title = "搜集入库",
                subtitle = "自己搜到的公开试卷，下载后一键转录进本机题库",
                icon = Icons.Filled.Inbox,
                trailingText = if (pendingCount > 0) "待入库 $pendingCount" else null,
                showDivider = false,
                onClick = { onNavigate("collect") }
            )
        }
        when (tab) {
            0 -> PaperSearchTab(onNavigate)
            1 -> ExamListTab(onNavigate)
            2 -> MatchingTab()
        }
    }
}

// ---------------- 真题搜索 ----------------
@Composable
private fun PaperSearchTab(onNavigate: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var query by remember { mutableStateOf("") }
    val favPapers by Store.favPapersFlow(context).collectAsState(initial = emptySet())
    var dlState by remember { mutableStateOf<Map<String, String>>(emptyMap()) }
    // 本地生成的题目卷/答案卷 PDF（条目 id -> 文件），生成后供「分享PDF」。
    var generatedPdf by remember { mutableStateOf<Map<String, File>>(emptyMap()) }
    var previewEntry by remember { mutableStateOf<PaperIndex?>(null) }
    val results = remember(query) { Repo.searchPapers(query) }

    // 无直链但有结构化数据：本地生成题目卷/答案卷 PDF，保存到系统下载，
    // 并保留文件供分享；状态文案写回该条目行（试卷行/答案行各自反馈）。
    fun generateLocalPdf(
        entry: PaperIndex,
        structured: StructuredPaper,
        mode: PdfExport.Mode,
        label: String
    ) {
        val base = if (entry.year > 0) "${entry.year}年${entry.province}${entry.subject}"
            else entry.filename.substringBeforeLast(".")
        dlState = dlState + (entry.id to "正在生成$label…")
        scope.launch {
            val questions = structured.questions.map { q ->
                q.toDoable(
                    structured.paper.subject,
                    structured.paper.year,
                    if (entry.examType == "mock") "模拟" else "真题"
                )
            }
            val res = withContext(Dispatchers.IO) {
                PdfExport.exportQuestions(context, "$base$label", questions, mode)
            }
            val pdf = res.getOrNull()
            if (pdf == null) {
                dlState = dlState + (entry.id to
                    "生成${label}失败：${res.exceptionOrNull()?.message ?: "未知错误"}")
                return@launch
            }
            val saved = withContext(Dispatchers.IO) {
                PdfExport.saveToDownloads(context, pdf)
            }
            generatedPdf = generatedPdf + (entry.id to pdf)
            dlState = dlState + (entry.id to if (saved != null) {
                "$label 已生成，$saved，可点「分享PDF」分享"
            } else {
                "$label 已生成：${pdf.name}，保存到系统下载失败，可点「分享PDF」另存"
            })
        }
    }

    fun shareGeneratedPdf(entry: PaperIndex, pdf: File) {
        val intent = PdfExport.sharePdfIntent(context, pdf)
        if (intent == null) {
            dlState = dlState + (entry.id to "分享失败：无法生成分享链接")
            return
        }
        try {
            context.startActivity(
                android.content.Intent.createChooser(intent, "分享 / 用其他应用打开")
            )
        } catch (e: Exception) {
            dlState = dlState + (entry.id to "分享失败：${e.message ?: "未知错误"}")
        }
    }

    // 无结构化、无直链的条目：打开来源页免费下载原卷。
    fun openSourcePage(entry: PaperIndex) {
        if (entry.sourceUrl.startsWith("http")) {
            try {
                context.startActivity(
                    android.content.Intent(
                        android.content.Intent.ACTION_VIEW, Uri.parse(entry.sourceUrl)
                    )
                )
            } catch (e: Exception) {
                dlState = dlState + (entry.id to
                    "没有可打开来源页的应用，可复制链接到浏览器打开：${entry.sourceUrl}")
            }
        } else {
            dlState = dlState + (entry.id to
                "暂无来源页链接" + (if (entry.source.isNotBlank()) "（来源：${entry.source}）" else ""))
        }
    }

    val localPdfButton: @Composable (PaperIndex, StructuredPaper, PdfExport.Mode, String) -> Unit =
        { entry, structured, mode, label ->
            Button(
                onClick = { generateLocalPdf(entry, structured, mode, label) },
                enabled = dlState[entry.id]?.startsWith("正在生成") != true,
                modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
            ) { Text("下载$label") }
        }

    val shareGeneratedButton: @Composable (PaperIndex) -> Unit = { entry ->
        generatedPdf[entry.id]?.takeIf { it.exists() }?.let { pdf ->
            TextButton(
                onClick = { shareGeneratedPdf(entry, pdf) },
                modifier = Modifier.heightIn(min = 44.dp)
            ) { Text("分享PDF") }
        }
    }

    // 预览页（本地整卷 / 在线原卷 / 来源页引导）占满搜索区，返回回到列表（保留搜索词）
    val preview = previewEntry
    if (preview != null) {
        PaperPreviewTab(preview, onBack = { previewEntry = null })
        return
    }

    Column(Modifier.fillMaxSize()) {
        CapsuleSearchField(
            value = query,
            onValueChange = { query = it },
            placeholder = "搜真题：年份 / 省份 / 科目 / 关键词",
            modifier = Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 8.dp)
        )
        Text(
            "命中 ${results.size} 套，按年份倒序",
            style = MaterialTheme.typography.bodySmall,
            modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
        )
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)) {
            if (results.isEmpty()) item { EmptyHint("没有匹配的试卷，换个关键词试试。") }
            items(results, key = { it.id }) { paper ->
                val state0 = dlState[paper.id]
                val file by produceState<File?>(initialValue = null, paper.id, state0) {
                    value = withContext(Dispatchers.IO) {
                        DownloadDirs.downloadedPaper(context, paper)
                    }
                }
                val state = dlState[paper.id]
                val answer = Repo.answerFor(paper)
                val structuredPaper = Repo.previewPaperByEntryId[paper.id]
                val structuredAnswer = answer?.let { Repo.previewPaperByEntryId[it.id] }
                Card(
                    Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
                    colors = glassCardColors(),
                    border = glassCardBorder()
                ) {
                    Column(Modifier.padding(12.dp)) {
                        Text("${paper.year}年 ${paper.province} ${paper.subject}试卷", style = MaterialTheme.typography.titleMedium)
                        Text(
                            "${paper.filename} · ${(paper.size / 1024)} KB · 考试时长 ${paper.duration} 分钟",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        if (paper.url.isBlank() && structuredPaper == null && paper.source.isNotBlank()) {
                            Text(
                                "来源：${paper.source}（${paper.credibility}）",
                                style = MaterialTheme.typography.bodySmall
                            )
                        }
                        if (state?.startsWith("downloading") == true) {
                            LinearProgressIndicator(modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp))
                        }
                        Text(
                            when {
                                state != null -> state
                                file != null -> "已下载"
                                else -> "未下载"
                            },
                            style = MaterialTheme.typography.bodySmall
                        )
                        FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Button(
                                onClick = { previewEntry = paper },
                                modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
                            ) {
                                Text(
                                    when {
                                        structuredPaper != null -> "预览整卷"
                                        paper.url.isNotBlank() -> "在线预览"
                                        else -> "预览说明"
                                    }
                                )
                            }
                            if (paper.url.isNotBlank()) {
                                Button(
                                    onClick = {
                                        val target = File(DownloadDirs.papersDir(context), paper.filename)
                                        scope.launch {
                                            dlState = dlState + (paper.id to "downloading: 0%")
                                            val ok = downloadFile(paper.url, target) { pct ->
                                                dlState = dlState + (paper.id to "downloading: $pct%")
                                            }
                                            dlState = dlState + (paper.id to if (ok) "下载完成" else "下载失败：请检查网络后重试")
                                        }
                                    },
                                    enabled = file == null,
                                    modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
                                ) { Text(if (file != null) "已下载" else "下载") }
                            } else if (structuredPaper == null) {
                                Button(
                                    onClick = { openSourcePage(paper) },
                                    modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
                                ) { Text("打开来源页") }
                            }
                            if (file != null) {
                                Button(
                                    onClick = { file?.let { onNavigate("pdf?path=${Uri.encode(it.absolutePath)}") } },
                                    modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
                                ) { Text("预览") }
                                TextButton(
                                    onClick = {
                                        val f = File(DownloadDirs.papersDir(context), paper.filename)
                                        if (f.delete()) dlState = dlState + (paper.id to "已删除")
                                    },
                                    modifier = Modifier.heightIn(min = 44.dp)
                                ) { Text("删除") }
                            }
                            TextButton(
                                onClick = { scope.launch { Store.toggleFavPaper(context, paper.id) } },
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text(if (favPapers.contains(paper.id)) "已收藏试卷 ★" else "收藏试卷") }
                        }
                        if (structuredPaper != null) {
                            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                localPdfButton(
                                    paper, structuredPaper,
                                    PdfExport.Mode.QUESTIONS_ONLY, "题目卷"
                                )
                                // 答案条目无结构化映射时，答案卷也在试卷行本地生成。
                                if (structuredAnswer == null) {
                                    localPdfButton(
                                        paper, structuredPaper,
                                        PdfExport.Mode.ANSWERS_ONLY, "答案卷"
                                    )
                                }
                                shareGeneratedButton(paper)
                            }
                        }
                        if (answer != null) {
                            val ansFile = DownloadDirs.downloadedPaper(context, answer)
                            val ansState = dlState[answer.id]
                            Column {
                                Text("答案：${answer.filename}", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                TextButton(
                                    onClick = { previewEntry = answer },
                                    modifier = Modifier.heightIn(min = 44.dp)
                                ) {
                                    Text(
                                        when {
                                            structuredAnswer != null -> "预览答案解析"
                                            answer.url.isNotBlank() -> "在线预览答案"
                                            else -> "预览说明"
                                        }
                                    )
                                }
                                if (answer.url.isNotBlank()) {
                                    Button(
                                        onClick = {
                                            val target = File(DownloadDirs.papersDir(context), answer.filename)
                                            scope.launch {
                                                dlState = dlState + (answer.id to "答案下载中…")
                                                val ok = downloadFile(answer.url, target) { }
                                                dlState = dlState + (answer.id to if (ok) "答案下载完成" else "答案下载失败：请检查网络后重试")
                                            }
                                        },
                                        enabled = ansFile == null,
                                        modifier = Modifier.heightIn(min = 44.dp)
                                    ) { Text(if (ansFile != null) "答案已下载" else "下载答案") }
                                } else if (structuredAnswer == null) {
                                    Button(
                                        onClick = { openSourcePage(answer) },
                                        modifier = Modifier.heightIn(min = 44.dp)
                                    ) { Text("打开来源页") }
                                }
                                }
                            }
                            if (structuredAnswer != null) {
                                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    // 试卷条目无结构化映射时，题目卷也在答案行本地生成。
                                    if (structuredPaper == null) {
                                        localPdfButton(
                                            answer, structuredAnswer,
                                            PdfExport.Mode.QUESTIONS_ONLY, "题目卷"
                                        )
                                    }
                                    localPdfButton(
                                        answer, structuredAnswer,
                                        PdfExport.Mode.ANSWERS_ONLY, "答案卷"
                                    )
                                    shareGeneratedButton(answer)
                                }
                            }
                            if (ansState != null) {
                                Text(ansState, style = MaterialTheme.typography.bodySmall)
                            }
                        }
                    }
                }
            }
        }
    }
}

// ---------------- 试卷预览（本地整卷 / 在线原卷 / 来源页引导） ----------------
// 分流：有结构化数据 -> 本地整卷（离线、题目答案分离切换、题图真渲染）；
// 无结构化有直链 -> 在线打开原卷；两者皆无 -> 明确说明 + 来源页引导，
// 不再只显示「该试卷没有在线地址」。
@Composable
private fun PaperPreviewTab(entry: PaperIndex, onBack: () -> Unit) {
    val context = LocalContext.current
    val structured = Repo.previewPaperByEntryId[entry.id]
    var mode by remember(entry.id) { mutableStateOf(if (entry.kind == "answer") 1 else 0) }
    var openMsg by remember(entry.id) { mutableStateOf<String?>(null) }

    fun openOnline(url: String) {
        try {
            context.startActivity(
                android.content.Intent(android.content.Intent.ACTION_VIEW, Uri.parse(url))
            )
        } catch (e: Exception) {
            openMsg = "没有可打开该链接的应用，可复制链接到浏览器打开：$url"
        }
    }

    Column(Modifier.fillMaxSize()) {
        // 返回与长标题分行：此前同行挤压，长标题被压成窄列错位（真机截图）。
        Column(Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 6.dp)) {
            TextButton(
                onClick = onBack,
                modifier = Modifier.heightIn(min = 44.dp),
                contentPadding = PaddingValues(horizontal = 4.dp, vertical = 8.dp)
            ) { Text("← 返回列表") }
            Text(
                entry.filename,
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onBackground,
                modifier = Modifier.fillMaxWidth().padding(top = 2.dp)
            )
        }
        if (structured != null) {
            val meta = structured.paper
            Text(
                "${meta.year}年${meta.province}${meta.subject} · 本地整卷预览（共 ${structured.questions.size} 题" +
                    (if (meta.duration > 0) " · 时长 ${meta.duration} 分钟" else "") +
                    (if (meta.totalScore > 0) " · 满分 ${"%g".format(meta.totalScore)} 分" else "") + "）",
                style = MaterialTheme.typography.bodySmall,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 2.dp)
            )
            structured.answerNote?.takeIf { it.isNotBlank() }?.let { note ->
                Text(
                    note,
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 2.dp)
                )
            }
            FlowRow(Modifier.padding(horizontal = 20.dp, vertical = 6.dp), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf("题目", "答案解析").forEachIndexed { i, label ->
                    Button(
                        onClick = { mode = i },
                        modifier = Modifier.padding(end = 6.dp).heightIn(min = 44.dp)
                    ) { Text(if (mode == i) "● $label" else label) }
                }
                if (entry.url.isNotBlank()) {
                    TextButton(
                        onClick = { openOnline(entry.url) },
                        modifier = Modifier.heightIn(min = 44.dp)
                    ) { Text("在线打开原卷") }
                }
            }
            if (openMsg != null) {
                Text(openMsg ?: "", style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp))
            }
            LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)) {
                items(structured.questions, key = { it.id }) { q ->
                    Card(
                        Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
                        colors = glassCardColors(),
                        border = glassCardBorder()
                    ) {
                        Column(Modifier.padding(12.dp)) {
                            Text(
                                "第 ${q.no} 题 · ${q.type} · ${"%g".format(q.score)} 分" +
                                    if (q.elective) " · 选考（二选一，只计一道）" else "",
                                style = MaterialTheme.typography.labelLarge,
                                color = MaterialTheme.colorScheme.primary
                            )
                            if (mode == 1) {
                                LatexText(
                                    "答案：${q.answer.ifBlank { "见解析" }}",
                                    style = MaterialTheme.typography.bodyLarge
                                )
                                if (q.analysis.isNotBlank()) {
                                    LatexText(q.analysis, style = MaterialTheme.typography.bodyMedium)
                                } else if (q.answer.isBlank()) {
                                    Text("本题暂无参考答案与解析。",
                                        style = MaterialTheme.typography.bodyMedium)
                                }
                                if (q.figure.isNotBlank()) FigureSvgView(q.figure)
                                if (q.figureNote.isNotBlank()) {
                                    LatexText(q.figureNote, style = MaterialTheme.typography.bodySmall
                                        .copy(color = MaterialTheme.colorScheme.onSurfaceVariant))
                                }
                            } else {
                                LatexText(q.stem, style = MaterialTheme.typography.bodyLarge)
                                if (q.figure.isNotBlank()) FigureSvgView(q.figure)
                                if (q.figureNote.isNotBlank()) {
                                    LatexText(q.figureNote, style = MaterialTheme.typography.bodySmall
                                        .copy(color = MaterialTheme.colorScheme.onSurfaceVariant))
                                }
                                q.options.forEach { opt ->
                                    LatexText(opt, style = MaterialTheme.typography.bodyMedium)
                                }
                            }
                        }
                    }
                }
            }
        } else if (entry.url.isNotBlank()) {
            Column(Modifier.padding(16.dp)) {
                Text("这套试卷暂无本地结构化数据，可在线打开原卷 PDF 预览，无需先下载到 App。",
                    style = MaterialTheme.typography.bodyMedium)
                Spacer(Modifier.height(10.dp))
                Button(
                    onClick = { openOnline(entry.url) },
                    modifier = Modifier.heightIn(min = 48.dp)
                ) { Text("在线预览原卷") }
                Text("将在浏览器或 PDF 应用中打开；也可以返回列表点「下载」存到本地后预览。",
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.padding(top = 8.dp))
                if (openMsg != null) {
                    Text(openMsg ?: "", style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp))
                }
            }
        } else {
            Column(Modifier.padding(16.dp)) {
                Text("这套试卷暂时无法在 App 内预览",
                    style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.height(8.dp))
                Text(
                    "原因：它还没有拆成题级结构化数据（无法本地整卷预览），也没有可直达的在线 PDF 地址（无法在线打开原卷）。这不是网络问题，换网络或重试都不会出现预览。",
                    style = MaterialTheme.typography.bodyMedium
                )
                if (entry.source.isNotBlank()) {
                    Text("来源：${entry.source}（${entry.credibility}）",
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp))
                }
                if (entry.note.isNotBlank()) {
                    LatexText(entry.note, style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp))
                }
                if (entry.sourceUrl.startsWith("http")) {
                    Spacer(Modifier.height(10.dp))
                    Button(
                        onClick = { openOnline(entry.sourceUrl) },
                        modifier = Modifier.heightIn(min = 48.dp)
                    ) { Text("打开来源页（免费下载原卷）") }
                    Text("来源页在浏览器打开；下载到的文件可在系统文件管理中查看。",
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp))
                } else if (entry.sourceUrl.isNotBlank()) {
                    Text("来源说明：${entry.sourceUrl}",
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp))
                }
                Text(
                    "也可以先用同科目其他可预览的试卷，或在「考点匹配」里按考点练同类题；这套卷结构化入库后会自动变成可本地预览。",
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.padding(top = 8.dp)
                )
                if (openMsg != null) {
                    Text(openMsg ?: "", style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp))
                }
            }
        }
    }
}

// ---------------- 真题演练 ----------------
@Composable
private fun ExamListTab(onNavigate: (String) -> Unit) {
    val papers = remember { Repo.structuredIndex.papers.sortedByDescending { it.year } }
    // 真题结构化目标 211 套（口径见 shared-data/papers-structured/PENDING.md：5 科数英物化生）；
    // papers-index 非模拟卷试卷条目比目标多 1 套（2024 浙江 1 月化学，目标内计 6 月卷），
    // 故未结构化数按目标口径动态计算，不直接用索引条目数相减。
    val unstructuredCount = (211 - papers.size).coerceAtLeast(0)
    LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)) {
        item {
            SectionTitle("已结构化真题（${Repo.structuredIndex.totalQuestions} 题 / ${papers.size} 套，可演练）")
            Text(
                "其余 $unstructuredCount 套（目标 211 套中尚未结构化）仅有 PDF，未结构化成题级数据，暂不能进演练与考点匹配。",
                style = MaterialTheme.typography.bodySmall,
                modifier = Modifier.padding(horizontal = 16.dp)
            )
        }
        if (papers.isEmpty()) item { EmptyHint("结构化真题未加载，请检查 assets/papers-structured/。") }
        items(papers, key = { it.id }) { p ->
            Card(
                Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
                colors = glassCardColors(),
                border = glassCardBorder()
            ) {
                Column(Modifier.padding(12.dp)) {
                    Text("${p.year}年 ${p.province} ${p.subject}", style = MaterialTheme.typography.titleMedium)
                    Text("${p.count} 题 · ${p.duration} 分钟 · 满分 ${"%g".format(p.totalScore)} · 客观 ${p.objective} / 主观 ${p.subjective}", style = MaterialTheme.typography.bodySmall)
                    if (p.answerNote.isNotBlank()) LatexText(p.answerNote, style = MaterialTheme.typography.bodySmall)
                    Spacer(Modifier.height(6.dp))
                    Button(onClick = { onNavigate("exam/${p.id}") }, modifier = Modifier.heightIn(min = 44.dp)) { Text("开始演练") }
                }
            }
        }
    }
}

@Composable
fun ExamScreen(paperId: String) {
    val paper = remember(paperId) { Repo.structuredPapers[paperId] }
    if (paper == null) {
        EmptyHint("未找到该套试卷（$paperId），请返回重选。")
        return
    }
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val totalSeconds = paper.paper.duration * 60
    var remaining by remember(paperId) { mutableStateOf(totalSeconds) }
    var started by remember(paperId) { mutableStateOf(false) }
    var submitted by remember(paperId) { mutableStateOf(false) }
    val answers = remember(paperId) { mutableStateMapOf<String, String>() }
    val showAnswer = remember(paperId) { mutableStateMapOf<String, Boolean>() }

    LaunchedEffect(started, submitted) {
        if (!started || submitted) return@LaunchedEffect
        while (remaining > 0 && !submitted) {
            delay(1000)
            remaining -= 1
        }
        if (remaining <= 0) submitted = true
    }

    val objective = paper.questions.filter { it.options.isNotEmpty() }
    val correctCount = if (submitted) objective.count { q ->
        answers[q.id]?.trim()?.uppercase()?.firstOrNull() == q.answer.trim().uppercase().firstOrNull()
    } else 0
    // 演练计分：选考题（二选一）只计一道（取较高分），总分按 paper.totalScore 计。
    // 安卓此前只计正确题数、不算分，无 160 分越顶问题；此处补齐与 iOS 一致的选考感知计分。
    fun objectiveEarned(q: StructuredQuestion): Double =
        if (answers[q.id]?.trim()?.uppercase()?.firstOrNull() == q.answer.trim().uppercase().firstOrNull()) q.score else 0.0
    val objectiveScore = if (submitted) {
        objective.filter { !it.elective }.sumOf { objectiveEarned(it) } +
            (objective.filter { it.elective }.maxOfOrNull { objectiveEarned(it) } ?: 0.0)
    } else 0.0
    val hasElective = paper.questions.any { it.elective }
    fun submitExam() { if (!submitted) submitted = true }
    // v10 交卷落盘：手动/超时任一路径 submitted 变 true 后只记一次
    var drillRecorded by remember(paperId) { mutableStateOf(false) }
    LaunchedEffect(submitted) {
        if (submitted && !drillRecorded) {
            drillRecorded = true
            Store.recordDrill(context, paperId, objectiveScore.toInt(), paper.paper.totalScore.toInt())
        }
    }

    Column(Modifier.fillMaxSize()) {
        // 演练顶栏（真机修复）：标题/剩余时间与交卷按钮同行排布，按钮为
        // 正常胶囊尺寸（heightIn 而非固定高，大字体下随内容长高并把下方
        // 题目列表整体下推，永不悬浮遮挡题卡首行）。此前固定 48dp 高 +
        // 大字体使按钮绘制溢出布局槽，压住第一张题卡。
        val mm = remaining / 60
        val ss = remaining % 60
        Row(
            Modifier.fillMaxWidth()
                .padding(start = UiTokens.screenPadding, end = UiTokens.screenPadding, top = 14.dp, bottom = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(Modifier.weight(1f).padding(end = 12.dp)) {
                Text(
                    "${paper.paper.year}年 ${paper.paper.province} ${paper.paper.subject} · 演练",
                    style = MaterialTheme.typography.titleLarge,
                    color = MaterialTheme.colorScheme.onBackground
                )
                Text(
                    if (!started) "考试时长 ${paper.paper.duration} 分钟，点开始后倒计时"
                    else if (submitted) "已交卷"
                    else "剩余时间 %02d:%02d".format(mm, ss),
                    style = MaterialTheme.typography.bodyMedium,
                    color = if (started && !submitted) MaterialTheme.colorScheme.primary
                    else MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 2.dp)
                )
            }
            if (!started) {
                Button(
                    onClick = { started = true },
                    modifier = Modifier.heightIn(min = 48.dp),
                    contentPadding = PaddingValues(horizontal = 18.dp, vertical = 10.dp)
                ) { Text("开始计时演练", maxLines = 1) }
            } else if (!submitted) {
                Button(
                    onClick = { submitExam() },
                    modifier = Modifier.heightIn(min = 48.dp),
                    contentPadding = PaddingValues(horizontal = 22.dp, vertical = 10.dp)
                ) { Text("交卷", maxLines = 1) }
            }
        }
        if (submitted) {
            Text(
                "客观题 $correctCount / ${objective.size} 正确，客观得分 ${"%g".format(objectiveScore)} / ${"%g".format(paper.paper.totalScore)} 分（主观题请对照答案自评）",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onBackground,
                modifier = Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 4.dp)
            )
        }
        if (hasElective) {
            Text(
                "选考题（二选一）：只计其中一道（取较高分），满分按 ${"%g".format(paper.paper.totalScore)} 分计。",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 2.dp)
            )
        }
        Spacer(Modifier.height(6.dp))
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.detailBottomPadding)) {
            if (!started) {
                item { EmptyHint("点“开始计时演练”后按当年官方考试时长倒计时，粉笔式作答：选择题点选，填空/大题键入。") }
            } else {
                items(paper.questions, key = { it.id }) { q ->
                    Card(
                        Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 6.dp),
                        colors = glassCardColors(),
                    border = glassCardBorder()
                    ) {
                        Column(Modifier.padding(14.dp)) {
                            Text("${q.no}. （${q.type} · ${q.score} 分${if (q.elective) " · 选考" else ""}）", style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.primary)
                            LatexText(q.stem, style = MaterialTheme.typography.bodyLarge)
                            if (q.figure.isNotBlank()) {
                                FigureSvgView(q.figure)
                            }
                            if (q.figureNote.isNotBlank()) {
                                LatexText(q.figureNote, style = MaterialTheme.typography.bodySmall
                                    .copy(color = MaterialTheme.colorScheme.onSurfaceVariant))
                            }
                            if (q.options.isNotEmpty()) {
                                q.options.forEach { opt ->
                                    val letter = opt.trim().firstOrNull()?.toString() ?: ""
                                    // 单选语义用小圆钮（此前大方框勾选），整行可点，
                                    // 选中行胶囊底色，行距/内边距统一苹果风。
                                    Row(
                                        Modifier.fillMaxWidth()
                                            .heightIn(min = 48.dp)
                                            .clip(RoundedCornerShape(14.dp))
                                            .background(
                                                if (answers[q.id] == letter)
                                                    MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.65f)
                                                else androidx.compose.ui.graphics.Color.Transparent
                                            )
                                            .selectable(
                                                selected = answers[q.id] == letter,
                                                enabled = !submitted,
                                                onClick = { answers[q.id] = letter },
                                                role = Role.RadioButton
                                            )
                                            .padding(horizontal = 6.dp, vertical = 6.dp),
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        RadioButton(selected = answers[q.id] == letter, onClick = null)
                                        Spacer(Modifier.width(6.dp))
                                        LatexText(opt, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
                                    }
                                }
                            } else {
                                OutlinedTextField(
                                    value = answers[q.id] ?: "",
                                    onValueChange = { if (!submitted) answers[q.id] = it },
                                    label = { Text("在此作答（主观题）") },
                                    enabled = !submitted,
                                    modifier = Modifier.fillMaxWidth()
                                )
                            }
                            if (submitted && q.options.isNotEmpty()) {
                                val ok = answers[q.id]?.trim()?.uppercase()?.firstOrNull() == q.answer.trim().uppercase().firstOrNull()
                                LatexText(if (ok) "✓ 正确" else "✗ 错误，正确答案：${q.answer}", style = MaterialTheme.typography.bodyMedium)
                            }
                            if (submitted) TextButton(
                                onClick = { showAnswer[q.id] = !(showAnswer[q.id] ?: false) },
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text(if (showAnswer[q.id] == true) "收起答案" else "查看答案") }
                            if (submitted && showAnswer[q.id] == true) {
                                LatexText("答案：${q.answer}\n${q.analysis}", style = MaterialTheme.typography.bodyMedium)
                            }
                        }
                    }
                }
            }
            }
    }
}

// ---------------- 考点匹配 ----------------
// v9.50 Lane F 交互：结果逐题卡片直接预览（题干/选项/查看解析）；每题可单题
// 下载 PDF；勾选多题后出现「生成套卷」按钮（可重命名，归入我的→合成套题）；
// 生成后可打开 / 分享到其他应用 / 保存到系统下载目录。
@Composable
private fun MatchingTab() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<DoableQuestion>>(emptyList()) }
    var searched by remember { mutableStateOf(false) }
    val selected = remember { mutableStateMapOf<String, Boolean>() }
    var setName by remember { mutableStateOf("") }
    var exportMsg by remember { mutableStateOf<String?>(null) }
    var lastPdf by remember { mutableStateOf<File?>(null) }
    val favs by Store.favFlow(context).collectAsState(initial = emptySet())
    val refCounts by Store.refCountsFlow(context).collectAsState(initial = emptyMap())
    val selectedCount = results.count { selected[it.id] == true }
    var subjectFilter by remember { mutableStateOf("全部") }
    var typeFilter by remember { mutableStateOf("全部题型") }
    var sourceFilter by remember { mutableStateOf("全部来源") }
    var sortMode by remember { mutableStateOf("相关度") }
    var history by remember { mutableStateOf<List<String>>(emptyList()) }
    var visibleCount by remember { mutableStateOf(100) } // 分页加载：总数真实全量
    val displayResults = results.filter { (typeFilter == "全部题型" || it.type.contains(typeFilter)) && (sourceFilter == "全部来源" || it.sourceKind == sourceFilter) }
        .let { r -> when (sortMode) { "年份新→旧" -> r.sortedByDescending { it.year }; "分值高→低" -> r.sortedByDescending { it.score }; else -> r } }
    fun runSearch() {
        results = Repo.matchQuestions(query, subjectFilter); searched = true; selected.clear(); lastPdf = null; exportMsg = null; visibleCount = 100
        if (query.isNotBlank()) history = (listOf(query) + history.filter { it != query }).take(8)
    }

    // 生成 PDF 并登记到「我的 → 合成套题」，成功后保留文件供打开/分享/保存。
    fun registerPdf(name: String, questions: List<DoableQuestion>, single: Boolean) {
        scope.launch {
            val res = if (single) {
                PdfExport.exportSingleQuestion(context, name, questions.first())
            } else {
                PdfExport.exportSyntheticSet(context, name, questions)
            }
            if (res.isSuccess) {
                val file = res.getOrNull()
                val prev: List<SyntheticSet> = try {
                    synthJson.decodeFromString<List<SyntheticSet>>(Store.readSynthetic(context))
                } catch (e: Exception) {
                    emptyList()
                }
                val updated = prev + SyntheticSet(
                    name, file?.absolutePath ?: "", questions.size, System.currentTimeMillis(),
                    questionIds = questions.map { it.id }, id = java.util.UUID.randomUUID().toString()
                )
                Store.saveSynthetic(context, synthJson.encodeToString(updated))
                // 引用计数（v9.52）：单题与套卷共用此成功分支，被引用每题 +1；失败分支不计。
                Store.recordQuestionReferences(context, questions.map { it.id })
                lastPdf = file
                exportMsg = "已生成 PDF：${file?.name}（${questions.size} 题），归入“我的 → 合成套题”。"
            } else {
                lastPdf = null
                exportMsg = "生成失败：${res.exceptionOrNull()?.message ?: "未知错误"}"
            }
        }
    }

    Column(Modifier.fillMaxSize()) {
        CapsuleSearchField(
            value = query,
            onValueChange = { query = it },
            placeholder = "考点关键词，如 异面直线夹角 / 椭圆动点 / 弦长",
            modifier = Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 8.dp)
        )
        // 筛选 chip 全部换行排布（FlowRow）：此前 LazyRow 右侧 chip 被
        // 视口裁成一半（化学/解答），大字体下更严重；换行后全部完整可见。
        FlowRow(
            Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 3.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf("全部", "数学", "英语", "物理", "化学", "生物").forEach { subj ->
                FilterChip(selected = subjectFilter == subj, onClick = { subjectFilter = subj; if (searched) runSearch() }, label = { Text(subj, maxLines = 1) }, modifier = Modifier.heightIn(min = 40.dp))
            }
        }
        FlowRow(
            Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 3.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            listOf("全部题型", "单选", "多选", "填空", "解答").forEach { t ->
                FilterChip(selected = typeFilter == t, onClick = { typeFilter = t }, label = { Text(t, maxLines = 1) }, modifier = Modifier.heightIn(min = 40.dp))
            }
            listOf("全部来源", "真题", "模拟", "题库", "本机入库").forEach { t ->
                FilterChip(selected = sourceFilter == t, onClick = { sourceFilter = t }, label = { Text(t, maxLines = 1) }, modifier = Modifier.heightIn(min = 40.dp))
            }
            listOf("相关度", "年份新→旧", "分值高→低").forEach { t ->
                FilterChip(selected = sortMode == t, onClick = { sortMode = t }, label = { Text(t, maxLines = 1) }, modifier = Modifier.heightIn(min = 40.dp))
            }
        }
        FlowRow(
            Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 3.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            (listOf("外接球", "导数", "数列", "电磁感应", "原电池", "遗传") + history).forEach { hot ->
                FilterChip(selected = false, onClick = { query = hot; runSearch() }, label = { Text(hot, maxLines = 1) }, modifier = Modifier.heightIn(min = 40.dp))
            }
        }
        FlowRow(
            Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 6.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Button(onClick = { runSearch() }, modifier = Modifier.heightIn(min = 48.dp), contentPadding = PaddingValues(horizontal = 22.dp, vertical = 10.dp)) { Text("匹配出题", maxLines = 1) }
            TextButton(onClick = { val pool = displayResults.shuffled(); selected.clear(); pool.take(10).forEach { selected[it.id] = true } }, modifier = Modifier.heightIn(min = 48.dp)) { Text("随机抽10题") }
        }
        if (searched && results.isNotEmpty()) {
            Row(
                Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "共匹配 ${displayResults.size} 题，已选篮子 $selectedCount 题；点开卡片即可预览题干/选项并立即看解析",
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.weight(1f)
                )
                TextButton(
                    onClick = {
                        // v10 全选只选当前筛选结果
                        if (displayResults.isNotEmpty() && displayResults.all { selected[it.id] == true }) {
                            displayResults.forEach { selected[it.id] = false }
                        } else {
                            displayResults.forEach { selected[it.id] = true }
                        }
                    },
                    modifier = Modifier.heightIn(min = 44.dp)
                ) { Text(if (displayResults.isNotEmpty() && displayResults.all { selected[it.id] == true }) "取消全选" else "全选") }
            }
            if (selectedCount > 0) {
                // 批量选择后才出现重命名 + 「生成套卷」按钮（规格 13:55）。
                Column(
                    Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 4.dp)
                ) {
                    OutlinedTextField(
                        value = setName,
                        onValueChange = { setName = it },
                        label = { Text("套卷名称（可重命名）") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                    Button(
                        onClick = {
                            val chosen = results.filter { selected[it.id] == true }
                            if (chosen.isEmpty()) {
                                exportMsg = "请先勾选要合成的题目。"
                                return@Button
                            }
                            registerPdf(setName.ifBlank { "考点匹配套题" }, chosen, single = false)
                        },
                        modifier = Modifier.heightIn(min = 48.dp).padding(top = 8.dp)
                    ) { Text("生成套卷（$selectedCount 题）", maxLines = 1) }
                }
            } else {
                Text(
                    "勾选多道题后，这里会出现「生成套卷」按钮；单题可点卡片下方「单题 PDF」直接下载。",
                    style = MaterialTheme.typography.bodySmall,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
                )
            }
            if (exportMsg != null) {
                Text(
                    exportMsg ?: "",
                    style = MaterialTheme.typography.bodyMedium,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
                )
            }
            val pdf = lastPdf
            if (pdf != null && pdf.exists()) {
                FlowRow(
                    Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding, vertical = 4.dp),
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Button(
                        onClick = {
                            DownloadDirs.viewPdfIntent(context, pdf)?.let {
                                try {
                                    context.startActivity(it)
                                } catch (e: Exception) {
                                    exportMsg = "没有可打开 PDF 的应用，可先分享或保存到下载目录。"
                                }
                            }
                        },
                        modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
                    ) { Text("打开 PDF") }
                    Button(
                        onClick = {
                            PdfExport.sharePdfIntent(context, pdf)?.let { intent ->
                                try {
                                    context.startActivity(
                                        android.content.Intent.createChooser(intent, "分享 / 用其他应用打开")
                                    )
                                } catch (e: Exception) {
                                    exportMsg = "分享失败：${e.message ?: "未知错误"}"
                                }
                            }
                        },
                        modifier = Modifier.heightIn(min = 44.dp).padding(end = 6.dp)
                    ) { Text("分享/其他应用") }
                    TextButton(
                        onClick = {
                            exportMsg = PdfExport.saveToDownloads(context, pdf)
                                ?: "保存到下载目录失败，可用「分享/其他应用」另存。"
                        },
                        modifier = Modifier.heightIn(min = 44.dp)
                    ) { Text("保存到下载") }
                }
            }
        }
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)) {
            if (searched && results.isEmpty()) item { EmptyHint("没有强相关题，已尝试同义词与兜底推荐仍无命中，换个关键词试试。") }
            if (searched) item { SectionTitle("匹配结果（共 ${displayResults.size} 题，已显示 ${minOf(visibleCount, displayResults.size)} 题）") }
            items(displayResults.take(visibleCount), key = { it.id }) { q ->
                // 勾选框进卡头、单题 PDF 行进卡尾（此前勾选框在卡外、PDF 行
                // 与卡分离漂浮、卡顶文字被切，见真机截图）。
                QuestionCard(
                    q = q,
                    isFav = favs.contains(q.id),
                    onToggleFav = { scope.launch { Store.toggleFav(context, q.id) } },
                    onWrong = { wrong -> scope.launch { Store.addWrong(context, wrong.id) } },
                    selectionChecked = selected[q.id] == true,
                    onSelectionChange = { selected[q.id] = it },
                    footer = {
                        Row(
                            Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            TextButton(
                                onClick = { registerPdf("单题-${q.type}-${q.id}", listOf(q), single = true) },
                                modifier = Modifier.heightIn(min = 44.dp),
                                contentPadding = PaddingValues(horizontal = 8.dp, vertical = 8.dp)
                            ) { Text("单题 PDF 下载", maxLines = 1) }
                            Spacer(Modifier.weight(1f))
                            val refN = refCounts[q.id] ?: 0
                            Text(
                                if (refN > 0) "已引用 $refN 次" else "未引用",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                maxLines = 1
                            )
                        }
                    }
                )
            }
            if (visibleCount < displayResults.size) item {
                TextButton(onClick = { visibleCount += 100 }, modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)) {
                    Text("加载更多（还剩 ${displayResults.size - visibleCount} 题）")
                }
            }
            }
    }
}
