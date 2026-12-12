package com.tifen.review.ui.screens

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.webkit.WebView
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.collectAsState
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.tifen.review.data.Store
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Image
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.tifen.review.data.Repo
import com.tifen.review.data.ReviewLesson
import com.tifen.review.data.CatalogModule
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.LatexText
import com.tifen.review.ui.MathFormula
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.columnsForWidth
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import java.io.File

private sealed interface HomeLevel {
    data object Subjects : HomeLevel
    data class Books(val subject: String) : HomeLevel
    data class Chapters(val subject: String, val book: String) : HomeLevel
    data class Modules(val subject: String, val book: String, val chapter: String) : HomeLevel
    data class Detail(val moduleId: Int) : HomeLevel
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(onNavigate: (String) -> Unit, onDetailChanged: (Boolean) -> Unit = {}) {
    val context = LocalContext.current
    var level by remember { mutableStateOf<HomeLevel>(HomeLevel.Subjects) }
    var formulaQuery by remember { mutableStateOf("") }
    var formulaOpen by remember { mutableStateOf(false) }
    var plusOpen by remember { mutableStateOf(false) }
    // v9.6 Lane 5：拍照/相册解题已接通在线接口。根因修复：
    // R1 旧版拍完只弹占位提示，从不调接口；现把图片交给 PhotoSolveScreen 全流程解题。
    // R2 旧版点“拍照”直接 launch TakePicture：未授权时抛 SecurityException 闪退、
    //    无相机设备时同样崩溃；现先查设备与权限，拒绝时给明确提示。
    // R3 旧版 photoUri 在 remember 里只建一次，重复拍照复用同一文件；现每次拍照新建文件。
    var photoSolveUri by remember { mutableStateOf<Uri?>(null) }
    var cameraNote by remember { mutableStateOf<String?>(null) }
    var pendingPhotoUri by remember { mutableStateOf<Uri?>(null) }
    val savedApiKey by Store.apiKeyFlow(context).collectAsState(initial = "")
    val savedApiProvider by Store.apiProviderFlow(context).collectAsState(initial = "DeepSeek")
    val savedApiModel by Store.apiModelFlow(context).collectAsState(initial = "")

    fun newPhotoUri(): Uri {
        val file = File(context.cacheDir, "photo-solve-${System.currentTimeMillis()}.jpg")
        return FileProvider.getUriForFile(context, "com.tifen.review.fileprovider", file)
    }

    val takePicture = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        if (ok) {
            pendingPhotoUri?.let { photoSolveUri = it }
        }
    }
    val cameraPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            val uri = newPhotoUri()
            pendingPhotoUri = uri
            takePicture.launch(uri)
        } else {
            cameraNote = "未获得相机权限，无法拍照。请在系统设置中允许 StudyBot 使用相机，或改用相册选择照片。"
        }
    }
    val pickImage = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        if (uri != null) photoSolveUri = uri
    }
    fun startTakePhoto() {
        if (!context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) {
            cameraNote = "当前设备没有可用相机，请改用相册选择照片解题。"
            return
        }
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            val uri = newPhotoUri()
            pendingPhotoUri = uri
            takePicture.launch(uri)
        } else {
            cameraPermissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    // v9.2：屏内二级页（册/章节/模块/考点详情）与公式搜索面板展开时，通知 MainNav
    // 隐藏底部胶囊；回到五科首页且公式面板收起时恢复。只上报显隐，不改导航与题库逻辑。
    LaunchedEffect(level, formulaOpen) {
        onDetailChanged(level != HomeLevel.Subjects || formulaOpen)
    }

    BackHandler(enabled = level != HomeLevel.Subjects) {
        level = when (val l = level) {
            is HomeLevel.Detail -> HomeLevel.Modules(subjectOf(l.moduleId), bookOf(l.moduleId), chapterOf(l.moduleId))
            is HomeLevel.Modules -> HomeLevel.Chapters(l.subject, l.book)
            is HomeLevel.Chapters -> HomeLevel.Books(l.subject)
            is HomeLevel.Books -> HomeLevel.Subjects
            HomeLevel.Subjects -> HomeLevel.Subjects
        }
    }

    // v9.6 Lane 5：根布局包一层 Box，拍照解题页以全屏覆盖层出现（返回即关闭）。
    Box(Modifier.fillMaxSize()) {
    Column(Modifier.fillMaxSize()) {
        // 顶部栏：标题 + 返回（有层级时）；详情页标题与网页版一致：“考点 <id>·<模块名>”
        val detailModule = (level as? HomeLevel.Detail)?.let { d ->
            Repo.catalog.modules.firstOrNull { it.id == d.moduleId }
        }
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (level != HomeLevel.Subjects) {
                IconButton(onClick = {
                    level = when (val l = level) {
                        is HomeLevel.Detail -> HomeLevel.Modules(subjectOf(l.moduleId), bookOf(l.moduleId), chapterOf(l.moduleId))
                        is HomeLevel.Modules -> HomeLevel.Chapters(l.subject, l.book)
                        is HomeLevel.Chapters -> HomeLevel.Books(l.subject)
                        is HomeLevel.Books -> HomeLevel.Subjects
                        HomeLevel.Subjects -> HomeLevel.Subjects
                    }
                }, modifier = Modifier.height(44.dp)) {
                    Icon(Icons.Filled.ArrowBack, contentDescription = "返回")
                }
            }
            Text(
                when (val currentLevel = level) {
                    HomeLevel.Subjects -> "StudyBot · 五科复习"
                    is HomeLevel.Books -> subjectName(currentLevel.subject)
                    is HomeLevel.Chapters -> currentLevel.book
                    is HomeLevel.Modules -> currentLevel.chapter
                    is HomeLevel.Detail -> detailModule?.let { "考点 ${it.id}·${it.name}" } ?: "考点详情"
                },
                style = MaterialTheme.typography.titleLarge,
                modifier = Modifier.padding(start = 8.dp)
            )
        }

        LazyColumn(Modifier.weight(1f)) {
            when (val l = level) {
                HomeLevel.Subjects -> {
                    item {
                        SectionTitle("五科复习")
                        if (Repo.catalog.modules.isEmpty()) {
                            EmptyHint("复习目录数据缺失，请检查 assets/review-catalog.json。")
                        }
                    }
                    // v9.1：五科卡片按宽度自适应列数（窄屏单列，其余双列），不写死固定列/像素
                    item {
                        BoxWithConstraints(Modifier.fillMaxWidth()) {
                            val cols = columnsForWidth(maxWidth)
                            Column {
                                subjectOrder().chunked(cols).forEach { rowSubjects ->
                                    Row(
                                        Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        rowSubjects.forEach { subject ->
                                            val mods = Repo.catalog.modules.filter { it.subject == subject }
                                            val points = mods.sumOf { it.points.size }
                                            androidx.compose.foundation.layout.Box(Modifier.weight(1f)) {
                                                SubjectCard(
                                                    name = subjectName(subject),
                                                    subtitle = "${mods.size} 模块 · $points 考点",
                                                    onClick = { level = HomeLevel.Books(subject) }
                                                )
                                            }
                                        }
                                        if (rowSubjects.size < cols) {
                                            Spacer(Modifier.weight(1f))
                                        }
                                    }
                                }
                            }
                        }
                    }
                    item {
                        SectionTitle("工具")
                        Row(
                            Modifier.fillMaxWidth().padding(horizontal = 12.dp),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Button(
                                onClick = { formulaOpen = !formulaOpen },
                                modifier = Modifier.weight(1f).height(48.dp)
                            ) { Text("公式搜索") }
                            Button(
                                onClick = { onNavigate("demos") },
                                modifier = Modifier.weight(1f).height(48.dp)
                            ) { Text("图形演示") }
                        }
                        Spacer(Modifier.height(8.dp))
                        Row(
                            Modifier.fillMaxWidth().padding(horizontal = 12.dp),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Button(
                                onClick = { onNavigate("browser") },
                                modifier = Modifier.weight(1f).height(48.dp)
                            ) { Text("浏览器") }
                            Button(
                                onClick = { plusOpen = !plusOpen },
                                modifier = Modifier.weight(1f).height(48.dp)
                            ) {
                                Icon(Icons.Filled.Add, contentDescription = null)
                                Text("拍照 / 相册")
                            }
                        }
                        if (plusOpen) {
                            Row(
                                Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp),
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Button(
                                    onClick = { plusOpen = false; startTakePhoto() },
                                    modifier = Modifier.weight(1f).height(48.dp)
                                ) {
                                    Icon(Icons.Filled.CameraAlt, contentDescription = null)
                                    Text("拍照")
                                }
                                Button(
                                    onClick = {
                                        plusOpen = false
                                        pickImage.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                                    },
                                    modifier = Modifier.weight(1f).height(48.dp)
                                ) {
                                    Icon(Icons.Filled.Image, contentDescription = null)
                                    Text("相册")
                                }
                            }
                        }
                        if (formulaOpen) {
                            Column(Modifier.padding(horizontal = 12.dp, vertical = 8.dp)) {
                                OutlinedTextField(
                                    value = formulaQuery,
                                    onValueChange = { formulaQuery = it },
                                    label = { Text("搜公式：如 等差数列 / 欧姆定律") },
                                    leadingIcon = { Icon(Icons.Filled.Search, contentDescription = null) },
                                    singleLine = true,
                                    modifier = Modifier.fillMaxWidth()
                                )
                                val hits = remember(formulaQuery) {
                                    val q = formulaQuery.trim()
                                    if (q.isEmpty()) Repo.formulas.take(20)
                                    else Repo.formulas.filter {
                                        it.name.contains(q) || it.topic.contains(q) || it.latex.contains(q) || it.subject.contains(q)
                                    }
                                }
                                Text(
                                    "共 ${Repo.formulas.size} 条公式，命中 ${hits.size} 条",
                                    style = MaterialTheme.typography.bodySmall,
                                    modifier = Modifier.padding(vertical = 6.dp)
                                )
                                hits.take(30).forEach { f ->
                                    Card(
                                        Modifier.fillMaxWidth().padding(vertical = 4.dp),
                                        colors = glassCardColors(),
                                        border = glassCardBorder()
                                    ) {
                                        Column(Modifier.padding(12.dp)) {
                                            Text(f.name, style = MaterialTheme.typography.titleSmall)
                                            // 独立公式真排版：分数横线只覆盖分子分母宽度、居中紧凑
                                            MathFormula(f.latex, fontSize = 18f)
                                            if (f.cond.isNotBlank()) LatexText("条件：${f.cond}", style = MaterialTheme.typography.bodySmall)
                                            if (f.note.isNotBlank()) LatexText(f.note, style = MaterialTheme.typography.bodySmall)
                                            Text("${f.topic} · ${subjectName(f.subject)}", style = MaterialTheme.typography.bodySmall)
                                        }
                                    }
                                }
                            }
                        }
                        Spacer(Modifier.height(24.dp))
                    }
                }
                is HomeLevel.Books -> {
                    val books = Repo.catalog.modules.filter { it.subject == l.subject }
                        .groupBy { Repo.catalog.bookOf(it) }
                    items(books.entries.toList()) { (book, mods) ->
                        LevelRow(
                            title = book,
                            subtitle = "${mods.size} 模块 · ${mods.sumOf { it.points.size }} 考点",
                            onClick = { level = HomeLevel.Chapters(l.subject, book) }
                        )
                    }
                    if (books.isEmpty()) item { EmptyHint("该科目暂无数据。") }
                }
                is HomeLevel.Chapters -> {
                    val chapters = Repo.catalog.modules
                        .filter { it.subject == l.subject && Repo.catalog.bookOf(it) == l.book }
                        .groupBy { Repo.catalog.chapterOf(it) }
                    items(chapters.entries.toList()) { (chapter, mods) ->
                        LevelRow(
                            title = chapter,
                            subtitle = "${mods.size} 模块 · ${mods.sumOf { it.points.size }} 考点",
                            onClick = { level = HomeLevel.Modules(l.subject, l.book, chapter) }
                        )
                    }
                    if (chapters.isEmpty()) item { EmptyHint("该册暂无章节数据。") }
                }
                is HomeLevel.Modules -> {
                    val mods = Repo.catalog.modules.filter {
                        it.subject == l.subject && Repo.catalog.bookOf(it) == l.book && Repo.catalog.chapterOf(it) == l.chapter
                    }
                    items(mods) { m ->
                        LevelRow(
                            title = m.name,
                            subtitle = "${m.points.size} 个考点 · ${m.frequency.ifBlank { "未标注频度" }}",
                            onClick = { level = HomeLevel.Detail(m.id) }
                        )
                    }
                    if (mods.isEmpty()) item { EmptyHint("该章节暂无模块数据。") }
                }
                is HomeLevel.Detail -> {
                    val m = Repo.catalog.modules.firstOrNull { it.id == l.moduleId }
                    item {
                        if (m == null) {
                            EmptyHint("未找到该模块（id=${l.moduleId}）。")
                        } else {
                            ModuleDetailContent(m)
                        }
                    }
                }
            }
        }
    }

        // 拍照解题全屏页（覆盖首页，返回即关闭）
        photoSolveUri?.let { uri ->
            Box(
                Modifier
                    .fillMaxSize()
                    .background(MaterialTheme.colorScheme.background)
            ) {
                PhotoSolveScreen(
                    imageUri = uri,
                    provider = savedApiProvider,
                    apiKey = savedApiKey,
                    model = savedApiModel,
                    onClose = { photoSolveUri = null }
                )
            }
        }

        cameraNote?.let { note ->
            AlertDialog(
                onDismissRequest = { cameraNote = null },
                title = { Text("无法使用相机") },
                text = { Text(note) },
                confirmButton = { TextButton(onClick = { cameraNote = null }) { Text("知道了") } }
            )
        }
    }
}

