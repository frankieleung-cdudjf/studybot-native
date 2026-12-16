// StudyBot 安卓 UI 精致化（线 C）— 设计系统层。
// 参考 iOS 参考视频语言并映射到 Material 3：
//   - 渐变网格背景：底色 + 多团柔和径向色晕（蓝/紫/青/暖），玻璃面下有层次可透；
//     深色下色晕压暗，不刺眼。只画静态 Canvas，不跑动画，零持续耗电。
//   - 玻璃胶囊/圆钮：半透明 surfaceContainer + 细亮边 + 柔和阴影（M3 材质语言，
//     不做多层玻璃叠加）；底部导航沿用悬浮玻璃胶囊。
//   - 分组圆角列表：整组一张大圆角白卡（深色为深灰卡），行间内缩分隔线，
//     行首彩色图标砖、行尾 chevron——对应 iOS 分组列表，但用 M3 Card/List 语义。
//   - 按压反馈：弹簧缩放（0.97）+ M3 ripple，两者叠加；转场统一弹簧规格。
//   - 留白令牌：页面边距 20dp、卡片内距 16~20dp、分区距 24dp，全 App 一致。
package com.tifen.review.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.InteractionSource
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ErrorOutline
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.Card
import androidx.compose.material3.CardColors
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.material3.ripple
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/** 全 App 留白/圆角令牌（与 Theme.kt 的 Shapes 阶梯配套）。 */
object UiTokens {
    val screenPadding = 20.dp
    val cardPadding = 16.dp
    val sectionGap = 24.dp
    val cardRadius = 20.dp
    val groupRadius = 24.dp
    val stackRadius = 32.dp
    val iconTileRadius = 12.dp
    val minTouch = 48.dp
    // 悬浮胶囊 Tab 总高约 98dp（导航栏 80 + 上 8 + 下 10）；根列表底部
    // 预留此净空 + 呼吸距，最后一张卡片永不被 Tab 压住（真机截图实证
    // 内容会延伸到胶囊之下，不能只靠 Scaffold innerPadding）。
    val tabBarClearance = 116.dp
    val detailBottomPadding = 32.dp
}

/** 统一弹簧规格：按压/展开/转场共用，避免各处手感不一致。 */
fun <T> uiSpring() = spring<T>(
    dampingRatio = 0.82f,
    stiffness = Spring.StiffnessMediumLow
)

/** 页面转场弹簧：比通用 uiSpring 更利落（短而顺），详情页横滑/Tab 淡入共用。 */
fun <T> pageSpring() = spring<T>(dampingRatio = 0.92f, stiffness = 720f)

/** 按压弹簧缩放：与 clickable 的 ripple 叠加使用。 */
@Composable
fun Modifier.pressScale(interactionSource: InteractionSource): Modifier {
    val pressed by interactionSource.collectIsPressedAsState()
    val scale by animateFloatAsState(
        targetValue = if (pressed) 0.97f else 1f,
        animationSpec = spring(dampingRatio = 0.6f, stiffness = Spring.StiffnessMedium),
        label = "press-scale"
    )
    return this.graphicsLayer {
        scaleX = scale
        scaleY = scale
    }
}

/** 可点区域统一入口：弹簧缩放 + ripple + Button 语义。 */
@Composable
fun Modifier.pressable(onClick: () -> Unit): Modifier {
    val source = remember { MutableInteractionSource() }
    return this
        .pressScale(source)
        .clickable(
            interactionSource = source,
            indication = ripple(),
            role = Role.Button,
            onClick = onClick
        )
}

/** 全 App 背景底色渐变（网格色晕之下的底）。 */
@Composable
fun glassBackgroundBrush(isDark: Boolean): Brush = Brush.verticalGradient(
    if (isDark) {
        listOf(Color(0xFF05070D), Color(0xFF0B0B0D), Color(0xFF14161D))
    } else {
        listOf(Color(0xFFE9EFF8), Color(0xFFF2F2F7), Color(0xFFEDF0F6))
    }
)

