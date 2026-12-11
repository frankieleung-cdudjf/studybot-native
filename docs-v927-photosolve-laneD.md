# StudyBot v9.27 Lane D — 拍照解题 iOS 三处相邻差异修复

分支：`v927-photosolve`（自 origin/main `1f1bf84` 切出，独立 worktree
`app-native-v927-photosolve`，未动主检出，不合入 main）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 本线新增的 JVM 用例不含任何 Key 字符串；iOS 侧只做源码静态核对。

## 1. 基线

- `origin/main` = `1f1bf84`（v9.26 已合入），与任务给定基线一致。
- 基线主线已有 **653 个** JVM 用例（18 个测试类，含 v9.26 新增的 42 个），
  与任务所述一致（grep `@Test` 计数 653）。
- 本轮新增 **10 个**用例，合计 **663 个**。

## 2. 三处修复（全部在 `ios/StudyBot/PhotoSolveService.swift`，只改 iOS，对齐安卓）

### ① isComplete / missingSegments 改用 isBlank 口径

- 新增 `String.isBlank` 辅助（第 22–27 行）：`trimmingCharacters(in: .whitespacesAndNewlines).isEmpty`，
  与 Kotlin `String.isBlank()` 同口径（Swift 标准库只有 `isEmpty`）。
- `isComplete`（第 62–65 行）：四个字符串段改用 `!xxx.isBlank`，与安卓
  `PhotoSolveProtocol.kt:48` 的 `isNotBlank()` 对齐；三个数组段仍用 `isEmpty`
  （安卓 `isNotEmpty`，解析时空白元素已滤除）。
- `missingSegments`（第 70–78 行）：四个字符串段改用 `isBlank`，与安卓
  `PhotoSolveProtocol.kt:55–64` 的 `isBlank()` 对齐；数组段仍用 `isEmpty`。
- 效果：iOS 上纯空白字段不再被判“完整”，改为判缺失，与安卓一致。
- 未动 `isEmpty`（第 52–55 行）：七段全空判定仍用 `isEmpty`——安卓 `isEmpty()`
  同样用 `isEmpty()`，两端本来就对齐，不改。

### ② 豆包发图条件改用 isBlank 口径

- `callChatAPI`（第 303 行）：`if isDoubao, let b64 = imageBase64, !b64.isBlank`，
  与安卓 `buildRequestJson`（`PhotoSolveProtocol.kt:113`）的 `isNullOrBlank()` 对齐。
- 效果：iOS 上纯空白串 base64 同样退化为纯文字，不再发出
  `data:image/jpeg;base64,   ` 的空 image_url。
- `scripts/check-photosolve-v99.py` 的 B-V99-1 断言同步由 `!b64.isEmpty`
  改为 `!b64.isBlank`（该断言原先锁定的是旧写法）。

### ③ model 回填移到哨兵之前

- `solve()`（第 201–203 行）：`let modelId = …` 由哨兵分支之后移到哨兵分支之前
  （Key trim → 空 Key → model 回填 → 零尺寸图片守卫 → 哨兵 mock → 压缩 → OCR → OCR 门），
  与安卓 `PhotoSolveService.solve()`（`PhotoSolveService.kt:59`）顺序一致：
  安卓为 key trim → 空 Key → model 回填 → 读图压缩 → 哨兵 mock → OCR → OCR 门。
- mock 路不使用 model，无行为影响，仅对齐顺序（与 v9.26 文档 §5 的记录一致）。

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21.0.13.1（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译输出 `~/workspace/.v927-test-out`（新类）与 `~/workspace/.v927-test-out-full`（全量），
运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，与 v9.22–v9.26 相同。

- 新类单独跑：首跑 9/10，1 处失败是本线测试自身的期望写错
  （`PhotoSolveResult(question = " ")` 的题干本身也是空白段，缺失清单应含“识别题干”，
  初版期望漏了该项；已修正期望，未动生产代码），修正后重跑 **OK (10 tests)**，0 失败。
- 全量 18 个类合跑：**OK (663 tests)**，0 失败。旧 17 个类共 653 个用例，无回归。
- 总计：**663 个 JVM 用例**（653 + 10），0 失败。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**
  （基线 33 项 + 本轮新增 v927 断言 5 项：isBlank 辅助、isComplete 用 isBlank、
  missingSegments 用 isBlank、不再对字符串段用 isEmpty、model 回填在哨兵之前）。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 4. 新增用例清单（10 个，文件 `android/app/src/test/.../PhotoSolveProtocolV927Test.kt`）

