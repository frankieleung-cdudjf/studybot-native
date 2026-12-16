package com.tifen.chem

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.PredictiveBackHandler
import kotlinx.coroutines.CancellationException
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Science
import androidx.compose.material.icons.outlined.Biotech
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import android.os.Build
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.coroutines.cancellation.CancellationException

sealed interface Route {
    data object Home : Route
    data object Compounds : Route
    data object Experiments : Route
    data object Periodic : Route
    data object Favorites : Route
    data object Reactions : Route
    data object Calculator : Route
    data object Formulas : Route
    data object Knowledge : Route
    data object MoleculeLab : Route
    data object VirtualLab : Route
    data object Experiment3DHub : Route
    data object TopicHub : Route
    data class TopicDetail(val id: String) : Route
    data object SubstanceHub : Route
    data class SubstanceDetail(val key: String) : Route
    data class ReactionDetail(val equation: String, val condition: String) : Route
    data object QuestionBank : Route
    data object IndustrialHub : Route
    data class IndustrialTheme(val id: String) : Route
    data class IndustrialQuestion(val id: String) : Route
    data object Settings : Route
    data class MoleculeDetail(val id: String) : Route
    data class VirtualSim(val id: String) : Route
    data class Experiment3D(val id: String) : Route
    data class CompoundDetail(val id: String) : Route
    data class ExperimentDetail(val id: String) : Route
    data class ElementDetail(val z: Int) : Route
    data object DiyHub : Route
    data class DiyCategory(val id: String) : Route
    data class DiyBuild(val experimentId: String) : Route
}

private data class Tab(val route: Route, val label: String, val icon: ImageVector)

private val TABS = listOf(
    Tab(Route.Home, "首页", Icons.Filled.Home),
    Tab(Route.SubstanceHub, "物质", Icons.Filled.Science),
    Tab(Route.Experiments, "实验", Icons.Outlined.Biotech),
    Tab(Route.Periodic, "周期表", Icons.Filled.GridView),
    Tab(Route.Favorites, "收藏", Icons.Filled.Favorite)
)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        ChemData.load(this)
        ParityData.load(this)
        IndustrialData.load(this)
        Favorites.init(this)
        ProgressStore.init(this)
        AppSettings.init(this)
        setContent {
            // 外观三档：跟随系统（默认）/浅色/深色；系统深浅变化时
            // isSystemInDarkTheme 随配置更新（manifest 已声明 uiMode 不重建）。
            val systemDark = isSystemInDarkTheme()
            val dark = when (AppSettings.appearance) {
                AppearanceMode.SYSTEM -> systemDark
                AppearanceMode.LIGHT -> false
                AppearanceMode.DARK -> true
            }
            Palette.isDark = dark
            // 动态取色（可选，Android 12+）：跟随系统壁纸主色；关闭用化境青绿。
            val dynamicScheme = if (AppSettings.dynamicColor && Build.VERSION.SDK_INT >= 31) {
                if (dark) dynamicDarkColorScheme(this) else dynamicLightColorScheme(this)
            } else null
            Palette.accentOverride = dynamicScheme?.primary
            SideEffect {
                val controller = androidx.core.view.WindowCompat
                    .getInsetsController(window, window.decorView)
                controller.isAppearanceLightStatusBars = !dark
                controller.isAppearanceLightNavigationBars = !dark
            }
            MaterialTheme(colorScheme = dynamicScheme ?: chemColorScheme(dark)) {
                Surface(Modifier.fillMaxSize(), color = Palette.Bg) {
                    ChemApp()
                }
            }
        }
    }
}

