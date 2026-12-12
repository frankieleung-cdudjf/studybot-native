// StudyBot v9.6 Lane 5 — 拍照 / 相册 AI 解题协议（纯 Kotlin，不依赖 Android 类）
//
// 与 iOS PhotoSolveService.swift 同一份契约：
// - DeepSeek 对话接口（deepseek-chat）不支持图片输入，因此 DeepSeek 路径只发
//   OCR 识别出的文字；OCR 为空时直接报错，不发空请求。
// - 豆包走火山引擎方舟（Ark）chat/completions，支持图片直传；model 默认值是
//   视觉模型名，若用户在方舟控制台创建了推理接入点，应在设置里把 model 改为
//   接入点 ID（ep-…），否则 404 时会明确提示。
// - Key 只从 Store（本机 DataStore）读取，本文件不含任何真实 Key。
// - 自测钩子：apiKey == "TEST-MOCK" 时不联网，直接返回内置模拟结果，仅供
//   无真实 Key 的全流程自测使用。
// 本文件可在 JVM 单测中直接验证（见 PhotoSolveProtocolTest）。

package com.tifen.review.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import kotlinx.serialization.json.putJsonObject
import java.io.IOException
import java.io.InterruptedIOException

@Serializable
data class PhotoSolveResult(
    val question: String = "",
    val subject: String = "",
    val analysis: String = "",
    val solutionSteps: List<String> = emptyList(),
    val conclusion: String = "",
    val scorePoints: List<String> = emptyList(),
    val pitfalls: List<String> = emptyList()
) {
    /** 七段全部为空时视为“空结果”：调用方应按接口返回异常处理（明确报错+可重试），
     * 不许渲染空白结果页（v9.7 Lane 3 修：模型返回 "{}" 时旧版会显示空白页）。 */
    fun isEmpty(): Boolean = question.isEmpty() && subject.isEmpty() && analysis.isEmpty()
        && solutionSteps.isEmpty() && conclusion.isEmpty()
        && scorePoints.isEmpty() && pitfalls.isEmpty()

    /** v9.9 Lane C（B-V99-4）：七段全部非空才算完整；部分 JSON 只缺个别段时
     * 不抛错——UI 渲染已有段并提示缺失段（见 missingSegments），供测试与 UI 断言。 */
    fun isComplete(): Boolean = question.isNotBlank() && subject.isNotBlank()
        && analysis.isNotBlank() && solutionSteps.isNotEmpty()
        && conclusion.isNotBlank() && scorePoints.isNotEmpty() && pitfalls.isNotEmpty()

    /** 缺失的段名（中文），供 UI 提示“本次解析缺失：得分点、易错点”等。 */
    fun missingSegments(): List<String> {
        val missing = mutableListOf<String>()
        if (question.isBlank()) missing.add("识别题干")
        if (subject.isBlank()) missing.add("学科")
        if (analysis.isBlank()) missing.add("思路分析")
        if (solutionSteps.isEmpty()) missing.add("完整解答")
        if (conclusion.isBlank()) missing.add("结论")
        if (scorePoints.isEmpty()) missing.add("得分点")
        if (pitfalls.isEmpty()) missing.add("易错点")
        return missing
    }
}

class PhotoSolveException(message: String) : Exception(message)

// ---------- 纯协议逻辑：不依赖 Android 类，可在 JVM 单测中直接验证 ----------
object PhotoSolveProtocol {
    const val MOCK_SENTINEL_KEY = "TEST-MOCK"
    const val REQUEST_TIMEOUT_SECONDS = 60L
    const val MAX_IMAGE_DIMENSION = 1600

    fun defaultModel(provider: String): String =
        if (provider == "豆包") "doubao-seed-1-6-vision-250815" else "deepseek-chat"

    fun endpointUrl(provider: String): String =
        if (provider == "豆包") "https://ark.cn-beijing.volces.com/api/v3/chat/completions"
        else "https://api.deepseek.com/chat/completions"

