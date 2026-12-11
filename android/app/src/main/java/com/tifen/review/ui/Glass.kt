// StudyBot v9.1 — 安卓液态玻璃对应实现（反馈 3）与机型自适应辅助（反馈 1）
// 对标 v8.3 glass-v5 与 iOS 端 LiquidGlass.swift：
//   - 底部导航：悬浮玻璃胶囊（半透明 surface + 圆角 28dp + 阴影 + 选中 pill 指示）
//   - 背景：柔和渐变（与 v8.3 / iOS 同款色值），玻璃下面有层次可透
//   - 内容卡片：标准半透明材质 + 细描边，禁止多层玻璃叠加
//   - 深色/浅色：跟随 MaterialTheme.colorScheme；卡片用 surfaceContainer 半透明，
//     深色下自动是深色半透明
//   - 底部防遮挡：Scaffold innerPadding 本来就把内容顶在导航栏上方（无遮挡）；
//     胶囊另加 navigationBars 安全区边距；五科卡片按宽度自适应列数。
package com.tifen.review.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CardColors
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/** 全 App 背景渐变（与 v8.3 glass-v5 / iOS GlassBackground 同款色值）。 */
@Composable
fun glassBackgroundBrush(isDark: Boolean): Brush = Brush.verticalGradient(
    if (isDark) {
        listOf(Color(0xFF000000), Color(0xFF0B0B0D), Color(0xFF1C1C1E))
    } else {
        listOf(Color(0xFFE7EDF4), Color(0xFFF2F2F7), Color(0xFFE9EDF3))
    }
)

/** 内容卡片：半透明标准材质 + 细亮边（不是纯白死板大卡片）。 */
@Composable
fun glassCardColors(): CardColors = CardDefaults.cardColors(
    containerColor = MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.78f)
)

@Composable
fun glassCardBorder(): BorderStroke = BorderStroke(
    1.dp, MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f)
)

/** 玻璃卡片修饰符：圆角 20dp + 半透明底 + 细描边 + 柔和阴影。 */
@Composable
fun Modifier.glassCard(): Modifier = this
    .shadow(8.dp, RoundedCornerShape(20.dp), spotColor = Color.Black.copy(alpha = 0.10f))
    .clip(RoundedCornerShape(20.dp))
    .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.78f))

/** 按当前宽度给列数（调用处在 BoxWithConstraints 内传入 maxWidth）。 */
fun columnsForWidth(maxWidth: Dp): Int = if (maxWidth < 360.dp) 1 else 2

/** 悬浮胶囊导航栏的容器色：半透明，透出下方渐变背景。 */
@Composable
fun glassNavBarContainerColor(): Color =
    MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.85f)

/** 选中态 pill 指示色（与 iOS 端 FloatingTabBar 的蓝色 pill 对应）。 */
@Composable
fun glassNavIndicatorColor(): Color =
    MaterialTheme.colorScheme.primary.copy(alpha = 0.14f)

/** 渐变背景容器：放在 Scaffold 内容底层。 */
@Composable
fun GlassBackgroundBox(isDark: Boolean, content: @Composable () -> Unit) {
    Box(Modifier.fillMaxSize().background(glassBackgroundBrush(isDark))) {
        content()
    }
}
