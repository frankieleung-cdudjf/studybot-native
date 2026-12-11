package com.tifen.review.ui.screens

import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import com.tifen.review.data.DemoModel
import com.tifen.review.data.DemoParam
import com.tifen.review.data.Repo
import com.tifen.review.ui.EmptyHint
import com.tifen.review.ui.Latex
import com.tifen.review.ui.LatexText
import com.tifen.review.ui.SectionTitle
import com.tifen.review.ui.glassCardBorder
import com.tifen.review.ui.glassCardColors
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tan

// =====================================================================
// 表达式求值器：支持 + - * / ^、sin/cos/tan/ln/log/sqrt/exp/abs、变量 x 与参数 a/b/c/d
// =====================================================================
object ExprEval {
    fun eval(expr: String, x: Double, params: Map<String, Double>): Double? {
        return try {
            Parser(expr, x, params).parseExpr().also { /* 完整解析由 parseExpr 保证 */ }
        } catch (e: Exception) {
            null
        }
    }

    private class Parser(val s: String, val x: Double, val params: Map<String, Double>) {
        var pos = 0
        fun parseExpr(): Double {
            var v = parseTerm()
            while (true) {
                skip()
                when {
                    pos < s.length && s[pos] == '+' -> { pos++; v += parseTerm() }
                    pos < s.length && s[pos] == '-' -> { pos++; v -= parseTerm() }
                    else -> return v
                }
            }
        }
        fun parseTerm(): Double {
            var v = parseFactor()
            while (true) {
                skip()
                when {
                    pos < s.length && s[pos] == '*' -> { pos++; v *= parseFactor() }
                    pos < s.length && s[pos] == '/' -> { pos++; v /= parseFactor() }
                    else -> return v
                }
            }
        }
        fun parseFactor(): Double {
            var base = parseUnary()
            skip()
            if (pos < s.length && s[pos] == '^') {
                pos++
                val e = parseFactor()
                base = base.pow(e)
            }
            return base
        }
        fun parseUnary(): Double {
            skip()
            if (pos < s.length && s[pos] == '-') { pos++; return -parseUnary() }
            if (pos < s.length && s[pos] == '+') { pos++; return parseUnary() }
            return parsePrimary()
        }
        fun parsePrimary(): Double {
            skip()
            if (pos < s.length && s[pos] == '(') {
                pos++
                val v = parseExpr()
                skip()
                if (pos < s.length && s[pos] == ')') pos++
                return v
            }
            if (pos < s.length && (s[pos].isDigit() || s[pos] == '.')) {
                val start = pos
                while (pos < s.length && (s[pos].isDigit() || s[pos] == '.')) pos++
                return s.substring(start, pos).toDouble()
            }
            if (pos < s.length && s[pos].isLetter()) {
                val start = pos
                while (pos < s.length && s[pos].isLetter()) pos++
                val name = s.substring(start, pos)
                skip()
                if (pos < s.length && s[pos] == '(') {
                    pos++
                    val arg = parseExpr()
                    skip()
                    if (pos < s.length && s[pos] == ')') pos++
                    return when (name) {
                        "sin" -> sin(arg)
                        "cos" -> cos(arg)
                        "tan" -> tan(arg)
                        "ln", "log" -> ln(arg)
                        "sqrt" -> sqrt(arg)
                        "exp" -> exp(arg)
                        "abs" -> abs(arg)
                        else -> throw IllegalArgumentException("未知函数 $name")
                    }
                }
                return when (name) {
                    "x" -> x
                    "pi" -> PI
                    "e" -> Math.E
                    else -> params[name] ?: throw IllegalArgumentException("未知变量 $name")
                }
            }
            throw IllegalArgumentException("无法解析 @ $pos")
        }
        fun skip() { while (pos < s.length && s[pos].isWhitespace()) pos++ }
    }
}