private fun subjectOrder(): List<String> = listOf("physics", "math", "chem", "bio", "geo")

fun subjectName(code: String): String = when (code) {
    "physics" -> "物理"
    "math" -> "数学"
    "chem" -> "化学"
    "bio" -> "生物"
    "geo" -> "地理"
    "物理" -> "物理"
    "数学" -> "数学"
    "化学" -> "化学"
    "生物" -> "生物"
    "地理" -> "地理"
    else -> code
}

private fun subjectOf(moduleId: Int): String =
    Repo.catalog.modules.firstOrNull { it.id == moduleId }?.subject ?: "physics"

private fun bookOf(moduleId: Int): String {
    val m = Repo.catalog.modules.firstOrNull { it.id == moduleId } ?: return "综合"
    return Repo.catalog.bookOf(m)
}

private fun chapterOf(moduleId: Int): String {
    val m = Repo.catalog.modules.firstOrNull { it.id == moduleId } ?: return "未分组"
    return Repo.catalog.chapterOf(m)
}

@Composable
private fun SubjectCard(name: String, subtitle: String, onClick: () -> Unit) {
    val scale by animateFloatAsState(
        targetValue = 1f,
        animationSpec = spring(stiffness = Spring.StiffnessMediumLow),
        label = "card"
    )
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp, vertical = 6.dp)
            .heightIn(min = 64.dp)
            .scale(scale)
            .clickable(onClick = onClick),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primaryContainer)
    ) {
        Column(Modifier.padding(16.dp)) {
            Text(name, style = MaterialTheme.typography.titleLarge)
            Text(subtitle, style = MaterialTheme.typography.bodyMedium)
        }
    }
}

