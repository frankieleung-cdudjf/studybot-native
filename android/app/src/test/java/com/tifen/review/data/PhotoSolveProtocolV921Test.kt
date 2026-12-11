// StudyBot v9.21 Lane A — 拍照解题 iOS/安卓两处分歧对齐后的契约测试（JVM，不联网、不用真实 Key）。
//
// 背景：v9.20 遗留两处既有细微分歧（见 docs-v920-photosolve-laneD.md §6），本轮定夺为统一
// 为安卓行为、只改 iOS（PhotoSolveService.swift），安卓生产代码不动：
// ① 布尔型 error.message：安卓默认分支透传字面量（v9.19 已锁定 "HTTP 500：true"），
//    iOS 旧版只取 as? String，布尔型回落为只剩状态码；
// ② 纯空白字符串元素过滤：安卓 strList 用 isNotBlank 过滤，iOS 旧版 strArray 的 [String]
//    分支不过滤、[Any] 分支只滤 !isEmpty，纯空白元素在 iOS 会被保留。
// 本文件在安卓侧（参照行为）上用精确全串断言锁定对齐后的期望输出——iOS 修复后须对同一
// 输入产出逐字相同的文案与列表；既有用例（V915 数字型 123、V915 空白 message 回落、
// V917 混合类型+空白过滤、V919 布尔 true 透传、V919 空白步骤过滤）只做 contains 级断言，
// 本文件补 exact 级锁定，覆盖其未覆盖的 false、单值空白串、得分点/易错点空白过滤。
// iOS 侧无 Xcode 可在本沙箱编译验证（无 swiftc/xcodebuild），iOS 对齐以源码静态核对
// + 同夹具逐项比对为准，见 docs-v921-fix-laneA.md；Xcode 编译仍需 Mac 环境重跑。
// 假 Key 说明：本文件只用模拟服务端 body 字符串，不含任何真实 Key；不联网。

package com.tifen.review.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PhotoSolveProtocolV921Test {

    // ---------- A. mapHttpError 默认分支：与 iOS 对齐后的精确全串 ----------

    @Test
    fun align_boolTrueMessageExact() {
        // v9.19 已锁定安卓 "HTTP 500：true"；v9.21 iOS 改后须逐字相同。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":true}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：true。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_boolFalseMessageExact() {
        // false 与 true 同一代码路径（JsonPrimitive.contentOrNull 透传字面量），
        // 既有用例只覆盖 true；false 不得回落为只剩状态码、不得写成 "0"。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":false}}""", "豆包").message!!
        assertEquals("接口返回异常：HTTP 500：false。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_numberMessageExact() {
        // 数字型 message 透传字面量 "123"（V915 只做 contains 断言，本用例锁定全串）。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":123}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：123。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_stringMessageExact() {
        // 字符串型 message 常规路径全串锁定（iOS 旧版此路径已一致，本用例防回归）。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"model overloaded"}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500：model overloaded。请重试；多次出现请检查 Key 与模型设置。", msg)
    }

    @Test
    fun align_whitespaceMessageFallsBackToStatusOnlyExact() {
        // 纯空白字符串 message 视为空、回落为只剩状态码（V915 只做 contains 断言）；
        // 不得出现 "HTTP 500：" 后缀，不得透传空白。
        val msg = PhotoSolveProtocol.mapHttpError(
            500, """{"error":{"message":"   "}}""", "DeepSeek").message!!
        assertEquals("接口返回异常：HTTP 500。请重试；多次出现请检查 Key 与模型设置。", msg)
        assertFalse(msg.contains("HTTP 500："))
    }

    // ---------- B. parseResult：纯空白元素过滤（isNotBlank 口径） ----------

    @Test
    fun align_blankElementsFilteredInScorePointsAndPitfalls() {
        // 既有用例只覆盖 solution_steps 的空白过滤；得分点/易错点数组同样须滤除
        // 纯空白（空格、空串、制表符）元素，只留非空字符串。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":[" ","得分点1：对","","\t"],"pitfalls":["易错点1：错","  "]}"""
        )
        assertEquals(listOf("得分点1：对"), r.scorePoints)
        assertEquals(listOf("易错点1：错"), r.pitfalls)
        assertTrue(r.isComplete())
    }

    @Test
    fun align_blankSingleStringBecomesEmptyList() {
        // 字符串单值分支：纯空白单值须视为空（与安卓 listOfNotNull(...).filter isNotBlank 同款）；
        // iOS 旧版单值分支只判 !isEmpty，"   " 会被保留为 ["   "]。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":["第1步：算。"],"conclusion":"答。","score_points":"   ","pitfalls":"\n"}"""
        )
        assertEquals(emptyList<String>(), r.scorePoints)
        assertEquals(emptyList<String>(), r.pitfalls)
        assertFalse(r.isComplete())
        assertEquals(listOf("得分点", "易错点"), r.missingSegments())
    }

    @Test
    fun align_blankElementsInStepsArrayExact() {
        // solution_steps 数组含空格、换行空白元素：只留非空步骤（V919 同类用例只含
        // " " 与 ""，本用例补 "\n" 与 "\t" 组合）。
        val r = PhotoSolveProtocol.parseResult(
            """{"question":"题干","subject":"数学","analysis":"思路","solution_steps":[" ","第1步：算。","\n","\t"],"conclusion":"答。","score_points":["得分点1：对"],"pitfalls":["易错点1：错"]}"""
        )
        assertEquals(listOf("第1步：算。"), r.solutionSteps)
        assertTrue(r.isComplete())
    }
}
