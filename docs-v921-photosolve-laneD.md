# StudyBot v9.21 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v921-photosolve-test`（自 origin/main `466513e` 切出）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `git fetch origin` 后 `origin/main` = `466513e`，与任务给定基线一致。
- 基线主线已有 **414 个** JVM 用例（12 个测试类），与任务所述一致：
  LaneAFixes 10 + Protocol 20 + V97 23 + V99 46 + V910 29 + V914 27 +
  V915 44 + V916 43 + V917 43 + V918 44 + V919 42 + V920 43 = 414。
- 本轮新增 **45 个**用例，合计 **459 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v921-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与 v9.20 相同）。

- 新类单独跑：首跑即 **OK (45 tests)**，0 失败（仅一次编译期修正：补 `assertNull` import，
  与用例逻辑无关）。
- 全量 13 个类合跑：**OK (459 tests)**，0 失败。旧 12 个类共 414 个用例，无回归。
- 总计：**459 个 JVM 用例**（414 + 45），0 失败。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 新增用例清单（45 个，文件 `android/app/src/test/.../PhotoSolveProtocolV921Test.kt`）

### A. 双 Key 请求构造（6 个）

- `request_doubaoEmptyStringImageDegradesToText`：豆包图片 base64 为空串，退化纯文字，不拼空 image_url
- `request_doubaoEpModelIdWithImageKeepsEpAndImage`：豆包 ep- 接入点 ID + 图片，模型名原样保留、image_url 同时存在
- `request_deepSeekOcrWithTabsPreservedVerbatim`：OCR 含制表符与换行，DeepSeek 内容里原样保留
- `request_doubaoOcrWithEmojiRoundTrip`：豆包 OCR 含 emoji，JSON 往返原样保留
- `request_deepSeekModelNameWithSpacesPreservedVerbatim`：模型名两端空格原样透传（trim 是 Service 层职责）
- `request_doubaoWhitespaceOcrWithImageTextIsFixedPromptOnly`：豆包纯空白 OCR + 图片，text 恰好等于固定提示句

### B. 截断 / 围栏边界（6 个）

- `truncated_leadingWhitespaceBeforeValidJsonIsFalse`：前导空白 + 完整 JSON 不判截断
- `truncated_deeplyNestedThreeLevelsUnclosedIsTrue`：三层嵌套未闭合（左 3 右 0）判截断
- `truncated_unclosedStringValueWithBalancedBracesIsFalse`：字符串值未闭合但括号平衡，不判截断、原文兜底
- `truncated_arrayValueUnclosedIsTrue`：数组值未闭合判截断
- `truncated_secondObjectCompleteAfterTruncatedFirstIsFalse`：首对象截断、后对象完整可抠出，不判截断
- `truncated_completeFirstObjectShieldsTruncatedSecondIsFalse`：首对象完整屏蔽后半截断，不判截断

### C. parseResult 类型宽容（8 个；与 v9.21 Lane A 的 iOS 对齐修复一致：纯空白元素滤除）

- `parse_scorePointsBlankOnlyArrayFilteredToEmpty`：得分点全纯空白数组滤空，缺失只剩"得分点"
- `parse_pitfallsBlankElementsMixedWithValidFiltered`：易错点空白与有效混杂只留有效
- `parse_stepsBlankOnlyArrayFilteredToEmpty`：步骤全纯空白数组滤空，缺失只剩"完整解答"
- `parse_stepsSingleBlankStringFilteredToEmpty`：步骤单个纯空白字符串滤空
- `parse_allThreeListsBlankOnlyMissingInFixedOrder`：三个列表全纯空白，缺失按固定顺序 ["完整解答", "得分点", "易错点"]
- `parse_subjectBooleanFallsBackEmpty`：subject 布尔型 true 置空，缺失只剩"学科"
- `parse_stepsElementsWithSpacesKeptVerbatim`：有效元素两端空格原样保留（过滤不 trim）
- `parse_scorePointsSingleBlankStringFilteredToEmpty`：得分点单个纯空白字符串滤空

### D. mapHttpError 默认分支与 HTTP 错误组合（7 个；与 v9.21 Lane A 的 iOS 对齐修复一致：数字/布尔型 error.message 透传字面量）

