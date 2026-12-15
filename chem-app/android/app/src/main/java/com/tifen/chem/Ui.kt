package com.tifen.chem

import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Clear
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.outlined.StarBorder
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay

/**
 * 全局调色板（外观三档）：isDark 为 Compose 状态，MainActivity 按
 * AppSettings.appearance（跟随系统/浅/深）写入；各颜色为 getter，
 * 读取处自动订阅、切换即全页重组。3D 舞台不读 Palette 背景，恒深色。
 */
object Palette {
    var isDark by mutableStateOf(true)

    val Bg: Color get() = if (isDark) Color(0xFF0B141D) else Color(0xFFF3F7F9)
    val BgDeep: Color get() = if (isDark) Color(0xFF08101A) else Color(0xFFE7EEF2)
    val Surface: Color get() = if (isDark) Color(0xFF15222E) else Color(0xFFFFFFFF)
    val Surface2: Color get() = if (isDark) Color(0xFF1C2E3D) else Color(0xFFE4EDF2)
    val Stroke: Color get() = if (isDark) Color(0xFF24384A) else Color(0xFFCBD9E2)
    val Teal: Color get() = if (isDark) Color(0xFF2DD4BF) else Color(0xFF0D9488)
    val TealDeep: Color get() = if (isDark) Color(0xFF0D9488) else Color(0xFF0F766E)
    val Mint: Color get() = if (isDark) Color(0xFF5EEAD4) else Color(0xFF0F766E)
    val TextMain: Color get() = if (isDark) Color(0xFFF2F7F9) else Color(0xFF12212B)
    val Muted: Color get() = if (isDark) Color(0xFF93A7B5) else Color(0xFF4E6779)
    val Faint: Color get() = if (isDark) Color(0xFF64798A) else Color(0xFF74899A)
    val Amber: Color get() = if (isDark) Color(0xFFFBBF24) else Color(0xFFB45309)
    val Red: Color get() = if (isDark) Color(0xFFF87171) else Color(0xFFDC2626)
    val HeroGradient: Brush get() = Brush.linearGradient(
        listOf(Color(0xFF0F766E), Color(0xFF14B8A6), Color(0xFF2DD4BF))
    )
    val CardGradient: Brush get() = Brush.linearGradient(
        if (isDark) listOf(Color(0xFF1A2E3E), Color(0xFF14222F))
        else listOf(Color(0xFFFFFFFF), Color(0xFFEFF5F8))
    )
}

/** Material 配色随外观切换；调用前 Palette.isDark 须已写入目标值。 */
fun chemColorScheme(dark: Boolean) = if (dark) darkColorScheme(
    primary = Palette.Teal,
    onPrimary = Color(0xFF04211D),
    secondary = Palette.Mint,
    background = Palette.Bg,
    onBackground = Palette.TextMain,
    surface = Palette.Surface,
    onSurface = Palette.TextMain,
    surfaceVariant = Palette.Surface2,
    onSurfaceVariant = Palette.Muted,
    outline = Palette.Stroke,
    error = Palette.Red
) else lightColorScheme(
    primary = Palette.Teal,
    onPrimary = Color(0xFFFFFFFF),
    secondary = Palette.Mint,
    background = Palette.Bg,
    onBackground = Palette.TextMain,
    surface = Palette.Surface,
    onSurface = Palette.TextMain,
    surfaceVariant = Palette.Surface2,
    onSurfaceVariant = Palette.Muted,
    outline = Palette.Stroke,
    error = Palette.Red
)

/** iOS 风按压缩放回弹：按下缩到 0.96，松手 spring 弹回。 */
@Composable
fun Modifier.pressScale(interaction: MutableInteractionSource): Modifier {
    val pressed by interaction.collectIsPressedAsState()
    val scale by animateFloatAsState(
        targetValue = if (pressed) 0.96f else 1f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioMediumBouncy,
            stiffness = Spring.StiffnessMedium
        ),
        label = "pressScale"
    )
    return this.scale(scale)
}

