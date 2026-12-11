# StudyBot v9.21 Lane A：修复 v9.20 遗留（拍照解题双端分歧 + 真 3D 读数兜底）

- 基线：origin/main `466513e`（v9.20）；分支 `v921-fix`；本分支只交 commit，不合入 main、不发 IPA/APK。
- 任务来源：v9.20 遗留——`docs-v920-photosolve-laneD.md` §6 两处拍照解题分歧 + `shared-data/demo-packs/V920-REVIEW.md` §7 观察项 6 两处读数兜底。
- 2025 上海物理、2024 新课标卷地理、2024 浙江地理/生物无可用公开全文来源，本轮不做（按任务要求）。
- 18 道三电荷题、v8.3 的 `app/` 目录、语文均未动；不编造、不付费、不用真实 Key、不向用户索要 Key。

## 1. 改动清单（生产代码 3 文件 + 测试 1 文件）

### ① 拍照解题分歧 1：布尔型 error.message（只改 iOS，向安卓看齐）

- 安卓既有行为（`PhotoSolveProtocol.mapHttpError` 默认分支，v9.19 已锁定）：`JsonPrimitive.contentOrNull` 透传字面量，500 + `{"error":{"message":true}}` → `接口返回异常：HTTP 500：true。请重试；…`。
- iOS 旧版（`ios/StudyBot/PhotoSolveService.swift` `mapHTTPError` 默认分支）：只取 `as? String`，布尔型回落为只剩状态码 `HTTP 500`。
- 改后：`message` 为 String 直接取；为 NSNumber（布尔/数字）时用 `String(describing:)` 透传字面量（`true`→`"true"`、`123`→`"123"`；注意 `NSNumber(true).stringValue` 是 `"1"`，不能用）；对象/数组/null 仍回落为只剩状态码；纯空白字符串仍视为空（与安卓 `isNotBlank` 同款）。

### ② 拍照解题分歧 2：纯空白字符串元素过滤（只改 iOS，向安卓看齐）

- 安卓既有行为（`PhotoSolveProtocol.parseResult` 的 `strList`）：数组与单值两分支均 `.filter { it.isNotBlank() }`。
- iOS 旧版（`PhotoSolveResult.fromModelText` 的 `strArray`）：`[String]` 分支不过滤、`[Any]` 分支只滤 `!isEmpty`、单值分支只判 `!isEmpty`，纯空白元素会被保留。
- 改后：三分支统一用 `nonBlank`（`trimmingCharacters(in: .whitespacesAndNewlines)` 非空）过滤，与安卓 `isNotBlank` 同款。

### ③ 真 3D 读数兜底默认值（两端同步，改为与数据默认值一致）

| 位置 | 改前兜底 | 改后兜底 | 数据默认（`shared-data/demo-packs/demo-true3d-batch6.json`） |
|---|---|---|---|
| 向量组读数 `vector-proj` / `vector-dot` / `vector-angle` 的 bx/by（iOS `True3DViews.swift` 读数函数、Android `True3DView.kt` 读数函数） | (1, 2) | (3, 0) | `math-vector-proj`：bx=3、by=0 |
| 等差和读数 `chart-arith-sum` 的 d（同上两端读数函数） | 2 | 1 | `math-chart-arith-sum`：d=1（a₁=1、n=5） |

- `vector-add` 读数兜底 (1, 2) 未动：其数据默认（`math-vector-add`）本身就是 bx=1、by=2，改动反而会制造新的不一致。
- 注意：`math-vector-dot`（bx=2、by=2）与 `math-vector-angle`（bx=1、by=3）各自的数据默认与 (3, 0) 并不相同；本轮按 v9.20 评审 §7 项 6 与任务定夺，以向量组（`math-vector-proj`）的默认 (3, 0) 统一三 case 的兜底。live 值取自数据、无 live 影响；若要按模型逐个拆分兜底，需另行定夺。
- 场景 builder 侧的同款兜底（iOS `:4157`、Android `:3551`–`:3552` 的向量组 `p("bx", 1)/p("by", 2)`，及等差和 builder `p("d", 2)` iOS `:4219`/`:4226`、Android `:3591`）未动：任务定夺范围是“读数兜底”两处；builder 是多 shape 共用的同一 fallback，逐 shape 拆分需另行定夺。已记入 §5 遗留。

### ④ 新增测试

- `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV921Test.kt`（8 个，精确全串断言，锁定对齐后双端须逐字相同的输出）：
  - `align_boolTrueMessageExact` / `align_boolFalseMessageExact` / `align_numberMessageExact` / `align_stringMessageExact` / `align_whitespaceMessageFallsBackToStatusOnlyExact`（mapHttpError 默认分支）
  - `align_blankElementsFilteredInScorePointsAndPitfalls` / `align_blankSingleStringBecomesEmptyList` / `align_blankElementsInStepsArrayExact`（parseResult 空白过滤；覆盖既有用例未覆盖的得分点/易错点数组、单值空白串、`\n`/`\t` 组合）