- `default_500NumericZeroKeepsLiteral`：message 为数字 0，透传 "HTTP 500：0"（0 不是空值）
- `default_500NegativeNumberKeepsLiteral`：message 为 -5，透传 "HTTP 500：-5"
- `default_500FloatKeepsLiteral`：message 为 1.5，透传 "HTTP 500：1.5"
- `default_500BooleanFalseKeepsLiteral`：message 为布尔 false，透传 "HTTP 500：false"
- `default_500ErrorIsPlainStringFallsBackToStatusOnly`：error 本身为字符串，回落只剩状态码
- `combo_doubao404ThenDeepSeek404Then200Success`：豆包 404（ep- 提示）→ DeepSeek 404（通用提示）→ 200 成功
- `combo_200WithEmptyStringContentThrowsBadResponse`：200 但 content 为空串，走"返回内容为空或格式异常"

### E. classifyIOException 边界（6 个）

- `classify_timeoutMixedCaseTiMeOuTIsTimeout`：TiMeOuT 大小写混合判超时
- `classify_timedOutWithTrailingPeriodIsTimeout`："Read timed out." 句尾带句号判超时
- `classify_timeoutExceptionWordInMessageIsTimeout`：message 含 "TimeoutException" 字样判超时
- `classify_ioExceptionNullMessageIsUnknownNetworkError`：IOException 无 message（null）回落"未知网络错误"
- `classify_interruptedIOExceptionWithTimeoutWordStillTimeout`：InterruptedIOException 含超时词仍走类型分支判超时
- `classify_timedOutHyphenatedIsNotTimeout`："timed-out" 连字符打断子串，按网络错误处理

### F. 手动开始守卫顺序（5 个）

- `guard_mockSentinelWithLeadingTabIsMock`：哨兵前导制表符被 trim，直通 mock
- `guard_mockSentinelBeatsWhitespaceOcrGate`：哨兵先于纯空白 OCR 门
- `guard_spacesOnlyKeyBeatsDoubaoOcrGate`：纯空格 Key 先于豆包 OCR 门，报"尚未配置"（豆包豁免只豁免 OCR 门）
- `guard_nonMockKeyWithSurroundingSpacesProceeds`：非哨兵 Key 两端空格正常放行
- `guard_keyIsMockSentinelPrefixIsNotMock`：哨兵加后缀不是哨兵（精确相等，非前缀匹配）

### G. 立体几何七段结构（7 个；结论精确字符串：二面角钝角、正切 −√6/3，U+2212）

- `dihedral_missingOnlyAnalysis`：只缺思路分析，缺失清单恰好是 ["思路分析"]
- `dihedral_missingOnlyScorePoints`：只缺得分点，缺失清单恰好是 ["得分点"]
- `dihedral_missingOnlyConclusion`：只缺结论，缺失清单恰好是 ["结论"]
- `dihedral_analysisMentionsObtuseAndNegativeSign`：分析段同时提及"钝角"与"取负"
- `dihedral_conclusionExactThroughDoubaoEnvelope`：豆包信封全链路结论精确，七段完整
- `dihedral_pitfallTwoExactString`：易错点 2 精确字符串一字不差（正值 √6/3 写法，无减号）
- `dihedral_scorePointOneExactString`：得分点 1 精确字符串一字不差

## 4. 生产代码改动确认：0 行