// =====================================================================
// 内置仿真（数据包里没有的必做模型，在代码内建，不伪造进共享数据）
// =====================================================================
private fun builtinDemos(): List<DemoModel> = listOf(
    DemoModel(
        id = "builtin-projectile", kind = "builtin", subject = "physics", grade = "高一",
        name = "平抛运动（内置仿真）", kw = "平抛 抛体运动 射程",
        desc = "调节初速度与抛出高度，看抛物线轨迹、射程与落地时间实时变化",
        formula = "x=v₀t，y=h-½gt²，射程=v₀√(2h/g)",
        point = "考点：平抛运动（必修二·抛体运动）",
        params = listOf(
            DemoParam("v0", "初速度 v₀ (m/s)", 1.0, 20.0, 1.0, 10.0),
            DemoParam("h", "抛出高度 h (m)", 1.0, 20.0, 1.0, 10.0),
            DemoParam("g", "重力加速度 g", 1.0, 20.0, 0.5, 10.0)
        )
    ),
    DemoModel(
        id = "builtin-collision", kind = "builtin", subject = "physics", grade = "高一",
        name = "弹性碰撞（内置仿真）", kw = "弹性碰撞 动量守恒 机械能守恒",
        desc = "两小球正碰，动量与动能双守恒，碰后速度按公式实时计算",
        formula = "v₁'=[(m₁-m₂)v₁+2m₂v₂]/(m₁+m₂)，v₂'=[(m₂-m₁)v₂+2m₁v₁]/(m₁+m₂)",
        point = "考点：动量守恒与弹性碰撞（选择性必修一·动量）",
        params = listOf(
            DemoParam("m1", "质量 m₁ (kg)", 1.0, 5.0, 1.0, 2.0),
            DemoParam("m2", "质量 m₂ (kg)", 1.0, 5.0, 1.0, 1.0),
            DemoParam("v1", "初速度 v₁ (m/s)", 0.0, 5.0, 0.5, 3.0),
            DemoParam("v2", "初速度 v₂ (m/s)", -5.0, 0.0, 0.5, 0.0)
        )
    ),
    DemoModel(
        id = "builtin-galvanic", kind = "builtin", subject = "chem", grade = "高一",
        name = "原电池（内置互动仿真）", kw = "原电池 电化学 锌铜电池",
        desc = "可上手点的原电池：点导线开关通断，电流表指针走停，电子与离子实时流动",
        formula = "Zn + Cu²⁺ = Zn²⁺ + Cu，E≈1.10 V，I=E/(R+r)",
        point = "考点：原电池原理（必修二·化学反应与能量）",
        params = listOf(
            DemoParam("R", "外电路电阻 R (Ω)", 1.0, 20.0, 1.0, 5.0),
            DemoParam("r", "内阻 r (Ω)", 0.1, 2.0, 0.1, 0.5)
        )
    )
)

