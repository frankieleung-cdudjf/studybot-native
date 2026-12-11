// StudyBot v9.14 Lane E — 拍照解题 Lane A 修复后契约测试（JVM，不联网、不用真实 Key）。
//
// 本文件针对 Lane A 修复后的 API 编写，基底为 origin/main（a4a0dfa）
// 时 Lane A 分支 origin/v912-photosolve 尚未 push、修复尚未合入：
// ① iOS quotaExceeded 改为带关联值 quotaExceeded(status: Int)；
// ② 两端 mapHttpError 默认分支统一为 "HTTP $status：$serverMsg"；
// ③ 安卓新增可 JVM 单测的 classifyIOException（捕获 InterruptedIOException
// + message 含 "timeout" 兜底）；
// ④ 安卓删除 LaunchedEffect(imageUri, hasKey) 自动开始块。
// 因此在本分支上，本文件的 10 个用例预期全部失败（见各用例注释），待 Lane A
// 合入后在主线重跑验证；不得声称已在修复后代码上跑过。
// 其中 mapHttpError 的 5 项直接调用现行签名、只断言修复后文案格式；
// classifyIOException 的 5 项用反射查找（Class.forName，不直引
// PhotoSolveService，避免本文件依赖 Android 编译单元），修复合入前报
// “方法未找到”，合入后按真实方法执行。
//
//
// ① iOS quotaExceeded(status:) 是 Swift 侧改动，JVM 测不到；须在 Xcode 侧
// 或人工核对：402 映射到 quotaExceeded(status: 402)，文案仍为余额不足
// （安卓侧 402 映射已由 PhotoSolveProtocolV914Test.matrix_402DoubaoWithBody
// 与既有 errorBranch_quota402IsBalanceNotRateLimit 覆盖）。
// ④ 自动开始删除是 Compose UI 行为（LaunchedEffect 块），JVM 单测测不到；
// 须人工核对：进拍照解题页选图后不自动开始、只在点“开始解题”后开始，
// 且 PhotoSolveScreen.kt 内不再出现 LaunchedEffect(imageUri, hasKey)。
// 本分支基底上该块仍存在（PhotoSolveScreen.kt 第 94–96 行），待 Lane A 删除。
// 假 Key 说明：本文件只用模拟服务端 body 字符串，不含任何真实 Key；不联网。

package com.tifen.review.data

