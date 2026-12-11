// StudyBot v9.6 Lane 5 — 拍照 / 相册 AI 解题页（安卓）
//
// 状态机：未配 Key（明确提示去设置）/ 就绪 / 解题中（Progress + 防重复点击）/
// 报错可重试 / 结果按高考答题卡标准分段呈现。返回按钮始终可用；换图后旧结果清空。

package com.tifen.review.ui.screens

import android.graphics.Bitmap
import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.tifen.review.data.PhotoSolveResult
import com.tifen.review.data.PhotoSolveService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

@Composable
fun PhotoSolveScreen(
    imageUri: Uri,
    provider: String,
    apiKey: String,
    model: String,
    onClose: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var preview by remember { mutableStateOf<Bitmap?>(null) }
    var isSolving by remember { mutableStateOf(false) }
    var solveError by remember { mutableStateOf<String?>(null) }
    var result by remember { mutableStateOf<PhotoSolveResult?>(null) }
    val hasKey = apiKey.trim().isNotEmpty()

    fun startSolve() {
        if (isSolving || !hasKey) return
        scope.launch {
            isSolving = true
            solveError = null
            result = null
            try {
                result = PhotoSolveService.solve(context, imageUri, provider, apiKey, model)
            } catch (e: Exception) {
                solveError = e.message ?: "解题失败，请重试。"
            } finally {
                isSolving = false
            }
        }
    }

    // 预览图（复用压缩逻辑，解码放 IO 线程，失败也不阻塞解题）
    LaunchedEffect(imageUri) {
        preview = withContext(Dispatchers.IO) {
            PhotoSolveService.loadAndCompressBitmap(context, imageUri)
        }
    }
    // 进页即自动开始解题：用户点“拍照/相册”就是要解题，不再多等一次点击。
    // v9.7 Lane 3 修：Key 经 DataStore Flow 异步到达，首帧常为空；旧版只监听
    // imageUri，Key 晚到时自动解题永远不触发、只停在“点开始解题”闲置卡片。
    // 现同时监听 hasKey，Key 到达后立即自动开始。
    LaunchedEffect(imageUri, hasKey) {
        if (hasKey) startSolve()
    }

    BackHandler(onBack = onClose)

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = onClose, modifier = Modifier.height(44.dp)) {
                Icon(Icons.Filled.ArrowBack, contentDescription = "返回")
            }
            Text("拍照解题", style = MaterialTheme.typography.titleLarge)
        }

        Column(
            Modifier
                .weight(1f)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp)
        ) {
            preview?.let { bmp ->
                Image(
                    bitmap = bmp.asImageBitmap(),
                    contentDescription = "题目照片",
                    modifier = Modifier.fillMaxWidth().heightIn(max = 320.dp)
                )
                Spacer(Modifier.height(12.dp))
            }

            if (!hasKey) {
                Card(
                    Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.errorContainer)
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Text("尚未配置 API Key", style = MaterialTheme.typography.titleMedium)
                        Spacer(Modifier.height(6.dp))
                        Text(
                            "拍照解题需要你自己的 DeepSeek / 豆包 API Key。请先到“我的 → 设置”中填写 Key（只保存在本机），填写后回到本页点“开始解题”。",
                            style = MaterialTheme.typography.bodyMedium)
                    }
                }
            } else if (result != null) {
                PhotoSolveResultContent(result!!)
            } else if (isSolving) {
                Card(Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(16.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            CircularProgressIndicator(modifier = Modifier.size(24.dp))
                            Text(
                                "正在识别并解题…",
                                style = MaterialTheme.typography.titleMedium,
                                modifier = Modifier.padding(start = 12.dp))
                        }
                        Spacer(Modifier.height(6.dp))
                        Text(
                            "先本机识别题干文字，再用$provider 在线解题，约需 10–60 秒，请勿退出本页。",
                            style = MaterialTheme.typography.bodyMedium)
                    }
                }
            } else if (solveError != null) {
                Card(
                    Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.errorContainer)
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Text("解题失败", style = MaterialTheme.typography.titleMedium)
                        Spacer(Modifier.height(6.dp))
                        Text(solveError!!, style = MaterialTheme.typography.bodyMedium)
                        Spacer(Modifier.height(10.dp))
                        Button(onClick = { startSolve() }, modifier = Modifier.height(44.dp)) {
                            Text("重试")
                        }
                    }
                }
            } else {
                Card(Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(16.dp)) {
                        Text(
                            "已配置 $provider Key",
                            style = MaterialTheme.typography.titleMedium)
                        Spacer(Modifier.height(6.dp))
                        Text(
                            "点“开始解题”后，本机先识别题干，再用你的 Key 调$provider 在线解题，按高考答题卡标准给出完整解析。",
                            style = MaterialTheme.typography.bodyMedium)
                    }
                }
            }
            Spacer(Modifier.height(16.dp))
        }

        Column(Modifier.fillMaxWidth().padding(16.dp)) {
            if (result == null && hasKey) {
                Button(
                    onClick = { startSolve() },
                    enabled = !isSolving,
                    modifier = Modifier.fillMaxWidth().height(48.dp)
                ) { Text(if (isSolving) "解题中…" else "开始解题") }
                Spacer(Modifier.height(10.dp))
            }
            // v9.7 Lane 3：“完成”解题中也可用（与系统返回手势一致，退出即取消解题；
            // 旧版解题中禁用，返回手势却可用，行为不一致，用户会以为卡死）。
            OutlinedButton(
                onClick = onClose,
                modifier = Modifier.fillMaxWidth().height(48.dp)
            ) { Text("完成") }
        }
    }
}

