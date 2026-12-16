package com.tifen.chem

import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * 计算工具箱扩展引擎：物质的量综合、最简式推断、产率/纯度、反应速率、
 * 电化学（法拉第）、缓冲溶液、混合气体十字交叉、晶胞密度、反应热。
 * 与 iOS 端 ChemCalculatorsExtra.swift 同算法、同口径。
 */

/** mode: 0 m↔n 1 N↔n 2 c·V↔n 3 微粒个数 */
fun ChemCalc.amount(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val molar = pos(v, "molar", "摩尔质量 M")
            val m = opt(v, "m", "质量 m")
            val n = opt(v, "n", "物质的量 n")
            if ((m == null) == (n == null)) {
                throw CalcFailure("质量 m 和物质的量 n 恰好填一个、留空一个（留空的是要求的那项），M 必须填。")
            }
            if (m != null) {
                if (m <= 0) throw CalcFailure("「质量 m」必须大于 0。")
                CalcOutcome("n = ${fmt(m / molar)} mol",
                    "m = ${fmt(m)} g，M = ${fmt(molar)} g·mol⁻¹", listOf(
                        "n = m/M = ${fmt(m)} g / ${fmt(molar)} g·mol⁻¹ = ${fmt(m / molar)} mol。",
                        "物质的量是连接微观粒子与宏观质量的桥梁：m、V(气体)、c、N 都先换算成 n 再互算。"
                    ))
            } else {
                val amount = n!!
                if (amount <= 0) throw CalcFailure("「物质的量 n」必须大于 0。")
                CalcOutcome("m = ${fmt(amount * molar)} g",
                    "n = ${fmt(amount)} mol，M = ${fmt(molar)} g·mol⁻¹",
                    listOf("m = nM = ${fmt(amount)} mol × ${fmt(molar)} g·mol⁻¹ = ${fmt(amount * molar)} g。"))
            }
        }
        1 -> {
            val count = opt(v, "count", "微粒个数 N")
            val n = opt(v, "n", "物质的量 n")
            if ((count == null) == (n == null)) {
                throw CalcFailure("微粒个数 N 和物质的量 n 恰好填一个、留空一个。N 可用科学计数，如 3.01e23。")
            }
            if (count != null) {
                if (count <= 0) throw CalcFailure("「微粒个数 N」必须大于 0。")
                CalcOutcome("n = ${fmt(count / 6.02e23)} mol", "N = ${fmt(count)} 个", listOf(
                    "n = N/NA = ${fmt(count)} / 6.02×10^23 = ${fmt(count / 6.02e23)} mol。",
                    "先说清微粒种类（分子、原子、离子、电子），NA 题一半的陷阱在这里。"
                ))
            } else {
                val amount = n!!
                if (amount <= 0) throw CalcFailure("「物质的量 n」必须大于 0。")
                CalcOutcome("N = ${fmt(amount * 6.02e23)} 个", "n = ${fmt(amount)} mol",
                    listOf("N = n·NA = ${fmt(amount)} × 6.02×10^23 = ${fmt(amount * 6.02e23)} 个。"))
            }
        }
        2 -> {
            val c = opt(v, "c", "浓度 c")
            val vol = opt(v, "vol", "溶液体积 V")
            val n = opt(v, "n", "溶质的物质的量 n")
            val blanks = listOf(c, vol, n).count { it == null }
            if (blanks != 1) {
                throw CalcFailure("c、V、n 恰好留空一项（要求的那项），其余两项填上。")
            }
            for ((value, name) in listOf(c to "浓度 c", vol to "体积 V", n to "物质的量 n")) {
                if (value != null && value <= 0) throw CalcFailure("「$name」必须大于 0。")
            }
            val cVal = c ?: (n!! / (vol!! / 1000))
            val vVal = vol ?: (n!! / c!! * 1000)
            val nVal = n ?: (c!! * vol!! / 1000)
            val missing = listOf(c, vol, n).indexOfFirst { it == null }
            val names = listOf("浓度 c", "溶液体积 V", "溶质的物质的量 n")
            val units = listOf("mol·L⁻¹", "mL", "mol")
            val values = listOf(cVal, vVal, nVal)
            CalcOutcome("${names[missing]} = ${fmt(values[missing])} ${units[missing]}",
                "由 n = cV 求得", listOf(
                    "n = cV：c = ${fmt(cVal)} mol·L⁻¹，V = ${fmt(vVal)} mL = ${fmt(vVal / 1000)} L，n = ${fmt(nVal)} mol。",
                    "体积单位先换成 L 再代入，是这类题最常见的失分点。"
                ))
        }
        else -> {
            val n = pos(v, "n", "物质的物质的量")
            val per = pos(v, "per", "每分子所含微粒数")
            val total = n * per
            CalcOutcome("微粒共 ${fmt(total)} mol，${fmt(total * 6.02e23)} 个",
                "如 1 mol H2O 含 2 mol H、3 mol 原子、10 mol 电子", listOf(
                    "n(微粒) = ${fmt(n)} mol × ${fmt(per)} = ${fmt(total)} mol。",
                    "N(微粒) = ${fmt(total)} × 6.02×10^23 = ${fmt(total * 6.02e23)} 个。",
                    "离子化合物数离子、电解质溶液数离子时，还要考虑电离是否完全、弱电解质部分电离。"
                ))
        }
    }
}

