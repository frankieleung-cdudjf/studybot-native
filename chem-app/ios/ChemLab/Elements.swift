import Foundation

/// 内置 118 元素兜底表：chem-data.json 的 elements 为空/不全时，
/// 摩尔质量计算器与元素周期表仍可完整工作；真数据齐全时以真数据为准。
enum BuiltinElements {
    static let symbols: [String] = [
        "H","He","Li","Be","B","C","N","O","F","Ne",
        "Na","Mg","Al","Si","P","S","Cl","Ar",
        "K","Ca","Sc","Ti","V","Cr","Mn","Fe","Co","Ni","Cu","Zn",
        "Ga","Ge","As","Se","Br","Kr",
        "Rb","Sr","Y","Zr","Nb","Mo","Tc","Ru","Rh","Pd","Ag","Cd",
        "In","Sn","Sb","Te","I","Xe",
        "Cs","Ba","La","Ce","Pr","Nd","Pm","Sm","Eu","Gd","Tb","Dy",
        "Ho","Er","Tm","Yb","Lu","Hf","Ta","W","Re","Os","Ir","Pt",
        "Au","Hg","Tl","Pb","Bi","Po","At","Rn",
        "Fr","Ra","Ac","Th","Pa","U","Np","Pu","Am","Cm","Bk","Cf",
        "Es","Fm","Md","No","Lr","Rf","Db","Sg","Bh","Hs","Mt","Ds",
        "Rg","Cn","Nh","Fl","Mc","Lv","Ts","Og",
    ]

    static let names: [String] = [
        "氢","氦","锂","铍","硼","碳","氮","氧","氟","氖",
        "钠","镁","铝","硅","磷","硫","氯","氩",
        "钾","钙","钪","钛","钒","铬","锰","铁","钴","镍","铜","锌",
        "镓","锗","砷","硒","溴","氪",
        "铷","锶","钇","锆","铌","钼","锝","钌","铑","钯","银","镉",
        "铟","锡","锑","碲","碘","氙",
        "铯","钡","镧","铈","镨","钕","钷","钐","铕","钆","铽","镝",
        "钬","铒","铥","镱","镥","铪","钽","钨","铼","锇","铱","铂",
        "金","汞","铊","铅","铋","钋","砹","氡",
        "钫","镭","锕","钍","镤","铀","镎","钚","镅","锔","锫","锎",
        "锿","镄","钔","锘","铹","𬬻","𬭊","𬭳","𬭛","𬭶","䥑","𫟼",
        "𬬭","鿔","鉨","鈇","镆","鉝","鿬","鿫",
    ]

    /// 相对原子质量（常用值，高考计算口径）
    static let masses: [Double] = [
        1.008, 4.003, 6.94, 9.012, 10.81, 12.011, 14.007, 15.999, 18.998, 20.180,
        22.990, 24.305, 26.982, 28.085, 30.974, 32.06, 35.45, 39.948,
        39.098, 40.078, 44.956, 47.867, 50.942, 51.996, 54.938, 55.845,
        58.933, 58.693, 63.546, 65.38, 69.723, 72.630, 74.922, 78.971, 79.904, 83.798,
        85.468, 87.62, 88.906, 91.224, 92.906, 95.95, 98, 101.07, 102.91,
        106.42, 107.87, 112.41, 114.82, 118.71, 121.76, 127.60, 126.90, 131.29,
        132.91, 137.33, 138.91, 140.12, 140.91, 144.24, 145, 150.36, 151.96,
        157.25, 158.93, 162.50, 164.93, 167.26, 168.93, 173.05, 174.97, 178.49,
        180.95, 183.84, 186.21, 190.23, 192.22, 195.08, 196.97, 200.59, 204.38,
        207.2, 208.98, 209, 210, 222,
        223, 226, 227, 232.04, 231.04, 238.03, 237, 244, 243, 247, 247, 251,
        252, 257, 258, 259, 262, 267, 268, 269, 270, 277, 278, 281, 282, 285,
        286, 289, 290, 293, 294, 294,
    ]

    static func period(forZ z: Int) -> Int {
        switch z {
        case 1...2: return 1
        case 3...10: return 2
        case 11...18: return 3
        case 19...36: return 4
        case 37...54: return 5
        case 55...86: return 6
        default: return 7
        }
    }

    static func group(forZ z: Int) -> Int {
        if (57...71).contains(z) || (89...103).contains(z) { return 3 } // 镧/锕系占第 3 族位
        switch period(forZ: z) {
        case 1: return z == 1 ? 1 : 18
        case 2: return z <= 4 ? z - 2 : z + 8          // Li1 Be2 B13 … Ne18
        case 3: return z <= 12 ? z - 10 : z            // Na1 Mg2 Al13 … Ar18
        case 4: return z - 18                          // K1 … Kr18
        case 5: return z - 36                          // Rb1 … Xe18
        case 6: return z <= 56 ? z - 54 : z - 68       // Cs1 Ba2 Hf4 … Rn18
        default: return z <= 88 ? z - 86 : z - 100     // Fr1 Ra2 Rf4 … Og18
        }
    }

    static func category(forZ z: Int) -> String {
        if (57...71).contains(z) { return "镧系" }
        if (89...103).contains(z) { return "锕系" }
        let g = group(forZ: z)
        if z == 1 { return "非金属" }
        switch g {
        case 1: return "碱金属"
        case 2: return "碱土金属"
        case 3...12: return "过渡金属"
        case 17: return "卤素"
        case 18: return "稀有气体"
        default:
            if [5, 14, 32, 33, 51, 52].contains(z) { return "类金属" }
            if [6, 7, 8, 15, 16, 34].contains(z) { return "非金属" }
            return "主族金属"
        }
    }

    /// 按构造原理（能级交错顺序）生成的电子排布式，上标数字形式。
    static func electronConfig(forZ z: Int) -> String {
        let order: [(String, Int)] = [
            ("1s", 2), ("2s", 2), ("2p", 6), ("3s", 2), ("3p", 6),
            ("4s", 2), ("3d", 10), ("4p", 6), ("5s", 2), ("4d", 10),
            ("5p", 6), ("6s", 2), ("4f", 14), ("5d", 10), ("6p", 6),
            ("7s", 2), ("5f", 14), ("6d", 10), ("7p", 6),
        ]
        // 常见例外（半满/全满优先），保证高考常考元素排布正确
        let exceptions: [Int: String] = [
            24: "1s²2s²2p⁶3s²3p⁶4s¹3d⁵",                    // Cr
            29: "1s²2s²2p⁶3s²3p⁶4s¹3d¹⁰",                   // Cu
            42: "[Kr]5s¹4d⁵", 47: "[Kr]5s¹4d¹⁰",             // Mo Ag
            79: "[Xe]4f¹⁴5d¹⁰6s¹",                           // Au
        ]
        if let e = exceptions[z] { return e }
        var left = z
        var parts: [String] = []
        for (shell, cap) in order {
            if left <= 0 { break }
            let n = min(cap, left)
            parts.append(shell + superscript(n))
            left -= n
        }
        return parts.joined()
    }

    static func superscript(_ n: Int) -> String {
        let map: [Character: Character] = [
            "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
            "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹",
        ]
        return String(String(n).map { map[$0] ?? $0 })
    }

    static let all: [ElementItem] = (1...118).map { z in
        ElementItem(
            z: z,
            symbol: symbols[z - 1],
            name: names[z - 1],
            english: "",
            mass: masses[z - 1],
            group: group(forZ: z),
            period: period(forZ: z),
            category: category(forZ: z),
            electronConfig: electronConfig(forZ: z),
            properties: ""
        )
    }
}