@Composable
private fun PhotoSolveResultContent(result: PhotoSolveResult) {
    Column {
        // v9.9 Lane C（B-V99-4）：部分 JSON 不抛错，渲染已有段并提示缺失段。
        if (!result.isComplete()) {
            Card(
                Modifier.fillMaxWidth().padding(bottom = 12.dp),
                colors = CardDefaults.cardColors(
                    containerColor = MaterialTheme.colorScheme.tertiaryContainer)
            ) {
                Column(Modifier.padding(16.dp)) {
                    Text("本次解析不完整", style = MaterialTheme.typography.titleMedium)
                    Spacer(Modifier.height(8.dp))
                    Text(
                        "缺失：${result.missingSegments().joinToString("、")}。可点“重试”重新解题，或换一张更清晰的照片。",
                        style = MaterialTheme.typography.bodyMedium)
                }
            }
        }
        if (result.subject.isNotBlank()) {
            Text(result.subject, style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(12.dp))
        }
        if (result.question.isNotBlank()) {
            PhotoSolveSection("识别题干") { Text(result.question, style = MaterialTheme.typography.bodyMedium) }
        }
        if (result.analysis.isNotBlank()) {
            PhotoSolveSection("思路分析") { Text(result.analysis, style = MaterialTheme.typography.bodyMedium) }
        }
        if (result.solutionSteps.isNotEmpty()) {
            PhotoSolveSection("完整解答") {
                Column {
                    result.solutionSteps.forEach { step ->
                        Text(step, style = MaterialTheme.typography.bodyMedium)
                        Spacer(Modifier.height(8.dp))
                    }
                }
            }
        }
        if (result.conclusion.isNotBlank()) {
            PhotoSolveSection("结论") {
                Text(result.conclusion, style = MaterialTheme.typography.bodyMedium)
            }
        }
        if (result.scorePoints.isNotEmpty()) {
            PhotoSolveSection("得分点") {
                Column {
                    result.scorePoints.forEach { point ->
                        Text("• $point", style = MaterialTheme.typography.bodyMedium)
                        Spacer(Modifier.height(6.dp))
                    }
                }
            }
        }
        if (result.pitfalls.isNotEmpty()) {
            PhotoSolveSection("易错点") {
                Column {
                    result.pitfalls.forEach { pitfall ->
                        Text("• $pitfall", style = MaterialTheme.typography.bodyMedium)
                        Spacer(Modifier.height(6.dp))
                    }
                }
            }
        }
    }
}

@Composable
private fun PhotoSolveSection(title: String, content: @Composable () -> Unit) {
    Card(Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
        Column(Modifier.padding(16.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(8.dp))
            content()
        }
    }
}