/** input 形如 "C 40.0, H 6.7, O 53.3"（质量分数 %）；molarText 可空。 */
fun ChemCalc.empirical(
    input: String, molarText: String, masses: Map<String, Double>
): CalcOutcome {
    val cleaned = input.replace("，", ",").replace("；", ",")
        .replace(":", " ").replace("：", " ").replace("%", "")
    val entries = mutableListOf<Pair<String, Double>>()
    for (chunk in cleaned.split(",")) {
        val parts = chunk.split(" ").filter { it.isNotEmpty() }
        if (parts.isEmpty()) continue
        if (parts.size != 2) {
            throw CalcFailure("格式应写成「C 40.0, H 6.7, O 53.3」：元素符号 空格 质量分数，元素之间用逗号隔开。")
        }
        val symbol = parts[0]
        if (symbol !in masses) {
            throw CalcFailure("不认识元素符号「$symbol」，检查大小写（如 Cl、Na）。")
        }
        val percent = parseNum(parts[1], "$symbol 的质量分数")
        if (percent <= 0 || percent >= 100) {
            throw CalcFailure("「$symbol」的质量分数应在 0~100 之间，你填的是 ${fmt(percent)}。")
        }
        entries.add(symbol to percent)
    }
    if (entries.size < 2) {
        throw CalcFailure("至少要给两种元素的质量分数，如 C 40.0, H 6.7, O 53.3。")
    }
    val sum = entries.sumOf { it.second }
    val warnings = mutableListOf<String>()
    if (abs(sum - 100) > 2) {
        warnings.add("各元素质量分数之和是 ${fixed(sum, 1)}%，不接近 100%，可能漏了某种元素（如氧常由差减法得到）。")
    }
    val moles = entries.map { (symbol, percent) -> symbol to percent / masses.getValue(symbol) }
    val minN = moles.minOf { it.second }
    val ratios = moles.map { (symbol, n) -> symbol to n / minN }
    var bestMultiplier = 1
    var bestError = Double.MAX_VALUE
    for (mult in 1..8) {
        val error = ratios.sumOf { (_, ratio) ->
            val scaled = ratio * mult
            abs(scaled - floor(scaled + 0.5))
        }
        if (error < bestError) {
            bestError = error
            bestMultiplier = mult
        }
    }
    val counts = ratios.map { (symbol, ratio) ->
        symbol to maxOf(1, (ratio * bestMultiplier).roundToInt())
    }
    fun formulaText(items: List<Pair<String, Int>>): String {
        fun rank(s: String) = when (s) { "C" -> 0; "H" -> 1; else -> 2 }
        val order = items.sortedWith(compareBy({ rank(it.first) }, { it.first }))
        return order.joinToString("") { (symbol, count) ->
            if (count == 1) symbol else "$symbol$count"
        }
    }
    val empiricalFormula = formulaText(counts)
    val empiricalMass = counts.sumOf { (symbol, count) -> masses.getValue(symbol) * count }
    val steps = mutableListOf("取 100 g 样品，各元素物质的量 n = 质量/摩尔质量：")
    for ((entry, mole) in entries.zip(moles)) {
        steps.add("${entry.first}：${fmt(entry.second)} g / ${fmt(masses.getValue(entry.first))} g·mol⁻¹ = ${fmt(mole.second)} mol")
    }
    steps.add(
        "除以最小值化为最简比：" + ratios.joinToString(" : ") { "${it.first} ${fmt(it.second)}" } +
            if (bestMultiplier > 1) "，再同乘 $bestMultiplier 化整。" else "。"
    )
    steps.add("最简式（实验式）$empiricalFormula，最简式量 = ${fmt(empiricalMass)} g·mol⁻¹。")
    var headline = "最简式 $empiricalFormula"
    var sub = "最简式量 ${fmt(empiricalMass)} g·mol⁻¹"
    val molarRaw = molarText.trim()
    if (molarRaw.isNotEmpty()) {
        val molar = parseNum(molarRaw, "相对分子质量")
        if (molar <= 0) throw CalcFailure("「相对分子质量」必须大于 0。")
        val factor = molar / empiricalMass
        val rounded = floor(factor + 0.5)
        if (rounded < 1 || abs(factor - rounded) >= 0.15) {
            throw CalcFailure("相对分子质量 ${fmt(molar)} 不是最简式量 ${fmt(empiricalMass)} 的整数倍（倍数 ${fmt(factor)}），检查质量分数或相对分子质量有没有填错。")
        }
        val molecular = counts.map { (symbol, count) -> symbol to count * rounded.toInt() }
        headline = "分子式 ${formulaText(molecular)}"
        sub = "最简式 $empiricalFormula × ${rounded.toInt()}，Mr = ${fmt(molar)}"
        steps.add("分子式 = 最简式 × (Mr/最简式量) = $empiricalFormula × ${rounded.toInt()} = ${formulaText(molecular)}。")
    } else {
        steps.add("再测得相对分子质量后，分子式 = 最简式 × (Mr/最简式量)（在上方填 Mr 可直接算）。")
    }
    return CalcOutcome(headline, sub, steps, warnings)
}

