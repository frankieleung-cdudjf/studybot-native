package com.tifen.review.ui.screens

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.tifen.review.data.DownloadDirs
import com.tifen.review.data.PdfExport
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.QuestionCard
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import com.tifen.review.ui.SectionTitle
import java.io.File
import kotlinx.coroutines.launch
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

/**
 * 我的：收藏集 / 错题集 / 试卷收藏（只存索引 id）/ 合成套题 / 下载管理
 * （题库 / 真题 / 浏览器三个分组）/ 设置入口（独立页，与我的页彻底隔离）。
 */
@Composable
fun ProfileScreen(onNavigate: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val favs by Store.favFlow(context).collectAsState(initial = emptySet())
    val wrongs by Store.wrongFlow(context).collectAsState(initial = emptySet())
    val favPapers by Store.favPapersFlow(context).collectAsState(initial = emptySet())
    val syntheticRaw by Store.syntheticFlow(context).collectAsState(initial = "[]")
    val synthetic: List<SyntheticSet> = remember(syntheticRaw) {
        try { Json.decodeFromString<List<SyntheticSet>>(syntheticRaw) } catch (e: Exception) { emptyList() }
    }
    var section by remember { mutableStateOf("收藏") }
    var syntheticMsg by remember { mutableStateOf<String?>(null) }

    val allQuestions = remember { Repo.allDoable() }
    val favQuestions = allQuestions.filter { favs.contains(it.id) }
    val wrongQuestions = allQuestions.filter { wrongs.contains(it.id) }
    val favPaperItems = Repo.papers.filter { favPapers.contains(it.id) }

    Column(Modifier.fillMaxSize()) {
        Text("我的", style = MaterialTheme.typography.titleLarge, modifier = Modifier.padding(16.dp, 12.dp, 16.dp, 4.dp))
        Row(Modifier.padding(horizontal = 12.dp)) {
            listOf("收藏", "错题", "试卷收藏", "合成套题", "下载管理").forEach { s ->
                Button(
                    onClick = { section = s },
                    modifier = Modifier.padding(end = 4.dp).height(44.dp)
                ) { Text(s) }
            }
        }
        Button(
            onClick = { onNavigate("settings") },
            modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp).height(48.dp)
        ) { Text("设置（独立页）") }

        LazyColumn(Modifier.weight(1f)) {
            when (section) {
                "收藏" -> {
                    item { SectionTitle("收藏集（${favQuestions.size} 题）") }
                    if (favQuestions.isEmpty()) item { EmptyHint("还没有收藏。做题时点题目右上角的书签即可收藏。") }
                    items(favQuestions, key = { it.id }) { q ->
                        QuestionCard(
                            q = q, isFav = true,
                            onToggleFav = { scope.launch { Store.toggleFav(context, q.id) } },
                            onWrong = { scope.launch { Store.addWrong(context, q.id) } }
                        )
                    }
                }
                "错题" -> {
                    item { SectionTitle("错题集（${wrongQuestions.size} 题）") }
                    if (wrongQuestions.isEmpty()) item { EmptyHint("还没有错题。判错的题会自动进错题集。") }
                    items(wrongQuestions, key = { it.id }) { q ->
                        QuestionCard(
                            q = q, isFav = favs.contains(q.id),
                            onToggleFav = { scope.launch { Store.toggleFav(context, q.id) } },
                            onWrong = { scope.launch { Store.addWrong(context, q.id) } }
                        )
                    }
                }
                "试卷收藏" -> {
                    item { SectionTitle("试卷收藏（${favPaperItems.size} 套）") }
                    if (favPaperItems.isEmpty()) item { EmptyHint("还没有收藏的试卷。在搜索页点“收藏试卷”即可。") }
                    items(favPaperItems, key = { it.id }) { p ->
                        Card(
                            Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 5.dp),
                            colors = glassCardColors(),
                            border = glassCardBorder()
                        ) {
                            Column(Modifier.padding(12.dp)) {
                                Text("${p.year}年 ${p.province} ${p.subject}试卷", style = MaterialTheme.typography.titleMedium)
                                Text(p.filename, style = MaterialTheme.typography.bodySmall)
                                TextButton(
                                    onClick = { scope.launch { Store.toggleFavPaper(context, p.id) } },
                                    modifier = Modifier.height(44.dp)
                                ) { Text("取消收藏") }
                            }
                        }
                    }
                }
                "合成套题" -> {
                    item { SectionTitle("合成套题（${synthetic.size} 套）") }
                    if (synthetic.isEmpty()) item { EmptyHint("还没有合成套题。在搜索 → 考点匹配里勾选题后点“生成套卷”，或点单题 PDF 下载。") }
                    if (syntheticMsg != null) item {
                        Text(
                            syntheticMsg ?: "",
                            style = MaterialTheme.typography.bodyMedium,
                            modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
                        )
                    }
                    items(synthetic) { s ->
                        val f = File(s.file)
                        Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp)) {
                            Text(s.name, style = MaterialTheme.typography.titleSmall)
                            Text("${s.count} 题 · ${if (f.exists()) "${f.length() / 1024} KB" else "文件已删除"}", style = MaterialTheme.typography.bodySmall)
                            Row {
                                Button(
                                    onClick = { if (f.exists()) onNavigate("pdf?path=${android.net.Uri.encode(f.absolutePath)}") },
                                    enabled = f.exists(),
                                    modifier = Modifier.height(44.dp).padding(end = 8.dp)
                                ) { Text("打开 PDF") }
                                TextButton(
                                    onClick = {
                                        if (f.exists()) {
                                            PdfExport.sharePdfIntent(context, f)?.let { intent ->
                                                try {
                                                    context.startActivity(
                                                        android.content.Intent.createChooser(
                                                            intent, "分享 / 用其他应用打开"
                                                        )
                                                    )
                                                } catch (e: Exception) {
                                                    syntheticMsg = "分享失败：${e.message ?: "未知错误"}"
                                                }
                                            }
                                        }
                                    },
                                    enabled = f.exists(),
                                    modifier = Modifier.height(44.dp)
                                ) { Text("分享/其他应用") }
                                TextButton(
                                    onClick = {
                                        if (f.exists()) {
                                            syntheticMsg = PdfExport.saveToDownloads(context, f)
                                                ?: "保存到下载目录失败，可用「分享/其他应用」另存。"
                                        }
                                    },
                                    enabled = f.exists(),
                                    modifier = Modifier.height(44.dp)
                                ) { Text("保存到下载") }
                                TextButton(
                                    onClick = {
                                        if (f.delete()) {
                                            scope.launch {
                                                val prev: List<SyntheticSet> = try {
                                                    Json.decodeFromString<List<SyntheticSet>>(Store.readSynthetic(context))
                                                } catch (e: Exception) {
                                                    emptyList()
                                                }
                                                Store.saveSynthetic(
                                                    context,
                                                    Json.encodeToString(prev.filter { it.file != s.file })
                                                )
                                            }
                                        }
                                    },
                                    modifier = Modifier.height(44.dp)
                                ) { Text("删除") }
                            }
                        }
                    }
                }
                "下载管理" -> {
                    item {
                        SectionTitle("下载管理")
                        DownloadGroup(context, "题库", DownloadDirs.bankDir(context))
                        DownloadGroup(context, "真题试卷", DownloadDirs.papersDir(context))
                        DownloadGroup(context, "浏览器下载", DownloadDirs.browserDir(context))
                    }
                }
            }
            item { Spacer(Modifier.height(24.dp)) }
        }
    }
}

