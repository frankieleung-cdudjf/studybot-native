# StudyBot v9.41 Lane D — 拍照解题模拟 Key 自测（+40 用例）

分支：`v941-photosolve-test`（自 `origin/main` = `c211a89` 切出，独立 worktree
`app-native-v941-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-941`、`ep-mock-941`，均为测试夹具，不是任何真实凭据；
  本轮另断言 OCR 控制字符被转义、请求体不含 `Authorization`/占位 key 字样
  （Key 只走请求头）。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `c211a89`（v9.40，843 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 843，31 个既有测试类。
- 写前通读现有全部测试文件：提取 843 个用例名逐条核对，并重点读协议/服务
  生产代码与 v9.40 文件；新文件 40 个用例名与既有 843 个零重名
  （机器核对 comm 交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：stop+完整→stop+截断；
  立体几何 score_points 单字符串→重复元素保留；307/501→308/511；
  provider 零宽后缀→词连接符 U+2060 后缀；NBSP+Ogham Key→U+2007/U+202F Key；
  SSL/Socket/UTFDataFormat→CharConversion/Zip/StreamCorrupted/SyncFailed/
  InvalidClass/NotSerializable；重复 error 键→error 内重复 message 键；
  立体几何 pitfalls 单字符串→pitfalls 空白元素过滤/重复 conclusion 键；
  U+2028/U+2029、U+1680/U+205F 空白→U+2007/U+202F、U+2002/U+2003/U+200A 空白；
  base64 +/=→URL-safe -_ 无填充。
- 地理示例已清理、语文已删：新用例只用数/物/化/英夹具，不含地理/语文学科示例。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+2000–U+200A、U+202F 算空白，U+FEFF（BOM）、U+00AD（软连字符）、
  U+2060（词连接符）不算空白；本轮多处以此为边界。

## 2. 新增用例（40 个，`PhotoSolveProtocolV941Test.kt`，合计 883 个）

### A. 双 Key 请求构造（7）
- U+2007/U+202F OCR 视为空白不拼接（豆包仍发图）；U+2002/U+2003/U+200A 同理，
  夹在题干中间原样保留
- provider `豆包<U+2060>`：端点/默认模型/发图三处回落 DeepSeek
- OCR 含控制字符 U+0001/U+001F：两路转义为 `\u0001`/`\u001f`，无裸控制字符
- model 名含制表符与反斜杠：两路转义，请求体无裸制表符
- 豆包 URL-safe base64（含 `-_`、无填充）照发原样
- OCR 只有软连字符 U+00AD+词连接符 U+2060：非空白，两路都拼接 OCR 段

