# StudyBot v9.43 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v943-photosolve-test`（自 `origin/main` = `6921f84` 切出，独立 worktree
`app-native-v943-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-943`、`ep-mock-943`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `6921f84`（v9.42，923 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 923，33 个既有测试类。
- 写前通读现有全部测试文件：提取 923 个用例名逐条核对，并重点读协议/服务
  生产代码与 v9.38–v9.42 文件；新文件 40 个用例名与既有 923 个零重名
  （机器核对 comm 交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：U+2000–2003/2007/2009/200A
  OCR 空白→U+2004/2005/2006/2008 + U+3164/U+FFA0 非空白对照；
  provider BOM/零宽/词连接符/NEL→韩文填充符后缀；base64 中文占位/URL-safe/
  双重前缀→引号反斜杠转义/纯 U+2004 退化；双层围栏/引号前言/尾多右花括号→
  围栏标签带 U+3164/双层数组包裹/前多右花括号；finish_reason 组合→重复
  choices 键/content 带 BOM；301/410/426/520 等→302/304/405/409/415/431/
  444/505；FileLockInterruption 等→Jar/SSLPeerUnverified/NoSuchFile/
  AccessDenied/AsynchronousClose/SSLKey/SSLProtocol/DirectoryNotEmpty/
  FileAlreadyExists；重复 steps/conclusion 键→重复 subject+analysis/
  score+pitfalls 键；斜杠转义键→\u0073ubject/\u0063onclusion 转义键认领；
  盲文/窄空格守卫→U+2004/U+2008 与 U+3164 守卫组合。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+2004/U+2005/U+2006/U+2008 算空白且 trim 去除，U+3164（韩文填充符）、
  U+FFA0（半角韩文填充符）、U+2063/U+2064（不可见分隔符/加号）不算空白；
  本轮多处以此为边界。
- 首编修正：原候选 OverlappingFileLockException / NonReadableChannelException /
  NonWritableChannelException 经编译证实是运行时异常而非 IOException，
  根本进不了 classifyIOException，已换成 SSLKey/SSLProtocol 与
  DirectoryNotEmpty/FileAlreadyExists 顶上（见 §5）。

## 2. 新增用例（40 个，`PhotoSolveProtocolV943Test.kt`，合计 963 个）

### A. 双 Key 请求构造（7）
- U+2004/U+2005/U+2006/U+2008 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+3164+U+FFA0：非空白，两路都拼接 OCR 段
- provider `豆包<U+3164>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+2004/U+2008 退化纯文字；纯 U+3164 照发原样
- model 含不可见分隔符 U+2063 原样发出，两路无 Authorization/Bearer
- OCR 含 U+2063/U+2064 两路原样保留
- 豆包 base64 含引号/反斜杠：image_url 内 JSON 转义，结构不破

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+3164>` 包完整对象可解析
- 双层数组 `[[完整对象]]` 抠出内层对象，解析完整
- 完整对象前多一个右花括号：仍抠出完整对象（与 v9.42 尾多右花括号对照）
- 字符串内以单个反斜杠结尾：判截断、原文兜底
- 等号分隔键值花括号平衡非法：不判截断、原文兜底
- 信封重复 choices 键后值胜出，提取完整七段
- content 带 BOM 前缀：提取逐字保留，解析完整、不判截断

### C. 解析类型宽容（8）
- steps 中 U+2004/U+2008 元素滤除、U+3164 元素保留
- question 只有 U+3164 不算缺失；subject 只有 U+2004 只缺学科
- conclusion 含 U+2063/U+2064 原样保留，七段完整
- 未知字段深层嵌套结构整体忽略，七段完整
- score 中 U+FFA0 保留/U+2005 滤除，pitfalls 中 U+3164 保留/U+2006 滤除
- 单条 step 长达 10000 字原样保留，七段完整
- `\u0073ubject` / `\u0063onclusion` 转义键解码后被认领
- conclusion 中 `\/`、`\b`、`\f` 转义解码为 `/`、U+0008、U+000C

### D. HTTP 错误组合（6）
- 302/304、405/409、415/431、444/505 默认分支保留状态码与服务端信息
- 503 message 只有 U+3164 原样保留；只有 U+2004 回落只剩状态码
- 503 body 为顶层 JSON 字符串/顶层数字：回落状态码、内容不透传

