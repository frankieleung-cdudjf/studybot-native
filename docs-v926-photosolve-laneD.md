# StudyBot v9.26 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v926-photosolve-test`（自 origin/main `be825eb` 切出，独立 worktree
`app-native-v926-photosolve-test`，未动主检出，不合入 main）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `origin/main` = `be825eb`（v9.25 已合入），与任务给定基线一致。
- 基线主线已有 **611 个** JVM 用例（17 个测试类，含 v9.25 新增的 45 个），
  与任务所述一致（grep `@Test` 计数 611）。
- 本轮新增 **42 个**用例，合计 **653 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21.0.13.1（`~/jdk-21`，本沙箱实际可用）+
`~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v926-test-out`（新类）与 `~/workspace/.v926-test-out-full`（全量），
运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，与 v9.22–v9.25 相同。

- 新类单独跑：首跑即 **OK (42 tests)**，0 失败，无编译期修正。
- 全量 17 个类合跑：**OK (653 tests)**，0 失败。旧 16 个类共 611 个用例，无回归。
- 总计：**653 个 JVM 用例**（611 + 42），0 失败。
- `scripts/check-photosolve-v99.py`：**33 passed, 0 failed**（与 v9.24/v9.25 基线一致）。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 去重方法与结果

写前通读 be825eb 的 V920–V925 五个测试文件（共 206 个用例）与当时的协议文件，
逐条核对 42 条候选的输入与断言组合。26 条候选与 V920–V925 重复（或同分支同输入），
已删掉并用备选顶上，替换清单写在新文件头注释（①–㉖）；其余 16 条原样保留。
本文件不含与 V920–V925 相同输入+断言的用例。

## 4. 新增用例清单（42 个，文件 `android/app/src/test/.../PhotoSolveProtocolV926Test.kt`）

### A. 双 Key 请求构造（6 个）

- `request_lowercaseDeepseekFallsBackToDeepSeekDefaults`：provider 小写 "deepseek"
  回落 DeepSeek 端点 + 默认模型 deepseek-chat，纯文字
- `request_doubaoModelNameWithSpacesPreservedVerbatim`：豆包 model 名带前后空格原样透传
- `request_deepSeekOcrWithQuotesAndBracesRoundTripExact`：OCR 含引号/花括号，
  DeepSeek 路 user 文本全串精确相等
- `request_doubaoProviderNameWithTrailingSpaceFallsBackToDeepSeek`：provider "豆包 "
  尾空格回落 DeepSeek，传图也不发 image_url
- `request_deepSeekWhitespaceOnlyImageStaysTextOnly`：DeepSeek 传纯空白串 base64 仍纯文字
- `request_lowercaseDeepseekWithImageStaysTextOnly`：小写 "deepseek" 传非空 base64 仍纯文字

### B. 截断 / 围栏边界（6 个）

- `truncated_preambleWithBracesAndTrailingProseExtractsValidObject`：前言 {函数} +
  合法 JSON + 尾巴文字，仍抠出合法 JSON
- `truncated_preambleBeforeTruncatedJsonIsFalse`：前言 + 截断 JSON，不判截断
- `parse_subjectAsNestedObjectFallsBackEmpty`：subject 嵌套对象置空，缺失 ["学科"]
- `extract_twoCompleteObjectsSideBySideReturnsSecond`：两个完整对象并列，抠出后一个
- `truncated_emptyBracesWithTrailingProseIsFalse`："{} 结束" 抠出 {}、不判截断、parse 为空
- `truncated_unclosedQuestionStringIsTrue`：无右括号的 `{"question":"x` 判截断

### C. parseResult 类型宽容（6 个）

- `parse_solutionStepsNumericFallsBackEmpty`：solution_steps 数字 → 步骤空
- `parse_conclusionNumericFallsBackEmpty`：conclusion 数字 → 结论空
- `parse_subjectAsArrayFallsBackEmpty`：subject 数组 → 学科空
- `parse_analysisNumericFallsBackEmpty`：analysis 数字 → 思路空
- `parse_scorePointsMixedWithEmptyStringKeepsOnlyFirst`：混杂 + 空串只剩 ["得分点1"]
- `parse_pitfallsSingleBlankStringFilteredToEmpty`：pitfalls 单个空白串 " " → 易错点空

