package com.tifen.review

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Spring
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Book
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.List
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.tifen.review.data.Repo
import com.tifen.review.data.Store
import com.tifen.review.ui.GlassBackgroundBox
import com.tifen.review.ui.pageSpring
import com.tifen.review.ui.uiSpring
import com.tifen.review.ui.LoadingView
import com.tifen.review.ui.glassNavBarContainerColor
import com.tifen.review.ui.glassNavIndicatorColor
import com.tifen.review.ui.screens.BrowserScreen
import com.tifen.review.ui.screens.CollectIngestScreen
import com.tifen.review.ui.screens.DemoScreen
import com.tifen.review.ui.screens.ExamScreen
import com.tifen.review.ui.screens.ExerciseScreen
import com.tifen.review.ui.screens.HomeScreen
import com.tifen.review.ui.screens.PdfViewerScreen
import com.tifen.review.ui.screens.ProfileScreen
import com.tifen.review.ui.screens.SearchScreen
import com.tifen.review.ui.screens.SettingsScreen
import com.tifen.review.ui.screens.TextbookScreen
import com.tifen.review.ui.theme.AppearanceMode
import com.tifen.review.ui.theme.StudyBotTheme
import kotlinx.coroutines.delay

data class Tab(val route: String, val label: String, val icon: ImageVector)

/** v9.2：胶囊底部与系统导航栏的间距（8~12dp 规范内取 10dp），与 iOS 的 tabBarBottomGap 同值。 */
private val bottomBarGap = 10.dp

private val TABS = listOf(
    Tab("home", "首页", Icons.Filled.Home),
    Tab("exercises", "习题", Icons.Filled.List),
    Tab("textbook", "教材", Icons.Filled.Book),
    Tab("search", "搜索", Icons.Filled.Search),
    Tab("profile", "我的", Icons.Filled.Person)
)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // 系统开屏：冷启动首帧只许是开屏（蓝色底 + StudyBot），不闪旧网页版蓝页。
        val splash = installSplashScreen()
        var loading by mutableStateOf(true)
        splash.setKeepOnScreenCondition { loading }
        super.onCreate(savedInstanceState)
        setContent {
            // 外观三档：DataStore 持久化，默认跟随系统；首帧未读到前按系统渲染开屏，
            // 读到后整棵树（含玻璃背景/状态栏图标）一起切换，不闪错色首页。
            val appearanceRaw by Store.appearanceFlow(this).collectAsState(initial = null)
            val systemDark = isSystemInDarkTheme()
            val appearance = AppearanceMode.fromStorage(appearanceRaw)
            val darkTheme = appearance.resolveDark(systemDark)
            val view = LocalView.current
            SideEffect {
                val window = (view.context as? android.app.Activity)?.window
                if (window != null) {
                    val controller = WindowCompat.getInsetsController(window, view)
                    controller.isAppearanceLightStatusBars = !darkTheme
                    controller.isAppearanceLightNavigationBars = !darkTheme
                }
            }
            StudyBotTheme(mode = appearance, darkTheme = darkTheme) {
                var dataReady by remember { mutableStateOf(false) }
                var showSplash by remember { mutableStateOf(true) }
                val context = LocalContext.current

                // 权限提前申请：相机（拍照解题）+ 通知（下载完成提醒，Android 13+）
                val permissionLauncher = rememberLauncherForActivityResult(
                    ActivityResultContracts.RequestMultiplePermissions()
                ) { /* 用户拒绝也不阻塞使用；拍照时再提示 */ }
                LaunchedEffect(Unit) {
                    val needed = mutableListOf<String>()
                    if (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                        needed += Manifest.permission.CAMERA
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                        ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        needed += Manifest.permission.POST_NOTIFICATIONS
                    }
                    if (needed.isNotEmpty()) permissionLauncher.launch(needed.toTypedArray())
                    Repo.load(context)
                    dataReady = true
                    loading = false
                    delay(1000) // Compose 开屏：Logo 缩放淡入约 1.0s 再过渡首页
                    showSplash = false
                }

                if (showSplash) {
                    SplashContent(isDark = darkTheme)
                } else if (!dataReady) {
                    LoadingView("正在加载复习数据…")
                } else {
                    MainNav(isDark = darkTheme)
                }
            }
        }
    }
}

