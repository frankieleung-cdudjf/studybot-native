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
    请按高考答题卡标准作答：步骤完整、推理严密、结论明确，数学符号用中文与常用记号书写。
    只输出一个 JSON 对象，不要输出任何 JSON 之外的文字，不要用 ``` 包裹。字段如下：
    {"question":"识别出的完整题干","subject":"学科，如数学/物理/化学/生物/英语/地理",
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
                    if (isDoubao && imageBase64 != null) {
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
            402, 429 -> PhotoSolveException(
                "调用被限流或余额不足（接口返回 $status）。请稍后再试，或检查该 Key 的余额与额度。")
            404 -> if (provider == "豆包") PhotoSolveException(
                "模型不存在（接口返回 404）。豆包需在火山引擎方舟控制台创建推理接入点，并把接入点 ID（ep-…）填到设置里的“模型 / 接入点”一栏。")
            else PhotoSolveException(
                "模型不存在（接口返回 404）。请检查设置里的“模型 / 接入点”是否填错，或恢复默认值后重试。")
            else -> {
                val detail = try {
                    body?.let {
                        Json.parseToJsonElement(it).jsonObject["error"]
                            ?.jsonObject?.get("message")?.jsonPrimitive?.contentOrNull
                    }
                } catch (_: Exception) {
                    null
                } ?: "HTTP $status"
                PhotoSolveException("接口返回异常：$detail。请重试；多次出现请检查 Key 与模型设置。")
            }
        }
    }

    fun noApiKeyError(): PhotoSolveException = PhotoSolveException(
        "尚未配置 API Key。请先到“我的 → 设置”中填写你自己的 DeepSeek / 豆包 API Key，再回来解题。")

    fun ocrEmptyError(): PhotoSolveException = PhotoSolveException(
        "未能从照片中识别出题目文字。请重拍一张更清晰、更正的照片（光线充足、题目完整入镜），或改用豆包视觉模型直接看图识别。")

    fun networkError(detail: String): PhotoSolveException =
        PhotoSolveException("网络连接失败：$detail。请检查网络后重试。")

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
}