### B. 截断 / 围栏边界（7）
- ```json 围栏缩进 3 空格、语言标记后带制表符可解析
- 空对象 `{}` 在完整七段对象之前：抠出后面的完整对象
- 分号分隔字段：花括号平衡非法，不判截断、原文单步兜底
- Python 式 True/None 字面量：kotlinx 可抠出对象、非字符串段降级为空，
  判空结果不判截断（首跑实测后按真实行为锁定，见 §5）
- choices 信封 finish_reason=stop 但 content 截断：判截断
  （截断判定只看 content，不看 finish_reason）
- 字符串值里 `\u007b`/`\u007d` 转义花括号解码保留，七段完整
- `{` 后未闭合块注释：左花括号多于右，判截断

### C. 解析类型宽容（8）
- 键名 `solution\u005fsteps` 转义下划线解码等效 solution_steps
- steps 中 U+2007/U+202F 元素滤除、软连字符元素保留
- 三个列表字段同时单字符串：各收 1 条仍判完整
- 驼峰键与蛇形键同现：驼峰忽略、蛇形胜出
- conclusion 为字符串 "null"/"true"/"123" 原样保留不降级
- score_points 对象元素、pitfalls null 元素滤除
- conclusion `\b`/`\f`、analysis `\r` 转义解码为真实控制字符
- subject 中间夹零宽空格原样保留且判完整

### D. HTTP 错误组合（6）
- 308/511 默认分支保留状态码与服务端信息
- 402 豆包 body 提到 ep-/404：仍余额不足文案、不透传 body
- 429 body 提到 ep-/404：仍限流文案、不透传 body
- 404 豆包 body 提到余额/429：仍 ep- 提示、不透传 body
- 500 error 内重复 message 键后值覆盖
- 503 message 只有 U+2007/U+202F：回落只剩状态码

### E. IOException 分类（5）
- CharConversionException / ZipException 按网络错误
- StreamCorruptedException / SyncFailedException 按网络错误
- InvalidClassException / NotSerializableException 按网络错误
- `time<ZWSP>out`、`timed<U+2028>out` 不含 ASCII 子串，不判超时
- InterruptedIOException 自定义子类 + 连接重置 message：类型优先判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+2007/U+202F trim 后命中 mock，坏图仍优先于哨兵
- 只有 U+2007/U+202F 的 Key trim 后为空：未配置 Key 优先于坏图
- model 两侧 U+2002/U+200A trim 后 ep 原样放行；只有该字符回填默认
- provider `豆包<U+2060>` 非豆包：空 OCR 被 OCR 门拦、默认模型回落；
  精确豆包空 OCR 放行

### G. 立体几何七段结构（3）
- 重复 conclusion 键后值覆盖（前值 ASCII 连字符、后值精确），结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- pitfalls 空白元素（空格/U+2007/制表符）滤除后仍两条，结论精确字符串不变
- score_points 重复元素保留不去重（共 4 条），七段完整、结论精确字符串不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：首跑 39/40（True/None 一条断言与真实行为不符，见 §5，
  按实测修正后）**OK (40 tests)**，0 失败。
- 全量 32 个类合跑：**OK (883 tests)**，0 失败。旧 31 类 843 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。
  （任务书写的“维持 33/0”与仓库现状不符：脚本自 v927 起为 38 项，
  v9.39/v9.40 报告亦为 38；本轮实跑 38/0，如实记录，未改脚本。）

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+2060>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同（词连接符不在
  `whitespacesAndNewlines` 集合内、trim 不去除）；本轮空白字符
  U+2002/U+2003/U+2007/U+200A/U+202F 属 Foundation `whitespaces` 集合，
  U+00AD/U+2060 不在集合内，iOS `isBlank`/trim 口径与安卓一致
  （与 v9.39 记录的 NEL 分歧不同，这组字符双端对齐）；默认分支
  switch 顺序 401/402/429/404/default（第 370–374 行）与安卓一致，
  308/511 落默认分支、重复 message 键由 JSONSerialization 后值覆盖、
  纯空白 message 回落状态码（第 393 行）；豆包发图 `!b64.isBlank`
  （第 303 行），URL-safe base64 同样原样拼；截断判定与抠 JSON 逻辑
  同款（第 408–436 行），finish_reason 不参与判定，空对象在前时逐个
  "{" 尝试同样抠出后面的完整对象；驼峰键忽略、列表单字符串/空白元素
  过滤同款（第 84–110 行）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **True/None 字面量安卓可抠出（本轮实测新发现）**：kotlinx 解析器把
   `{"conclusion":True,"subject":None}` 当对象抠出，非字符串段降级为空、
   判空结果报错（与 NaN/Infinity 同类）；iOS JSONSerialization 对
   True/None 的处理未静态确认，按严格 JSON 应拒绝并走原文单步兜底，
   属未验证项，不下结论。正常模型输出不会产生此类字面量。
2. **NEL(U+0085) 空白口径双端不一致（v9.39 已记录，本轮复核仍在）**：
   安卓 Kotlin 不把 NEL 算空白，iOS `whitespacesAndNewlines` 的 newlines
   集合含 U+0085 按空白处理。本轮 U+2002/U+2003/U+2007/U+200A/U+202F/
   U+00AD/U+2060 双端口径一致，无新增分歧。
3. **iOS 守卫顺序注释与代码不符（v9.39 已记录）**：注释称 model 回填在
   图片守卫之前，代码实际是图片尺寸守卫（第 196 行）在 modelId 回填
   （第 201 行）之前；可观察行为无差异。
4. **豆包无图时 user content 形状双端不同（v9.39 已记录）**：安卓退化为
   纯文字字符串，iOS 始终发数组 `[{type:"text",...}]`（第 302–331 行）。
5. **IOException 分类双端机制不同（v9.40 已记录）**：安卓按类型+message
   子串分类，iOS 只认 `URLError.timedOut` 判超时、其余一律网络错误
   （第 347–351 行）。正常链路超时由 URLSession 抛 timedOut，实际影响小。
6. base64 只判空白不验编码：URL-safe 字母表、无填充都会原样发出
   （与既有结论一致）。正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