/** mode: 0 产率 1 由产物求纯度 2 理论产量 */
fun ChemCalc.yieldCalc(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val actual = pos(v, "actual", "实际产量")
            val theoretical = pos(v, "theoretical", "理论产量")
            val rate = actual / theoretical * 100
            if (rate > 100.5) {
                throw CalcFailure("实际产量比理论产量还大（产率 ${fixed(rate)}%），检查两个量有没有填反、单位是否一致。")
            }
            CalcOutcome("产率 = ${fixed(rate)}%",
                "实际 ${fmt(actual)} / 理论 ${fmt(theoretical)}（同单位）", listOf(
                    "产率 = 实际产量/理论产量 × 100% = ${fmt(actual)}/${fmt(theoretical)} × 100% = ${fixed(rate)}%。",
                    "产率低的原因：反应不完全、副反应、产物损失（过滤/转移/挥发）等，实验题常这样设问。"
                ))
        }
        1 -> {
            val sample = pos(v, "sample", "样品质量")
            val product = pos(v, "product", "产物质量")
            val mAna = pos(v, "mana", "待测物摩尔质量")
            val mProd = pos(v, "mprod", "产物摩尔质量")
            val nuAna = pos(v, "nuana", "待测物计量数")
            val nuProd = pos(v, "nuprod", "产物计量数")
            val nProd = product / mProd
            val nAna = nProd * nuAna / nuProd
            val massAna = nAna * mAna
            val purity = massAna / sample * 100
            if (purity > 100.5) {
                throw CalcFailure("算出的纯度是 ${fixed(purity)}%，超过 100%。检查计量数之比和摩尔质量有没有填错。")
            }
            CalcOutcome("纯度 = ${fixed(purity)}%",
                "样品中待测物 ${fmt(massAna)} g / 样品 ${fmt(sample)} g", listOf(
                    "n(产物) = ${fmt(product)} g / ${fmt(mProd)} g·mol⁻¹ = ${fmt(nProd)} mol。",
                    "由计量关系 n(待测) = n(产物) × ${fmt(nuAna)}/${fmt(nuProd)} = ${fmt(nAna)} mol。",
                    "m(待测) = ${fmt(nAna)} × ${fmt(mAna)} = ${fmt(massAna)} g，纯度 = ${fmt(massAna)}/${fmt(sample)} × 100% = ${fixed(purity)}%。"
                ), listOf("沉淀法测纯度要确认沉淀完全、洗涤干净、烘干到恒重，否则结果偏高或偏低。"))
        }
        else -> {
            val nReact = pos(v, "nreact", "限制反应物的物质的量")
            val nuReact = pos(v, "nureact", "反应物计量数")
            val nuProd = pos(v, "nuprod", "产物计量数")
            val mProd = pos(v, "mprod", "产物摩尔质量")
            val nProd = nReact * nuProd / nuReact
            val mass = nProd * mProd
            CalcOutcome("理论产量 = ${fmt(mass)} g", "n(产物) = ${fmt(nProd)} mol", listOf(
                "先判断哪种反应物过量，以不足的（限制反应物）为准计算。",
                "n(产物) = ${fmt(nReact)} × ${fmt(nuProd)}/${fmt(nuReact)} = ${fmt(nProd)} mol。",
                "m(产物) = ${fmt(nProd)} × ${fmt(mProd)} g·mol⁻¹ = ${fmt(mass)} g。"
            ))
        }
    }
}

