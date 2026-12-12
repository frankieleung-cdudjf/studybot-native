# StudyBot v9.40 Lane D — 拍照解题模拟 Key 自测（+40 用例）

分支：`v940-photosolve-test`（自 `origin/main` = `c9ea54e` 切出，独立 worktree
`app-native-v940-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-940`、`ep-mock-940`，均为测试夹具，不是任何真实凭据；
  本轮另断言 OCR 注入串被转义、请求体不含 `Authorization`/占位 key 字样
  （Key 只走请求头）。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `c9ea54e`（v9.39，803 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 803，30 个既有测试类。
- 写前通读现有全部测试文件：提取 803 个用例名逐条核对，并重点读协议/服务
  生产代码与 v9.39 文件；新文件 40 个用例名与既有 803 个零重名
  （机器核对 comm 交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（8 项，详见测试文件头注释）：零宽 OCR→provider/Key 零宽；
  SSLException 普通 message→Socket/UTFDataFormat；length+截断→length+完整；
  NaN→Infinity/-Infinity；重复 score_points/pitfalls→重复 analysis/error；
  413/425/499/599→307/501；立体几何重复 pitfalls→pitfalls 单字符串等；
  NEL/NBSP/VT/FF 空白→U+2028/U+2029/U+1680/U+205F 空白。
- 地理示例已清理、语文已删：新用例只用数/物/化/生/英夹具，不含地理/语文学科示例。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+2028/U+2029/U+1680/U+205F/U+2007 算空白，U+200B（零宽）不算空白；
  本轮多处以此为边界。

## 2. 新增用例（40 个，`PhotoSolveProtocolV940Test.kt`，合计 843 个）

### A. 双 Key 请求构造（7）
- U+2028/U+2029 OCR 视为空白不拼接（豆包仍发图）；U+1680/U+205F 同理，
  夹在题干中间原样保留