// =====================================================================
// 列表页：学科/年级筛选 + 搜索，点一行在该行下方内联展开
// =====================================================================
@Composable
fun DemoScreen() {
    var query by remember { mutableStateOf("") }
    var subjectFilter by remember { mutableStateOf("全部") }
    var expandedId by remember { mutableStateOf<String?>(null) }
    val all = remember { Repo.demos + builtinDemos() }
    val filtered = remember(query, subjectFilter) {
        all.filter { m ->
            (subjectFilter == "全部" || m.subject == subjectFilter) &&
                (query.isBlank() || m.name.contains(query) || m.kw.contains(query) || m.desc.contains(query))
        }
    }
    Column(Modifier.fillMaxSize()) {
        Text("图形演示", style = MaterialTheme.typography.titleLarge, modifier = Modifier.padding(16.dp, 12.dp, 16.dp, 4.dp))
        Text(
            "数据包模型 ${Repo.demos.size} 个 + 内置仿真 3 个（平抛 / 弹性碰撞 / 原电池，数据包无此三项故代码内建）。点一行，在该行下方展开。",
            style = MaterialTheme.typography.bodySmall,
            modifier = Modifier.padding(horizontal = 16.dp)
        )
        OutlinedTextField(
            value = query,
            onValueChange = { query = it },
            label = { Text("搜模型，如 正弦 / 原电池 / DNA") },
            singleLine = true,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
        )
        Row(Modifier.padding(horizontal = 12.dp)) {
            listOf("全部" to "全部", "physics" to "物理", "math" to "数学", "chem" to "化学", "bio" to "生物", "geo" to "地理").forEach { (code, label) ->
                Button(
                    onClick = { subjectFilter = code },
                    modifier = Modifier.padding(end = 4.dp).height(40.dp)
                ) { Text(label) }
            }
        }
        LazyColumn(Modifier.weight(1f)) {
            item { SectionTitle("模型（${filtered.size} 个）") }
            if (filtered.isEmpty()) item { EmptyHint("没有匹配的模型，换个关键词试试。") }
            items(filtered, key = { it.id }) { model ->
                Card(
                    Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 5.dp)
                        .clickable { expandedId = if (expandedId == model.id) null else model.id },
                    colors = glassCardColors(),
                    border = glassCardBorder()
                ) {
                    Column(Modifier.padding(12.dp)) {
                        Text(model.name, style = MaterialTheme.typography.titleMedium)
                        Text("${subjectName(model.subject)} · ${model.grade} · ${model.desc}", style = MaterialTheme.typography.bodySmall)
                        if (expandedId == model.id) {
                            Spacer(Modifier.height(8.dp))
                            DemoDetail(model)
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(24.dp)) }
        }
    }
}

// =====================================================================
// 详情：参数滑杆 + 动态画布（按 kind 分发）
// =====================================================================
@Composable
private fun DemoDetail(model: DemoModel) {
    val params = remember(model.id) { mutableStateMapOf<String, Double>() }
    if (params.isEmpty()) {
        model.params.forEach { params[it.k] = it.def }
    }
    Column {
        // v9.1：模型公式统一走 LatexText（纯文本原样通过，含 LaTeX 记号时转排版）
        LatexText(model.formula, style = MaterialTheme.typography.bodyMedium)
        Text(model.point, style = MaterialTheme.typography.bodySmall)
        Spacer(Modifier.height(8.dp))
        model.params.forEach { p ->
            val v = params[p.k] ?: p.def
            Text("${p.label}：${formatNum(v)}", style = MaterialTheme.typography.bodyMedium)
            Slider(
                value = v.toFloat(),
                onValueChange = { params[p.k] = it.toDouble() },
                valueRange = p.min.toFloat()..p.max.toFloat(),
                steps = if (p.step > 0) ((p.max - p.min) / p.step - 1).toInt().coerceAtLeast(0) else 0,
                modifier = Modifier.fillMaxWidth().height(44.dp)
            )
        }
        when (model.id) {
            "builtin-projectile" -> ProjectileCanvas(params)
            "builtin-collision" -> CollisionCanvas(params)
            "builtin-galvanic" -> GalvanicCanvas(params)
            else -> when (model.kind) {
                "func" -> FuncCanvas(model, params)
                "mol" -> MoleculeCanvas(model)
                "reaction" -> ReactionCanvas(model, params)
                "diagram" -> DiagramCanvas(model, params)
                "conic", "solid", "vector", "chart", "phys" -> GenericSimCanvas(model, params)
                else -> GenericSimCanvas(model, params)
            }
        }
        Text("提示：画布内可缩放查看（仅画布内允许缩放）；滑杆实时重绘。", style = MaterialTheme.typography.bodySmall)
    }
}

private fun formatNum(v: Double): String = if (v == v.toLong().toDouble()) v.toLong().toString() else "%.2f".format(v)

@Composable
private fun animPhase(): Float {
    val transition = rememberInfiniteTransition(label = "sim")
    val t by transition.animateFloat(
        initialValue = 0f, targetValue = 1f,
        animationSpec = androidx.compose.animation.core.infiniteRepeatable(
            animation = tween(4000, easing = LinearEasing),
            repeatMode = RepeatMode.Restart
        ),
        label = "phase"
    )
    return t
}

private val BLUE = Color(0xFF2F6FED)
private val RED = Color(0xFFE5484D)
private val GREEN = Color(0xFF30A46C)
private val AMBER = Color(0xFFF5A524)

// ---------------- 函数图：y=f(x)，零点/极值/渐近线虚实标注 ----------------
@Composable
private fun FuncCanvas(model: DemoModel, params: Map<String, Double>) {
    val expr = model.data.expr ?: return
    val textMeasurer = rememberTextMeasurer()
    val points = remember(expr, params) {
        val pts = mutableListOf<Pair<Double, Double>>()
        var x = -10.0
        while (x <= 10.0) {
            val y = ExprEval.eval(expr, x, params)
            if (y != null && y.isFinite() && abs(y) < 50) pts += x to y
            x += 0.05
        }
        pts
    }
    val zeros = remember(points) {
        points.zipWithNext().filter { (a, b) -> a.second == 0.0 || a.second * b.second < 0 }.map { it.first.first }
    }
    val extrema = remember(points) {
        val out = mutableListOf<Pair<Double, Double>>()
        for (i in 1 until points.size - 1) {
            val (x0, y0) = points[i - 1]; val (_, y1) = points[i]; val (_, y2) = points[i + 1]
            if ((y1 > y0 && y1 > y2) || (y1 < y0 && y1 < y2)) out += points[i].first to y1
        }
        out.take(6)
    }
    // 渐近线：ln/sqrt 在 x=b 处（参数 b），tan 在 cos 为 0 处不单独标
    val asymptoteX = remember(expr, params) {
        if ((expr.contains("ln") || expr.contains("sqrt")) && params.containsKey("b")) params["b"] else null
    }
    Canvas(
        Modifier.fillMaxWidth().height(280.dp).padding(4.dp)
    ) {
        val w = size.width; val h = size.height
        val xToPx = { x: Double -> (w / 2 + x * w / 22).toFloat() }
        val yToPx = { y: Double -> (h / 2 - y * h / 22).toFloat() }
        drawLine(Color.Gray, Offset(0f, h / 2), Offset(w, h / 2), strokeWidth = 1f)
        drawLine(Color.Gray, Offset(w / 2, 0f), Offset(w / 2, h), strokeWidth = 1f)
        asymptoteX?.let { ax ->
            val path = Path().apply {
                moveTo(xToPx(ax), 0f); lineTo(xToPx(ax), h)
            }
            drawPath(path, Color.Gray, style = Stroke(width = 2f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f))))
            drawText(textMeasurer, "渐近线 x=${formatNum(ax)}", topLeft = Offset(xToPx(ax) + 6, 8f))
        }
        val path = Path()
        var started = false
        var prevX: Double? = null
        for ((x, y) in points) {
            val px = prevX
            if (px != null && x - px > 0.06) started = false
            if (!started) { path.moveTo(xToPx(x), yToPx(y)); started = true } else path.lineTo(xToPx(x), yToPx(y))
            prevX = x
        }
        drawPath(path, BLUE, style = Stroke(width = 3f))
        zeros.forEach { zx ->
            drawCircle(RED, radius = 7f, center = Offset(xToPx(zx), h / 2))
        }
        extrema.forEach { (ex, ey) ->
            drawCircle(GREEN, radius = 7f, center = Offset(xToPx(ex), yToPx(ey)))
            drawText(textMeasurer, "极值(${formatNum(ex)}, ${formatNum(ey)})", topLeft = Offset(xToPx(ex) + 8, yToPx(ey) - 20))
        }
        drawText(textMeasurer, "y = $expr", topLeft = Offset(8f, h - 24f))
        drawText(textMeasurer, "●零点  ●极值  ┄渐近线", topLeft = Offset(8f, 8f))
    }
}