/** 可点击卡片（带按压回弹、无涟漪，贴近 iOS 质感）。 */
@Composable
fun PressableCard(
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    corner: Int = 20,
    brush: Brush = Palette.CardGradient,
    contentPadding: PaddingValues = PaddingValues(16.dp),
    content: @Composable () -> Unit
) {
    val interaction = remember { MutableInteractionSource() }
    Box(
        modifier = modifier
            .pressScale(interaction)
            .clip(RoundedCornerShape(corner.dp))
            .background(brush)
            .clickable(interactionSource = interaction, indication = null) { onClick() }
            .padding(contentPadding)
    ) { content() }
}

/** 列表错峰淡入上移入场。index 越大延迟越久（封顶，避免长列表等太久）。 */
@Composable
fun StaggeredIn(index: Int, content: @Composable () -> Unit) {
    var shown by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        delay((index.coerceAtMost(6) * 20).toLong())  // 短延迟防切页重影
        shown = true
    }
    val alpha by animateFloatAsState(
        if (shown) 1f else 0f, tween(220), label = "stagAlpha"
    )
    val offsetY by animateFloatAsState(
        if (shown) 0f else 10f,
        spring(dampingRatio = 0.85f, stiffness = Spring.StiffnessLow),
        label = "stagOffset"
    )
    Box(Modifier.graphicsLayer { this.alpha = alpha; translationY = offsetY }) { content() }
}

/** 圆角胶囊搜索框。 */
@Composable
fun CapsuleSearch(
    value: String,
    onValueChange: (String) -> Unit,
    hint: String,
    modifier: Modifier = Modifier
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .clip(CircleShape)
            .background(Palette.Surface2)
            .padding(horizontal = 16.dp, vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Icon(Icons.Filled.Search, contentDescription = "搜索", tint = Palette.Muted, modifier = Modifier.size(20.dp))
        Box(Modifier.weight(1f).padding(horizontal = 10.dp, vertical = 12.dp)) {
            if (value.isEmpty()) {
                Text(hint, color = Palette.Faint, fontSize = 15.sp, maxLines = 1,
                    overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            }
            BasicTextField(
                value = value,
                onValueChange = onValueChange,
                singleLine = true,
                textStyle = TextStyle(color = Palette.TextMain, fontSize = 15.sp),
                cursorBrush = SolidColor(Palette.Teal),
                modifier = Modifier.fillMaxWidth()
            )
        }
        if (value.isNotEmpty()) {
            IconButton(onClick = { onValueChange("") }, modifier = Modifier.size(36.dp)) {
                Icon(Icons.Filled.Clear, contentDescription = "清空", tint = Palette.Muted, modifier = Modifier.size(18.dp))
            }
        }
    }
}

/** 胶囊筛选行（分类动态生成）。 */
@Composable
fun CategoryCapsules(
    categories: List<String>,
    selected: String,
    onSelect: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    LazyRow(
        modifier = modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        contentPadding = PaddingValues(horizontal = 20.dp)
    ) {
        items(categories, key = { it }) { cat ->
            val isSel = cat == selected
            val interaction = remember { MutableInteractionSource() }
            Box(
                modifier = Modifier
                    .pressScale(interaction)
                    .clip(CircleShape)
                    .background(
                        if (isSel) Palette.HeroGradient
                        else Brush.linearGradient(listOf(Palette.Surface2, Palette.Surface2))
                    )
                    .clickable(interactionSource = interaction, indication = null) { onSelect(cat) }
                    .padding(horizontal = 16.dp, vertical = 9.dp)
            ) {
                Text(
                    cat,
                    color = if (isSel) Color(0xFF04211D) else Palette.Muted,
                    fontSize = 14.sp, maxLines = 1, softWrap = false,
                    fontWeight = if (isSel) FontWeight.Bold else FontWeight.Normal
                )
            }
        }
    }
}

/** 收藏星标，切换时弹跳。 */
@Composable
fun FavStar(fav: Boolean, onToggle: () -> Unit, modifier: Modifier = Modifier) {
    var bounce by remember { mutableStateOf(false) }
    val scale by animateFloatAsState(
        targetValue = if (bounce) 1.45f else 1f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioHighBouncy,
            stiffness = Spring.StiffnessMedium
        ),
        finishedListener = { bounce = false },
        label = "favBounce"
    )
    IconButton(
        onClick = { bounce = true; onToggle() },
        modifier = modifier.size(44.dp)
    ) {
        Icon(
            imageVector = if (fav) Icons.Filled.Star else Icons.Outlined.StarBorder,
            contentDescription = if (fav) "取消收藏" else "收藏",
            tint = if (fav) Palette.Amber else Palette.Faint,
            modifier = Modifier.size(24.dp).scale(scale)
        )
    }
}

