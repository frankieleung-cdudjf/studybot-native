# StudyBot v9.15 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v915-photosolve-test`（基线 `origin/main` = 8c885b1，不合入 main，不发包）
执行时间：2026-12-11
红线遵守：只用模拟 Key / 模拟服务端，不联网调用真实 AI 接口，未用、未索要真实 DeepSeek / 豆包 Key；18 道三电荷题未动；v8.3 文件（`app/` 目录）未动；不付费、不动账单。

## 1. 新增

新文件 `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV915Test.kt`，新增 **44 个** JVM 用例，全部在 v9.14 修复后代码（origin/main 8c885b1）上真实跑过。

| 组 | 用例数 | 覆盖点 |
|---|---|---|
| A. classifyIOException 各分支 | 12 | SocketTimeoutException、InterruptedIOException（含 null message）、message 含 "timeout" / "timed out"（大小写、子串）、Connection reset、DNS 解析失败、null / 空 message 回落“未知网络错误”、Socket closed、分类文案与 timeoutError 完全一致 |
| B. quotaExceeded 带状态码（安卓侧等价断言） | 3 | 402 DeepSeek 含状态码与“余额不足”；402 + 服务端 body 不得覆盖“余额不足”定性；402 与 429 文案在两路均互不相同、无串味 |
| C. mapHttpError 默认分支新组合 | 9 | 数字型 message、error 为纯字符串、空白 message、未知状态码 418、非法 JSON 体；401 / 429 / 404 专属分支忽略 body（404 DeepSeek 不得出 ep- 提示）；默认分支文案前缀格式 |
| D. DeepSeek / 豆包异常路径端到端模拟 | 9 | simulateServiceResponse 复刻 Service 层守卫链（非 2xx → mapHttpError；content 为空 → badResponse；截断 → “截断”；空结果 → “空”）：200 有效 JSON 七段齐全、截断 JSON、"{}" 空结果、非 JSON 纯文本兜底单步、空 choices、null content、DeepSeek 401 错 Key、豆包 429 限流、豆包 404 ep- 接入点提示 |
| E. 截图立体几何题七段结构 | 8 | 直三棱柱二面角 A1-BD-C1：七段齐全（isComplete，缺失段为空）、4 步顺序（平面角→三垂线→tan √6/3→钝角取负）、3 得分点 / 2 易错点、得分点 3 含 −√6/3、易错点 1 点明钝角符号坑、DeepSeek 信封路结论仍为 −√6/3、仅结论的部分 JSON 缺失段清单（6 段）、ASCII 连字符 "-√6/3" 反向门禁（不得通过 U+2212 门禁） |
| F. 手动开始流程协议级支撑 | 3 | 401 重试文案稳定、OCR 为空提示重拍并指明豆包视觉模型、无 Key 提示稳定且提及双服务商与设置 |

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出 `~/workspace/.v915-test-out`。

- 首跑：**198/199 通过，1 失败** — `defaultBranch_500NonStringMessageFallsBack`：我原先假设数字型 `error.message`（123）会回落为只剩状态码，实测 `JsonPrimitive.contentOrNull` 会原样取字面量 `"123"`，文案为 `HTTP 500：123`。这是真实行为而非 bug（状态码保留、不崩），遂把用例改名为 `defaultBranch_500NonStringMessageKeepsStatus`，锁定该行为并注明。
- 复跑：**OK (199 tests)，0 失败**。其中新类单独跑：**OK (44 tests)**。
- 基线对照：旧 6 个类共 155 个用例（10 + 20 + 29 + 27 + 23 + 46），含 v9.14 Lane E 的 `PhotoSolveLaneAFixesTest` 10 项——在旧基底上预期失败的那 10 项，现于修复后主线上全部通过。
- 总计：**199 个 JVM 用例**（155 + 44），0 失败。

## 3. 静态核对（JVM 测不到的部分，均以 grep 实测为准）

- **iOS quotaExceeded 带状态码**：`ios/StudyBot/PhotoSolveService.swift:103` `case quotaExceeded(status: Int)`；`:118` 文案用实际状态码；`:344` `case 402: return .quotaExceeded(status: 402)`。与安卓 402 专属分支文案一致（余额不足）。
- **安卓手动开始**：`PhotoSolveScreen.kt` 中 `LaunchedEffect(imageUri, hasKey)` 出现 0 次；仅剩预览图 `LaunchedEffect(imageUri)`；解题只由“开始解题”按钮（第 192 行）与“重试”触发。
- **iOS 手动开始**：`PhotoSolveView`（`HomeViews.swift:595`）的 `.onAppear` 只弹选择器、从不调 `solve()`；`solve()` 仅由“开始解题”按钮（约 694 行）与“重试”按钮（660 行）调用。
- 两端 mapHttpError 默认分支均已统一为 `"HTTP $status：$serverMsg"`（安卓 `PhotoSolveProtocol.kt`、iOS `mapHTTPError`）。

## 4. 未验证 / 仍需真机 + 真实 Key 验证的事项

与 v9.7 / v9.10 文档相同，本轮未用真实 Key、未联网调用真实 AI 接口：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认完整解析、结论与二面角正切值 `−√6/3` 一致（本地只验证了解析链路与七段结构）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时、截断返回五种情况在真机上的提示与重试手感。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页不自动开始、解题中点“完成”可退出。
5. 真实 OCR 质量：手写 / 打印模糊题、公式与图形混合题的识别效果；DeepSeek 路 OCR 为空时是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走 GitHub Actions / Codemagic；JVM 单测只覆盖纯协议代码（`PhotoSolveProtocol`），`PhotoSolveService`（OkHttp/ML Kit）与 Compose/SwiftUI 界面未在本机编译；本轮新增的 Swift 守卫同样未经编译。
7. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 v9.14 的 kotlinc harness 替代验证。

## 5. 遗留问题

- 无新增失败用例；199/199 全绿。
- 数字型 `error.message` 透传字面量（如 `HTTP 500：123`）是当前实现的真实行为，已由用例锁定；如认为应改为回落为只剩状态码，需改 `PhotoSolveProtocol.mapHttpError`（加 `isString` 判断）并同步 iOS，两端一致后再改用例——本轮未改生产代码。
- iOS 侧 `quotaExceeded(status:)` 与手动开始均为静态核对，未经 Xcode 编译；Swift 侧的等价行为测试仍缺（JVM 测不到 Swift）。