@Composable
private fun LevelRow(title: String, subtitle: String, onClick: () -> Unit) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp, vertical = 5.dp)
            .heightIn(min = 56.dp)
            .clickable(onClick = onClick),
        colors = glassCardColors(),
        border = glassCardBorder()
    ) {
        Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium)
            Text(subtitle, style = MaterialTheme.typography.bodySmall)
        }
    }
}

// ---------- 模块详情：考点五段式（版式与网页版一致） ----------
// 每条二级考点点开即是五段式全文（网页版点开展开考点）；公式/关键词/考频保留在模块级。
@Composable
private fun ModuleDetailContent(m: CatalogModule) {
    val context = LocalContext.current
    var lessonsReady by remember { mutableStateOf(Repo.lessonsLoaded) }
    var expanded by remember { mutableStateOf(setOf<String>()) }

    LaunchedEffect(Unit) {
        Repo.loadLessons(context)
        lessonsReady = true
    }

    Column(Modifier.padding(16.dp)) {
        Text(m.name, style = MaterialTheme.typography.titleLarge)
        Spacer(Modifier.height(8.dp))
        Text("考点（${m.points.size}）", style = MaterialTheme.typography.titleMedium)
        Spacer(Modifier.height(8.dp))
        m.points.forEachIndexed { i, p ->
            val key = "${m.id}-${i + 1}"
            val isOpen = expanded.contains(key)
            Card(
                Modifier.fillMaxWidth().padding(vertical = 5.dp),
                colors = glassCardColors(),
                border = glassCardBorder()
            ) {
                Column(Modifier.padding(12.dp)) {
                    Row(
                        Modifier.fillMaxWidth().clickable {
                            expanded = if (isOpen) expanded - key else expanded + key
                        },
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(p.name, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
                        Icon(
                            Icons.Filled.KeyboardArrowDown,
                            contentDescription = if (isOpen) "收起" else "展开",
                            modifier = Modifier.rotate(if (isOpen) 180f else 0f)
                        )
                    }
                    if (!p.note.isNullOrBlank()) {
                        Text(p.note, style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(top = 2.dp))
                    }
                    if (isOpen) {
                        val lesson = Repo.lessonFor(m.id, i + 1)
                        if (lesson != null) {
                            LessonFivePart(lesson)
                        } else if (lessonsReady) {
                            Text(
                                "本考点五段式内容缺失（review-lessons.json 中无 $key）。",
                                style = MaterialTheme.typography.bodySmall,
                                color = Color(0xFFB3261E),
                                modifier = Modifier.padding(top = 12.dp)
                            )
                        } else {
                            Row(Modifier.padding(top = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                                CircularProgressIndicator(modifier = Modifier.size(20.dp))
                                Text("五段式内容加载中…", style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(start = 8.dp))
                            }
                        }
                    }
                }
            }
        }
        if (m.formulas.isNotEmpty()) {
            Spacer(Modifier.height(8.dp))
            Text("公式", style = MaterialTheme.typography.titleMedium)
            m.formulas.forEach { LatexText("· $it", style = MaterialTheme.typography.bodyMedium) }
        }
        if (m.keywords.isNotBlank()) {
            Spacer(Modifier.height(8.dp))
            Text("关键词：${m.keywords}", style = MaterialTheme.typography.bodyMedium)
        }
        if (m.frequency.isNotBlank()) {
            Text("考频：${m.frequency}", style = MaterialTheme.typography.bodyMedium)
        }
        Spacer(Modifier.height(12.dp))
        LinearProgressIndicator(progress = { 0f }, modifier = Modifier.fillMaxWidth())
        Text("本模块进度：未开始（进度统计随做题记录更新，v9.1 接入）", style = MaterialTheme.typography.bodySmall)
    }
}

// ---------- 考点五段式全文（版式与网页版 pointBodyHTML 一致） ----------
// 核心结论 → 推导过程/原理阐释（+理解技巧蓝框）→ 形象图示（SVG 图卡+图注）
// → 对应例题（可折叠解答+点评）→ 本节方程式（仅 210 条有）→ 易错提醒。
// 正文一律走 v9.1 原生 LaTeX 解析器 Latex.renderMixed，不露 LaTeX 源码。
@Composable
private fun LessonFivePart(lesson: ReviewLesson) {
    var showSolution by remember { mutableStateOf(false) }
    Column(
        Modifier.padding(top = 12.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        LessonSection("核心结论") {
            LatexText(lesson.conclusion)
        }
        LessonSection(lesson.stepsTitle) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                lesson.steps.forEach { LatexText(it) }
                Row(
                    Modifier.fillMaxWidth()
                        .background(Color(0x14007AFF), RoundedCornerShape(11.dp))
                        .padding(10.dp)
                ) {
                    Text("理解技巧：", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.primary)
                    LatexText(lesson.tip, modifier = Modifier.weight(1f))
                }
            }
        }
        LessonSection("形象图示") {
            Card(
                colors = CardDefaults.cardColors(containerColor = Color.White),
                border = glassCardBorder(),
                shape = RoundedCornerShape(12.dp)
            ) {
                Column {
                    FigureSvgView(lesson.figureSvg)
                    HorizontalDivider()
                    Text(
                        lesson.figureCaption,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(8.dp)
                    )
                }
            }
        }
        LessonSection("对应例题") {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                LatexText(lesson.example.q)
                TextButton(
                    onClick = { showSolution = !showSolution },
                    modifier = Modifier.height(40.dp)
                ) {
                    Text(
                        if (showSolution) "收起解答 ⌃" else "查看解答 ⌄",
                        color = MaterialTheme.colorScheme.primary,
                        fontWeight = FontWeight.SemiBold
                    )
                }
                if (showSolution) {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        lesson.example.sol.forEach { LatexText(it) }
                        Row {
                            Text("点评：", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.primary)
                            LatexText(lesson.example.comment, modifier = Modifier.weight(1f))
                        }
                    }
                }
            }
        }
        if (lesson.eqs.isNotEmpty()) {
            LessonSection("本节方程式") {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    lesson.eqs.forEach { e ->
                        LatexText(e.eq + (e.note?.let { "（$it）" } ?: ""))
                    }
                }
            }
        }
        Row(
            Modifier.fillMaxWidth()
                .background(Color(0x12FF3B30), RoundedCornerShape(11.dp))
                .padding(10.dp)
        ) {
            Text("易错提醒：", fontWeight = FontWeight.Bold)
            // 网页版渲染时去掉 pitfall 开头的“易错：”（标题已承担）
            LatexText(lesson.pitfall.removePrefix("易错："), modifier = Modifier.weight(1f))
        }
    }
}