@Composable
private fun DownloadGroup(context: android.content.Context, title: String, dir: File) {
    var files by remember(dir) { mutableStateOf(dir.listFiles()?.sortedByDescending { it.lastModified() } ?: emptyList()) }
    Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp)) {
        Text("$title（${files.size} 个文件）", style = MaterialTheme.typography.titleSmall)
        if (files.isEmpty()) {
            Text("空", style = MaterialTheme.typography.bodySmall)
        }
        files.forEach { f ->
            Row(Modifier.fillMaxWidth().padding(vertical = 2.dp)) {
                Text("${f.name} · ${f.length() / 1024} KB", style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
                TextButton(
                    onClick = { if (f.delete()) files = dir.listFiles()?.sortedByDescending { it.lastModified() } ?: emptyList() },
                    modifier = Modifier.height(40.dp)
                ) { Text("删除") }
            }
        }
    }
}

// ---------------- 设置（独立页，与“我的”彻底隔离） ----------------
@Composable
fun SettingsScreen() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val engine by Store.engineFlow(context).collectAsState(initial = "bing")
    val savedKey by Store.apiKeyFlow(context).collectAsState(initial = "")
    var apiKey by remember { mutableStateOf("") }
    var apiKeyLoaded by remember { mutableStateOf(false) }
    if (!apiKeyLoaded && savedKey.isNotEmpty()) {
        apiKey = savedKey
        apiKeyLoaded = true
    }
    val savedProvider by Store.apiProviderFlow(context).collectAsState(initial = "DeepSeek")
    val savedModel by Store.apiModelFlow(context).collectAsState(initial = "")
    var apiModel by remember { mutableStateOf("") }
    var apiModelLoaded by remember { mutableStateOf(false) }
    if (!apiModelLoaded && savedModel.isNotEmpty()) {
        apiModel = savedModel
        apiModelLoaded = true
    }
    var saved by remember { mutableStateOf(false) }
    // 版本号运行时读已安装包信息（versionName），不写死，避免发版后关于页过期。
    val appVersion = remember {
        try {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(context.packageName, 0).versionName ?: "未知"
        } catch (e: Exception) {
            "未知"
        }
    }

    LazyColumn(Modifier.fillMaxSize()) {
        item {
            Column(Modifier.padding(16.dp)) {
                Text("设置", style = MaterialTheme.typography.titleLarge)
                Spacer(Modifier.height(16.dp))
                Text("默认搜索引擎", style = MaterialTheme.typography.titleMedium)
                Row {
                    Button(
                        onClick = { scope.launch { Store.setEngine(context, "bing") } },
                        modifier = Modifier.height(44.dp).padding(end = 8.dp)
                    ) { Text(if (engine == "bing") "必应 ✓" else "必应") }
                    Button(
                        onClick = { scope.launch { Store.setEngine(context, "baidu") } },
                        modifier = Modifier.height(44.dp)
                    ) { Text(if (engine == "baidu") "百度 ✓" else "百度") }
                }
                Spacer(Modifier.height(16.dp))
                Text("拍照解题 API Key（可选，存在本机，不上传）", style = MaterialTheme.typography.titleMedium)
                Text("填入自己的 DeepSeek / 豆包 API Key 后，拍照/相册解题会真正调用在线接口，按高考答题卡标准给出完整解析；不填则解题页会明确提示来这里填写。DeepSeek 用 deepseek-chat（纯文字，靠本机 OCR 识别题干）；豆包默认用视觉模型直接看图。", style = MaterialTheme.typography.bodySmall)
                Spacer(Modifier.height(8.dp))
                Text("服务商", style = MaterialTheme.typography.titleSmall)
                Row {
                    Button(
                        onClick = { scope.launch { Store.setApiProvider(context, "DeepSeek") } },
                        modifier = Modifier.height(44.dp).padding(end = 8.dp)
                    ) { Text(if (savedProvider == "DeepSeek") "DeepSeek ✓" else "DeepSeek") }
                    Button(
                        onClick = { scope.launch { Store.setApiProvider(context, "豆包") } },
                        modifier = Modifier.height(44.dp)
                    ) { Text(if (savedProvider == "豆包") "豆包 ✓" else "豆包") }
                }
                OutlinedTextField(
                    value = apiKey,
                    onValueChange = { apiKey = it; saved = false },
                    label = { Text("API Key（本机保存）") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth().padding(vertical = 8.dp)
                )
                OutlinedTextField(
                    value = apiModel,
                    onValueChange = { apiModel = it; saved = false },
                    label = {
                        Text(
                            "模型 / 接入点（可空，默认 " +
                                com.tifen.review.data.PhotoSolveProtocol.defaultModel(savedProvider) + ")"
                        )
                    },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth().padding(bottom = 8.dp)
                )
                Text("豆包若在火山引擎方舟建了推理接入点，请把接入点 ID（ep-…）填在上面；留空则用默认视觉模型名。", style = MaterialTheme.typography.bodySmall)
                Button(
                    onClick = {
                        scope.launch {
                            Store.setApiKey(context, apiKey.trim())
                            Store.setApiModel(context, apiModel.trim())
                            saved = true
                        }
                    },
                    modifier = Modifier.height(48.dp)
                ) { Text("保存") }
                if (saved) Text("已保存到本机 DataStore。拍照解题的联网调用已接通（v9.6）。", style = MaterialTheme.typography.bodyMedium)
                Spacer(Modifier.height(16.dp))
                Text("关于", style = MaterialTheme.typography.titleMedium)
                Text("StudyBot v$appVersion（安卓原生）· 包名 com.tifen.review\n数据：复习目录 ${Repo.catalog.modules.size} 模块 / ${Repo.catalog.modules.sumOf { it.points.size }} 考点、真题索引 ${Repo.papers.size} 条、公式 ${Repo.formulas.size} 条、模型见图形演示、结构化真题 ${Repo.structuredIndex.papers.size} 套 / ${Repo.structuredIndex.totalQuestions} 题、向量库 ${Repo.vectorBank.size} 道。", style = MaterialTheme.typography.bodySmall)
                if (Repo.loadErrors.isNotEmpty()) {
                    Spacer(Modifier.height(8.dp))
                    Text("数据加载问题：", style = MaterialTheme.typography.titleSmall)
                    Repo.loadErrors.forEach { Text(it, style = MaterialTheme.typography.bodySmall) }
                }
            }
        }
    }
}
