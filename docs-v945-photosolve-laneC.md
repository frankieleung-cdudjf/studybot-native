# StudyBot v9.45 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v945-photosolve-test`（自 `origin/main` = `9cfaedc` 切出，独立 worktree
`app-native-v945-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-945`、`ep-mock-945`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `9cfaedc`（v9.44，1003 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 1003，35 个既有测试类。
- 写前机器提取现有全部测试文件 1003 个用例名（982 个不重名，既有类间
  有重名）逐条核对，并重点读协议生产代码与 v9.44 文件；新文件 40 个
  用例名与既有零重名（机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：U+001C–U+001E OCR
  空白/U+115F 对照→U+001F 空白 + U+200C/U+2062 非空白对照；
  provider 高棉后缀→双向隔离符 U+2066/U+2069 后缀；base64
  U+FFFC/标签空格→U+001F 退化/U+FFFD 与 U+FFFA 照发；围栏标签
  U+001C/重复 message/choice null 字符串→围栏标签 U+200C/对象前双
  右方括号/重复 content/choice 数组数字/content 只有 U+200C；
  箭头分隔/\u12 截断→竖线分隔/未写完代理对转义 \uD83 截断；
  406–417 等默认分支→419/421/422/423/424/428/506/508；error
  数组/数字→error 布尔/null 回落；IIO/Remote/Marshal/Unmarshal
  →HttpTimeout/HttpConnectTimeout 与 RMI 子类（见 §5）；
  立体几何重复 question/结论转义→未知 U+2062 键/U+001F 空白元素/
  \u0073core_points 转义键；U+001C/U+115F 守卫→U+001F/U+200C 守卫。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+001F 算空白且 trim 去除，U+200C、U+2062、U+2066–U+2069、
  U+202A/U+202E、U+206B/U+206E、U+FFF0/U+FFF8、U+FFFA、U+FFFD
  不算空白；本轮多处以此为边界。探针同时证实本轮 8 个异常类型
  （HttpTimeout/HttpConnectTimeout/NoSuchObject/StubNotFound/
  ConnectIOException/Unexpected/Server/Access）均为 IOException
  且非 InterruptedIOException、构造器可用。

## 2. 新增用例（40 个，`PhotoSolveProtocolV945Test.kt`，合计 1043 个）

### A. 双 Key 请求构造（7）
- U+001F OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+200C+U+2062：非空白，两路都拼接 OCR 段
- provider `豆包<U+2066>`/`豆包<U+2069>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+001F 退化纯文字；纯 U+FFFD 照发原样
- model 含双向嵌入/覆盖符 U+202A/U+202E 原样发出，两路无 Authorization/Bearer
- OCR 含 U+FFF0/U+FFF8 两路原样保留
- 豆包 base64 尾带行间注释分隔符 U+FFFA 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+200C>` 包完整对象可解析
- 完整对象前两个右方括号：仍抠出完整对象，解析完整
- 竖线分隔键值花括号平衡非法：不判截断、原文兜底
- 字符串内以未写完的代理对转义 `\uD83` 结尾：判截断、原文兜底
- 信封重复 content 键后值胜出，提取完整七段
- 首个 choice 为数组 / 数字：提取返回 null 不闪退
- content 只有 U+200C：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中 U+001F 元素滤除、U+200C 元素保留
- question 只有 U+2062 不算缺失；subject 只有 U+001F 只缺学科
- conclusion 含 U+2066/U+2069 原样保留，七段完整
- score 中 U+FFFD 保留/U+001F 滤除，pitfalls 中 U+FFF0 保留/U+001F 滤除
- `\u0073core_points` 转义键解码后被认领（七段转义键补齐）
- 500 条 score_points 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+2062：整体忽略，七段完整
- conclusion 含已弃用格式符 U+206B/U+206E 原样保留，七段完整

### D. HTTP 错误组合（6）
- 419/421、422/423、424/428、506/508 默认分支保留状态码与服务端信息
- 503 message 只有 U+200C 原样保留；只有 U+001F 回落只剩状态码
- 503 error 为布尔/null：回落状态码、内容不透传

### E. IOException 分类（5）
- HttpTimeout/HttpConnectTimeout 普通 message 按网络错误（类型名带
  Timeout 也不判超时），详情保留
