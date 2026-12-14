// StudyBot Mac — 数据模型（对应 iOS 端 Models.swift 与 Bundle 内 JSON 的实际结构）
// 题库：exercise-packs/ 15 包 8996 道 + vector-bank.json 119 道 = 9115 道，全部随包离线。

import Foundation

// MARK: - 复习目录 review-catalog.json

struct CatalogData: Decodable {
    var subjects: [String: String]
    var modules: [ReviewModule]
}

struct ReviewModule: Decodable, Identifiable, Hashable {
    var id: Int
    var subject: String
    var name: String
    var chapter: String
    var chapterGroup: String
    var frequency: String?
    var keywords: String?
    var formulas: [String]
    var points: [CatalogPoint]
}

struct CatalogPoint: Decodable, Hashable {
    var name: String
    var note: String?
}

// MARK: - 公式库 formulas.json

struct FormulaFile: Decodable {
    var formulas: [FormulaItem]
}

struct FormulaItem: Decodable, Identifiable, Hashable {
    var id: String
    var subject: String
    var topic: String
    var name: String
    var latex: String
    var cond: String?
    var note: String?
    var grade: String?
}

// MARK: - 题库清单 question-manifest.json

struct QuestionManifest: Decodable {
    var builtin: [ManifestPack]
    var downloadable: [ManifestPack]
    var totalStructured: Int?
}

struct ManifestPack: Decodable, Identifiable, Hashable {
    var id: String
    var title: String
    var subject: String?
    var chapter: String?
    var count: Int?
    var file: String?
    var bytes: Int?
    var downloadUrl: String?
}

// MARK: - 题目（exercise-packs/*.json 与 vector-bank.json 同形）
// figure 数据里既有单图字符串也有多图数组，容错解码，绝不因单题字段形态拖垮整包。

struct PackQuestion: Decodable, Identifiable, Hashable {
    var id: String
    var subject: String
    var chapter: String
    var type: String
    var stem: String
    var options: [String]
    var answer: String
    var analysis: String
    var source: String?
    var setTitle: String?
    var figure: String?

    enum CodingKeys: String, CodingKey {
        case id, subject, chapter, type, stem, options, answer, analysis, source, setTitle, figure
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        subject = try c.decodeIfPresent(String.self, forKey: .subject) ?? ""
        chapter = try c.decodeIfPresent(String.self, forKey: .chapter) ?? ""
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? ""
        stem = try c.decodeIfPresent(String.self, forKey: .stem) ?? ""
        options = try c.decodeIfPresent([String].self, forKey: .options) ?? []
        answer = try c.decodeIfPresent(String.self, forKey: .answer) ?? ""
        analysis = try c.decodeIfPresent(String.self, forKey: .analysis) ?? ""
        source = try c.decodeIfPresent(String.self, forKey: .source)
        setTitle = try c.decodeIfPresent(String.self, forKey: .setTitle)
        if let s = try? c.decodeIfPresent(String.self, forKey: .figure) {
            figure = s
        } else if let list = try? c.decodeIfPresent([String].self, forKey: .figure) {
            figure = list.joined(separator: "\n")
        } else {
            figure = nil
        }
    }

    var isChoice: Bool { type.contains("单选") || type.contains("多选") }
    var hasFigure: Bool { !(figure ?? "").isEmpty }
}

/// 一个已加载的题库包（清单元数据 + 实测题目）
struct LoadedPack: Identifiable {
    var meta: ManifestPack
    var questions: [PackQuestion]
    var id: String { meta.id }
}

// MARK: - 演示目录 demo-packs/*.json（Mac 版只做目录检索，不渲染 3D 场景）

struct DemoParam: Decodable, Hashable {
    var k: String
    var label: String
    var min: Double
    var max: Double
    var step: Double
    var def: Double
}

struct DemoEntry: Decodable, Identifiable, Hashable {
    var id: String
    var kind: String
    var subject: String
    var grade: String?
    var name: String
    var kw: String?
    var desc: String?
    var formula: String?
    var point: String?
    var engine: String?
    var params: [DemoParam]?
    var aliases: [String]?

    var isTrue3D: Bool { engine == "scenekit" }
}

// MARK: - 文本清理（题干/解析里的 $...$ LaTeX 轻量去壳，保留可读文本）

func cleanMath(_ s: String) -> String {
    var t = s.replacingOccurrences(of: "$", with: "")
    let swaps: [(String, String)] = [
        ("\\dfrac", ""), ("\\frac", ""), ("\\sqrt", "√"), ("\\times", "×"),
        ("\\cdot", "·"), ("\\mu", "μ"), ("\\Omega", "Ω"), ("\\pi", "π"),
        ("\\alpha", "α"), ("\\beta", "β"), ("\\theta", "θ"), ("\\Delta", "Δ"),
        ("\\leq", "≤"), ("\\geq", "≥"), ("\\neq", "≠"), ("\\approx", "≈"),
        ("\\infty", "∞"), ("\\mathrm", ""), ("\\text", ""), ("\\,", " "),
        ("\\;", " "), ("\\ ", " "), ("\\left", ""), ("\\right", ""),
        ("\\vec", ""), ("\\overline", ""), ("\\hat", ""),
    ]
    for (a, b) in swaps { t = t.replacingOccurrences(of: a, with: b) }
    return t
}
