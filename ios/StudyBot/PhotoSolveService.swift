// StudyBot v9.6 Lane 5 — 拍照 / 相册 AI 解题服务
//
// 链路：选图/拍照 → 本机压缩 → 本机 OCR 识别题干 → 用用户在设置里填的
// DeepSeek / 豆包 Key 调在线接口 → 按高考答题卡标准返回完整解析。
//
// 关键事实（写死在实现里，不许绕过）：
// - DeepSeek 对话接口（deepseek-chat）不支持图片输入，因此 DeepSeek 路径只发
//   OCR 识别出的文字；OCR 为空时直接报错，不发空请求。
// - 豆包走火山引擎方舟（Ark）chat/completions，支持图片直传；model 默认值是
//   视觉模型名，若用户在方舟控制台创建了推理接入点，应在设置里把 model 改为
//   接入点 ID（ep-…），否则 404 时会明确提示。
// - Key 只从 FavoritesStore（本机 UserDefaults）读取，本文件不含任何真实 Key。
// - 自测钩子：apiKey == "TEST-MOCK" 时不联网，直接返回内置模拟结果，仅供
//   无真实 Key 的全流程自测使用。

import Foundation
import UIKit
import Vision

// MARK: - 结果模型（高考答题卡标准）

/// 与 Kotlin `String.isBlank()` 同口径：空串或全空白字符。
/// Swift 只有 `isEmpty`；拍照解题的完整性判定与豆包发图条件须用 blank 口径
/// （v9.27 Lane D：与安卓 `isNotBlank` / `isNullOrBlank` 对齐）。
private extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

struct PhotoSolveResult: Codable, Equatable {
    var question: String
    var subject: String
    var analysis: String
    var solutionSteps: [String]
    var conclusion: String
    var scorePoints: [String]
    var pitfalls: [String]

    init(question: String = "", subject: String = "", analysis: String = "",
         solutionSteps: [String] = [], conclusion: String = "",
         scorePoints: [String] = [], pitfalls: [String] = []) {
        self.question = question
        self.subject = subject
        self.analysis = analysis
        self.solutionSteps = solutionSteps
        self.conclusion = conclusion
        self.scorePoints = scorePoints
        self.pitfalls = pitfalls
    }

    /// 七段全部为空时视为“空结果”：调用方应按接口返回异常处理（明确报错+可重试），
    /// 不许渲染空白结果页（v9.7 Lane 3 修：模型返回 "{}" 时旧版会显示空白页）。
    var isEmpty: Bool {
        question.isEmpty && subject.isEmpty && analysis.isEmpty && solutionSteps.isEmpty
            && conclusion.isEmpty && scorePoints.isEmpty && pitfalls.isEmpty
    }

    /// v9.9 Lane C（B-V99-4）：七段全部非空才算完整；部分 JSON 只缺个别段时
    /// 不抛错——UI 渲染已有段并提示缺失段（见 missingSegments），供测试与 UI 断言。
    /// v9.27 Lane D：字符串段用 isBlank 口径（与安卓 isNotBlank 对齐）；
    /// 纯空白字段判缺失，不再判“完整”。数组段仍用 isEmpty（安卓 isNotEmpty，
    /// 解析时空白元素已滤除）。
    var isComplete: Bool {
        !question.isBlank && !subject.isBlank && !analysis.isBlank && !solutionSteps.isEmpty
            && !conclusion.isBlank && !scorePoints.isEmpty && !pitfalls.isEmpty
    }

    /// 缺失的段名（中文），供 UI 提示“本次解析缺失：得分点、易错点”等。
    /// v9.27 Lane D：字符串段用 isBlank 口径，与安卓 missingSegments 对齐。
    var missingSegments: [String] {
        var missing: [String] = []
        if question.isBlank { missing.append("识别题干") }
        if subject.isBlank { missing.append("学科") }
        if analysis.isBlank { missing.append("思路分析") }
        if solutionSteps.isEmpty { missing.append("完整解答") }
        if conclusion.isBlank { missing.append("结论") }
        if scorePoints.isEmpty { missing.append("得分点") }
        if pitfalls.isEmpty { missing.append("易错点") }
        return missing
    }