- NoSuchObject/StubNotFound 普通 message 按网络错误，详情保留
- ConnectIOException/Unexpected 普通 message 按网络错误，详情保留
- Server/Access 普通 message 按网络错误，详情保留
- `time<U+200C>out` 与 `timed<U+2062>out` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+001F trim 后命中 mock（model 同类分隔符一并 trim），
  坏图仍优先于哨兵
- 只有两个 U+001F 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+200C trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+200C DeepSeek 放行；只有 U+001F 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+2062 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含 U+001F 空白元素滤除后 5 步/2 条，结论精确不变
- `score_points` 键写成 `\u0073core_points` 转义，解码后结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。注：沙箱 `/tmp`
已满（512M tmpfs 100%），本轮编译输出放 `~/workspace/.v945-scratch`。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过）。
- 全量 36 个类合跑：**OK (1043 tests)**，0 失败。旧 35 类 1003 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+2066/U+2069>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮非空白字符 U+200C/U+2062/U+2066–U+2069/U+202A/U+202E/
  U+206B/U+206E/U+FFF0/U+FFF8/U+FFFA/U+FFFD 均不在 Foundation
  `whitespacesAndNewlines` 集合内，iOS `isBlank`/trim 口径与安卓
  一致（content 只有 U+200C 时第 362 行 trim 后非空、照常放行，
  同安卓）；首个 choice 为数组/数字时 `[[String: Any]]` 转换失败
  （第 359 行），与安卓返回 null 同为拒绝；默认分支 switch 顺序
  401/402/429/404/default（第 368–374 行）与安卓一致，419/421/
  422/423/424/428/506/508 落默认分支，error 为布尔/null 时
  `as? [String: Any]` 失败（第 385 行）回落状态码同理；截断判定与
  抠 JSON 逻辑同款，对象前双右方括号的逐个 "{" 尝试口径相同；
  重复 content 键后值胜出为 JSONSerialization 通行口径。
- 分歧项（只记录，未改生产代码）：**U+001F 单元分隔符空白口径
  双端不一致**——安卓 Kotlin 算空白（trim 去除、isBlank 为真），
  iOS Foundation `whitespacesAndNewlines` 不含此符（与 v9.44 记录
  的 U+001C–U+001E 同源，现四分隔符齐）。故 iOS 上只有 U+001F 的
  OCR 不会被 OCR 门拦、只有 U+001F 的 Key 不算未配置、哨兵两侧带
  U+001F 不命中 mock、steps U+001F 元素不滤除、subject U+001F
  不算缺失、503 U+001F message 原样保留、豆包 base64 只有 U+001F
  时 `isBlank` 为假会照发，与本轮 JVM 断言相反。正常链路 Key/OCR/
  模型输出不会只有此类控制符，实际影响小。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **HttpTimeoutException 类型名带 Timeout 也不判超时（本轮锁定）**：
   安卓 `classifyIOException` 只认 InterruptedIOException 子类与
   message 子串，`java.net.http` 的 HttpTimeout/HttpConnectTimeout
   若 message 不含 timeout/timed out 会按普通网络错误报错。现行
   安卓链路用 HttpURLConnection，超时以 SocketTimeoutException
   （InterruptedIOException 子类）出现，不受影响；若将来换
   java.net.http 客户端需补类型判断。iOS 侧只认
   `URLError.timedOut`（第 347 行），机制不同（v9.40 已记录）。
2. **U+001F 空白口径双端不一致（本轮补齐记录，见 §4）**：安卓算
   空白、iOS 不算，与 U+001C–U+001E 同源。正常链路不会出现纯
   分隔符输入，实际影响小。
3. **NEL(U+0085) 空白口径双端不一致（v9.39 已记录，本轮复核仍在）**：
   安卓 Kotlin 不把 NEL 算空白，iOS 按空白处理。
4. **iOS 守卫顺序注释与代码不符（v9.39 已记录）**：注释称 model 回填
   在图片守卫之前，代码实际相反；可观察行为无差异。
5. **豆包无图时 user content 形状双端不同（v9.39 已记录）**：安卓
   退化为纯文字字符串，iOS 始终发数组。
6. **IOException 分类双端机制不同（v9.40 已记录）**：安卓按类型+message
   子串分类，iOS 只认 `URLError.timedOut` 判超时、其余一律网络错误。
7. base64 只判空白不验编码：替换字符/行间注释分隔符串也会原样发出
   （与既有结论一致）。正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