@Composable
fun ChemApp() {
    val context = LocalContext.current
    LaunchedEffect(Unit) {
        ChemData.load(context)
        ParityData.load(context)
        IndustrialData.load(context)
        Favorites.init(context)
        ProgressStore.init(context)
        AppSettings.init(context)
    }
    // 简单导航栈：底部 Tab 切换重置栈，详情页压栈
    val stack = remember { mutableStateListOf<Route>(Route.Home) }
    val current = stack.last()
    val navigate: (Route) -> Unit = { route ->
        if (TABS.any { it.route == route }) {
            stack.clear(); stack.add(route)
        } else if (stack.last() != route) {
            stack.add(route)
        }
    }
    val back: () -> Unit = {
        if (stack.size > 1) stack.removeAt(stack.lastIndex)
    }
    // 安卓预测性返回：侧滑返回时页面随手势进度缩放/平移，松手取消自动复位。
    var backProgress by remember { mutableStateOf(0f) }
    var backFromLeft by remember { mutableStateOf(true) }
    PredictiveBackHandler(enabled = stack.size > 1) { progress ->
        try {
            progress.collect { event ->
                backProgress = event.progress
                backFromLeft = event.swipeEdge == androidx.activity.BackEventCompat.EDGE_LEFT
            }
            backProgress = 0f
            back()
        } catch (e: CancellationException) {
            backProgress = 0f
        }
    }

    val isTabRoot = TABS.any { it.route == current }
    val activeTab = when (current) {
        is Route.CompoundDetail, Route.Compounds, is Route.SubstanceDetail -> Route.SubstanceHub
        is Route.ExperimentDetail -> Route.Experiments
        is Route.ElementDetail -> Route.Periodic
        Route.MoleculeLab, Route.VirtualLab, Route.Experiment3DHub,
        Route.DiyHub, is Route.DiyCategory, is Route.DiyBuild,
        is Route.MoleculeDetail, is Route.VirtualSim, is Route.Experiment3D -> Route.Experiments
        Route.TopicHub, is Route.TopicDetail, Route.Reactions, is Route.ReactionDetail,
        Route.QuestionBank, Route.Calculator, Route.Formulas, Route.Knowledge,
        Route.IndustrialHub, is Route.IndustrialTheme, is Route.IndustrialQuestion,
        Route.Settings -> Route.Home
        else -> if (isTabRoot) current else Route.Home
    }

    Column(
        Modifier.fillMaxSize()
            .background(
                Brush.verticalGradient(listOf(Palette.Bg, Palette.BgDeep))
            )
            .statusBarsPadding()
    ) {
        if (!isTabRoot) {
            Row(
                Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = back, modifier = Modifier.size(48.dp)) {
                    Icon(
                        Icons.AutoMirrored.Filled.ArrowBack,
                        contentDescription = "返回",
                        tint = Palette.TextMain
                    )
                }
                Text(
                    routeTitle(current),
                    color = Palette.TextMain, fontSize = 17.sp, fontWeight = FontWeight.Bold,
                    maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f)
                )
            }
        }
        val density = LocalDensity.current
        Box(
            Modifier.weight(1f).graphicsLayer {
                val p = backProgress.coerceIn(0f, 1f)
                scaleX = 1f - 0.06f * p
                scaleY = 1f - 0.06f * p
                translationX = with(density) { (if (backFromLeft) 40.dp else -40.dp).toPx() } * p
                alpha = 1f - 0.25f * p
            }
        ) {
            AnimatedContent(
                targetState = current,
                transitionSpec = {
                    // 短淡入、无滑动缩放叠加：切页不再两页重影
                    fadeIn(tween(180)).togetherWith(fadeOut(tween(90)))
                },
                label = "pageTransition"
            ) { route ->
                when (route) {
                    Route.Home -> HomeScreen(navigate)
                    Route.Compounds -> CompoundsScreen(navigate)
                    Route.Experiments -> ExperimentsScreen(navigate)
                    Route.Periodic -> PeriodicScreen(navigate)
                    Route.Favorites -> FavoritesScreen(navigate)
                    Route.Reactions -> ReactionsScreen(navigate)
                    Route.Calculator -> CalculatorScreen()
                    Route.Formulas -> FormulasScreen()
                    Route.Knowledge -> KnowledgeScreen()
                    Route.MoleculeLab -> MoleculeLabScreen(navigate)
                    Route.VirtualLab -> VirtualLabScreen(navigate)
                    Route.Experiment3DHub -> Experiment3DHubScreen(navigate)
                    Route.TopicHub -> TopicHubScreen(navigate)
                    Route.SubstanceHub -> SubstanceHubScreen(navigate)
                    is Route.SubstanceDetail -> SubstanceDetailScreen(route.key, navigate)
                    is Route.ReactionDetail -> ReactionDetailScreen(route.equation, route.condition, navigate)
                    Route.QuestionBank -> QuestionBankScreen()
                    Route.IndustrialHub -> IndustrialHubScreen(navigate)
                    is Route.IndustrialTheme -> IndustrialThemeScreen(route.id, navigate)
                    is Route.IndustrialQuestion -> IndustrialQuestionScreen(route.id, navigate)
                    Route.Settings -> SettingsScreen(navigate)
                    is Route.TopicDetail -> TopicDetailScreen(route.id, navigate)
                    is Route.MoleculeDetail -> MoleculeDetailScreen(route.id)
                    is Route.VirtualSim -> VirtualSimScreen(route.id)
                    is Route.Experiment3D -> Experiment3DScreen(route.id)
                    is Route.CompoundDetail -> CompoundDetailScreen(route.id, navigate)
                    is Route.ExperimentDetail -> ExperimentDetailScreen(route.id, navigate)
                    is Route.ElementDetail -> ElementDetailScreen(route.z, navigate)
                    Route.DiyHub -> DiyHubScreen(navigate)
                    is Route.DiyCategory -> DiyCategoryScreen(route.id, navigate)
                    is Route.DiyBuild -> DiyBuildScreen(route.experimentId, navigate)
                }
            }
        }
        BottomBar(activeTab = activeTab, onSelect = navigate)
    }
}