    val systemPrompt: String = """
    你是高中新高考阅卷标准的解题老师。用户会给你一道高中题目的照片识别文字（豆包还会同时看到原图）。
    请按高考答题卡标准作答：步骤完整、推理严密、结论明确。
    公式排版（所有字段都遵守，包括 question 的题干转述）：一切数学公式与符号用 ${'$'}...${'$'} 包裹 LaTeX 书写，中文散文写在 ${'$'}...${'$'} 之外，如：由 ${'$'}x^2-2x+1=0${'$'} 得 ${'$'}x=1${'$'}。
    分数必须用 \frac{分子}{分母} 上下书写，禁止斜杠分数：不要写 1/2、√3/2、(a+b)/(c+d)，要写 ${'$'}\frac{1}{2}${'$'}、${'$'}\frac{\sqrt{3}}{2}${'$'}、${'$'}\frac{a+b}{c+d}${'$'}；单位如 m/s、km/h、mol/L 保留斜杠即可。
    根号用 \sqrt{...}；向量用 \overrightarrow{AB}（单字母向量也用 \overrightarrow{a}）；上标写 x^2、下标写 x_1，复合上下标用花括号 x^{n+1}、a_{n+1}。
    方程组与分段函数用 \begin{cases}...\end{cases}，每行一个方程，行间用 \\ 分隔。
    JSON 转义：JSON 字符串里的 LaTeX 反斜杠一律双写，如 "${'$'}\\frac{1}{2}${'$'}"、"${'$'}\\overrightarrow{AB}${'$'}"；方程组写 "${'$'}\\begin{cases}x+y=1\\\\x-y=2\\end{cases}${'$'}"（换行在 JSON 里是四个反斜杠）。
    只输出一个 JSON 对象，不要输出任何 JSON 之外的文字，不要用 ``` 包裹。字段如下：
    {"question":"识别出的完整题干","subject":"学科，如数学/物理/化学/生物/英语",
    "analysis":"思路分析：先判断题型与考点，再给出解题方向",
    "solution_steps":["第1步：……","第2步：……"],
    "conclusion":"最终结论/答案",
    "score_points":["得分点1：……","得分点2：……"],
    "pitfalls":["易错点1：……","易错点2：……"]}
    证明题的每一步都要写清依据（如“由线面垂直判定定理”）；计算题保留关键化简过程；不要只给答案。
    """.trimIndent()

    /** 构造请求 JSON。DeepSeek 只发纯文本；豆包发图文混合消息。 */
    fun buildRequestJson(provider: String, model: String, ocrText: String, imageBase64: String?): String {
        val isDoubao = provider == "豆包"
        var userText = "请解答下面这道题，按要求只输出 JSON。"
        if (ocrText.isNotBlank()) userText += "\n\n照片识别出的题干文字：\n$ocrText"
        val body = buildJsonObject {
            put("model", model)
            put("temperature", 0.2)
            put("max_tokens", 4096)
            put("stream", false)
            putJsonArray("messages") {
                add(buildJsonObject {
                    put("role", "system")
                    put("content", systemPrompt)
                })
                add(buildJsonObject {
                    put("role", "user")
                    // v9.9 Lane C（B-V99-1）：豆包只有图片 base64 非空才发图；
                    // 空串时退化为纯文字，绝不拼 "data:image/jpeg;base64," 空 image_url 发出。
                    if (isDoubao && !imageBase64.isNullOrBlank()) {
                        putJsonArray("content") {
                            add(buildJsonObject {
                                put("type", "image_url")
                                putJsonObject("image_url") {
                                    put("url", "data:image/jpeg;base64,$imageBase64")
                                }
                            })
                            add(buildJsonObject {
                                put("type", "text")
                                put("text", userText)
                            })
                        }
                    } else {
                        put("content", userText)
                    }
                })
            }
        }
        return Json.encodeToString(JsonObject.serializer(), body)
    }

