package com.tifen.chem

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/**
 * 离子方程式全覆盖推导（lane7）：
 * 数据表 reactions/实验/化合物/专题目前不带 ionicEquation 时，按课本「拆与不拆」
 * 规则由化学方程式自动推导——强酸/强碱/可溶性盐拆成离子，难溶物/气体/弱电解质/
 * 单质/氧化物保留化学式，约去旁观离子并约简计量数。
 * 不适用离子方程式的反应（燃烧、气相、有机分子反应、固体加热、熔融电解、浓硫酸等）
 * 明确返回无离子式并给出原因，界面统一注明，绝不硬凑。
 * 数据若自带 ionicEquation 则优先用数据（见 ionicInfo 的 provided 参数）。
 */
data class IonicInfo(
    /** 离子方程式（适用时非空） */
    val equation: String = "",
    /** 无离子方程式时的注明原因（适用时为空） */
    val noneReason: String = "",
    /** 本身即离子/电极反应式 */
    val alreadyIonic: Boolean = false
) {
    val hasIonic: Boolean get() = equation.isNotBlank()
}

private data class Anion(val formula: String, val charge: Int, val display: String)

private val ANIONS = listOf(
    Anion("CH3COO", 1, "CH₃COO⁻"), Anion("C6H5O", 1, "C₆H₅O⁻"), Anion("HCOO", 1, "HCOO⁻"),
    Anion("Cr2O7", 2, "Cr₂O₇²⁻"), Anion("MnO4", 1, "MnO₄⁻"), Anion("CrO4", 2, "CrO₄²⁻"),
    Anion("HSO4", 1, "HSO₄⁻"), Anion("HSO3", 1, "HSO₃⁻"), Anion("HCO3", 1, "HCO₃⁻"),
    Anion("SO4", 2, "SO₄²⁻"), Anion("SO3", 2, "SO₃²⁻"), Anion("CO3", 2, "CO₃²⁻"),
    Anion("NO3", 1, "NO₃⁻"), Anion("NO2", 1, "NO₂⁻"), Anion("PO4", 3, "PO₄³⁻"),
    Anion("SiO3", 2, "SiO₃²⁻"), Anion("ClO4", 1, "ClO₄⁻"), Anion("ClO3", 1, "ClO₃⁻"),
    Anion("ClO", 1, "ClO⁻"), Anion("AlO2", 1, "AlO₂⁻"), Anion("ZnO2", 2, "ZnO₂²⁻"),
    Anion("SCN", 1, "SCN⁻"), Anion("OH", 1, "OH⁻"), Anion("HS", 1, "HS⁻"),
    Anion("Cl", 1, "Cl⁻"), Anion("Br", 1, "Br⁻"), Anion("I", 1, "I⁻"),
    Anion("F", 1, "F⁻"), Anion("S", 2, "S²⁻")
).sortedByDescending { it.formula.length }

/** 阳离子：化学式片段 -> (电荷, 显示)。Fe 价态不定，走 EXPLICIT_SPLIT。 */
private val CATIONS = mapOf(
    "Na" to (1 to "Na⁺"), "K" to (1 to "K⁺"), "Li" to (1 to "Li⁺"), "Ag" to (1 to "Ag⁺"),
    "NH4" to (1 to "NH₄⁺"), "H" to (1 to "H⁺"),
    "Ca" to (2 to "Ca²⁺"), "Mg" to (2 to "Mg²⁺"), "Ba" to (2 to "Ba²⁺"), "Zn" to (2 to "Zn²⁺"),
    "Cu" to (2 to "Cu²⁺"), "Pb" to (2 to "Pb²⁺"), "Mn" to (2 to "Mn²⁺"), "Sr" to (2 to "Sr²⁺"),
    "Hg" to (2 to "Hg²⁺"), "Al" to (3 to "Al³⁺"), "Cr" to (3 to "Cr³⁺")
)

