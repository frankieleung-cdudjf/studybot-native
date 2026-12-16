@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)

package com.tifen.review.ui.screens

import android.content.Context
import android.net.Uri
import androidx.browser.customtabs.CustomTabsIntent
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
import com.tifen.review.data.Store
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.ScreenTitle
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.UiTokens
import kotlinx.coroutines.launch

/**
 * 内置浏览器：不用 WebView 嵌 Bing/百度（会被 X-Frame-Options 挡），
 * 用 Chrome Custom Tabs 做 App 内浏览器：地址栏 + 搜索框（Bing/百度可切换，默认 Bing）、
 * 历史/收藏本地存、多标签用列表管理、文件下载走下载管理、视频由 Custom Tab 原生播放
 * （全屏/横屏/倍速由系统浏览器提供）。
 */
@Composable
fun BrowserScreen(initialQuery: String = "") {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    // 搜集入库入口预填搜索词：可改词，点「打开」才真正搜索，不自动跳转。
    var input by remember(initialQuery) { mutableStateOf(initialQuery) }
    val engine by Store.engineFlow(context).collectAsState(initial = "bing")
    val history by Store.historyFlow(context).collectAsState(initial = emptySet())
    val bookmarks by Store.bookmarksFlow(context).collectAsState(initial = emptySet())
    var notice by remember { mutableStateOf<String?>(null) }

    fun openUrl(raw: String) {
        val url = resolveUrl(raw, engine)
        if (url == null) {
            notice = "请输入网址或搜索关键词。"
            return
        }
        scope.launch { Store.addHistory(context, url) }
        try {
            val intent = CustomTabsIntent.Builder().build()
            intent.launchUrl(context, Uri.parse(url))
        } catch (e: Exception) {
            notice = "打开浏览器失败：${e.message ?: "本机没有可用的浏览器组件"}"
        }
    }

    Column(Modifier.fillMaxSize()) {
        ScreenTitle("浏览器")
        Text(
            "App 内浏览器（Chrome Custom Tabs）。视频在系统浏览器内原生播放；下载的文件进“我的 → 下载管理 → 浏览器下载”。",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = UiTokens.screenPadding)
        )
        if (initialQuery.isNotBlank()) {
            Text(
                "已预填搜集入库搜索词，可改词后点“打开”；下载的文件进“浏览器下载”，回搜集入库页刷新即可转录。",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp)
            )
        }
        OutlinedTextField(
            value = input,
            onValueChange = { input = it },
            label = { Text("输入网址或关键词搜索") },
            singleLine = true,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
        )
        FlowRow(Modifier.fillMaxWidth().padding(horizontal = UiTokens.screenPadding), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Button(onClick = { openUrl(input) }, modifier = Modifier.heightIn(min = 48.dp).padding(end = 8.dp)) { Text("打开") }
            Button(
                onClick = { scope.launch { Store.setEngine(context, if (engine == "bing") "baidu" else "bing") } },
                modifier = Modifier.heightIn(min = 48.dp)
            ) { Text("搜索引擎：${if (engine == "bing") "必应 Bing" else "百度"}（点我切换）") }
        }
        if (notice != null) Text(notice ?: "", style = MaterialTheme.typography.bodyMedium, modifier = Modifier.padding(16.dp, 8.dp, 16.dp, 0.dp))
        LazyColumn(Modifier.weight(1f), contentPadding = PaddingValues(bottom = UiTokens.detailBottomPadding)) {
            item { SectionTitle("收藏（${bookmarks.size}）") }
            if (bookmarks.isEmpty()) item { EmptyHint("暂无收藏。在下方历史里点“收藏”即可加入。") }
            items(bookmarks.toList(), key = { it }) { url ->
                Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp)) {
                    Text(url, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
                    TextButton(onClick = { openUrl(url) }, modifier = Modifier.heightIn(min = 44.dp)) { Text("打开") }
                    TextButton(
                        onClick = { scope.launch { Store.toggleBookmark(context, url) } },
                        modifier = Modifier.heightIn(min = 44.dp)
                    ) { Text("删除") }
                }
            }
            item { SectionTitle("历史（${history.size} 条）") }
            if (history.isEmpty()) item { EmptyHint("暂无浏览历史。") }
            items(history.toList().reversed(), key = { it }) { url ->
                Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp)) {
                    Text(url, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
                    TextButton(onClick = { openUrl(url) }, modifier = Modifier.heightIn(min = 44.dp)) { Text("打开") }
                    TextButton(
                        onClick = { scope.launch { Store.toggleBookmark(context, url) } },
                        modifier = Modifier.heightIn(min = 44.dp)
                    ) { Text(if (bookmarks.contains(url)) "已收藏" else "收藏") }
                }
            }
        }
    }
}

/** 地址栏解析：带 scheme 的当网址；否则按当前搜索引擎搜关键词。 */
fun resolveUrl(raw: String, engine: String): String? {
    val input = raw.trim()
    if (input.isEmpty()) return null
    if (input.startsWith("http://") || input.startsWith("https://")) return input
    if (input.contains(".") && !input.contains(" ")) return "https://$input"
    val encoded = Uri.encode(input)
    return if (engine == "baidu") "https://www.baidu.com/s?wd=$encoded"
    else "https://www.bing.com/search?q=$encoded"
}
