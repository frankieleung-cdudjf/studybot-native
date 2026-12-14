package com.tifen.chem

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * 方程式 -> 精细 3D 入口全落实（lane7）：
 * 每条课本方程式（含高考偏门：铝热、侯氏制碱、接触法、铅酸电池、电镀/精炼、
 * 银镜、皂化、沉淀转化、配合物等）都映射到一个可打开的真 3D 实验装置场景，
 * 映射优先级：实验方程式精确命中 > 偏门/专题精选规则 > 物种重叠评分 >
 * 分子晶体模型 > 按类别兜底实验。入口出现在方程式卡片、反应详情、化合物常见反应、
 * 物质中心、专题与实验方程式卡中，保证处处可点进 3D。
 */
data class Reaction3DTarget(
    val route: Route,
    val label: String,
    val reason: String
)

private data class CuratedRule(val keywords: List<String>, val expId: String, val reason: String)

/** 偏门/专题精选：关键词出现在方程式（去空格）或条件中即命中，按顺序优先。 */
private val CURATED_RULES: List<CuratedRule> = listOf(
    CuratedRule(listOf("Al+Fe₂O₃", "铝热"), "exp-0014", "铝热反应 3D 装置"),
    CuratedRule(listOf("NaCl+NH₃+CO₂", "侯氏"), "exp-0097", "侯氏制碱法 3D 模拟"),
    CuratedRule(listOf("FeS₂", "2SO₂+O₂", "SO₃+H₂O"), "exp-0099", "接触法制硫酸 3D 流程"),
    CuratedRule(listOf("N₂+3H₂"), "exp-0098", "工业合成氨 3D 条件探究"),
    CuratedRule(listOf("MgCl₂+Ca(OH)₂"), "exp-0095", "海水提镁 3D 流程"),
    CuratedRule(listOf("PbO₂", "Pb+SO₄"), "exp-0102", "铅酸蓄电池 3D 充放电"),
    CuratedRule(listOf("2H₂+O₂", "O₂+2H₂O+4e"), "exp-0101", "燃料电池 3D 演示"),
    CuratedRule(listOf("MnO₂+4HCl"), "exp-0006", "氯气实验室制取 3D 装置"),
    CuratedRule(listOf("Cl₂+H₂O", "Cl₂+2NaOH", "Ca(ClO)₂"), "exp-0007", "氯水漂白 3D 探究"),
    CuratedRule(listOf("HClO"), "exp-0008", "次氯酸光照分解 3D"),
    CuratedRule(listOf("Na+H₂O", "2Na+2H₂O", "Na₂O₂+H₂O", "2Na₂O₂+2H₂O"), "exp-0003", "钠与水反应 3D"),
    CuratedRule(listOf("4Na+O₂", "2Na+O₂", "Na₂O₂+CO₂"), "exp-0004", "钠在空气中加热 3D"),
    CuratedRule(listOf("Fe+H₂O", "3Fe+4H₂O"), "exp-0009", "铁与水蒸气 3D 装置"),
    CuratedRule(listOf("Fe(OH)₂+O₂", "FeSO₄+2NaOH"), "exp-0010", "氢氧化亚铁制备 3D"),
    CuratedRule(listOf("SCN"), "exp-0111", "配合物颜色变化 3D"),
    CuratedRule(listOf("FeCl₃", "Fe²⁺", "Fe³⁺"), "exp-0011", "铁离子检验与转化 3D"),
    CuratedRule(listOf("Al+NaOH", "2Al+2NaOH"), "exp-0012", "铝与氢氧化钠 3D"),
    CuratedRule(listOf("Al(OH)₃", "Al₂O₃+2NaOH", "NaAlO₂"), "exp-0013", "氧化铝/氢氧化铝两性 3D"),
    CuratedRule(listOf("NaHCO₃", "Na₂CO₃"), "exp-0015", "碳酸钠与碳酸氢钠 3D 对比"),
    CuratedRule(listOf("CuSO₄·5H₂O"), "exp-0019", "结晶水含量测定 3D"),
    CuratedRule(listOf("KMnO₄+HCl", "KMnO₄+16HCl", "草酸"), "exp-0081", "高锰酸钾氧化还原滴定 3D"),
    CuratedRule(listOf("Cr₂O₇"), "exp-0024", "重铬酸钾平衡移动 3D"),
    CuratedRule(listOf("2NO₂", "NO₂+H₂O", "3NO₂"), "exp-0025", "二氧化氮平衡球 3D"),
    CuratedRule(listOf("Zn+CuSO₄", "Zn+Cu²⁺"), "exp-0027", "锌铜原电池 3D"),
    CuratedRule(listOf("电镀"), "exp-0031", "电镀铜 3D"),
    CuratedRule(listOf("粗铜", "精炼"), "exp-0032", "粗铜精炼 3D"),
    CuratedRule(listOf("2Fe+O₂+2H₂O", "腐蚀"), "exp-0033", "金属腐蚀条件 3D"),
    CuratedRule(listOf("2NaCl+2H₂O", "食盐水"), "exp-0030", "电解饱和食盐水 3D"),
    CuratedRule(listOf("CuCl₂=Cu", "CuCl₂溶液"), "exp-0029", "电解氯化铜溶液 3D"),
    CuratedRule(listOf("2H₂O=2H₂", "电解水"), "exp-0068", "电解水 3D 装置"),
    CuratedRule(listOf("2CuSO₄+2H₂O", "4AgNO₃+2H₂O"), "exp-0100", "电解精炼与电镀对比 3D"),
    CuratedRule(listOf("CH₃COOH=CH₃COO", "电离"), "exp-0035", "弱电解质电离平衡 3D"),
    CuratedRule(listOf("CO₃²⁻+H₂O", "NH₄⁺+H₂O", "水解"), "exp-0036", "盐类水解 3D 测定"),
    CuratedRule(listOf("Mg(OH)₂+FeCl₃", "沉淀转化"), "exp-0039", "氢氧化镁沉淀转化 3D"),
    CuratedRule(listOf("AgCl", "BaSO₄"), "exp-0090", "溶度积与沉淀生成 3D"),
    CuratedRule(listOf("C₂H₆O+O₂", "2C₂H₆O+O₂", "乙醇催化氧化"), "exp-0040", "乙醇催化氧化 3D"),
    CuratedRule(listOf("CH₃COOC₂H₅", "酯化"), "exp-0041", "乙酸乙酯制备 3D 装置"),
    CuratedRule(listOf("银镜", "Ag(NH₃)"), "exp-0042", "银镜反应 3D"),
    CuratedRule(listOf("C₆H₁₂O₆+Cu(OH)₂", "C₆H₁₂O₆+2Cu(OH)₂"), "exp-0043", "葡萄糖与新制氢氧化铜 3D"),
    CuratedRule(listOf("淀粉", "C₁₂H₂₂O₁₁", "(C₆H₁₀O₅)"), "exp-0044", "淀粉水解与检验 3D"),
    CuratedRule(listOf("皂化", "油脂"), "exp-0047", "油脂皂化 3D"),
    CuratedRule(listOf("C₆H₆+Br₂"), "exp-0048", "苯的溴代 3D 装置"),
    CuratedRule(listOf("C₆H₆+HNO₃"), "exp-0049", "苯的硝化 3D 装置"),
    CuratedRule(listOf("C₂H₆O=C₂H₄", "CaC₂"), "exp-0051", "乙炔/乙烯实验室制取 3D"),
    CuratedRule(listOf("C₁₆H₃₄", "C₄H₁₀", "裂化", "裂解"), "exp-0052", "石油分馏/裂化 3D"),
    CuratedRule(listOf("C₂H₅Br", "溴乙烷"), "exp-0053", "溴乙烷水解与消去 3D 对比"),
    CuratedRule(listOf("C₆H₆O", "C₆H₅O", "苯酚"), "exp-0054", "苯酚酸性与溴代 3D"),
    CuratedRule(listOf("CH₃CHO+Cu(OH)₂", "CH₃CHO+2Cu(OH)₂", "HCOOH+Cu(OH)₂"), "exp-0055", "醛基检验 3D"),
    CuratedRule(listOf("CH₃COOH+Na₂CO₃", "2CH₃COOH+CaCO₃"), "exp-0056", "羧酸酸性比较 3D"),
    CuratedRule(listOf("KMnO₄= K₂MnO₄", "2KMnO₄", "2KClO₃", "2H₂O₂"), "exp-0058", "氧气实验室制取 3D 装置"),
    CuratedRule(listOf("CaCO₃+2HCl", "CaCO₃+2HNO₃"), "exp-0059", "二氧化碳实验室制取 3D 装置"),
    CuratedRule(listOf("Zn+H₂SO₄", "Zn+2HCl"), "exp-0060", "氢气实验室制取 3D 装置"),
    CuratedRule(listOf("NH₄Cl+Ca(OH)₂", "2NH₄Cl+Ca(OH)₂"), "exp-0061", "氨气实验室制取 3D 装置"),
    CuratedRule(listOf("Na₂SO₃+H₂SO₄", "SO₂+Ca(OH)₂"), "exp-0062", "二氧化硫制取与性质 3D"),
    CuratedRule(listOf("Cu+HNO₃", "3Cu+8HNO₃", "Cu+4HNO₃"), "exp-0063", "一氧化氮/二氧化氮制取 3D"),
    CuratedRule(listOf("NaCl+H₂SO₄"), "exp-0064", "氯化氢实验室制取 3D"),
    CuratedRule(listOf("FeS+H₂SO₄"), "exp-0065", "硫化氢制取与性质 3D"),
    CuratedRule(listOf("焰色"), "exp-0005", "焰色试验 3D"),
    CuratedRule(listOf("胶体", "丁达尔"), "exp-0066", "胶体制备与丁达尔 3D"),
    CuratedRule(listOf("CH₄+2O₂", "燃烧热"), "exp-0084", "燃烧热测定 3D"),
    CuratedRule(listOf("H₂+Cl₂"), "exp-0086", "焓变与键能估算 3D"),
    CuratedRule(listOf("HCl+NaOH", "H⁺+OH⁻", "中和"), "exp-0021", "酸碱中和滴定 3D"),
    CuratedRule(listOf("萃取", "Br₂水", "I₂水"), "exp-0016", "萃取与分液 3D"),
    CuratedRule(listOf("蒸馏", "分馏"), "exp-0017", "蒸馏 3D 装置")
)

