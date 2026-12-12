# StudyBot v9.44 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v944-photosolve-test`（自 `origin/main` = `3b2eedf` 切出，独立 worktree
`app-native-v944-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-944`、`ep-mock-944`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `3b2eedf`（v9.43，963 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 963，34 个既有测试类。
- 写前通读现有全部测试文件：提取 963 个用例名逐条核对，并重点读协议/服务
  生产代码与 v9.39–v9.43 文件；新文件 40 个用例名与既有 963 个零重名
  （机器核对 comm 交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：空格类 OCR 空白→
  U+001C/U+001D/U+001E 分隔符空白 + U+115F/U+1160 非空白对照；
  provider BOM/零宽/词连接符/NEL/韩文填充符后缀→高棉固有元音符
  U+17B4/U+17B5 后缀；base64 中文占位/URL-safe/引号反斜杠→纯
  U+001C 退化/U+FFFC 与标签空格 U+E0020 照发；双层围栏/双层数组/
  前后多右花括号→围栏标签带 U+001C/对象前单个左方括号；choices
  非数组/message 字符串/content 布尔数字→content 数组分片/重复
  message 键/首个 choice 为 null 或字符串；301/302/304/405/409/
  415/431/444/505 等→406/407/408/411/412/414/416/417；message
  为对象/顶层字符串数字 body→error 为数组/数字回落；
  OptionalDataException→IIO/Remote/Marshal/Unmarshal（见下）；
  立体几何重复 steps/conclusion/subject/analysis/score/pitfalls 键
  →重复 question 键/结论 \u2212 转义解码；盲文/窄空格/U+2004/
  U+2008 与 U+3164 守卫→U+001C/U+001D/U+001E 与 U+115F 守卫组合。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+001C/U+001D/U+001E/U+001F 算空白且 trim 去除，U+115F/U+1160、
  U+17B4/U+17B5、U+FFFC、U+FFF9/U+FFFB、U+034F、U+2061、
  U+206A/U+206F、U+2024、U+FF65 与标签空格 U+E0020 不算空白；
  本轮多处以此为边界。
- 探针修正：原候选 OptionalDataException 经编译证实构造器为
  package-private，根本构造不出来、进不了 classifyIOException，
  已换成 IIOException/RemoteException 与 Marshal/Unmarshal 顶上
  （见 §5）。

## 2. 新增用例（40 个，`PhotoSolveProtocolV944Test.kt`，合计 1003 个）

### A. 双 Key 请求构造（7）
- U+001C/U+001D/U+001E OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+115F+U+1160：非空白，两路都拼接 OCR 段
- provider `豆包<U+17B4>`/`豆包<U+17B5>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+001C/U+001D 退化纯文字；纯 U+FFFC 照发原样
- model 含已弃用格式符 U+206A/U+206F 原样发出，两路无 Authorization/Bearer
- OCR 含 U+2024/U+FF65 两路原样保留
- 豆包 base64 尾带标签空格 U+E0020（代理对）原样发出，DeepSeek 不含该串

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+001C>` 包完整对象可解析
- 完整对象前只有一个左方括号：仍抠出完整对象，解析完整
- 箭头分隔键值花括号平衡非法：不判截断、原文兜底
- 字符串内以未写完的 `\u12` 转义结尾：判截断、原文兜底
- content 为图文数组分片：提取返回 null，不拼分片文本
- 信封重复 message 键后值胜出，提取完整七段
- 首个 choice 为 null / 字符串：提取返回 null 不闪退

### C. 解析类型宽容（8）
- steps 中 U+001C/U+001D 元素滤除、U+115F 元素保留
- question 只有 U+115F 不算缺失；subject 只有 U+001E 只缺学科
- conclusion 含 U+034F/U+2061 原样保留，七段完整
- score 中 U+FFFC 保留/U+001E 滤除，pitfalls 中 U+FFF9 保留/U+001C 滤除
- `\u0061nalysis` / `\u0070itfalls` 转义键解码后被认领
- conclusion 中 `\u2212\u221a` 转义解码为减号 U+2212 与根号，精确无 ASCII `-√`
- 1000 条 steps 条数与首尾顺序保留，七段完整
- 未知字段键名为标签空格 U+E0020：整体忽略，七段完整

### D. HTTP 错误组合（6）
- 406/407、408/411、412/414、416/417 默认分支保留状态码与服务端信息
  （408 不套用本地“请求超时”文案）
- 503 message 只有 U+115F 原样保留；只有 U+001E 回落只剩状态码
- 503 error 为数组/数字：回落状态码、内容不透传

