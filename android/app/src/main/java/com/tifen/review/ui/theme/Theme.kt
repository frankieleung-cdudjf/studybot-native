package com.tifen.review.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

// UI 精致化（线 C）：统一设计令牌。
// 参考 iOS 参考视频的视觉语言（大字层级、分组圆角、玻璃胶囊），
// 但全部落在 Material 3 规范内：颜色走 colorScheme、字阶走 Typography、
// 圆角走 Shapes，全 App 不再各写各的半径/字号。
// 圆角阶梯：8（小徽标）/ 12（内嵌块）/ 20（内容卡，M3 medium）/
//           28（大卡/分组列表，M3 large）/ 32（堆叠卡/sheet，M3 extraLarge）。
// 按钮/胶囊沿用 M3 默认全圆角。

private val LightColors = lightColorScheme(
    primary = Color(0xFF2F6FED),
    onPrimary = Color.White,
    primaryContainer = Color(0xFFDCE8FF),
    onPrimaryContainer = Color(0xFF0B2A5E),
    secondary = Color(0xFF5B8DEF),
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFE3ECFF),
    onSecondaryContainer = Color(0xFF1B3A6E),
    tertiary = Color(0xFF0E9F8A),
    onTertiary = Color.White,
    tertiaryContainer = Color(0xFFD3F2EA),
    onTertiaryContainer = Color(0xFF063F36),
    error = Color(0xFFB3261E),
    onError = Color.White,
    errorContainer = Color(0xFFF9DEDC),
    onErrorContainer = Color(0xFF410E0B),
    background = Color(0xFFF2F2F7),
    onBackground = Color(0xFF1A2333),
    surface = Color(0xFFF7F8FA),
    onSurface = Color(0xFF1A2333),
    surfaceVariant = Color(0xFFE8ECF3),
    onSurfaceVariant = Color(0xFF5A6474),
    surfaceContainerLowest = Color.White,
    surfaceContainerLow = Color(0xFFF4F6FA),
    surfaceContainer = Color(0xFFFFFFFF),
    surfaceContainerHigh = Color(0xFFEFF2F8),
    surfaceContainerHighest = Color(0xFFE8ECF3),
    outline = Color(0xFF8A94A6),
    outlineVariant = Color(0xFFD5DBE6)
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFF7AA7FF),
    onPrimary = Color(0xFF0B1B3A),
    primaryContainer = Color(0xFF1E3A6E),
    onPrimaryContainer = Color(0xFFDCE8FF),
    secondary = Color(0xFF9DBEFF),
    onSecondary = Color(0xFF10254D),
    secondaryContainer = Color(0xFF24365A),
    onSecondaryContainer = Color(0xFFDCE8FF),
    tertiary = Color(0xFF4FD8C0),
    onTertiary = Color(0xFF04332B),
    tertiaryContainer = Color(0xFF0C4A3F),
    onTertiaryContainer = Color(0xFFC9F5EC),
    error = Color(0xFFF2B8B5),
    onError = Color(0xFF601410),
    errorContainer = Color(0xFF8C1D18),
    onErrorContainer = Color(0xFFF9DEDC),
    background = Color(0xFF0B0B0D),
    onBackground = Color(0xFFE8ECF3),
    surface = Color(0xFF12151C),
    onSurface = Color(0xFFE8ECF3),
    surfaceVariant = Color(0xFF232833),
    onSurfaceVariant = Color(0xFFA7B0C0),
    surfaceContainerLowest = Color(0xFF0B0D12),
    surfaceContainerLow = Color(0xFF161A22),
    surfaceContainer = Color(0xFF1C212C),
    surfaceContainerHigh = Color(0xFF232936),
    surfaceContainerHighest = Color(0xFF2B3242),
    outline = Color(0xFF6E7889),
    outlineVariant = Color(0xFF333B4A)
)