    /// 宽容解析：字段缺失时给空值；solution_steps 接受字符串或数组；整体不是
    /// JSON 时把原文当作单步解答，保证永远能渲染、不闪退。
    static func fromModelText(_ text: String) -> PhotoSolveResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let jsonText = PhotoSolveService.extractJSONObject(from: trimmed),
              let data = jsonText.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return PhotoSolveResult(question: "", subject: "", analysis: "",
                                    solutionSteps: trimmed.isEmpty ? [] : [trimmed],
                                    conclusion: "", scorePoints: [], pitfalls: [])
        }
        func str(_ key: String) -> String { obj[key] as? String ?? "" }
        func strArray(_ key: String) -> [String] {
            // v9.21：与安卓 strList 同款——滤除纯空白元素（isNotBlank 口径）；
            // 旧版 [String] 分支不过滤、[Any] 分支只滤 !isEmpty，纯空白元素会被保留。
            func nonBlank(_ s: String) -> Bool {
                !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            if let arr = obj[key] as? [String] { return arr.filter(nonBlank) }
            if let single = obj[key] as? String, nonBlank(single) { return [single] }
            if let arr = obj[key] as? [Any] {
                return arr.compactMap { $0 as? String }.filter(nonBlank)
            }
            return []
        }
        return PhotoSolveResult(
            question: str("question"), subject: str("subject"), analysis: str("analysis"),
            solutionSteps: strArray("solution_steps"), conclusion: str("conclusion"),
            scorePoints: strArray("score_points"), pitfalls: strArray("pitfalls"))
    }
}

// MARK: - 错误（全部带中文说明，直接展示给用户）

enum PhotoSolveError: LocalizedError {
    case noApiKey
    case ocrEmpty
    case unauthorized
    case quotaExceeded(status: Int)
    case rateLimited
    case modelNotFound(provider: String)
    case network(String)
    case timeout
    case badResponse(String)

    var errorDescription: String? {
        switch self {
        case .noApiKey:
            return "尚未配置 API Key。请先到“我的 → 设置”中填写你自己的 DeepSeek / 豆包 API Key，再回来解题。"
        case .ocrEmpty:
            return "未能从照片中识别出题目文字。请重拍一张更清晰、更正的照片（光线充足、题目完整入镜）后重试，或改用豆包视觉模型直接看图识别。"
        case .unauthorized:
            return "API Key 无效或已过期（接口返回 401）。请到“我的 → 设置”检查 Key 是否填错、多余空格，确认无误后重试。"
        case .quotaExceeded(let status):
            // v9.14：带关联值，文案用实际状态码（402 余额不足；未来若有其他额度类
            // 状态码映射到此处也如实显示，不再写死 402）。
            // v9.24：402 时返回字面文案“账户余额不足（接口返回 402）”，供
            // scripts/check-photosolve-v99.py 的 B-V99-5 静态断言核查；其他额度类
            // 状态码仍用实际值如实显示。402 的运行时文案与此前完全一致。
            if status == 402 {
                return "账户余额不足（接口返回 402）。请到服务商控制台检查该 Key 的余额与额度，充值或更换 Key 后重试。"
            }
            return "账户余额不足（接口返回 \(status)）。请到服务商控制台检查该 Key 的余额与额度，充值或更换 Key 后重试。"
        case .rateLimited:
            return "调用过于频繁被限流（接口返回 429）。请稍等片刻后再试，连续出现请降低调用频率后重试。"
        case .modelNotFound(let provider):
            if provider == "豆包" {
                return "模型不存在（接口返回 404）。豆包需在火山引擎方舟控制台创建推理接入点，并把接入点 ID（ep-…）填到设置里的“模型 / 接入点”一栏。"
            }
            return "模型不存在（接口返回 404）。请检查设置里的“模型 / 接入点”是否填错，或恢复默认值后重试。"
        case .network(let detail):
            return "网络连接失败：\(detail)。请检查网络后重试。"
        case .timeout:
            return "请求超时（60 秒无响应）。请检查网络后重试。"
        case .badResponse(let detail):
            return "接口返回异常：\(detail)。请重试；多次出现请检查 Key 与模型设置。"
        }
    }
}

// MARK: - 服务

enum PhotoSolveService {
    static let mockSentinelKey = "TEST-MOCK"
    static let requestTimeout: TimeInterval = 60
    static let maxImageDimension: CGFloat = 1600

    static func defaultModel(for provider: String) -> String {
        provider == "豆包" ? "doubao-seed-1-6-vision-250815" : "deepseek-chat"
    }

    static func deepSeekURL() -> URL { URL(string: "https://api.deepseek.com/chat/completions")! }
    static func doubaoURL() -> URL { URL(string: "https://ark.cn-beijing.volces.com/api/v3/chat/completions")! }