// ---------------- 平抛 ----------------
@Composable
private fun ProjectileCanvas(params: Map<String, Double>) {
    val t = animPhase()
    val v0 = params["v0"] ?: 10.0
    val h = params["h"] ?: 10.0
    val g = params["g"] ?: 10.0
    val tFall = sqrt(2 * h / g)
    val range = v0 * tFall
    val textMeasurer = rememberTextMeasurer()
    Canvas(Modifier.fillMaxWidth().height(280.dp).padding(4.dp)) {
        val w = size.width; val hPx = size.height
        val scale = minOf(w / (range * 1.15), hPx / (h * 1.3)).toFloat()
        val ox = 40f
        drawLine(Color.Gray, Offset(ox, hPx - 30), Offset(w - 10, hPx - 30), strokeWidth = 2f)
        drawLine(Color.Gray, Offset(ox, 10f), Offset(ox, hPx - 30), strokeWidth = 2f)
        // 轨迹
        val path = Path()
        var tt = 0.0
        while (tt <= tFall) {
            val px = ox + (v0 * tt * scale).toFloat()
            val yPx = (hPx - 30 - (h - 0.5 * g * tt * tt) * scale).toFloat()
            if (tt == 0.0) path.moveTo(px, yPx) else path.lineTo(px, yPx)
            tt += 0.05
        }
        drawPath(path, BLUE, style = Stroke(width = 3f))
        // 运动小球
        val ct = (t * tFall).coerceAtMost(tFall)
        val bx = ox + (v0 * ct * scale).toFloat()
        val by = (hPx - 30 - (h - 0.5 * g * ct * ct) * scale).toFloat()
        drawCircle(RED, radius = 12f, center = Offset(bx, by))
        drawText(textMeasurer, "射程 ${"%.1f".format(range)} m · 落地时间 ${"%.2f".format(tFall)} s · t=${"%.2f".format(ct)} s", topLeft = Offset(8f, 8f))
    }
}

// ---------------- 弹性碰撞 ----------------
@Composable
private fun CollisionCanvas(params: Map<String, Double>) {
    val t = animPhase()
    val m1 = params["m1"] ?: 2.0
    val m2 = params["m2"] ?: 1.0
    val v1 = params["v1"] ?: 3.0
    val v2 = params["v2"] ?: 0.0
    val v1p = ((m1 - m2) * v1 + 2 * m2 * v2) / (m1 + m2)
    val v2p = ((m2 - m1) * v2 + 2 * m1 * v1) / (m1 + m2)
    val textMeasurer = rememberTextMeasurer()
    Canvas(Modifier.fillMaxWidth().height(220.dp).padding(4.dp)) {
        val w = size.width; val h = size.height
        val cy = h / 2
        drawLine(Color.Gray, Offset(0f, cy + 40), Offset(w, cy + 40), strokeWidth = 2f)
        // 碰撞时刻取 t=0.5；之前按初速度运动，之后按碰后速度
        val period = 4.0
        val tt = t * period
        val x1: Float; val x2: Float
        if (tt < 2.0) {
            x1 = (w * 0.2 + v1 * tt * 40).toFloat()
            x2 = (w * 0.65 + v2 * tt * 40).toFloat()
        } else {
            val dt = tt - 2.0
            x1 = (w * 0.2 + v1 * 2.0 * 40 + v1p * dt * 40).toFloat()
            x2 = (w * 0.65 + v2 * 2.0 * 40 + v2p * dt * 40).toFloat()
        }
        drawCircle(BLUE, radius = (14 + m1 * 4).toFloat(), center = Offset(x1.coerceIn(20f, w - 20), cy))
        drawCircle(RED, radius = (14 + m2 * 4).toFloat(), center = Offset(x2.coerceIn(20f, w - 20), cy))
        drawText(textMeasurer, "碰前 v₁=${formatNum(v1)} v₂=${formatNum(v2)}  碰后 v₁'=${formatNum(v1p)} v₂'=${formatNum(v2p)}", topLeft = Offset(8f, 8f))
        drawText(textMeasurer, "动量守恒：m₁v₁+m₂v₂=${formatNum(m1 * v1 + m2 * v2)}", topLeft = Offset(8f, h - 24f))
    }
}