/**
 * 渐变网格背景容器：底色渐变 + 四团径向色晕（左上蓝、右上紫、右下青、左下暖），
 * 对应参考视频的 mesh gradient；深色下色晕透明度减半并压暗。
 */
@Composable
fun GlassBackgroundBox(isDark: Boolean, content: @Composable () -> Unit) {
    Box(Modifier.fillMaxSize().background(glassBackgroundBrush(isDark))) {
        Canvas(Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height
            val a = if (isDark) 0.16f else 0.30f
            fun blob(color: Color, cx: Float, cy: Float, r: Float, alpha: Float) {
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(color.copy(alpha = alpha), color.copy(alpha = 0f)),
                        center = Offset(cx, cy),
                        radius = r
                    ),
                    radius = r,
                    center = Offset(cx, cy)
                )
            }
            blob(Color(0xFF5B8DEF), w * 0.05f, h * 0.02f, w * 0.85f, a)
            blob(Color(0xFF9B7EDE), w * 0.98f, h * 0.16f, w * 0.75f, a * 0.8f)
            blob(Color(0xFF3EC6B8), w * 0.92f, h * 0.88f, w * 0.80f, a * 0.65f)
            blob(Color(0xFFFFB37A), w * 0.02f, h * 0.96f, w * 0.70f, a * 0.55f)
        }
        content()
    }
}

/** 内容卡片：半透明标准材质 + 细亮边（不是纯白死板大卡片）。 */
@Composable
fun glassCardColors(): CardColors = CardDefaults.cardColors(
    containerColor = MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.82f),
    // 半透明容器色无法被 contentColorFor 精确匹配，必须显式给内容色，
    // 否则卡内隐式文字回落默认黑（深色下黑字压深卡）。
    contentColor = MaterialTheme.colorScheme.onSurface
)

@Composable
fun glassCardBorder(): BorderStroke = BorderStroke(
    1.dp, MaterialTheme.colorScheme.onSurface.copy(alpha = 0.07f)
)

/** 玻璃卡片修饰符：圆角 20dp + 半透明底 + 细描边 + 柔和阴影。 */
@Composable
fun Modifier.glassCard(radius: Dp = UiTokens.cardRadius): Modifier = this
    .shadow(10.dp, RoundedCornerShape(radius), spotColor = Color.Black.copy(alpha = 0.10f))
    .clip(RoundedCornerShape(radius))
    .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.82f))

/** 玻璃圆钮（顶栏返回/＋/头像旁操作）：48dp 热区，半透明 + 细边 + 按压弹簧。 */
@Composable
fun GlassCircleButton(
    icon: ImageVector,
    contentDescription: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .size(UiTokens.minTouch)
            .shadow(6.dp, CircleShape, spotColor = Color.Black.copy(alpha = 0.12f))
            .clip(CircleShape)
            .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.85f))
            .pressable(onClick),
        contentAlignment = Alignment.Center
    ) {
        Icon(icon, contentDescription = contentDescription, tint = MaterialTheme.colorScheme.onSurface, modifier = Modifier.size(22.dp))
    }
}

/** 分组列表容器：整组一张 24dp 圆角卡，内含 GroupedRow + 内缩分隔线。 */
@Composable
fun GroupedCard(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Card(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(UiTokens.groupRadius),
        colors = glassCardColors(),
        border = glassCardBorder(),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Column { content() }
    }
}

/**
 * 分组列表行：彩色图标砖 + 标题/副题 + 右侧值/chevron。
 * [showDivider] 时在行下画内缩分隔线（最后一行传 false）。
 */