- provider `豆包<ZWSP>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 内部含换行与空格照发原样（换行转义）；base64 误带
  data:image/png 前缀双前缀原样拼出
- OCR 含 JSON 注入串 `","model":"evil-model`：引号转义、顶层 model 不被改写
- model 名含引号与换行：两路转义，请求体无裸换行

### B. 截断 / 围栏边界（7）
- ```json 围栏 CRLF 换行、```json5 语言标记均可解析
- conclusion 为 Infinity/-Infinity 字面量：对象可抠出、判空结果不判截断
- JSON 内带 /* 注释 */、花括号逆序 `} {`/`}{`：平衡非法，不判截断、原文单步兜底
- 七段对象包在顶层数组 [ {...} ] 里：抠出内层完整解析
- choices 信封 finish_reason=length 但 content 完整：不判截断、七段完整
  （截断判定只看 content，不看 finish_reason）

### C. 解析类型宽容（8）
- 重复 analysis 键后值覆盖；键名 \u0071uestion 转义解码等效 question
- conclusion 为数组/对象降级为空；steps 重复相同元素保留不去重
- question 前后空格原样保留且判完整
- score_points 嵌套数组元素、pitfalls 布尔元素滤除
- subject 空字符串只缺“学科”一段
- conclusion 中 \/ 与 \t 转义解码为 / 与真实制表符

### D. HTTP 错误组合（6）
- 307/501 默认分支保留状态码与服务端信息
- 500 重复 error 键后值覆盖；message 含换行制表符原样保留
- 500 只有 error.code/type 无 message：回落只剩状态码、不展示 code
- 404 + provider `豆包<ZWSP>` 走通用提示、无 ep- 提示
- 401 豆包 body 提到 ep-/余额：仍 Key 无效文案、不透传 body

### E. IOException 分类（5）
- PortUnreachableException / MalformedURLException 按网络错误
- HttpRetryException / UnknownServiceException 按网络错误
- `no timeout occurred` 含 timeout 子串按现契约判超时（锁定子串匹配行为）
- 全角 `ｔｉｍｅｏｕｔ` 不判超时
- SocketException / UTFDataFormatException 普通 message 按网络错误

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵中间插零宽空格非哨兵：DeepSeek 空 OCR 被 OCR 门拦、豆包普通放行
- NBSP+Ogham 空格 Key trim 后为空：未配置 Key 优先于坏图
- model 两侧 U+2028/U+2029 trim 后 ep 原样放行；只有该字符回填默认
- 小写 test-mock 非哨兵：豆包空 OCR 普通放行、DeepSeek 被 OCR 门拦

### G. 立体几何七段结构（3）
- pitfalls 单字符串合写：收为 1 条仍判完整，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- solution_steps 五步夹空白元素（空格/制表符/U+2028）：滤除后仍五步，
  结论精确字符串不受影响
- 未知额外键（confidence/meta/tags）忽略，七段完整、结论精确字符串不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：**OK (40 tests)**，0 失败（首跑即全过）。
- 全量 31 个类合跑：**OK (843 tests)**，0 失败。旧 30 类 803 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。
  （任务书写的“维持 33 passed”与仓库现状不符：脚本自 v927 起为 38 项，
  v9.39 报告亦为 38；本轮实跑 38/0，如实记录，未改脚本。）

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/213/290 行），本轮
  `豆包<ZWSP>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同（零宽空格不在
  `whitespacesAndNewlines` 集合内、trim 不去除，哨兵中间零宽同样不命中）；
  本轮空白字符 U+2028/U+2029（newlines 集合）与 U+1680/U+205F
  （whitespaces 集合）在 iOS `isBlank`/trim 下同为空白，与安卓口径一致
  （与 v9.39 记录的 NEL 分歧不同，这组字符双端对齐）；默认分支
  switch 顺序 401/402/429/404/default（第 370–374 行）与安卓一致，
  307/501 落默认分支、重复 error 键由 JSONSerialization 后值覆盖；
  豆包发图 `!b64.isBlank`（第 303 行），base64 内部换行/双前缀同样原样拼；
  截断判定与抠 JSON 逻辑同款（第 408–436 行），finish_reason 不参与判定；
  未知额外键与重复键处理同款（JSONSerialization + 只取已知键）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **NEL(U+0085) 空白口径双端不一致（v9.39 已记录，本轮复核仍在）**：
   安卓 Kotlin 不把 NEL 算空白，iOS `whitespacesAndNewlines` 的 newlines
   集合含 U+0085 按空白处理。本轮 U+2028/U+2029/U+1680/U+205F/U+200B
   双端口径一致，无新增分歧。
2. **iOS 守卫顺序注释与代码不符（v9.39 已记录）**：第 198–202 行注释称
   model 回填在图片守卫之前，代码实际是图片尺寸守卫（第 196 行）在
   modelId 回填（第 201 行）之前；可观察行为无差异。
3. **豆包无图时 user content 形状双端不同（v9.39 已记录）**：安卓退化为
   纯文字字符串，iOS 始终发数组 `[{type:"text",...}]`（第 302–331 行）。
4. **Infinity/-Infinity 字面量**：安卓抠得出对象、判空结果报错（本轮锁定）；
   iOS JSONSerialization 对 Infinity/NaN 字面量的处理未静态确认，
   可能走原文单步兜底，属未验证项，不下结论。
5. **IOException 分类双端机制不同**：安卓按 message 子串
   （timeout/timed out）分类，`no timeout occurred` 也判超时（本轮锁定）；
   iOS 只认 `URLError.timedOut` 判超时、其余一律网络错误
   （第 347–351 行），无子串误判，但 message 含 timeout 的非 URLError
   超时在 iOS 会报网络错误。正常链路超时由 URLSession 抛 timedOut，
   实际影响小。
6. base64 只判空白不验编码：内部换行、双 data: 前缀都会原样发出
   （与既有结论一致）。正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