/** 明确拆分表（强酸、铁盐、有机盐等规则推导覆盖不到的物种）。 */
private val EXPLICIT_SPLIT: Map<String, List<Pair<String, Int>>> = mapOf(
    "HCl" to listOf("H⁺" to 1, "Cl⁻" to 1),
    "HBr" to listOf("H⁺" to 1, "Br⁻" to 1),
    "HI" to listOf("H⁺" to 1, "I⁻" to 1),
    "HNO3" to listOf("H⁺" to 1, "NO₃⁻" to 1),
    "H2SO4" to listOf("H⁺" to 2, "SO₄²⁻" to 1),
    "HClO4" to listOf("H⁺" to 1, "ClO₄⁻" to 1),
    "NaHSO4" to listOf("Na⁺" to 1, "H⁺" to 1, "SO₄²⁻" to 1),
    "KHSO4" to listOf("K⁺" to 1, "H⁺" to 1, "SO₄²⁻" to 1),
    "FeCl2" to listOf("Fe²⁺" to 1, "Cl⁻" to 2),
    "FeCl3" to listOf("Fe³⁺" to 1, "Cl⁻" to 3),
    "FeSO4" to listOf("Fe²⁺" to 1, "SO₄²⁻" to 1),
    "Fe2(SO4)3" to listOf("Fe³⁺" to 2, "SO₄²⁻" to 3),
    "Fe(NO3)2" to listOf("Fe²⁺" to 1, "NO₃⁻" to 2),
    "Fe(NO3)3" to listOf("Fe³⁺" to 1, "NO₃⁻" to 3),
    "CH3COONa" to listOf("Na⁺" to 1, "CH₃COO⁻" to 1),
    "Ca(CH3COO)2" to listOf("Ca²⁺" to 1, "CH₃COO⁻" to 2),
    "HCOONa" to listOf("Na⁺" to 1, "HCOO⁻" to 1),
    "C6H5ONa" to listOf("Na⁺" to 1, "C₆H₅O⁻" to 1),
    "C2H5ONa" to listOf("Na⁺" to 1, "C₂H₅O⁻" to 1)
)

/** 永不拆：弱电解质、难溶物、配合物、气体分子等。 */
private val NEVER_SPLIT = setOf(
    "H2O", "NH3·H2O", "CH3COOH", "HClO", "H2S", "H2CO3", "H2SiO3", "HF", "HCOOH",
    "C6H6O", "Fe(SCN)3", "Cu(OH)2", "Fe(OH)2", "Fe(OH)3", "Al(OH)3", "Mg(OH)2",
    "Zn(OH)2", "CaCO3", "BaCO3", "BaSO4", "AgCl", "AgBr", "AgI", "CaSO3", "BaSO3",
    "CaSiO3", "ZnS", "CuS", "PbI2", "PbSO4", "CaF2", "FeS", "NH3", "CO2", "SO2", "H2O2"
)

private val ALKALI_CATIONS = setOf("Na", "K", "Li", "NH4")

/** 溶解性规则（课本口诀）：返回该盐/碱在水溶液中是否拆成离子。 */
private fun isSoluble(cation: String, anion: String): Boolean {
    if (cation in ALKALI_CATIONS) return true
    return when (anion) {
        // 硝酸盐、醋酸盐、碳酸氢盐、酸式硫酸盐等全溶
        "NO3", "NO2", "ClO4", "CH3COO", "HCO3", "HSO4", "HSO3", "MnO4", "Cr2O7",
        "SCN", "ClO", "AlO2", "ZnO2", "C6H5O", "HCOO" -> true
        // 氯/溴/碘化物：银、铅（、汞）不溶
        "Cl", "Br", "I" -> cation !in setOf("Ag", "Pb", "Hg")
        // 硫酸盐：钡、铅不溶，钙、银微溶（按不拆处理）
        "SO4" -> cation !in setOf("Ba", "Pb", "Ca", "Ag", "Sr")
        // 氢氧化物：钡溶、钙微溶（澄清石灰水拆），其余不溶
        "OH" -> cation == "Ba" || cation == "Ca"
        // 碳酸/亚硫酸/磷酸/硅酸/硫化物/氟化物：除钾钠铵外不溶
        else -> false
    }
}

private val SUB_TO_DIGIT = mapOf(
    '₀' to '0', '₁' to '1', '₂' to '2', '₃' to '3', '₄' to '4',
    '₅' to '5', '₆' to '6', '₇' to '7', '₈' to '8', '₉' to '9'
)

