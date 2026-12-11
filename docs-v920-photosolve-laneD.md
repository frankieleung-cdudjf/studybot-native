# StudyBot v9.20 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v920-photosolve-test`（自 origin/main `2cc9540` 切出）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `git fetch origin` 后 `origin/main` = `2cc9540`，与任务给定基线一致。
- 基线主线已有 **371 个** JVM 用例（11 个测试类），与任务所述一致：
  LaneAFixes 10 + Protocol 20 + V97 23 + V99 46 + V910 29 + V914 27 +
  V915 44 + V916 43 + V917 43 + V918 44 + V919 42 = 371。
- 本轮新增 **43 个**用例，合计 **414 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v920-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与 v9.19 相同）。

- 新类单独跑：首跑即 **OK (43 tests)**，0 失败，无需修正。
- 全量 12 个类合跑：**OK (414 tests)**，0 失败。旧 11 个类共 371 个用例，无回归。
- 总计：**414 个 JVM 用例**（371 + 43），0 失败。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 新增用例清单（43 个，文件 `android/app/src/test/.../PhotoSolveProtocolV920Test.kt`）

### A. 双 Key 请求构造（6 个）

- `request_deepSeekOcrWithNewlinesPreservedVerbatim`：OCR 含换行原样保留在 DeepSeek 内容里
- `request_doubaoImageDataUrlPrefixIsJpeg`：data URL 前缀精确为 `data:image/jpeg;base64,`
- `request_samplingParamsIdenticalBothProviders`：temperature 0.2 / max_tokens 4096 / stream false 双端一致
- `request_doubaoOcrSpecialCharsRoundTrip`：豆包 OCR 含引号与反斜杠，JSON 往返原样保留
- `request_unknownProviderFallsBackToDeepSeekDefaults`：未知 provider（含空串、大小写变体）回落 DeepSeek 默认模型/端点
- `request_messagesOrderSystemFirstUserSecond`：messages 固定两条，[0] system（全文即 systemPrompt）、[1] user

### B. 截断 / 围栏边界（7 个）

- `truncated_emptyStringIsFalse`：空串不判截断，parseResult 为空结果
- `truncated_whitespaceOnlyIsFalse`：纯空白不判截断
- `truncated_validJsonWithTrailingProseIsFalse`：完整 JSON 后接尾巴文字不判截断
- `truncated_closingBraceOnlyIsFalse`：仅一个 `}` 不判截断，原文兜底单步
- `truncated_nestedInnerObjectUnclosedIsTrue`：嵌套内层对象未闭合（左 2 右 0）判截断
- `truncated_braceInsideKeyNameIsTrue`：截断在键名内花括号处判截断
- `truncated_jsonArrayTextStartingWithBracketIsFalse`：以 `[` 开头的截断数组文本不判截断

### C. parseResult 类型宽容（6 个）

- `parse_analysisAsArrayFallsBackEmpty`：analysis 取数组置空，缺失只剩"思路分析"
- `parse_scorePointsMixedTypesFilteredToStringsOnly`：得分点数字/布尔/null 混杂只保留字符串
- `parse_pitfallsAsPlainStringBecomesSinglePitfall`：易错点取字符串单值（与 v9.19 得分点同分支）
- `parse_stepsAsPlainStringWithNewlinesStaysSingleStep`：步骤取带换行字符串单值，不按换行拆分
- `parse_duplicateConclusionKeyKeepsLast`：结论键重复取后者（与 v9.17 题干重复键同行为）
- `parse_solutionStepsKeyMissingIsEmptySteps`：solution_steps 键缺失按空处理，缺失只剩"完整解答"

### D. mapHttpError 默认分支与 HTTP 错误组合（7 个）

- `default_403KeepsStatusAndMessage`：403 走默认分支，状态码与服务端信息同时保留
- `default_500MessageNullFallsBackToStatusOnly`：error.message 为 null，回落只剩状态码
- `default_500ErrorEmptyObjectFallsBackToStatusOnly`：error 为空对象，回落只剩状态码
- `default_500BodyNotJsonFallsBackToStatusOnly`：body 纯文本非 JSON，回落只剩状态码
- `default_500BodyEmptyStringFallsBackToStatusOnly`：body 为空串，回落只剩状态码
- `combo_429Then401Then200Success`：429 限流 → 401 Key 无效 → 200 成功，定性不同、顺序不变
- `combo_200WithNullContentThrowsBadResponse`：200 但 message.content 为 null，走"返回内容为空或格式异常"

### E. classifyIOException 边界（6 个）

- `classify_timeoutAtStartOfMessageIsTimeout`：timeout 在句首判超时
- `classify_timeoutAtEndOfMessageIsTimeout`：timeout 在句尾判超时
- `classify_timeUnderscoreOutIsNotTimeout`：time_out 下划线打断子串，按网络错误处理
- `classify_timeOutCamelCaseIsTimeout`：TimeOut 驼峰大小写仍判超时
- `classify_connectExceptionWithoutTimeoutIsNetwork`：ConnectException 无超时词按网络错（类型本身不决定超时）
- `classify_timedAloneIsNotTimeout`：只有 "timed" 一个词不断言超时

### F. 手动开始守卫顺序（5 个）

- `guard_emptyKeyErrorBeatsOcrGate`：空 Key + 空 OCR 报"尚未配置"，不是 OCR 错（Key 检查先于 OCR 门）
- `guard_mockKeyBeatsDoubaoOcrGate`：哨兵 + 豆包 + 空 OCR 直通 mock
- `guard_nonMockDoubaoEmptyOcrProceeds`：非哨兵豆包空 OCR 正常放行（豆包是唯一豁免）
- `guard_keyWithInternalSpaceIsNotMock`：Key 内部空格不是哨兵（trim 只去两端）
- `guard_mockSentinelWithTrailingNewlineIsMock`：哨兵尾部换行被 trim，直通 mock

