# StudyBot v9.17 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v917-photosolve-test`（基线 `origin/main` = d5a2026，不合入 main，不发包）
执行时间：2026-12-12
红线遵守：只用模拟 Key / 模拟服务端，不联网调用真实 AI 接口，未用、未索要真实 DeepSeek / 豆包 Key；18 道三电荷题未动；v8.3 文件（`app/` 目录）未动；不付费、不动账单；只写测试与文档，未改生产代码。

## 1. 新增

新文件 `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV917Test.kt`，新增 **43 个** JVM 用例，全部在 v9.16 代码（origin/main d5a2026）上真实跑过。

| 组 | 用例数 | 覆盖点 |
|---|---|---|
| A. buildRequestJson 请求构造矩阵 | 7 | DeepSeek 带图也丢图（无 image_url、无 base64）；豆包图文顺序图在前文在后、URL 带 `data:image/jpeg;base64,` 前缀；豆包 OCR 为空仍发图；自定义 ep- 模型原样透传；请求体可解析、采样参数固定（temperature 0.2、max_tokens 4096、stream false）、system 要求只输出 JSON；DeepSeek OCR 原文完整拼入；空白 base64 退化为纯文字 |
| B. extractJsonObject / isTruncatedJson 边界 | 8 | 双对象取后者（实现以最后一个 `}` 为锚，见 §5）；空对象 `{}`；尾部杂字丢弃；嵌套截断；前导空白截断；围栏截断不判定（首字符非 `{`）；截断在第二个字段值中间；`[` 开头文本不判截断 |
| C. parseResult 类型宽容边界 | 6 | 数字型题干/学科置空；步骤数组混杂数字/布尔/空串只留非空字符串；顶层数组走原文兜底单步；全空白文本为空结果；未知字段忽略；仅题干为非空非完整、缺失清单为其余 6 段 |
| D. mapHttpError 默认分支异常 body | 5 | error 为字符串/对象时只剩状态码不透传；408 保留状态码与服务端信息；豆包 404 带 body 仍给 ep- 提示；401 坏 body 仍报 Key（不回落默认分支） |
| E. classifyIOException 边界 | 4 | ConnectException 带 timed out 文案判超时（message 优先于类型）；InterruptedIOException 带 reset 文案仍判超时（子类优先）；中文“超时”二字不触发超时分支（见 §5）；空 message 回落“未知网络错误” |
| F. mock 矩阵 + 手动守卫边界 | 9 | 6 学科 × 7 题型 42 组合全部七段齐全、无题型时学科与请求一致；题型优先于学科（物理+选择→数学、化学+实验→物理）；未知题型回落学科；带空格题型回落学科；哨兵大小写敏感；provider 为空串仍走 OCR 门；哨兵先于 provider 分支；Tab/换行 Key 视同无 Key；DeepSeek 空白 OCR 报错、豆包放行 |
| G. 异常组合序列续补 | 4 | 401→429→402→200 三次定性互不相同后成功；截断→200 成功；豆包 404→切 DeepSeek 200 成功；断网→超时→200 成功（两次 IOException 分类不同） |

删减说明：初稿 50 个，删 7 个与旧用例重复度最高的（未知服务商纯文字、仅右括号、布尔字段、422、长句 timeout、500→200、provider 小写），保留 43 个，落在任务目标 30–45 内。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出 `~/workspace/.v917-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，与 v9.16 相同）。

- 新类单独跑：首跑 42/43，1 失败（见 §5 第 1 条）；按实际行为修正 1 个用例后重跑 **OK (43 tests)**。
- 全量 9 个类合跑：**OK (285 tests)**，0 失败。旧 8 个类共 242 个用例（10 + 20 + 29 + 27 + 23 + 46 + 44 + 43），无回归。
- 总计：**285 个 JVM 用例**（242 + 43），0 失败。

## 3. 静态核对（JVM 测不到的部分，均以 grep 实测为准）

- **iOS extractJSONObject / isTruncatedJSON 与安卓同款**：`ios/StudyBot/PhotoSolveService.swift:367` 起，同样以最后一个 `}` 为锚、逐个 `{` 尝试；`:389` 起截断判定同样是首字符 `{` + 抠不出 + 左括号多于右括号。双端行为一致（双对象取后者、围栏截断不判定两处边界在双端相同）。
- **iOS quotaExceeded 带状态码**：`ios/StudyBot/PhotoSolveService.swift:103` `case quotaExceeded(status: Int)`；`:344` `case 402: return .quotaExceeded(status: 402)`。与 v9.16 核对结果一致，无变动。
- **安卓手动开始**：`PhotoSolveScreen.kt` 中 `LaunchedEffect(imageUri, hasKey)` 出现 0 次；第 90 行注释写明“不再进页自动开始解题”。
- **iOS 手动开始**：`HomeViews.swift` 的 `solve()` 仅由“开始解题”按钮（约 696 行）与“重试”按钮（660 行）调用；`.onAppear`（715 行）只弹一次选择器、从不调 `solve()`。
- **假 Key 说明**：本轮测试中出现的 `"sk-mock-key"` 是虚构占位字符串（带 mock 标记），不是真实 Key；另只用 `"TEST-MOCK"` 哨兵常量与模拟服务端 body，不联网。

## 4. 未验证 / 仍需真机 + 真实 Key 验证的事项

与 v9.16 文档相同，本轮未用真实 Key、未联网调用真实 AI 接口：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认完整解析、结论与二面角正切值 `−√6/3` 一致（本地只验证了解析链路与七段结构）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时、截断返回五种情况在真机上的提示与重试手感。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页不自动开始、解题中点“完成”可退出。
5. 真实 OCR 质量：手写 / 打印模糊题、公式与图形混合题的识别效果；DeepSeek 路 OCR 为空时是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走 GitHub Actions / Codemagic；JVM 单测只覆盖纯协议代码（`PhotoSolveProtocol`），`PhotoSolveService`（OkHttp/ML Kit）与 Compose/SwiftUI 界面未在本机编译。
7. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。

## 5. 本轮发现并锁定的真实行为（非失败，是用例先写错、按实现修正）

1. **双 JSON 对象取后者，不是首个**：`extractJsonObject` 以最后一个 `}` 为锚，从第一个 `{` 抠到末尾不是合法 JSON，于是返回第二个对象。用例初版断言取首个，实跑失败；已改为断言取第二个并在用例与本文 §1 注明。iOS `extractJSONObject` 同款实现，双端一致。若将来改成取首个对象，须同步改双端实现与此用例。
2. **围栏截断不判定**：`isTruncatedJson` 只认去空白后首字符 `{`，以 ` ```json ` 开头的截断文本返回 false，Service 层走原文兜底而非截断报错。用例已按此锁定。
3. **中文“超时”不触发超时分支**：`classifyIOException` 只认英文 `timeout` / `timed out`，message 为“请求超时，请重试”时按普通网络错误处理。用例已按此锁定；若将来要识别中文措辞，须改实现并同步改用例。

## 6. 遗留问题

- 无新增失败用例；285/285 全绿。
- v9.16 遗留仍在：数字型 `error.message` 透传字面量（如 `HTTP 500：123`）是当前实现的真实行为，已由旧用例锁定；如认为应改为回落为只剩状态码，需改 `PhotoSolveProtocol.mapHttpError`（加 `isString` 判断）并同步 iOS，两端一致后再改用例——本轮未改生产代码。
- iOS 侧 `quotaExceeded(status:)` 与手动开始均为静态核对，未经 Xcode 编译；Swift 侧的等价行为测试仍缺（JVM 测不到 Swift）。
- 本轮新增的 `simulateServiceResponse` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