private fun plainFormula(s: String): String =
    s.map { SUB_TO_DIGIT[it] ?: it }.joinToString("")
        .replace(Regex("\\((浓|稀|aq|s|l|g)\\)$"), "")

/**
 * 物种拆分：可溶强电解质 -> 离子列表；否则 null（保留化学式）。
 * 按阴离子后缀 + 阳离子前缀解析并校验电荷守恒，避免误拆有机物/氧化物。
 */
private fun splitSpecies(plain: String): List<Pair<String, Int>>? {
    if (plain in NEVER_SPLIT) return null
    EXPLICIT_SPLIT[plain]?.let { return it }
    for (anion in ANIONS) {
        val patterns = listOf(
            Regex("^(.+)\\(${Regex.escape(anion.formula)}\\)([0-9]*)$"),
            Regex("^(.+?)${Regex.escape(anion.formula)}([0-9]*)$")
        )
        for (pattern in patterns) {
            val m = pattern.matchEntire(plain) ?: continue
            val cationPart = m.groupValues[1]
            val anionCount = m.groupValues[2].toIntOrNull() ?: 1
            val cm = Regex("^(NH4|Na|K|Li|Ag|Ca|Mg|Ba|Zn|Cu|Al|Pb|Mn|Cr|Hg|Sr|H)([0-9]*)$")
                .matchEntire(cationPart) ?: continue
            val cationEl = cm.groupValues[1]
            val cationCount = cm.groupValues[2].toIntOrNull() ?: 1
            if (cationEl == "H" && anion.formula !in setOf("Cl", "Br", "I", "NO3", "SO4", "ClO4")) {
                return null // 弱酸不拆
            }
            val (cationCharge, cationDisplay) = CATIONS[cationEl] ?: continue
            if (cationCharge * cationCount != anion.charge * anionCount) continue
            if (!isSoluble(cationEl, anion.formula)) return null
            return listOf(cationDisplay to cationCount, anion.display to anionCount)
        }
    }
    return null
}

private data class IonTerm(var coeff: Int, val species: String, val arrow: String = "")

private fun parseSideTerms(side: String): List<IonTerm> =
    side.split('+').mapNotNull { raw ->
        val t = raw.trim()
        if (t.isEmpty()) return@mapNotNull null
        val m = Regex("^([0-9]*)(.*)$").matchEntire(t) ?: return@mapNotNull null
        val coeff = m.groupValues[1].toIntOrNull() ?: 1
        var species = m.groupValues[2].trim()
        var arrow = ""
        if (species.endsWith("↑") || species.endsWith("↓")) {
            arrow = species.takeLast(1)
            species = species.dropLast(1)
        }
        if (species.isEmpty()) null else IonTerm(coeff, species, arrow)
    }

private fun isIon(species: String): Boolean = species.contains('⁺') || species.contains('⁻')

private fun gcd(a: Int, b: Int): Int = if (b == 0) a else gcd(b, a % b)

/**
 * 明确无离子方程式的反应（键为去空格、下标转数字的方程式），值为注明原因。
 * 覆盖：固体加热分解、气相反应、浓硫酸、有机取代/加成中生成强酸但非水溶液离子反应等
 * 规则推导会误判的情形。
 */