### E. IOException 分类（5）
- Jar/SSLPeerUnverified 普通 message 按网络错误，详情保留
- NoSuchFile/AccessDenied 按网络错误，详情保留虚构路径
- AsynchronousClose（message 为 null）未知网络错误；
  SSLKey/SSLProtocol 普通 message 按网络错误
- DirectoryNotEmpty/FileAlreadyExists 按网络错误，详情保留
- 纯中文“连接超时”与 `timed<U+3164>out` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+2004/U+2008 trim 后命中 mock（model 同类空白一并 trim），
  坏图仍优先于哨兵
- 只有 U+2005/U+2006 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+3164 trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+3164 DeepSeek 放行；只有 U+2004 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 重复 subject+analysis 键后值覆盖（前错后对），结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- 重复 score_points+pitfalls 键后值覆盖（正确 3/2 条），结论精确不变
- steps/score 含 U+2004/U+2008 空白元素滤除后 5 步/3 条，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：首编 3 处候选异常类型错误（见 §1/§5，修正后）**OK (40 tests)**，
  0 失败。
- 全量 34 个类合跑：**OK (963 tests)**，0 失败。旧 33 类 923 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**
  （任务书写的 33/0 为旧口径，脚本现行实测 38/0，如实记录）。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+3164>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；本轮空白字符
  U+2004/U+2005/U+2006/U+2008 属 Foundation `whitespaces` 集合
  （U+2000–U+200A），U+3164/U+FFA0/U+2063/U+2064 不在集合内，iOS
  `isBlank`/trim 口径与安卓一致；默认分支 switch 顺序 401/402/429/404/
  default（第 370–374 行）与安卓一致，302/304/405/409/415/431/444/505
  落默认分支、纯空白 message 回落状态码（第 393 行），U+3164 message
  非空白保留同理；截断判定与抠 JSON 逻辑同款（第 426–437 行），双层
  数组包裹/前多右花括号的逐个 "{" 尝试口径相同；重复键后值胜出为
  JSONSerialization 通行口径，列表非字符串/空白元素过滤同款
  （第 84–110 行）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **OverlappingFileLock/NonReadable/NonWritable 不是 IOException
   （本轮首编实测）**：三者是运行时异常（IllegalStateException 系），
   编译期就进不了 `classifyIOException(IOException)`，正常拍照解题
   链路亦不会以此分类，无实际影响；已在测试注释中锁定此事实。
2. **完整 JSON 前多右花括号可救、后多右花括号丢结构（本轮与 v9.42 对照）**：
   前置 `}` 不影响抠取（从对象自身 `{` 起算）；尾随 `}` 使候选串非法
   且内部无其他 `{` 可救，整段降级原文单步。模型正常输出不会多
   右花括号；如后续要修，可让抠取失败时逐个缩短右端重试，本轮只记录。
3. **纯中文“连接超时”不判超时（本轮锁定）**：分类只认英文
   `timeout`/`timed out` 子串与 InterruptedIOException 类型；中文
   message 落网络错误并原样保留详情。正常链路超时由
   SocketTimeoutException/InterruptedIOException 触发，实际影响小。
4. **NEL(U+0085) 空白口径双端不一致（v9.39 已记录，本轮复核仍在）**：
   安卓 Kotlin 不把 NEL 算空白，iOS 按空白处理。本轮
   U+2004/U+2005/U+2006/U+2008/U+3164/U+FFA0/U+2063/U+2064 双端
   口径一致，无新增分歧。
5. **iOS 守卫顺序注释与代码不符（v9.39 已记录）**：注释称 model 回填
   在图片守卫之前，代码实际相反；可观察行为无差异。
6. **豆包无图时 user content 形状双端不同（v9.39 已记录）**：安卓
   退化为纯文字字符串，iOS 始终发数组。
7. **IOException 分类双端机制不同（v9.40 已记录）**：安卓按类型+message
   子串分类，iOS 只认 `URLError.timedOut` 判超时、其余一律网络错误
   （第 347 行）。正常链路超时由 URLSession 抛 timedOut，实际影响小。
8. base64 只判空白不验编码：韩文填充符串也会原样发出（与既有结论一致）。
   正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