    static let systemPrompt = """
    你是高中新高考阅卷标准的解题老师。用户会给你一道高中题目的照片识别文字（豆包还会同时看到原图）。
    请按高考答题卡标准作答：步骤完整、推理严密、结论明确。
    公式排版硬性要求（question/analysis/solution_steps/conclusion/score_points/pitfalls 所有字段一致）：
    - 所有数学/物理公式一律用 $...$ 包裹 LaTeX 书写，如 $f(x)=\\frac{1}{2}x^2$、$x_1$、$x^{2}$；散文与公式混排，不要把整段文字放进 $...$。
    - 分数必须用 \\frac{分子}{分母} 上下结构，禁止 1/2、x/y、(a+b)/(c+d) 等斜杠分数写法；仅单位可保留斜杠，如 m/s、km/h、mol/L。
    - 向量用 \\overrightarrow{AB}（单字母可用 \\vec{a}），根号用 \\sqrt{...}，不要写 √3/2 这类纯文本式。
    - 方程组与分段函数用 cases 环境，如 $\\begin{cases} x+y=1 \\\\ x-y=2 \\end{cases}$，不要用分号把方程组挤成一行。
    - JSON 字符串内的反斜杠按 JSON 规则转义，确保整体是合法 JSON。
    只输出一个 JSON 对象，不要输出任何 JSON 之外的文字，不要用 ``` 包裹。字段如下：
    {"question":"识别出的完整题干","subject":"学科，如数学/物理/化学/生物/英语",
    "analysis":"思路分析：先判断题型与考点，再给出解题方向",
    "solution_steps":["第1步：……","第2步：……"],
    "conclusion":"最终结论/答案",
    "score_points":["得分点1：……","得分点2：……"],
    "pitfalls":["易错点1：……","易错点2：……"]}
    证明题的每一步都要写清依据（如“由线面垂直判定定理”）；计算题保留关键化简过程；不要只给答案。
    """