/** mode: 0 v=Δc/Δt 及速率比 1 由 Δn 求速率 */
fun ChemCalc.rate(mode: Int, v: Map<String, String>): CalcOutcome {
    if (mode == 0) {
        val dc = pos(v, "dc", "浓度变化量 Δc")
        val dt = pos(v, "dt", "时间 Δt")
        val coefSelf = pos(v, "coefself", "该物质计量数")
        val coefOther = pos(v, "coefother", "另一物质计量数")
        val speed = dc / dt
        val other = speed * coefOther / coefSelf
        return CalcOutcome("v = ${fmt(speed)} mol·L⁻¹·s⁻¹",
            "另一物质的速率 = ${fmt(other)} mol·L⁻¹·s⁻¹", listOf(
                "平均速率 v = Δc/Δt = ${fmt(dc)} mol·L⁻¹ / ${fmt(dt)} s = ${fmt(speed)} mol·L⁻¹·s⁻¹。",
                "速率之比 = 计量数之比：v(另一)/v(该) = ${fmt(coefOther)}/${fmt(coefSelf)}，故 v(另一) = ${fmt(other)} mol·L⁻¹·s⁻¹。",
                "比较速率快慢要先换算成同一物质、同一单位再比。"
            ), listOf("固体和纯液体的浓度视为常数，一般不用它们表示反应速率。"))
    }
    val dn = pos(v, "dn", "物质的量变化量 Δn")
    val vol = pos(v, "vol", "容器体积 V")
    val dt = pos(v, "dt", "时间 Δt")
    val dc = dn / vol
    val speed = dc / dt
    return CalcOutcome("v = ${fmt(speed)} mol·L⁻¹·s⁻¹", "Δc = ${fmt(dc)} mol·L⁻¹", listOf(
        "Δc = Δn/V = ${fmt(dn)} mol / ${fmt(vol)} L = ${fmt(dc)} mol·L⁻¹。",
        "v = Δc/Δt = ${fmt(dc)} / ${fmt(dt)} = ${fmt(speed)} mol·L⁻¹·s⁻¹。",
        "恒容容器中也可用压强变化表示速率：Δp 与 Δn 成正比。"
    ))
}

