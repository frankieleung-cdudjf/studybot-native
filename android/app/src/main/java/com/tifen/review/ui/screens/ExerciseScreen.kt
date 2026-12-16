@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)

package com.tifen.review.ui.screens

import android.content.Context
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
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material3.Button
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.tifen.review.data.BankQuestion
import com.tifen.review.data.DownloadDirs
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.data.toDoable
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.QuestionCard
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.UiTokens
import java.io.File
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient
import okhttp3.Request

@Serializable
data class BankManifestEntry(
    val id: String,
    val title: String = "",
    val subject: String = "",
    val chapter: String = "",
    val count: Int = 0,
    val structured: Int = 0,
    val file: String = "",
    val downloadUrl: String? = null,
    // v11：true=题库包已随安装包内置 assets/exercise-packs/<id>.json，直接打开无需下载
    val bundled: Boolean = false
)

@Serializable
data class BankManifest(
    val builtin: List<BankManifestEntry> = emptyList(),
    val downloadable: List<BankManifestEntry> = emptyList()
)

@Composable
fun ExerciseScreen() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var query by remember { mutableStateOf("") }
    var typeFilter by remember { mutableStateOf("全部") }
    val favs by Store.favFlow(context).collectAsState(initial = emptySet())
    val manifest = remember { loadManifest(context) }
    var downloadState by remember { mutableStateOf<Map<String, String>>(emptyMap()) }
    // v10：已下载题库包打开解析展示（此前下载后无入口、打不开）
    var openedTitle by remember { mutableStateOf<String?>(null) }
    var openedQuestions by remember { mutableStateOf<List<BankQuestion>>(emptyList()) }
    // v11 分页显示：大包（最大 1608 道）先显示 100 道，点「加载更多」再 +100，防一次组合卡死
    var openedVisibleCount by remember { mutableIntStateOf(100) }

    // v11 打开题库包：bundled 优先读 assets（随包内置，根治下载打不开），
    // 非 bundled 读已下载文件；解析全程 IO 线程，失败如实报错不假装打开。
    fun openPack(entry: BankManifestEntry) {
        scope.launch {
            downloadState = downloadState + (entry.id to "正在打开…")
            val parsed = withContext(Dispatchers.IO) {
                try {
                    val text = if (entry.bundled) {
                        context.assets.open("exercise-packs/${entry.id}.json")
                            .bufferedReader().use { it.readText() }
                    } else {
                        File(DownloadDirs.bankDir(context), "${entry.id}.json").readText()
                    }
                    manifestJson.decodeFromString<List<BankQuestion>>(text)
                } catch (e: Exception) { null }
            }
            if (parsed.isNullOrEmpty()) {
                if (!entry.bundled) {
                    // 已下载的空包/坏包：删文件，可重新下载
                    withContext(Dispatchers.IO) {
                        try {
                            File(DownloadDirs.bankDir(context), "${entry.id}.json").delete()
                        } catch (_: Exception) { }
                    }
                }
                openedTitle = null; openedQuestions = emptyList()
                downloadState = downloadState + (entry.id to
                    if (entry.bundled) "内置题库包解析失败，请更新 App 后重试"
                    else "题库包为空或损坏，已删除，请重新下载")
            } else {
                openedTitle = entry.title
                openedQuestions = parsed
                openedVisibleCount = 100
                downloadState = downloadState + (entry.id to "已打开 ${parsed.size} 道（见下方列表）")
            }
        }
    }

    val questions = remember(query, typeFilter, Repo.localQuestions) {
        // 本机搜集入库题一并进习题池（图依赖无图、matchExcluded 的不进，避免无图做题）
        val all = Repo.vectorBank.mapIndexed { i, q -> q.toDoable(i) } +
            Repo.localQuestions.filter { !it.matchExcluded }
                .mapIndexed { i, q -> q.toDoable(i + 1) }
        all.filter { q ->
            (typeFilter == "全部" || q.type == typeFilter) &&
                (query.isBlank() || q.stem.contains(query) || q.source.contains(query) ||
                    q.tags.any { it.contains(query) } || q.checkpointTags.any { it.contains(query) })
        }
    }

    Column(Modifier.fillMaxSize()) {
        ScreenTitle("习题 · 向量题库")
        Text(
            "内置向量题库 ${Repo.vectorBank.size} 道 + 题库包 ${manifest.downloadable.sumOf { it.count }} 道（15 包已随安装包内置，见下方直接打开，无需下载）+ 本机搜集入库 ${Repo.localQuestions.count { !it.matchExcluded }} 道。",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = UiTokens.screenPadding)
        )
        OutlinedTextField(
            value = query,
            onValueChange = { query = it },
            label = { Text("搜题干 / 来源") },
            singleLine = true,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
        )
        FlowRow(Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding), horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            listOf("全部", "单选", "解答", "判断", "实验").forEach { t ->
                val selected = typeFilter == t
                Button(
                    onClick = { typeFilter = t },
                    modifier = Modifier.heightIn(min = 44.dp)
                ) { Text(t, maxLines = 1) }
            }
        }
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)) {
            item { SectionTitle("题目（${questions.size} 道）") }
            if (questions.isEmpty()) item { EmptyHint("没有匹配的题目，换个关键词或类型试试。") }
            items(questions, key = { it.id }) { q ->
                QuestionCard(
                    q = q,
                    isFav = favs.contains(q.id),
                    onToggleFav = { scope.launch { Store.toggleFav(context, q.id) } },
                    onWrong = { wrong -> scope.launch { Store.addWrong(context, wrong.id) } }
                )
            }
            item {
                SectionTitle("题库包（已随包内置 · 直接打开）")
                if (manifest.downloadable.isEmpty()) {
                    EmptyHint("题库清单未加载（assets/question-manifest.json 缺失或解析失败）。")
                }
            }
            items(manifest.downloadable, key = { it.id }) { entry ->
                val state = downloadState[entry.id]
                val file = entry.downloadUrl?.let { File(DownloadDirs.bankDir(context), "${entry.id}.json") }
                val done = file?.exists() == true && (file.length() > 0)
                Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp)) {
                    Text("${entry.title} · ${entry.count} 道", style = MaterialTheme.typography.titleSmall)
                    Text("${entry.subject} · ${entry.chapter}", style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    if (state?.startsWith("downloading") == true) {
                        LinearProgressIndicator(modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp))
                    }
                    Text(
                        when {
                            state != null -> state
                            entry.bundled -> "已内置（随安装包），点「打开」直接做题，无需下载"
                            done -> "已下载到应用目录（${file?.length() ?: 0} 字节），点「打开」解析做题"
                            entry.downloadUrl == null -> "无下载链接"
                            else -> "未下载"
                        },
                        style = MaterialTheme.typography.bodySmall
                    )
                    Spacer(Modifier.height(4.dp))
                    Row {
                        if (entry.bundled || done) {
                            Button(
                                onClick = { openPack(entry) },
                                modifier = Modifier.heightIn(min = 44.dp).padding(end = 8.dp)
                            ) { Text("打开") }
                        }
                        if (entry.bundled) {
                            // v11 已内置：不再给下载按钮，避免又走下载打不开的老路
                            Button(
                                onClick = {},
                                enabled = false,
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text("已内置") }
                        } else {
                            Button(
                                onClick = {
                                    val url = entry.downloadUrl ?: return@Button
                                    val target = File(DownloadDirs.bankDir(context), "${entry.id}.json")
                                    scope.launch {
                                        downloadState = downloadState + (entry.id to "downloading: 0%")
                                        val ok = downloadFile(url, target) { pct ->
                                            downloadState = downloadState + (entry.id to "downloading: $pct%")
                                        }
                                        downloadState = downloadState + (entry.id to if (ok) "下载完成，点「打开」做题" else "下载失败：请检查网络后重试")
                                    }
                                },
                                enabled = !done && entry.downloadUrl != null,
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text(if (done) "已下载" else "下载") }
                        }
                    }
                }
            }
            if (openedTitle != null) {
                item {
                    SectionTitle(
                        "$openedTitle（共 ${openedQuestions.size} 道，已显示 " +
                            "${minOf(openedVisibleCount, openedQuestions.size)} 道）"
                    )
                }
                itemsIndexed(
                    openedQuestions.take(openedVisibleCount),
                    key = { index, bq -> "pack-$index-" + bq.id }
                ) { _, bq ->
                    QuestionCard(
                        q = bq.toDoable(0),
                        isFav = favs.contains(bq.id),
                        onToggleFav = { scope.launch { Store.toggleFav(context, bq.id) } },
                        onWrong = { wrong -> scope.launch { Store.addWrong(context, wrong.id) } }
                    )
                }
                if (openedVisibleCount < openedQuestions.size) {
                    item {
                        Button(
                            onClick = { openedVisibleCount += 100 },
                            modifier = Modifier.fillMaxWidth()
                                .padding(horizontal = 16.dp, vertical = 8.dp)
                                .heightIn(min = 48.dp)
                        ) {
                            Text(
                                "加载更多（已显示 $openedVisibleCount / 共 ${openedQuestions.size} 道）"
                            )
                        }
                    }
                }
            }
        }
    }
}

