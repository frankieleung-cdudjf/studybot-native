// StudyBot 拍照 / 相册 AI 解题页（安卓）
//
// 流程：进页先矩形框选（预览图上拖四角缩放、拖框内移动、框外拖动重画，
// 「整图」一键全选，确认后裁剪 Bitmap 只解框内，取消即退出）→ 开始解题 →
// 结果页（原图缩略 + 分段胶囊：识别题干/AI解题/得分点/易错点，步骤圆点
// LatexText 行内富排版，答案粗体标题）→ 底部「再拍一页」返回重拍、
// 「问问题」弹输入框带上下文追问（复用 PhotoSolveService.askFollowUp）。
// 状态：未配 Key / 就绪 / 解题中 / 报错可重试；返回始终可用。

package com.tifen.review.ui.screens

import android.graphics.Bitmap
import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.tifen.review.data.PhotoSolveResult
import com.tifen.review.data.PhotoSolveService
import com.tifen.review.ui.LatexText
import kotlin.math.abs
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** 归一化框选矩形（0..1，相对预览图宽高）。 */
private data class CropRect(
    val left: Float,
    val top: Float,
    val right: Float,
    val bottom: Float
) {
    val width: Float get() = right - left
    val height: Float get() = bottom - top

    companion object {
        val FULL = CropRect(0f, 0f, 1f, 1f)
        val DEFAULT = CropRect(0.06f, 0.06f, 0.94f, 0.94f)
    }
}

private enum class Stage { Crop, Main }

private enum class DragMode { TopLeft, TopRight, BottomLeft, BottomRight, Move, New }