private val targetCache = HashMap<String, Reaction3DTarget>()
private var exactEquationIndex: Map<String, String>? = null

private fun exactIndex(): Map<String, String> {
    exactEquationIndex?.let { return it }
    val map = HashMap<String, String>()
    for (exp in ChemData.experiments) {
        for (r in experimentEquationInfo(exp).equations) {
            val key = parseEquation(r.equation, r.condition).key
            if (key.isNotBlank() && key !in map) map[key] = exp.id
        }
    }
    exactEquationIndex = map
    return map
}

private fun experimentName(id: String): String =
    ChemData.experiments.firstOrNull { it.id == id }?.name ?: "实验 3D"

private fun expTarget(id: String, reason: String): Reaction3DTarget =
    Reaction3DTarget(Route.Experiment3D(id), "3D · ${experimentName(id)}", reason)

/** 方程式的 3D 入口目标（永不为空：最差按类别兜底到相关实验 3D）。 */
fun reaction3DTarget(
    equation: String,
    condition: String = "",
    category: String = "",
    type: String = ""
): Reaction3DTarget {
    val cacheKey = "$equation|$condition|$category"
    targetCache[cacheKey]?.let { return it }
    val target = computeTarget(equation, condition, category, type)
    if (targetCache.size > 4000) targetCache.clear()
    targetCache[cacheKey] = target
    return target
}

