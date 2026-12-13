// StudyBot v9.6 Lane 5 — 拍照 / 相册 AI 解题服务（安卓）
//
// 链路：选图/拍照 → 本机压缩 → 本机 OCR 识别题干（ML Kit 中文识别）→
// 用用户在设置里填的 DeepSeek / 豆包 Key 调在线接口 → 按高考答题卡标准返回完整解析。
// 协议细节（端点、请求构造、解析、错误映射）见同目录 PhotoSolveProtocol.kt，
// 与 iOS PhotoSolveService.swift 同一份契约。

package com.tifen.review.data

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.util.Base64
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InterruptedIOException
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

// ---------- 安卓服务：图片处理 + OCR + 在线调用 ----------
object PhotoSolveService {
    private val httpClient: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        .readTimeout(PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        .writeTimeout(PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        // v9.9 Lane C（B-V99-5）：超时统一为 60s，与超时文案“60 秒无响应”一致；
        // 旧版 callTimeout 为 60+30=90s，文案与实际不一致。
        .callTimeout(PhotoSolveProtocol.REQUEST_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        .build()

    /**
     * 完整链路：读图压缩 → OCR → 调接口 → 解析。
     * apiKey == TEST-MOCK 时走模拟返回，不联网。
     */
    suspend fun solve(
        context: Context,
        imageUri: Uri,
        provider: String,
        apiKey: String,
        model: String
    ): PhotoSolveResult {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        // v9.7 Lane 3：模拟路径也要先读图压缩（验证照片可读、走完整流程前半段），
        // 读图失败时报“读取照片失败”，不许对坏图返回假成功；旧版模拟直接返回，
        // 损坏/不存在的 Uri 也会显示解题成功。
        val bitmap = withContext(Dispatchers.IO) { loadAndCompressBitmap(context, imageUri) }
            ?: throw PhotoSolveProtocol.badResponseError("读取照片失败")
        return solveBitmap(bitmap, provider, key, modelId)
    }

    /**
     * Bitmap 入口：框选裁剪后只解框内区域走这里（OCR 与豆包看图都只用裁剪图）。
     * 与 Uri 入口同一链路：OCR → 调接口 → 解析；TEST-MOCK 不联网返回模拟结果。
     */
    suspend fun solveBitmap(
        bitmap: Bitmap,
        provider: String,
        apiKey: String,
        model: String
    ): PhotoSolveResult {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) {
            delay(800)
            return PhotoSolveProtocol.mockResult()
        }
        val ocrText = try {
            recognizeText(bitmap)
        } catch (_: Exception) {
            ""
        }
        val isDoubao = provider == "豆包"
        if (!isDoubao && ocrText.isBlank()) throw PhotoSolveProtocol.ocrEmptyError()
        val base64 = bitmapToBase64(bitmap)
        val content = callChatApi(provider, modelId, key, ocrText, base64)
        val result = PhotoSolveProtocol.parseResult(content)
        // v9.10：模型输出被截断（JSON 花括号不闭合）时按接口异常处理，不许把截断文本当作解答渲染。
        if (PhotoSolveProtocol.isTruncatedJson(content)) throw PhotoSolveProtocol.badResponseError("返回内容不完整（JSON 被截断）")
        // v9.7 Lane 3：空结果按接口异常处理，不许渲染空白页。
        if (result.isEmpty()) throw PhotoSolveProtocol.badResponseError("返回内容为空或格式异常")
        return result
    }

    /** 读图：纠正 EXIF 方向、长边压到 1600px 内。 */
    fun loadAndCompressBitmap(context: Context, uri: Uri): Bitmap? {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            context.contentResolver.openInputStream(uri)?.use {
                BitmapFactory.decodeStream(it, null, bounds)
            }
            val maxSide = maxOf(bounds.outWidth, bounds.outHeight)
            if (maxSide <= 0) return null
            var sample = 1
            while (maxSide / sample > PhotoSolveProtocol.MAX_IMAGE_DIMENSION) sample *= 2
            val opts = BitmapFactory.Options().apply { inSampleSize = sample }
            var bitmap = context.contentResolver.openInputStream(uri)?.use {
                BitmapFactory.decodeStream(it, null, opts)
            } ?: return null
            // EXIF 方向纠正（拍照常带旋转标记）
            try {
                context.contentResolver.openInputStream(uri)?.use { input ->
                    val exif = ExifInterface(input)
                    val orientation = exif.getAttributeInt(
                        ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
                    val degrees = when (orientation) {
                        ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                        ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                        ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                        else -> 0f
                    }
                    if (degrees != 0f) {
                        val matrix = Matrix().apply { postRotate(degrees) }
                        val rotated = Bitmap.createBitmap(
                            bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
                        if (rotated != bitmap) bitmap.recycle()
                        bitmap = rotated
                    }
                }
            } catch (_: Exception) {
                // 方向纠正失败不阻塞解题
            }
            bitmap
        } catch (_: Exception) {
            null
        }
    }

    fun bitmapToBase64(bitmap: Bitmap): String {
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 82, out)
        return Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
    }

    /** 本机 OCR：ML Kit 中文识别（on-device，无需联网、无需 Key）。 */
    suspend fun recognizeText(bitmap: Bitmap): String {
        val recognizer = TextRecognition.getClient(
            ChineseTextRecognizerOptions.Builder().build())
        return try {
            suspendCancellableCoroutine { cont ->
                recognizer.process(InputImage.fromBitmap(bitmap, 0))
                    .addOnSuccessListener { visionText ->
                        if (cont.isActive) cont.resume(visionText.text)
                    }
                    .addOnFailureListener { e ->
                        if (cont.isActive) cont.resumeWithException(e)
                    }
            }
        } finally {
            recognizer.close()
        }
    }

    /**
     * 追问（结果页「问问题」）：带题干与已有解答上下文纯文本调用，
     * 返回模型答疑原文（公式为 $...$ LaTeX，UI 走 LatexText 排版）。
     * TEST-MOCK 不联网返回模拟回答。
     */
    suspend fun askFollowUp(
        provider: String,
        apiKey: String,
        model: String,
        result: PhotoSolveResult,
        history: List<Pair<String, String>>,
        question: String
    ): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) {
            delay(600)
            return PhotoSolveProtocol.mockFollowUpAnswer(question)
        }
        val json = PhotoSolveProtocol.buildFollowUpRequestJson(
            provider, modelId, result, history, question)
        return postChatJson(provider, key, json)
    }

