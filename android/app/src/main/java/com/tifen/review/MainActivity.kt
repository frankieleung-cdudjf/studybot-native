package com.tifen.review

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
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
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.tifen.review.data.Repo
import com.tifen.review.ui.LoadingView
import com.tifen.review.ui.screens.BrowserScreen
import com.tifen.review.ui.screens.DemoScreen
import com.tifen.review.ui.screens.ExamScreen
import com.tifen.review.ui.screens.ExerciseScreen
import com.tifen.review.ui.screens.HomeScreen
import com.tifen.review.ui.screens.PdfViewerScreen
import com.tifen.review.ui.screens.ProfileScreen
import com.tifen.review.ui.screens.SearchScreen
import com.tifen.review.ui.screens.SettingsScreen
import com.tifen.review.ui.screens.TextbookScreen
import com.tifen.review.ui.theme.StudyBotTheme
import kotlinx.coroutines.delay

data class Tab(val route: String, val label: String, val icon: ImageVector)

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
            StudyBotTheme {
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
                    SplashContent()
                } else if (!dataReady) {
                    LoadingView("正在加载复习数据…")
                } else {
                    MainNav()
                }
            }
        }
    }
}

/** Compose 开屏：StudyBot Logo 缩放淡入（弹簧动画），约 1.0s 后过渡首页。 */
@Composable
private fun SplashContent() {
    val scale by animateFloatAsState(
        targetValue = 1f,
        animationSpec = spring(stiffness = Spring.StiffnessLow, dampingRatio = Spring.DampingRatioMediumBouncy),
        label = "splash-scale"
    )
    val alpha by animateFloatAsState(targetValue = 1f, animationSpec = spring(stiffness = Spring.StiffnessLow), label = "splash-alpha")
    Box(
        modifier = Modifier.fillMaxSize().background(Color(0xFF2F6FED)),
        contentAlignment = Alignment.Center
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                "StudyBot",
                color = Color.White,
                fontSize = 44.sp,
                modifier = Modifier.scale(scale).alpha(alpha)
            )
            Text(
                "新高考 · 五科复习",
                color = Color.White.copy(alpha = 0.85f),
                fontSize = 16.sp,
                modifier = Modifier.alpha(alpha).padding(top = 8.dp)
            )
        }
    }
}

@Composable
private fun MainNav() {
    val navController = rememberNavController()
    val backStack by navController.currentBackStackEntryAsState()
    val currentRoute = backStack?.destination?.route
    val showBottomBar = TABS.any { it.route == currentRoute }

    Scaffold(
        bottomBar = {
            if (showBottomBar) {
                NavigationBar {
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
                            icon = { Icon(tab.icon, contentDescription = tab.label) },
                            label = { Text(tab.label) }
                        )
                    }
                }
            }
        }
    ) { innerPadding ->
        NavHost(
            navController = navController,
            startDestination = "home",
            modifier = Modifier.padding(innerPadding)
        ) {
            composable("home") { HomeScreen(onNavigate = { navController.navigate(it) }) }
            composable("exercises") { ExerciseScreen() }
            composable("textbook") { TextbookScreen(onNavigate = { navController.navigate(it) }) }
            composable("search") { SearchScreen(onNavigate = { navController.navigate(it) }) }
            composable("profile") { ProfileScreen(onNavigate = { navController.navigate(it) }) }
            composable("demos") { DemoScreen() }
            composable("browser") { BrowserScreen() }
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
}