/** mode: 0 求析出质量 1 求电解时间 2 求气体体积(标况) */
fun ChemCalc.electrochem(mode: Int, v: Map<String, String>): CalcOutcome {
    val faraday = 96485.0
    return when (mode) {
        0 -> {
            val current = pos(v, "current", "电流 I")
            val time = pos(v, "time", "通电时间 t")
            val molar = pos(v, "molar", "析出物摩尔质量 M")
            val z = pos(v, "z", "每摩尔析出物得电子数 z")
            val q = current * time
            val ne = q / faraday
            val mass = ne / z * molar
            CalcOutcome("析出质量 m = ${fmt(mass)} g", "转移电子 ${fmt(ne)} mol", listOf(
                "电量 Q = It = ${fmt(current)} A × ${fmt(time)} s = ${fmt(q)} C。",
                "n(e-) = Q/F = ${fmt(q)} / 96485 = ${fmt(ne)} mol（F ≈ 96500 C/mol）。",
                "n(析出物) = n(e-)/z = ${fmt(ne)}/${fmt(z)} = ${fmt(ne / z)} mol，m = ${fmt(ne / z)} × ${fmt(molar)} = ${fmt(mass)} g。",
                "串联电解池各电极转移电子数相等，是电化学计算的桥梁。"
            ))
        }
        1 -> {
            val current = pos(v, "current", "电流 I")
            val mass = pos(v, "mass", "目标析出质量 m")
            val molar = pos(v, "molar", "析出物摩尔质量 M")
            val z = pos(v, "z", "每摩尔析出物得电子数 z")
            val ne = mass / molar * z
            val q = ne * faraday
            val time = q / current
            CalcOutcome("需通电 t = ${fmt(time)} s（约 ${fmt(time / 60)} min）",
                "需转移电子 ${fmt(ne)} mol，电量 ${fmt(q)} C", listOf(
                    "n(析出物) = ${fmt(mass)} g / ${fmt(molar)} g·mol⁻¹ = ${fmt(mass / molar)} mol。",
                    "n(e-) = ${fmt(mass / molar)} × ${fmt(z)} = ${fmt(ne)} mol，Q = n(e-)·F = ${fmt(q)} C。",
                    "t = Q/I = ${fmt(q)} C / ${fmt(current)} A = ${fmt(time)} s。"
                ))
        }
        else -> {
            val current = pos(v, "current", "电流 I")
            val time = pos(v, "time", "通电时间 t")
            val per = pos(v, "per", "每摩尔气体转移电子数")
            val ne = current * time / faraday
            val nGas = ne / per
            CalcOutcome("气体体积 V = ${fmt(nGas * 22.4)} L（标况）",
                "n(气体) = ${fmt(nGas)} mol，转移电子 ${fmt(ne)} mol", listOf(
                    "n(e-) = It/F = ${fmt(current)} × ${fmt(time)} / 96485 = ${fmt(ne)} mol。",
                    "n(气体) = n(e-)/${fmt(per)} = ${fmt(nGas)} mol（如阴极 2H+ + 2e- = H2↑，每摩尔 H2 转移 2 mol 电子）。",
                    "标况下 V = ${fmt(nGas)} × 22.4 = ${fmt(nGas * 22.4)} L。"
                ))
        }
    }
}

/** mode: 0 已知 pKa 1 已知 Ka */
fun ChemCalc.buffer(mode: Int, v: Map<String, String>): CalcOutcome {
    val cSalt = pos(v, "csalt", "共轭碱（盐）浓度")
    val cAcid = pos(v, "cacid", "弱酸浓度")
    val steps = mutableListOf<String>()
    val pKa: Double
    if (mode == 0) {
        pKa = req(v, "pka", "pKa")
        if (pKa <= 0 || pKa >= 14) {
            throw CalcFailure("pKa 一般在 0~14 之间（醋酸 4.76），你填的是 ${fmt(pKa)}。")
        }
    } else {
        val ka = pos(v, "ka", "电离常数 Ka")
        if (ka >= 1) throw CalcFailure("Ka 一般远小于 1（醋酸 1.8e-5），检查科学计数写法。")
        pKa = -log10(ka)
        steps.add("pKa = -lg Ka = -lg(${fmt(ka)}) = ${fixed(pKa)}。")
    }
    val ratio = cSalt / cAcid
    val ph = pKa + log10(ratio)
    steps.add("缓冲公式（Henderson-Hasselbalch）：pH = pKa + lg[c(盐)/c(酸)]。")
    steps.add("pH = ${fixed(pKa)} + lg(${fmt(cSalt)}/${fmt(cAcid)}) = ${fixed(pKa)} + ${fixed(log10(ratio))} = ${fixed(ph)}。")
    steps.add("c(盐) = c(酸) 时 pH = pKa，缓冲能力最强；有效缓冲范围约为 pKa ± 1。")
    val warnings = mutableListOf<String>()
    if (ratio > 10 || ratio < 0.1) {
        warnings.add("c(盐)/c(酸) 超出 0.1~10，缓冲能力明显减弱，公式近似也变差。")
    }
    return CalcOutcome("pH = ${fixed(ph)}", "缓冲溶液（pKa = ${fixed(pKa)}）", steps, warnings)
}