    /** 追问（结果页「问问题」）系统提示：直接答疑，不输出 JSON，公式规则同解题。 */
    val followUpSystemPrompt: String = """
    你是高中新高考阅卷标准的解题老师。学生刚看完一道题的完整解答，现在追问其中一步或一个概念。
    直接回答追问：先一句话点明关键，再展开讲清依据；不要重复整道题的解答，不要输出 JSON，不要用 ``` 包裹。
    公式排版与解题时一致：一切公式用 ${'$'}...${'$'} 包裹 LaTeX 书写，中文散文写在 ${'$'}...${'$'} 之外；分数用 \frac{分子}{分母} 上下书写，禁止斜杠分数（单位如 m/s、km/h、mol/L 保留斜杠即可）；根号用 \sqrt{...}；向量用 \overrightarrow{AB}；方程组与分段函数用 \begin{cases}...\end{cases}，行间用 \\ 分隔；上标 x^2、下标 x_1。
    """.trimIndent()

    /**
     * 构造追问请求 JSON：纯文本（两家服务商一致），带题干与已有解答作上下文，
     * history 为此前追问的 (学生问, 老师答) 列表，保证多轮追问不断线。
     */
    fun buildFollowUpRequestJson(
        provider: String,
        model: String,
        result: PhotoSolveResult,
        history: List<Pair<String, String>>,
        question: String
    ): String {
        val userText = buildString {
            append("原题题干：\n").append(result.question.ifBlank { "（题干未识别）" })
            if (result.analysis.isNotBlank()) append("\n\n思路分析：\n").append(result.analysis)
            if (result.solutionSteps.isNotEmpty()) {
                append("\n\n完整解答：\n").append(result.solutionSteps.joinToString("\n"))
            }
            if (result.conclusion.isNotBlank()) append("\n\n结论：\n").append(result.conclusion)
            history.forEach { (q, a) ->
                append("\n\n学生此前追问：").append(q).append("\n老师回答：").append(a)
            }
            append("\n\n学生追问：").append(question)
        }
        val body = buildJsonObject {
            put("model", model)
            put("temperature", 0.3)
            put("max_tokens", 2048)
            put("stream", false)
            putJsonArray("messages") {
                add(buildJsonObject {
                    put("role", "system")
                    put("content", followUpSystemPrompt)
                })
                add(buildJsonObject {
                    put("role", "user")
                    put("content", userText)
                })
            }
        }
        return Json.encodeToString(JsonObject.serializer(), body)
    }

    /** 模拟追问回答（TEST-MOCK 专用，不联网）。 */
    fun mockFollowUpAnswer(question: String): String =
        "针对你的问题「$question」：关键看这一步的依据——先把条件代入，再化简，" +
            "分数写成 \$\\frac{1}{2}\$ 这样的上下形式就不会看错分子分母。" +
            "（模拟回答，填真实 Key 后由模型作答。）"

    /** 从接口 choices[0].message.content 取出模型文本。 */
    fun extractModelContent(responseJson: String): String? {
        return try {
            val root = Json.parseToJsonElement(responseJson).jsonObject
            root["choices"]?.jsonArray?.firstOrNull()?.jsonObject
                ?.get("message")?.jsonObject?.get("content")?.jsonPrimitive
                ?.takeIf { it.isString }?.contentOrNull
                ?.takeIf { it.isNotBlank() }
        } catch (_: Exception) {
            null
        }
    }

    /** 从模型返回文本中抠出第一个完整 JSON 对象；找不到则返回 null（调用方走原文兜底）。
     * v9.7 Lane 3 修：旧版取第一个 "{" 到最后一个 "}"，模型前言里一旦带花括号
     * （如“本题考查 {函数} 最值”）就会抠出非法 JSON、整段解析降级为原文，
     * 丢掉全部结构化字段。现逐个 "{" 尝试，能解析为 JSON 对象才返回。 */
    fun extractJsonObject(text: String): String? {
        val end = text.lastIndexOf('}')
        if (end < 0) return null
        var start = text.indexOf('{')
        while (start >= 0 && start < end) {
            val candidate = text.substring(start, end + 1)
            try {
                lenientJson.parseToJsonElement(candidate).jsonObject
                return candidate
            } catch (_: Exception) {
                // 不是合法 JSON 对象，试下一个 "{"
            }
            start = text.indexOf('{', start + 1)
        }
        return null
    }

