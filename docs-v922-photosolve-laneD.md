# StudyBot v9.22 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v922-photosolve-test`（自 origin/main `3b30116` 切出）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `git fetch origin` 后 `origin/main` = `3b30116`，与任务给定基线一致。
- 基线主线已有 **467 个** JVM 用例（14 个测试类），与任务所述一致：
  LaneAFixes 10 + Protocol 20 + V97 23 + V99 46 + V910 29 + V914 27 +
  V915 44 + V916 43 + V917 43 + V918 44 + V919 42 + V920 43 + V921 53 = 467。
  （注：v9.21 文档称“新增 45 个、合计 459 个”，实测 V921 文件含 53 个 @Test——
  其中 8 个 Lane A 对齐契约用例未计入该文档的 45 个；467 = 459 + 8，
  以本轮实测 grep 计数为准。）
- 本轮新增 **46 个**用例，合计 **513 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v922-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与 v9.21 相同）。

- 新类单独跑：首跑编译期修正 2 处 import（`double`/`int`/`boolean` 扩展属性与
  `assertNotEquals`，与用例逻辑无关），修正后首跑即 **OK (46 tests)**，0 失败。
- 全量 14 个类合跑：**OK (513 tests)**，0 失败。旧 13 个类共 467 个用例，无回归。
- 总计：**513 个 JVM 用例**（467 + 46），0 失败。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 新增用例清单（46 个，文件 `android/app/src/test/.../PhotoSolveProtocolV922Test.kt`）

### A. 双 Key 请求构造与异常路径（7 个）

- `request_deepSeekWithImageIgnoresImage`：DeepSeek 即使传了图片 base64 也只发纯文字
- `request_doubaoNullImageDegradesToText`：豆包图片 base64 为 null，退化纯文字
- `request_modelEmptyStringPreservedVerbatim`：模型名为空串，原样透传（兜底是 Service 层职责）
- `request_unknownProviderFallsBackDeepSeekEndpointAndModel`：未知 provider（"豆包x"、空串）回落 DeepSeek 端点与模型
- `request_doubaoEmptyOcrWithImageTextIsFixedPromptOnly`：豆包空串 OCR + 图片，text 恰好等于固定提示句
- `request_deepSeekBlankOcrTextIsFixedPromptOnly`：DeepSeek 纯空白 OCR 不拼 OCR 段，text 恰好等于固定提示句
- `request_envelopeConstantsExact`：temperature 0.2 / max_tokens 4096 / stream false / system 在前 user 在后

### B. 截断 / 围栏边界（6 个）

- `truncated_emptyStringIsFalse`：空串不判截断，parse 走原文兜底为空步骤
- `truncated_plainTextWithBracesBalancedIsFalse`：纯文本含花括号不判截断，整段原文当单步解答
- `truncated_onlyOpenBraceIsTrue`：仅一个 "{" 判截断
- `truncated_twoLevelsUnclosedIsTrue`：两层嵌套全未闭合（左 2 右 0）判截断
- `truncated_innerObjectRescuesOuterTruncationIsFalse`：外层截断、内层完整对象可抠出，不判截断
- `truncated_bracesInsideStringValueDoNotBreakCompleteJson`：字符串值内花括号不影响完整 JSON 判定

### C. parseResult 类型宽容（10 个；与 v9.21 Lane A 的 iOS 对齐修复一致）

- `parse_http500FloatMessageExactFullString`：500 + 浮点 1.5 全串锁定
- `parse_http500NegativeZeroKeepsLiteral`：message 为 -0，字面量 "-0" 透传
- `parse_http500LargeIntegerKeepsLiteral`：message 为 9999999999，字面量原样透传
- `parse_scorePointsNullElementFiltered`：得分点数组含 null 元素滤除，只留有效
- `parse_stepsMixedNumberAndBooleanFiltered`：步骤混杂数字 42 与布尔 true，只留字符串
- `parse_questionNumericFallsBackEmpty`：question 数字型 123 置空，缺失只剩"识别题干"
- `parse_analysisNullFallsBackEmpty`：analysis 为 null 置空，缺失只剩"思路分析"
- `parse_emptyObjectAllSevenMissingInFixedOrder`：空对象 {} 七段全缺失，固定顺序
- `parse_plainTextFallbackSingleStepMissingOthers`：纯文本走单步兜底，缺失除"完整解答"外六段
- `parse_stepsObjectValueFilteredToEmpty`：solution_steps 为 JSON 对象时滤空，缺失只剩"完整解答"

