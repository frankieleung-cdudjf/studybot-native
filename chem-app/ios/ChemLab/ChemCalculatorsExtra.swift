import Foundation

/// 计算工具箱扩展引擎：物质的量综合、最简式推断、产率/纯度、反应速率、
/// 电化学（法拉第）、缓冲溶液、混合气体十字交叉、晶胞密度、反应热。
/// 与 Android 端 ChemCalculatorsExtra.kt 同算法、同口径。

extension ChemCalc {

    // MARK: 物质的量综合换算
    /// mode: 0 m↔n 1 N↔n 2 c·V↔n 3 微粒个数
    static func amount(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let molar = try pos(v, "molar", "摩尔质量 M")
            let m = try opt(v, "m", "质量 m")
            let n = try opt(v, "n", "物质的量 n")
            guard (m == nil) != (n == nil) else {
                throw CalcFailure(message: "质量 m 和物质的量 n 恰好填一个、留空一个（留空的是要求的那项），M 必须填。")
            }
            if let m {
                guard m > 0 else { throw CalcFailure(message: "「质量 m」必须大于 0。") }
                return CalcOutcome(headline: "n = \(fmt(m / molar)) mol",
                                   subheadline: "m = \(fmt(m)) g，M = \(fmt(molar)) g/mol",
                                   steps: ["n = m/M = \(fmt(m)) g / \(fmt(molar)) g/mol = \(fmt(m / molar)) mol。",
                                           "物质的量是连接微观粒子与宏观质量的桥梁：m、V(气体)、c、N 都先换算成 n 再互算。"])
            }
            let nn = n!
            guard nn > 0 else { throw CalcFailure(message: "「物质的量 n」必须大于 0。") }
            return CalcOutcome(headline: "m = \(fmt(nn * molar)) g",
                               subheadline: "n = \(fmt(nn)) mol，M = \(fmt(molar)) g/mol",
                               steps: ["m = nM = \(fmt(nn)) mol × \(fmt(molar)) g/mol = \(fmt(nn * molar)) g。"])
        case 1:
            let count = try opt(v, "count", "微粒个数 N")
            let n = try opt(v, "n", "物质的量 n")
            guard (count == nil) != (n == nil) else {
                throw CalcFailure(message: "微粒个数 N 和物质的量 n 恰好填一个、留空一个。N 可用科学计数，如 3.01e23。")
            }
            if let count {
                guard count > 0 else { throw CalcFailure(message: "「微粒个数 N」必须大于 0。") }
                return CalcOutcome(headline: "n = \(fmt(count / 6.02e23)) mol",
                                   subheadline: "N = \(fmt(count)) 个",
                                   steps: ["n = N/NA = \(fmt(count)) / 6.02×10^23 = \(fmt(count / 6.02e23)) mol。",
                                           "先说清微粒种类（分子、原子、离子、电子），NA 题一半的陷阱在这里。"])
            }
            let nn = n!
            guard nn > 0 else { throw CalcFailure(message: "「物质的量 n」必须大于 0。") }
            return CalcOutcome(headline: "N = \(fmt(nn * 6.02e23)) 个",
                               subheadline: "n = \(fmt(nn)) mol",
                               steps: ["N = n·NA = \(fmt(nn)) × 6.02×10^23 = \(fmt(nn * 6.02e23)) 个。"])
        case 2:
            let c = try opt(v, "c", "浓度 c")
            let vol = try opt(v, "vol", "溶液体积 V")
            let n = try opt(v, "n", "溶质的物质的量 n")
            let blanks = [c, vol, n].filter { $0 == nil }.count
            guard blanks == 1 else {
                throw CalcFailure(message: "c、V、n 恰好留空一项（要求的那项），其余两项填上。")
            }
            for (value, name) in [(c, "浓度 c"), (vol, "体积 V"), (n, "物质的量 n")] {
                if let value, value <= 0 { throw CalcFailure(message: "「\(name)」必须大于 0。") }
            }
            let cVal = c ?? (n! / (vol! / 1000))
            let vVal = vol ?? (n! / c! * 1000)
            let nVal = n ?? (c! * vol! / 1000)
            let missing = [c, vol, n].firstIndex { $0 == nil }!
            let names = ["浓度 c", "溶液体积 V", "溶质的物质的量 n"]
            let units = ["mol/L", "mL", "mol"]
            let values = [cVal, vVal, nVal]
            return CalcOutcome(headline: "\(names[missing]) = \(fmt(values[missing])) \(units[missing])",
                               subheadline: "由 n = cV 求得",
                               steps: ["n = cV：c = \(fmt(cVal)) mol/L，V = \(fmt(vVal)) mL = \(fmt(vVal / 1000)) L，n = \(fmt(nVal)) mol。",
                                       "体积单位先换成 L 再代入，是这类题最常见的失分点。"])
        default:
            let n = try pos(v, "n", "物质的物质的量")
            let per = try pos(v, "per", "每分子所含微粒数")
            let total = n * per
            return CalcOutcome(headline: "微粒共 \(fmt(total)) mol，\(fmt(total * 6.02e23)) 个",
                               subheadline: "如 1 mol H2O 含 2 mol H、3 mol 原子、10 mol 电子",
                               steps: ["n(微粒) = \(fmt(n)) mol × \(fmt(per)) = \(fmt(total)) mol。",
                                       "N(微粒) = \(fmt(total)) × 6.02×10^23 = \(fmt(total * 6.02e23)) 个。",
                                       "离子化合物数离子、电解质溶液数离子时，还要考虑电离是否完全、弱电解质部分电离。"])
        }
    }

    // MARK: 最简式 / 分子式推断
    /// input 形如 "C 40.0, H 6.7, O 53.3"（质量分数 %）；molar 可空。
    static func empirical(input: String, molarText: String,
                          masses: [String: Double]) throws -> CalcOutcome {
        let cleaned = input.replacingOccurrences(of: "，", with: ",")
            .replacingOccurrences(of: "；", with: ",")
            .replacingOccurrences(of: ":", with: " ")
            .replacingOccurrences(of: "：", with: " ")
            .replacingOccurrences(of: "%", with: "")
        var entries: [(symbol: String, percent: Double)] = []
        for chunk in cleaned.components(separatedBy: ",") {
            let parts = chunk.split(separator: " ").map(String.init)
            if parts.isEmpty { continue }
            guard parts.count == 2 else {
                throw CalcFailure(message: "格式应写成「C 40.0, H 6.7, O 53.3」：元素符号 空格 质量分数，元素之间用逗号隔开。")
            }
            let symbol = parts[0]
            guard masses[symbol] != nil else {
                throw CalcFailure(message: "不认识元素符号「\(symbol)」，检查大小写（如 Cl、Na）。")
            }
            let percent = try parseNum(parts[1], field: "\(symbol) 的质量分数")
            guard percent > 0, percent < 100 else {
                throw CalcFailure(message: "「\(symbol)」的质量分数应在 0~100 之间，你填的是 \(fmt(percent))。")
            }
            entries.append((symbol, percent))
        }
        guard entries.count >= 2 else {
            throw CalcFailure(message: "至少要给两种元素的质量分数，如 C 40.0, H 6.7, O 53.3。")
        }
        let sum = entries.reduce(0) { $0 + $1.percent }
        var warnings: [String] = []
        if abs(sum - 100) > 2 {
            warnings.append("各元素质量分数之和是 \(fixed(sum, 1))%，不接近 100%，可能漏了某种元素（如氧常由差减法得到）。")
        }
        // 取 100 g 样品：n = w/M
        let moles = entries.map { (symbol: $0.symbol, n: $0.percent / masses[$0.symbol]!) }
        let minN = moles.map { $0.n }.min()!
        let ratios = moles.map { (symbol: $0.symbol, ratio: $0.n / minN) }
        // 找最小倍数 1~8 使各比值接近整数
        var bestMultiplier = 1
        var bestError = Double.greatestFiniteMagnitude
        for mult in 1...8 {
            let error = ratios.reduce(0.0) { acc, r in
                let scaled = r.ratio * Double(mult)
                return acc + abs(scaled - scaled.rounded())
            }
            if error < bestError { bestError = error; bestMultiplier = mult }
        }
        let counts = ratios.map { (symbol: $0.symbol,
                                   count: max(1, Int(($0.ratio * Double(bestMultiplier)).rounded()))) }
        func formulaText(_ counts: [(symbol: String, count: Int)]) -> String {
            // C 在前、H 次之、其余按字母序（有机物习惯写法）
            let order = counts.sorted { a, b in
                func rank(_ s: String) -> Int { s == "C" ? 0 : (s == "H" ? 1 : 2) }
                return rank(a.symbol) != rank(b.symbol)
                    ? rank(a.symbol) < rank(b.symbol) : a.symbol < b.symbol
            }
            return order.map { $0.count == 1 ? $0.symbol : "\($0.symbol)\($0.count)" }.joined()
        }
        let empiricalFormula = formulaText(counts)
        let empiricalMass = counts.reduce(0.0) { $0 + masses[$1.symbol]! * Double($1.count) }
        var steps = ["取 100 g 样品，各元素物质的量 n = 质量/摩尔质量："]
        for (entry, mole) in zip(entries, moles) {
            steps.append("\(entry.symbol)：\(fmt(entry.percent)) g / \(fmt(masses[entry.symbol]!)) g/mol = \(fmt(mole.n)) mol")
        }
        steps.append("除以最小值化为最简比：" + ratios.map { "\($0.symbol) \(fmt($0.ratio))" }.joined(separator: " : ")
                     + (bestMultiplier > 1 ? "，再同乘 \(bestMultiplier) 化整。" : "。"))
        steps.append("最简式（实验式）\(empiricalFormula)，最简式量 = \(fmt(empiricalMass)) g/mol。")
        var headline = "最简式 \(empiricalFormula)"
        var sub = "最简式量 \(fmt(empiricalMass)) g/mol"
        let molarRaw = molarText.trimmingCharacters(in: .whitespaces)
        if !molarRaw.isEmpty {
            let molar = try parseNum(molarRaw, field: "相对分子质量")
            guard molar > 0 else { throw CalcFailure(message: "「相对分子质量」必须大于 0。") }
            let factor = molar / empiricalMass
            let rounded = factor.rounded()
            guard rounded >= 1, abs(factor - rounded) < 0.15 else {
                throw CalcFailure(message: "相对分子质量 \(fmt(molar)) 不是最简式量 \(fmt(empiricalMass)) 的整数倍（倍数 \(fmt(factor))），检查质量分数或相对分子质量有没有填错。")
            }
            let molecular = counts.map { (symbol: $0.symbol, count: $0.count * Int(rounded)) }
            headline = "分子式 \(formulaText(molecular))"
            sub = "最简式 \(empiricalFormula) × \(Int(rounded))，Mr = \(fmt(molar))"
            steps.append("分子式 = 最简式 × (Mr/最简式量) = \(empiricalFormula) × \(Int(rounded)) = \(formulaText(molecular))。")
        } else {
            steps.append("再测得相对分子质量后，分子式 = 最简式 × (Mr/最简式量)（在上方填 Mr 可直接算）。")
        }
        return CalcOutcome(headline: headline, subheadline: sub, steps: steps, warnings: warnings)
    }

    // MARK: 产率与纯度
    /// mode: 0 产率 1 由产物求纯度 2 理论产量
    static func yieldCalc(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let actual = try pos(v, "actual", "实际产量")
            let theoretical = try pos(v, "theoretical", "理论产量")
            let rate = actual / theoretical * 100
            guard rate <= 100.5 else {
                throw CalcFailure(message: "实际产量比理论产量还大（产率 \(fixed(rate))%），检查两个量有没有填反、单位是否一致。")
            }
            return CalcOutcome(headline: "产率 = \(fixed(rate))%",
                               subheadline: "实际 \(fmt(actual)) / 理论 \(fmt(theoretical))（同单位）",
                               steps: ["产率 = 实际产量/理论产量 × 100% = \(fmt(actual))/\(fmt(theoretical)) × 100% = \(fixed(rate))%。",
                                       "产率低的原因：反应不完全、副反应、产物损失（过滤/转移/挥发）等，实验题常这样设问。"])
        case 1:
            let sample = try pos(v, "sample", "样品质量")
            let product = try pos(v, "product", "产物质量")
            let mAna = try pos(v, "mana", "待测物摩尔质量")
            let mProd = try pos(v, "mprod", "产物摩尔质量")
            let nuAna = try pos(v, "nuana", "待测物计量数")
            let nuProd = try pos(v, "nuprod", "产物计量数")
            let nProd = product / mProd
            let nAna = nProd * nuAna / nuProd
            let massAna = nAna * mAna
            let purity = massAna / sample * 100
            guard purity <= 100.5 else {
                throw CalcFailure(message: "算出的纯度是 \(fixed(purity))%，超过 100%。检查计量数之比和摩尔质量有没有填错。")
            }
            return CalcOutcome(headline: "纯度 = \(fixed(purity))%",
                               subheadline: "样品中待测物 \(fmt(massAna)) g / 样品 \(fmt(sample)) g",
                               steps: ["n(产物) = \(fmt(product)) g / \(fmt(mProd)) g/mol = \(fmt(nProd)) mol。",
                                       "由计量关系 n(待测) = n(产物) × \(fmt(nuAna))/\(fmt(nuProd)) = \(fmt(nAna)) mol。",
                                       "m(待测) = \(fmt(nAna)) × \(fmt(mAna)) = \(fmt(massAna)) g，纯度 = \(fmt(massAna))/\(fmt(sample)) × 100% = \(fixed(purity))%。"],
                               warnings: ["沉淀法测纯度要确认沉淀完全、洗涤干净、烘干到恒重，否则结果偏高或偏低。"])
        default:
            let nReact = try pos(v, "nreact", "限制反应物的物质的量")
            let nuReact = try pos(v, "nureact", "反应物计量数")
            let nuProd = try pos(v, "nuprod", "产物计量数")
            let mProd = try pos(v, "mprod", "产物摩尔质量")
            let nProd = nReact * nuProd / nuReact
            let mass = nProd * mProd
            return CalcOutcome(headline: "理论产量 = \(fmt(mass)) g",
                               subheadline: "n(产物) = \(fmt(nProd)) mol",
                               steps: ["先判断哪种反应物过量，以不足的（限制反应物）为准计算。",
                                       "n(产物) = \(fmt(nReact)) × \(fmt(nuProd))/\(fmt(nuReact)) = \(fmt(nProd)) mol。",
                                       "m(产物) = \(fmt(nProd)) × \(fmt(mProd)) g/mol = \(fmt(mass)) g。"])
        }
    }

    // MARK: 化学反应速率
    /// mode: 0 v=Δc/Δt 及速率比 1 由 Δn 求速率
    static func rate(mode: Int, v: [String: String]) throws -> CalcOutcome {
        if mode == 0 {
            let dc = try pos(v, "dc", "浓度变化量 Δc")
            let dt = try pos(v, "dt", "时间 Δt")
            let coefSelf = try pos(v, "coefself", "该物质计量数")
            let coefOther = try pos(v, "coefother", "另一物质计量数")
            let speed = dc / dt
            let other = speed * coefOther / coefSelf
            return CalcOutcome(headline: "v = \(fmt(speed)) mol/(L·s)",
                               subheadline: "另一物质的速率 = \(fmt(other)) mol/(L·s)",
                               steps: ["平均速率 v = Δc/Δt = \(fmt(dc)) mol/L / \(fmt(dt)) s = \(fmt(speed)) mol/(L·s)。",
                                       "速率之比 = 计量数之比：v(另一)/v(该) = \(fmt(coefOther))/\(fmt(coefSelf))，故 v(另一) = \(fmt(other)) mol/(L·s)。",
                                       "比较速率快慢要先换算成同一物质、同一单位再比。"],
                               warnings: ["固体和纯液体的浓度视为常数，一般不用它们表示反应速率。"])
        }
        let dn = try pos(v, "dn", "物质的量变化量 Δn")
        let vol = try pos(v, "vol", "容器体积 V")
        let dt = try pos(v, "dt", "时间 Δt")
        let dc = dn / vol
        let speed = dc / dt
        return CalcOutcome(headline: "v = \(fmt(speed)) mol/(L·s)",
                           subheadline: "Δc = \(fmt(dc)) mol/L",
                           steps: ["Δc = Δn/V = \(fmt(dn)) mol / \(fmt(vol)) L = \(fmt(dc)) mol/L。",
                                   "v = Δc/Δt = \(fmt(dc)) / \(fmt(dt)) = \(fmt(speed)) mol/(L·s)。",
                                   "恒容容器中也可用压强变化表示速率：Δp 与 Δn 成正比。"])
    }

    // MARK: 电化学 · 法拉第定律
    /// mode: 0 求析出质量 1 求电解时间 2 求气体体积(标况)
    static func electrochem(mode: Int, v: [String: String]) throws -> CalcOutcome {
        let faraday = 96485.0
        switch mode {
        case 0:
            let current = try pos(v, "current", "电流 I")
            let time = try pos(v, "time", "通电时间 t")
            let molar = try pos(v, "molar", "析出物摩尔质量 M")
            let z = try pos(v, "z", "每摩尔析出物得电子数 z")
            let q = current * time
            let ne = q / faraday
            let mass = ne / z * molar
            return CalcOutcome(headline: "析出质量 m = \(fmt(mass)) g",
                               subheadline: "转移电子 \(fmt(ne)) mol",
                               steps: ["电量 Q = It = \(fmt(current)) A × \(fmt(time)) s = \(fmt(q)) C。",
                                       "n(e-) = Q/F = \(fmt(q)) / 96485 = \(fmt(ne)) mol（F ≈ 96500 C/mol）。",
                                       "n(析出物) = n(e-)/z = \(fmt(ne))/\(fmt(z)) = \(fmt(ne / z)) mol，m = \(fmt(ne / z)) × \(fmt(molar)) = \(fmt(mass)) g。",
                                       "串联电解池各电极转移电子数相等，是电化学计算的桥梁。"])
        case 1:
            let current = try pos(v, "current", "电流 I")
            let mass = try pos(v, "mass", "目标析出质量 m")
            let molar = try pos(v, "molar", "析出物摩尔质量 M")
            let z = try pos(v, "z", "每摩尔析出物得电子数 z")
            let ne = mass / molar * z
            let q = ne * faraday
            let time = q / current
            return CalcOutcome(headline: "需通电 t = \(fmt(time)) s（约 \(fmt(time / 60)) min）",
                               subheadline: "需转移电子 \(fmt(ne)) mol，电量 \(fmt(q)) C",
                               steps: ["n(析出物) = \(fmt(mass)) g / \(fmt(molar)) g/mol = \(fmt(mass / molar)) mol。",
                                       "n(e-) = \(fmt(mass / molar)) × \(fmt(z)) = \(fmt(ne)) mol，Q = n(e-)·F = \(fmt(q)) C。",
                                       "t = Q/I = \(fmt(q)) C / \(fmt(current)) A = \(fmt(time)) s。"])
        default:
            let current = try pos(v, "current", "电流 I")
            let time = try pos(v, "time", "通电时间 t")
            let per = try pos(v, "per", "每摩尔气体转移电子数")
            let ne = current * time / faraday
            let nGas = ne / per
            return CalcOutcome(headline: "气体体积 V = \(fmt(nGas * 22.4)) L（标况）",
                               subheadline: "n(气体) = \(fmt(nGas)) mol，转移电子 \(fmt(ne)) mol",
                               steps: ["n(e-) = It/F = \(fmt(current)) × \(fmt(time)) / 96485 = \(fmt(ne)) mol。",
                                       "n(气体) = n(e-)/\(fmt(per)) = \(fmt(nGas)) mol（如阴极 2H+ + 2e- = H2↑，每摩尔 H2 转移 2 mol 电子）。",
                                       "标况下 V = \(fmt(nGas)) × 22.4 = \(fmt(nGas * 22.4)) L。"])
        }
    }

    // MARK: 缓冲溶液
    /// mode: 0 已知 pKa 1 已知 Ka
    static func buffer(mode: Int, v: [String: String]) throws -> CalcOutcome {
        let cSalt = try pos(v, "csalt", "共轭碱（盐）浓度")
        let cAcid = try pos(v, "cacid", "弱酸浓度")
        let pKa: Double
        var steps: [String] = []
        if mode == 0 {
            pKa = try req(v, "pka", "pKa")
            guard pKa > 0, pKa < 14 else {
                throw CalcFailure(message: "pKa 一般在 0~14 之间（醋酸 4.76），你填的是 \(fmt(pKa))。")
            }
        } else {
            let ka = try pos(v, "ka", "电离常数 Ka")
            guard ka < 1 else {
                throw CalcFailure(message: "Ka 一般远小于 1（醋酸 1.8e-5），检查科学计数写法。")
            }
            pKa = -log10(ka)
            steps.append("pKa = -lg Ka = -lg(\(fmt(ka))) = \(fixed(pKa))。")
        }
        let ratio = cSalt / cAcid
        let ph = pKa + log10(ratio)
        steps.append("缓冲公式（Henderson-Hasselbalch）：pH = pKa + lg[c(盐)/c(酸)]。")
        steps.append("pH = \(fixed(pKa)) + lg(\(fmt(cSalt))/\(fmt(cAcid))) = \(fixed(pKa)) + \(fixed(log10(ratio))) = \(fixed(ph))。")
        steps.append("c(盐) = c(酸) 时 pH = pKa，缓冲能力最强；有效缓冲范围约为 pKa ± 1。")
        var warnings: [String] = []
        if ratio > 10 || ratio < 0.1 {
            warnings.append("c(盐)/c(酸) 超出 0.1~10，缓冲能力明显减弱，公式近似也变差。")
        }
        return CalcOutcome(headline: "pH = \(fixed(ph))",
                           subheadline: "缓冲溶液（pKa = \(fixed(pKa))）",
                           steps: steps, warnings: warnings)
    }

    // MARK: 混合气体 / 十字交叉
    /// mode: 0 十字交叉求比例 1 平均摩尔质量 2 相对密度求 M
    static func mixture(mode: Int, v: [String: String]) throws -> CalcOutcome {
        switch mode {
        case 0:
            let mAvg = try pos(v, "mavg", "平均摩尔质量")
            let m1 = try pos(v, "m1", "组分1摩尔质量 M1")
            let m2 = try pos(v, "m2", "组分2摩尔质量 M2")
            guard m1 != m2 else {
                throw CalcFailure(message: "两种组分摩尔质量相同，十字交叉求不出比例。")
            }
            let lo = min(m1, m2), hi = max(m1, m2)
            guard mAvg > lo, mAvg < hi else {
                throw CalcFailure(message: "平均摩尔质量 \(fmt(mAvg)) 必须介于两组分 \(fmt(lo)) 与 \(fmt(hi)) 之间，检查数据。")
            }
            // n1/n2 = (Mavg-M2)/(M1-Mavg) 取绝对值
            let r1 = abs(mAvg - m2)
            let r2 = abs(m1 - mAvg)
            let frac1 = r1 / (r1 + r2) * 100
            return CalcOutcome(headline: "物质的量比 n1 : n2 = \(fmt(r1)) : \(fmt(r2))",
                               subheadline: "组分1占 \(fixed(frac1, 1))%（体积分数，同温同压）",
                               steps: ["十字交叉：n1/n2 = |M平均 - M2| / |M1 - M平均| = \(fmt(r1))/\(fmt(r2))。",
                                       "同温同压下体积比 = 物质的量比，故组分1体积分数 = \(fixed(frac1, 1))%，组分2 = \(fixed(100 - frac1, 1))%。",
                                       "十字交叉本质是平均值加权，同样适用于平均相对原子质量、溶液混合浓度等问题。"])
        case 1:
            let n1 = try pos(v, "n1", "组分1物质的量")
            let m1 = try pos(v, "m1", "组分1摩尔质量 M1")
            let n2 = try pos(v, "n2", "组分2物质的量")
            let m2 = try pos(v, "m2", "组分2摩尔质量 M2")
            let totalMass = n1 * m1 + n2 * m2
            let mAvg = totalMass / (n1 + n2)
            return CalcOutcome(headline: "平均摩尔质量 M = \(fmt(mAvg)) g/mol",
                               subheadline: "总质量 \(fmt(totalMass)) g，总物质的量 \(fmt(n1 + n2)) mol",
                               steps: ["M平均 = m总/n总 = (\(fmt(n1))×\(fmt(m1)) + \(fmt(n2))×\(fmt(m2))) / (\(fmt(n1)) + \(fmt(n2))) = \(fmt(mAvg)) g/mol。",
                                       "标况下混合气体密度 ρ = M/22.4 = \(fmt(mAvg / 22.4)) g/L。"])
        default:
            let density = try pos(v, "density", "相对密度 D")
            let refM = try pos(v, "refm", "参照气体摩尔质量")
            let molar = density * refM
            return CalcOutcome(headline: "M = \(fmt(molar)) g/mol",
                               subheadline: "对参照气体的相对密度 D = \(fmt(density))",
                               steps: ["同温同压下 ρ1/ρ2 = M1/M2，故 M = D × M(参照) = \(fmt(density)) × \(fmt(refM)) = \(fmt(molar)) g/mol。",
                                       "常用参照：对 H2 的 D = M/2，对空气的 D = M/29。"])
        }
    }

    // MARK: 晶胞密度
    /// mode: 0 由晶胞参数求密度 1 由密度求晶胞边长
    static func crystal(mode: Int, v: [String: String]) throws -> CalcOutcome {
        let molar = try pos(v, "molar", "化学式量 M")
        let z = try pos(v, "z", "晶胞中化学式单元数 Z")
        guard z == z.rounded(), z <= 32 else {
            throw CalcFailure(message: "Z 是晶胞内化学式单元个数，应是整数：NaCl 型 4，CsCl 型 1，金刚石 8，面心立方金属 4。")
        }
        if mode == 0 {
            let aPm = try pos(v, "a", "晶胞边长 a")
            let aCm = aPm * 1e-10
            let mass = z * molar / 6.02e23
            let volume = pow(aCm, 3)
            let rho = mass / volume
            return CalcOutcome(headline: "密度 ρ = \(fmt(rho)) g/cm³",
                               subheadline: "一个晶胞质量 \(fmt(mass)) g，体积 \(fmt(volume)) cm³",
                               steps: ["晶胞质量 m = Z·M/NA = \(fmt(z)) × \(fmt(molar)) / 6.02×10^23 = \(fmt(mass)) g。",
                                       "边长 a = \(fmt(aPm)) pm = \(fmt(aCm)) cm，体积 V = a³ = \(fmt(volume)) cm³。",
                                       "ρ = m/V = \(fmt(rho)) g/cm³。单位换算 1 pm = 10^-10 cm 是本题最容易错的一步。"])
        }
        let rho = try pos(v, "rho", "晶体密度 ρ")
        let mass = z * molar / 6.02e23
        let volume = mass / rho
        let aCm = pow(volume, 1.0 / 3.0)
        let aPm = aCm / 1e-10
        return CalcOutcome(headline: "晶胞边长 a = \(fmt(aPm)) pm",
                           subheadline: "约 \(fmt(aPm / 1000)) nm",
                           steps: ["晶胞质量 m = Z·M/NA = \(fmt(mass)) g。",
                                   "晶胞体积 V = m/ρ = \(fmt(mass)) / \(fmt(rho)) = \(fmt(volume)) cm³。",
                                   "a = V^(1/3) = \(fmt(aCm)) cm = \(fmt(aPm)) pm。"])
    }

    // MARK: 反应热
    /// mode: 0 量热法求 ΔH 1 键能估算 ΔH
    static func thermochem(mode: Int, v: [String: String]) throws -> CalcOutcome {
        if mode == 0 {
            let mass = try pos(v, "mass", "溶液质量")
            let dt = try req(v, "dt", "温度变化 Δt")
            guard dt != 0 else {
                throw CalcFailure(message: "温度变化 Δt 不能是 0；升温填正数，降温填负数。")
            }
            let n = try pos(v, "n", "参加反应的物质的量")
            let cHeat = try opt(v, "cheat", "比热容 c") ?? 4.18
            guard cHeat > 0 else { throw CalcFailure(message: "「比热容 c」必须大于 0，稀溶液近似取 4.18 J/(g·℃)。") }
            let qJ = cHeat * mass * dt
            let deltaH = -qJ / 1000 / n
            return CalcOutcome(headline: "ΔH = \(fixed(deltaH, 1)) kJ/mol",
                               subheadline: deltaH < 0 ? "放热反应" : "吸热反应",
                               steps: ["溶液吸收的热量 Q = c·m·Δt = \(fmt(cHeat)) × \(fmt(mass)) g × \(fmt(dt))℃ = \(fmt(qJ)) J = \(fmt(qJ / 1000)) kJ。",
                                       "反应放出的热 = 溶液吸收的热（近似忽略量热计吸热与散热）。",
                                       "ΔH = -Q/n = -\(fmt(qJ / 1000)) kJ / \(fmt(n)) mol = \(fixed(deltaH, 1)) kJ/mol。符号：放热为负、吸热为正。",
                                       "中和热测定中，强酸强碱稀溶液生成 1 mol 水放热约 57.3 kJ。"])
        }
        let broken = try pos(v, "broken", "断键吸收总能量")
        let formed = try pos(v, "formed", "成键放出总能量")
        let deltaH = broken - formed
        return CalcOutcome(headline: "ΔH = \(fixed(deltaH, 1)) kJ/mol",
                           subheadline: deltaH < 0 ? "放热反应" : (deltaH > 0 ? "吸热反应" : "热效应为零"),
                           steps: ["ΔH = 断键吸收的能量 - 成键放出的能量 = \(fmt(broken)) - \(fmt(formed)) = \(fixed(deltaH, 1)) kJ/mol。",
                                   "断键吸热、成键放热；哪边大决定吸放热。键能是平均值，估算结果与实测 ΔH 有偏差。",
                                   "盖斯定律：ΔH 只与始态、终态有关，可把目标方程式拆成已知方程式加减求得。"])
    }
}