    /** 在线调用：DeepSeek 只发文字；豆包发图文混合。 */
    suspend fun callChatApi(
        provider: String,
        model: String,
        apiKey: String,
        ocrText: String,
        imageBase64: String?
    ): String {
        val json = PhotoSolveProtocol.buildRequestJson(provider, model, ocrText, imageBase64)
        return postChatJson(provider, apiKey, json)
    }

    /**
     * 通用对话调用（搜集入库转录 / 独立求解复核共用）：自定义 system + user 文本，
     * 豆包可附一张图片（base64 JPEG）走视觉，DeepSeek 只发文字。
     * 与拍照解题共用同一 Key、同一端点与错误映射；TEST-MOCK 不联网且明确拒绝，
     * 避免模拟返回被当成真实转录入库。
     */
    suspend fun chatText(
        provider: String,
        apiKey: String,
        model: String,
        systemPrompt: String,
        userText: String,
        imageBase64: String? = null,
        maxTokens: Int = 8192
    ): String {
        val key = apiKey.trim()
        if (key.isEmpty()) throw PhotoSolveProtocol.noApiKeyError()
        if (key == PhotoSolveProtocol.MOCK_SENTINEL_KEY) {
            throw PhotoSolveException(
                "当前填的是自测模拟 Key（TEST-MOCK），不能用于搜集入库转录。" +
                    "请到“我的 → 设置”填自己的真实 DeepSeek / 豆包 API Key。")
        }
        val modelId = model.trim().ifEmpty { PhotoSolveProtocol.defaultModel(provider) }
        val json = kotlinx.serialization.json.buildJsonObject {
            put("model", kotlinx.serialization.json.JsonPrimitive(modelId))
            put("temperature", kotlinx.serialization.json.JsonPrimitive(0.1))
            put("max_tokens", kotlinx.serialization.json.JsonPrimitive(maxTokens))
            put("stream", kotlinx.serialization.json.JsonPrimitive(false))
            put("messages", kotlinx.serialization.json.buildJsonArray {
                add(kotlinx.serialization.json.buildJsonObject {
                    put("role", kotlinx.serialization.json.JsonPrimitive("system"))
                    put("content", kotlinx.serialization.json.JsonPrimitive(systemPrompt))
                })
                add(kotlinx.serialization.json.buildJsonObject {
                    put("role", kotlinx.serialization.json.JsonPrimitive("user"))
                    if (provider == "豆包" && !imageBase64.isNullOrBlank()) {
                        put("content", kotlinx.serialization.json.buildJsonArray {
                            add(kotlinx.serialization.json.buildJsonObject {
                                put("type", kotlinx.serialization.json.JsonPrimitive("image_url"))
                                put("image_url", kotlinx.serialization.json.buildJsonObject {
                                    put("url", kotlinx.serialization.json.JsonPrimitive(
                                        "data:image/jpeg;base64,$imageBase64"))
                                })
                            })
                            add(kotlinx.serialization.json.buildJsonObject {
                                put("type", kotlinx.serialization.json.JsonPrimitive("text"))
                                put("text", kotlinx.serialization.json.JsonPrimitive(userText))
                            })
                        })
                    } else {
                        put("content", kotlinx.serialization.json.JsonPrimitive(userText))
                    }
                })
            })
        }.toString()
        return postChatJson(provider, key, json)
    }

    /** 发送 chat/completions 请求并取出模型文本（解题与追问共用错误映射）。 */
    private suspend fun postChatJson(
        provider: String,
        apiKey: String,
        json: String
    ): String = withContext(Dispatchers.IO) {
        val request = Request.Builder()
            .url(PhotoSolveProtocol.endpointUrl(provider))
            .addHeader("Content-Type", "application/json")
            .addHeader("Authorization", "Bearer $apiKey")
            .post(json.toRequestBody("application/json".toMediaType()))
            .build()
        val response = try {
            httpClient.newCall(request).execute()
        } catch (e: InterruptedIOException) {
            // v9.14：SocketTimeoutException 是 InterruptedIOException 的子类，超时一律
            // 按超时处理（60 秒无响应文案）；旧版只抓 SocketTimeoutException，OkHttp
            // 在其它路径抛出的 InterruptedIOException 会误判为普通网络错误。
            throw PhotoSolveProtocol.timeoutError()
        } catch (e: IOException) {
            // v9.14：其余 IOException 走可单测的分类——message 含 "timeout" 也按超时处理。
            throw PhotoSolveProtocol.classifyIOException(e)
        }
        response.use { resp ->
            val body = resp.body?.string().orEmpty()
            if (!resp.isSuccessful) {
                throw PhotoSolveProtocol.mapHttpError(resp.code, body, provider)
            }
            PhotoSolveProtocol.extractModelContent(body)
                ?: throw PhotoSolveProtocol.badResponseError("返回内容为空或格式异常")
        }
    }
}
