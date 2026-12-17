import Foundation
import SwiftUI

/// 本地状态：收藏模型/考点/公式、错题、答题记录、3D 显示偏好。
/// UserDefaults 持久化；JSON 导出/导入（合并为默认：集合取并集、
/// 数值取较大者；损坏数据报错且不破坏现有数据；不含任何账号信息）。
final class DataStore: ObservableObject {
    @Published var favoriteModels: Set<String> = []
    @Published var favoriteCheckpoints: Set<String> = []
    @Published var favoriteFormulas: Set<String> = []
    @Published var wrongQuestions: Set<String> = []
    @Published var answeredCount: Int = 0
    @Published var correctCount: Int = 0
    @Published var lastModelID: String = ""
    @AppStorage("showLabels") var showLabels: Bool = true
    @AppStorage("showAxes") var showAxes: Bool = true
    @AppStorage("fpsCap") var fpsCap: Int = 60
    @AppStorage("highQuality") var highQuality: Bool = false
    /// 外观三档：system 跟随系统 / light 浅色 / dark 深色（不锁暗色）
    @AppStorage("appearance") var appearance: String = "system"
    var colorScheme: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
    /// 60fps 封顶防发热（均衡档默认）
    var cappedFPS: Int { min(max(fpsCap, 30), 60) }

    private let defaults = UserDefaults.standard
    private enum Key {
        static let favModels = "mathx.favModels"
        static let favCheckpoints = "mathx.favCheckpoints"
        static let favFormulas = "mathx.favFormulas"
        static let wrong = "mathx.wrongQuestions"
        static let answered = "mathx.answeredCount"
        static let correct = "mathx.correctCount"
        static let lastModel = "mathx.lastModelID"
    }

    init() {
        favoriteModels = Set(defaults.stringArray(forKey: Key.favModels) ?? [])
        favoriteCheckpoints = Set(defaults.stringArray(forKey: Key.favCheckpoints) ?? [])
        favoriteFormulas = Set(defaults.stringArray(forKey: Key.favFormulas) ?? [])
        wrongQuestions = Set(defaults.stringArray(forKey: Key.wrong) ?? [])
        answeredCount = defaults.integer(forKey: Key.answered)
        correctCount = defaults.integer(forKey: Key.correct)
        lastModelID = defaults.string(forKey: Key.lastModel) ?? ""
    }

    private func save() {
        defaults.set(Array(favoriteModels), forKey: Key.favModels)
        defaults.set(Array(favoriteCheckpoints), forKey: Key.favCheckpoints)
        defaults.set(Array(favoriteFormulas), forKey: Key.favFormulas)
        defaults.set(Array(wrongQuestions), forKey: Key.wrong)
        defaults.set(answeredCount, forKey: Key.answered)
        defaults.set(correctCount, forKey: Key.correct)
        defaults.set(lastModelID, forKey: Key.lastModel)
    }

    func toggleModelFavorite(_ id: String) {
        if favoriteModels.contains(id) { favoriteModels.remove(id) }
        else { favoriteModels.insert(id) }
        save()
    }

    func toggleCheckpointFavorite(_ id: String) {
        if favoriteCheckpoints.contains(id) { favoriteCheckpoints.remove(id) }
        else { favoriteCheckpoints.insert(id) }
        save()
    }

    func toggleFormulaFavorite(_ id: String) {
        if favoriteFormulas.contains(id) { favoriteFormulas.remove(id) }
        else { favoriteFormulas.insert(id) }
        save()
    }

    func recordAnswer(questionID: String, correct: Bool) {
        answeredCount += 1
        if correct {
            correctCount += 1
            wrongQuestions.remove(questionID)
        } else {
            wrongQuestions.insert(questionID)
        }
        save()
    }

    func markVisited(modelID: String) {
        lastModelID = modelID
        save()
    }

    // MARK: JSON 备份

    struct Backup: Codable {
        var version: Int
        var favoriteModels: [String]
        var favoriteCheckpoints: [String]
        var favoriteFormulas: [String]
        var wrongQuestions: [String]
        var answeredCount: Int
        var correctCount: Int
        var lastModelID: String
    }

    func exportJSON() -> String {
        let backup = Backup(version: 1,
                            favoriteModels: Array(favoriteModels).sorted(),
                            favoriteCheckpoints: Array(favoriteCheckpoints).sorted(),
                            favoriteFormulas: Array(favoriteFormulas).sorted(),
                            wrongQuestions: Array(wrongQuestions).sorted(),
                            answeredCount: answeredCount,
                            correctCount: correctCount,
                            lastModelID: lastModelID)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(backup),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    /// 导入合并：集合取并集去重、计数取较大者。失败返回错误说明且不改动现有数据。
    func importJSON(_ text: String) -> String? {
        guard let data = text.data(using: .utf8),
              let backup = try? JSONDecoder().decode(Backup.self, from: data) else {
            return "JSON 格式不正确，未做任何改动。"
        }
        guard backup.version == 1 else {
            return "备份版本不兼容（version = \(backup.version)），未做任何改动。"
        }
        favoriteModels.formUnion(backup.favoriteModels)
        favoriteCheckpoints.formUnion(backup.favoriteCheckpoints)
        favoriteFormulas.formUnion(backup.favoriteFormulas)
        wrongQuestions.formUnion(backup.wrongQuestions)
        answeredCount = max(answeredCount, backup.answeredCount)
        correctCount = max(correctCount, backup.correctCount)
        if lastModelID.isEmpty { lastModelID = backup.lastModelID }
        save()
        return nil
    }
}