/** mode: 0 十字交叉求比例 1 平均摩尔质量 2 相对密度求 M */
fun ChemCalc.mixture(mode: Int, v: Map<String, String>): CalcOutcome {
    return when (mode) {
        0 -> {
            val mAvg = pos(v, "mavg", "平均摩尔质量")
            val m1 = pos(v, "m1", "组分1摩尔质量 M1")
            val m2 = pos(v, "m2", "组分2摩尔质量 M2")
            if (m1 == m2) throw CalcFailure("两种组分摩尔质量相同，十字交叉求不出比例。")
            val lo = minOf(m1, m2); val hi = maxOf(m1, m2)
            if (mAvg <= lo || mAvg >= hi) {
                throw CalcFailure("平均摩尔质量 ${fmt(mAvg)} 必须介于两组分 ${fmt(lo)} 与 ${fmt(hi)} 之间，检查数据。")
            }
            val r1 = abs(mAvg - m2)
            val r2 = abs(m1 - mAvg)
            val frac1 = r1 / (r1 + r2) * 100
            CalcOutcome("物质的量比 n1 : n2 = ${fmt(r1)} : ${fmt(r2)}",
                "组分1占 ${fixed(frac1, 1)}%（体积分数，同温同压）", listOf(
                    "十字交叉：n1/n2 = |M平均 - M2| / |M1 - M平均| = ${fmt(r1)}/${fmt(r2)}。",
                    "同温同压下体积比 = 物质的量比，故组分1体积分数 = ${fixed(frac1, 1)}%，组分2 = ${fixed(100 - frac1, 1)}%。",
                    "十字交叉本质是平均值加权，同样适用于平均相对原子质量、溶液混合浓度等问题。"
                ))
        }
        1 -> {
            val n1 = pos(v, "n1", "组分1物质的量")
            val m1 = pos(v, "m1", "组分1摩尔质量 M1")
            val n2 = pos(v, "n2", "组分2物质的量")
            val m2 = pos(v, "m2", "组分2摩尔质量 M2")
            val totalMass = n1 * m1 + n2 * m2
            val mAvg = totalMass / (n1 + n2)
            CalcOutcome("平均摩尔质量 M = ${fmt(mAvg)} g·mol⁻¹",
                "总质量 ${fmt(totalMass)} g，总物质的量 ${fmt(n1 + n2)} mol", listOf(
                    "M平均 = m总/n总 = (${fmt(n1)}×${fmt(m1)} + ${fmt(n2)}×${fmt(m2)}) / (${fmt(n1)} + ${fmt(n2)}) = ${fmt(mAvg)} g·mol⁻¹。",
                    "标况下混合气体密度 ρ = M/22.4 = ${fmt(mAvg / 22.4)} g·L⁻¹。"
                ))
        }
        else -> {
            val density = pos(v, "density", "相对密度 D")
            val refM = pos(v, "refm", "参照气体摩尔质量")
            val molar = density * refM
            CalcOutcome("M = ${fmt(molar)} g·mol⁻¹",
                "对参照气体的相对密度 D = ${fmt(density)}", listOf(
                    "同温同压下 ρ1/ρ2 = M1/M2，故 M = D × M(参照) = ${fmt(density)} × ${fmt(refM)} = ${fmt(molar)} g·mol⁻¹。",
                    "常用参照：对 H2 的 D = M/2，对空气的 D = M/29。"
                ))
        }
    }
}

