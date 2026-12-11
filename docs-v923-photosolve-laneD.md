# StudyBot v9.23 Lane B — 拍照解题模拟 Key 自测继续覆盖

分支：`v923-intake`（自 origin/main `99ecf9a7` 切出，与真题/模拟卷同分支）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `origin/main` = `99ecf9a7`（v9.22 已合入），与任务给定基线一致。
- 基线主线已有 **513 个** JVM 用例（15 个测试类，含 v9.22 新增的 46 个），与任务所述一致。
- 本轮新增 **54 个**用例，合计 **567 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 17.0.21.1（v9.22 文档称 JDK 21，本沙箱实际可用为 17，
kotlinc 2.0.21 与 JUnit 4 均可正常运行）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v923-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与 v9.22 相同）。

- 新类单独跑：首跑即 **OK (54 tests)**，0 失败，无编译期修正。
- 全量 15 个类合跑：**OK (567 tests)**，0 失败。旧 14 个类共 513 个用例，无回归。
- 总计：**567 个 JVM 用例**（513 + 54），0 失败。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 新增用例清单（54 个，文件 `android/app/src/test/.../PhotoSolveProtocolV923Test.kt`）

### A. 请求构造（6 个）

- `request_doubaoWithImageAndOcrBothPresent`：豆包有图 + 有 OCR，content 数组先 image_url 后 text
- `request_doubaoImageBase64WhitespaceOnlyDegradesToText`：豆包图片 base64 纯空白，退化纯文字（锁定安卓 isNullOrBlank 口径）
- `request_defaultModelPerProvider`：defaultModel 按 provider 精确值（豆包视觉模型名 / deepseek-chat / 未知回落）
- `request_endpointUrlsExact`：endpointUrl 豆包/DeepSeek/未知 provider 精确字符串
- `request_doubaoBlankOcrWithImageTextIsFixedPromptOnly`：豆包纯空白 OCR + 图片，text 恰好等于固定提示句
- `request_userTextOcrAppendedAfterFixedPrompt`：OCR 文本拼在固定提示句之后，全串精确

### B. extractModelContent 边界（7 个）

- `extract_contentNullReturnsNull`：content 为 null → null
- `extract_contentNumericReturnsNull`：content 为数字 → null
- `extract_contentBlankStringReturnsNull`：content 纯空白 → null
- `extract_choicesEmptyReturnsNull`：choices 空数组 → null
- `extract_missingMessageReturnsNull`：choices[0] 无 message → null
- `extract_invalidJsonReturnsNull`：非 JSON / 空串 → null
- `extract_secondChoiceIgnored`：只取 choices[0]

### C. extractJsonObject / isTruncatedJson 边界（6 个）

- `extract_noBracesReturnsNull`：纯文本无花括号 → null
- `extract_trailingTextAfterJsonStillExtracts`：JSON 后多余文字仍抠出完整对象
- `extract_preambleWithBracesSkipsToValidObject`：前言含花括号，逐个 "{" 尝试后抠出有效 JSON
- `truncated_balancedInvalidJsonIsFalse`：花括号平衡的非法 JSON 不判截断
- `truncated_leadingWhitespaceStillDetected`：前导空白仍判截断
- `truncated_nestedCompleteObjectIsFalse`：完整嵌套 JSON 不判截断

### D. parseResult 类型宽容（8 个）

- `parse_subjectNumericFallsBackEmpty`：subject 数字型置空
- `parse_conclusionBooleanFallsBackEmpty`：conclusion 布尔型置空
- `parse_stepsSingleStringBecomesOneStep`：solution_steps 单个字符串成单步
- `parse_stepsBlankStringElementsFiltered`：步骤纯空白元素滤除
- `parse_unknownFieldsIgnored`：多余字段忽略，七段正常解析
- `parse_whitespaceOnlyTextFallsBackEmpty`：纯空白文本走空结果
- `parse_nestedJsonInPreambleExtracts`：前言 + JSON 提取字段
- `parse_scorePointsSingleStringBecomesOne`：score_points 单个字符串成单元素

