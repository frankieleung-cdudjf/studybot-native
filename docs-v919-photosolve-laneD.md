# StudyBot v9.19 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v919-photosolve-test`（自 origin/main `1b38bcb` 切出）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `git fetch origin` 后 `origin/main` = `1b38bcb`，与任务给定基线一致。
- 基线主线已有 **329 个** JVM 用例（10 个测试类），与任务所述一致：
  LaneAFixes 10 + Protocol 20 + V97 23 + V99 46 + V910 29 + V914 27 +
  V915 44 + V916 43 + V917 43 + V918 44 = 329。
- 本轮新增 **42 个**用例，合计 **371 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v919-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与 v9.18 相同）。

- 新类单独跑：首跑即 **OK (42 tests)**，0 失败，无需修正。
- 全量 11 个类合跑：**OK (371 tests)**，0 失败。旧 10 个类共 329 个用例，无回归。
- 总计：**371 个 JVM 用例**（329 + 42），0 失败。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 新增用例清单（42 个，文件 `android/app/src/test/.../PhotoSolveProtocolV919Test.kt`）

### A. 双 Key 请求构造（6 个）

- `request_emptyModelNamePassedThroughBothProviders`：模型名空串原样透传，双端点仍区分
- `request_doubaoEndpointWithEpModelId`：豆包 ep- 接入点 ID 仍走 Ark 端点、模型名保留
- `request_deepSeekCustomModelNamePreservedTextOnly`：DeepSeek + deepseek-reasoner 仍纯文字
- `request_imageBase64WithPlusSlashEqualsRoundTrip`：base64 含 `+/==` 在 data URL 里原样往返
- `request_doubaoEmptyOcrWithImageSendsFixedPromptOnly`：OCR 为空、豆包有图时文字只有固定提示句
- `request_ocrWhitespaceOnlyTreatedAsBlank`：OCR 纯空白视为空，不拼 OCR 段

### B. 截断 / 围栏边界（6 个）

- `truncated_equalBracesButInvalidJsonIsFalse`：左右括号相等但非法，不判截断
- `truncated_moreRightBracesThanLeftIsFalse`：右括号多于左括号，不判截断
- `truncated_emptyBracesIsValidJsonNotTruncated`：`{}` 合法、不截断，parseResult 为空结果
- `truncated_loneOpeningBraceWithSpacesIsTrue`：仅 `{` 加空白，判截断
- `truncated_bracesInsideStringValueDoNotBreakExtract`：字符串值内 `{1,2,3}` 不影响抠取
- `truncated_insideStringBraceIsTrue`：截断在字符串值内花括号处，判截断、原文兜底

### C. parseResult 类型宽容（7 个）

- `parse_scorePointsAsPlainStringBecomesSinglePoint`：得分点取字符串单值
- `parse_pitfallsNumericArrayFilteredToEmpty`：易错点全数字数组滤空，缺失只剩"易错点"
- `parse_allEmptyStringFieldsIsEmptyResult`：全空字符串字段判空结果，缺失 7 段
- `parse_whitespaceOnlyStepsFiltered`：纯空白步骤元素滤除
- `parse_unknownFieldsIgnored`：未知字段（字符串+数字）被忽略，七段完整
- `parse_questionAsNestedObjectFallsBackEmpty`：题干为嵌套对象置空
- `parse_stepsArrayOfArraysFilteredToEmpty`：步骤数组的数组元素滤除，缺失只剩"完整解答"

### D. mapHttpError 默认分支与 HTTP 错误组合（7 个）

- `default_500BooleanMessageKeepsLiteral`：布尔型 message 透传字面量 "true"（与 v9.15 数字型 123 同一路）
- `default_500ArrayMessageFallsBackToStatusOnly`：数组型 message 回落只剩状态码
- `combo_200WithEmptyChoicesThrowsBadResponse`：200 但 choices 为空，走"返回内容为空或格式异常"
- `combo_401Then200Success`：401 Key 无效 → 200 成功
- `combo_402Then200Success`：402 余额不足 → 200 成功，文案与 401 互不相同
- `combo_doubao404ThenDeepSeek200Success`：豆包 404（ep- 提示）→ 切 DeepSeek 200 成功
- `combo_429TwiceThen200Success`：429 两次（文案相同）→ 200 成功

### E. classifyIOException 边界（6 个）

