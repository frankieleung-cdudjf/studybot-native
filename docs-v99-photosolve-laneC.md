# StudyBot v9.9 Lane C — 拍照解题模拟 Key 自测扩覆盖

分支：`v99-photosolve-test`（自 origin/main `0b60502` 切出）。本轮只改拍照解题
相关代码，不动 main、不发 IPA/APK、不碰 18 道三电荷题与 v8.3（app/ 目录）。

## 1. 测试结果

### JVM 单元测试（真实协议代码）：OK (85 tests)，0 失败

- 旧 `PhotoSolveProtocolTest` 16 个 + v97 `PhotoSolveProtocolV97Test` 23 个：全部通过
- 新 `PhotoSolveProtocolV99Test` 46 个，全部通过：
  - 解析类 20：题型 6（选择/填空/计算/证明/实验/作图描述）、学科 6
    （数/物/化/生/英/地，分学科 canned 模拟结果七段齐全）、图像质量 7
    （手写/印刷/模糊/倾斜/反光/超长题干约 5000 字符/多小问递进）、
    回归 1（用户截图立体几何题：七段齐全，结论含 −√6/3 且含“钝角”）
  - 异常分支类 19：断网/无 Key/401/402/429/403/404（双端）/500 三种体
    （带服务端 message/空体/非 JSON 体）/400/超时 60s/空结果 `{}`/空文本/
    格式异常（非 JSON、choices 为空、content 为数组/空白、大括号不闭合）/
    图片损坏（读取照片失败）；每种断言中文提示非空 + 含“重试”或去设置指引；
    另单列 402 与 429 文案互不相同
  - 请求构造与哨兵/完整性类 7：B-V99-1 回归（豆包空 base64 不发图）、
    豆包无图退化纯文字、DeepSeek 长 OCR（约 5000 字符）纯文字不含 base64、
    模型名空白默认模型、未知服务商默认 DeepSeek 端点、哨兵 trim 行为、
    `isComplete()` 判定

工具链（复用 v97 已验证的）：临时下载 JDK 17 + kotlinc 2.0.21 +
kotlinx-serialization 1.7.3 + JUnit 4.13.2 到 `~/workspace/.v99-toolchain`
（用完可删），编译真实 `PhotoSolveProtocol.kt` + 三套测试并运行。

```sh
export JAVA_HOME=<jdk> PATH=<jdk>/bin:$PATH
kotlinc -jvm-target 17 -Xplugin=kotlinc/lib/kotlinx-serialization-compiler-plugin.jar \
  -cp kotlinx-serialization-json.jar:kotlinx-serialization-core.jar:junit.jar:hamcrest.jar \
  -d out android/app/src/main/java/com/tifen/review/data/PhotoSolveProtocol.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolTest.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV97Test.kt \
  android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV99Test.kt
java -cp out:kotlinx-serialization-json.jar:kotlinx-serialization-core.jar:junit.jar:hamcrest.jar:kotlinc/lib/kotlin-stdlib.jar \
  org.junit.runner.JUnitCore com.tifen.review.data.PhotoSolveProtocolTest \
  com.tifen.review.data.PhotoSolveProtocolV97Test com.tifen.review.data.PhotoSolveProtocolV99Test
# 预期：OK (85 tests)
```

首轮 84/85：`errorBranch_everyErrorHasHintAndRetryOrSettings` 失败——OCR 为空
文案只有“重拍”没有“重试”。根因为文案不一致（其余异常均含“重试”），已把
双端 `ocrEmptyError` 文案补为“…后重试，或改用豆包视觉模型直接看图识别”，
重测 85/85。

### iOS 静态断言：33/33 通过

`scripts/check-photosolve-v99.py`（本机无 Xcode/Swift，对
`PhotoSolveService.swift` / `HomeViews.swift` 做源码断言）：v97 基线 16 项
复核通过 + v99 新增 17 项通过（含 B-V99-1~B-V99-5、mockResultFor、
isComplete/missingSegments、缺失段提示、重试入口、超时统一 60s）。

## 2. 修掉的 bug 清单（双端对照修）