private val NO_IONIC_OVERRIDES: Map<String, String> = mapOf(
    "2Na2O2+2CO2=2Na2CO3+O2" to "气-固反应，无水溶液离子参与",
    "Na2O+H2O=2NaOH" to "氧化物与水反应，生成强碱的电离另写电离方程式",
    "K2O+H2O=2KOH" to "氧化物与水反应，生成强碱的电离另写电离方程式",
    "BaO+H2O=Ba(OH)2" to "氧化物与水反应，生成强碱的电离另写电离方程式",
    "CaO+H2O=Ca(OH)2" to "氧化物与水反应，生成强碱的电离另写电离方程式",
    "SO3+H2O=H2SO4" to "酸性氧化物与水反应，生成强酸的电离另写电离方程式",
    "P2O5+3H2O=2H3PO4" to "酸性氧化物与水反应，无离子方程式",
    "NH3+HCl=NH4Cl" to "气相反应（冒白烟），无水溶液离子参与",
    "NH3+H2O=NH3·H2O" to "生成弱电解质一水合氨，无离子方程式",
    "2NH4Cl+Ca(OH)2=CaCl2+2NH3↑+2H2O" to "固体加热制氨气，非水溶液离子反应",
    "NH4HCO3=NH3↑+CO2↑+H2O" to "固体受热分解，非水溶液离子反应",
    "NH4Cl=NH3↑+HCl↑" to "固体受热分解，非水溶液离子反应",
    "2NaHCO3=Na2CO3+H2O+CO2↑" to "固体受热分解，非水溶液离子反应",
    "2KHCO3=K2CO3+H2O+CO2↑" to "固体受热分解，非水溶液离子反应",
    "2KClO3=2KCl+3O2↑" to "固体加热分解，非水溶液离子反应",
    "2KMnO4=K2MnO4+MnO2+O2↑" to "固体加热分解，非水溶液离子反应",
    "2NaNO3=2NaNO2+O2↑" to "固体加热分解，非水溶液离子反应",
    "2KNO3=2KNO2+O2↑" to "固体加热分解，非水溶液离子反应",
    "2AgNO3=2Ag+2NO2↑+O2↑" to "固体加热分解，非水溶液离子反应",
    "2Cu(NO3)2=2CuO+4NO2↑+O2↑" to "固体加热分解，非水溶液离子反应",
    "CaC2+2H2O=Ca(OH)2+C2H2↑" to "电石与水反应，按化学方程式书写，无离子方程式",
    "Cu+2H2SO4=CuSO4+SO2↑+2H2O" to "浓硫酸作氧化剂，浓硫酸不拆成离子",
    "C+2H2SO4=CO2↑+2SO2↑+2H2O" to "浓硫酸作氧化剂，浓硫酸不拆成离子",
    "NaCl+H2SO4=NaHSO4+HCl↑" to "固体与浓硫酸反应制 HCl，非水溶液离子反应",
    "2HClO=2HCl+O2↑" to "弱酸次氯酸光照分解，无离子方程式",
    "2NH3+3Cl2=N2+6HCl" to "气相氧化还原反应，无水溶液离子参与",
    "8NH3+3Cl2=N2+6NH4Cl" to "气相反应，无水溶液离子参与",
    "2C2H6O+2Na=2C2H5ONa+H2↑" to "乙醇与钠的非水溶液反应，无离子方程式",
    "C6H6O+3Br2=C6H3Br3O↓+3HBr" to "苯酚的有机取代反应，按化学方程式书写",
    "C6H7N+3Br2=C6H4Br3N↓+3HBr" to "苯胺的有机取代反应，按化学方程式书写",
    "C6H7N+HCl=C6H8NCl" to "苯胺与盐酸生成盐，按化学方程式书写",
    "C2H4+HCl=C2H5Cl" to "有机加成反应（气相催化），无离子方程式",
    "C2H2+HCl=C2H3Cl" to "有机加成反应（气相催化），无离子方程式",
    "C6H6+Br2=C6H5Br+HBr" to "苯的有机取代反应，按化学方程式书写",
    "C6H6+HNO3=C6H5NO2+H2O" to "苯的硝化（浓硫酸催化），无离子方程式",
    "C6H6+H2SO4=C6H5SO3H+H2O" to "苯的磺化反应，无离子方程式",
    "C7H8+3HNO3=C7H5N3O6+3H2O" to "甲苯硝化（浓硫酸催化），无离子方程式",
    "C2H6O+HBr=C2H5Br+H2O" to "有机取代反应，按化学方程式书写",
    "2NaCl=2Na+Cl2↑" to "熔融电解，无水溶液离子方程式（电极反应式另见电化学）",
    "2Al2O3=4Al+3O2↑" to "熔融电解，无水溶液离子方程式（电极反应式另见电化学）",
    "MgCl2=Mg+Cl2↑" to "熔融电解，无水溶液离子方程式（电极反应式另见电化学）",
    "CH3CHO+2Ag(NH3)2OH=CH3COONH4+2Ag↓+3NH3+H2O" to "银镜反应按化学方程式书写（银氨溶液为配合物）",
    "C6H5OH+3Br2=C6H2Br3OH↓+3HBr" to "苯酚的有机取代反应，按化学方程式书写"
)

