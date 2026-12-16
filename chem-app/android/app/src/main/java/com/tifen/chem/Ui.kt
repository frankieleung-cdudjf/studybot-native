package com.tifen.chem

import androidx.compose.material3.ripple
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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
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
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.style.BaselineShift
import androidx.compose.ui.text.withStyle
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
    /** 动态取色（Android 12+，设置可选）：开启时由 MainActivity 写入系统主色。 */
    var accentOverride by mutableStateOf<Color?>(null)

    val Bg: Color get() = if (isDark) Color(0xFF0B141D) else Color(0xFFF3F7F9)
    val BgDeep: Color get() = if (isDark) Color(0xFF08101A) else Color(0xFFE7EEF2)
    val Surface: Color get() = if (isDark) Color(0xFF15222E) else Color(0xFFFFFFFF)
    val Surface2: Color get() = if (isDark) Color(0xFF1C2E3D) else Color(0xFFE4EDF2)
    val Stroke: Color get() = if (isDark) Color(0xFF24384A) else Color(0xFFCBD9E2)
    val Teal: Color get() = accentOverride ?: if (isDark) Color(0xFF2DD4BF) else Color(0xFF0D9488)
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

/** 按压缩放回弹（保留丝滑动画质感）：按下缩到 0.96，松手 spring 弹回。 */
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

/** 可点击卡片：安卓 Material 涟漪 + 按压回弹弹簧动画。 */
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
            .clickable(interactionSource = interaction, indication = ripple()) { onClick() }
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
            .heightIn(min = 56.dp)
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
            IconButton(onClick = { onValueChange("") }, modifier = Modifier.size(48.dp)) {
                Icon(Icons.Filled.Clear, contentDescription = "清空", tint = Palette.Muted, modifier = Modifier.size(18.dp))
            }
        }
    }
}

/** 胶囊筛选行（分类动态生成，自动换行）。 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun CategoryCapsules(
    categories: List<String>,
    selected: String,
    onSelect: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    // 筛选 chip 自动换行（大字体/长分类不横向裁切），安卓 Material 筛选习惯
    FlowRow(
        modifier = modifier.fillMaxWidth().padding(horizontal = 20.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        categories.forEach { cat ->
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
                    .heightIn(min = 40.dp)
                    .clickable(interactionSource = interaction, indication = ripple()) { onSelect(cat) }
                    .padding(horizontal = 16.dp, vertical = 9.dp)
            ) {
                Text(
                    cat,
                    color = if (isSel) Color(0xFF04211D) else Palette.Muted,
                    fontSize = 14.sp, maxLines = 2,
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
        modifier = modifier.size(48.dp)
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

/**
 * 标签色可读性：浅色模式下把亮色标签字压暗（白字在深色渐变上保留），
 * 避免黄/绿/蓝亮字压浅底看不清；深色模式原样。
 */
fun readableOnSurface(color: Color): Color {
    if (Palette.isDark) return color
    if (color.red > 0.9f && color.green > 0.9f && color.blue > 0.9f) return color
    val k = 0.52f
    return Color(color.red * k, color.green * k, color.blue * k, color.alpha)
}