安卓生产代码本轮未动；本文件把 iOS 对齐后的共享契约在 JVM 侧再锁一遍。
写前通读 V914–V926 的 isComplete / missingSegments / 请求构造用例逐条去重，
重复候选与顶上备选写在文件头注释（①–⑦）。

### A. isComplete / missingSegments：纯空白字符串段（走 parseResult 路径，6 个）

- `blank_questionSpacesOnlyViaParseIsNotComplete`：仅题干 `"   "` → 不完整、缺失 `["识别题干"]`
- `blank_subjectTabNewlineOnlyViaParseIsNotComplete`：仅学科 `"\t\n "` → 缺失 `["学科"]`
- `blank_analysisOnlyViaParseIsNotComplete`：仅思路分析 `"  \n "` → 缺失 `["思路分析"]`
- `blank_conclusionSingleSpaceViaParseIsNotComplete`：仅结论 `" "` → 缺失 `["结论"]`
- `blank_allFourStringFieldsViaParseMissingExactlyFour`：四字符串段全空白、列表段齐全
  → 缺失恰好 `["识别题干", "学科", "思路分析", "结论"]`，按字段顺序
- `blank_conclusionWithTrailingSpaceStillComplete`：结论非空白仅尾随空格，仍完整

### B. isEmpty 仍用 isEmpty 口径（1 个）

- `empty_whitespaceOnlyQuestionIsNotEmptyButNotComplete`：`PhotoSolveResult(question = " ")`
  → `isEmpty()` 为假、`isComplete()` 为假、缺失七段全列；锁定 `isEmpty` 未被改成 blank 口径

### C. 豆包发图条件：混合空白 base64 退化纯文字（3 个）

- `request_doubaoImageBase64TabNewlineMixDegradesToText`：base64 `" \t\n "` → 纯文字、无 image_url
- `request_doubaoImageBase64CrLfOnlyDegradesToText`：base64 `"\r\n"` → 纯文字、无 `data:image`
- `request_doubaoImageBase64WithSurroundingSpacesStillSends`：base64 `" aGVsbG8= "` 前后带空格
  但中间有有效内容 → 仍发图、原样透传（锁定“只有全空白才退化”）

## 5. iOS 静态核对（无 Xcode，不声称编译；对照 `ios/StudyBot/PhotoSolveService.swift`）

- `isComplete` / `missingSegments`：字符串段全部 `isBlank`、数组段 `isEmpty`，
  与安卓 `isNotBlank` / `isBlank` / `isNotEmpty` 逐段对应；`isEmpty` 两端同为 `isEmpty` 口径。
- 豆包发图条件：`!b64.isBlank`，与安卓 `isNullOrBlank` 等价
  （iOS `String?` 经 `let` 解包后非 nil，等价于 Kotlin 的 null 检查 + blank 检查）。
- `solve()` 守卫顺序：key trim → 空 Key → model 回填 → 零尺寸图片守卫 →
  哨兵 mock → 压缩 → OCR → OCR 门；与安卓 key trim → 空 Key → model 回填 →
  读图压缩 → 哨兵 mock → OCR → OCR 门相对顺序一致（iOS 零尺寸守卫与安卓读图失败守卫
  意图等价、实现不同，V925 已锁定 iOS 侧“坏图先于哨兵”）。
- `model` 回填顺序的 JVM 侧覆盖缺口：`solve()` 需 Android Context/OkHttp，
  kotlinc harness 无法覆盖；iOS 侧由 `check-photosolve-v99.py` 的 v927 断言
  （`let modelId` 位置在 `if key == mockSentinelKey` 之前）静态锁定。
- 其余 iOS 拍照解题行为未动：`strArray` 空白过滤（v9.21 已对齐）、`mapHTTPError`
  默认分支（v9.21 已对齐）、超时 60s、零尺寸守卫、截断判定均保持原样。

## 6. 未做 / 遗留

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在无 TCP 拦截的环境重跑；
   本轮 kotlinc harness 结果如实，不冒充 Gradle 结果。
2. iOS 侧无 Xcode，未编译；Swift 语法正确性只做了源码静态核对 + 断言脚本核查，
   未声称编译通过。真机 / Xcode 编译验证仍需在有 Xcode 的环境做。
3. 本分支未合入 main，未发 IPA/APK。