/** 无离子式时的通用原因（按条件/类型归类，保证每条都有注明）。 */
private fun noneReasonFor(eq: ParsedEquation, condition: String): String {
    val cond = condition + eq.conditionAbove + eq.conditionBelow
    return when {
        cond.contains("点燃") -> "燃烧反应（气相），无水溶液离子参与"
        cond.contains("光照") -> "光照下的分子反应（如有机取代），无水溶液离子参与"
        cond.contains("放电") -> "气相放电反应，无水溶液离子参与"
        cond.contains("熔融") -> "熔融状态反应，无水溶液离子方程式"
        cond.contains("浓硫酸") -> "浓硫酸参与的反应，浓硫酸不拆成离子"
        cond.contains("醇溶液") -> "醇溶液中的有机消去反应，无离子方程式"
        cond.contains("高温") -> "高温气-固/固-固反应，无水溶液离子参与"
        cond.contains("催化") -> "催化条件下的分子反应（加成/聚合/氧化等），无离子方程式"
        cond.contains("加热") || cond.contains("△") ->
            "加热分解/有机反应，难溶物与弱电解质不拆，无自由离子参与"
        else -> "反应物/产物为单质、氧化物、气体、难溶物或弱电解质，不拆成离子，无离子方程式"
    }
}

private val ionicCache = HashMap<String, IonicInfo>()

/**
 * 取离子方程式信息：数据自带优先；本身即离子式直接标注；其余按拆分规则推导；
 * 不适用时返回注明原因。结果缓存（列表滚动不重复推导）。
 * applicable=false（数据 ionicApplicable 明确标注）时绝不推导伪离子式，
 * 只返回数据 ionicNote 说明；applicable=true 且数据未给离子式时才推导兜底。
 */
fun ionicInfo(
    equation: String, condition: String = "", provided: String = "",
    applicable: Boolean? = null, note: String = ""
): IonicInfo {
    // 防御：provided 若误入 JSON 原文，只提取 ionic 字段，字段名永不外露
    val cleanProvided = if (provided.trim().startsWith("[") ||
        provided.trim().startsWith("{")
    ) {
        Regex("\"ionic\"\\s*:\\s*\"([^\"]*)\"").find(provided)?.groupValues?.get(1) ?: ""
    } else provided
    if (applicable == false) {
        return IonicInfo(
            noneReason = note.trim().ifBlank {
                deriveIonic(equation, condition).noneReason
                    .ifBlank { "非水溶液离子反应，不写离子方程式" }
            }
        )
    }
    if (cleanProvided.isNotBlank()) return IonicInfo(equation = cleanProvided.trim())
    val cacheKey = "$equation|$condition"
    ionicCache[cacheKey]?.let { return it }
    val result = deriveIonic(equation, condition)
    if (ionicCache.size > 4000) ionicCache.clear()
    ionicCache[cacheKey] = result
    return result
}