### D. HTTP 错误组合（6 个）

- `combo_401Then200Success`：401（Key 无效）→ 200 成功
- `combo_429Then402Then200Success`：429（限流）→ 402（余额不足）→ 200 成功
- `combo_500StringMessageThen200Success`：500 + "model overloaded" → 200 成功
- `combo_503EmptyBodyFallsBackToStatusOnly`：503 + 空 body，回落只剩 "HTTP 503"
- `combo_500NullBodyFallsBackToStatusOnly`：500 + null body，回落只剩 "HTTP 500"
- `combo_200TruncatedThen200Success`：200 内容截断 → 200 成功

### E. classifyIOException 边界（6 个）

- `classify_socketTimeoutExceptionIsTimeout`：SocketTimeoutException 走类型分支判超时
- `classify_timeoutAtStartOfMessageIsTimeout`："timeout occurred" 句首命中判超时
- `classify_timedOutUppercaseIsTimeout`："READ TIMED OUT" 全大写命中判超时
- `classify_connectionTimeoutUnderscoreIsTimeout`："connection_timeout" 含连续 timeout 判超时
- `classify_emptyStringMessageIsUnknownNetworkError`：空串 message 回落"未知网络错误"
- `classify_connectionRefusedIsNetworkErrorWithDetail`："Connection refused" 按网络错误且原样保留 detail

### F. 手动开始守卫顺序（5 个）

- `guard_mockSentinelWithSpacesAndTabsIsMock`：哨兵前后空格加制表符被 trim，直通 mock
- `guard_emptyKeyBeatsDoubaoOcrGate`：空串 Key 先于豆包 OCR 门，报"尚未配置"
- `guard_nonMockKeyDeepSeekBlankOcrThrowsOcrEmpty`：非哨兵 Key + DeepSeek + 空 OCR，落在 OCR 门
- `guard_nonMockKeyDoubaoBlankOcrProceeds`：非哨兵 Key + 豆包 + 空 OCR，豁免 OCR 门正常放行
- `guard_mockSentinelLowercaseIsNotMock`：小写 "test-mock" 不是哨兵，区分大小写

### G. 立体几何七段结构（6 个；结论精确字符串：二面角钝角、正切 −√6/3，U+2212）

- `dihedral_missingOnlyQuestion`：只缺识别题干，缺失清单恰好是 ["识别题干"]
- `dihedral_missingOnlySolutionSteps`：只缺完整解答，缺失清单恰好是 ["完整解答"]
- `dihedral_missingOnlyPitfalls`：只缺易错点，缺失清单恰好是 ["易错点"]
- `dihedral_stepThreeExactString`：第 3 步精确字符串一字不差（Rt△A1EA、AE=√6/2、tan∠A1EA=√6/3）
- `dihedral_scorePointThreeExactString`：得分点 3 精确字符串一字不差（"判断钝角取负，得 −√6/3"）
- `dihedral_conclusionMinusSignIsUnicodeMinus`：结论全串精确，减号为 U+2212（−）而非 ASCII 连字符

## 4. 生产代码改动确认：0 行

