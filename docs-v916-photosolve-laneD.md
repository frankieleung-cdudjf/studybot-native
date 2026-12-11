# StudyBot v9.16 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v916-photosolve-test`（基线 `origin/main` = 0895d78，不合入 main，不发包）
执行时间：2026-12-11
红线遵守：只用模拟 Key / 模拟服务端，不联网调用真实 AI 接口，未用、未索要真实 DeepSeek / 豆包 Key；18 道三电荷题未动；v8.3 文件（`app/` 目录）未动；不付费、不动账单；只写测试与文档，未改生产代码。

## 1. 新增

新文件 `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV916Test.kt`，新增 **43 个** JVM 用例，全部在 v9.15 代码（origin/main 0895d78）上真实跑过。

| 组 | 用例数 | 覆盖点 |
|---|---|---|
| A. DeepSeek / 豆包双 Key 异常路径矩阵 | 10 | 401 / 402 / 429 文案与服务商无关（两路完全相同）；404 是唯一分叉（豆包给 ep- 接入点提示、DeepSeek 绝不给）；交叉污染门禁：402 体写限流、429 体写余额不足、401 体写 insufficient_quota 均不得改变定性；403 / 502 / 503 默认分支保留状态码与服务端信息；400 空 body 只剩状态码 |
| B. 断网 / 错 Key / 超时 / 限流组合序列 | 11 | attemptSequence 按顺序记录失败、恢复后成功：429→401→200、429 两次→200、DeepSeek 402→豆包 429；断网（UnknownHost）与错 Key 是两种不同错误；超时一次后重试成功；429 后拿到空 choices 报“为空”而非限流；UnknownHost / ConnectException 归类为网络错误；SocketTimeoutException 空 message 仍为超时；"timeout" 与 "reset" 并存时超时优先 |
| C. 截图立体几何题七段结构续补 | 12 | 结论精确字符串（与主聊天一致：二面角钝角、正切 −√6/3）；负号码点 U+2212 码点级断言；第3步锐角中间值 tan∠A1EA=√6/3 不带负号；“钝角”在第4步/结论/得分点3/易错点1 四处在位；题干 6 个条件齐全；思路分析点名二面角与平面角；四步按“第N步：”顺序编号；带花括号前言的包裹解析仍完整；豆包信封路结论仍为 −√6/3；只缺易错点 / 只缺完整解答的缺失清单；"−√6/3" 全七段恰好出现 2 次 |
| D. 手动开始流程守卫顺序模拟 | 10 | 复刻 `PhotoSolveService.solve()` 纯协议守卫链（Key 为空 → 模拟 Key 直通 → DeepSeek 才查 OCR）：空白 Key 优先于 OCR 为空、空格 Key 视同无 Key、豆包 OCR 为空放行、模拟 Key（含前后空格）跳过 OCR 门、11 种错误文案两两不同、429 / 402 / 超时 / OCR 为空重试文案稳定 |

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出 `~/workspace/.v916-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，首跑缺它报 `ClassNotFoundException: kotlin.Unit`，补上后通过——属 harness  classpath 问题，与代码无关）。

- 新类单独跑：**OK (43 tests)**，首跑即全绿，无需改用例。
- 全量 8 个类合跑：**OK (242 tests)**，0 失败。其中旧 7 个类共 199 个用例（10 + 20 + 29 + 27 + 23 + 46 + 44），无回归。
- 总计：**242 个 JVM 用例**（199 + 43），0 失败。

## 3. 静态核对（JVM 测不到的部分，均以 grep 实测为准）

- **iOS quotaExceeded 带状态码**：`ios/StudyBot/PhotoSolveService.swift:103` `case quotaExceeded(status: Int)`；`:118` 文案用实际状态码；`:344` `case 402: return .quotaExceeded(status: 402)`。与 v9.15 核对结果一致，无变动。
- **安卓手动开始**：`PhotoSolveScreen.kt`（`android/app/src/main/java/com/tifen/review/ui/screens/`）中仅剩预览图 `LaunchedEffect(imageUri)`（第 85 行）；`LaunchedEffect(imageUri, hasKey)` 出现 0 次；第 90–92 行注释写明“不再进页自动开始解题”，解题只由“开始解题”按钮与“重试”触发。
- **iOS 手动开始**：`PhotoSolveView`（`HomeViews.swift`）的 `solve()` 仅由“开始解题”按钮（约 696 行）与“重试”按钮（660 行）调用；`.onAppear`（715 行）只弹一次选择器、从不调 `solve()`。
- **假 Key 说明**：本轮测试中出现的 `"sk-mock-key"` 是虚构占位字符串（带 mock 标记），不是真实 Key；另只用 `"TEST-MOCK"` 哨兵常量与模拟服务端 body，不联网。

## 4. 未验证 / 仍需真机 + 真实 Key 验证的事项

与 v9.15 文档相同，本轮未用真实 Key、未联网调用真实 AI 接口：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认完整解析、结论与二面角正切值 `−√6/3` 一致（本地只验证了解析链路与七段结构）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时、截断返回五种情况在真机上的提示与重试手感。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页不自动开始、解题中点“完成”可退出。
5. 真实 OCR 质量：手写 / 打印模糊题、公式与图形混合题的识别效果；DeepSeek 路 OCR 为空时是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走 GitHub Actions / Codemagic；JVM 单测只覆盖纯协议代码（`PhotoSolveProtocol`），`PhotoSolveService`（OkHttp/ML Kit）与 Compose/SwiftUI 界面未在本机编译。
7. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 v9.15 的 kotlinc harness 替代验证。

## 5. 遗留问题

- 无新增失败用例；242/242 全绿。
- v9.15 遗留仍在：数字型 `error.message` 透传字面量（如 `HTTP 500：123`）是当前实现的真实行为，已由用例锁定；如认为应改为回落为只剩状态码，需改 `PhotoSolveProtocol.mapHttpError`（加 `isString` 判断）并同步 iOS，两端一致后再改用例——本轮未改生产代码。
- iOS 侧 `quotaExceeded(status:)` 与手动开始均为静态核对，未经 Xcode 编译；Swift 侧的等价行为测试仍缺（JVM 测不到 Swift）。
- 本轮新增的 `attemptSequence` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