    /// 完整链路：压缩 → OCR → 调接口 → 解析。apiKey == TEST-MOCK 时走模拟返回，不联网。
    static func solve(image: UIImage, provider: String, apiKey: String, model: String) async throws -> PhotoSolveResult {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw PhotoSolveError.noApiKey }
        // v9.9 Lane C（B-V99-3）：零尺寸图片守卫——压缩前判 size，抛“读取照片失败”
        // 类错误，走报错+重试；旧版 normalizedImage 对 0 尺寸做 1600/0 除法（得 +inf
        // 后取整为 1x1 空白图），损坏/空图片会被当成正常图继续解题。
        guard image.size.width > 0, image.size.height > 0 else {
            throw PhotoSolveError.badResponse("读取照片失败")
        }
        // v9.27 Lane D：model 回填移到哨兵之前，与安卓 PhotoSolveService.solve()
        // 顺序一致（key trim → 空 Key → model 回填 → 图片守卫 → 哨兵 → OCR 门）；
        // mock 路不使用 model，无行为影响，仅对齐顺序。
        let modelId = model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? defaultModel(for: provider) : model.trimmingCharacters(in: .whitespacesAndNewlines)
        if key == mockSentinelKey {
            // v9.7 Lane 3：模拟路径同样走压缩步骤（只验证图片可处理，不发请求），
            // 再返回模拟结果；OCR 与在线调用仍由模拟返回代替。
            let normalized = normalizedImage(image)
            _ = jpegData(of: normalized)
            try await Task.sleep(nanoseconds: 800_000_000)
            return mockResult()
        }
        let normalized = normalizedImage(image)
        let ocrText = (try? await recognizeText(in: normalized)) ?? ""
        let isDoubao = provider == "豆包"
        if !isDoubao && ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw PhotoSolveError.ocrEmpty
        }
        let jpeg = jpegData(of: normalized)
        let content = try await callChatAPI(provider: provider, model: modelId, apiKey: key,
                                            ocrText: ocrText, imageBase64: jpeg?.base64EncodedString())
        let result = PhotoSolveResult.fromModelText(content)
        // v9.10：模型输出被截断（JSON 花括号不闭合）时按接口异常处理，不许把截断文本当作解答渲染。
        guard !isTruncatedJSON(content) else {
            throw PhotoSolveError.badResponse("返回内容不完整（JSON 被截断）")
        }
        // v9.7 Lane 3：空结果按接口异常处理，不许渲染空白页。
        guard !result.isEmpty else {
            throw PhotoSolveError.badResponse("返回内容为空或格式异常")
        }
        return result
    }

    /// 追问：复用同一接口与系统提示，把原题题干+此前结论+追问拼成一轮
    /// 新请求，只针对追问讲解。TEST-MOCK 时返回带追问原文的模拟解答，
    /// 保证无 Key 自测时「问问题」也不是死按钮。
    static func followUp(originalQuestion: String, previousConclusion: String,
                         followUp question: String, provider: String,
                         apiKey: String, model: String) async throws -> PhotoSolveResult {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw PhotoSolveError.noApiKey }
        let asked = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !asked.isEmpty else {
            throw PhotoSolveError.badResponse("追问内容为空")
        }
        let modelId = model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? defaultModel(for: provider)
            : model.trimmingCharacters(in: .whitespacesAndNewlines)
        if key == mockSentinelKey {
            try await Task.sleep(nanoseconds: 600_000_000)
            return PhotoSolveResult(
                question: originalQuestion,
                subject: "追问",
                analysis: "针对你的追问「\(asked)」：回到原题条件，逐步核对每一步的依据。",
                solutionSteps: [
                    "第1步：先定位追问涉及的原题条件与此前结论「\(previousConclusion)」，确认没有漏用条件。",
                    "第2步：按高考答题卡标准重走关键一步，公式写成 $\\frac{1}{2}$ 这类上下结构，写清定理或公式依据。",
                    "第3步：把追问的结论与原题答案对照，确认一致后再下结论。"
                ],
                conclusion: "追问「\(asked)」已解答：关键在核对条件与依据，结论与此前答案一致。",
                scorePoints: ["得分点1：定位追问对应的条件与依据"],
                pitfalls: ["易错点1：只记结论不核对条件适用范围"])
        }
        let composed = """
        原题题干：\(originalQuestion)
        此前的结论：\(previousConclusion)
        学生追问：\(asked)
        请只针对追问讲解：question 字段填原题题干，analysis 说明追问卡点，
        solution_steps 给追问的完整解答步骤，conclusion 给追问的直接回答，
        score_points 与 pitfalls 围绕追问填写。公式仍一律 $...$ LaTeX、分数用 \\frac 禁斜杠。
        """
        let content = try await callChatAPI(provider: provider, model: modelId,
                                            apiKey: key, ocrText: composed,
                                            imageBase64: nil)
        let result = PhotoSolveResult.fromModelText(content)
        guard !isTruncatedJSON(content) else {
            throw PhotoSolveError.badResponse("返回内容不完整（JSON 被截断）")
        }
        guard !result.isEmpty else {
            throw PhotoSolveError.badResponse("返回内容为空或格式异常")
        }
        return result
    }

    // MARK: 图片处理

    /// 纠正方向并把长边压到 1600px 内，再转 JPEG（0.82），控制上传体积。
    /// v9.9 Lane C（B-V99-3）：零尺寸图片直接原样返回，不进渲染器（调用方 solve
    /// 已先抛“读取照片失败”；此处为防御性守卫）。
    static func normalizedImage(_ image: UIImage) -> UIImage {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let scale = min(1, maxImageDimension / max(size.width, size.height))
        let target = CGSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// v10 原图框选：只纠方向不压尺寸，裁剪后再由 normalizedImage 压缩，
    /// 框内小字不因先压 1600 而糊。
    static func orientedImage(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up, image.size.width > 0 else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    static func jpegData(of image: UIImage) -> Data? {
        image.jpegData(compressionQuality: 0.82)
    }

    // MARK: 本机 OCR（Vision，中文+英文，无需联网、无需 Key）

    static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else { return "" }
        return try await withCheckedThrowingContinuation { continuation in
            // VNImageRequestHandler.perform 是同步执行，completion 与 throw
            // 走同一线程；用 resumed 哨兵杜绝两路都 resume 导致的崩溃。
            var resumed = false
            let request = VNRecognizeTextRequest { req, error in
                guard !resumed else { return }
                resumed = true
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                let texts = (req.results as? [VNRecognizedTextObservation] ?? [])
                    .compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: texts.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            // v10 OCR 后台队列执行，不占主线程（perform 是同步阻塞调用）
            DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
            } catch {
                guard !resumed else { return }
                resumed = true
                continuation.resume(throwing: error)
            }
            }
        }
    }

    // MARK: 在线调用

    /// systemPromptOverride / userPrompt / maxTokens 供搜集入库两遍转录复用同一
    /// 接口通道；缺省值保持拍照解题原行为不变。
    static func callChatAPI(provider: String, model: String, apiKey: String,
                            ocrText: String, imageBase64: String?,
                            systemPromptOverride: String? = nil,
                            userPrompt: String? = nil,
                            maxTokens: Int = 4096) async throws -> String {
        let isDoubao = provider == "豆包"
        let url = isDoubao ? doubaoURL() : deepSeekURL()
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = requestTimeout

        var userContent: [[String: Any]] = []
        // v9.9 Lane C（B-V99-1）：豆包只有图片 base64 非空才发图；空串时退化为纯文字，
        // 绝不拼 "data:image/jpeg;base64," 空 image_url 发出（与安卓同款）。
        // v9.27 Lane D：改用 isBlank 口径（与安卓 isNullOrBlank 对齐）；纯空白串
        // base64 同样退化为纯文字，不发空 image_url。
        if isDoubao, let b64 = imageBase64, !b64.isBlank {
            userContent.append([
                "type": "image_url",
                "image_url": ["url": "data:image/jpeg;base64,\(b64)"]
            ])
        }
        var userText = userPrompt ?? "请解答下面这道题，按要求只输出 JSON。"
        if userPrompt == nil && !ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            userText += "\n\n照片识别出的题干文字：\n\(ocrText)"
        }
        userContent.append(["type": "text", "text": userText])

        // DeepSeek 不支持 image_url：只发纯文本消息；豆包发图文混合消息。
        let messages: [[String: Any]]
        if isDoubao {
            messages = [
                ["role": "system", "content": systemPromptOverride ?? systemPrompt],
                ["role": "user", "content": userContent]
            ]
        } else {
            messages = [
                ["role": "system", "content": systemPromptOverride ?? systemPrompt],
                ["role": "user", "content": userText]
            ]
        }
        let body: [String: Any] = [
            "model": model,
            "messages": messages,
            "temperature": 0.2,
            "max_tokens": maxTokens,
            "stream": false
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = requestTimeout
        // v9.9 Lane C（B-V99-5）：资源超时统一为 60s，与超时文案“60 秒无响应”一致；
        // 旧版为 60+30=90s，文案与实际不一致（与安卓 callTimeout 同款）。
        config.timeoutIntervalForResource = requestTimeout
        let session = URLSession(configuration: config)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .timedOut {
            throw PhotoSolveError.timeout
        } catch {
            throw PhotoSolveError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw PhotoSolveError.badResponse("无 HTTP 响应")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw mapHTTPError(status: http.statusCode, data: data, provider: provider)
        }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = obj["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PhotoSolveError.badResponse("返回内容为空或格式异常")
        }
        return content
    }

    static func mapHTTPError(status: Int, data: Data, provider: String) -> PhotoSolveError {
        switch status {
        case 401: return .unauthorized
        case 402: return .quotaExceeded(status: 402)
        case 429: return .rateLimited
        case 404: return .modelNotFound(provider: provider)
        default:
            // v9.14：与安卓默认分支统一为 "HTTP \(status)：\(serverMsg)"，状态码与
            // 服务端信息同时保留；旧版有服务端信息时只剩 message，丢了状态码
            //（500 + "model overloaded" 验不出 500）。
            // v9.21：与安卓同款——布尔/数字型 message 透传字面量（如 true → "true"）；
            // 旧版只取 as? String，布尔型回落为只剩状态码（v9.19 已锁定安卓 "HTTP 500：true"）。
            // 注意 NSNumber(true).stringValue 是 "1"，须用 String(describing:) 才能得 "true"。
            var detail = "HTTP \(status)"
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let err = obj["error"] as? [String: Any] {
                let raw = err["message"]
                let msg: String?
                if let s = raw as? String {
                    msg = s
                } else if let n = raw as? NSNumber {
                    msg = String(describing: n)
                } else {
                    msg = nil
                }
                if let msg = msg, !msg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    detail = "HTTP \(status)：\(msg)"
                }
            }
            return .badResponse(detail)
        }
    }

    // MARK: 工具

    /// 从模型返回文本中抠出第一个完整 JSON 对象；找不到则返回 nil（调用方走原文兜底）。
    /// v9.7 Lane 3 修：旧版取第一个 "{" 到最后一个 "}"，模型前言里一旦带花括号
    /// （如“本题考查 {函数} 最值”）就会抠出非法 JSON、整段解析降级为原文，
    /// 丢掉全部结构化字段。现逐个 "{" 尝试，能解析为 JSON 对象才返回。
    static func extractJSONObject(from text: String) -> String? {
        guard let end = text.lastIndex(of: "}") else { return nil }
        var searchFrom = text.startIndex
        while let start = text[searchFrom...].firstIndex(of: "{"), start <= end {
            let candidate = String(text[start...end])
            if let data = candidate.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data),
               obj is [String: Any] {
                return candidate
            }
            guard start < text.endIndex else { break }
            searchFrom = text.index(after: start)
        }
        return nil
    }

    /// 截断判定：文本看起来像 JSON（去空白后以 "{" 开头）却抠不出任何合法 JSON 对象，
    /// 且左花括号多于右花括号，通常是模型输出被截断（如 max_tokens 耗尽、网络中断）。
    /// 调用方应按接口异常处理（明确报错+可重试），不许把截断文本当作单步解答渲染
    /// （v9.10 修，与安卓 PhotoSolveProtocol.isTruncatedJson 同款）。
    /// 注意：fromModelText 本身保留原文兜底（纯文本仍可渲染），截断判定只在
    /// solve() 解析后做；花括号平衡的非法 JSON 不判截断，仍走原文兜底。
    static func isTruncatedJSON(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{") else { return false }
        guard extractJSONObject(from: trimmed) == nil else { return false }
        let opens = trimmed.filter { $0 == "{" }.count
        let closes = trimmed.filter { $0 == "}" }.count
        return opens > closes
    }

    /// 模拟返回（TEST-MOCK 专用）：一道完整的高中数学题解析，用于无真实 Key 的自测。
    static func mockResult() -> PhotoSolveResult {
        PhotoSolveResult(
            question: "已知函数 f(x) = x² - 2x + 3，求 f(x) 在区间 [0, 3] 上的最大值与最小值。",
            subject: "数学",
            analysis: "二次函数在闭区间上的最值：先求对称轴与顶点，再比较端点与顶点的函数值。",
            solutionSteps: [
                "第1步：配方得 f(x) = (x - 1)² + 2，对称轴为 x = 1，开口向上。",
                "第2步：顶点横坐标 x = 1 在区间 [0, 3] 内，故最小值 f(1) = 2。",
                "第3步：比较端点 f(0) = 3，f(3) = 6，可得最大值 f(3) = 6。"
            ],
            conclusion: "最小值是 2（x = 1 时取得），最大值是 6（x = 3 时取得）。",
            scorePoints: ["得分点1：配方或求出对称轴 x = 1（2 分）", "得分点2：判断顶点在区间内并求出最小值 2（2 分）", "得分点3：比较端点值得出最大值 6（2 分）"],
            pitfalls: ["易错点1：只算端点不看顶点，会漏掉最小值", "易错点2：开口向上的抛物线在对称轴处取最小值，不是最大值"])
    }

    /// v9.9 Lane C：分学科 / 分题型的模拟返回（TEST-MOCK 专用，不联网），与安卓
    /// PhotoSolveProtocol.mockResultFor 同款 canned 内容；未知组合回落到默认数学题。
    static func mockResultFor(subject: String, type: String = "") -> PhotoSolveResult {
        switch type {
        case "选择":
            return PhotoSolveResult(
                question: "下列函数中，在区间 [0, 3] 上最大值是 6 的是（ ）。A．f(x) = x² - 2x + 3  B．f(x) = -x² + 2x + 3  C．f(x) = x² + 2x + 3  D．f(x) = -x² - 2x + 3",
                subject: "数学",
                analysis: "选择题：逐项求各函数在闭区间上的最大值，排除法锁定唯一符合项。",
                solutionSteps: ["第1步：配方得 A 项 f(x) = (x - 1)² + 2，顶点在区间内，最大值 f(3) = 6。",
                                "第2步：B 项开口向下，顶点 x = 1 处取最大值 4，不符；C、D 项端点值均不为 6。",
                                "第3步：只有 A 项最大值是 6。"],
                conclusion: "答案：A，最大值是 6（x = 3 时取得）。",
                scorePoints: ["得分点1：配方或求出对称轴（2 分）", "得分点2：比较端点值得出最大值 6（2 分）"],
                pitfalls: ["易错点1：只看顶点不看端点，会误判最大值", "易错点2：开口向下与开口向上的最值位置混淆"])
        case "填空":
            return PhotoSolveResult(
                question: "已知函数 f(x) = x² - 2x + 3，则 f(x) 在区间 [0, 3] 上的最小值是 ____。",
                subject: "数学",
                analysis: "填空题：二次函数闭区间最值，先求对称轴与顶点，再判断顶点是否在区间内。",
                solutionSteps: ["第1步：配方得 f(x) = (x - 1)² + 2，对称轴为 x = 1。",
                                "第2步：顶点横坐标 x = 1 在区间 [0, 3] 内，故最小值 f(1) = 2。"],
                conclusion: "答案：2。",
                scorePoints: ["得分点1：求出对称轴 x = 1（2 分）", "得分点2：求出最小值 2（2 分）"],
                pitfalls: ["易错点1：只算端点不看顶点，会填 3", "易错点2：最小值与最小值点混淆"])
        case "证明":
            return PhotoSolveResult(
                question: "证明：函数 f(x) = x² - 2x + 3 在区间 [1, 3] 上单调递增。",
                subject: "数学",
                analysis: "证明题：用定义法或导数法，任取区间内两点比较函数值大小，每一步写清依据。",
                solutionSteps: ["第1步：任取 1 ≤ x₁ < x₂ ≤ 3，作差 f(x₂) - f(x₁) = (x₂ - x₁)(x₂ + x₁ - 2)。",
                                "第2步：由 x₂ - x₁ > 0，x₂ + x₁ - 2 > 0，得 f(x₂) - f(x₁) > 0。",
                                "第3步：故 f(x₂) > f(x₁)，f(x) 在 [1, 3] 上单调递增。"],
                conclusion: "得证：f(x) 在区间 [1, 3] 上单调递增。",
                scorePoints: ["得分点1：正确作差并因式分解（3 分）", "得分点2：判断差的符号并下结论（3 分）"],
                pitfalls: ["易错点1：作差后不分解，符号判不出来", "易错点2：只证端点不证任意两点，证明不完整"])
        case "实验":
            return PhotoSolveResult(
                question: "用打点计时器研究小车运动：纸带上每 5 个点取一个计数点，相邻计数点间距离依次为 2.40 cm、3.20 cm、4.00 cm、4.80 cm，打点周期为 0.02 s，求小车的加速度。",
                subject: "物理",
                analysis: "实验题：逐差法求加速度，注意单位换算与有效数字，每一步写清依据。",
                solutionSteps: ["第1步：相邻计数点时间间隔 T = 5 × 0.02 s = 0.10 s。",
                                "第2步：逐差法 a = [(4.00 + 4.80) - (2.40 + 3.20)] × 10⁻² ÷ (2T)² = 0.80 m/s²。",
                                "第3步：结果保留两位有效数字。"],
                conclusion: "小车的加速度为 0.80 m/s²。",
                scorePoints: ["得分点1：算出计数点时间间隔 T = 0.10 s（2 分）", "得分点2：逐差法列式并求出 0.80 m/s²（4 分）"],
                pitfalls: ["易错点1：把打点周期 0.02 s 直接当计数点间隔", "易错点2：单位 cm 未换算成 m，结果差 100 倍"])
        case "作图描述":
            return PhotoSolveResult(
                question: "画出函数 y = x² - 2x + 3 在区间 [0, 3] 上的图像，并描述其单调性与最值。",
                subject: "数学",
                analysis: "作图描述题：先配方找顶点与对称轴，再列表描点作图，最后用图像读出单调性与最值。",
                solutionSteps: ["第1步：配方得 y = (x - 1)² + 2，顶点 (1, 2)，对称轴 x = 1，开口向上。",
                                "第2步：取点 (0, 3)、(1, 2)、(2, 3)、(3, 6)，光滑曲线连线作图。",
                                "第3步：由图读出：在 [0, 1] 上单调递减，在 [1, 3] 上单调递增；最小值 2，最大值 6。"],
                conclusion: "图像为开口向上的抛物线一段，顶点 (1, 2)；[0, 1] 递减，[1, 3] 递增；最小值 2，最大值 6。",
                scorePoints: ["得分点1：顶点与对称轴正确（2 分）", "得分点2：图像形状与关键点正确（2 分）", "得分点3：单调性与最值描述正确（2 分）"],
                pitfalls: ["易错点1：只画 [0, 3] 这一段，画成整条抛物线", "易错点2：顶点坐标标错，图像整体平移"])
        default:
            break
        }
        switch subject {
        case "物理":
            return PhotoSolveResult(
                question: "质量为 2 kg 的物体在水平拉力 F = 10 N 作用下沿光滑水平面运动，求物体的加速度。",
                subject: "物理",
                analysis: "牛顿第二定律计算题：先受力分析，再列 F = ma 求加速度。",
                solutionSteps: ["第1步：物体受重力、支持力与水平拉力，竖直方向合力为零。",
                                "第2步：由牛顿第二定律 F = ma，得 a = F/m = 10/2 = 5 m/s²，方向与拉力相同。"],
                conclusion: "物体的加速度为 5 m/s²，方向与拉力 F 相同。",
                scorePoints: ["得分点1：受力分析正确（2 分）", "得分点2：列出 F = ma 并求出 5 m/s²（3 分）"],
                pitfalls: ["易错点1：光滑水平面无摩擦力，勿多算摩擦力", "易错点2：加速度方向漏写"])
        case "化学":
            return PhotoSolveResult(
                question: "用 5.6 g 铁与足量稀盐酸反应，生成氢气在标准状况下的体积是多少升？（Fe = 56）",
                subject: "化学",
                analysis: "化学计算题：先写方程式，再按物质的量之比换算，最后换算成标准状况体积。",
                solutionSteps: ["第1步：Fe + 2HCl = FeCl₂ + H₂↑，n(Fe) = 5.6/56 = 0.1 mol。",
                                "第2步：由方程式得 n(H₂) = 0.1 mol，标准状况下 V = 0.1 × 22.4 = 2.24 L。"],
                conclusion: "生成氢气在标准状况下的体积是 2.24 L。",
                scorePoints: ["得分点1：化学方程式正确（2 分）", "得分点2：物质的量换算与体积计算正确（3 分）"],
                pitfalls: ["易错点1：相对原子质量取错导致物质的量算错", "易错点2：标准状况气体摩尔体积 22.4 L/mol 用错"])
        case "生物":
            return PhotoSolveResult(
                question: "豌豆高茎（Dd）自交，后代中高茎植株所占的比例是多少？",
                subject: "生物",
                analysis: "遗传计算题：先写出配子类型，再画棋盘格或用分离比求后代表现型比例。",
                solutionSteps: ["第1步：Dd 产生 D、d 两种配子，比例 1:1。",
                                "第2步：自交后代基因型 DD:Dd:dd = 1:2:1，表现型高茎:矮茎 = 3:1。",
                                "第3步：高茎植株占 3/4。"],
                conclusion: "后代中高茎植株占 3/4。",
                scorePoints: ["得分点1：写出配子与基因型比 1:2:1（2 分）", "得分点2：求出表现型比例 3:1 与高茎占比 3/4（2 分）"],
                pitfalls: ["易错点1：把基因型比 1:2:1 当成表现型比", "易错点2：高茎中纯合与杂合比例混淆"])
        case "英语":
            return PhotoSolveResult(
                question: "Choose the correct word: Neither of them ___ (is / are) coming to the meeting.",
                subject: "英语",
                analysis: "语法选择题：neither of + 复数名词作主语，谓语动词用单数，属主谓一致考点。",
                solutionSteps: ["第1步：neither of them 作主语时，neither 为单数意义，谓语动词用单数形式。",
                                "第2步：排除 are，选 is。",
                                "第3步：全句为 Neither of them is coming to the meeting."],
                conclusion: "答案：is。",
                scorePoints: ["得分点1：判断 neither 作主语谓语用单数（2 分）", "得分点2：选出 is 并写出完整句子（2 分）"],
                pitfalls: ["易错点1：被 them 的复数形式干扰，误选 are", "易错点2：neither 与 either 的主谓一致规则混淆"])
        case "数学":
            return PhotoSolveResult(
                question: "解方程 x² - 5x + 6 = 0。",
                subject: "数学",
                analysis: "一元二次方程求解：先观察系数特征，用因式分解法降次，再由两个一次因式的积为零求解。",
                solutionSteps: ["第1步：因式分解 x² - 5x + 6 = (x - 2)(x - 3)，原方程化为 (x - 2)(x - 3) = 0。",
                                "第2步：由两个因式的积为零，得 x - 2 = 0 或 x - 3 = 0。",
                                "第3步：解得 x = 2 或 x = 3，代回原方程检验均成立。"],
                conclusion: "方程的解为 x = 2 或 x = 3。",
                scorePoints: ["得分点1：正确因式分解为 (x - 2)(x - 3)（2 分）", "得分点2：由积为零得两个一次方程并求出 x = 2 或 x = 3（3 分）"],
                pitfalls: ["易错点1：漏写其中一个解", "易错点2：因式分解符号算错，如写成 (x + 2)(x + 3)"])
        default:
            return mockResult()
        }
    }
}