/** 难度星级（1~5）。 */
@Composable
fun LevelStars(level: Int) {
    Row(horizontalArrangement = Arrangement.spacedBy(2.dp)) {
        for (i in 1..5) {
            Icon(
                Icons.Filled.Star,
                contentDescription = null,
                tint = if (i <= level) Palette.Amber else Palette.Stroke,
                modifier = Modifier.size(15.dp)
            )
        }
    }
}

@Composable
fun SectionTitle(title: String, modifier: Modifier = Modifier, trailing: String? = null) {
    Row(
        modifier = modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Box(
            Modifier.size(width = 4.dp, height = 18.dp)
                .clip(RoundedCornerShape(2.dp))
                .background(Palette.HeroGradient)
        )
        Spacer(Modifier.size(8.dp))
        Text(title, color = Palette.TextMain, fontSize = 18.sp, fontWeight = FontWeight.Bold,
            maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f, fill = false))
        if (trailing != null) {
            Spacer(Modifier.weight(1f))
            Text(trailing, color = Palette.Faint, fontSize = 13.sp, maxLines = 1, softWrap = false)
        }
    }
}

/** 详情页信息区块。 */
@Composable
fun InfoBlock(title: String, body: String) {
    if (body.isBlank()) return
    Column(Modifier.fillMaxWidth().padding(vertical = 6.dp)) {
        Text(title, color = Palette.Mint, fontSize = 14.sp, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(4.dp))
        ChemText(body, color = Palette.TextMain, fontSize = 15.sp, lineHeight = 23.sp)
    }
}

@Composable
fun BulletBlock(title: String, items: List<String>, numbered: Boolean = false) {
    if (items.isEmpty()) return
    Column(Modifier.fillMaxWidth().padding(vertical = 6.dp)) {
        if (title.isNotBlank()) {
            Text(title, color = Palette.Mint, fontSize = 14.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(4.dp))
        }
        items.forEachIndexed { i, item ->
            Row(Modifier.padding(vertical = 2.dp)) {
                Text(
                    if (numbered) "${i + 1}. " else "• ",
                    color = Palette.Teal, fontSize = 15.sp, fontWeight = FontWeight.Bold
                )
                ChemText(item, color = Palette.TextMain, fontSize = 15.sp, lineHeight = 23.sp, modifier = Modifier.weight(1f))
            }
        }
    }
}

@Composable
fun TagChip(text: String, color: Color = Palette.Teal) {
    Box(
        Modifier.clip(CircleShape)
            .background(color.copy(alpha = 0.16f))
            .padding(horizontal = 10.dp, vertical = 4.dp)
    ) {
        Text(text, color = color, fontSize = 12.sp, fontWeight = FontWeight.Medium,
            maxLines = 1, softWrap = false)
    }
}

