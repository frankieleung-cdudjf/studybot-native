# StudyBot v9.6 Lane 5 — 拍照 / 相册 AI 解题修好

分支：`v96-photosolve`（自 origin/main 9acd62f 切出，不合入 main）。
只交报告与分支 commit，不发包；18 道三电荷题未动；v8.3（`app/`）未动。

## 根因清单（截图佐证：用户已配 DeepSeek Key、已拍立体几何 17 题，页内仍显示“在线解题接口尚未接入本版本”）

| # | 位置 | 现象 |
|---|------|------|
| R1 | iOS `HomeViews.swift` PhotoSolveView（旧版）；安卓 `HomeScreen.kt`（旧版） | **根本原因：接口根本没接通**。有 Key 也只显示占位提示，不发任何网络请求；安卓同样只有占位对话框。 |
| R2 | iOS `PhotoSolveView.onAppear`（旧版） | 每次出现都弹选择器：取消选择器后视图再次出现会立刻重弹，陷入循环。 |
| R3 | iOS `CameraPickerView`（旧版）；安卓 `HomeScreen.kt` 拍照 onClick（旧版） | 无相机设备时 iOS 仍创建 `UIImagePickerController(.camera)`，弹出即崩溃；安卓未授权时直接 `TakePicture.launch`，抛 `SecurityException` 闪退。 |
| R4 | iOS `PhotoPickerView` / `CameraPickerView`（旧版） | 读图失败静默无反应。 |
| R5 | 双端（旧版） | 无加载态、无重试、无结果页、无超时处理。 |
| R6 | 安卓 `Store`（旧版） | 只存 Key，不存服务商与模型；设置页无服务商选择。 |
| R7 | 安卓 `HomeScreen.kt`（旧版） | `photoUri` 在 `remember` 里只建一次，重复拍照复用同一文件。 |

## 修复内容

- **新增 iOS `ios/StudyBot/PhotoSolveService.swift`**：Vision 本机 OCR（中+英）→ 压缩（长边 ≤1600px、JPEG 0.82）→ DeepSeek（`deepseek-chat`，纯文字，靠 OCR 供题干，因 DeepSeek 对话接口不支持图片）/ 豆包（方舟 `chat/completions`，图文直传）→ 宽容 JSON 解析 → 高考答题卡标准结果（识别题干 / 思路分析 / 完整解答 / 结论 / 得分点 / 易错点），非 JSON 原文兜底渲染，永不闪退。错误映射：401 Key 无效、402/429 额度限流、404 模型不存在（豆包提示填方舟接入点 ID `ep-…`）、超时 60s、网络失败，全部中文明示。
- **重写 iOS `PhotoSolveView`**：`didPresentPicker` 修 R2；`isSourceTypeAvailable(.camera)` 修 R3；读图失败写 `statusMessage` 修 R4；状态机：未配 Key → 就绪 → 解题中（`ProgressView` + 防重复点击）→ 报错可重试 → 结果分段呈现；换图清空旧结果；顶部“完成”返回按钮 + 底部安全区按钮。
- **iOS `Stores.swift` / 设置页**：新增 `apiModel`（本机 UserDefaults，可空，空时按服务商取默认值）；设置页加“模型 / 接入点”栏与说明。
- **Xcode 工程**：`gen_pbxproj.py` 的 `SWIFT_FILES` 加 `PhotoSolveService.swift`，`project.pbxproj` 用脚本同款确定性 UUID 手工增补引用。
- **新增安卓 `data/PhotoSolveProtocol.kt`**（纯 Kotlin，与 iOS 同一份契约，可 JVM 单测）与 **`data/PhotoSolveService.kt`**（ML Kit 中文 OCR + EXIF 纠正 + OkHttp 调用）。
- **新增安卓 `ui/screens/PhotoSolveScreen.kt`**：全屏解题页，进页自动开始解题；无 Key 明确提示去设置；失败卡片带重试；结果按答题卡标准分段；返回按钮始终可用。
- **安卓 `HomeScreen.kt`**：拍照先查设备与权限（拒绝给明确提示）、每次拍照新建文件、拍完/选图进 `PhotoSolveScreen` 覆盖层；删除占位对话框。
- **安卓 `Store` / 设置页**：新增服务商与模型字段；设置页加服务商选择与模型栏，更新过时文案。
- **安卓 `build.gradle.kts`**：新增 `com.google.mlkit:text-recognition-chinese:16.0.0`（本机 OCR）与 `testImplementation("junit:junit:4.13.2")`。
- **自测钩子**：双端 `apiKey == "TEST-MOCK"` 时不联网，返回内置模拟结果（与真实接口走同一解析路径）。仓库无任何真实 Key。

## 自测结果

- 安卓协议单测（`PhotoSolveProtocolTest`，16 个）：用 kotlinc 2.0.21 在 JVM 上对**真实文件**编译并运行，**全部通过**。覆盖：模拟返回全字段解析、``` 包裹 JSON 提取、非 JSON 原文兜底、缺失字段默认值、字符串型步骤、DeepSeek 请求无 `image_url`、豆包请求含 `image_url`、401/402/429/404/500 错误映射、豆包 404 提示 `ep-…`、模型回复提取。
- 静态自查：全部改动文件括号平衡；新 iOS 代码 0 处 `try!`/`as!`/`fatalError`；全仓无硬编码 Key；无“尚未接入本版本 / 本地占位”残留文案。
- **未完成的验证（环境限制，如实记录）**：
  - 本机 Gradle 无法构建：沙箱拦截 Gradle 守护进程的回环 TCP（strace 实测：连接被回 `muse: Other TCP connections is turned off for this assistant. To allow it, ask the user to open Muse settings -> Permissions -> Direct network protocols and switch other_tcp from Deny to Ask.`），与代码无关。需走 GitHub Actions / Codemagic 云端编译验证双端。
  - 本机无 Xcode/Swift，iOS 侧无法本地编译，同样需云端 macOS runner 验证。
  - 全流程真机验证（真实 Key 调用、拍照/相册实拍、超时重试手感）仍需用户装最终版后用自己的 Key 验；本轮**未用真实 Key 测过**，也不向她索要 Key。

## 剩余需她真机验证的事项

1. iPhone 上用自己的 DeepSeek Key 拍一道题（建议就用截图那道立体几何 17 题），确认能出完整解析、结论与二面角正切 −√6/3 一致。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时四种情况的提示与重试是否符合预期。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、返回按钮。
