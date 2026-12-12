# StudyBot v9.42 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v942-photosolve-test`（自 `origin/main` = `288c65f` 切出，独立 worktree
`app-native-v942-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-942`、`ep-mock-942`，均为测试夹具，不是任何真实凭据；
  本轮另断言 model 名填成哨兵字样也只是普通 model 字段、请求体不含
  `Authorization`/`Bearer`（Key 只走请求头）。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `288c65f`（v9.41，883 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 883，32 个既有测试类。
- 写前通读现有全部测试文件：提取 883 个用例名逐条核对，并重点读协议/服务
  生产代码与 v9.38–v9.41 文件；新文件 40 个用例名与既有 883 个零重名
  （机器核对 comm 交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：U+2002/2003/2007/200A/
  U+202F OCR 空白→U+2000/U+2001/U+2009 + U+180E/U+2800 非空白对照；
  provider 零宽/词连接符/NEL 后缀→BOM 前缀；U+0001/U+001F 转义→
  DEL U+007F/C1 U+009F 原样保留；base64 URL-safe/双重前缀/纯填充→
  中文占位原样发出；对象尾随逗号→数组尾随逗号/行注释；
  finish_reason stop/length→content_filter+完整、缺失+截断；
  307/308/413/425/451/499/501/507/511/599→301/410/426/520；
  CharConversion/Zip 等→FileLockInterruption/InterruptedByTimeout/
  ClosedChannel/MalformedInput/WriteAborted 等；
  立体几何重复 conclusion 前错后对→前对后错/重复 solution_steps 键；
  驼峰/大写/带空格键→斜杠转义键 `solution\/steps`。
- 地理示例已清理、语文已删：新用例只用数/物/化/生/英夹具，不含地理/语文学科示例。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+2000/U+2001/U+2009 算空白，U+180E（蒙古文元音分隔符）、
  U+2800（盲文空格）、U+061C（阿拉伯字母标记）、U+FEFF（BOM）
  不算空白；本轮多处以此为边界。

## 2. 新增用例（40 个，`PhotoSolveProtocolV942Test.kt`，合计 923 个）

### A. 双 Key 请求构造（7）
- U+2000/U+2001/U+2009 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+180E+U+2800：非空白，两路都拼接 OCR 段
- provider `<BOM>豆包`：端点/默认模型/发图三处回落 DeepSeek
- OCR 含 DEL U+007F/C1 U+009F：两路原样保留（JSON 允许不转义），无 Key 材料
- model 名填成 `TEST-MOCK`：只是普通 model 字段，不触发模拟、无 Authorization
- 豆包中文占位 base64 照发原样，DeepSeek 不含该串
- OCR 含拼接标记语：两路标记恰好出现两次，OCR 原样保留

### B. 截断 / 围栏边界（7）
- 双层围栏（外层裸 ```、内层 ```json）包完整对象可解析
- 带引号花括号前言 `"{x}"` 在完整对象之前：抠出后面的完整对象
- 完整对象后多一个右花括号：抠不出对象、原文单步兜底、不判截断
- solution_steps 数组内尾随逗号：花括号平衡非法，不判截断、原文兜底
- 对象内 `//` 行注释：花括号平衡非法，不判截断、原文兜底
- finish_reason=content_filter 但 content 完整：解析完整；
  缺 finish_reason 且 content 截断：判截断
- 未闭合围栏 + 未闭合 JSON：以反引号开头，不判截断、原文兜底

### C. 解析类型宽容（8）
- 七字段完全逆序：按键取值与顺序无关，七段完整且各段值精确
- question 只有盲文空格不算缺失；steps 中 U+2800/U+180E 保留、U+2009 滤除
- conclusion 含未配对代理 `\ud800` 原样保留，七段完整
- solution_steps 100 条顺序与条数原样保留
- conclusion 含 ZWJ 家庭 emoji 序列 + 阿拉伯语 RTL 文本原样保留
- 键名 `solution\/steps` 解码为 solution/steps 被忽略，只缺完整解答
- steps 中 U+2000/U+2009 元素滤除、U+061C 元素保留
- steps 单字符串内容长得像 JSON：不二次解析，conclusion 只认外层

### D. HTTP 错误组合（6）
- 301/410、426/520 默认分支保留状态码与服务端信息
- 401 body 提到 402 余额/429 限流：仍 Key 无效文案、不透传 body
- 404 DeepSeek body 提到 ep- 接入点：仍通用提示、无火山/ep- 指引
- 503 message 只有盲文空格原样保留；只有 U+2009/U+2000 回落只剩状态码
- 500 body 带 BOM 前缀解析失败回落状态码；两侧普通空格正常解析