- `classify_timeoutUppercaseTIMEOUTIsTimeout`：大写 TIMEOUT 判超时
- `classify_timedOutUppercaseIsTimeout`：大写 TIMED OUT 判超时
- `classify_timeoutsPluralContainsTimeoutKeyword`：复数 timeouts 子串匹配判超时
- `classify_interruptedIOExceptionEmptyMessageIsTimeout`：InterruptedIOException 空 message 仍判超时
- `classify_ioExceptionEmptyMessageIsUnknownNetworkError`：普通 IOException 空 message 回落"未知网络错误"
- `classify_socketTimeoutExceptionIsTimeout`：SocketTimeoutException（InterruptedIOException 子类）判超时

### F. 手动开始守卫顺序（5 个）

- `guard_keyWithSpacesAroundMockSentinelIsMock`：哨兵前后空格被 trim，直通 mock
- `guard_mockSentinelIsCaseSensitive`：哨兵大小写敏感，小写 test-mock 正常放行
- `guard_mockKeyBeatsDeepSeekOcrGate`：哨兵先于 DeepSeek 的 OCR 门
- `guard_whitespaceOnlyOcrTriggersOcrGate`：纯空白 OCR 触发 OCR 门
- `guard_emptyProviderIsOcrGated`：provider 空串被 OCR 门拦截

### G. 立体几何七段结构（5 个；结论精确字符串：二面角钝角、正切 −√6/3，U+2212）

- `dihedral_missingOnlyPitfalls`：只缺易错点，缺失清单恰好是 ["易错点"]
- `dihedral_missingOnlySubject`：只缺学科，缺失清单恰好是 ["学科"]
- `dihedral_missingQuestionAndConclusion`：题干与结论双缺，缺失按固定顺序 ["识别题干", "结论"]
- `dihedral_asciiHyphenConclusionIsNotExactString`：ASCII 连字符版结论与精确字符串不等（区分两种减号）
- `dihedral_stepContentsCiteTheoremAndValue`：第 2 步引三垂线定理、第 3 步 √6/3、第 4 步钝角取负

## 4. 生产代码改动确认：0 行

- `git diff origin/main --stat`：仅新增 2 个文件——测试文件
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV919Test.kt`
  与本文档 `docs-v919-photosolve-laneD.md`；`android/app/src/main/`、`ios/`、
  `app/`（v8.3）及所有数据文件 0 行改动。
- 本文件禁词 0 命中（全文无"叉乘/叉积"字样）；只用 `TEST-MOCK` 哨兵与
  `sk-mock-key` 虚构占位，不联网。

## 5. 本轮锁定的真实行为（首跑即通过的边界确认）

1. **布尔型 error.message 透传字面量**：与 v9.15 数字型 123 同一路，
   `HTTP 500：true`；服务端 message 按规范应为字符串，畸形体透传可接受。
2. **数组型 error.message 回落**：`jsonPrimitive` 取值抛异常被捕获，只剩状态码。
3. **空对象 `{}` 是合法 JSON**：extract 抠出、判定不截断；parseResult 为空结果，
   由 Service 层另行按空响应处理，不走截断分支。
4. **哨兵大小写敏感、前后空格被 trim**：` TEST-MOCK ` 直通 mock，
   `test-mock` / `Test-Mock` 不是哨兵。

## 6. 未验证 / 仍需真机 + 真实 Key 验证的事项

与 v9.18 文档相同，本轮未用真实 Key、未联网调用真实 AI 接口：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认完整解析、结论与二面角正切值 `−√6/3` 一致（本地只验证了解析链路与七段结构）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时、截断返回五种情况在真机上的提示与重试手感。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页不自动开始、解题中点"完成"可退出。
5. 真实 OCR 质量：手写 / 打印模糊题、公式与图形混合题的识别效果；DeepSeek 路 OCR 为空时是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走 GitHub Actions / Codemagic；JVM 单测只覆盖纯协议代码（`PhotoSolveProtocol`），`PhotoSolveService`（OkHttp/ML Kit）与 Compose/SwiftUI 界面未在本机编译。
7. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。

## 7. 遗留问题

- 无新增失败用例；371/371 全绿。
- v9.18 遗留仍在：绝热读数符号约定两端不同、Android efield 缺省值 1.0 vs iOS 0.5 待统一；主检出仍停在 8c885b1 滞后（本线与 v9.19-fix 线无关，未动）。
- 本轮新增的 `simulateServiceResponse` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