@Composable
fun EmptyState(text: String) {
    Column(
        Modifier.fillMaxWidth().padding(vertical = 48.dp, horizontal = 32.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text("🧪", fontSize = 40.sp)
        Spacer(Modifier.height(12.dp))
        Text(text, color = Palette.Muted, fontSize = 15.sp)
    }
}

@Composable
fun ScreenHeader(title: String, subtitle: String? = null) {
    Column(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 8.dp)) {
        Text(title, color = Palette.TextMain, fontSize = 28.sp, fontWeight = FontWeight.ExtraBold,
            maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
        if (subtitle != null) {
            Spacer(Modifier.height(2.dp))
            Text(subtitle, color = Palette.Muted, fontSize = 14.sp, maxLines = 2, lineHeight = 19.sp)
        }
    }
}

// ---------- 横杠分数文本（解析 \frac{分子}{分母}，手写式上下排版，禁用斜杠） ----------

sealed interface ChemToken {
    data class Txt(val s: String) : ChemToken
    data class Frac(val num: List<ChemToken>, val den: List<ChemToken>) : ChemToken
}

object ChemTextParser {
    fun parse(s: String): List<ChemToken> {
        var i = 0
        fun parseUntilBrace(): List<ChemToken> {
            val tokens = mutableListOf<ChemToken>()
            val buf = StringBuilder()
            fun flush() { if (buf.isNotEmpty()) { tokens += ChemToken.Txt(buf.toString()); buf.clear() } }
            while (i < s.length) {
                when {
                    s[i] == '}' -> { i++; break }
                    s.startsWith("\\frac{", i) -> {
                        flush(); i += 6
                        val num = parseUntilBrace()
                        var den: List<ChemToken> = emptyList()
                        if (i < s.length && s[i] == '{') { i++; den = parseUntilBrace() }
                        tokens += ChemToken.Frac(num, den)
                    }
                    else -> { buf.append(s[i]); i++ }
                }
            }
            flush()
            return tokens
        }
        return parseUntilBrace()
    }

    /** 纯文本切短片段便于流式换行。 */
    fun flatten(s: String): List<ChemToken> = parse(s).flatMap { t ->
        if (t is ChemToken.Txt) chunk(t.s).map { ChemToken.Txt(it) } else listOf(t)
    }

    private fun chunk(t: String): List<String> {
        val out = mutableListOf<String>(); val cur = StringBuilder()
        for (ch in t) {
            cur.append(ch)
            if (ch in "，。；：、,. ;:" || cur.length >= 12) { out += cur.toString(); cur.clear() }
        }
        if (cur.isNotEmpty()) out += cur.toString()
        return out
    }

    /** 搜索归一化：剥离分数标记。 */
    fun stripMarkup(s: String): String =
        s.replace("\\frac", "").replace("{", "").replace("}", "")
}

/**
 * 横杠分数文本：分子在上、分母在下、横线只覆盖分子分母较宽者。
 * 无分数标记时退化为普通 Text。
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ChemText(
    text: String,
    color: Color = Palette.TextMain,
    fontSize: androidx.compose.ui.unit.TextUnit = 15.sp,
    fontWeight: FontWeight = FontWeight.Normal,
    lineHeight: androidx.compose.ui.unit.TextUnit = (fontSize.value * 1.45f).sp,
    modifier: Modifier = Modifier,
    centered: Boolean = false
) {
    if (!text.contains("\\frac{")) {
        Text(text, color = color, fontSize = fontSize, fontWeight = fontWeight,
            lineHeight = lineHeight, modifier = modifier)
        return
    }
    val tokens = remember(text) { ChemTextParser.flatten(text) }
    FlowRow(
        modifier = modifier,
        horizontalArrangement = if (centered) Arrangement.Center else Arrangement.Start,
        verticalArrangement = Arrangement.Center
    ) {
        tokens.forEach { ChemTokenView(it, color, fontSize, fontWeight) }
    }
}

@Composable
private fun ChemTokenView(
    token: ChemToken, color: Color,
    fontSize: androidx.compose.ui.unit.TextUnit, fontWeight: FontWeight
) {
    when (token) {
        is ChemToken.Txt -> Text(token.s, color = color, fontSize = fontSize, fontWeight = fontWeight)
        is ChemToken.Frac -> {
            val sub = (fontSize.value * 0.82f).sp
            Column(
                Modifier.width(IntrinsicSize.Max).padding(horizontal = 2.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                ChemInlineTokens(token.num, color, sub, fontWeight)
                Box(Modifier.fillMaxWidth().height(1.4.dp).background(color))
                ChemInlineTokens(token.den, color, sub, fontWeight)
            }
        }
    }
}

@Composable
private fun ChemInlineTokens(
    tokens: List<ChemToken>, color: Color,
    fontSize: androidx.compose.ui.unit.TextUnit, fontWeight: FontWeight
) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        tokens.forEach { ChemTokenView(it, color, fontSize, fontWeight) }
    }
}