- `git diff origin/main --stat`：仅新增 2 个文件——测试文件
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV922Test.kt`
  与本文档 `docs-v922-photosolve-laneD.md`；`android/app/src/main/`、`ios/`、
  `app/`（v8.3）及所有数据文件 0 行改动。
- 本文件禁词 0 命中；只用 `TEST-MOCK` 哨兵与
  `sk-mock-key` 虚构占位，不联网。

## 5. 本轮锁定的真实行为（首跑即通过的边界确认）

1. **-0 不是空值也不是 0**：`error.message` 为 -0 时透传 `HTTP 500：-0`；
   大整数 9999999999 同样原样透传字面量。
2. **"connection_timeout" 判超时、"timed-out" 不判**：子串匹配只认连续的
   "timeout" / "timed out"；下划线在 timeout 之前不打断子串本身，
   只有插进 timeout / timed out 中间才打断（与 v9.20 "time_out"、
   v9.21 "timed-out" 同一规则）。
3. **内层完整对象可抠出**：`{"a":{"b":"x"}` 外层截断时 extract 从第二个 "{"
   抠出 `{"b":"x"}`，不判截断；与 v9.21"首对象截断后对象完整"同一收益。
4. **字符串值内花括号不破坏提取**：`{"question":"{函数}最值",...}` 完整解析，
   question 原样保留值内花括号。
5. **哨兵判定区分大小写**："test-mock" 不是哨兵；"TEST-MOCK-EXTRA" 不是哨兵
   （v9.21）；精确相等才直通 mock。
6. **结论减号是 U+2212**：二面角结论与得分点 3 中的 "−√6/3" 用 Unicode 减号，
   断言同时排除 ASCII 连字符写法 "-√6/3"（"A1-BD-C1" 中的连字符仍是 ASCII，
   断言只针对 √6/3 前的减号）。

## 6. iOS 侧等价行为静态核查（grep/源码核对，未声称 Xcode 编译）

核对文件：`ios/StudyBot/PhotoSolveService.swift`（551 行）。
**本轮任务要求的 v9.21 两处对齐，在 iOS 源码中均已在位**（v9.21 Lane A
已落盘进 main=3b30116，与 v9.21 文档核对时"仍停在基线未落盘"的状态不同）：

1. **数字/布尔型 error.message 透传字面量**（`mapHTTPError` 默认分支，
   约第 346–380 行）：`raw as? String` 取字符串；`raw as? NSNumber` 时用
   `String(describing:)` 透传字面量，注释明确说明 `NSNumber(true).stringValue`
   是 "1"、须用 `String(describing:)` 才能得 "true"；透传前仍做
   `trimmingCharacters` 非空白校验，纯空白字符串回落只剩状态码。
   与本轮 C 组 `parse_http500FloatMessageExactFullString`（1.5 全串）、
   `parse_http500NegativeZeroKeepsLiteral`（-0）、`parse_http500LargeIntegerKeepsLiteral`
   及 v9.21 D 组（0 / -5 / false）锁定的安卓行为一致。
2. **纯空白字符串元素过滤**（`strArray`，约第 82–93 行）：`nonBlank`
   用 `trimmingCharacters(in: .whitespacesAndNewlines).isEmpty` 判定，
   `[String]` 数组分支、`[Any]` 混杂数组分支与字符串单值分支三路均过滤，
   与安卓 `strList` 的 `isNotBlank` 口径一致。
   与本轮 C 组 `parse_scorePointsNullElementFiltered`、
   `parse_stepsMixedNumberAndBooleanFiltered`、
   `parse_stepsObjectValueFilteredToEmpty` 及 v9.21 C 组锁定的安卓行为一致。

其余契约点与安卓一致（抽查）：守卫顺序 trim → 空 Key → 哨兵直通 mock →
OCR 门（豆包豁免）；`callChatAPI` 内 model / messages（system 在前、user 在后）/
temperature 0.2 / max_tokens 4096 / stream false；豆包 `image_url` 前缀
`data:image/jpeg;base64,`，DeepSeek 只发纯文本；`isTruncatedJSON` 与
`extractJSONObject` 同款算法（逐个 "{" 尝试）；401/402/429/404 显式分支；
content 为空串时走"返回内容为空或格式异常"。

仍观察到两处不在本轮任务范围的既有细微分歧，记档供协调人定夺
（与 v9.21 文档第 6 节第 3、4 项相同，基线未变）：

3. **isComplete 的空白判定**：安卓用 `isNotBlank`，iOS 用 `isEmpty`——纯空白
   字符串字段在 iOS 算"完整段"，在安卓算缺失。
4. **豆包图片守卫**：安卓用 `isNullOrBlank`（纯空白 base64 退化纯文字），
   iOS `callChatAPI` 只判 `!b64.isEmpty`，纯空白 base64 会拼出 image_url。

## 7. 未验证 / 仍需真机 + 真实 Key 验证的事项

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。
2. 真实 DeepSeek / 豆包 Key 的在线链路（OCR → 调接口 → 解析）仍需真机 + 真实 Key 验证；本轮全部用 TEST-MOCK 哨兵与本地模拟服务端返回，未联网。
3. iOS 侧未做 Xcode 编译验证；本轮只做源码静态核对。
4. 第 6 节的两处既有细微分歧（isComplete 空白判定、豆包图片守卫）未统一，需协调人定夺。
5. 本分支未合入 main，合入由协调人统一做。

## 8. 遗留问题

- 无新增失败用例；513/513 全绿。
- v9.21 遗留仍在（本线无关，未动）：两处读数兜底默认值与数据默认值不一致待对齐；
  生物 3D 抽查样本池已抽完，后续复抽最久样本；v9.21 文档第 6 节的两处 Lane A
  对齐分歧（数字/布尔 message、纯空白元素过滤）已随 Lane A 落盘解决，
  本轮已在 iOS 源码中核对在位。
- 本轮新增的 `simulateServiceResponse` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