@Composable
fun GroupedRow(
    title: String,
    subtitle: String? = null,
    icon: ImageVector? = null,
    iconContainer: Color = MaterialTheme.colorScheme.primaryContainer,
    iconTint: Color = MaterialTheme.colorScheme.onPrimaryContainer,
    trailingText: String? = null,
    showDivider: Boolean = true,
    onClick: () -> Unit
) {
    Column {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .heightIn(min = 60.dp)
                .pressable(onClick)
                .padding(horizontal = UiTokens.cardPadding, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            if (icon != null) {
                Box(
                    Modifier
                        .size(40.dp)
                        .clip(RoundedCornerShape(UiTokens.iconTileRadius))
                        .background(iconContainer),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(icon, contentDescription = null, tint = iconTint, modifier = Modifier.size(21.dp))
                }
                Spacer(Modifier.width(12.dp))
            }
            Column(Modifier.weight(1f)) {
                Text(title, style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.onSurface)
                if (!subtitle.isNullOrBlank()) {
                    Text(
                        subtitle,
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
            if (!trailingText.isNullOrBlank()) {
                Text(
                    trailingText,
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Spacer(Modifier.width(4.dp))
            }
            Icon(
                Icons.AutoMirrored.Filled.KeyboardArrowRight,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.7f),
                modifier = Modifier.size(20.dp)
            )
        }
        if (showDivider) {
            HorizontalDivider(
                modifier = Modifier.padding(start = if (icon != null) 68.dp else UiTokens.cardPadding),
                color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f)
            )
        }
    }
}

/** 按当前宽度给列数（调用处在 BoxWithConstraints 内传入 maxWidth）。 */
fun columnsForWidth(maxWidth: Dp): Int = if (maxWidth < 360.dp) 1 else 2

/** 悬浮胶囊导航栏的容器色：半透明，透出下方网格渐变背景。 */
@Composable
fun glassNavBarContainerColor(): Color =
    MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.88f)

/** 选中态 pill 指示色（与 iOS 端 FloatingTabBar 的蓝色 pill 对应）。 */
@Composable
fun glassNavIndicatorColor(): Color =
    MaterialTheme.colorScheme.primary.copy(alpha = 0.16f)

/**
 * 苹果风分段控件：胶囊轨道 + 弹簧滑动的选中 pill（外观三档/搜索页签/科目共用）。
 * 选项等宽；选中文字加粗。高度 44dp 满足热区。
 */
@Composable
fun SegmentedControl(
    options: List<String>,
    selectedIndex: Int,
    onSelect: (Int) -> Unit,
    modifier: Modifier = Modifier
) {
    if (options.isEmpty()) return
    val safeIndex = selectedIndex.coerceIn(0, options.lastIndex)
    // 大字体（真机 fontScale>1）下固定 44dp 会裁切/压住相邻内容：
    // 轨道高随字号缩放（封顶 1.4 倍，避免极端字号撑爆页面）。
    val fontScale = LocalDensity.current.fontScale.coerceIn(1f, 1.4f)
    BoxWithConstraints(
        modifier = modifier
            .fillMaxWidth()
            .height(44.dp * fontScale)
            .clip(RoundedCornerShape(22.dp))
            .background(MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.72f))
            .padding(3.dp)
    ) {
        val segWidth = maxWidth / options.size
        val pillOffset by animateDpAsState(
            targetValue = segWidth * safeIndex,
            animationSpec = spring(dampingRatio = 0.86f, stiffness = 620f),
            label = "segmented-pill"
        )
        Box(
            Modifier
                .offset(x = pillOffset)
                .width(segWidth)
                .fillMaxHeight()
                .shadow(3.dp, RoundedCornerShape(19.dp), spotColor = Color.Black.copy(alpha = 0.12f))
                .clip(RoundedCornerShape(19.dp))
                .background(MaterialTheme.colorScheme.surfaceContainer.copy(alpha = 0.96f))
        )
        Row(Modifier.fillMaxSize()) {
            options.forEachIndexed { i, label ->
                Box(
                    Modifier
                        .width(segWidth)
                        .fillMaxHeight()
                        .clip(RoundedCornerShape(19.dp))
                        .pressable { onSelect(i) }
                        .semantics { contentDescription = label },
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        label,
                        style = MaterialTheme.typography.labelLarge.copy(
                            fontWeight = if (i == safeIndex) FontWeight.Bold else FontWeight.Medium
                        ),
                        color = if (i == safeIndex) MaterialTheme.colorScheme.onSurface
                        else MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.padding(horizontal = 4.dp)
                    )
                }
            }
        }
    }
}