/** mode: 0 由晶胞参数求密度 1 由密度求晶胞边长 */
fun ChemCalc.crystal(mode: Int, v: Map<String, String>): CalcOutcome {
    val molar = pos(v, "molar", "化学式量 M")
    val z = pos(v, "z", "晶胞中化学式单元数 Z")
    if (z != floor(z) || z > 32) {
        throw CalcFailure("Z 是晶胞内化学式单元个数，应是整数：NaCl 型 4，CsCl 型 1，金刚石 8，面心立方金属 4。")
    }
    return if (mode == 0) {
        val aPm = pos(v, "a", "晶胞边长 a")
        val aCm = aPm * 1e-10
        val mass = z * molar / 6.02e23
        val volume = aCm.pow(3)
        val rho = mass / volume
        CalcOutcome("密度 ρ = ${fmt(rho)} g·cm⁻³",
            "一个晶胞质量 ${fmt(mass)} g，体积 ${fmt(volume)} cm³", listOf(
                "晶胞质量 m = Z·M/NA = ${fmt(z)} × ${fmt(molar)} / 6.02×10^23 = ${fmt(mass)} g。",
                "边长 a = ${fmt(aPm)} pm = ${fmt(aCm)} cm，体积 V = a³ = ${fmt(volume)} cm³。",
                "ρ = m/V = ${fmt(rho)} g·cm⁻³。单位换算 1 pm = 10^-10 cm 是本题最容易错的一步。"
            ))
    } else {
        val rho = pos(v, "rho", "晶体密度 ρ")
        val mass = z * molar / 6.02e23
        val volume = mass / rho
        val aCm = volume.pow(1.0 / 3.0)
        val aPm = aCm / 1e-10
        CalcOutcome("晶胞边长 a = ${fmt(aPm)} pm", "约 ${fmt(aPm / 1000)} nm", listOf(
            "晶胞质量 m = Z·M/NA = ${fmt(mass)} g。",
            "晶胞体积 V = m/ρ = ${fmt(mass)} / ${fmt(rho)} = ${fmt(volume)} cm³。",
            "a = V^(1/3) = ${fmt(aCm)} cm = ${fmt(aPm)} pm。"
        ))
    }
}

/** mode: 0 量热法求 ΔH 1 键能估算 ΔH */
fun ChemCalc.thermochem(mode: Int, v: Map<String, String>): CalcOutcome {
    if (mode == 0) {
        val mass = pos(v, "mass", "溶液质量")
        val dt = req(v, "dt", "温度变化 Δt")
        if (dt == 0.0) throw CalcFailure("温度变化 Δt 不能是 0；升温填正数，降温填负数。")
        val n = pos(v, "n", "参加反应的物质的量")
        val cHeat = opt(v, "cheat", "比热容 c") ?: 4.18
        if (cHeat <= 0) throw CalcFailure("「比热容 c」必须大于 0，稀溶液近似取 4.18 J/(g·℃)。")
        val qJ = cHeat * mass * dt
        val deltaH = -qJ / 1000 / n
        return CalcOutcome("ΔH = ${fixed(deltaH, 1)} kJ·mol⁻¹",
            if (deltaH < 0) "放热反应" else "吸热反应", listOf(
                "溶液吸收的热量 Q = c·m·Δt = ${fmt(cHeat)} × ${fmt(mass)} g × ${fmt(dt)}℃ = ${fmt(qJ)} J = ${fmt(qJ / 1000)} kJ。",
                "反应放出的热 = 溶液吸收的热（近似忽略量热计吸热与散热）。",
                "ΔH = -Q/n = -${fmt(qJ / 1000)} kJ / ${fmt(n)} mol = ${fixed(deltaH, 1)} kJ·mol⁻¹。符号：放热为负、吸热为正。",
                "中和热测定中，强酸强碱稀溶液生成 1 mol 水放热约 57.3 kJ。"
            ))
    }
    val broken = pos(v, "broken", "断键吸收总能量")
    val formed = pos(v, "formed", "成键放出总能量")
    val deltaH = broken - formed
    return CalcOutcome("ΔH = ${fixed(deltaH, 1)} kJ·mol⁻¹",
        when {
            deltaH < 0 -> "放热反应"
            deltaH > 0 -> "吸热反应"
            else -> "热效应为零"
        }, listOf(
            "ΔH = 断键吸收的能量 - 成键放出的能量 = ${fmt(broken)} - ${fmt(formed)} = ${fixed(deltaH, 1)} kJ·mol⁻¹。",
            "断键吸热、成键放热；哪边大决定吸放热。键能是平均值，估算结果与实测 ΔH 有偏差。",
            "盖斯定律：ΔH 只与始态、终态有关，可把目标方程式拆成已知方程式加减求得。"
        ))
}