### D. HTTP 错误组合（6 个）

- `default_503BooleanMessageKeepsLiteral`：503 布尔 message 透传 "HTTP 503：true"
- `default_500ErrorNumericFallsBackToStatusOnly`：500 error 为数字 → 只剩 HTTP 500
- `default_500BodyJsonArrayFallsBackToStatusOnly`：500 body 为 JSON 数组 → 只剩 HTTP 500
- `combo_201SuccessParses`：201 成功解析，七段完整
- `default_503WithMessageKeepsStatusAndMessage`：503 带 message 保留 "HTTP 503：…"
- `combo_500Then429Then200Success`：500 → 429 → 200，两次文案定性不同，第三次完整解析

### E. IOException 分类边界（6 个）

- `classify_timeHyphenOutIsNotTimeout`："time-out" 带连字符不判超时
- `classify_timedOutLowercaseMidSentenceIsTimeout`：句中小写 "timed out" 判超时
- `classify_timeoutCapitalizedFirstLetterIsTimeout`：首字母大写 "Timeout" 判超时
- `classify_interruptedIOExceptionNullMessageIsTimeout`：InterruptedIOException null
  message 仍判超时（类型分支优先）
- `classify_connectionResetByPeerIsNetworkError`："Connection reset by peer" 判网络错误
- `classify_unknownHostExceptionKeepsDetailVerbatim`："UnknownHostException:
  api.deepseek.com" 判网络错误且 detail 原样保留

### F. 手动开始守卫顺序（6 个）

- `guard_emptyKeyWithEmptyProviderBeatsOcrGate`：空 Key + 空 OCR + provider 空串 → Key 门
- `guard_emptyKeyWithLowercaseDeepseekBeatsOcrGate`：空 Key + 小写 "deepseek" → Key 门
- `guard_keyWithNewlineAndTabAroundMockSentinelIsMock`："\nTEST-MOCK\t" trim 后为哨兵
- `guard_mockSentinelWithEmptyProviderBeatsOcrGate`：哨兵 + provider 空串 + 空 OCR → mock
- `guard_trailingSpaceDeepSeekProviderIsOcrGated`：占位 Key + "DeepSeek " 尾空格 → OCR 门
- `guard_lowercaseDeepseekProviderIsOcrGated`：占位 Key + 小写 "deepseek" → OCR 门

### G. 立体几何七段结构（6 个，结论精确字符串：二面角钝角、正切 −√6/3，U+2212）

- `dihedral_missingAnalysisAndScorePointsInFixedOrder`：缺 analysis + score_points，
  缺失 ["思路分析", "得分点"]
- `dihedral_missingScorePointsAndPitfallsInFixedOrder`：缺 score_points + pitfalls，
  缺失 ["得分点", "易错点"]
- `dihedral_missingSolutionStepsAndConclusionInFixedOrder`：缺 solution_steps + conclusion，
  缺失 ["完整解答", "结论"]
- `dihedral_missingQuestionSubjectAndConclusionInFixedOrder`：题干 + 学科 + 结论三缺，
  缺失 ["识别题干", "学科", "结论"]
- `dihedral_scorePointsAsPlainStringBecomesSinglePoint`：score_points 字符串单值收为 1 点，
  七段仍完整、结论精确
- `dihedral_conclusionWithTrailingSpaceIsNotExactButComplete`：结论精确串后加尾随空格，
  与精确字符串不等、但 isComplete 仍为真

## 5. iOS 静态核对（无 Xcode，不声称编译；对照 `ios/StudyBot/PhotoSolveService.swift`）

### ① 守卫顺序

- iOS `solve()` 顺序：key trim → 空 Key → **零尺寸图片守卫** → 哨兵 mock →
  model 回填 → 压缩 → OCR → OCR 门（非豆包且 OCR 空白）。
- 安卓 `PhotoSolveService.solve()` 顺序：key trim → 空 Key → model 回填 →
  读图压缩（失败报“读取照片失败”）→ 哨兵 mock → OCR → OCR 门。