// ignoreUnknownKeys：题包里的 difficulty(dict)/set/setTitle 等 BankQuestion 未声明字段直接忽略；
// figure 已有 FlexibleFigureSerializer 容错 str/list；options 缺失走默认值。
private val manifestJson = Json { ignoreUnknownKeys = true; isLenient = true; coerceInputValues = true }

private fun loadManifest(context: Context): BankManifest {
    return try {
        val text = context.assets.open("question-manifest.json").bufferedReader().use { it.readText() }
        manifestJson.decodeFromString<BankManifest>(text)
    } catch (e: Exception) {
        BankManifest()
    }
}

/** OkHttp 流式下载，带进度回调；失败删除残文件。 */
suspend fun downloadFile(url: String, target: File, onProgress: (Int) -> Unit): Boolean {
    return withContext(Dispatchers.IO) {
        try {
            val client = OkHttpClient()
            val req = Request.Builder().url(url).build()
            client.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return@withContext false
                val body = resp.body ?: return@withContext false
                val total = body.contentLength()
                var read = 0L
                target.outputStream().use { out ->
                    body.byteStream().use { input ->
                        val buf = ByteArray(8192)
                        var n: Int
                        while (input.read(buf).also { n = it } != -1) {
                            out.write(buf, 0, n)
                            read += n
                            if (total > 0) onProgress(((read * 100) / total).toInt())
                        }
                    }
                }
                // v10：题库 JSON 空包/错误页校验，坏包删文件报失败
                if (target.name.endsWith(".json")) {
                    val head = target.readText().trim()
                    if (head.length <= 2 || !head.startsWith("[")) {
                        target.delete(); return@withContext false
                    }
                }
                true
            }
        } catch (e: Exception) {
            try { target.delete() } catch (_: Exception) { }
            false
        }
    }
}