    private val lenientJson = Json { ignoreUnknownKeys = true }

    /** 截断判定：文本看起来像 JSON（去空白后以 "{" 开头）却抠不出任何合法 JSON 对象，
     * 且左花括号多于右花括号，通常是模型输出被截断（如 max_tokens 耗尽、网络中断）。
     * 调用方（Service 层）遇到这种情况应按接口异常处理（明确报错+可重试），
     * 不许把截断文本当作单步解答渲染（v9.10 修）。
     * 注意：parseResult 本身保留原文兜底（纯文本仍可渲染），截断判定只在
     * Service 层调用 parseResult 后做；花括号平衡的非法 JSON（如 "{不是 JSON：}"、
     * 末尾多余 "{结束}"）不判截断，仍走原文兜底。 */
    fun isTruncatedJson(text: String): Boolean {
        val trimmed = text.trim()
        if (!trimmed.startsWith('{')) return false
        if (extractJsonObject(trimmed) != null) return false
        return trimmed.count { it == '{' } > trimmed.count { it == '}' }
    }

    /**
     * 宽容解析模型返回：字段缺失给空值；solution_steps 接受字符串或数组；
     * 整体不是 JSON 时把原文当作单步解答，保证永远能渲染、不闪退。
     */
    fun parseResult(text: String): PhotoSolveResult {
        val trimmed = text.trim()
        val jsonText = extractJsonObject(trimmed)
        if (jsonText != null) {
            try {
                val obj = lenientJson.parseToJsonElement(jsonText).jsonObject
                fun str(key: String): String =
                    (obj[key] as? kotlinx.serialization.json.JsonPrimitive)
                        ?.takeIf { it.isString }?.contentOrNull ?: ""
                fun strList(key: String): List<String> {
                    val el = obj[key] ?: return emptyList()
                    return try {
                        el.jsonArray.mapNotNull {
                            (it as? kotlinx.serialization.json.JsonPrimitive)
                                ?.takeIf { p -> p.isString }?.contentOrNull
                        }.filter { it.isNotBlank() }
                    } catch (_: Exception) {
                        listOfNotNull(
                            (el as? kotlinx.serialization.json.JsonPrimitive)
                                ?.takeIf { it.isString }?.contentOrNull
                        ).filter { it.isNotBlank() }
                    }
                }
                return PhotoSolveResult(
                    question = str("question"),
                    subject = str("subject"),
                    analysis = str("analysis"),
                    solutionSteps = strList("solution_steps"),
                    conclusion = str("conclusion"),
                    scorePoints = strList("score_points"),
                    pitfalls = strList("pitfalls")
                )
            } catch (_: Exception) {
                // 走原文兜底
            }
        }
        return PhotoSolveResult(solutionSteps = if (trimmed.isEmpty()) emptyList() else listOf(trimmed))
    }