### E. IOException 分类（5）
- FileLockInterruption/InterruptedByTimeout：名字带中断/超时但只是
  IOException 直系子类、message 为 null，判未知网络错误不判超时
  （首跑实测后按真实行为锁定，见 §5）
- ClosedChannel/ClosedByInterrupt（message 为 null）：未知网络错误
- MalformedInput/UnmappableCharacter 按网络错误，详情保留
- WriteAborted/NotActive/InvalidObject 按网络错误，详情保留
- `timed<U+2007>out`、`time<U+2060>out` 不含 ASCII 子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+2000/U+2009 trim 后命中 mock，坏图仍优先于哨兵
- 只有 U+2000/U+2009 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 BOM trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有盲文空格 DeepSeek 放行；只有窄空格被门拦，豆包放行

### G. 立体几何七段结构（3）
- 重复 solution_steps 键后值覆盖（前值错误一步、后值正确五步），
  结论精确字符串 `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- 重复 conclusion 键前对后错（后值 ASCII 连字符）：后值胜出、七段完整
  但结论不再精确（锁后值胜出口径，不做减号清洗）
- score_points 对象元素、pitfalls null 元素滤除后 3/2 条，
  七段完整、结论精确字符串不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：首跑 39/40（FileLockInterruption 一条断言与真实行为不符，
  见 §5，按实测修正后）**OK (40 tests)**，0 失败。
- 全量 33 个类合跑：**OK (923 tests)**，0 失败。旧 32 类 883 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `<BOM>豆包` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同（BOM 不在
  `whitespacesAndNewlines` 集合内、trim 不去除，哨兵两侧 BOM 同理）；
  本轮空白字符 U+2000/U+2001/U+2009 属 Foundation `whitespaces` 集合，
  U+180E/U+2800/U+061C 不在集合内，iOS `isBlank`/trim 口径与安卓一致；
  默认分支 switch 顺序 401/402/429/404/default（第 370–374 行）与安卓
  一致，301/410/426/520 落默认分支、纯空白 message 回落状态码
  （第 393 行），盲文空格 message 非空白保留同理；截断判定与抠 JSON
  逻辑同款，finish_reason 不参与判定，双层围栏/引号前言/多余右花括号
  的逐个 "{" 尝试口径相同；逆序字段、斜杠转义键忽略、列表非字符串
  元素过滤同款（第 84–110 行）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **FileLockInterruption/InterruptedByTimeout 不判超时（本轮实测）**：
   两者名字带“中断/超时”，但都是 `IOException` 直系子类（不是
   `InterruptedIOException`）、message 为 null，分类落未知网络错误。
   正常拍照解题链路不会抛这两个类型，无实际影响。
2. **完整 JSON 后多一个右花括号会丢七段结构（本轮锁定）**：抠 JSON
   取到最后一个 "}"，候选不合法且内部无其他 "{" 可救，整段降级为
   原文单步（内容不丢、不判截断）。模型正常输出不会多右花括号；
   如后续要修，可让抠取在失败时逐个缩短右端重试，本轮只记录。
3. **DEL/C1 控制符在请求体原样发出**：U+007F/U+009F 不转义，
   JSON 规范允许，服务端解析无碍；与 U+0001/U+001F 必须转义相对照。
4. **NEL(U+0085) 空白口径双端不一致（v9.39 已记录，本轮复核仍在）**：
   安卓 Kotlin 不把 NEL 算空白，iOS 按空白处理。本轮
   U+2000/U+2001/U+2009/U+180E/U+2800/U+061C/U+FEFF 双端口径一致，
   无新增分歧。
5. **iOS 守卫顺序注释与代码不符（v9.39 已记录）**：注释称 model 回填
   在图片守卫之前，代码实际相反；可观察行为无差异。
6. **豆包无图时 user content 形状双端不同（v9.39 已记录）**：安卓
   退化为纯文字字符串，iOS 始终发数组。
7. **IOException 分类双端机制不同（v9.40 已记录）**：安卓按类型+message
   子串分类，iOS 只认 `URLError.timedOut` 判超时、其余一律网络错误
   （第 347 行）。正常链路超时由 URLSession 抛 timedOut，实际影响小。
8. base64 只判空白不验编码：中文占位串也会原样发出（与既有结论一致）。
   正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