- `git diff origin/main --stat`：仅新增 2 个文件——测试文件
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV921Test.kt`
  与本文档 `docs-v921-photosolve-laneD.md`；`android/app/src/main/`、`ios/`、
  `app/`（v8.3）及所有数据文件 0 行改动。
- 本文件禁词 0 命中；只用 `TEST-MOCK` 哨兵与
  `sk-mock-key` 虚构占位，不联网。

## 5. 本轮锁定的真实行为（首跑即通过的边界确认）

1. **数字 0 不是空值**：`error.message` 为 0 时透传 `HTTP 500：0`；-5、1.5、false
   同一路透传字面量；`error` 本身为字符串时回落只剩状态码。
2. **纯空白元素滤除不 trim 有效元素**：`[" ", "\t", ""]` 滤空，`["  第1步：算。  "]`
   原样保留；单个纯空白字符串同样滤空（C 组 8 个用例锁定安卓侧目标行为）。
3. **"timed-out" 连字符不断言超时**：与 v9.20 "time_out" 下划线打断同一规则，
   子串匹配只认连续的 "timeout" / "timed out"。
4. **完整首对象屏蔽后半截断**：`extractJsonObject` 逐个 "{" 尝试，首对象完整即
   返回、不判截断；首对象截断而后对象完整时同样抠出后对象。
5. **哨兵精确相等**："TEST-MOCK-EXTRA" 不是哨兵；" sk-mock-key " trim 后仍不是哨兵。

## 6. iOS 侧等价行为静态核查（grep/源码核对，未声称 Xcode 编译）

核对文件：`ios/StudyBot/PhotoSolveService.swift`（533 行）。结论：除下列两处
既有分歧外，与安卓同款契约。

- 端点与默认模型：`deepSeekURL()` / `doubaoURL()` 与 `defaultModel(for:)` 的
  `provider == "豆包"` 三元判定，与安卓 `endpointUrl` / `defaultModel` 一致；
  未知 provider 回落 DeepSeek。
- 守卫顺序：`solve()` 内 trim（`whitespacesAndNewlines`，覆盖制表符与换行）→
  空 Key 抛 `noApiKey` → 哨兵直通 mock → OCR 门（`isDoubao` 豁免），与安卓
  `PhotoSolveService.solve` 顺序一致；本轮 F 组断言与该顺序一致。
- 请求构造：`callChatAPI` 内 model / messages（system 在前、user 在后）/
  temperature 0.2 / max_tokens 4096 / stream false；豆包 `image_url` 前缀
  `data:image/jpeg;base64,`，DeepSeek 只发纯文本；与本轮 A 组断言一致。
- 截断判定：`isTruncatedJSON` 与安卓 `isTruncatedJson` 同款算法
  （去空白后以 "{" 开头、抠不出合法对象、左花括号多于右花括号）；`extractJSONObject`
  同样逐个 "{" 尝试，与本轮 B 组"后对象完整可抠出"一致。
- HTTP 错误：401/402/429/404 显式分支；content 为空串时 `!content…isEmpty`
  守卫走"返回内容为空或格式异常"，与本轮 D 组一致。
- 解析宽容：`fromModelText` 的 `strArray` 覆盖数组 / 字符串单值 / 混杂数组过滤，
  与安卓 `strList` 同款；`isComplete` / `missingSegments` 顺序与安卓一致。
- 二面角结论：iOS mock 只有二次函数一道题，无二面角 mock 可供核对；
  G 组断言的是安卓测试夹具 JSON 经共享解析路径（`fromModelText` 同款逻辑）
  的七段结构，非 iOS 侧新增内容。

静态核查确认的两处既有分歧（本轮未改，属 v9.21 Lane A 对齐范围；Lane A 分支
`v921-fix` 截至本轮核对时仍停在基线 `466513e`、未落盘，故基线现状如下）：

1. **数字/布尔型 error.message**：安卓默认分支透传字面量（本轮 D 组锁定
   `HTTP 500：0` / `-5` / `1.5` / `false`），iOS `mapHTTPError` 默认分支只取
   `as? String` 的 message，数字/布尔型回落为只剩状态码。
2. **纯空白字符串元素过滤**：安卓 `strList` 用 `isNotBlank` 过滤，iOS `strArray`
   对纯字符串数组直接原样返回（不过滤），混杂数组只滤 `!isEmpty`；单值分支
   iOS 只判 `!isEmpty`，纯空白单值会被保留为一个元素，安卓滤除。

另观察到两处不在本轮任务范围的既有细微分歧，记档供协调人定夺：

3. **isComplete 的空白判定**：安卓用 `isNotBlank`，iOS 用 `isEmpty`——纯空白
   字符串字段在 iOS 算"完整段"，在安卓算缺失。
4. **豆包图片守卫**：安卓用 `isNullOrBlank`（纯空白 base64 退化纯文字），
   iOS `callChatAPI` 只判 `!b64.isEmpty`，纯空白 base64 会拼出 image_url。

## 7. 未验证 / 仍需真机 + 真实 Key 验证的事项

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。
2. 真实 DeepSeek / 豆包 Key 的在线链路（OCR → 调接口 → 解析）仍需真机 + 真实 Key 验证；本轮全部用 TEST-MOCK 哨兵与本地模拟服务端返回，未联网。
3. iOS 侧未做 Xcode 编译验证；本轮只做源码静态核对。
4. 第 6 节的两处 Lane A 对齐分歧（数字/布尔 message、纯空白元素过滤）与另两处观察到的分歧未统一，需 Lane A 落盘后复核。
5. 本分支未合入 main，合入由协调人统一做。

## 8. 遗留问题

- 无新增失败用例；459/459 全绿。
- v9.20 遗留仍在（本线无关，未动）：拍照 iOS/安卓两处细微分歧（布尔型 error.message、
  纯空白字符串元素）待对齐——即本轮第 6 节记档的两处，属 Lane A 范围；两处读数兜底
  默认值与数据默认值不一致待对齐；生物 3D 抽查样本池已抽完，后续复抽最久样本。
- 本轮新增的 `simulateServiceResponse` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