| # | 位置 | 问题 | 修复 |
|---|------|------|------|
| B-V99-1 | 双端请求构造 | 豆包 `imageBase64=""` 空串时仍拼 `data:image/jpeg;base64,` 空 `image_url` 发出 | 非空才发图，空串退化纯文字（JVM 回归用例覆盖） |
| B-V99-2 | 哨兵 | 哨兵 trim 不一致 | 定案：保留 trim（对用户 Key 友好），测试断言改为“trim 后走模拟”，并补用例 |
| B-V99-3 | iOS `normalizedImage` | 无零尺寸守卫，size 0 时 `1600/0` 得 +inf 后取整为 1x1 空白图，坏图被当正常图继续解题 | `solve()` 压缩前判 `size.width<=0 \|\| size.height<=0`，抛“读取照片失败”类错误，走报错+重试；`normalizedImage` 内加防御性守卫（安卓 `loadAndCompressBitmap` 已有 `maxSide<=0` 返回 null，不动） |
| B-V99-4 | 双端结果模型 + 结果页 | 只有全空才判异常，部分 JSON 静默渲染不完整结果 | 新增 `isComplete()`（七段均非空）与 `missingSegments()`（缺失段中文名）供测试与 UI 断言；生产行为不改成抛错，改为渲染已有段 + 提示缺失段（双端结果页均加“本次解析不完整，缺失：……”卡片） |
| B-V99-5 | 双端错误映射 + 超时 | 402 与 429 文案合并，用户分不清额度不足还是限流；超时文案写 60 秒但安卓 `callTimeout=90s`、iOS 资源超时 90s | 402“账户余额不足”与 429“调用过于频繁被限流”文案分开；安卓 `callTimeout` 与 iOS `timeoutIntervalForResource` 一律改为 60s，与文案一致 |
| — | OCR 为空文案 | 文案只有“重拍”没有“重试”，与其余异常不一致（首轮 84/85 暴露） | 双端补为“…后重试，或改用豆包视觉模型直接看图识别” |

## 3. 补齐的缺口

- `mockResult()` 只有 1 道数学二次函数 canned 结果 → 新增
  `mockResultFor(subject/type)`（安卓 `PhotoSolveProtocol`）与
  `mockResultFor(subject:type:)`（iOS `PhotoSolveService`），同款 canned 内容：
  6 学科（数/物/化/生/英/地）+ 6 题型（选择/填空/计算/证明/实验/作图描述），
  七段齐全；未知组合回落默认数学题。
- iOS 结果/报错页重试入口：已补读 `HomeViews.swift`——报错卡片有“重试”按钮
  （`Button("重试") { Task { await solve() } }`），与安卓一致，无需改动；
  静态断言已覆盖。

## 4. 改动文件

- `android/.../data/PhotoSolveProtocol.kt`：B-V99-1、402/429 文案分拆、OCR 文案、
  `isComplete()`/`missingSegments()`、`mockResponseJsonFor`/`mockResultFor`
- `android/.../data/PhotoSolveService.kt`：`callTimeout` 90s → 60s
- `android/.../ui/screens/PhotoSolveScreen.kt`：结果页缺失段提示卡片
- `ios/StudyBot/PhotoSolveService.swift`：B-V99-1/3/4/5、OCR 文案、`mockResultFor`
- `ios/StudyBot/HomeViews.swift`：结果页缺失段提示卡片
- 新增 `android/.../data/PhotoSolveProtocolV99Test.kt`（46 个用例）
- 新增 `scripts/check-photosolve-v99.py`（iOS 静态断言 33 项）
- 新增本文档 `docs-v99-photosolve-laneC.md`

## 5. 未验证 / 仍需用户用真实 Key 在真机上验证的事项

本轮未用真实 Key、不联网调用真实 AI 接口（模拟 Key `TEST-MOCK` 只出现在
测试代码/报告里并注明）；以下事项只能由她在真机上用自己的 Key 验证：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认结论与
   二面角正切值 `−√6/3` 一致（本地只验证了模拟返回的解析链路）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）
   填到设置里再试；空图不再发空 `image_url`。
3. 402（余额不足）与 429（限流）两类报错在真机上的文案区分是否符合预期。
4. 部分 JSON（缺个别段）时真机结果页的缺失段提示是否符合预期。
5. 双端完整编译仍需走 GitHub Actions / Codemagic（本机无 Xcode、无 Android
   SDK/Gradle；JVM 单测只覆盖纯协议代码，Service 与 Compose/SwiftUI 界面
   未在本机编译）。