/** 大字层级：问候/大数字用 display，页标题 headline，分区 title，正文 body。 */
private val StudyBotTypography = Typography(
    displayLarge = TextStyle(fontSize = 44.sp, lineHeight = 50.sp, fontWeight = FontWeight.Bold, letterSpacing = (-0.5).sp),
    displayMedium = TextStyle(fontSize = 36.sp, lineHeight = 42.sp, fontWeight = FontWeight.Bold, letterSpacing = (-0.5).sp),
    displaySmall = TextStyle(fontSize = 32.sp, lineHeight = 38.sp, fontWeight = FontWeight.Bold, letterSpacing = (-0.25).sp),
    headlineLarge = TextStyle(fontSize = 28.sp, lineHeight = 34.sp, fontWeight = FontWeight.Bold, letterSpacing = (-0.25).sp),
    headlineMedium = TextStyle(fontSize = 24.sp, lineHeight = 30.sp, fontWeight = FontWeight.Bold),
    headlineSmall = TextStyle(fontSize = 20.sp, lineHeight = 26.sp, fontWeight = FontWeight.SemiBold),
    titleLarge = TextStyle(fontSize = 20.sp, lineHeight = 26.sp, fontWeight = FontWeight.SemiBold),
    titleMedium = TextStyle(fontSize = 17.sp, lineHeight = 23.sp, fontWeight = FontWeight.SemiBold),
    titleSmall = TextStyle(fontSize = 15.sp, lineHeight = 20.sp, fontWeight = FontWeight.SemiBold),
    bodyLarge = TextStyle(fontSize = 16.sp, lineHeight = 24.sp),
    bodyMedium = TextStyle(fontSize = 14.sp, lineHeight = 20.sp),
    bodySmall = TextStyle(fontSize = 12.sp, lineHeight = 17.sp),
    labelLarge = TextStyle(fontSize = 14.sp, lineHeight = 19.sp, fontWeight = FontWeight.SemiBold),
    labelMedium = TextStyle(fontSize = 12.sp, lineHeight = 16.sp, fontWeight = FontWeight.SemiBold),
    labelSmall = TextStyle(fontSize = 11.sp, lineHeight = 15.sp, fontWeight = FontWeight.SemiBold)
)

private val StudyBotShapes = Shapes(
    extraSmall = RoundedCornerShape(8.dp),
    small = RoundedCornerShape(12.dp),
    medium = RoundedCornerShape(20.dp),
    large = RoundedCornerShape(28.dp),
    extraLarge = RoundedCornerShape(32.dp)
)

/**
 * 外观三档（2026-12-15）：跟随系统（默认）/ 浅色 / 深色。
 * [storageValue] 落 DataStore（Store.APPEARANCE）；未知/旧值一律回落跟随系统，
 * 不破坏已有数据。外观是本机偏好，不进跨端备份 canonical（与搜集科目同口径）。
 */
enum class AppearanceMode(val storageValue: String, val label: String) {
    SYSTEM("system", "跟随系统"),
    LIGHT("light", "浅色"),
    DARK("dark", "深色");

    /** 结合系统当前深浅，解析出实际是否深色。 */
    fun resolveDark(systemDark: Boolean): Boolean = when (this) {
        SYSTEM -> systemDark
        LIGHT -> false
        DARK -> true
    }

    companion object {
        fun fromStorage(value: String?): AppearanceMode =
            entries.firstOrNull { it.storageValue == value } ?: SYSTEM
    }
}

@Composable
fun StudyBotTheme(
    mode: AppearanceMode = AppearanceMode.SYSTEM,
    darkTheme: Boolean = mode.resolveDark(isSystemInDarkTheme()),
    content: @Composable () -> Unit
) {
    val colors = if (darkTheme) DarkColors else LightColors
    MaterialTheme(
        colorScheme = colors,
        typography = StudyBotTypography,
        shapes = StudyBotShapes
    ) {
        // 根因修复（2026-12-16 真机深色黑字）：MaterialTheme 本身不提供
        // LocalContentColor，未显式写 color 的 Text/Icon/LatexText 会继承
        // Compose 默认的黑色，深色底上不可读（首页大标题/数字、设置说明）。
        // 在主题根统一提供 onBackground，三档外观下所有隐式文字/图标/
        // 公式颜色都跟随主题；卡片/按钮等组件仍可用自己的 contentColor 覆盖。
        CompositionLocalProvider(LocalContentColor provides colors.onBackground) {
            content()
        }
    }
}