private fun computeTarget(
    equation: String, condition: String, category: String, type: String
): Reaction3DTarget {
    val eq = parseEquation(equation, condition)
    // 1) 实验方程式精确命中
    exactIndex()[eq.key]?.let { return expTarget(it, "本方程式即该实验的反应原理") }
    // 2) 偏门/专题精选规则
    val compact = (equation + condition).replace(" ", "")
    for (rule in CURATED_RULES) {
        if (rule.keywords.any { compact.contains(it.replace(" ", "")) }) {
            if (ChemData.experiments.any { it.id == rule.expId }) {
                return expTarget(rule.expId, rule.reason)
            }
        }
    }
    // 3) 物种重叠评分：与各实验方程式物种交集最大者
    val species = equationSpecies(equation)
    if (species.isNotEmpty() && ChemData.experiments.isNotEmpty()) {
        var bestId: String? = null
        var bestScore = 0
        for (exp in ChemData.experiments) {
            val expSpecies = HashSet<String>()
            for (r in experimentEquationInfo(exp).equations) {
                expSpecies.addAll(equationSpecies(r.equation))
            }
            val score = species.count { it in expSpecies }
            if (score > bestScore) {
                bestScore = score
                bestId = exp.id
            }
        }
        if (bestId != null && bestScore >= 2) {
            return expTarget(bestId, "与该实验涉及相同物质/反应体系")
        }
        // 4) 分子/晶体模型
        val model = MoleculeCatalog.all.firstOrNull {
            normalizeFormula(it.formula) in species.map { s -> normalizeFormula(s) }
        }
        if (model != null) {
            return Reaction3DTarget(
                Route.MoleculeDetail(model.id),
                "3D · ${model.name}模型",
                "涉及物质的分子/晶体 3D 模型"
            )
        }
        if (bestId != null && bestScore >= 1) {
            return expTarget(bestId, "与该实验涉及相同物质")
        }
    }
    // 5) 按类别兜底（保证入口全落实，不出现无入口方程式）
    val fallbackId = when {
        category.contains("有机") || type in listOf("加成", "加聚", "取代", "酯化", "消去") -> "exp-0107"
        category.contains("电化学") || type.contains("电极") || type.contains("电解") -> "exp-0027"
        category.contains("工业") -> "exp-0099"
        category.contains("气体") || type == "制备" -> "exp-0059"
        category.contains("酸碱盐") || type in listOf("中和", "电离", "水解", "双水解") -> "exp-0069"
        category.contains("氧化还原") -> "exp-0081"
        category.contains("非金属") -> "exp-0006"
        category.contains("金属") -> "exp-0011"
        else -> "exp-0069"
    }
    return if (ChemData.experiments.any { it.id == fallbackId }) {
        expTarget(fallbackId, "同类反应的 3D 实验装置")
    } else {
        Reaction3DTarget(Route.Experiment3DHub, "3D · 实验装置全量", "进入全部实验 3D")
    }
}