private fun deriveIonic(equation: String, condition: String): IonicInfo {
    val eq = parseEquation(equation, condition)
    if (eq.right.isBlank()) {
        return IonicInfo(noneReason = "无完整反应方程式，无离子方程式")
    }
    val plainKey = plainFormula((eq.left + "=" + eq.right).replace(" ", ""))
    NO_IONIC_OVERRIDES[plainKey]?.let { return IonicInfo(noneReason = it) }
    // 本身即离子/电极/电离/水解方程式
    if (eq.left.contains('⁺') || eq.left.contains('⁻') ||
        eq.right.contains('⁺') || eq.right.contains('⁻')
    ) {
        val arrow = if (eq.reversible) "⇌" else "="
        return IonicInfo(equation = "${eq.left} $arrow ${eq.right}", alreadyIonic = true)
    }
    // 条件门：点燃/光照/放电/熔融/浓硫酸/醇溶液下即使生成强电解质也不写离子式
    val cond = condition + eq.conditionAbove + eq.conditionBelow
    if (listOf("点燃", "光照", "放电", "熔融", "浓硫酸", "醇溶液").any { cond.contains(it) }) {
        return IonicInfo(noneReason = noneReasonFor(eq, condition))
    }
    fun expand(side: String): MutableList<IonTerm> {
        val out = ArrayList<IonTerm>()
        for (term in parseSideTerms(side)) {
            val split = if (term.arrow == "↓") null else splitSpecies(plainFormula(term.species))
            if (split != null) {
                for ((ion, count) in split) out.add(IonTerm(term.coeff * count, ion))
            } else {
                out.add(term)
            }
        }
        // 合并同类项（如 SO₂+Br₂ 生成的 2H⁺+2H⁺ 合并为 4H⁺）
        val merged = LinkedHashMap<String, IonTerm>()
        for (t in out) {
            val key = t.species + t.arrow
            val existing = merged[key]
            if (existing == null) merged[key] = IonTerm(t.coeff, t.species, t.arrow)
            else existing.coeff += t.coeff
        }
        return merged.values.toMutableList()
    }
    val left = expand(eq.left)
    val right = expand(eq.right)
    // 约去旁观离子
    for (a in left) {
        if (!isIon(a.species)) continue
        for (b in right) {
            if (b.species == a.species && a.coeff > 0 && b.coeff > 0) {
                val d = minOf(a.coeff, b.coeff)
                a.coeff -= d; b.coeff -= d
            }
        }
    }
    val l = left.filter { it.coeff > 0 }
    val r = right.filter { it.coeff > 0 }
    if (l.isEmpty() || r.isEmpty() || (l + r).none { isIon(it.species) }) {
        return IonicInfo(noneReason = noneReasonFor(eq, condition))
    }
    var g = 0
    for (t in l + r) g = gcd(g, t.coeff)
    if (g > 1) for (t in l + r) t.coeff /= g
    fun fmt(terms: List<IonTerm>): String =
        terms.joinToString(" + ") { (if (it.coeff > 1) it.coeff.toString() else "") + it.species + it.arrow }
    val arrow = if (eq.reversible) "⇌" else "="
    return IonicInfo(equation = "${fmt(l)} $arrow ${fmt(r)}")
}

/**
 * 离子方程式统一展示块（全覆盖）：适用必显示离子式；不适用显示「无离子方程式」+ 原因。
 * compact=true 时用于列表卡片（单行注明）；详情页用完整版带拆分提醒。
 */
@Composable
fun IonicEquationBlock(
    equation: String,
    condition: String = "",
    provided: String = "",
    compact: Boolean = false,
    modifier: Modifier = Modifier,
    applicable: Boolean? = null,
    note: String = ""
) {
    val info = remember(equation, condition, provided, applicable, note) {
        ionicInfo(equation, condition, provided, applicable, note)
    }
    Column(modifier.fillMaxWidth()) {
        if (info.hasIonic) {
            Row(verticalAlignment = Alignment.Top) {
                Text(
                    if (info.alreadyIonic) "离子式：" else "离子：",
                    color = Palette.Faint, fontSize = 13.sp, maxLines = 1, softWrap = false
                )
                IonicEquationText(info.equation, Modifier.weight(1f), fontSize = if (compact) 14f else 15f)
            }
            if (!compact) {
                Spacer(Modifier.height(2.dp))
                Text(
                    if (info.alreadyIonic) "本身即离子方程式（电离/水解/电极反应同理），查原子守恒与电荷守恒。"
                    else "拆：强酸、强碱、可溶性盐；不拆：难溶物、气体、弱电解质、单质、氧化物；旁观离子已约去。",
                    color = Palette.Faint, fontSize = 12.sp, lineHeight = 17.sp,
                    modifier = Modifier.padding(start = 2.dp)
                )
            }
        } else {
            Row(verticalAlignment = Alignment.Top) {
                Text("离子：", color = Palette.Faint, fontSize = 13.sp, maxLines = 1, softWrap = false)
                Text(
                    "无离子方程式（${info.noneReason}）",
                    color = Palette.Muted, fontSize = 13.sp, lineHeight = 19.sp,
                    fontWeight = FontWeight.Medium, modifier = Modifier.weight(1f)
                )
            }
        }
    }
}
