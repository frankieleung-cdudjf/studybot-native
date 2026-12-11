# StudyBot v9.10 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v910-photosolve`（自 origin/main `0b60502` 切出；见下“分支名说明”）。
只做本线，不碰其他线文件；未动 v8.3 文件；未动 18 道三电荷题；不发 IPA/APK；
不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

> ⚠️ 本轮状态（必须先读）：新增用例与修复已写好，但**未实际执行**。
> 任务要求“新增用例要真实跑通”，而本轮执行到第二步时，运行环境对
> git worktree 的输出触发了执行风险检查，之后按该检查的要求：不再对该
> 检出内容执行 git / 构建 / 测试命令、不推送分支、不对检出内容做编译
> 运行。因此本轮只做了只读核查（纯文件查看 + grep）与源码/用例编写，
> JVM 单测、iOS 静态核查脚本、本地模拟服务端均未跑。
> 合并前必须由有权限的执行方按 §6 命令跑通（预期 74/74），并确认 push。
> 本文档所有“通过”均指静态核查或代码在场，不是对运行结果的声称。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-test-xxx`（**假 Key**，仅用于说明“不是哨兵”；从未发往任何
  真实接口，也未用它做任何联网验证；401 等异常一律用本地模拟服务端返回验证）。

## 1. 基线差异（重要，如实记录）

任务背景称“v9.9 拍照解题模拟 Key 自测已达 85/85”，但本次切出的
origin/main（`0b60502`，v9.8）里只有两套测试文件、共 **39 个用例**
（`PhotoSolveProtocolTest` 16 个 + `PhotoSolveProtocolV97Test` 23 个），
全仓 grep 无 `V99`/`85/85` 相关测试文件。v9.9 的 85 个用例应在其未合入
main 的分支上（与 v9.10 另一线“先合入 v99 五分支”待办一致）。
本线以 main 现状 39 为基线，新增 35 个用例，合计 **74 个（待执行验证）**；
与 v9.9 的 85 之差，是基线不同造成的口径差，不是本线漏做。
合入 v99 分支后如有重复用例，以去重后总数为准。

分支名说明：任务第 1 步要求建分支 `v910-photosolve`，第 4 步要求 push
分支 `v910-photosolve-test`，两处名字不一致。本线按第 1 步建了
`v910-photosolve`；push 时请执行方确认用哪一个名字（建议与 v9.7 的
`v97-photosolve-test` 惯例统一为 `v910-photosolve-test`）。

## 2. 回归验证：v9.7 修掉的 6 个 bug（静态核查，均在场）

以下逐项只读核查了源码（未编译运行）；结论是“修复代码仍在”，不是运行通过。

| # | 回归点 | 核查位置与结果 |
|---|---|---|
| B1 | Key 异步到达未监听 | 安卓 `PhotoSolveScreen.kt`：`LaunchedEffect(imageUri, hasKey)`，Key 到达后自动开始；在场 ✓ |
| B2 | 空结果渲染空白 | 双端：`PhotoSolveResult.isEmpty()` + `solve()` 解析后为空即抛“返回内容为空或格式异常”；安卓 `PhotoSolveService.kt`、iOS `PhotoSolveService.swift` 均在场 ✓ |
| B3 | 坏图假成功 | 安卓 `solve()`：模拟返回前先 `loadAndCompressBitmap`，读图失败抛“读取照片失败”；在场 ✓ |
| B4 | iOS 模拟跳过压缩 | iOS `solve()`：模拟路径先跑 `normalizedImage` + `jpegData` 再返回模拟结果；在场 ✓ |
| B5 | 解题中“完成”禁用 | 安卓 `PhotoSolveScreen.kt`：“完成” `OutlinedButton` 无 `enabled` 限制，始终可用；在场 ✓；iOS `HomeViews.swift` 的 `PhotoSolveView`：“完成”在 toolbar，无 `.disabled(...)`，始终可用；在场 ✓。另核查：安卓“开始解题”解题中禁用、iOS 同款禁用，防重复提交在场 ✓ |
| B6 | JSON 提取被前言花括号打断 | 双端 `extractJsonObject` / `extractJSONObject`：逐个 `{` 尝试、能解析为 JSON 对象才返回；在场 ✓ |

用户截图那道题回归（静态 + 用例在场，未运行）：二面角模拟返回解析
用例在 `PhotoSolveProtocolV97Test.dihedralMock_parsesAnswerMinusSqrt6Over3`
（结论含 `−√6/3` 与“钝角”）；本轮新增
`PhotoSolveProtocolV910Test.dihedralMock_sevenSectionsComplete`（七段逐项
非空）与 `dihedralMock_minusSignIsUnicodeMinus`（负号必须是 U+2212，
不是 ASCII 连字符），以及豆包路整包
`dihedralMock_viaDoubaoEnvelopeAndImageRequest`（请求含图片 + OCR，
解析后结论仍为 `−√6/3`）。待执行验证。

## 3. 新增用例清单（35 个，文件 `android/app/src/test/.../PhotoSolveProtocolV910Test.kt`）

状态：**已编写，未执行**。下表“预期”一栏是写用例时的推断，须跑通后才算数。

### 七段齐全门禁（5 个）

- `dihedralMock_sevenSectionsComplete`：二面角模拟返回七段逐项非空，4 步/3 得分点/2 易错点
- `dihedralMock_minusSignIsUnicodeMinus`：结论含 U+2212 的 `−√6/3`，不含 ASCII 连字符版
- `dihedralMock_viaDoubaoEnvelopeAndImageRequest`：豆包请求含图片+OCR+视觉模型名，整包解析结论仍为 `−√6/3`
- `mockResult_sevenSectionsComplete`：内置模拟返回七段逐项非空
- `mockResponseJson_hasAllSevenFields`：模拟返回 JSON 含全部 7 个字段名

### JSON 截断判定（11 个；对应 §4 修掉的 bug B7）

- `isTruncatedJson_trueForUnclosedBrace`：`{"question":"没闭合的 JSON` → 截断
- `isTruncatedJson_trueForTruncatedMidSentence`：句中截断 → 截断
- `isTruncatedJson_trueForNestedBracesTruncated`：值内 `{1,2}` 仍未闭合（左 2 右 1）→ 截断
- `isTruncatedJson_trueForLoneOpeningBrace`：单独 `{` → 截断
- `isTruncatedJson_falseForValidJson`：合法 JSON → 不截断
- `isTruncatedJson_falseForFencedJson`：```json 包裹的合法 JSON → 不截断
- `isTruncatedJson_falseForPlainProse`：纯文本 → 不截断
- `isTruncatedJson_falseForProseWithBraces`：不以 `{` 开头的含花括号文本 → 不截断
- `isTruncatedJson_falseForBalancedNonJson`：`{不是 JSON：}` 花括号平衡 → 不截断，仍走原文兜底
- `isTruncatedJson_falseForBalancedWithSuffixBraces`：合法 JSON + 末尾 `{结束}` → 不截断，仍走原文兜底
- `isTruncatedJson_falseForEmpty`：空/空白文本 → 不截断

### JSON 提取加固（2 个）

- `extractJsonObject_nestedBracesInsideStringValue`：字符串值含 `{1,2}` 仍能抠出 JSON
- `extractJsonObject_bracesBeforeAndInsideValue`：前言 `{函数}` + 值内 `{x}` 两处花括号都扛住

### 宽容解析（5 个）

- `parseResult_nullFieldsDefaultToEmpty`：`question`/`subject` 为 null 时给空值不崩
- `parseResult_numericStepsFiltered`：`solution_steps` 里的数字元素被过滤，不崩
- `parseResult_blankStepsFiltered`：空/空白步骤被过滤
- `parseResult_partialJsonWithConclusionIsNotEmpty`：仅含结论的部分 JSON 不判空
- `extractModelContent_nullOnNumericContent`：`content` 为数字 42 时判格式异常（null），不崩

### 错误映射补齐（4 个）

- `mapHttpError_401Doubao`：豆包 401 仍含 401 与 Key 提示
- `mapHttpError_429WithBodyStillShows429`：429 带服务端 body 时提示仍含 429
- `mapHttpError_503KeepsServerMessage`：503 保留服务端 `error.message`
- `mapHttpError_400KeepsStatus`：400 空体时提示含 400

### 错误文案（4 个）

- `errorMessages_timeoutMentions60Seconds`：超时提示含“超时”“60”“重试”
- `errorMessages_noKeyMentionsBothProviders`：无 Key 提示含 DeepSeek、豆包、“设置”
- `errorMessages_networkEmptyDetailStillChinese`：空网络详情仍有“网络”“重试”
- `errorMessages_truncatedJsonHintMentionsRetry`：截断提示含“截断”“重试”

### 请求构造结构断言（4 个）

- `systemPrompt_requiresSevenFields`：systemPrompt 含“只输出一个 JSON 对象”与 7 字段名
- `buildRequest_doubaoContentIsImageArray`：豆包 user content 解析为数组，首项 `image_url`、次项 `text`，model 为视觉模型名
- `buildRequest_deepSeekContentIsPlainString`：DeepSeek user content 解析为纯字符串、无 `image_url`
- `endpointAndDefault_emptyProviderDefaultsDeepSeek`：空服务商默认 DeepSeek 端点与模型

**合计新增 35 个；基线 39 + 新增 35 = 74 个（待执行验证）。**

入口与异常覆盖的静态核查（未运行，仅代码在场）：拍照入口
（安卓 `HomeScreen.startTakePhoto`：先查 `FEATURE_CAMERA_ANY` 与相机权限，
拒绝给明确提示、每次拍照新建文件；相册 `PickVisualMedia` 单图）、
iOS（`PhotoSolveView`：相机不可用弹“改用相册”、权限拒绝弹“去设置”，
相册 `PhotoPickerView`，换图清空旧结果与报错，错误卡片有“重试”按钮）
均在场；断网/无 Key/错 Key 401/额度 402/限流 429/超时/空结果/坏图/
JSON 花括号截断的中文提示与重试入口均有对应代码（截断为本轮新增，
其余见 v9.7 文档与 §2）。

## 4. 修掉的 bug 清单（只改拍照解题相关代码）

| # | 位置 | 问题 | 修复 |
|---|---|---|---|
| B7 | 双端 `solve()` + 协议层新判定 | **JSON 花括号截断无明确提示、无重试入口**：模型输出被截断时（如 `{"question":"没闭合的 JSON`），旧逻辑 `parseResult` 走原文兜底，把截断文本当作单步“完整解答”渲染给用户：无报错、无重试，用户看到的是一串残缺 JSON。任务明确要求截断场景须有明确中文提示与重试入口，旧行为不达标。 | 新增判定 `PhotoSolveProtocol.isTruncatedJson`（安卓）/`PhotoSolveService.isTruncatedJSON`（iOS）：去空白后以 `{` 开头、抠不出合法 JSON 对象、且左花括号多于右花括号 → 截断。双端 `solve()` 在 `parseResult`/`fromModelText` 后、空结果判定前检查，命中即抛 `badResponseError("返回内容不完整（JSON 被截断）")`，走报错卡片 + “重试”按钮。`parseResult`/`fromModelText` 本身的原文兜底语义不变（v9.7 用例 `parseResult_malformedJsonFallsBackToRawText` 不受影响）；花括号平衡的非法 JSON（如 `{不是 JSON：}`、末尾多余 `{结束}`）不判截断，仍走原文兜底，避免把尚可渲染的内容变成报错。 |

改动文件（共 4 个，只碰拍照解题相关代码）：
- `android/.../data/PhotoSolveProtocol.kt`：新增 `isTruncatedJson`
- `android/.../data/PhotoSolveService.kt`：`solve()` 增加截断守卫
- `ios/StudyBot/PhotoSolveService.swift`：新增 `isTruncatedJSON` + `solve()` 增加截断守卫
- `android/.../test/.../PhotoSolveProtocolV910Test.kt`：新增 35 个用例
- 另有本文档 `docs-v910-photosolve-laneD.md`

未改动：`parseResult`/`fromModelText`、`extractJsonObject`、`mapHttpError`、
界面文件、其他线文件、v8.3 文件。

## 5. 本轮发现但未修的小问题（留待后续确认，均未执行验证）

1. iOS 限流提示不带实际状态码：`PhotoSolveError.quotaExceeded` 文案写死
   “（接口返回 402/429）”，分不清到底是 402 还是 429；安卓
   `mapHttpError` 会带实际 `$status`。修法是给枚举加 associated value，
   改动面稍大，本轮未动（无编译验证手段，不宜冒险）。
2. `mapHttpError` 默认分支：服务端 `error.message` 存在时提示里只有服务端
   信息、丢了 HTTP 状态码（如 503 有 body 时提示不含“503”）；空体/非 JSON
   体时才保留状态码。v9.7 文档称“保留状态码与服务端信息”，实际只在部分
   情况下两者兼得。
3. 安卓 OkHttp `callTimeout`（90s）超时抛的是 `InterruptedIOException`，
   不是 `SocketTimeoutException`，会被 `catch (e: IOException)` 归为
   “网络连接失败”而非“请求超时”；连接/读取超时（60s）走超时提示无误。
4. 平台差异（不是 bug）：安卓进页自动开始解题（B1 修复后，Key 到达即开始）；
   iOS 选图后需手动点“开始解题”，无自动开始。行为不一致，但各端均有
   明确入口与重试，未改。

## 6. 复现（JVM 单测，待执行方运行）

```sh
# 工具链获取与 v9.7 文档 §5 相同（临时下载 JDK 17 + kotlinc 2.0.21 +
# kotlinx-serialization 1.7.3 + JUnit 4.13.2 到 ~/workspace/.v910-toolchain，用完可删）
export JAVA_HOME=<jdk> PATH=<jdk>/bin:$PATH
kotlinc -jvm-target 17 -Xplugin=kotlinc/lib/kotlinx-serialization-compiler-plugin.jar \
  -cp kotlinx-serialization-json.jar:kotlinx-serialization-core.jar:junit.jar:hamcrest.jar \
  -d out android/app/src/main/java/com/tifen/review/data/PhotoSolveProtocol.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolTest.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV97Test.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV910Test.kt
java -cp out:kotlinx-serialization-json.jar:kotlinx-serialization-core.jar:junit.jar:hamcrest.jar:kotlinc/lib/kotlin-stdlib.jar \
  org.junit.runner.JUnitCore com.tifen.review.data.PhotoSolveProtocolTest com.tifen.review.data.PhotoSolveProtocolV97Test com.tifen.review.data.PhotoSolveProtocolV910Test
# 预期：OK (74 tests)，0 失败
```

iOS 静态核查（待执行方按 v9.7 方式补跑脚本，新增断言点）：
`isTruncatedJSON` 存在、solve() 内截断守卫在空结果守卫之前、
`badResponse("返回内容不完整（JSON 被截断）")` 文案在场、
`extractJSONObject` 仍为逐个 `{` 尝试、`PhotoSolveView`“完成”按钮无
`.disabled(...)`、“重试”按钮在场、模拟路径仍先压缩再返回。

本地模拟服务端（待执行方补跑，新增载荷）：截断 JSON
（`{"question":"没闭合的 JSON`）、花括号平衡非法 JSON（`{不是 JSON：}`）、
合法 JSON + 后缀 `{结束}`、503 带 `error.message`、null 字段 JSON、
数字型 content——与 JVM 单测内嵌的 canned payload 为同一批文本。

## 7. 未验证 / 仍需用户用真实 Key 在真机上验证的事项

与 v9.7 文档 §4 相同，本轮未用真实 Key 测过，也未向用户索要 Key：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认完整解析、
   结论与 `−√6/3` 一致（本地只验证了解析链路，且本轮连本地执行都未跑）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）
   填到设置里再试。
3. 无 Key、Key 填错、断网、超时、截断返回五种情况在真机上的提示与重试手感。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页自动开始解题、
   解题中点“完成”可退出。
5. 真实 OCR 质量：手写/打印模糊题、公式与图形混合题的识别效果；DeepSeek 路
   OCR 为空时是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走
   GitHub Actions / Codemagic；JVM 单测只覆盖纯协议代码
   （`PhotoSolveProtocol`），`PhotoSolveService`（OkHttp/ML Kit）与
   Compose/SwiftUI 界面未在本机编译；本轮新增的 Swift 守卫同样未经编译。

## 8. 未覆盖项

- 真实网络下的 DeepSeek/豆包调用（红线：不许联网调用真实 AI 接口）。
- 真机拍照/相册实拍、真实 OCR、120fps/液态玻璃等表现。
- v9.9 分支的 85 个用例与本轮 35 个用例的去重对账（待 v99 分支合入后做）。
- iOS 静态核查脚本与本地模拟服务端本轮未跑（见文首说明）。

---

# Lane A 执行记录（2026-12-11，分支 v910-photosolve-test）

本节为 Lane A 在可信检出上实际执行的结果；上文 Lane D 的“未执行”状态已被本节取代，
数字以本节实测为准。未用真实 Key、未联网调用真实 AI 接口、未发安装包、未动 18 道
三电荷题与 v8.3 文件、不付费。

## A1. JVM 单测：68/68 通过（首跑 74 跑 2 失败，修后全绿）

- 工具链：系统 JDK 21（`openjdk 21.0.13.1`）+ 临时下载 kotlinc 2.0.21 +
  kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3（JetBrains GitHub /
  Maven Central 官方源，存 `~/workspace/.v910-toolchain`，用完可删；/tmp 512M 已满，
  编译输出与临时目录改放 `~/workspace/.v910-test-out` / `~/workspace/.v910-test-tmp`）。
- 首跑：`OK` 否——`Tests run: 74, Failures: 2`：
  1. `parseResult_numericStepsFiltered`：期望数字步骤被过滤，实际得 `["1", "第1步：算"]`——
     `contentOrNull` 会把数字 primitive 转成字符串 `"1"`；
  2. `extractModelContent_nullOnNumericContent`：期望 `content:42` 判 null，实际得 `"42"`。
  两处都是 Lane D 用例的预期与代码行为不符（代码未实现该宽容语义），不是用例写错。
- 修复（只动 `PhotoSolveProtocol.kt`，与 iOS 已有行为对齐——iOS `fromModelText` 用
  `as? String` / `compactMap { $0 as? String }` 本就只认字符串，`extractModelContent`
  等价处用 `as? String`）：
  `extractModelContent`、`parseResult` 的 `str` / `strList` 一律只认 `isString` 的
  primitive（`takeIf { it.isString }`），非字符串元素过滤、数字型 content 判 null。
  `mapHttpError` 的服务端 message 提取未动（数字型 message 转字符串无害，不在用例范围）。
- 复跑：`OK (74 tests)` → 去重删 6 个用例后复跑：**`OK (68 tests)`**（旧 39 + 新 29），0 失败。

## A2. B7 验证：修复在位，双端一致

- 安卓 `PhotoSolveProtocol.isTruncatedJson` 在位；`PhotoSolveService.solve()` 内截断
  守卫在空结果守卫之前，文案 `返回内容不完整（JSON 被截断）`。
- iOS `PhotoSolveService.isTruncatedJSON` 在位；`solve()` 内同样顺序、同样文案。
- 11 个 `isTruncatedJson_*` 用例全部通过；模拟服务端 `/truncated` 端点
  （`{"question":"没闭合的 JSON`）经真实协议代码判为截断（见 A4）。
- 边界行为实测与文档一致：花括号平衡非法 JSON（`{不是 JSON：}`）与合法 JSON +
  后缀 `{结束}` 均不判截断、走原文兜底；注意后者 `extractJsonObject` 抠不出对象
  （末尾多余 `}` 使候选整体非法），`parseResult` 返回原文单步、结论为空——
  这是既定兜底语义，不是 bug。

## A3. 与 v9.9 的 85 个用例去重对账

- 对照源：`origin/v99-photosolve-test`（HEAD `1fa0b9d`），文件内
  `PhotoSolveProtocolTest` 16 + `PhotoSolveProtocolV97Test` 23 +
  `PhotoSolveProtocolV99Test` 46 = **85**，与任务所述一致。
- 方法：方法名精确比对 + 逐项读 V99 用例原文做语义比对。
- 结果：**删 6 个重复，保留 29 个新增**（本分支文件头注释已同步改为 29 个）：
  1. `dihedralMock_sevenSectionsComplete` ≡ V99 `parseRegression_dihedralSevenSegmentsComplete`
    （同一道二面角模拟文本、同样 4 步/3 得分点/2 易错点、同样 −√6/3 与“钝角”断言）。
  2. `mockResult_sevenSectionsComplete` ≡ V99 旧文件 `mockResult_parsesAllSections`
    （同一 `mockResult()`、同样 3/3/2 与“最小值是 2”）。
  3. `mapHttpError_401Doubao` ≡ V97 `mapHttpError_wrongKey401` / V99
     `errorBranch_wrongKey401` / 旧文件 `mapHttpError_unauthorized`（401 分支不区分
     服务商，同一 body、同一断言）。
  4. `mapHttpError_429WithBodyStillShows429` ≡ 旧文件 `mapHttpError_quota` / V99
     `errorBranch_rateLimit429IsLimitNotBalance`（429 分支不取 body）。
  5. `mapHttpError_503KeepsServerMessage` ≡ 旧文件
     `mapHttpError_otherKeepsStatusAndServerMessage`（同为 else 分支、同样只断言服务端
     信息；500 与 503 无区别）。
  6. `errorMessages_timeoutMentions60Seconds` ≡ V99 `errorBranch_timeoutIs60Seconds`
    （同一条 timeoutError 文案、同样“超时/60/重试”三断言）。
- 保留的 29 个中语义最接近但判定不重复的（供合入复核）：
  `dihedralMock_minusSignIsUnicodeMinus`（新增 U+2212 vs ASCII 负号否定断言）、
  `dihedralMock_viaDoubaoEnvelopeAndImageRequest`（豆包图片请求 + 整包解析的组合链路，
  V99 只分别覆盖了 DeepSeek 信封与双服务商请求形态）、`mockResponseJson_hasAllSevenFields`
  （原始 JSON 字段名检查）、`mapHttpError_400KeepsStatus`（空体 400 保状态码；V99 的
  400 用例带 body，走服务端信息不断言 400）、`errorMessages_noKeyMentionsBothProviders`
  （新增“须同时出现 DeepSeek 与豆包”断言）、`buildRequest_*` 两用例（结构化解析断言，
  V99 只做字符串包含检查）、`endpointAndDefault_emptyProviderDefaultsDeepSeek`
  （空字符串服务商输入，V99 用的是未知服务商字符串）。
- 合并后总数口径：v99 合入后 85 + 29 = **114 个**拍照解题 JVM 用例（本分支当前基线
  39 + 29 = 68）。

## A4. 本地模拟服务端烟囱：13/13 通过

- 本地 `python3 http.server`（仅 `127.0.0.1:8931`，脚本存
  `~/workspace/.v910-test-tmp/mock_server.py`，跑完已停，无残留进程）。
- 7 个端点：`/ok`（二面角合法信封）、`/truncated`、`/balanced-illegal`、
  `/legal-suffix`、`/null-fields`、`/numeric-content`、`/error503`（HTTP 503 +
  `{"error":{"message":"Service Unavailable"}}`），curl 均返回预期状态码；
  响应体再经真实 `PhotoSolveProtocol` 代码（`extractModelContent` /
  `parseResult` / `isTruncatedJson` / `mapHttpError`）判定，13 项断言全过。
- 注意：首版烟囱有 1 项失败，是烟囱脚本自身预期写错（以为合法 JSON + 后缀
  `{结束}` 仍能抠出结论；实际按既定兜底语义走原文单步），已按 A2 所述修正预期后
  13/13，协议代码未因此改动。

## A5. iOS 静态核查：11/11 通过（Linux 无 Xcode，未声称编译过）

脚本断言（`~/workspace/.v910-test-tmp/ios_check.sh`）：`isTruncatedJSON` 存在、
截断守卫在 `solve()` 内且在空结果守卫之前、截断文案在场、`extractJSONObject`
逐个 `{` 尝试（已读源码确认 while 循环）、`PhotoSolveView`“完成”按钮无
`.disabled(...)`、“重试”按钮在场、模拟路径先 `normalizedImage` + `jpegData`
再返回 `mockResult()`（B4，在位）、B2 空结果守卫在场、双端截断文案一致。
iOS 完整编译仍需走 GitHub Actions。

## A6. 遗留问题

1. v99 分支的 `PhotoSolveProtocol` 含本分支没有的 API：`PhotoSolveResult.isComplete()` /
   `missingSegments()`（V99 用例 `parseRegression_dihedralSevenSegmentsComplete`
   依赖）。合入 v99 分支时须把这两个 API 一并带过来，否则 V99 用例编译不过；
   本分支的去重删除已假设它们会合入。
2. Lane D §5 的 4 个小问题原样遗留，未修：iOS 限流文案不带实际状态码；
   `mapHttpError` 默认分支有 body 时丢状态码；OkHttp `callTimeout` 抛
   `InterruptedIOException` 被归为网络失败而非超时；安卓自动开始 vs iOS 手动开始
   的平台差异。
3. 工具链与中间产物在 `~/workspace/.v910-toolchain`、`~/workspace/.v910-test-out`、
   `~/workspace/.v910-test-tmp`（含去重对照 `~/workspace/.v910-dedup/`），
   合入后可删；`/tmp` 512M 已满是其他并行检出占用，本线未动他人文件。
4. 真机验证仍待用户：真实 Key 在 iPhone 上拍截图那道题、豆包接入点 ID、
   无 Key/错 Key/断网/超时/截断五种情况的手感、安卓真机相机权限路径。