    /** HTTP 错误映射为中文报错。 */
    fun mapHttpError(status: Int, body: String?, provider: String): PhotoSolveException {
        return when (status) {
            401 -> PhotoSolveException(
                "API Key 无效或已过期（接口返回 401）。请到“我的 → 设置”检查 Key 是否填错、多余空格，确认无误后重试。")
            // v9.9 Lane C（B-V99-5）：402 与 429 文案分开，用户能分清是余额不足还是限流。
            402 -> PhotoSolveException(
                "账户余额不足（接口返回 402）。请到服务商控制台检查该 Key 的余额与额度，充值或更换 Key 后重试。")
            429 -> PhotoSolveException(
                "调用过于频繁被限流（接口返回 429）。请稍等片刻后再试，连续出现请降低调用频率后重试。")
            404 -> if (provider == "豆包") PhotoSolveException(
                "模型不存在（接口返回 404）。豆包需在火山引擎方舟控制台创建推理接入点，并把接入点 ID（ep-…）填到设置里的“模型 / 接入点”一栏。")
            else PhotoSolveException(
                "模型不存在（接口返回 404）。请检查设置里的“模型 / 接入点”是否填错，或恢复默认值后重试。")
            else -> {
                // v9.14：默认分支统一为 "HTTP $status：$serverMsg"，状态码与服务端信息
                // 同时保留；旧版有服务端信息时只剩 message，丢了状态码
                //（500 + "model overloaded" 验不出 500）。无服务端信息时只剩 "HTTP $status"。
                val serverMsg = try {
                    body?.let {
                        Json.parseToJsonElement(it).jsonObject["error"]
                            ?.jsonObject?.get("message")?.jsonPrimitive?.contentOrNull
                    }
                } catch (_: Exception) {
                    null
                }?.takeIf { it.isNotBlank() }
                val detail = if (serverMsg != null) "HTTP $status：$serverMsg" else "HTTP $status"
                PhotoSolveException("接口返回异常：$detail。请重试；多次出现请检查 Key 与模型设置。")
            }
        }
    }

    fun noApiKeyError(): PhotoSolveException = PhotoSolveException(
        "尚未配置 API Key。请先到“我的 → 设置”中填写你自己的 DeepSeek / 豆包 API Key，再回来解题。")

    fun ocrEmptyError(): PhotoSolveException = PhotoSolveException(
        "未能从照片中识别出题目文字。请重拍一张更清晰、更正的照片（光线充足、题目完整入镜）后重试，或改用豆包视觉模型直接看图识别。")

    fun networkError(detail: String): PhotoSolveException =
        PhotoSolveException("网络连接失败：$detail。请检查网络后重试。")

    /** v9.14：IOException 分类（纯函数，可 JVM 单测）。SocketTimeoutException 是
     * InterruptedIOException 的子类；另有超时以普通 IOException + message 含
     * "timeout" / "timed out" 出现（如 "Read timed out" 被包一层后），一律按超时处理；
     * 其余 IOException 按网络错误处理。 */
    fun classifyIOException(e: IOException): PhotoSolveException {
        if (e is InterruptedIOException) return timeoutError()
        val msg = e.message.orEmpty()
        if (msg.contains("timeout", ignoreCase = true)
            || msg.contains("timed out", ignoreCase = true)) return timeoutError()
        return networkError(msg.ifEmpty { "未知网络错误" })
    }

    fun timeoutError(): PhotoSolveException =
        PhotoSolveException("请求超时（60 秒无响应）。请检查网络后重试。")

    fun badResponseError(detail: String): PhotoSolveException =
        PhotoSolveException("接口返回异常：$detail。请重试；多次出现请检查 Key 与模型设置。")

    /** 模拟返回（TEST-MOCK 专用）：与真实接口同一解析路径，用于无真实 Key 的自测。 */
    fun mockResponseJson(): String = """
    {"question":"已知函数 f(x) = x² - 2x + 3，求 f(x) 在区间 [0, 3] 上的最大值与最小值。",
    "subject":"数学",
    "analysis":"二次函数在闭区间上的最值：先求对称轴与顶点，再比较端点与顶点的函数值。",
    "solution_steps":["第1步：配方得 f(x) = (x - 1)² + 2，对称轴为 x = 1，开口向上。",
    "第2步：顶点横坐标 x = 1 在区间 [0, 3] 内，故最小值 f(1) = 2。",
    "第3步：比较端点 f(0) = 3，f(3) = 6，可得最大值 f(3) = 6。"],
    "conclusion":"最小值是 2（x = 1 时取得），最大值是 6（x = 3 时取得）。",
    "score_points":["得分点1：配方或求出对称轴 x = 1（2 分）","得分点2：判断顶点在区间内并求出最小值 2（2 分）","得分点3：比较端点值得出最大值 6（2 分）"],
    "pitfalls":["易错点1：只算端点不看顶点，会漏掉最小值","易错点2：开口向上的抛物线在对称轴处取最小值，不是最大值"]}
    """.trimIndent()