@Composable
fun PhotoSolveScreen(
    imageUri: Uri,
    provider: String,
    apiKey: String,
    model: String,
    onClose: () -> Unit,
    // v11：「再拍一页」直达相机（TakePicture），不再只是关页回首页让用户再点一遍；
    // 默认回落 onClose 兼容旧调用方。
    onRetakePhoto: () -> Unit = onClose
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var stage by remember(imageUri) { mutableStateOf(Stage.Crop) }
    var preview by remember(imageUri) { mutableStateOf<Bitmap?>(null) }
    var previewLoaded by remember(imageUri) { mutableStateOf(false) }
    var cropRect by remember(imageUri) { mutableStateOf(CropRect.DEFAULT) }
    var cropped by remember(imageUri) { mutableStateOf<Bitmap?>(null) }
    var isSolving by remember(imageUri) { mutableStateOf(false) }
    var solveError by remember(imageUri) { mutableStateOf<String?>(null) }
    var result by remember(imageUri) { mutableStateOf<PhotoSolveResult?>(null) }
    var selectedTab by remember(imageUri) { mutableStateOf(1) } // 默认 AI解题
    var followUps by remember(imageUri) {
        mutableStateOf<List<Pair<String, String>>>(emptyList())
    }
    var showAsk by remember(imageUri) { mutableStateOf(false) }
    var askInput by remember(imageUri) { mutableStateOf("") }
    var isAsking by remember(imageUri) { mutableStateOf(false) }
    var askError by remember(imageUri) { mutableStateOf<String?>(null) }
    val hasKey = apiKey.trim().isNotEmpty()

    fun startSolve() {
        if (isSolving || !hasKey) return
        scope.launch {
            isSolving = true
            solveError = null
            result = null
            followUps = emptyList()
            try {
                // 框选裁剪后只解框内；预览图读失败走整图 Uri 兜底
                val bmp = cropped
                result = if (bmp != null) {
                    PhotoSolveService.solveBitmap(bmp, provider, apiKey, model)
                } else {
                    PhotoSolveService.solve(context, imageUri, provider, apiKey, model)
                }
                selectedTab = 1
            } catch (e: Exception) {
                solveError = e.message ?: "解题失败，请重试。"
            } finally {
                isSolving = false
            }
        }
    }

    fun askQuestion() {
        val question = askInput.trim()
        val current = result ?: return
        if (question.isEmpty() || isAsking) return
        scope.launch {
            isAsking = true
            askError = null
            try {
                val answer = PhotoSolveService.askFollowUp(
                    provider, apiKey, model, current, followUps, question)
                followUps = followUps + (question to answer)
                askInput = ""
                selectedTab = 1
            } catch (e: Exception) {
                askError = e.message ?: "追问失败，请重试。"
            } finally {
                isAsking = false
            }
        }
    }

    // 预览图（复用压缩逻辑，解码放 IO 线程）；进页先框选，不自动解题
    LaunchedEffect(imageUri) {
        preview = withContext(Dispatchers.IO) {
            PhotoSolveService.loadAndCompressBitmap(context, imageUri)
        }
        previewLoaded = true
    }

    BackHandler(onBack = onClose)

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = onClose, modifier = Modifier.size(48.dp)) {
                Icon(Icons.Filled.ArrowBack, contentDescription = "返回", tint = MaterialTheme.colorScheme.onBackground)
            }
            Text("拍照解题", style = MaterialTheme.typography.headlineMedium, color = MaterialTheme.colorScheme.onBackground)
            if (stage == Stage.Crop) {
                Spacer(Modifier.width(10.dp))
                Text(
                    "框选题目",
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.primary
                )
            }
        }

        if (stage == Stage.Crop) {
            val bmp = preview
            when {
                bmp != null -> CropContent(
                    bitmap = bmp,
                    rect = cropRect,
                    onRectChange = { cropRect = it },
                    hasKey = hasKey,
                    modifier = Modifier.weight(1f),
                    onFullImage = { cropRect = CropRect.FULL },
                    onCancel = onClose,
                    onConfirm = {
                        cropped = cropBitmap(bmp, ensureMinSize(cropRect))
                        result = null
                        solveError = null
                        followUps = emptyList()
                        stage = Stage.Main
                    }
                )
                !previewLoaded -> Box(
                    Modifier.weight(1f).fillMaxWidth(),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        CircularProgressIndicator()
                        Spacer(Modifier.height(12.dp))
                        Text("正在载入照片…", style = MaterialTheme.typography.bodyMedium)
                    }
                }
                else -> Column(
                    Modifier.weight(1f).fillMaxWidth().padding(16.dp)
                ) {
                    Card(
                        Modifier.fillMaxWidth(),
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.errorContainer)
                    ) {
                        Column(Modifier.padding(16.dp)) {
                            Text(
                                "预览图读取失败",
                                style = MaterialTheme.typography.titleMedium)
                            Spacer(Modifier.height(6.dp))
                            Text(
                                "无法显示框选预览，可直接按整图开始解题，或返回重拍一张。",
                                style = MaterialTheme.typography.bodyMedium)
                        }
                    }
                    Spacer(Modifier.height(16.dp))
                    Button(
                        onClick = {
                            cropped = null
                            stage = Stage.Main
                        },
                        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
                    ) { Text("整图开始") }
                    Spacer(Modifier.height(10.dp))
                    OutlinedButton(
                        onClick = onClose,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
                    ) { Text("取消") }
                }
            }
        } else {
            Column(
                Modifier
                    .weight(1f)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp)
            ) {
                // 原图缩略（框选裁剪后的区域；结果页更小，待解时更大方便核对）
                val thumb = cropped ?: preview
                thumb?.let { bmp ->
                    Box(
                        Modifier
                            .fillMaxWidth()
                            .height(if (result != null) 112.dp else 220.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(MaterialTheme.colorScheme.surfaceVariant),
                        contentAlignment = Alignment.Center
                    ) {
                        Image(
                            bitmap = bmp.asImageBitmap(),
                            contentDescription = "题目照片",
                            contentScale = ContentScale.Fit,
                            modifier = Modifier.fillMaxSize()
                        )
                    }
                    Spacer(Modifier.height(12.dp))
                }

                when {
                    !hasKey -> Card(
                        Modifier.fillMaxWidth(),
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.errorContainer)
                    ) {
                        Column(Modifier.padding(16.dp)) {
                            Text(
                                "尚未配置 API Key",
                                style = MaterialTheme.typography.titleMedium)
                            Spacer(Modifier.height(6.dp))
                            Text(
                                "拍照解题需要你自己的 DeepSeek / 豆包 API Key。请先到“我的 → 设置”中填写 Key（只保存在本机），填写后回到本页点“开始解题”。",
                                style = MaterialTheme.typography.bodyMedium)
                            Spacer(Modifier.height(10.dp))
                            OutlinedButton(
                                onClick = { stage = Stage.Crop },
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text("重新框选") }
                        }
                    }
                    result != null -> PhotoSolveResultContent(
                        result = result!!,
                        selectedTab = selectedTab,
                        onTabChange = { selectedTab = it },
                        followUps = followUps,
                        onRetry = { startSolve() },
                        onRecrop = { stage = Stage.Crop }
                    )
                    isSolving -> Card(Modifier.fillMaxWidth()) {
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
                                "先本机识别框内题干文字，再用$provider 在线解题，约需 10–60 秒，请勿退出本页。",
                                style = MaterialTheme.typography.bodyMedium)
                        }
                    }
                    solveError != null -> Card(
                        Modifier.fillMaxWidth(),
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.errorContainer)
                    ) {
                        Column(Modifier.padding(16.dp)) {
                            Text("解题失败", style = MaterialTheme.typography.titleMedium)
                            Spacer(Modifier.height(6.dp))
                            Text(solveError!!, style = MaterialTheme.typography.bodyMedium)
                            Spacer(Modifier.height(10.dp))
                            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                Button(
                                    onClick = { startSolve() },
                                    modifier = Modifier.heightIn(min = 44.dp)
                                ) { Text("重试") }
                                OutlinedButton(
                                    onClick = { stage = Stage.Crop },
                                    modifier = Modifier.heightIn(min = 44.dp)
                                ) { Text("重新框选") }
                            }
                        }
                    }
                    else -> Card(Modifier.fillMaxWidth()) {
                        Column(Modifier.padding(16.dp)) {
                            Text(
                                "已框选题目区域",
                                style = MaterialTheme.typography.titleMedium)
                            Spacer(Modifier.height(6.dp))
                            Text(
                                "点“开始解题”后只解框内题目：本机先识别题干，再用你的 Key 调$provider 在线解题，按高考答题卡标准给出完整解析。",
                                style = MaterialTheme.typography.bodyMedium)
                            Spacer(Modifier.height(10.dp))
                            OutlinedButton(
                                onClick = { stage = Stage.Crop },
                                modifier = Modifier.heightIn(min = 44.dp)
                            ) { Text("重新框选") }
                        }
                    }
                }
                Spacer(Modifier.height(16.dp))
            }

            // 底部操作：结果页「再拍一页」+「问问题」；其余状态开始/完成
            if (result != null) {
                Row(
                    Modifier.fillMaxWidth().padding(16.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    OutlinedButton(
                        onClick = onRetakePhoto,
                        modifier = Modifier.weight(1f).heightIn(min = 48.dp)
                    ) { Text("再拍一页") }
                    Button(
                        onClick = {
                            askError = null
                            showAsk = true
                        },
                        modifier = Modifier.weight(1f).heightIn(min = 48.dp)
                    ) { Text("问问题") }
                }
            } else {
                Column(Modifier.fillMaxWidth().padding(16.dp)) {
                    if (hasKey) {
                        Button(
                            onClick = { startSolve() },
                            enabled = !isSolving,
                            modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
                        ) { Text(if (isSolving) "解题中…" else "开始解题") }
                        Spacer(Modifier.height(10.dp))
                    }
                    // 「完成」解题中也可用（与系统返回手势一致，退出即取消解题）
                    OutlinedButton(
                        onClick = onClose,
                        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)
                    ) { Text("完成") }
                }
            }
        }
    }

    if (showAsk && result != null) {
        AlertDialog(
            onDismissRequest = { showAsk = false },
            title = { Text("问问题") },
            text = {
                Column(
                    Modifier
                        .heightIn(max = 440.dp)
                        .verticalScroll(rememberScrollState())
                ) {
                    if (followUps.isEmpty()) {
                        Text(
                            "对哪一步有疑问？直接问，例如“第 2 步为什么要配方？”",
                            style = MaterialTheme.typography.bodyMedium)
                        Spacer(Modifier.height(10.dp))
                    }
                    followUps.forEach { (q, a) ->
                        Text(
                            "问：$q",
                            style = MaterialTheme.typography.bodyMedium
                                .copy(fontWeight = FontWeight.Bold))
                        Spacer(Modifier.height(4.dp))
                        LatexText(a, style = MaterialTheme.typography.bodyMedium)
                        Spacer(Modifier.height(12.dp))
                    }
                    if (isAsking) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            CircularProgressIndicator(modifier = Modifier.size(18.dp))
                            Text(
                                "老师思考中…",
                                style = MaterialTheme.typography.bodyMedium,
                                modifier = Modifier.padding(start = 10.dp))
                        }
                        Spacer(Modifier.height(10.dp))
                    }
                    askError?.let { err ->
                        Text(
                            err,
                            style = MaterialTheme.typography.bodyMedium,
                            color = MaterialTheme.colorScheme.error)
                        Spacer(Modifier.height(10.dp))
                    }
                    OutlinedTextField(
                        value = askInput,
                        onValueChange = { askInput = it },
                        placeholder = { Text("输入你的问题") },
                        minLines = 2,
                        enabled = !isAsking,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            },
            confirmButton = {
                Button(
                    onClick = { askQuestion() },
                    enabled = askInput.isNotBlank() && !isAsking
                ) { Text(if (isAsking) "思考中…" else "发送") }
            },
            dismissButton = {
                TextButton(onClick = { showAsk = false }) { Text("关闭") }
            }
        )
    }
}