- 对照结论：两端 Key 门与哨兵门相对顺序一致（Key 门 → 图片可读性守卫 → 哨兵 →
  OCR 门）；iOS 零尺寸守卫与安卓读图失败守卫意图等价、实现不同（iOS 显式 size 检查，
  安卓解码失败返回 null），V925 `manualStart_badBitmapBeatsMockSentinel` 已锁定 iOS 侧
  “坏图先于哨兵”。唯一顺序差异：model 回填位置——安卓在哨兵之前、iOS 在哨兵之后
  （mock 路不使用 model，无行为影响）。

### ② strArray 空白过滤

- 任务所述旧差异在 be825eb 上**已不存在**：iOS `strArray` 已在 v9.21 改为
  `nonBlank`（trim 后非空）过滤，与安卓 `isNotBlank` 等价；单值字符串分支同样
  用 `nonBlank` 把关。
- 仍存在的相邻差异（未改生产代码，仅记录）：iOS `isComplete` / `missingSegments` /
  `isEmpty` 用 `isEmpty`（非 blank-aware），安卓 `isComplete` / `missingSegments`
  用 `isBlank`——iOS 上纯空白字符串字段会被判“完整”，安卓判缺失。
- 另一相邻差异：iOS `callChatAPI` 豆包发图条件用 `!b64.isEmpty`（非 blank-aware），
  安卓 `buildRequestJson` 用 `isNullOrBlank`——iOS 上 base64 为纯空白串时会发出
  `data:image/jpeg;base64,   ` 的 image_url，安卓退化纯文字。

### ③ mapHTTPError 默认分支

- iOS 默认分支：`error.message` 为字符串 → 原样；NSNumber → `String(describing:)`
  （布尔 true → "true"，数字 → 字面量）；数组/对象/null → 回落只剩状态码；
  空白字符串 message → 回落；error 非对象 / body 非 JSON → 回落。
  与安卓 `jsonPrimitive.contentOrNull` + 异常捕获回落的行为**基本等价**，
  布尔/数组型差异已在 v9.21 对齐。
- 剩余边缘（未验证，不声称等价）：NSNumber 浮点大数的 `String(describing:)`
  格式（如科学计数法）可能与安卓 jsonPrimitive 字面量写法不同。

## 6. 语文 / 地理残留核对（be825eb）

- 语文 live 残留 **0**（按 v9.12–v9.25 同口径）：live 文件（kt/swift/json，非测试）
  `"subject": "语文"` 0 命中；`yuwen` / `语文学科` / `语文题库` / `语文科目` /
  `七科` 0 命中。剩余 135 行含“语文”的 live 行全部是 `index.json` 批次说明与
  各卷 `answerNote` 来源备注里的“语文零新增（已彻底删除，本线只做 5/6 科）”
  历史记录，非语文题库内容；`"subject": "语文"` 字面命中仅见于复核报告 .md
  正文（报告引用检查模式本身），与 v9.25 分类一致。
- 地理题库 live 残留 **0**（菜单/考点/2D 图除外）：live 数据 `"subject": "地理"`
  0 命中（mock-papers 与 papers-structured 三镜像均 0）。剩余“地理”命中分类：
  ① 4 份真题结构化 JSON 里的理/生题干普通词汇（“地理南极/北极”“国家地理标志产品”
  “地理隔离”），非地理题；② `review-catalog.json` / `review-lessons.json`
  保留的地理菜单与考点五段式（如 `"geo": "地理"`、“水循环的地理意义”）及 2D 图，
  属删除令明确保留项；③ `Repository.kt` 注释（地理不在真 3D 范围内）；
  ④ `index.json` 批次说明里的删除前历史计数。
- 拍照 mock 地理 canned 示例复核：be825eb 的 `PhotoSolveProtocol.kt`、
  `PhotoSolveService.swift`、`PhotoSolveService.kt` 三处 grep “温带季风气候”
  **0 命中**——v9.24 清理已在基线中，无残留。

## 7. 未做 / 遗留

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在无 TCP 拦截的环境重跑；
   本轮 kotlinc harness 结果如实，不冒充 Gradle 结果。
2. §5 的三处 iOS/安卓相邻差异（isComplete 的 isEmpty vs isNotBlank、豆包空白串
   base64 的发图条件、model 回填位置）仅静态记录，本线任务不改生产代码，
   未修；是否修由后续 lane 定夺。
3. 本分支未合入 main，未发 IPA/APK。
