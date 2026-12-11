# StudyBot v9.7 Lane 3 — 拍照解题模拟 Key 全流程自测

分支：`v97-photosolve-test`（自 origin/main `41190b5` 切出；本线提交 `a7182e7`）。
只做本线，不碰其他线文件；未动 v8.3 文件；未动 18 道三电荷题；不发 IPA/APK；
不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

> 注意（共享工作区事故，如实记录）：五条线共用同一工作区检出，期间有其他线
> 切分支导致本线未提交改动被 stash（`stash@{0}`，已恢复并提交），另有
> Lane 2 的提交 `5fa2393`（模拟卷入库 +66 题）误落在本分支上（当时检出的
> 正是本分支，该提交只在本分支存在）。本线未动 Lane 2 的文件，push 时该提交
> 会随分支一并发布，合并时请注意归属；建议后续各线用独立 worktree。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-test-xxx`（**假 Key**，仅用于说明“不是哨兵”；从未发往任何
  真实接口，也未用它做任何联网验证；401 等异常一律用本地模拟服务端返回验证）。

## 1. 链路逐环节检查结果（双端对照）

| 环节 | iOS（Swift） | 安卓（Kotlin） | 结论 |
|---|---|---|---|
| 拍照入口 | `HomeViews.PhotoSolveView`，先 `isSourceTypeAvailable(.camera)`，权限提前申请，拒绝弹“去设置” | `HomeScreen.startTakePhoto`，先查 `FEATURE_CAMERA_ANY` 与权限，拒绝给明确提示；每次拍照新建文件 | 通过 |
| 相册选择 | `PHPickerView`（单图），读图失败写 `statusMessage` | `PickVisualMedia`，选图进 `PhotoSolveScreen` | 通过 |
| 图片压缩 | 长边 ≤1600px、JPEG 0.82（`normalizedImage`/`jpegData`） | EXIF 纠正 + 采样压缩到长边 ≤1600、JPEG 82（`loadAndCompressBitmap`） | 通过 |
| OCR/识别 | Vision 本机 OCR（中+英） | ML Kit 中文识别（本机） | 通过（本机无真机，未实拍验证） |
| DeepSeek 调用 | `deepseek-chat`，纯文字（OCR 供题干），无 `image_url`；OCR 为空直接报错不发空请求 | 同左（`PhotoSolveProtocol.buildRequestJson`） | 通过（JVM 单测验证请求体） |
| 豆包调用 | 方舟 `chat/completions`，图文直传（`image_url` data URI）；默认视觉模型，可填 `ep-…` 接入点 ID | 同左 | 通过（JVM 单测验证请求体） |
| 结果页渲染 | `PhotoSolveResultView`：识别题干/思路分析/完整解答/结论/得分点/易错点七段 | `PhotoSolveResultContent`：同款七段 | 通过 |
| 错误处理 | 401/402·429/404（豆包提示 `ep-…`）/超时 60s/网络失败/返回异常，中文明示 | 同款映射（`mapHttpError`） | 通过 |
| 防重复/防卡死 | 解题中禁用“开始解题”，“完成”始终可用；换图清空旧结果 | 同款；另见 B1/B5 修复 | 通过 |
| Key 存储 | UserDefaults 本机（同步读，无竞态） | DataStore Flow（异步，见 B1） | 通过（修后） |
| 模拟钩子 | `apiKey == "TEST-MOCK"` 返回内置模拟结果 | 同左 | 通过 |

## 2. 用例清单与通过数（本地可跑方式验证）

验证手段（均未联网调用真实接口）：

1. **JVM 单元测试（真实协议代码）**：本机无 JDK/Kotlin，曾从 Adoptium/GitHub/Maven
   临时下载 JDK 17 + kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2
   到 `~/workspace/.v97-toolchain`（已清理，可按本文命令复现），编译真实文件
   `PhotoSolveProtocol.kt` + 两套测试并运行。**39/39 通过**（旧 `PhotoSolveProtocolTest` 16 个
   + 新 `PhotoSolveProtocolV97Test` 23 个），见 `android/app/src/test/.../PhotoSolveProtocolV97Test.kt`。
2. **iOS 静态核查脚本**：本机无 Xcode/Swift，对 `PhotoSolveService.swift` /
   `HomeViews.swift` / `Stores.swift` 做 29 项静态断言（端点、模型、超时、哨兵、
   空结果守卫、七段、重试、无 `try!`/`fatalError`、无真实 Key），**29/29 通过**。
3. **本地模拟服务端**：Python `http.server` 桩（127.0.0.1:8931）模拟 DeepSeek/豆包
   返回（成功/401/429/404/500/非 JSON/空 choices/`{}`/数组 content 共 10 路），curl
   验证状态码与 JSON 合法；与 JVM 单测内嵌的 canned payload 为同一批文本。
   App 端点写死为真实域名，本机无法把 App 流量改指到桩（也不应改），故桩只验
   载荷合法性，解析/映射断言由 JVM 单测对真实代码执行。

### DeepSeek 路（7 个新用例，全部通过）

- 二面角模拟返回解析：结论含 `−√6/3` 且含“钝角”，4 步、3 得分点、2 易错点齐全
- 二面角整包（`choices[0].message.content`）解析：结论仍为 `−√6/3`
- 请求体：纯文字、无 `image_url`、不含 base64 图片、含 OCR 题干
- 空 OCR 仍可构造请求（拦截在 Service 层，不崩）
- 401 错误 Key 映射（含模拟服务端 401 返回体形态）
- 404 不提示 `ep-…`（与豆包区分）
- 未知服务商默认走 DeepSeek 端点

### 豆包路（5 个新用例，全部通过）

- 二面角请求体：含 `image_url`（data URI）与 OCR 题干
- 无图时退化为纯文字、不含 `image_url`、不崩
- 404 提示填方舟接入点 ID（`ep-…`）
- 429/500 映射；500 空体/非 JSON 体仍保留状态码
- 默认模型 `doubao-seed-1-6-vision-250815`、默认端点正确

### 异常场景（11 个新用例，全部通过；每种都有明确中文提示 + 重试入口）

| 场景 | 验证方式 | 用户所见 |
|---|---|---|
| 断网 | `networkError` 文案断言 + Service 层 `IOException → networkError` 代码核查 | “网络连接失败：…请检查网络后重试。”+重试 |
| 无 Key | `noApiKeyError` 文案断言；双端页无 Key 卡片 + 去设置指引 | “尚未配置 API Key…”+去设置 |
| 错误 Key（401） | 模拟服务端 401 返回体 → `mapHttpError(401)` | “API Key 无效或已过期（接口返回 401）…”+重试 |
| 超时 | 常量 `REQUEST_TIMEOUT_SECONDS == 60`；OkHttp/URLSession 超时配置代码核查（连接/读取 60s、资源 90s；`SocketTimeoutException`/`URLError.timedOut` → 超时错误） | “请求超时（60 秒无响应）…”+重试 |
| 返回格式异常 | choices 为空 / content 为数组 / content 空白 / message 缺失 → `extractModelContent == null`；非 JSON 原文兜底仍可渲染 | “接口返回异常：返回内容为空或格式异常…”+重试 |
| 空结果 `{}` | `parseResult("{}").isEmpty()`；双端 Service 空结果守卫（B2） | 同上，不渲染空白页 |
| 前言带花括号 | `parseResult` 含 `{函数}` 前言仍抠出 JSON（B6） | 正常七段结果 |
| 模型 404（双端） | DeepSeek/豆包分别断言 | 404 提示；豆包提示 `ep-…` |
| 限流/余额（402/429） | 映射断言 | “调用被限流或余额不足…”+重试 |
| 500 服务端错 | 模拟服务端 500（含 `error.message` / 空体 / 非 JSON 体） | 保留状态码与服务端信息 + 重试 |
| 读图失败 | 安卓模拟路径先读图（B3）；iOS 读图失败写 `statusMessage` | “读取照片失败…”+重试 |

另有哨兵用例 1 个：只有精确的 `TEST-MOCK` 走模拟，`sk-test-xxx`（假 Key）、
`test-mock`、带空格的 `TEST-MOCK` 均不是哨兵。

**合计：39/39 通过（旧 16 + 新 23），0 失败。** 首轮曾出现 1 失败
（前言花括号用例），定位为 B6 真 bug，修复后重测通过。

## 3. 修掉的 bug 清单（只改拍照解题相关代码）

| # | 位置 | 问题 | 修复 |
|---|---|---|---|
| B1 | 安卓 `PhotoSolveScreen.kt` | 进页自动解题常不触发：Key 经 DataStore Flow 异步到达，首帧常为空；`LaunchedEffect(imageUri)` 只监听图，Key 晚到时永远不自动开始，只停在“点开始解题”闲置卡片 | 改为 `LaunchedEffect(imageUri, hasKey)`，Key 到达后立即自动开始 |
| B2 | 双端 `PhotoSolveService` + 结果模型 | 模型返回 `{}`（或全空字段）时渲染空白结果页，无报错、无重试 | 结果模型加 `isEmpty()` 判定；`solve()` 解析后为空即抛“返回内容为空或格式异常”，走报错+重试 |
| B3 | 安卓 `PhotoSolveService.solve` | 模拟路径直接返回，损坏/不存在的 Uri 也显示“解题成功” | 模拟前先读图压缩，读图失败报“读取照片失败” |
| B4 | iOS `PhotoSolveService.solve` | 模拟路径跳过压缩步骤，未走完整流程前半段 | 模拟路径先跑 `normalizedImage` + `jpegData` 再返回模拟结果 |
| B5 | 安卓 `PhotoSolveScreen.kt` | 解题中“完成”按钮禁用，但系统返回手势可用，行为不一致、用户以为卡死 | “完成”始终可用（退出即取消解题，与 iOS 一致） |
| B6 | 双端 `extractJSONObject` | 取第一个 `{` 到最后一个 `}`；模型前言带花括号（如“本题考查 {函数} 最值”）时抠出非法 JSON，整段降级为原文，丢掉全部结构化字段（得分点/易错点/结论） | 逐个 `{` 尝试，能解析为 JSON 对象才返回（iOS/Android 同款） |

## 4. 未验证 / 仍需用户用真实 Key 在真机上验证的事项

**本轮未用真实 Key 测过，也未向用户索要 Key；以下事项只能由她在真机上用自己的 Key 验证：**

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题（直三棱柱二面角），确认能出
   完整解析、结论与二面角正切值 `−√6/3` 一致（本地只验证了模拟返回的解析链路）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时四种情况在真机上的提示与重试手感是否符合预期。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页自动开始解题（B1 修复后）、
   解题中点“完成”可退出。
5. 真实 OCR 质量：手写/打印模糊题、公式与图形混合题的识别效果；DeepSeek 路 OCR 为空时
   是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走
   GitHub Actions / Codemagic；JVM 单测只覆盖了纯协议代码（`PhotoSolveProtocol`），
   `PhotoSolveService`（OkHttp/ML Kit）与 Compose/SwiftUI 界面未在本机编译。

## 5. 复现（JVM 单测）

```sh
# 临时下载工具链（约 280MB，用完可删）
# JDK 17: https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse
# kotlinc 2.0.21: https://github.com/JetBrains/kotlin/releases/download/v2.0.21/kotlin-compiler-2.0.21.zip
# kotlinx-serialization-json/core-jvm 1.7.3、junit 4.13.2、hamcrest-core 1.3（Maven Central）
export JAVA_HOME=<jdk> PATH=<jdk>/bin:$PATH
kotlinc -jvm-target 17 -Xplugin=kotlinc/lib/kotlinx-serialization-compiler-plugin.jar \
  -cp kotlinx-serialization-json.jar:kotlinx-serialization-core.jar:junit.jar:hamcrest.jar \
  -d out android/app/src/main/java/com/tifen/review/data/PhotoSolveProtocol.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolTest.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV97Test.kt
java -cp out:kotlinx-serialization-json.jar:kotlinx-serialization-core.jar:junit.jar:hamcrest.jar:kotlinc/lib/kotlin-stdlib.jar \
  org.junit.runner.JUnitCore com.tifen.review.data.PhotoSolveProtocolTest com.tifen.review.data.PhotoSolveProtocolV97Test
# 预期：OK (39 tests)
```