// ---------- 框选 ----------

@Composable
private fun CropContent(
    bitmap: Bitmap,
    rect: CropRect,
    onRectChange: (CropRect) -> Unit,
    hasKey: Boolean,
    modifier: Modifier = Modifier,
    onFullImage: () -> Unit,
    onCancel: () -> Unit,
    onConfirm: () -> Unit
) {
    Column(modifier.fillMaxWidth().padding(horizontal = 16.dp)) {
        Text(
            "拖动四角调整范围，拖框内移动整框，框外拖动可重画；确认后只解框内题目。",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant)
        if (!hasKey) {
            Spacer(Modifier.height(4.dp))
            Text(
                "尚未配置 API Key，框选后需先到“我的 → 设置”填写 Key 才能解题。",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.error)
        }
        Spacer(Modifier.height(12.dp))
        BoxWithConstraints(
            Modifier.weight(1f).fillMaxWidth(),
            contentAlignment = Alignment.Center
        ) {
            val ratio = bitmap.width.toFloat() / bitmap.height.toFloat()
            val imgH = minOf(maxHeight, maxWidth / ratio)
            val imgW = imgH * ratio
            CropBox(
                bitmap = bitmap,
                rect = rect,
                onRectChange = onRectChange,
                modifier = Modifier.size(imgW, imgH)
            )
        }
        Spacer(Modifier.height(12.dp))
        Row(
            Modifier.fillMaxWidth().padding(bottom = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            OutlinedButton(
                onClick = onCancel,
                modifier = Modifier.heightIn(min = 48.dp)
            ) { Text("取消") }
            OutlinedButton(
                onClick = onFullImage,
                modifier = Modifier.heightIn(min = 48.dp)
            ) { Text("整图") }
            Button(
                onClick = onConfirm,
                modifier = Modifier.weight(1f).heightIn(min = 48.dp)
            ) { Text("确认框选") }
        }
    }
}

@Composable
private fun CropBox(
    bitmap: Bitmap,
    rect: CropRect,
    onRectChange: (CropRect) -> Unit,
    modifier: Modifier = Modifier
) {
    val primary = MaterialTheme.colorScheme.primary
    val currentRect by rememberUpdatedState(rect)
    val currentOnChange by rememberUpdatedState(onRectChange)
    var mode by remember { mutableStateOf<DragMode?>(null) }
    var anchor by remember { mutableStateOf(Offset.Zero) }

    Box(
        modifier
            .clip(RoundedCornerShape(8.dp))
            .pointerInput(bitmap) {
                val cornerThreshold = 48.dp.toPx()
                detectDragGestures(
                    onDragStart = { offset ->
                        anchor = offset
                        mode = hitTest(offset, size.width.toFloat(),
                            size.height.toFloat(), currentRect, cornerThreshold)
                    },
                    onDragEnd = { mode = null },
                    onDragCancel = { mode = null },
                    onDrag = { change, dragAmount ->
                        change.consume()
                        val w = size.width.toFloat()
                        val h = size.height.toFloat()
                        val r = currentRect
                        val minW = 0.08f
                        val minH = 0.08f
                        val dx = dragAmount.x / w
                        val dy = dragAmount.y / h
                        val next = when (mode) {
                            DragMode.TopLeft -> r.copy(
                                left = (r.left + dx).coerceIn(0f, r.right - minW),
                                top = (r.top + dy).coerceIn(0f, r.bottom - minH))
                            DragMode.TopRight -> r.copy(
                                right = (r.right + dx).coerceIn(r.left + minW, 1f),
                                top = (r.top + dy).coerceIn(0f, r.bottom - minH))
                            DragMode.BottomLeft -> r.copy(
                                left = (r.left + dx).coerceIn(0f, r.right - minW),
                                bottom = (r.bottom + dy).coerceIn(r.top + minH, 1f))
                            DragMode.BottomRight -> r.copy(
                                right = (r.right + dx).coerceIn(r.left + minW, 1f),
                                bottom = (r.bottom + dy).coerceIn(r.top + minH, 1f))
                            DragMode.Move -> {
                                val newLeft = (r.left + dx).coerceIn(0f, 1f - r.width)
                                val newTop = (r.top + dy).coerceIn(0f, 1f - r.height)
                                CropRect(newLeft, newTop,
                                    newLeft + r.width, newTop + r.height)
                            }
                            DragMode.New -> {
                                val ax = (anchor.x / w).coerceIn(0f, 1f)
                                val ay = (anchor.y / h).coerceIn(0f, 1f)
                                val cx = (change.position.x / w).coerceIn(0f, 1f)
                                val cy = (change.position.y / h).coerceIn(0f, 1f)
                                CropRect(
                                    minOf(ax, cx), minOf(ay, cy),
                                    maxOf(ax, cx), maxOf(ay, cy))
                            }
                            null -> r
                        }
                        if (next != r) currentOnChange(next)
                    }
                )
            }
    ) {
        Image(
            bitmap = bitmap.asImageBitmap(),
            contentDescription = "待框选的题目照片",
            contentScale = ContentScale.FillBounds,
            modifier = Modifier.fillMaxSize()
        )
        Canvas(Modifier.fillMaxSize()) {
            val l = rect.left * size.width
            val t = rect.top * size.height
            val r = rect.right * size.width
            val b = rect.bottom * size.height
            val dim = Color.Black.copy(alpha = 0.45f)
            // 框外压暗（四块矩形）
            drawRect(dim, Offset(0f, 0f), Size(size.width, t))
            drawRect(dim, Offset(0f, b), Size(size.width, size.height - b))
            drawRect(dim, Offset(0f, t), Size(l, b - t))
            drawRect(dim, Offset(r, t), Size(size.width - r, b - t))
            // 框线
            drawRect(
                primary, Offset(l, t), Size(r - l, b - t),
                style = Stroke(width = 2.dp.toPx()))
            // 四角手柄：白底圆 + 主色描边，拖动热区 48dp（hitTest）
            listOf(Offset(l, t), Offset(r, t), Offset(l, b), Offset(r, b))
                .forEach { center ->
                    drawCircle(Color.White, radius = 8.dp.toPx(), center = center)
                    drawCircle(
                        primary, radius = 8.dp.toPx(), center = center,
                        style = Stroke(width = 2.5.dp.toPx()))
                }
        }
    }
}

private fun hitTest(
    offset: Offset,
    widthPx: Float,
    heightPx: Float,
    rect: CropRect,
    cornerThresholdPx: Float
): DragMode {
    val corners = listOf(
        DragMode.TopLeft to Offset(rect.left * widthPx, rect.top * heightPx),
        DragMode.TopRight to Offset(rect.right * widthPx, rect.top * heightPx),
        DragMode.BottomLeft to Offset(rect.left * widthPx, rect.bottom * heightPx),
        DragMode.BottomRight to Offset(rect.right * widthPx, rect.bottom * heightPx)
    )
    for ((mode, center) in corners) {
        if (abs(offset.x - center.x) <= cornerThresholdPx &&
            abs(offset.y - center.y) <= cornerThresholdPx) return mode
    }
    val inside = offset.x in (rect.left * widthPx)..(rect.right * widthPx) &&
        offset.y in (rect.top * heightPx)..(rect.bottom * heightPx)
    return if (inside) DragMode.Move else DragMode.New
}

/** 框太小（框外轻拖）时以中心扩到最小可用尺寸，避免裁出几像素的图。 */
private fun ensureMinSize(rect: CropRect): CropRect {
    var r = rect
    if (r.width < 0.1f) {
        val cx = (r.left + r.right) / 2f
        val left = (cx - 0.05f).coerceIn(0f, 0.9f)
        r = r.copy(left = left, right = left + 0.1f)
    }
    if (r.height < 0.1f) {
        val cy = (r.top + r.bottom) / 2f
        val top = (cy - 0.05f).coerceIn(0f, 0.9f)
        r = r.copy(top = top, bottom = top + 0.1f)
    }
    return r
}

private fun cropBitmap(src: Bitmap, rect: CropRect): Bitmap {
    val x = (rect.left * src.width).toInt().coerceIn(0, src.width - 1)
    val y = (rect.top * src.height).toInt().coerceIn(0, src.height - 1)
    val w = (rect.width * src.width).toInt().coerceIn(1, src.width - x)
    val h = (rect.height * src.height).toInt().coerceIn(1, src.height - y)
    return if (x == 0 && y == 0 && w == src.width && h == src.height) src
           else Bitmap.createBitmap(src, x, y, w, h)
}

// ---------- 结果页 ----------

private val RESULT_TABS = listOf("识别题干", "AI解题", "得分点", "易错点")

@Composable
private fun PhotoSolveResultContent(
    result: PhotoSolveResult,
    selectedTab: Int,
    onTabChange: (Int) -> Unit,
    followUps: List<Pair<String, String>>,
    onRetry: () -> Unit,
    onRecrop: () -> Unit
) {
    Column {
        // 部分 JSON 不抛错，渲染已有段并提示缺失段，可直接重试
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
                        "缺失：${result.missingSegments().joinToString("、")}。可重新解题，或换一张更清晰的照片。",
                        style = MaterialTheme.typography.bodyMedium)
                    Spacer(Modifier.height(10.dp))
                    Button(onClick = onRetry, modifier = Modifier.heightIn(min = 44.dp)) {
                        Text("重新解题")
                    }
                }
            }
        }

        Row(verticalAlignment = Alignment.CenterVertically) {
            if (result.subject.isNotBlank()) {
                Text(
                    result.subject,
                    style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.weight(1f))
            } else {
                Spacer(Modifier.weight(1f))
            }
            TextButton(onClick = onRecrop) { Text("重新框选") }
        }
        Spacer(Modifier.height(4.dp))

        // 分段胶囊
        Row(
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(999.dp))
                .background(MaterialTheme.colorScheme.surfaceVariant)
                .padding(4.dp)
        ) {
            RESULT_TABS.forEachIndexed { idx, label ->
                val selected = idx == selectedTab
                Box(
                    Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(999.dp))
                        .background(
                            if (selected) MaterialTheme.colorScheme.primary
                            else Color.Transparent)
                        .clickable { onTabChange(idx) }
                        .padding(vertical = 9.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        label,
                        style = MaterialTheme.typography.labelLarge,
                        color = if (selected) MaterialTheme.colorScheme.onPrimary
                                else MaterialTheme.colorScheme.onSurfaceVariant,
                        textAlign = TextAlign.Center)
                }
            }
        }
        Spacer(Modifier.height(12.dp))

        Card(Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
            Column(Modifier.padding(16.dp)) {
                when (selectedTab) {
                    0 -> {
                        if (result.question.isBlank()) {
                            EmptySegment("未识别出题干，可重新框选或重新解题。")
                        } else {
                            LatexText(
                                result.question,
                                style = MaterialTheme.typography.bodyLarge)
                        }
                    }
                    2 -> {
                        if (result.scorePoints.isEmpty()) {
                            EmptySegment("本次解析未给出得分点。")
                        } else {
                            result.scorePoints.forEach { point ->
                                BulletRow(point)
                            }
                        }
                    }
                    3 -> {
                        if (result.pitfalls.isEmpty()) {
                            EmptySegment("本次解析未给出易错点。")
                        } else {
                            result.pitfalls.forEach { pitfall ->
                                BulletRow(pitfall)
                            }
                        }
                    }
                    else -> {
                        if (result.analysis.isNotBlank()) {
                            Text(
                                "思路",
                                style = MaterialTheme.typography.titleSmall,
                                color = MaterialTheme.colorScheme.primary)
                            Spacer(Modifier.height(6.dp))
                            LatexText(
                                result.analysis,
                                style = MaterialTheme.typography.bodyMedium)
                            Spacer(Modifier.height(14.dp))
                        }
                        result.solutionSteps.forEachIndexed { idx, step ->
                            StepRow(idx + 1, step)
                        }
                        if (result.conclusion.isNotBlank()) {
                            Spacer(Modifier.height(6.dp))
                            HorizontalDivider()
                            Spacer(Modifier.height(12.dp))
                            Text(
                                "答案",
                                style = MaterialTheme.typography.titleMedium
                                    .copy(fontWeight = FontWeight.Bold))
                            Spacer(Modifier.height(6.dp))
                            LatexText(
                                result.conclusion,
                                style = MaterialTheme.typography.bodyLarge
                                    .copy(fontWeight = FontWeight.Bold))
                        }
                        if (followUps.isNotEmpty()) {
                            Spacer(Modifier.height(14.dp))
                            HorizontalDivider()
                            Spacer(Modifier.height(12.dp))
                            Text(
                                "追问",
                                style = MaterialTheme.typography.titleSmall,
                                color = MaterialTheme.colorScheme.primary)
                            Spacer(Modifier.height(8.dp))
                            followUps.forEach { (q, a) ->
                                LatexText(
                                    "问：$q",
                                    style = MaterialTheme.typography.bodyMedium
                                        .copy(fontWeight = FontWeight.Bold))
                                Spacer(Modifier.height(4.dp))
                                LatexText(a, style = MaterialTheme.typography.bodyMedium)
                                Spacer(Modifier.height(12.dp))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun EmptySegment(text: String) {
    Text(
        text,
        style = MaterialTheme.typography.bodyMedium,
        color = MaterialTheme.colorScheme.onSurfaceVariant)
}

/** 解答步骤：编号圆点 + LatexText（去掉模型自带的「第N步：」前缀防重复）。 */
@Composable
private fun StepRow(number: Int, step: String) {
    Row(Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
        Box(
            Modifier
                .size(22.dp)
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.primary),
            contentAlignment = Alignment.Center
        ) {
            Text(
                number.toString(),
                color = MaterialTheme.colorScheme.onPrimary,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold)
        }
        Spacer(Modifier.width(10.dp))
        LatexText(
            step.replace(Regex("^第\\s*\\d+\\s*步[:：]?\\s*"), ""),
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.weight(1f))
    }
}

@Composable
private fun BulletRow(text: String) {
    Row(Modifier.fillMaxWidth().padding(bottom = 10.dp)) {
        Box(
            Modifier
                .padding(top = 7.dp)
                .size(7.dp)
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.primary)
        )
        Spacer(Modifier.width(10.dp))
        LatexText(
            text,
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.weight(1f))
    }
}