### E. IOException 分类（5）
- NotDirectory/FileSystemLoop 普通 message 按网络错误，详情保留虚构路径
- AtomicMoveNotSupported（`源 -> 目标: 原因`）/UnsupportedEncoding 按网络错误
- IIO/Remote 普通 message 按网络错误，详情保留
- Marshal/Unmarshal 普通 message 按网络错误，详情保留
- `timed<U+001E>out` 与 `time<U+115F>out` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+001C/U+001E trim 后命中 mock（model 同类分隔符一并 trim），
  坏图仍优先于哨兵
- 只有 U+001D/U+001E 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+115F trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+115F DeepSeek 放行；只有 U+001D 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 重复 question 键后值覆盖（前错后对），结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含 U+001C/U+001D 空白元素滤除后 5 步/2 条，结论精确不变
- conclusion 减号根号写成 `\u2212\u221a` 转义，解码后结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。注：沙箱 `/tmp`
已满（512M tmpfs 100%），本轮编译输出改放 `~/workspace/.v944-scratch`。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过）。
- 全量 35 个类合跑：**OK (1003 tests)**，0 失败。旧 34 类 963 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+17B4/U+17B5>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮非空白字符 U+115F/U+1160/U+17B4/U+17B5/U+FFFC/U+FFF9/
  U+034F/U+2061/U+206A/U+206F/U+2024/U+FF65/U+E0020 均不在
  Foundation `whitespacesAndNewlines` 集合内，iOS `isBlank`/trim
  口径与安卓一致；content 为数组分片时 `as? String` 失败（第 361
  行）、首个 choice 为 null/字符串时 `[[String: Any]]` 转换失败
  （第 359 行），与安卓返回 null 同为拒绝；默认分支 switch 顺序
  401/402/429/404/default（第 368–374 行）与安卓一致，406/407/
  408/411/412/414/416/417 落默认分支，error 为数组/数字时
  `as? [String: Any]` 失败回落状态码同理；截断判定与抠 JSON 逻辑
  同款，对象前单个左方括号的逐个 "{" 尝试口径相同；重复键后值
  胜出为 JSONSerialization 通行口径。
- 分歧项（只记录，未改生产代码）：**U+001C–U+001F 分隔符空白口径
  双端不一致**——安卓 Kotlin 算空白（trim 去除、isBlank 为真），
  iOS Foundation `whitespacesAndNewlines` 不含此四符。故 iOS 上
  只有分隔符的 OCR 不会被 OCR 门拦、只有分隔符的 Key 不算未配置、
  哨兵两侧带分隔符不命中 mock、steps 分隔符元素不滤除、subject
  分隔符不算缺失、503 分隔符 message 原样保留，与本轮 JVM 断言
  相反（与 v9.39 记录的 NEL 分歧方向相反）。正常链路 Key/OCR/
  模型输出不会只有此类控制符，实际影响小。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **OptionalDataException 构造器 package-private（本轮探针实测）**：
   外部代码根本构造不出来，正常拍照解题链路亦不会以此分类，
   无实际影响；已在测试注释中锁定此事实。
2. **U+001C–U+001F 空白口径双端不一致（本轮新记录，见 §4）**：
   安卓算空白、iOS 不算。正常链路不会出现纯分隔符输入，实际影响小。
3. **408 不套用本地超时文案（本轮锁定）**：服务端 408 走默认分支
   “HTTP 408：…”，与 IOException 超时分类的“请求超时（60 秒无
   响应）”是两条独立路径，用户仍能看到状态码与服务端信息。
4. **content 数组分片不被提取（本轮锁定）**：若某兼容接口改用
   OpenAI 视觉式数组 content 返回，双端都会报返回格式异常而非
   拼文本；现行 DeepSeek/豆包 chat 接口均返回字符串 content。
5. **NEL(U+0085) 空白口径双端不一致（v9.39 已记录，本轮复核仍在）**：
   安卓 Kotlin 不把 NEL 算空白，iOS 按空白处理。
6. **iOS 守卫顺序注释与代码不符（v9.39 已记录）**：注释称 model 回填
   在图片守卫之前，代码实际相反；可观察行为无差异。
7. **豆包无图时 user content 形状双端不同（v9.39 已记录）**：安卓
   退化为纯文字字符串，iOS 始终发数组。
8. **IOException 分类双端机制不同（v9.40 已记录）**：安卓按类型+message
   子串分类，iOS 只认 `URLError.timedOut` 判超时、其余一律网络错误。
9. base64 只判空白不验编码：对象替换符/标签空格串也会原样发出
   （与既有结论一致）。正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
