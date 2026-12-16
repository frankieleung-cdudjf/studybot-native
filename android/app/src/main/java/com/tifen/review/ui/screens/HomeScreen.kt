@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)

package com.tifen.review.ui.screens

import android.Manifest
import android.content.pm.PackageManager
import android.net.Uri
import android.webkit.WebView
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.animateIntAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Article
import androidx.compose.material.icons.filled.Biotech
import androidx.compose.material.icons.filled.Bolt
import androidx.compose.material.icons.filled.Calculate
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Functions
import androidx.compose.material.icons.filled.Image
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.List
import androidx.compose.material.icons.filled.MenuBook
import androidx.compose.material.icons.filled.Public
import androidx.compose.material.icons.filled.Science
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.ShowChart
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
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
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.tifen.review.data.CatalogModule
import com.tifen.review.data.Repo
import com.tifen.review.data.ReviewLesson
import com.tifen.review.data.Store
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.GlassCircleButton
import com.tifen.review.ui.GroupedCard
import com.tifen.review.ui.GroupedRow
import com.tifen.review.ui.Latex
import com.tifen.review.ui.LatexText
import com.tifen.review.ui.MathFormula
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.UiTokens
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import com.tifen.review.ui.pressable
import com.tifen.review.ui.uiSpring
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.absoluteValue
import kotlinx.coroutines.launch

// 首页精致化（线 C）：只参考参考视频的 UI/动画语言（渐变网格、玻璃圆钮、
// 问候大字、胶囊统计、双大数字、堆叠卡轮播+白色胶囊分页器、分组列表白卡、
// 统计柱状/占比条、弹簧动画），内容全部原创映射为学习主题
// （考点/题目/学科/工具），不照搬任何订阅/金额内容。业务逻辑与入口不变。

private sealed interface HomeLevel {
    data object Subjects : HomeLevel
    data class Books(val subject: String) : HomeLevel
    data class Chapters(val subject: String, val book: String) : HomeLevel
    data class Modules(val subject: String, val book: String, val chapter: String) : HomeLevel
    data class Detail(val moduleId: Int) : HomeLevel
}

private fun HomeLevel.depth(): Int = when (this) {
    HomeLevel.Subjects -> 0
    is HomeLevel.Books -> 1
    is HomeLevel.Chapters -> 2
    is HomeLevel.Modules -> 3
    is HomeLevel.Detail -> 4
}

private fun HomeLevel.stateKey(): String = when (this) {
    HomeLevel.Subjects -> "subjects"
    is HomeLevel.Books -> "books-$subject"
    is HomeLevel.Chapters -> "chapters-$subject-$book"
    is HomeLevel.Modules -> "modules-$subject-$book-$chapter"
    is HomeLevel.Detail -> "detail-$moduleId"
}

/** 学科视觉身份：渐变 + 图标 + 主色（深浅色共用，白字压渐变）。 */
private data class SubjectStyle(
    val code: String,
    val icon: ImageVector,
    val gradient: List<Color>,
    val accent: Color
)

