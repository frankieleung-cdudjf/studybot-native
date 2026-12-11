# StudyBot v9.18 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v918-photosolve-test`（基线 `origin/main` = 6377ba4，不合入 main，不发包）
执行时间：2026-12-12
红线遵守：只用模拟 Key / 模拟服务端，不联网调用真实 AI 接口，未用、未索要真实 DeepSeek / 豆包 Key；18 道三电荷题未动；v8.3 文件（`app/` 目录）未动；不付费、不动账单；只写测试与文档，未改生产代码。

## 1. 新增

新文件 `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV918Test.kt`，新增 **44 个** JVM 用例，全部在 v9.17 代码（origin/main 6377ba4）上真实跑过。

| 组 | 用例数 | 覆盖点 |
|---|---|---|
| A. 双 Key 请求构造 | 6 | 双服务商端点/默认模型对照、同一份 OCR 双端一致、system 提示双端完全一致、决定是否发图的是 provider 而非 model 名（DeepSeek+豆包模型名仍纯文字、豆包+deepseek-chat 仍发图文）、OCR 含引号/反斜杠/换行 JSON 往返一字不差、双端采样参数一致（temperature 0.2、max_tokens 4096、stream false） |
| B. 截断/围栏边界 | 7 | 围栏内完整 JSON 仍可抠出（围栏只影响截断判定、不影响抠取）；双对象第二对象截断时取首个（与 v9.17 双完整对象取后者相对照，锚点决定取哪一个）；完整对象后多余 `{` 不判截断；截断 JSON 前有散文前言不判截断且 parseResult 抠不出对象走原文兜底；围栏截断带闭合围栏仍不判截断；围栏截断走 parseResult 单步兜底；截断发生在 solution_steps 数组值中间判截断 |
| C. parseResult 类型宽容 | 7 | solution_steps 为单个字符串收为一步；数组含 JSON null 元素过滤；数组混入对象/数组元素过滤；布尔型题干 + null 型学科 + 数字型思路全部置空；结论数字置空、缺失清单只剩"结论"；Unicode 转义 `\uXXXX` 还原为"二面角"；重复 question 键以后一次为准（见 §5） |
| D. mapHttpError 默认分支异常 body 与 HTTP 组合 | 6 | error.message 为空串只剩状态码；error 为 null 只剩状态码；body 顶层是数组只剩状态码；503 中文服务端信息保留（"HTTP 503：服务暂时不可用"）；500→429→200 成功序列；同一份 body 下豆包 404 给 ep- 提示、DeepSeek 404 给通用提示，两次文案互不相同 |
| E. classifyIOException 边界 | 6 | SSLException 带 "timed out" 判超时（message 优先于类型）；UnknownHostException 平时判网络、带 timeout 文案判超时（同一类型因 message 不同走不同分支）；中英混合"连接 timeout"判超时（与 v9.17 纯中文"请求超时"不触发相对照）；FileNotFoundException 归网络且保留 detail；timeout 文案精确字符串锁定；message 恰为 "timed out" 仍判超时 |
| F. 手动开始守卫顺序 | 5 | 空白 Key 优先于非空 OCR（Key 检查最前）；provider 带尾空格 "豆包 " 不命中"豆包"、OCR 门生效；provider 写英文 "doubao" 同样不命中；哨兵先于 provider 形态（哨兵 + 英文/带空格 provider + 空 OCR 仍直通 mock）；四步守卫序列（无 Key → 空 OCR 报错 → 补 OCR 放行 → 切豆包清空 OCR 仍放行） |
| G. 立体几何七段结构 | 7 | "钝角"只在第 4 步出现（前三步只算平面角与锐角正切值）；只缺结论/只缺思路/只缺得分点三态（缺失清单各恰好一项）；围栏内完整二面角仍解析完整、结论精确；结论处截断三联断言（isTruncatedJson 真、extractJsonObject 为 null、parseResult 单步仍含"钝角"与"−√6"）；步骤为空数组、结论仍精确。结论精确字符串：`二面角 A1-BD-C1 为钝角，其正切值为 −√6/3。`（负号为 U+2212） |

