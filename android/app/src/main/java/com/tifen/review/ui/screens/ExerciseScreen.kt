package com.tifen.review.ui.screens

import android.content.Context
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
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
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
import com.tifen.review.data.BankQuestion
import com.tifen.review.data.DownloadDirs
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.data.toDoable
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.QuestionCard
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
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
    val downloadUrl: String? = null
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
            "内置 ${Repo.vectorBank.size} 道（物理·电流与恒定电流 / 电阻）+ 本机搜集入库 ${Repo.localQuestions.count { !it.matchExcluded }} 道。其余 ${manifest.downloadable.sumOf { it.count }} 道走 GitHub raw 按需下载，见下方下载区。",
            style = MaterialTheme.typography.bodySmall,
            modifier = Modifier.padding(horizontal = 16.dp)
        )
        OutlinedTextField(
            value = query,
            onValueChange = { query = it },
            label = { Text("搜题干 / 来源") },
            singleLine = true,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
        )
        Row(Modifier.padding(horizontal = 16.dp)) {
            listOf("全部", "单选", "解答", "判断", "实验").forEach { t ->
                val selected = typeFilter == t
                Button(
                    onClick = { typeFilter = t },
                    modifier = Modifier.padding(end = 6.dp).height(44.dp)
                ) { Text(t) }
            }
        }
        LazyColumn(Modifier.weight(1f)) {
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
                SectionTitle("按需下载题库（GitHub raw）")
                if (manifest.downloadable.isEmpty()) {
                    EmptyHint("题库清单未加载（assets/question-manifest.json 缺失或解析失败）。")
                }
            }
            items(manifest.downloadable) { entry ->
                val state = downloadState[entry.id]
                val file = entry.downloadUrl?.let { File(DownloadDirs.bankDir(context), "${entry.id}.json") }
                val done = file?.exists() == true && (file.length() > 0)
                Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 6.dp)) {
                    Text("${entry.title} · ${entry.count} 道", style = MaterialTheme.typography.titleSmall)
                    Text("${entry.subject} · ${entry.chapter}", style = MaterialTheme.typography.bodySmall)
                    if (state?.startsWith("downloading") == true) {
                        LinearProgressIndicator(modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp))
                    }
                    Text(
                        when {
                            done -> "已下载到应用目录（${file?.length() ?: 0} 字节），点「打开」解析做题"
                            state != null -> state
                            entry.downloadUrl == null -> "无下载链接"
                            else -> "未下载"
                        },
                        style = MaterialTheme.typography.bodySmall
                    )
                    Spacer(Modifier.height(4.dp))
                    Row {
                        if (done) {
                            Button(
                                onClick = {
                                    val target = File(DownloadDirs.bankDir(context), "${entry.id}.json")
                                    scope.launch {
                                        val parsed = withContext(Dispatchers.IO) {
                                            try {
                                                manifestJson.decodeFromString<List<BankQuestion>>(target.readText())
                                            } catch (e: Exception) { null }
                                        }
                                        if (parsed.isNullOrEmpty()) {
                                            // 空包/坏包：删文件报错，可重新下载，不假装已下载
                                            withContext(Dispatchers.IO) { try { target.delete() } catch (_: Exception) { } }
                                            openedTitle = null; openedQuestions = emptyList()
                                            downloadState = downloadState + (entry.id to "题库包为空或损坏，已删除，请重新下载")
                                        } else {
                                            openedTitle = entry.title
                                            openedQuestions = parsed
                                            downloadState = downloadState + (entry.id to "已打开 ${parsed.size} 道（见下方列表）")
                                        }
                                    }
                                },
                                modifier = Modifier.height(44.dp).padding(end = 8.dp)
                            ) { Text("打开") }
                        }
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
                            modifier = Modifier.height(44.dp)
                        ) { Text(if (done) "已下载" else "下载") }
                    }
                }
            }
            if (openedTitle != null) {
                item { SectionTitle("$openedTitle（${openedQuestions.size} 道）") }
                items(openedQuestions, key = { "pack-" + it.id }) { bq ->
                    QuestionCard(
                        q = bq.toDoable(0),
                        isFav = favs.contains(bq.id),
                        onToggleFav = { scope.launch { Store.toggleFav(context, bq.id) } },
                        onWrong = { wrong -> scope.launch { Store.addWrong(context, wrong.id) } }
                    )
                }
            }
            item { Spacer(Modifier.height(24.dp)) }
        }
    }
}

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