/** 方程式卡片内的小 3D 入口芯片（点击直达对应 3D 场景，不触发卡片本身）。 */
@Composable
fun Reaction3DChip(
    equation: String,
    condition: String = "",
    category: String = "",
    type: String = "",
    navigate: (Route) -> Unit,
    modifier: Modifier = Modifier
) {
    val target = remember(equation, condition, category, ChemData.experiments.size) {
        reaction3DTarget(equation, condition, category, type)
    }
    Box(
        modifier.clip(CircleShape)
            .background(Palette.Teal.copy(alpha = 0.16f))
            .clickable { navigate(target.route) }
            .padding(horizontal = 10.dp, vertical = 6.dp)
    ) {
        Text(
            "▶ ${target.label}",
            color = Palette.Teal, fontSize = 12.sp, fontWeight = FontWeight.Bold,
            maxLines = 1, overflow = TextOverflow.Ellipsis
        )
    }
}

/** 反应详情页的大 3D 入口卡（精细装置 + 映射理由）。 */
@Composable
fun Reaction3DEntryCard(
    equation: String,
    condition: String = "",
    category: String = "",
    type: String = "",
    navigate: (Route) -> Unit
) {
    val target = remember(equation, condition, category, ChemData.experiments.size) {
        reaction3DTarget(equation, condition, category, type)
    }
    Column {
    PressableCard(
        onClick = { navigate(target.route) }, corner = 22,
        brush = Palette.HeroGradient, contentPadding = PaddingValues(18.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                Modifier.size(48.dp).clip(RoundedCornerShape(14.dp))
                    .background(Color.White.copy(alpha = 0.22f)),
                contentAlignment = Alignment.Center
            ) {
                Text("3D", color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.ExtraBold)
            }
            Spacer(Modifier.size(14.dp))
            Column(Modifier.weight(1f)) {
                Text(
                    "打开本方程式的精细 3D",
                    color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold,
                    maxLines = 1, overflow = TextOverflow.Ellipsis
                )
                Spacer(Modifier.size(3.dp))
                Text(
                    "${target.label.removePrefix("3D · ")} · ${target.reason} · 自由视角/步骤动画/参数可调",
                    color = Color.White.copy(alpha = 0.92f), fontSize = 12.sp, lineHeight = 17.sp,
                    maxLines = 2, overflow = TextOverflow.Ellipsis
                )
            }
            Text("›", color = Color.White, fontSize = 24.sp)
        }
    }
    Spacer(Modifier.size(2.dp))
    Box(Modifier.fillMaxWidth()) {
        Text(
            "课本方程式与高考偏门反应均已落实 3D 入口；3D 下方有仪器作用/步骤/产物/考场问题全过程详情解析，画质/帧率可调节防发烫。",
            color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp
        )
    }
    }
}