    fun mockResult(): PhotoSolveResult = parseResult(mockResponseJson())

    /** v9.9 Lane C：分学科 / 分题型的模拟返回（TEST-MOCK 专用，不联网）。
     * mockResult() 只有一道数学二次函数题，覆盖不了题型×学科矩阵；
     * 本函数按 subject（数/物/化/生/英）与 type（选择/填空/计算/证明/实验/
     * 作图描述）返回七段齐全的 canned 解析，供自测与 UI 断言；未知组合回落
     * 到默认数学二次函数题。返回内容一律走 parseResult，与真实接口同一解析路径。 */
    fun mockResponseJsonFor(subject: String, type: String = ""): String {
        if (type.isNotBlank()) {
            when (type) {
                "选择" -> return """
                {"question":"下列函数中，在区间 [0, 3] 上最大值是 6 的是（ ）。A．f(x) = x² - 2x + 3  B．f(x) = -x² + 2x + 3  C．f(x) = x² + 2x + 3  D．f(x) = -x² - 2x + 3",
                "subject":"数学",
                "analysis":"选择题：逐项求各函数在闭区间上的最大值，排除法锁定唯一符合项。",
                "solution_steps":["第1步：配方得 A 项 f(x) = (x - 1)² + 2，顶点在区间内，最大值 f(3) = 6。",
                "第2步：B 项开口向下，顶点 x = 1 处取最大值 4，不符；C、D 项端点值均不为 6。",
                "第3步：只有 A 项最大值是 6。"],
                "conclusion":"答案：A，最大值是 6（x = 3 时取得）。",
                "score_points":["得分点1：配方或求出对称轴（2 分）","得分点2：比较端点值得出最大值 6（2 分）"],
                "pitfalls":["易错点1：只看顶点不看端点，会误判最大值","易错点2：开口向下与开口向上的最值位置混淆"]}
                """.trimIndent()
                "填空" -> return """
                {"question":"已知函数 f(x) = x² - 2x + 3，则 f(x) 在区间 [0, 3] 上的最小值是 ____。",
                "subject":"数学",
                "analysis":"填空题：二次函数闭区间最值，先求对称轴与顶点，再判断顶点是否在区间内。",
                "solution_steps":["第1步：配方得 f(x) = (x - 1)² + 2，对称轴为 x = 1。",
                "第2步：顶点横坐标 x = 1 在区间 [0, 3] 内，故最小值 f(1) = 2。"],
                "conclusion":"答案：2。",
                "score_points":["得分点1：求出对称轴 x = 1（2 分）","得分点2：求出最小值 2（2 分）"],
                "pitfalls":["易错点1：只算端点不看顶点，会填 3","易错点2：最小值与最小值点混淆"]}
                """.trimIndent()
                "计算" -> return mockResponseJson()
                "证明" -> return """
                {"question":"证明：函数 f(x) = x² - 2x + 3 在区间 [1, 3] 上单调递增。",
                "subject":"数学",
                "analysis":"证明题：用定义法或导数法，任取区间内两点比较函数值大小，每一步写清依据。",
                "solution_steps":["第1步：任取 1 ≤ x₁ < x₂ ≤ 3，作差 f(x₂) - f(x₁) = (x₂ - x₁)(x₂ + x₁ - 2)。",
                "第2步：由 x₂ - x₁ > 0，x₂ + x₁ - 2 > 0，得 f(x₂) - f(x₁) > 0。",
                "第3步：故 f(x₂) > f(x₁)，f(x) 在 [1, 3] 上单调递增。"],
                "conclusion":"得证：f(x) 在区间 [1, 3] 上单调递增。",
                "score_points":["得分点1：正确作差并因式分解（3 分）","得分点2：判断差的符号并下结论（3 分）"],
                "pitfalls":["易错点1：作差后不分解，符号判不出来","易错点2：只证端点不证任意两点，证明不完整"]}
                """.trimIndent()
                "实验" -> return """
                {"question":"用打点计时器研究小车运动：纸带上每 5 个点取一个计数点，相邻计数点间距离依次为 2.40 cm、3.20 cm、4.00 cm、4.80 cm，打点周期为 0.02 s，求小车的加速度。",
                "subject":"物理",
                "analysis":"实验题：逐差法求加速度，注意单位换算与有效数字，每一步写清依据。",
                "solution_steps":["第1步：相邻计数点时间间隔 T = 5 × 0.02 s = 0.10 s。",
                "第2步：逐差法 a = [(4.00 + 4.80) - (2.40 + 3.20)] × 10⁻² ÷ (2T)² = 0.80 m/s²。",
                "第3步：结果保留两位有效数字。"],
                "conclusion":"小车的加速度为 0.80 m/s²。",
                "score_points":["得分点1：算出计数点时间间隔 T = 0.10 s（2 分）","得分点2：逐差法列式并求出 0.80 m/s²（4 分）"],
                "pitfalls":["易错点1：把打点周期 0.02 s 直接当计数点间隔","易错点2：单位 cm 未换算成 m，结果差 100 倍"]}
                """.trimIndent()
                "作图描述" -> return """
                {"question":"画出函数 y = x² - 2x + 3 在区间 [0, 3] 上的图像，并描述其单调性与最值。",
                "subject":"数学",
                "analysis":"作图描述题：先配方找顶点与对称轴，再列表描点作图，最后用图像读出单调性与最值。",
                "solution_steps":["第1步：配方得 y = (x - 1)² + 2，顶点 (1, 2)，对称轴 x = 1，开口向上。",
                "第2步：取点 (0, 3)、(1, 2)、(2, 3)、(3, 6)，光滑曲线连线作图。",
                "第3步：由图读出：在 [0, 1] 上单调递减，在 [1, 3] 上单调递增；最小值 2，最大值 6。"],
                "conclusion":"图像为开口向上的抛物线一段，顶点 (1, 2)；[0, 1] 递减，[1, 3] 递增；最小值 2，最大值 6。",
                "score_points":["得分点1：顶点与对称轴正确（2 分）","得分点2：图像形状与关键点正确（2 分）","得分点3：单调性与最值描述正确（2 分）"],
                "pitfalls":["易错点1：只画 [0, 3] 这一段，画成整条抛物线","易错点2：顶点坐标标错，图像整体平移"]}
                """.trimIndent()
            }
        }
        when (subject) {
            "物理" -> return """
            {"question":"质量为 2 kg 的物体在水平拉力 F = 10 N 作用下沿光滑水平面运动，求物体的加速度。",
            "subject":"物理",
            "analysis":"牛顿第二定律计算题：先受力分析，再列 F = ma 求加速度。",
            "solution_steps":["第1步：物体受重力、支持力与水平拉力，竖直方向合力为零。",
            "第2步：由牛顿第二定律 F = ma，得 a = F/m = 10/2 = 5 m/s²，方向与拉力相同。"],
            "conclusion":"物体的加速度为 5 m/s²，方向与拉力 F 相同。",
            "score_points":["得分点1：受力分析正确（2 分）","得分点2：列出 F = ma 并求出 5 m/s²（3 分）"],
            "pitfalls":["易错点1：光滑水平面无摩擦力，勿多算摩擦力","易错点2：加速度方向漏写"]}
            """.trimIndent()
            "化学" -> return """
            {"question":"用 5.6 g 铁与足量稀盐酸反应，生成氢气在标准状况下的体积是多少升？（Fe = 56）",
            "subject":"化学",
            "analysis":"化学计算题：先写方程式，再按物质的量之比换算，最后换算成标准状况体积。",
            "solution_steps":["第1步：Fe + 2HCl = FeCl₂ + H₂↑，n(Fe) = 5.6/56 = 0.1 mol。",
            "第2步：由方程式得 n(H₂) = 0.1 mol，标准状况下 V = 0.1 × 22.4 = 2.24 L。"],
            "conclusion":"生成氢气在标准状况下的体积是 2.24 L。",
            "score_points":["得分点1：化学方程式正确（2 分）","得分点2：物质的量换算与体积计算正确（3 分）"],
            "pitfalls":["易错点1：相对原子质量取错导致物质的量算错","易错点2：标准状况气体摩尔体积 22.4 L/mol 用错"]}
            """.trimIndent()
            "生物" -> return """
            {"question":"豌豆高茎（Dd）自交，后代中高茎植株所占的比例是多少？",
            "subject":"生物",
            "analysis":"遗传计算题：先写出配子类型，再画棋盘格或用分离比求后代表现型比例。",
            "solution_steps":["第1步：Dd 产生 D、d 两种配子，比例 1:1。",
            "第2步：自交后代基因型 DD:Dd:dd = 1:2:1，表现型高茎:矮茎 = 3:1。",
            "第3步：高茎植株占 3/4。"],
            "conclusion":"后代中高茎植株占 3/4。",
            "score_points":["得分点1：写出配子与基因型比 1:2:1（2 分）","得分点2：求出表现型比例 3:1 与高茎占比 3/4（2 分）"],
            "pitfalls":["易错点1：把基因型比 1:2:1 当成表现型比","易错点2：高茎中纯合与杂合比例混淆"]}
            """.trimIndent()
            "英语" -> return """
            {"question":"Choose the correct word: Neither of them ___ (is / are) coming to the meeting.",
            "subject":"英语",
            "analysis":"语法选择题：neither of + 复数名词作主语，谓语动词用单数，属主谓一致考点。",
            "solution_steps":["第1步：neither of them 作主语时，neither 为单数意义，谓语动词用单数形式。",
            "第2步：排除 are，选 is。",
            "第3步：全句为 Neither of them is coming to the meeting."],
            "conclusion":"答案：is。",
            "score_points":["得分点1：判断 neither 作主语谓语用单数（2 分）","得分点2：选出 is 并写出完整句子（2 分）"],
            "pitfalls":["易错点1：被 them 的复数形式干扰，误选 are","易错点2：neither 与 either 的主谓一致规则混淆"]}
            """.trimIndent()
            "数学" -> return """
            {"question":"解方程 x² - 5x + 6 = 0。",
            "subject":"数学",
            "analysis":"一元二次方程求解：先观察系数特征，用因式分解法降次，再由两个一次因式的积为零求解。",
            "solution_steps":["第1步：因式分解 x² - 5x + 6 = (x - 2)(x - 3)，原方程化为 (x - 2)(x - 3) = 0。",
            "第2步：由两个因式的积为零，得 x - 2 = 0 或 x - 3 = 0。",
            "第3步：解得 x = 2 或 x = 3，代回原方程检验均成立。"],
            "conclusion":"方程的解为 x = 2 或 x = 3。",
            "score_points":["得分点1：正确因式分解为 (x - 2)(x - 3)（2 分）","得分点2：由积为零得两个一次方程并求出 x = 2 或 x = 3（3 分）"],
            "pitfalls":["易错点1：漏写其中一个解","易错点2：因式分解符号算错，如写成 (x + 2)(x + 3)"]}
            """.trimIndent()
            else -> return mockResponseJson()
        }
    }

    fun mockResultFor(subject: String, type: String = ""): PhotoSolveResult =
        parseResult(mockResponseJsonFor(subject, type))
}