private fun routeTitle(route: Route): String = when (route) {
    Route.Reactions -> "反应方程式"
    Route.Calculator -> "计算工具箱"
    Route.Formulas -> "计算公式"
    Route.Knowledge -> "知识点"
    Route.MoleculeLab -> "分子晶体 3D"
    Route.VirtualLab -> "虚拟实验"
    Route.Experiment3DHub -> "实验 3D 装置"
    Route.TopicHub -> "专题精讲"
    Route.SubstanceHub -> "物质中心"
    is Route.SubstanceDetail -> "物质中心"
    is Route.ReactionDetail -> "反应详情"
    Route.QuestionBank -> "题库"
    Route.IndustrialHub -> "工业反应"
    is Route.IndustrialTheme -> "工业反应"
    is Route.IndustrialQuestion -> "工业流程题"
    Route.Settings -> "设置"
    is Route.TopicDetail -> "专题精讲"
    is Route.MoleculeDetail -> "3D 模型详情"
    is Route.VirtualSim -> "虚拟实验模拟"
    is Route.Experiment3D -> "3D 虚拟实验"
    is Route.CompoundDetail -> "化合物详情"
    is Route.ExperimentDetail -> "实验详情"
    is Route.ElementDetail -> "元素详情"
    Route.DiyHub -> "DIY 实验台"
    is Route.DiyCategory -> "DIY 实验台"
    is Route.DiyBuild -> "DIY 搭建"
    else -> "化境ChemX"
}

/**
 * 底部导航：安卓 Material3 NavigationBar 原生控件（涟漪、选中指示器、
 * 系统手势导航栏 insets、大字体标签自适应），不硬套 iOS 式 Tab。
 */
@Composable
private fun BottomBar(activeTab: Route, onSelect: (Route) -> Unit) {
    NavigationBar(
        containerColor = Palette.BgDeep.copy(alpha = 0.98f),
        contentColor = Palette.TextMain,
        tonalElevation = 0.dp
    ) {
        TABS.forEach { tab ->
            val selected = tab.route == activeTab
            NavigationBarItem(
                selected = selected,
                onClick = { onSelect(tab.route) },
                icon = { Icon(tab.icon, contentDescription = tab.label) },
                label = {
                    Text(
                        tab.label, fontSize = 12.sp, maxLines = 1,
                        fontWeight = if (selected) FontWeight.Bold else FontWeight.Normal
                    )
                },
                alwaysShowLabel = true,
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = Palette.Teal,
                    selectedTextColor = Palette.Teal,
                    indicatorColor = Palette.Teal.copy(alpha = 0.18f),
                    unselectedIconColor = Palette.Faint,
                    unselectedTextColor = Palette.Faint
                )
            )
        }
    }
}