/** 苹果风胶囊搜索框：填充式全圆角 + 放大镜 + 一键清空（有内容时弹簧出现）。 */
@Composable
fun CapsuleSearchField(
    value: String,
    onValueChange: (String) -> Unit,
    placeholder: String,
    modifier: Modifier = Modifier,
    singleLine: Boolean = true
) {
    TextField(
        value = value,
        onValueChange = onValueChange,
        placeholder = {
            Text(placeholder, style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1,
                overflow = TextOverflow.Ellipsis)
        },
        leadingIcon = {
            Icon(Icons.Filled.Search, contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant)
        },
        trailingIcon = {
            AnimatedVisibility(
                visible = value.isNotEmpty(),
                enter = fadeIn(pageSpring()),
                exit = fadeOut(pageSpring())
            ) {
                IconButton(onClick = { onValueChange("") }) {
                    Icon(Icons.Filled.Close, contentDescription = "清空",
                        tint = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        },
        singleLine = singleLine,
        shape = RoundedCornerShape(24.dp),
        colors = TextFieldDefaults.colors(
            focusedTextColor = MaterialTheme.colorScheme.onSurface,
            unfocusedTextColor = MaterialTheme.colorScheme.onSurface,
            disabledTextColor = MaterialTheme.colorScheme.onSurfaceVariant,
            cursorColor = MaterialTheme.colorScheme.primary,
            focusedContainerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.85f),
            unfocusedContainerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.65f),
            focusedIndicatorColor = Color.Transparent,
            unfocusedIndicatorColor = Color.Transparent,
            disabledIndicatorColor = Color.Transparent
        ),
        modifier = modifier.fillMaxWidth()
    )
}

/**
 * 状态横幅：成功（青）/ 失败（红）/ 提示（蓝）分组卡，弹簧展开收起，可关闭。
 * 搜集页导入/删除/转录结果统一走这里，不再裸 Text 混在列表里。
 */
@Composable
fun StatusBanner(
    text: String?,
    isError: Boolean = false,
    onDismiss: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    AnimatedVisibility(
        visible = !text.isNullOrBlank(),
        enter = expandVertically(pageSpring()) + fadeIn(pageSpring()),
        exit = shrinkVertically(pageSpring()) + fadeOut(pageSpring()),
        modifier = modifier
    ) {
        val container = if (isError) MaterialTheme.colorScheme.errorContainer
        else MaterialTheme.colorScheme.tertiaryContainer
        val content = if (isError) MaterialTheme.colorScheme.onErrorContainer
        else MaterialTheme.colorScheme.onTertiaryContainer
        Row(
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(UiTokens.cardRadius))
                .background(container.copy(alpha = 0.92f))
                .padding(start = 14.dp, end = 6.dp, top = 10.dp, bottom = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(
                if (isError) Icons.Filled.ErrorOutline else Icons.Filled.CheckCircle,
                contentDescription = null, tint = content, modifier = Modifier.size(20.dp)
            )
            Spacer(Modifier.width(8.dp))
            Text(text.orEmpty(), style = MaterialTheme.typography.bodyMedium,
                color = content, modifier = Modifier.weight(1f))
            if (onDismiss != null) {
                IconButton(onClick = onDismiss, modifier = Modifier.size(40.dp)) {
                    Icon(Icons.Filled.Close, contentDescription = "关闭提示", tint = content)
                }
            }
        }
    }
}