@Composable
private fun LessonSection(label: String, content: @Composable () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(5.dp)) {
        Text(
            label,
            style = MaterialTheme.typography.labelLarge,
            fontWeight = FontWeight.Bold,
            color = MaterialTheme.colorScheme.primary
        )
        content()
    }
}

// ---------- 原始 SVG 图示渲染 ----------
// Compose 无法原生渲染 SVG：每展开一个考点只建一个 WebView 承载该考点的一张图
//（公式仍走原生 LaTeX 解析器，不用 WebView）。图卡白底（与网页版 .figbox 一致），
// 高度按 SVG viewBox 宽高比算出，不裁切、不拉伸；禁 JavaScript、禁交互。
@Composable
fun FigureSvgView(svg: String) {
    val height = remember(svg) { parseSvgHeight(svg) }
    val html = remember(svg) {
        "<html><head><meta name=\"viewport\" content=\"width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no\">" +
            "<style>html,body{margin:0;padding:0;background:#fff}svg{width:100%;height:auto;display:block}</style></head>" +
            "<body>$svg</body></html>"
    }
    AndroidView(
        factory = { ctx ->
            WebView(ctx).apply {
                isVerticalScrollBarEnabled = false
                isHorizontalScrollBarEnabled = false
                setBackgroundColor(android.graphics.Color.WHITE)
                settings.javaScriptEnabled = false
                setOnTouchListener { _, _ -> true }
                loadDataWithBaseURL(null, html, "text/html", "utf-8", null)
            }
        },
        modifier = Modifier.fillMaxWidth()
            .aspectRatio(320f / height)
            .background(Color.White)
    )
}

/** SVG viewBox 高（SVG 一律 320 宽）；解析失败默认 180。 */
private fun parseSvgHeight(svg: String): Float {
    // viewBox 任意宽（题图 360 / 考点图 320），归一到 320 宽的等效高
    val m = Regex("viewBox=\"[0-9.]+ [0-9.]+ ([0-9.]+) ([0-9.]+)\"").find(svg) ?: return 180f
    val w = m.groupValues[1].toFloatOrNull()?.takeIf { it > 0 } ?: return 180f
    val h = m.groupValues[2].toFloatOrNull()?.takeIf { it > 0 } ?: return 180f
    return h * 320f / w
}