- 安卓生产代码未动；既有覆盖已存在：布尔 true（V919）、数字 123（V915）、空白 message 回落（V915/V918）、空白步骤过滤（V917/V919）——本文件补 exact 级锁定与未覆盖组合。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出本轮私有目录 `~/workspace/.v921-test-out-laneA`（不用共用的 `.v921-test-out`，该目录另有并行 lane 的编译产物，首跑曾误跑出 45 个用例，已废弃该次结果并用私有目录重跑）。

- 新类单独跑：首跑即 **OK (8 tests)**，0 失败。
- 全量 13 个类合跑：**OK (422 tests)**，0 失败；与源码 `@Test` 计数逐项一致（v9.20 的 414 + 本轮 8 = 422），旧 12 个类无回归。
- Gradle 未在本沙箱尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来（非代码问题），按任务要求不重复尝试；真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 真 3D 数值复算（数据默认口径，与 V920-REVIEW §2 一致）

向量组 a=(2,1)、b=(3,0)：a·b=**6**、投影数量=**2.00**、cosθ≈**0.894**、θ≈**26.57°**；旧兜底 b=(1,2) 时 a·b=4、投影数量≈1.79（与 V920 §7 记录一致）。
等差和 a₁=1、d=1、n=5：S₅=**15**；旧兜底 d=2 时 S₅=25（与 V920 §7 记录一致）。
复算脚本：`/tmp/v921_laneA_verify2.py`（只读核查，含 §4 全部检查），结果 OVERALL PASS。

## 4. 三镜像 / 全库校验 / 禁词 / 语文（只读核查，基线 466513e）

- 三镜像：`shared-data` JSON 192 个（不含 2 个索引片段）与 iOS/Android 镜像 md5 全部一致，0 缺失、0 不一致；`papers-structured/index.json`、`mock-papers/index.json`、`papers-index.json` 三份 md5 各自一致。
  - 例外（有据可查，非缺口）：`index-additions-math.json` 与 `index-additions-papers.json` 是供总协调合并进 `index.json` 的索引条目片段，V916–V920 REVIEW 已明确“非试卷数据文件”，不入镜像。
  - iOS 侧 `questions/*` 平铺为 `Resources/question-manifest.json` 与 `Resources/vector-bank.json`（Xcode 工程引用、`Stores.swift` 按裸资源名加载）；`vector-bank.json` 三份 md5 一致。
  - 全库 JSON 校验：571 个文件全部可解析，0 失败。
- 禁词：`叉乘`/`叉积`/`混合积`/`行列式`在数据 JSON 与 Swift/Kotlin 代码中 **0 命中**；其余 13 行命中全部位于历史复核报告与 `mock-papers/README.md` 的记述性文字中（提及禁词本身），非数据内容。
- 语文：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .` 命中 **563 行，live 残留 0**。分类：报告/文档 .md 382 行；英语试卷内容（`Chinese`，三镜像）84 行；模拟卷/真题索引与“语文零新增”删除声明（JSON）81 行；测试文件注释 13 行；生产代码 2 行（ML Kit `ChineseTextRecognizerOptions`，OCR 中文识别器标识，非语文学科内容）；`build.gradle.kts` 1 行（`text-recognition-chinese` 依赖坐标）。与 v9.20 的 530 行差额 +33 行，全部落在非 live 分类内（V920-REVIEW.md 本身 16 行、模拟卷索引扩张、英语卷 Chinese 内容等），无新增 live 残留。

## 5. 未验证 / 遗留

1. **iOS 侧无 Xcode 编译验证**：本沙箱无 swiftc/xcodebuild，iOS 两处修复以源码静态核对 + 与 JVM 测试同夹具逐项比对为准。`String(describing: NSNumber(true))` 得 `"true"` 是 Foundation 的既定行为（`__NSCFBoolean` 的 description），仍需在 Mac 环境跑 Xcode 编译与真机验证后最终确认。
2. **Gradle 全量单测**仍需在无拦截环境重跑 `:app:testDebugUnitTest`（见 §2）。
3. **真实 Key 在线链路**仍需真机 + 真实 Key 验证；本轮全部用模拟服务端 body 字符串，未联网、未用真实 Key。
4. **Builder 侧兜底未对齐**（见 §1③）：向量组 builder（iOS `:4157`、Android `:3551`–`:3552`）与等差和 builder（iOS `:4219`/`:4226`、Android `:3591`）仍用旧兜底；与读数函数改后值不一致时，缺参场景下画面与读数会各说各话（live 值取自数据，无 live 影响）。是否按 shape 拆分 builder 兜底，由协调人定夺。
5. **question-manifest.json 三份内容不同**（基线已存在，非本轮改动）：iOS 份 builtAt 2026-12-08 11:37、totalStructured 9115（含 downloadable 练习包与 pdfPacks 2 项）；shared-data/Android 份 builtAt 09:13、totalStructured 119、downloadable 为空。哪份为准、是否回合同步，由协调人定夺，本轮不改数据。
6. 本分支未合入 main，合入由协调人统一做。