import java.io.IOException
import java.io.InterruptedIOException
import java.net.SocketTimeoutException
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveLaneAFixesTest {

// ---------- Lane A 修复②：mapHttpError 默认分支 "HTTP $status：$serverMsg" ----------
// 修复前：有服务端 message 时文案只剩 message、丢状态码；message 为空串时
// 文案连状态码也没有。以下 5 项在修复前均失败、修复后均通过。

@Test
fun laneAFix_defaultBranch_500KeepsStatusAndServerMessage() {
// 既有用例只断言含 "model overloaded"（修复前也通过）；本用例补“500”断言
val body = """{"error":{"message":"model overloaded"}}"""
val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
assertTrue("修复后文案须同时含状态码 500 与服务端 message，实际=$msg", msg.contains("500"))
assertTrue(msg.contains("model overloaded"))
}

@Test
fun laneAFix_defaultBranch_403KeepsStatusAndServerMessage() {
val body = """{"error":{"message":"permission denied"}}"""
val msg = PhotoSolveProtocol.mapHttpError(403, body, "DeepSeek").message!!
assertTrue("修复后文案须同时含状态码 403 与服务端 message，实际=$msg", msg.contains("403"))
assertTrue(msg.contains("permission denied"))
}

@Test
fun laneAFix_defaultBranch_503KeepsStatusAndServerMessage() {
val body = """{"error":{"message":"service unavailable"}}"""
val msg = PhotoSolveProtocol.mapHttpError(503, body, "豆包").message!!
assertTrue("修复后文案须同时含状态码 503 与服务端 message，实际=$msg", msg.contains("503"))
assertTrue(msg.contains("service unavailable"))
}

@Test
fun laneAFix_defaultBranch_400KeepsStatusAndServerMessage() {
// 既有用例 errorBranch_badRequest400 只断言含 "400" 或含 "bad prompt"（OR）；
// 本用例按修复后格式要求两者同时成立
val body = """{"error":{"message":"invalid request: bad prompt"}}"""
val msg = PhotoSolveProtocol.mapHttpError(400, body, "DeepSeek").message!!
assertTrue("修复后文案须同时含状态码 400 与服务端 message，实际=$msg", msg.contains("400"))
assertTrue(msg.contains("bad prompt"))
}

@Test
fun laneAFix_defaultBranch_500EmptyServerMessageFallsBackToStatus() {
// message 为空串时不得输出空 detail：修复后应回落为 "HTTP 500：…"，至少含 500
val body = """{"error":{"message":""}}"""
val msg = PhotoSolveProtocol.mapHttpError(500, body, "DeepSeek").message!!
assertTrue("空 message 时文案须回落保留状态码 500，实际=$msg", msg.contains("500"))
}

// ---------- Lane A 修复③：安卓 classifyIOException（反射查找，修复前方法不存在） ----------

/**
* 在 PhotoSolveService（安卓）或 PhotoSolveProtocol 内查找
* classifyIOException(IOException)，返回其分类结果文案。
* 接受两种返回形态：PhotoSolveException（取 message）或 String（直接用）。
* 修复合入前抛 AssertionError，信息区分“类未找到 / 方法未找到”。
*/
private fun classifyIOExceptionMessage(e: IOException): String {
var lastError = "未尝试任何类"
for (className in listOf(
"com.tifen.review.data.PhotoSolveService",
"com.tifen.review.data.PhotoSolveProtocol"
)) {
val clazz = try {
Class.forName(className)
} catch (_: ClassNotFoundException) {
lastError = "类 $className 未找到"
continue
}
val method = try {
clazz.getDeclaredMethod("classifyIOException", IOException::class.java)
} catch (_: NoSuchMethodException) {
try {
clazz.getMethod("classifyIOException", IOException::class.java)
} catch (_: NoSuchMethodException) {
lastError = "类 $className 已存在，但无 classifyIOException(IOException) 方法"
continue
}
}
method.isAccessible = true
val target = try {
clazz.getField("INSTANCE").get(null)
} catch (_: Exception) {
null
}
val result = method.invoke(target, e)
return when (result) {
is Exception -> result.message?: ""
is String -> result
else -> result?.toString()?: ""
}
}
throw AssertionError("classifyIOException 未找到（Lane A 修复尚未合入）：$lastError")
}

@Test
fun laneAFix_classifySocketTimeoutIsTimeout() {
val msg = classifyIOExceptionMessage(SocketTimeoutException("Read timed out"))
assertTrue("SocketTimeoutException 应归类为超时，实际=$msg", msg.contains("超时"))
}

@Test
fun laneAFix_classifyInterruptedIOExceptionIsTimeout() {
val msg = classifyIOExceptionMessage(InterruptedIOException("thread interrupted"))
assertTrue("InterruptedIOException 应归类为超时，实际=$msg", msg.contains("超时"))
}

@Test
fun laneAFix_classifyTimeoutMessageFallsBackToTimeout() {
// message 含 "timeout" 的普通 IOException 也兜底为超时
val msg = classifyIOExceptionMessage(IOException("timeout while reading response"))
assertTrue("message 含 timeout 的 IOException 应兜底为超时，实际=$msg", msg.contains("超时"))
}

@Test
fun laneAFix_classifyPlainIOExceptionIsNetwork() {
val msg = classifyIOExceptionMessage(IOException("Connection reset by peer"))
assertTrue("普通 IOException 应归类为网络错误，实际=$msg", msg.contains("网络"))
}

@Test
fun laneAFix_classifyNullMessageIOExceptionIsNetwork() {
val msg = classifyIOExceptionMessage(IOException(null as String?))
assertTrue("message 为 null 的 IOException 应归类为网络错误、不得崩，实际=$msg", msg.contains("网络"))
}
}