private val subjectStyles = listOf(
    SubjectStyle("physics", Icons.Filled.Bolt, listOf(Color(0xFF2F6FED), Color(0xFF6D5DF6)), Color(0xFF2F6FED)),
    SubjectStyle("math", Icons.Filled.Calculate, listOf(Color(0xFF0E9F8A), Color(0xFF2F6FED)), Color(0xFF0E9F8A)),
    SubjectStyle("chem", Icons.Filled.Science, listOf(Color(0xFFE8833A), Color(0xFFE5484D)), Color(0xFFE8833A)),
    SubjectStyle("bio", Icons.Filled.Biotech, listOf(Color(0xFF30A46C), Color(0xFF0E9F8A)), Color(0xFF30A46C)),
    SubjectStyle("geo", Icons.Filled.Public, listOf(Color(0xFF8B5CF6), Color(0xFFD6569B)), Color(0xFF8B5CF6))
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(onNavigate: (String) -> Unit, onDetailChanged: (Boolean) -> Unit = {}) {
    val context = LocalContext.current
    var level by remember { mutableStateOf<HomeLevel>(HomeLevel.Subjects) }
    var formulaQuery by remember { mutableStateOf("") }
    var formulaOpen by remember { mutableStateOf(false) }
    var plusOpen by remember { mutableStateOf(false) }
    // v9.6 Lane 5：拍照/相册解题已接通在线接口（逻辑未动，仅入口版式精致化）。
    // v11：Uri 走 rememberSaveable（Uri 是 Parcelable，自动存 Bundle）——相机在前台时
    // 本进程被系统回收/重建，pendingPhotoUri 不丢，拍完能正确进解题页，
    // 不再出现「拍照没反应、只能改走相册」。
    var photoSolveUri by rememberSaveable { mutableStateOf<Uri?>(null) }
    var cameraNote by remember { mutableStateOf<String?>(null) }
    var pendingPhotoUri by rememberSaveable { mutableStateOf<Uri?>(null) }
    val savedApiKey by Store.apiKeyFlow(context).collectAsState(initial = "")
    val savedApiProvider by Store.apiProviderFlow(context).collectAsState(initial = "DeepSeek")
    val savedApiModel by Store.apiModelFlow(context).collectAsState(initial = "")
    // 各层级独立滚动位置：弹簧转场来回时不丢位置
    val listStates = remember { mutableMapOf<String, LazyListState>() }

    fun newPhotoUri(): Uri {
        val file = File(context.cacheDir, "photo-solve-${System.currentTimeMillis()}.jpg")
        return FileProvider.getUriForFile(context, "com.tifen.review.fileprovider", file)
    }

    // 拍照只走 TakePicture（系统相机实时拍，FileProvider 写 cacheDir）；
    // 相册只走下方 PickVisualMedia，两条路不混、不互相兜底。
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
    fun pickFromAlbum() {
        pickImage.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
    }

    // v9.2：屏内二级页与公式搜索面板展开时通知 MainNav 隐藏底部胶囊（逻辑未动）。
    LaunchedEffect(level, formulaOpen) {
        onDetailChanged(level != HomeLevel.Subjects || formulaOpen)
    }

    fun goBack() {
        level = when (val l = level) {
            is HomeLevel.Detail -> HomeLevel.Modules(subjectOf(l.moduleId), bookOf(l.moduleId), chapterOf(l.moduleId))
            is HomeLevel.Modules -> HomeLevel.Chapters(l.subject, l.book)
            is HomeLevel.Chapters -> HomeLevel.Books(l.subject)
            is HomeLevel.Books -> HomeLevel.Subjects
            HomeLevel.Subjects -> HomeLevel.Subjects
        }
    }
    BackHandler(enabled = level != HomeLevel.Subjects) { goBack() }

    Box(Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize()) {
            // ---- 顶栏：首页=头像+玻璃圆钮；二级页=玻璃返回钮+大标题 ----
            val detailModule = (level as? HomeLevel.Detail)?.let { d ->
                Repo.catalog.modules.firstOrNull { it.id == d.moduleId }
            }
            Row(
                Modifier.fillMaxWidth()
                    .padding(horizontal = UiTokens.screenPadding, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (level == HomeLevel.Subjects) {
                    Box(
                        Modifier.size(UiTokens.minTouch)
                            .shadow(8.dp, CircleShape, spotColor = Color.Black.copy(alpha = 0.15f))
                            .clip(CircleShape)
                            .background(
                                Brush.linearGradient(
                                    listOf(MaterialTheme.colorScheme.primary, Color(0xFF6D5DF6))
                                )
                            ),
                        contentAlignment = Alignment.Center
                    ) {
                        Text("S", color = Color.White, style = MaterialTheme.typography.titleLarge)
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text("StudyBot", style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.onBackground)
                        Text(
                            "新高考 · 五科复习",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                    GlassCircleButton(Icons.Filled.Search, "搜索", onClick = { onNavigate("search") })
                    Spacer(Modifier.width(10.dp))
                    GlassCircleButton(
                        Icons.Filled.Add, "拍照 / 相册",
                        onClick = { plusOpen = !plusOpen }
                    )
                } else {
                    GlassCircleButton(
                        Icons.AutoMirrored.Filled.ArrowBack, "返回",
                        onClick = { goBack() }
                    )
                    Spacer(Modifier.width(12.dp))
                    Text(
                        when (val currentLevel = level) {
                            HomeLevel.Subjects -> "StudyBot · 五科复习"
                            is HomeLevel.Books -> subjectName(currentLevel.subject)
                            is HomeLevel.Chapters -> currentLevel.book
                            is HomeLevel.Modules -> currentLevel.chapter
                            is HomeLevel.Detail -> detailModule?.let { "考点 ${it.id}·${it.name}" } ?: "考点详情"
                        },
                        style = MaterialTheme.typography.headlineSmall,
                        color = MaterialTheme.colorScheme.onBackground,
                        modifier = Modifier.weight(1f)
                    )
                }
            }

            // ＋ 菜单：只留拍照/相册两项（v8 首页“+”菜单规范），玻璃胶囊展开
            AnimatedVisibility(
                visible = plusOpen && level == HomeLevel.Subjects,
                enter = expandVertically(uiSpring()) + fadeIn(uiSpring()),
                exit = shrinkVertically(uiSpring()) + fadeOut(uiSpring())
            ) {
                Row(
                    Modifier.fillMaxWidth()
                        .padding(horizontal = UiTokens.screenPadding, vertical = 4.dp),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    GlassCapsuleButton(
                        icon = Icons.Filled.CameraAlt, label = "拍照",
                        modifier = Modifier.weight(1f),
                        onClick = { plusOpen = false; startTakePhoto() }
                    )
                    GlassCapsuleButton(
                        icon = Icons.Filled.Image, label = "相册",
                        modifier = Modifier.weight(1f),
                        onClick = { plusOpen = false; pickFromAlbum() }
                    )
                }
            }

            // ---- 层级转场：前进左滑、返回右滑，弹簧 + 淡入淡出 ----
            AnimatedContent(
                targetState = level,
                transitionSpec = {
                    val forward = targetState.depth() >= initialState.depth()
                    val dir = if (forward) 1 else -1
                    (slideInHorizontally(uiSpring()) { it / 4 * dir } + fadeIn(uiSpring())) togetherWith
                        (slideOutHorizontally(uiSpring()) { -it / 4 * dir } + fadeOut(uiSpring()))
                },
                label = "home-level",
                modifier = Modifier.weight(1f)
            ) { current ->
                LazyColumn(
                    state = listStates.getOrPut(current.stateKey()) { LazyListState() },
                    modifier = Modifier.fillMaxSize(),
                    // 底部净空避开悬浮胶囊 Tab（详情层 Tab 隐藏时只是末尾留白）
                    contentPadding = PaddingValues(bottom = UiTokens.tabBarClearance)
                ) {
                    when (val l = current) {
                        HomeLevel.Subjects -> {
                            item {
                                HomeHero(
                                    onSubject = { level = HomeLevel.Books(it) }
                                )
                            }
                            item {
                                ToolsSection(
                                    formulaOpen = formulaOpen,
                                    formulaQuery = formulaQuery,
                                    onFormulaQuery = { formulaQuery = it },
                                    onToggleFormula = { formulaOpen = !formulaOpen },
                                    onNavigate = onNavigate,
                                    onTakePhoto = { startTakePhoto() },
                                    onPickAlbum = { pickFromAlbum() }
                                )
                                Spacer(Modifier.height(36.dp))
                            }
                        }
                        is HomeLevel.Books -> {
                            val books = Repo.catalog.modules.filter { it.subject == l.subject }
                                .groupBy { Repo.catalog.bookOf(it) }
                            item {
                                LevelGroupedList(
                                    rows = books.entries.map { (book, mods) ->
                                        Triple(book, "${mods.size} 模块 · ${mods.sumOf { it.points.size }} 考点", book)
                                    },
                                    icon = Icons.Filled.MenuBook
                                ) { book -> level = HomeLevel.Chapters(l.subject, book) }
                            }
                            if (books.isEmpty()) item { EmptyHint("该科目暂无数据。") }
                        }
                        is HomeLevel.Chapters -> {
                            val chapters = Repo.catalog.modules
                                .filter { it.subject == l.subject && Repo.catalog.bookOf(it) == l.book }
                                .groupBy { Repo.catalog.chapterOf(it) }
                            item {
                                LevelGroupedList(
                                    rows = chapters.entries.map { (chapter, mods) ->
                                        Triple(chapter, "${mods.size} 模块 · ${mods.sumOf { it.points.size }} 考点", chapter)
                                    },
                                    icon = Icons.Filled.List
                                ) { chapter -> level = HomeLevel.Modules(l.subject, l.book, chapter) }
                            }
                            if (chapters.isEmpty()) item { EmptyHint("该册暂无章节数据。") }
                        }
                        is HomeLevel.Modules -> {
                            val mods = Repo.catalog.modules.filter {
                                it.subject == l.subject && Repo.catalog.bookOf(it) == l.book &&
                                    Repo.catalog.chapterOf(it) == l.chapter
                            }
                            item {
                                LevelGroupedList(
                                    rows = mods.map { m ->
                                        Triple(
                                            m.name,
                                            "${m.points.size} 个考点 · ${m.frequency.ifBlank { "未标注频度" }}",
                                            m.id.toString()
                                        )
                                    },
                                    icon = Icons.Filled.Article
                                ) { id -> level = HomeLevel.Detail(id.toInt()) }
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
        }

        // 拍照解题全屏页（覆盖首页，返回即关闭）— 淡入上滑转场
        AnimatedVisibility(
            visible = photoSolveUri != null,
            enter = fadeIn(uiSpring()),
            exit = fadeOut(uiSpring())
        ) {
            photoSolveUri?.let { uri ->
                Box(
                    Modifier.fillMaxSize()
                        .background(MaterialTheme.colorScheme.background)
                ) {
                    PhotoSolveScreen(
                        imageUri = uri,
                        provider = savedApiProvider,
                        apiKey = savedApiKey,
                        model = savedApiModel,
                        onClose = { photoSolveUri = null },
                        // v11 再拍一页：关结果页后立刻重新拉起相机（TakePicture）
                        onRetakePhoto = {
                            photoSolveUri = null
                            startTakePhoto()
                        }
                    )
                }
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

/** 玻璃胶囊按钮（＋菜单/工具快捷入口）。 */
@Composable
private fun GlassCapsuleButton(
    icon: ImageVector,
    label: String,
    modifier: Modifier = Modifier,
    onClick: () -> Unit
) {
    Row(
        modifier = modifier
            .heightIn(min = UiTokens.minTouch)
            .shadow(6.dp, CircleShape, spotColor = Color.Black.copy(alpha = 0.10f))
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.88f))
            .pressable(onClick)
            .padding(horizontal = 16.dp, vertical = 12.dp),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.onSurface, modifier = Modifier.size(20.dp))
        Spacer(Modifier.width(8.dp))
        Text(label, style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurface, maxLines = 1)
    }
}

/** 统计胶囊（只展示真实学习数据，非按钮语义）。 */
@Composable
private fun StatCapsule(text: String, dotColor: Color) {
    Row(
        Modifier
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.85f))
            .padding(horizontal = 12.dp, vertical = 7.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(Modifier.size(7.dp).clip(CircleShape).background(dotColor))
        Spacer(Modifier.width(7.dp))
        Text(text, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurface)
    }
}

/** 计数大数字：入场滚动计数（tween，不回弹过冲）。 */
@Composable
private fun BigNumber(value: Int, label: String, modifier: Modifier = Modifier) {
    val animated by animateIntAsState(
        targetValue = value,
        animationSpec = tween(durationMillis = 900),
        label = "big-number"
    )
    Column(modifier) {
        Text(
            if (value > 0) "%,d".format(animated) else "—",
            style = MaterialTheme.typography.displayMedium,
            color = MaterialTheme.colorScheme.onBackground,
            maxLines = 1
        )
        Text(
            label,
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

/**
 * 首页主体：问候大字 → 胶囊统计 → 双大数字 → 堆叠卡轮播（白色胶囊分页器）
 * → 学科分组列表 → 考点分布（柱状 + 占比条）。全部为真实学习数据。
 */
@Composable
private fun HomeHero(onSubject: (String) -> Unit) {
    val modules = Repo.catalog.modules
    val totalPoints = remember(modules) { modules.sumOf { it.points.size } }
    val totalQuestions = remember {
        Repo.structuredPapers.values.sumOf { it.questions.size } +
            Repo.mockPapers.values.sumOf { it.questions.size }
    }
    val paperCount = remember { Repo.papers.count { it.kind == "paper" } }
    val greeting = remember {
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        when {
            hour < 6 -> "夜深了"
            hour < 9 -> "早上好"
            hour < 12 -> "上午好"
            hour < 14 -> "中午好"
            hour < 18 -> "下午好"
            else -> "晚上好"
        }
    }
    val dateText = remember {
        SimpleDateFormat("M月d日 EEEE", Locale.CHINA).format(Calendar.getInstance().time)
    }

    Column {
        // 问候大字
        Column(
            Modifier.padding(
                start = UiTokens.screenPadding, end = UiTokens.screenPadding, top = 14.dp
            )
        ) {
            Text(
                dateText,
                style = MaterialTheme.typography.labelLarge,
                color = MaterialTheme.colorScheme.primary
            )
            Text(
                "$greeting，今天攻克哪一科？",
                style = MaterialTheme.typography.displaySmall,
                color = MaterialTheme.colorScheme.onBackground,
                modifier = Modifier.padding(top = 4.dp)
            )
            Spacer(Modifier.height(14.dp))
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                StatCapsule("$totalPoints 考点 · 五科", MaterialTheme.colorScheme.primary)
                if (paperCount > 0) {
                    StatCapsule("$paperCount 套试卷", MaterialTheme.colorScheme.tertiary)
                }
            }
            Spacer(Modifier.height(22.dp))
            // 双大数字
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.Top) {
                BigNumber(totalPoints, "二级考点", Modifier.weight(1f))
                BigNumber(totalQuestions, "入库题目（真题+模拟）", Modifier.weight(1f))
            }
        }

        if (modules.isEmpty()) {
            EmptyHint("复习目录数据缺失，请检查 assets/review-catalog.json。")
            return@Column
        }

        // 堆叠卡轮播
        SectionTitle("五科复习")
        SubjectCarousel(onSubject = onSubject)

        // 学科分组列表
        SectionTitle("全部学科")
        Box(Modifier.padding(horizontal = UiTokens.screenPadding)) {
            GroupedCard {
                subjectStyles.forEachIndexed { index, style ->
                    val mods = modules.filter { it.subject == style.code }
                    GroupedRow(
                        title = subjectName(style.code),
                        subtitle = "${mods.size} 模块 · ${mods.sumOf { it.points.size }} 考点",
                        icon = style.icon,
                        iconContainer = style.accent.copy(alpha = 0.14f),
                        iconTint = style.accent,
                        showDivider = index != subjectStyles.lastIndex,
                        onClick = { onSubject(style.code) }
                    )
                }
            }
        }

        // 考点分布：柱状 + 占比条
        SectionTitle("考点分布")
        SubjectDistribution()
    }
}

/** 堆叠卡轮播：横滑切换，非当前卡缩小/下沉/微旋，白色胶囊分页器。 */
@Composable
private fun SubjectCarousel(onSubject: (String) -> Unit) {
    val pagerState = rememberPagerState(pageCount = { subjectStyles.size })
    val scope = rememberCoroutineScope()
    Column {
        HorizontalPager(
            state = pagerState,
            contentPadding = PaddingValues(horizontal = UiTokens.screenPadding),
            pageSpacing = 12.dp,
            beyondViewportPageCount = 2,
            modifier = Modifier.fillMaxWidth()
        ) { page ->
            val style = subjectStyles[page]
            val mods = Repo.catalog.modules.filter { it.subject == style.code }
            val offset = pagerState.getOffsetDistanceInPages(page).absoluteValue
            Box(
                Modifier.fillMaxWidth()
                    .heightIn(min = 196.dp)
                    .graphicsLayer {
                        val scale = 1f - offset.coerceIn(0f, 1f) * 0.07f
                        scaleX = scale
                        scaleY = scale
                        translationY = offset.coerceIn(0f, 1f) * 14f
                        rotationZ = pagerState.getOffsetDistanceInPages(page) * -1.2f
                        alpha = 1f - offset.coerceIn(0f, 1f) * 0.25f
                    }
                    .shadow(
                        16.dp, RoundedCornerShape(UiTokens.stackRadius),
                        spotColor = style.accent.copy(alpha = 0.35f)
                    )
                    .clip(RoundedCornerShape(UiTokens.stackRadius))
                    .background(Brush.linearGradient(style.gradient))
                    .pressable { onSubject(style.code) }
            ) {
                // 装饰色晕（原创几何，不承载信息）
                Box(
                    Modifier.size(190.dp)
                        .offset(x = 190.dp, y = (-70).dp)
                        .clip(CircleShape)
                        .background(Color.White.copy(alpha = 0.14f))
                )
                Box(
                    Modifier.size(120.dp)
                        .offset(x = 250.dp, y = 90.dp)
                        .clip(CircleShape)
                        .background(Color.White.copy(alpha = 0.10f))
                )
                Column(Modifier.fillMaxSize().padding(22.dp)) {
                    Box(
                        Modifier.size(46.dp).clip(CircleShape)
                            .background(Color.White.copy(alpha = 0.22f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            style.icon, contentDescription = null,
                            tint = Color.White, modifier = Modifier.size(24.dp)
                        )
                    }
                    Spacer(Modifier.weight(1f))
                    Text(
                        subjectName(style.code),
                        color = Color.White,
                        style = MaterialTheme.typography.displaySmall
                    )
                    Text(
                        "${mods.size} 模块 · ${mods.sumOf { it.points.size }} 考点",
                        color = Color.White.copy(alpha = 0.88f),
                        style = MaterialTheme.typography.bodyMedium
                    )
                    Spacer(Modifier.height(12.dp))
                    Row(
                        Modifier.clip(CircleShape).background(Color.White)
                            .padding(horizontal = 14.dp, vertical = 7.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            "进入复习",
                            color = style.accent,
                            style = MaterialTheme.typography.labelLarge
                        )
                        Icon(
                            Icons.AutoMirrored.Filled.KeyboardArrowRight,
                            contentDescription = null,
                            tint = style.accent,
                            modifier = Modifier.size(17.dp)
                        )
                    }
                }
            }
        }
        Spacer(Modifier.height(14.dp))
        // 白色胶囊分页器（深色下为深灰胶囊），点按可跳页
        Row(
            Modifier.align(Alignment.CenterHorizontally)
                .shadow(6.dp, CircleShape, spotColor = Color.Black.copy(alpha = 0.10f))
                .clip(CircleShape)
                .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.92f))
                .padding(horizontal = 10.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            subjectStyles.forEachIndexed { index, style ->
                val selected = pagerState.currentPage == index
                val width by animateFloatAsState(
                    targetValue = if (selected) 22f else 7f,
                    animationSpec = spring(
                        dampingRatio = 0.7f, stiffness = Spring.StiffnessMedium
                    ),
                    label = "pager-dot"
                )
                Box(
                    Modifier.width(width.dp).height(7.dp)
                        .clip(CircleShape)
                        .background(
                            if (selected) style.accent
                            else MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.35f)
                        )
                        .clickable {
                            scope.launch {
                                pagerState.animateScrollToPage(
                                    index,
                                    animationSpec = spring(
                                        dampingRatio = 0.85f,
                                        stiffness = Spring.StiffnessMediumLow
                                    )
                                )
                            }
                        }
                )
            }
        }
    }
}

/** 考点分布：各科柱状条（弹簧生长）+ 占比条 + 图例。 */
@Composable
private fun SubjectDistribution() {
    val counts = remember {
        subjectStyles.map { style ->
            style to Repo.catalog.modules
                .filter { it.subject == style.code }.sumOf { it.points.size }
        }
    }
    val maxCount = counts.maxOfOrNull { it.second }?.coerceAtLeast(1) ?: 1
    val total = counts.sumOf { it.second }.coerceAtLeast(1)
    Box(Modifier.padding(horizontal = UiTokens.screenPadding)) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(UiTokens.groupRadius),
            colors = glassCardColors(),
            border = glassCardBorder(),
            elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
        ) {
            Column(
                Modifier.padding(20.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                counts.forEach { (style, count) ->
                    val fraction by animateFloatAsState(
                        targetValue = count.toFloat() / maxCount,
                        animationSpec = spring(
                            dampingRatio = 0.9f, stiffness = Spring.StiffnessLow
                        ),
                        label = "dist-bar"
                    )
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            subjectName(style.code),
                            style = MaterialTheme.typography.labelLarge,
                            modifier = Modifier.widthIn(min = 40.dp)
                        )
                        Box(
                            Modifier.weight(1f).height(10.dp)
                                .clip(CircleShape)
                                .background(MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Box(
                                Modifier.fillMaxWidth(fraction.coerceIn(0f, 1f))
                                    .height(10.dp)
                                    .clip(CircleShape)
                                    .background(Brush.horizontalGradient(style.gradient))
                            )
                        }
                        Text(
                            "$count",
                            style = MaterialTheme.typography.labelMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.widthIn(min = 44.dp).padding(start = 8.dp)
                        )
                    }
                }
                Spacer(Modifier.height(2.dp))
                // 占比条
                Row(
                    Modifier.fillMaxWidth().height(14.dp).clip(CircleShape),
                    horizontalArrangement = Arrangement.spacedBy(2.dp)
                ) {
                    counts.forEach { (style, count) ->
                        if (count > 0) {
                            Box(
                                Modifier.weight(count.toFloat())
                                    .height(14.dp)
                                    .background(style.accent)
                            )
                        }
                    }
                }
                Row(Modifier.fillMaxWidth()) {
                    counts.forEach { (style, count) ->
                        Row(
                            Modifier.weight(1f),
                            horizontalArrangement = Arrangement.Center,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Box(
                                Modifier.size(7.dp).clip(CircleShape)
                                    .background(style.accent)
                            )
                            Spacer(Modifier.width(4.dp))
                            Text(
                                "${subjectName(style.code)} ${count * 100 / total}%",
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }
        }
    }
}

/** 工具分组列表 + 公式搜索展开面板（入口与逻辑与原版一致）。 */
@Composable
private fun ToolsSection(
    formulaOpen: Boolean,
    formulaQuery: String,
    onFormulaQuery: (String) -> Unit,
    onToggleFormula: () -> Unit,
    onNavigate: (String) -> Unit,
    onTakePhoto: () -> Unit,
    onPickAlbum: () -> Unit
) {
    SectionTitle("工具")
    Box(Modifier.padding(horizontal = UiTokens.screenPadding)) {
        GroupedCard {
            GroupedRow(
                title = "公式搜索",
                subtitle = "按名称/专题查基础公式",
                icon = Icons.Filled.Functions,
                trailingText = "${Repo.formulas.size} 条",
                onClick = onToggleFormula
            )
            GroupedRow(
                title = "图形演示",
                subtitle = "函数与物理/化学动态模型",
                icon = Icons.Filled.ShowChart,
                iconContainer = MaterialTheme.colorScheme.tertiaryContainer,
                iconTint = MaterialTheme.colorScheme.onTertiaryContainer,
                trailingText = "${Repo.demos.size} 个",
                onClick = { onNavigate("demos") }
            )
            GroupedRow(
                title = "浏览器",
                subtitle = "内置浏览器，收藏与历史",
                icon = Icons.Filled.Language,
                iconContainer = MaterialTheme.colorScheme.secondaryContainer,
                iconTint = MaterialTheme.colorScheme.onSecondaryContainer,
                onClick = { onNavigate("browser") }
            )
            GroupedRow(
                title = "拍照",
                subtitle = "拍照识别解题",
                icon = Icons.Filled.CameraAlt,
                onClick = onTakePhoto
            )
            GroupedRow(
                title = "相册",
                subtitle = "从相册选择图片识别解题",
                icon = Icons.Filled.Image,
                showDivider = false,
                onClick = onPickAlbum
            )
        }
    }
    AnimatedVisibility(
        visible = formulaOpen,
        enter = expandVertically(uiSpring()) + fadeIn(uiSpring()),
        exit = shrinkVertically(uiSpring()) + fadeOut(uiSpring())
    ) {
        Column(
            Modifier.padding(
                horizontal = UiTokens.screenPadding, vertical = 12.dp
            )
        ) {
            OutlinedTextField(
                value = formulaQuery,
                onValueChange = onFormulaQuery,
                label = { Text("搜公式：如 等差数列 / 欧姆定律") },
                leadingIcon = { Icon(Icons.Filled.Search, contentDescription = null) },
                singleLine = true,
                shape = RoundedCornerShape(16.dp),
                modifier = Modifier.fillMaxWidth()
            )
            val hits = remember(formulaQuery) {
                val q = formulaQuery.trim()
                if (q.isEmpty()) Repo.formulas
                else Repo.formulas.filter {
                    it.name.contains(q) || it.topic.contains(q) ||
                        it.latex.contains(q) || it.subject.contains(q)
                }
            }
            var formulaVisible by remember(formulaQuery) { mutableStateOf(30) }
            Text(
                "共 ${Repo.formulas.size} 条公式，命中 ${hits.size} 条（已显示 ${minOf(formulaVisible, hits.size)} 条）",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(vertical = 8.dp)
            )
            hits.take(formulaVisible).forEach { f ->
                Card(
                    Modifier.fillMaxWidth().padding(vertical = 4.dp),
                    shape = RoundedCornerShape(UiTokens.cardRadius),
                    colors = glassCardColors(),
                    border = glassCardBorder()
                ) {
                    Column(Modifier.padding(UiTokens.cardPadding)) {
                        Text(f.name, style = MaterialTheme.typography.titleSmall)
                        // 独立公式真排版：分数横线只覆盖分子分母宽度、居中紧凑
                        MathFormula(f.latex, fontSize = 18f)
                        if (f.cond.isNotBlank()) {
                            LatexText("条件：${f.cond}", style = MaterialTheme.typography.bodySmall)
                        }
                        if (f.note.isNotBlank()) {
                            LatexText(f.note, style = MaterialTheme.typography.bodySmall)
                        }
                        Text(
                            "${f.topic} · ${subjectName(f.subject)}",
                            style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }
            if (formulaVisible < hits.size) {
                TextButton(onClick = { formulaVisible += 30 }, modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp)) {
                    Text("加载更多公式（还剩 ${hits.size - formulaVisible} 条）")
                }
            }
        }
    }
}

/** 二级层级（册/章节/模块）分组列表：整组一张白卡。 */
@Composable
private fun LevelGroupedList(
    rows: List<Triple<String, String, String>>,
    icon: ImageVector,
    onRow: (String) -> Unit
) {
    if (rows.isEmpty()) return
    Box(
        Modifier.padding(
            start = UiTokens.screenPadding, end = UiTokens.screenPadding,
            top = 6.dp, bottom = 28.dp
        )
    ) {
        GroupedCard {
            rows.forEachIndexed { index, (title, subtitle, key) ->
                GroupedRow(
                    title = title,
                    subtitle = subtitle,
                    icon = icon,
                    showDivider = index != rows.lastIndex,
                    onClick = { onRow(key) }
                )
            }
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

    Column(Modifier.padding(horizontal = UiTokens.screenPadding, vertical = 8.dp)) {
        Text(m.name, style = MaterialTheme.typography.headlineMedium, color = MaterialTheme.colorScheme.onBackground)
        Spacer(Modifier.height(8.dp))
        Text("考点（${m.points.size}）", style = MaterialTheme.typography.titleMedium)
        Spacer(Modifier.height(8.dp))
        m.points.forEachIndexed { i, p ->
            val key = "${m.id}-${i + 1}"
            val isOpen = expanded.contains(key)
            Card(
                Modifier.fillMaxWidth().padding(vertical = 5.dp),
                shape = RoundedCornerShape(UiTokens.groupRadius),
                colors = glassCardColors(),
                border = glassCardBorder(),
                elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
            ) {
                Column(Modifier.padding(UiTokens.cardPadding)) {
                    val chevronRotation by animateFloatAsState(
                        targetValue = if (isOpen) 180f else 0f,
                        animationSpec = uiSpring(),
                        label = "point-chevron"
                    )
                    Row(
                        Modifier.fillMaxWidth().heightIn(min = UiTokens.minTouch).clickable {
                            expanded = if (isOpen) expanded - key else expanded + key
                        },
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(p.name, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.weight(1f))
                        Icon(
                            Icons.Filled.KeyboardArrowDown,
                            contentDescription = if (isOpen) "收起" else "展开",
                            tint = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.rotate(chevronRotation)
                        )
                    }
                    if (!p.note.isNullOrBlank()) {
                        LatexText(p.note, style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(top = 2.dp))
                    }
                    AnimatedVisibility(
                        visible = isOpen,
                        enter = expandVertically(uiSpring()) + fadeIn(uiSpring()),
                        exit = shrinkVertically(uiSpring()) + fadeOut(uiSpring())
                    ) {
                        val lesson = Repo.lessonFor(m.id, i + 1)
                        if (lesson != null) {
                            LessonFivePart(lesson)
                        } else if (lessonsReady) {
                            Text(
                                "本考点五段式内容缺失（review-lessons.json 中无 $key）。",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.error,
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
            LatexText("关键词：${m.keywords}", style = MaterialTheme.typography.bodyMedium)
        }
        if (m.frequency.isNotBlank()) {
            LatexText("考频：${m.frequency}", style = MaterialTheme.typography.bodyMedium)
        }
        Spacer(Modifier.height(12.dp))
        LinearProgressIndicator(
            progress = { 0f },
            modifier = Modifier.fillMaxWidth().height(6.dp).clip(CircleShape),
            trackColor = MaterialTheme.colorScheme.surfaceVariant
        )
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
                        .background(MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.55f), RoundedCornerShape(14.dp))
                        .padding(12.dp)
                ) {
                    Text("理解技巧：", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.primary)
                    LatexText(lesson.tip, modifier = Modifier.weight(1f))
                }
            }
        }
        LessonSection("形象图示") {
            Card(
                // 图卡恒白底（SVG 黑线需白底，深浅色一致）；内容色必须与之配对，
                // 否则深色下图注为浅灰字压白底不可读。
                colors = CardDefaults.cardColors(containerColor = Color.White, contentColor = Color(0xFF1A2333)),
                border = glassCardBorder(),
                shape = RoundedCornerShape(16.dp)
            ) {
                Column {
                    FigureSvgView(lesson.figureSvg)
                    HorizontalDivider()
                    Text(
                        lesson.figureCaption,
                        style = MaterialTheme.typography.bodySmall,
                        color = Color(0xFF5A6474),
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
                    modifier = Modifier.heightIn(min = 40.dp)
                ) {
                    Text(
                        if (showSolution) "收起解答 ⌃" else "查看解答 ⌄",
                        color = MaterialTheme.colorScheme.primary,
                        fontWeight = FontWeight.SemiBold
                    )
                }
                AnimatedVisibility(
                    visible = showSolution,
                    enter = expandVertically(uiSpring()) + fadeIn(uiSpring()),
                    exit = shrinkVertically(uiSpring()) + fadeOut(uiSpring())
                ) {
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
                .background(MaterialTheme.colorScheme.errorContainer.copy(alpha = 0.55f), RoundedCornerShape(14.dp))
                .padding(12.dp)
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
        // 图示标注走公式规范：SVG <text> 内容经 renderMixed 归一
        // （½→¹⁄₂、1/2→¹⁄₂、log_2→log₂、x^2→x²），单行标注不撑破图面
        val normalizedSvg = Regex("(<text\\b[^>]*>)([^<]*)(</text>)").replace(svg) { m ->
            val content = Latex.renderMixed(m.groupValues[2])
                .replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
            m.groupValues[1] + content + m.groupValues[3]
        }
        "<html><head><meta name=\"viewport\" content=\"width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no\">" +
            "<style>html,body{margin:0;padding:0;background:#fff}svg{width:100%;height:auto;display:block}</style></head>" +
            "<body>$normalizedSvg</body></html>"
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