### E. isEmpty / isComplete / missingSegments（5 个）

- `result_mockResultIsCompleteWithNoMissing`：mockResult 七段齐全
- `result_blankOnlyFieldsNotComplete`：七段全为纯空白字符串不算完整（锁定安卓 isNotBlank 口径）；列表含空白元素时不算缺失
- `result_missingSegmentsOrderFixed`：只缺学科与结论，缺失清单按固定顺序
- `result_stepsEmptyButOthersPresentMissingOnlySolution`：只缺完整解答
- `result_scorePointsEmptyCountsAsMissing`：只缺得分点

### F. mapHttpError 更多分支（6 个）

- `map_404DoubaoMentionsEndpoint`：404 + 豆包，文案含 ep-
- `map_404DeepSeekNoEndpointHint`：404 + DeepSeek，文案不含 ep-
- `map_500NonJsonBodyFallsBackToStatusOnly`：500 + 非 JSON body 只剩 "HTTP 500"
- `map_500ErrorWithoutMessageFallsBackToStatusOnly`：500 + {"error":{}} 只剩 "HTTP 500"
- `map_500BlankMessageFallsBackToStatusOnly`：500 + 纯空白 message 只剩 "HTTP 500"
- `map_403FallsBackToStatusWithMessage`：403 默认分支带 message（"HTTP 403：forbidden"）

### G. classifyIOException 更多边界（4 个）

- `classify_interruptedIOExceptionIsTimeout`：InterruptedIOException（非 Socket）判超时
- `classify_nullMessageIsUnknownNetworkError`：message 为 null 回落"未知网络错误"
- `classify_timeoutSubstringInMiddleIsTimeout`："read timeout after 30s" 句中命中判超时
- `classify_timedOutMixedCaseIsTimeout`："Timed Out" 混合大小写命中判超时

### H. mockResponseJsonFor 学科×题型矩阵（8 个）

- `mock_forPhysicsReturnsPhysicsSubject`：物理，结论含 5 m/s²
- `mock_forChemistryReturnsVolume`：化学，结论含 2.24 L
- `mock_forEnglishReturnsIs`：英语，结论含 is
- `mock_forBiologyReturnsThreeQuarters`：生物，结论含 3/4
- `mock_forUnknownSubjectFallsBackMath`：未知学科（历史）回落默认数学二次函数
- `mock_forTypeChoiceReturnsChoice`：选择题型，结论含"答案：A"
- `mock_forTypeProofReturnsProof`：证明题型，结论含"得证"
- `mock_forTypeExperimentReturnsPhysics`：实验题型，subject 物理，结论含 0.80 m/s²

### I. 守卫顺序新增边界（4 个）

- `guard_mockSentinelWithNewlinesTrimmedIsMock`：哨兵前后换行符被 trim，直通 mock
- `guard_keyWithSpacesNonMockProceeds`：非哨兵 Key 去空格后放行
- `guard_doubaoProviderNameWithTrailingSpaceIsNotDoubao`：provider 名带尾空格不算豆包，空 OCR 仍报错
- `guard_deepSeekWhitespaceOcrThrowsOcrEmpty`：DeepSeek 纯空白 OCR 报 OCR 空

## 4. 生产代码改动确认：0 行