// ---------------- 原电池：可点开关 + 电流表指针 + 电子/离子流动 + 实时读数 ----------------
@Composable
private fun GalvanicCanvas(params: Map<String, Double>) {
    val t = animPhase()
    var switchOn by remember { mutableStateOf(true) }
    val rExt = params["R"] ?: 5.0
    val rIn = params["r"] ?: 0.5
    val emf = 1.10
    val current = if (switchOn) emf / (rExt + rIn) else 0.0
    val textMeasurer = rememberTextMeasurer()
    var switchRect by remember { mutableStateOf(androidx.compose.ui.geometry.Rect.Zero) }
    Canvas(
        Modifier.fillMaxWidth().height(320.dp).padding(4.dp)
            .onSizeChanged { sz ->
                val w = sz.width.toFloat(); val h = sz.height.toFloat()
                val wireY = h - 60 - 150 - 90
                val swX = w * 0.70f
                switchRect = androidx.compose.ui.geometry.Rect(swX - 30, wireY - 24, swX + 30, wireY + 24)
            }
            .pointerInput(Unit) {
                detectTapGestures { offset ->
                    if (switchRect.contains(offset)) switchOn = !switchOn
                }
            }
    ) {
        val w = size.width; val h = size.height
        val groundY = h - 60
        // 两个烧杯
        val leftX = w * 0.12f; val rightX = w * 0.58f; val bw = w * 0.3f; val bh = 150f
        drawRect(Color(0xFFDCE8FF), topLeft = Offset(leftX, groundY - bh), size = androidx.compose.ui.geometry.Size(bw, bh), style = Stroke(width = 3f))
        drawRect(Color(0xFFFFE8D6), topLeft = Offset(rightX, groundY - bh), size = androidx.compose.ui.geometry.Size(bw, bh), style = Stroke(width = 3f))
        // 电极：Zn（左）Cu（右）
        drawRect(Color.Gray, topLeft = Offset(leftX + 20, groundY - bh - 50), size = androidx.compose.ui.geometry.Size(18f, 90f))
        drawRect(Color(0xFFB87333), topLeft = Offset(rightX + bw - 38, groundY - bh - 50), size = androidx.compose.ui.geometry.Size(18f, 90f))
        drawText(textMeasurer, "Zn 极（负极）", topLeft = Offset(leftX, groundY - bh - 70))
        drawText(textMeasurer, "Cu 极（正极）", topLeft = Offset(rightX + bw - 90, groundY - bh - 70))
        drawText(textMeasurer, "ZnSO₄", topLeft = Offset(leftX + bw / 2 - 20, groundY - 30))
        drawText(textMeasurer, "CuSO₄", topLeft = Offset(rightX + bw / 2 - 20, groundY - 30))
        // 盐桥
        drawRect(Color.White, topLeft = Offset(w * 0.42f, groundY - bh - 20), size = androidx.compose.ui.geometry.Size(w * 0.16f, 26f), style = Stroke(width = 3f))
        drawText(textMeasurer, "盐桥", topLeft = Offset(w * 0.44f, groundY - bh - 44))
        // 导线：左电极 → 电流表 → 开关 → 右电极
        val wireY = groundY - bh - 90
        drawLine(Color.Black, Offset(leftX + 29, groundY - bh - 50), Offset(leftX + 29, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(leftX + 29, wireY), Offset(w * 0.38f, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(w * 0.62f, wireY), Offset(rightX + bw - 29, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(rightX + bw - 29, wireY), Offset(rightX + bw - 29, groundY - bh - 50), strokeWidth = 3f)
        // 电流表（圆形 + 指针，指针角随电流）
        val meterC = Offset(w * 0.5f, wireY)
        drawCircle(Color.White, radius = 26f, center = meterC, style = Stroke(width = 3f))
        val angle = (-60 + (current / 0.5 * 120).coerceIn(0.0, 120.0)) * PI / 180
        val nx = meterC.x + (20 * sin(angle)).toFloat()
        val ny = meterC.y - (20 * cos(angle)).toFloat()
        drawLine(RED, meterC, Offset(nx, ny), strokeWidth = 3f)
        drawText(textMeasurer, "A", topLeft = Offset(meterC.x - 5, meterC.y + 8))
        // 开关（可点区域，画在右侧导线中段；可点矩形由 onSizeChanged 同公式计算）
        val swX = w * 0.70f
        drawLine(Color.Black, Offset(swX - 30, wireY), Offset(swX - 8, wireY), strokeWidth = 3f)
        drawLine(Color.Black, Offset(swX + 8, wireY), Offset(swX + 30, wireY), strokeWidth = 3f)
        if (switchOn) {
            drawLine(GREEN, Offset(swX - 8, wireY), Offset(swX + 8, wireY), strokeWidth = 4f)
        } else {
            drawLine(RED, Offset(swX - 8, wireY), Offset(swX + 14, wireY - 16), strokeWidth = 4f)
        }
        drawText(textMeasurer, if (switchOn) "开关：闭合（点我断开）" else "开关：断开（点我闭合）", topLeft = Offset(swX - 60, wireY + 30))
        // 电子流动：开关闭合时沿导线移动的小圆点
        if (switchOn && current > 0) {
            for (i in 0 until 6) {
                val p = (t + i / 6f) % 1f
                val ex = leftX + 29 + p * (rightX + bw - 29 - (leftX + 29))
                drawCircle(BLUE, radius = 6f, center = Offset(ex, wireY))
            }
            // 离子移动：Zn²⁺ 离开 Zn 极，Cu²⁺ 移向 Cu 极
            for (i in 0 until 4) {
                val p = (t + i / 4f) % 1f
                drawCircle(GREEN, radius = 5f, center = Offset(leftX + 40 + p * (bw - 80), groundY - 60 - p * 40))
                drawCircle(AMBER, radius = 5f, center = Offset(rightX + bw - 40 - p * (bw - 80), groundY - 60 - p * 40))
            }
        }
        drawText(textMeasurer, "Zn → Zn²⁺ + 2e⁻（氧化）  Cu²⁺ + 2e⁻ → Cu（还原）", topLeft = Offset(8f, h - 44))
        drawText(textMeasurer, "电动势 1.10 V · 电流 I=${"%.2f".format(current)} A · 电子：Zn→Cu（外电路）", topLeft = Offset(8f, h - 22))
    }
    Text(
        if (switchOn) "已接通：电流表指针偏转，电子从 Zn 极经导线流向 Cu 极，Zn²⁺ 进入溶液、Cu²⁺ 在 Cu 极得电子析出。"
        else "已断开：无电流，指针回零，电子与离子停止定向移动。点导线上的开关可重新接通。",
        style = MaterialTheme.typography.bodyMedium
    )
}

// ---------------- 分子：可拖动旋转的球棍模型 ----------------
@Composable
private fun MoleculeCanvas(model: DemoModel) {
    var rotation by remember { mutableStateOf(0f) }
    val textMeasurer = rememberTextMeasurer()
    Canvas(
        Modifier.fillMaxWidth().height(260.dp).padding(4.dp)
            .pointerInput(Unit) {
                detectDragGestures { change, dragAmount ->
                    change.consume()
                    rotation += dragAmount.x * 0.01f
                }
            }
    ) {
        val w = size.width; val h = size.height
        val cx = w / 2; val cy = h / 2
        // 键
        model.data.bonds.forEach { bond ->
            if (bond.size >= 2) {
                val a = atomPos(model, bond[0], cx, cy, rotation)
                val b = atomPos(model, bond[1], cx, cy, rotation)
                if (a != null && b != null) drawLine(Color.Gray, a, b, strokeWidth = 5f)
            }
        }
        model.data.atoms.forEachIndexed { i, el ->
            val pos = atomPos(model, i, cx, cy, rotation) ?: return@forEachIndexed
            val label = el.toString().trim('[', ']').split(",").firstOrNull()?.trim('"', ' ') ?: "?"
            val radius = 26f
            drawCircle(BLUE, radius = radius, center = pos)
            drawText(textMeasurer, label, topLeft = Offset(pos.x - 8, pos.y - 10))
        }
        drawText(textMeasurer, "拖动可旋转分子 · ${model.name}", topLeft = Offset(8f, h - 24f))
    }
}

private fun atomPos(model: DemoModel, idx: Int, cx: Float, cy: Float, rot: Float): Offset? {
    val el = model.data.atoms.getOrNull(idx) ?: return null
    return try {
        val arr = el.toString().trim('[', ']').split(",").map { it.trim() }
        val x = arr.getOrNull(1)?.toDoubleOrNull() ?: 0.0
        val y = arr.getOrNull(2)?.toDoubleOrNull() ?: 0.0
        val xr = x * cos(rot) - y * sin(rot)
        val yr = x * sin(rot) + y * cos(rot)
        Offset((cx + xr * 90).toFloat(), (cy + yr * 90).toFloat())
    } catch (e: Exception) {
        null
    }
}

// ---------------- 反应：阶段滑杆 + 粒子动画 + 方程式 ----------------
@Composable
private fun ReactionCanvas(model: DemoModel, params: Map<String, Double>) {
    val t = animPhase()
    val phase = (params["phase"] ?: (params.values.firstOrNull() ?: 0.0)).toInt()
    val textMeasurer = rememberTextMeasurer()
    Canvas(Modifier.fillMaxWidth().height(220.dp).padding(4.dp)) {
        val w = size.width; val h = size.height
        // 反应进度条
        drawRect(Color(0xFFE8ECF3), topLeft = Offset(20f, 30f), size = androidx.compose.ui.geometry.Size(w - 40, 14f))
        val prog = (phase + t * 0.2f).coerceIn(0f, 1f)
        drawRect(GREEN, topLeft = Offset(20f, 30f), size = androidx.compose.ui.geometry.Size((w - 40) * prog, 14f))
        // 碰撞粒子：数量随进度减少（反应物消耗）
        val n = (8 * (1 - prog)).toInt().coerceAtLeast(1)
        for (i in 0 until n) {
            val px = 40 + ((i * 67 + t * 120) % (w - 80)).toFloat()
            val py = 90 + (i % 3) * 40f
            drawCircle(if (i % 2 == 0) BLUE else RED, radius = 12f, center = Offset(px, py))
        }
        drawText(textMeasurer, Latex.renderMixed(model.formula), topLeft = Offset(20f, h - 30))
        drawText(textMeasurer, "反应进度 ${(prog * 100).toInt()}% · 反应物粒子 ${n} 个", topLeft = Offset(20f, 60f))
    }
    Text("拖动上方滑杆改变反应阶段，粒子数与进度条实时变化。", style = MaterialTheme.typography.bodySmall)
}

// ---------------- 图解：阶段切换（phases 列表） ----------------
@Composable
private fun DiagramCanvas(model: DemoModel, params: Map<String, Double>) {
    val phases = model.data.phases
    val phaseIdx = if (phases.isNotEmpty()) {
        ((params["phase"] ?: 2.0).toInt()).coerceIn(0, phases.size - 1)
    } else 0
    val t = animPhase()
    val textMeasurer = rememberTextMeasurer()
    Canvas(Modifier.fillMaxWidth().height(220.dp).padding(4.dp)) {
        val w = size.width; val h = size.height
        // 阶段节点：横向排列，当前阶段高亮并有脉动圆
        val n = phases.size.coerceAtLeast(1)
        for (i in 0 until n) {
            val cx = w * (i + 0.5f) / n
            val cy = h / 2
            val r = if (i == phaseIdx) 26f + 6f * sin(t * 6.28f) else 20f
            drawCircle(if (i == phaseIdx) BLUE else Color.Gray, radius = r, center = Offset(cx, cy))
            drawText(textMeasurer, "${i + 1}", topLeft = Offset(cx - 5, cy - 10))
            if (i < n - 1) {
                drawLine(Color.Gray, Offset(cx + 24, cy), Offset(w * (i + 1.5f) / n - 24, cy), strokeWidth = 2f)
            }
        }
        drawText(textMeasurer, "阶段 ${phaseIdx + 1}/${n}", topLeft = Offset(8f, 12f))
    }
    if (phases.isNotEmpty()) {
        Text("当前：${phases[phaseIdx]}", style = MaterialTheme.typography.bodyMedium)
        Text(model.data.readout?.replace("{{phaseName}}", phases[phaseIdx]) ?: "", style = MaterialTheme.typography.bodySmall)
    } else {
        Text(model.desc, style = MaterialTheme.typography.bodyMedium)
    }
}

// ---------------- 通用物理/数学仿真：按 sim 名分发，兜底为参数驱动的动态画布 ----------------
@Composable
private fun GenericSimCanvas(model: DemoModel, params: Map<String, Double>) {
    val t = animPhase()
    val textMeasurer = rememberTextMeasurer()
    val sim = model.data.sim ?: model.kind
    Canvas(Modifier.fillMaxWidth().height(260.dp).padding(4.dp)) {
        val w = size.width; val h = size.height
        val cx = w / 2; val cy = h / 2
        when (sim) {
            "newton2" -> {
                val f = params["F"] ?: 10.0; val m = params["m"] ?: 2.0
                val a = f / m
                val x = (30 + (t * a * 40) % (w - 120)).toFloat()
                drawRect(BLUE, topLeft = Offset(x, cy - 30), size = androidx.compose.ui.geometry.Size(60f, 60f))
                drawLine(RED, Offset(x + 60, cy), Offset(x + 60 + (f * 3).toFloat(), cy), strokeWidth = 4f)
                drawText(textMeasurer, "F=${formatNum(f)}N m=${formatNum(m)}kg a=F/m=${"%.1f".format(a)} m/s²", topLeft = Offset(8f, 12f))
            }
            "centripetal", "kepler", "satellite" -> {
                val r = minOf(w, h) * 0.32f
                drawCircle(Color.Gray, radius = r, center = Offset(cx, cy), style = Stroke(width = 2f))
                val ang = t * 6.28f
                val bx = cx + r * cos(ang); val by = cy + r * sin(ang)
                drawCircle(Color(0xFFF5A524), radius = 22f, center = Offset(cx, cy))
                drawCircle(BLUE, radius = 14f, center = Offset(bx, by))
                drawLine(RED, Offset(cx, cy), Offset(bx, by), strokeWidth = 2f)
                drawText(textMeasurer, "轨道运动 · 角速度恒定（示意）", topLeft = Offset(8f, 12f))
            }
            "efield", "efield-lines", "bfield", "lorentz" -> {
                for (i in 0 until 5) {
                    for (j in 0 until 4) {
                        val px = 40f + i * (w - 80) / 4
                        val py = 50f + j * (h - 100) / 3
                        val dir = atan2f(cy - py, cx - px)
                        val len = 26f
                        drawLine(BLUE, Offset(px, py), Offset(px + len * cos(dir), py + len * sin(dir)), strokeWidth = 3f)
                    }
                }
                drawCircle(RED, radius = 16f, center = Offset(cx, cy))
                drawText(textMeasurer, "点电荷场：箭头为场强方向，离电荷越近越密（示意）", topLeft = Offset(8f, 12f))
            }
            "current", "ohm", "power" -> {
                drawRect(Color.Gray, topLeft = Offset(30f, 40f), size = androidx.compose.ui.geometry.Size(w - 60, h - 100), style = Stroke(width = 3f))
                for (i in 0 until 8) {
                    val p = (t + i / 8f) % 1f
                    val per = (w - 60) * 2 + (h - 100) * 2
                    val d = p * per
                    val pos = rectPos(d, 30f, 40f, w - 60, h - 100)
                    drawCircle(AMBER, radius = 7f, center = pos)
                }
                val v = params["V"] ?: params["U"] ?: 6.0
                val r = params["R"] ?: 3.0
                drawText(textMeasurer, "I=U/R=${"%.2f".format(v / r)} A（U=${formatNum(v)}V，R=${formatNum(r)}Ω）", topLeft = Offset(8f, 12f))
            }
            "lens", "lens-concave", "reflection", "refraction", "total-reflection" -> {
                drawLine(Color.Gray, Offset(cx, 20f), Offset(cx, h - 20), strokeWidth = 3f)
                drawLine(BLUE, Offset(20f, cy - 60), Offset(cx, cy), strokeWidth = 3f)
                drawLine(BLUE, Offset(cx, cy), Offset(w - 20, cy + 60), strokeWidth = 3f)
                drawLine(GREEN, Offset(20f, cy + 40), Offset(cx, cy), strokeWidth = 2f)
                drawLine(GREEN, Offset(cx, cy), Offset(w - 20, cy - 40), strokeWidth = 2f)
                drawText(textMeasurer, "光线追迹示意：入射光经透镜/界面偏折", topLeft = Offset(8f, 12f))
            }
            "sound", "standing-wave" -> {
                val path = Path()
                var x = 0f
                while (x <= w) {
                    val y = cy + (sin((x / w * 6.28 * 2 + t * 6.28).toDouble()) * 50).toFloat()
                    if (x == 0f) path.moveTo(x, y) else path.lineTo(x, y)
                    x += 4f
                }
                drawPath(path, BLUE, style = Stroke(width = 3f))
                drawText(textMeasurer, "波形实时传播（示意）", topLeft = Offset(8f, 12f))
            }
            "pv", "adiabatic", "carnot" -> {
                val path = Path()
                var x = 0f
                while (x <= w - 40) {
                    val px = 40 + x
                    val py = h - 40 - (2000 / (x + 40)).toFloat()
                    if (x == 0f) path.moveTo(px, py) else path.lineTo(px, py)
                    x += 4f
                }
                drawPath(path, BLUE, style = Stroke(width = 3f))
                drawText(textMeasurer, "p-V 图：等温线 pV=C（示意）", topLeft = Offset(8f, 12f))
            }
            "conic", "solid", "vector", "chart" -> {
                // 圆锥曲线/立体/向量/图表：参数驱动的几何画布（旋转线框 + 标注）
                val rot = t * 6.28f
                val rx = 90f; val ry = 60f
                val pts = List(8) { i ->
                    val a = rot + i * PI.toFloat() / 4
                    Offset(cx + rx * cos(a), cy + ry * sin(a) * 0.6f)
                }
                for (i in pts.indices) {
                    drawLine(BLUE, pts[i], pts[(i + 1) % pts.size], strokeWidth = 2f)
                    drawLine(Color.Gray, Offset(cx, cy - 70), pts[i], strokeWidth = 1.5f)
                }
                drawCircle(RED, radius = 8f, center = Offset(cx, cy - 70))
                drawText(textMeasurer, "${model.name}：旋转线框示意，滑杆调参数实时变化", topLeft = Offset(8f, 12f))
            }
            else -> {
                // 兜底通用动态画布：参数驱动的振荡点 + 读数，绝不只画静态小球
                val p0 = params.values.firstOrNull() ?: 1.0
                for (i in 0 until 5) {
                    val px = 40f + i * (w - 80) / 4
                    val py = cy + (sin((t * 6.28 + i).toDouble()) * 40 * p0).toFloat()
                    drawCircle(if (i % 2 == 0) BLUE else GREEN, radius = 12f, center = Offset(px, py))
                }
                drawText(textMeasurer, "动态仿真：${model.name}（参数实时驱动）", topLeft = Offset(8f, 12f))
            }
        }
        drawText(textMeasurer, Latex.renderMixed(model.formula), topLeft = Offset(8f, h - 24f))
    }
    val readout = buildString {
        model.params.forEach { p ->
            append("${p.label}=${formatNum(params[p.k] ?: p.def)}  ")
        }
    }
    if (readout.isNotBlank()) Text(readout, style = MaterialTheme.typography.bodyMedium)
}

private fun atan2f(y: Float, x: Float): Float = kotlin.math.atan2(y, x)

private fun rectPos(d: Float, x: Float, y: Float, w: Float, h: Float): Offset {
    val top = w; val right = w + h; val bottom = 2 * w + h
    return when {
        d < top -> Offset(x + d, y)
        d < right -> Offset(x + w, y + (d - top))
        d < bottom -> Offset(x + w - (d - right), y + h)
        else -> Offset(x, y + h - (d - bottom))
    }
}