/** Compose 开屏：StudyBot Logo 缩放淡入（弹簧动画），约 1.0s 后过渡首页。 */
@Composable
private fun SplashContent(isDark: Boolean) {
    val scale by animateFloatAsState(
        targetValue = 1f,
        animationSpec = spring(stiffness = Spring.StiffnessLow, dampingRatio = Spring.DampingRatioMediumBouncy),
        label = "splash-scale"
    )
    val alpha by animateFloatAsState(targetValue = 1f, animationSpec = spring(stiffness = Spring.StiffnessLow), label = "splash-alpha")
    // 开屏与全 App 同语言：渐变网格底 + 大字 Logo（弹簧缩放淡入，时长逻辑未动）
    GlassBackgroundBox(isDark = isDark) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    "StudyBot",
                    style = MaterialTheme.typography.displayLarge,
                    color = MaterialTheme.colorScheme.onBackground,
                    modifier = Modifier.scale(scale).alpha(alpha)
                )
                Text(
                    "新高考 · 五科复习",
                    style = MaterialTheme.typography.bodyLarge,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.alpha(alpha).padding(top = 8.dp)
                )
            }
        }
    }
}

@Composable
private fun MainNav(isDark: Boolean) {
    val navController = rememberNavController()
    val backStack by navController.currentBackStackEntryAsState()
    val currentRoute = backStack?.destination?.route
    // v9.2：首页的册/章节/模块/考点详情与公式搜索是屏内层级（仍在 "home" 路由内，
    // 不走 NavHost），须由 HomeScreen 上报，详情展开时同样隐藏底部胶囊；
    // 回到五科首页（或公式面板收起）时恢复。路由级详情页（demos/browser/settings/
    // exam/pdf）本来就不在 TABS 内，已由路由判断隐藏。
    var homeDetailOpen by remember { mutableStateOf(false) }
    val showBottomBar = TABS.any { it.route == currentRoute } && !homeDetailOpen

    // v9.1：底层铺玻璃渐变背景（与 v8.3 / iOS 同款色值），半透明胶囊与卡片有东西可透。
    GlassBackgroundBox(isDark = isDark) {
    Scaffold(
        // v9.1：容器透明，露出底层玻璃渐变背景；内容区仍由 innerPadding 顶在导航栏上方，不被遮挡。
        containerColor = Color.Transparent,
        bottomBar = {
            AnimatedVisibility(
                visible = showBottomBar,
                enter = slideInVertically(uiSpring()) { it } + fadeIn(uiSpring()),
                exit = slideOutVertically(uiSpring()) { it } + fadeOut(uiSpring())
            ) {
                // v9.2：悬浮液态玻璃胶囊 Tab——半透明 + 圆角 28dp + 阴影 + 选中 pill，
                // 不再是扁平实底条。底部间距 = 系统导航栏之上 10dp（8~12dp 规范内，取 10dp，
                // 只加这一次）：本工程未开 edge-to-edge（targetSdk 34，无 enableEdgeToEdge），
                // Scaffold 的 bottomBar 槽位已由系统导航栏隔开，不再叠加导航栏高度。
                Box(
                    Modifier.fillMaxWidth()
                        .padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = bottomBarGap)
                ) {
                    NavigationBar(
                        modifier = Modifier
                            .fillMaxWidth()
                            .shadow(12.dp, RoundedCornerShape(28.dp))
                            .clip(RoundedCornerShape(28.dp)),
                        containerColor = glassNavBarContainerColor(),
                        tonalElevation = 0.dp
                    ) {
                        TABS.forEach { tab ->
                            NavigationBarItem(
                                selected = currentRoute == tab.route,
                                onClick = {
                                    navController.navigate(tab.route) {
                                        popUpTo(navController.graph.findStartDestination().id) { saveState = true }
                                        launchSingleTop = true
                                        restoreState = true
                                    }
                                },
                                icon = {
                                    val selected = currentRoute == tab.route
                                    val iconScale by animateFloatAsState(
                                        targetValue = if (selected) 1.12f else 1f,
                                        animationSpec = spring(dampingRatio = 0.55f, stiffness = Spring.StiffnessMedium),
                                        label = "tab-icon-scale"
                                    )
                                    Icon(tab.icon, contentDescription = tab.label,
                                        modifier = Modifier.scale(iconScale))
                                },
                                label = { Text(tab.label, style = MaterialTheme.typography.labelMedium) },
                                colors = NavigationBarItemDefaults.colors(
                                    indicatorColor = glassNavIndicatorColor()
                                )
                            )
                        }
                    }
                }
            }
        }
    ) { innerPadding ->
        NavHost(
            navController = navController,
            startDestination = "home",
            modifier = Modifier.padding(innerPadding),
            // 转场分层（短而顺）：默认详情横滑（前进左滑/返回右滑）；
            // 五个 Tab 之间改淡入+微缩放（见下方 tabFade），不再整页横移。
            enterTransition = { slideInHorizontally(pageSpring()) { it / 6 } + fadeIn(pageSpring()) },
            exitTransition = { slideOutHorizontally(pageSpring()) { -it / 8 } + fadeOut(pageSpring()) },
            popEnterTransition = { slideInHorizontally(pageSpring()) { -it / 6 } + fadeIn(pageSpring()) },
            popExitTransition = { slideOutHorizontally(pageSpring()) { it / 8 } + fadeOut(pageSpring()) }
        ) {
            composable(
                "home",
                enterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                exitTransition = { fadeOut(pageSpring()) + scaleOut(pageSpring(), targetScale = 0.995f) },
                popEnterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                popExitTransition = { fadeOut(pageSpring()) }
            ) { HomeScreen(onNavigate = { navController.navigate(it) }, onDetailChanged = { homeDetailOpen = it }) }
            composable(
                "exercises",
                enterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                exitTransition = { fadeOut(pageSpring()) + scaleOut(pageSpring(), targetScale = 0.995f) },
                popEnterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                popExitTransition = { fadeOut(pageSpring()) }
            ) { ExerciseScreen() }
            composable(
                "textbook",
                enterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                exitTransition = { fadeOut(pageSpring()) + scaleOut(pageSpring(), targetScale = 0.995f) },
                popEnterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                popExitTransition = { fadeOut(pageSpring()) }
            ) { TextbookScreen(onNavigate = { navController.navigate(it) }) }
            composable(
                "search",
                enterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                exitTransition = { fadeOut(pageSpring()) + scaleOut(pageSpring(), targetScale = 0.995f) },
                popEnterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                popExitTransition = { fadeOut(pageSpring()) }
            ) { SearchScreen(onNavigate = { navController.navigate(it) }) }
            composable(
                "profile",
                enterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                exitTransition = { fadeOut(pageSpring()) + scaleOut(pageSpring(), targetScale = 0.995f) },
                popEnterTransition = { fadeIn(pageSpring()) + scaleIn(pageSpring(), initialScale = 0.985f) },
                popExitTransition = { fadeOut(pageSpring()) }
            ) { ProfileScreen(onNavigate = { navController.navigate(it) }) }
            composable("demos") { DemoScreen() }
            composable("collect") { CollectIngestScreen(onNavigate = { navController.navigate(it) }) }
            composable(
                "browser?q={q}",
                arguments = listOf(navArgument("q") { type = NavType.StringType; defaultValue = "" })
            ) { entry ->
                BrowserScreen(initialQuery = entry.arguments?.getString("q") ?: "")
            }
            composable("settings") { SettingsScreen() }
            composable(
                "exam/{paperId}",
                arguments = listOf(navArgument("paperId") { type = NavType.StringType })
            ) { entry ->
                ExamScreen(entry.arguments?.getString("paperId") ?: "")
            }
            composable(
                "pdf?path={path}",
                arguments = listOf(navArgument("path") { type = NavType.StringType })
            ) { entry ->
                PdfViewerScreen(entry.arguments?.getString("path") ?: "")
            }
        }
    }
    } // GlassBackgroundBox
}