- `git diff origin/main --stat`（本分支）：仅新增测试文件
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV923Test.kt`
  与本文档 `docs-v923-photosolve-laneD.md`（另有真题/模拟卷数据文件，见 Lane B 主线）；
  `android/app/src/main/`、`ios/`、`app/`（v8.3）及拍照解题生产代码 0 行改动。
- 本文件禁词 0 命中；只用 `TEST-MOCK` 哨兵与
  `sk-mock-key` 虚构占位，不联网。

## 5. 本轮锁定的真实行为（首跑即通过的边界确认）

1. **豆包纯空白 base64 退化纯文字**：`isNullOrBlank` 命中，content 为字符串而非数组，
   绝不拼出 `data:image/jpeg;base64,` 空 image_url（与 v9.9 Lane C 空串退化同一规则，
   本轮把口径从空串扩展到纯空白）。
2. **纯空白字段不算完整（安卓）**：`isComplete` 用 `isNotBlank`，七段全为纯空白字符串
   时判不完整；但列表含空白字符串元素时 `isNotEmpty` 为真，该段不算缺失——
   字符串段与列表段的判定口径不对称，本轮用 `result_blankOnlyFieldsNotComplete` 锁定。
3. **404 文案按 provider 分叉**：豆包 404 明确提 ep- 接入点，DeepSeek 404 不提 ep-、
   只提示检查模型设置。
4. **默认分支只剩状态码的三种情形**：body 非 JSON、error 对象无 message、message 纯空白，
   一律回落为只剩 "HTTP $status"，不拼空 message。
5. **provider 名精确相等**："豆包 "（带尾空格）不算豆包，OCR 门照常生效——
   守卫链不做 provider 名 trim。
6. **mock 矩阵回落**：未知学科回落默认数学二次函数；题型优先于学科
   （type="实验" 时 subject 为物理，不论传入的 subject 参数）。

## 6. iOS 侧等价行为静态核查（grep/源码核对，未声称 Xcode 编译）

核对文件：`ios/StudyBot/PhotoSolveService.swift`（551 行，与 v9.22 核对时行数一致）。
本轮新增锁定的两处安卓行为，在 iOS 源码中对应如下（分歧仍在，协调人定夺）：

1. **isComplete 的空白判定**（约第 52–54 行）：iOS 用 `!...isEmpty`——纯空白
   字符串字段在 iOS 算"完整段"，在安卓算缺失。本轮 E 组
   `result_blankOnlyFieldsNotComplete` 锁定的是安卓侧行为，分歧未变。
2. **豆包图片守卫**（约第 281 行）：iOS `callChatAPI` 只判 `!b64.isEmpty`，
   纯空白 base64 会拼出 image_url；安卓用 `isNullOrBlank` 退化纯文字。
   本轮 A 组 `request_doubaoImageBase64WhitespaceOnlyDegradesToText` 锁定的是
   安卓侧行为，分歧未变。
3. **OCR 门**（约第 194 行）：iOS 对非豆包同样做 trim 后判空，与安卓 `isBlank`
   口径一致；本轮 I 组 `guard_deepSeekWhitespaceOcrThrowsOcrEmpty` 与之相符。

其余契约点与安卓一致（抽查未变）：守卫顺序 trim → 空 Key → 哨兵直通 mock →
OCR 门（豆包豁免）；`callChatAPI` 内 model / messages（system 在前、user 在后）/
temperature 0.2 / max_tokens 4096 / stream false；豆包 `image_url` 前缀
`data:image/jpeg;base64,`，DeepSeek 只发纯文本；`isTruncatedJSON` 与
`extractJSONObject` 同款算法（逐个 "{" 尝试）；401/402/429/404 显式分支；
content 为空串时走"返回内容为空或格式异常"。

## 7. 未验证 / 仍需真机 + 真实 Key 验证的事项

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。
2. 真实 DeepSeek / 豆包 Key 的在线链路（OCR → 调接口 → 解析）仍需真机 + 真实 Key 验证；本轮全部用 TEST-MOCK 哨兵与本地模拟服务端返回，未联网。
3. iOS 侧未做 Xcode 编译验证；本轮只做源码静态核对。
4. 第 6 节的两处既有细微分歧（isComplete 空白判定、豆包图片守卫）未统一，需协调人定夺。
5. 本分支未合入 main，合入由协调人统一做。

## 8. 遗留问题

- 无新增失败用例；567/567 全绿。
- v9.22 遗留仍在（本线无关，未动）：两处读数兜底默认值与数据默认值不一致待对齐；
  生物 3D 抽查样本池已抽完，后续复抽最久样本；第 6 节的两处分歧未统一。
- 本轮新增的 `simulateServiceResponse` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