@Composable
fun TagChip(text: String, color: Color = Palette.Teal) {
    Box(
        Modifier.clip(CircleShape)
            .background(color.copy(alpha = 0.16f))
            .heightIn(min = 28.dp)
            .padding(horizontal = 10.dp, vertical = 4.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(text, color = readableOnSurface(color), fontSize = 12.sp,
            fontWeight = FontWeight.Medium, maxLines = 2)
    }
}

/**
 * 可换行横排（chip/标签/难度行专用）：窄屏与大字体下自动折行，
 * 杜绝 Row 挤压逐字竖排。内部统一 OptIn，调用方无需标注。
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun WrapRow(
    modifier: Modifier = Modifier,
    horizontalArrangement: Arrangement.Horizontal = Arrangement.spacedBy(8.dp),
    verticalArrangement: Arrangement.Vertical = Arrangement.spacedBy(8.dp),
    content: @Composable () -> Unit
) {
    FlowRow(
        modifier = modifier,
        horizontalArrangement = horizontalArrangement,
        verticalArrangement = verticalArrangement,
        content = { content() }
    )
}

/**
 * 用户可见文案兜底清洗：数据侧模板句/内部话术即使被某表面直显，
 * 也先转成用户语言（不改数据文件，避免与数据线冲突）。
 */
fun userFacingText(raw: String): String {
    var s = raw
    val replacements = listOf(
        "高中阶段不要求ΔH数值,仅定性判断见反应类型" to "只需判断吸热还是放热，不要求记 ΔH 数值。",
        "高中阶段不要求ΔH数值，仅定性判断见反应类型" to "只需判断吸热还是放热，不要求记 ΔH 数值。",
        "ΔH数值未收录" to "只需判断吸热还是放热",
        "有现成实验 3D 场景,高考核心实验反应" to "高考核心实验反应",
        "有现成实验 3D 场景，高考核心实验反应" to "高考核心实验反应",
        "高考核心类别(离子反应/电化学/气体制备与检验)" to "高考核心：离子反应、电化学、气体制备与检验",
        "数据标注：" to "", "数据标注 " to "", "内置精选：" to "",
        "真 3D PBR 渲染" to "3D 模型", "真3D" to "3D", "真 3D" to "3D",
        "逐件建模" to "完整装置", "逐条建模" to "完整装置",
        "模型简标" to "模型标注", "粒子预算" to "画面效果",
        "防发烫" to "发热控制"
    )
    for ((a, b) in replacements) s = s.replace(a, b)
    return s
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
// 安卓原生 Compose Text/FlowRow 实现，字号走 sp 随系统字体缩放适配。

sealed interface ChemToken {
    data class Txt(val s: String) : ChemToken
    data class Frac(val num: List<ChemToken>, val den: List<ChemToken>) : ChemToken
}

object ChemTextParser {
    /**
     * 渲染规范化（与数据规范化同口径，兜底未规范文本）：斜杠分数→横杠分数标记、
     * 单位斜杠→负指数、LaTeX/$ 残留清理、全角数学符号→半角、化学式上下标补齐。
     * _b/_c/K_c/k_正 等 Unicode 无下标字母保留标记，由基线偏移渲染。
     */
    fun normalize(raw: String): String {
        var s = raw
        s = s.replace("＋", "+").replace("＝", "=").replace("＜", "<")
            .replace("＞", ">").replace("－", "−").replace("＿", "_")
            .replace("．", ".")
        s = Regex("""--([^->]{1,30})-->""").replace(s) { "—" + it.groupValues[1] + "→" }
        s = s.replace("-->", "→")
        listOf(
            "mol/(L·s)" to "mol·L⁻¹·s⁻¹", "kJ/mol" to "kJ·mol⁻¹",
            "J/mol" to "J·mol⁻¹", "g/mol" to "g·mol⁻¹", "L/mol" to "L·mol⁻¹",
            "mol/L" to "mol·L⁻¹", "mg/L" to "mg·L⁻¹", "g/L" to "g·L⁻¹",
            "g/mL" to "g·mL⁻¹", "L/min" to "L·min⁻¹"
        ).forEach { (a, b) -> s = s.replace(a, b) }
        s = Regex("""(?<![\w/.])(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)(?![\w/])""")
            .replace(s) { "\\frac{" + it.groupValues[1] + "}{" + it.groupValues[2] + "}" }
        return subFormula(s)
    }

    fun parse(s: String): List<ChemToken> {
        var i = 0
        fun parseUntilBrace(): List<ChemToken> {
            val tokens = mutableListOf<ChemToken>()
            val buf = StringBuilder()
            var depth = 0
            fun flush() { if (buf.isNotEmpty()) { tokens += ChemToken.Txt(buf.toString()); buf.clear() } }
            while (i < s.length) {
                when {
                    s.startsWith("\\frac{", i) && depth == 0 -> {
                        flush(); i += 6
                        val num = parseUntilBrace()
                        var den: List<ChemToken> = emptyList()
                        if (i < s.length && s[i] == '{') { i++; den = parseUntilBrace() }
                        tokens += ChemToken.Frac(num, den)
                    }
                    s[i] == '{' -> { depth++; buf.append(s[i]); i++ }
                    s[i] == '}' -> {
                        if (depth == 0) { i++; flush(); return tokens }
                        depth--; buf.append(s[i]); i++
                    }
                    else -> { buf.append(s[i]); i++ }
                }
            }
            flush()
            return tokens
        }
        return parseUntilBrace()
    }

    /** 纯文本切短片段便于流式换行；不切断 _x/^{…} 上下标标记。 */
    fun flatten(s: String): List<ChemToken> = parse(s).flatMap { t ->
        if (t is ChemToken.Txt) chunk(t.s).map { ChemToken.Txt(it) } else listOf(t)
    }

    private fun chunk(t: String): List<String> {
        val out = mutableListOf<String>(); val cur = StringBuilder()
        for (idx in t.indices) {
            val ch = t[idx]
            cur.append(ch)
            val next = t.getOrNull(idx + 1)
            val breakable = next == null || (next != '_' && next != '^' && ch != '_' && ch != '^')
            if (breakable && (ch in "，。；：、,. ;:" || cur.length >= 12)) {
                out += cur.toString(); cur.clear()
            }
        }
        if (cur.isNotEmpty()) out += cur.toString()
        return out
    }

    /**
     * 预览/搜索用纯文本：分数转普通分数符或括号式，上下标标记转 Unicode
     * 或去掉下划线，绝不把 \frac/_b 原样露给用户。
     */
    fun stripMarkup(raw: String): String {
        var s = normalize(raw)
        val vulgar = mapOf(
            "1/8" to "⅛", "1/4" to "¼", "1/2" to "½", "3/4" to "¾",
            "1/3" to "⅓", "2/3" to "⅔", "1/5" to "⅕", "1/6" to "⅙"
        )
        s = Regex("""\\frac\{([^{}]*)\}\{([^{}]*)\}""").replace(s) {
            vulgar[it.groupValues[1] + "/" + it.groupValues[2]]
                ?: ("（" + it.groupValues[1] + "/" + it.groupValues[2] + "）")
        }
        s = Regex("""[_^]\{([^{}]*)\}""").replace(s) { it.groupValues[1] }
        s = Regex("""_([A-Za-z]{1,2})(?![A-Za-z0-9])""").replace(s) { it.groupValues[1] }
        s = s.replace("\\frac", "").replace("{", "").replace("}", "")
        return s
    }
}

/** 带基线偏移上下标的文本：_b/_c/K_c/k_正/^{…} 等 Unicode 无对应字符时走此路。 */
@Composable
private fun ChemAnnotatedText(
    text: String, color: Color,
    fontSize: androidx.compose.ui.unit.TextUnit, fontWeight: FontWeight,
    lineHeight: androidx.compose.ui.unit.TextUnit = (fontSize.value * 1.45f).sp,
    modifier: Modifier = Modifier
) {
    val annotated = remember(text, fontSize) {
        buildAnnotatedString {
            var i = 0
            while (i < text.length) {
                val c = text[i]
                if ((c == '_' || c == '^') && i + 1 < text.length) {
                    val shift = if (c == '_') BaselineShift.Subscript else BaselineShift.Superscript
                    val style = SpanStyle(
                        fontSize = (fontSize.value * 0.72f).sp, baselineShift = shift
                    )
                    if (text[i + 1] == '{') {
                        val end = text.indexOf('}', i + 2)
                        if (end > i + 1) {
                            withStyle(style) { append(text.substring(i + 2, end)) }
                            i = end + 1
                            continue
                        }
                    } else if (text[i + 1].isLetterOrDigit() || text[i + 1] in "一-鿿") {
                        // _ad 吸附态等双字母下标
                        val len = if (text.startsWith("ad", i + 1)) 2 else 1
                        withStyle(style) { append(text.substring(i + 1, i + 1 + len)) }
                        i += 1 + len
                        continue
                    }
                }
                append(c)
                i++
            }
        }
    }
    Text(annotated, color = color, fontSize = fontSize, fontWeight = fontWeight,
        lineHeight = lineHeight, modifier = modifier)
}

/**
 * 横杠分数文本：分子在上、分母在下、横线只覆盖分子分母较宽者。
 * 无分数标记时退化为普通 Text（仍走规范化与上下标基线偏移）。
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
    val display = remember(text) { ChemTextParser.normalize(userFacingText(text)) }
    if (!display.contains("\\frac{")) {
        ChemAnnotatedText(display, color, fontSize, fontWeight, lineHeight, modifier)
        return
    }
    val tokens = remember(display) { ChemTextParser.flatten(display) }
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
        is ChemToken.Txt -> ChemAnnotatedText(token.s, color, fontSize, fontWeight)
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