删减说明：初稿 44 个即定稿，无删减，落在任务目标 30–45 内（上限 44）。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：系统 JDK 21（openjdk 21.0.13.1）+ `~/workspace/.v910-toolchain` 内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出 `~/workspace/.v918-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，与 v9.17 相同）。

- 新类单独跑：首跑 40/44，4 失败（见 §5）；按实际行为修正测试自身的变体构造后重跑 **OK (44 tests)**。
- 全量 10 个类合跑：**OK (329 tests)**，0 失败。旧 9 个类共 285 个用例（10 + 20 + 29 + 27 + 44 + 43 + 43 + 23 + 46），无回归。
- 总计：**329 个 JVM 用例**（285 + 44），0 失败。

## 3. 生产代码改动确认：0 行

- `git diff origin/main --stat`：仅新增 2 个文件——测试文件 `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV918Test.kt` 与本文档 `docs-v918-photosolve-laneD.md`；`android/app/src/main/`、`ios/`、`app/`（v8.3）及所有数据文件 0 行改动。
- 测试中出现的 `"sk-mock-key"` 是虚构占位字符串（带 mock 标记），不是真实 Key；另只用 `"TEST-MOCK"` 哨兵常量与模拟服务端 body，不联网。

## 4. 未验证 / 仍需真机 + 真实 Key 验证的事项

与 v9.17 文档相同，本轮未用真实 Key、未联网调用真实 AI 接口：

1. iPhone 上用自己的 DeepSeek Key 拍截图那道立体几何大题，确认完整解析、结论与二面角正切值 `−√6/3` 一致（本地只验证了解析链路与七段结构）。
2. 豆包 Key 路径：默认视觉模型名若报 404，按提示把方舟接入点 ID（`ep-…`）填到设置里再试。
3. 无 Key、Key 填错、断网、超时、截断返回五种情况在真机上的提示与重试手感。
4. 安卓真机：相机权限拒绝后的提示、拍照与相册两路、进页不自动开始、解题中点“完成”可退出。
5. 真实 OCR 质量：手写 / 打印模糊题、公式与图形混合题的识别效果；DeepSeek 路 OCR 为空时是否如预期提示重拍（豆包可直接看图）。
6. 云端编译验证：本机无 Xcode、无 Android SDK/Gradle，双端完整编译仍需走 GitHub Actions / Codemagic；JVM 单测只覆盖纯协议代码（`PhotoSolveProtocol`），`PhotoSolveService`（OkHttp/ML Kit）与 Compose/SwiftUI 界面未在本机编译。
7. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。

## 5. 本轮发现并锁定的真实行为（非失败，是用例先写错、按实现修正）

1. **测试变体构造勿用字符串 replace**：二面角 JSON 变体（删结论/思路/得分点、步骤置空）初版用 `String.replace` 做字段删除，因源 JSON 跨行排版、替换模式缺换行与缩进而静默落空，4 个用例误判为"完整"。已改为程序化构造（`JsonObject` 删键 / 置空数组后重编码），并在用例注释中注明；生产代码无问题。
2. **重复 JSON 键以后一次为准**：`parse_duplicateQuestionKeyKeepsLast` 首跑即通过，锁定 kotlinx 解析行为——同一对象里 `question` 出现两次时取后者。若将来换解析器，须同步复核此用例。
3. **其余 40 个用例首跑即通过**，无实现行为修正。

## 6. 遗留问题

- 无新增失败用例；329/329 全绿。
- v9.17 遗留仍在：数字型 `error.message` 透传字面量（如 `HTTP 500：123`）是当前实现的真实行为，已由旧用例锁定；如认为应改为回落为只剩状态码，需改 `PhotoSolveProtocol.mapHttpError`（加 `isString` 判断）并同步 iOS，两端一致后再改用例——本轮未改生产代码。
- iOS 侧 `quotaExceeded(status:)` 与手动开始均为 v9.17 静态核对，本轮未重复核对；Swift 侧的等价行为测试仍缺（JVM 测不到 Swift）。
- 本轮新增的 `simulateServiceResponse` / `simulateSolveGuards` 两个模拟器复刻的是 Service 层守卫链；若后续 Service 改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，改动不影响 App 行为）。