### G. 立体几何七段结构（6 个；结论精确字符串：二面角钝角、正切 −√6/3，U+2212）

- `dihedral_missingOnlyQuestion`：只缺题干，缺失清单恰好是 ["识别题干"]
- `dihedral_missingOnlySolutionSteps`：只缺完整解答，缺失清单恰好是 ["完整解答"]
- `dihedral_missingThreeSegmentsInFixedOrder`：三段缺失按固定顺序 ["思路分析", "得分点", "易错点"]
- `dihedral_conclusionExactThroughFullEnvelope`：信封全链路结论精确字符串不变，七段完整
- `dihedral_conclusionMinusSignIsUnicodeMinusU2212`：减号字符码点确为 U+2212（0x2212），不是 ASCII 连字符
- `dihedral_scorePointThreeExactString`：得分点 3 精确字符串一字不差

## 4. 生产代码改动确认：0 行

- `git diff origin/main --stat`：仅新增 2 个文件——测试文件
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV920Test.kt`
  与本文档 `docs-v920-photosolve-laneD.md`；`android/app/src/main/`、`ios/`、
  `app/`（v8.3）及所有数据文件 0 行改动。
- 本文件禁词 0 命中（全文无"叉乘/叉积"字样）；只用 `TEST-MOCK` 哨兵与
  `sk-mock-key` 虚构占位，不联网。

## 5. 本轮锁定的真实行为（首跑即通过的边界确认）

1. **time_out 不判超时**：`classifyIOException` 是子串匹配，下划线打断 "timeout"，
   按网络错误处理且 detail 原样保留；与之相对，`TimeOut` 驼峰因忽略大小写仍判超时。
2. **error.message 为 null / error 为空对象 / body 非 JSON / body 为空串**：
   四种畸形体一律回落为只剩状态码，不透传、不崩溃。
3. **空 Key 优先于 OCR 门**：守卫顺序 Key 空 → 哨兵 → OCR 门，空 Key + 空 OCR
   报"尚未配置"而非 OCR 错。
4. **结论减号码点锁定**：二面角结论 "−√6/3" 的减号确为 U+2212（0x2212），
   与 ASCII 连字符区分；得分点 3 精确字符串同步锁定。

## 6. iOS 侧等价行为静态核查（grep/源码核对，未声称 Xcode 编译）

核对文件：`ios/StudyBot/PhotoSolveService.swift`（533 行）。结论：与安卓同款契约。

- 端点与默认模型：`deepSeekURL()` / `doubaoURL()` 与 `defaultModel(for:)` 的
  `provider == "豆包"` 三元判定，与安卓 `endpointUrl` / `defaultModel` 一致；
  未知 provider 回落 DeepSeek。
- 守卫顺序：`solve()` 内 trim → 空 Key 抛 `noApiKey` → 哨兵直通 mock →
  OCR 门（`isDoubao` 豁免），与安卓 `PhotoSolveService.solve` 顺序一致；
  iOS trim 用 `whitespacesAndNewlines`，覆盖哨兵尾部换行用例。
- 请求构造：`callChatAPI` 内 model / messages（system 在前、user 在后）/
  temperature 0.2 / max_tokens 4096 / stream false；豆包 `image_url` 前缀
  `data:image/jpeg;base64,`，DeepSeek 只发纯文本；与本轮 A 组断言一致。
- 截断判定：`isTruncatedJSON` 与安卓 `isTruncatedJson` 同款算法
  （去空白后以 "{" 开头、抠不出合法对象、左花括号多于右花括号）。
- HTTP 错误：401/402/429/404 显式分支，默认分支 `HTTP <status>：<msg>`；
  403、空 body、非 JSON body、error 空对象均回落只剩状态码，与本轮 D 组一致；
  content 为 null 时 `as? String` 取不到，走"返回内容为空或格式异常"，与 D 组一致。
- 解析宽容：`fromModelText` 的 `strArray` 覆盖数组 / 字符串单值 / 混杂数组过滤，
  与安卓 `strList` 同款；`isComplete` / `missingSegments` 顺序与安卓一致。
- 二面角结论：iOS mock 只有二次函数一道题，无二面角 mock 可供核对；
  G 组断言的是安卓测试夹具 JSON 经共享解析路径（`fromModelText` 同款逻辑）
  的七段结构，非 iOS 侧新增内容。

静态核查发现的两处既有细微分歧（本轮未改，不属本线范围，记档供协调人定夺）：

1. **布尔型 error.message**：安卓默认分支透传字面量（v9.19 已锁定 `HTTP 500：true`），
   iOS 默认分支只取 `as? String` 的 message，布尔型回落为只剩状态码。
2. **纯空白字符串元素过滤**：安卓 `strList` 用 `isNotBlank` 过滤，
   iOS `strArray` 用 `!isEmpty` 过滤，纯空白字符串元素在 iOS 会被保留、在安卓会被滤除。

## 7. 未验证 / 仍需真机 + 真实 Key 验证的事项

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。
2. 真实 DeepSeek / 豆包 Key 的在线链路（OCR → 调接口 → 解析）仍需真机 + 真实 Key 验证；本轮全部用 TEST-MOCK 哨兵与本地模拟服务端返回，未联网。
3. iOS 侧未做 Xcode 编译验证；本轮只做源码静态核对。
4. 第 6 节的两处既有 iOS/安卓细微分歧（布尔型 message、纯空白元素过滤）未统一，需协调人定夺是否对齐。
5. 本分支未合入 main，合入由协调人统一做。
