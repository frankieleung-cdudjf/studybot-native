# StudyBot v9.39 Lane D — 拍照解题模拟 Key 自测（+40 用例）

分支：`v939-photosolve-test`（自 `origin/main` = `47a8e76` 切出，独立 worktree
`app-native-v939-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-939`、`ep-mock-939`，均为测试夹具，不是任何真实凭据；
  本轮另断言请求体不含 `Authorization`/`Bearer`/占位 key 字样（Key 只走请求头）。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `47a8e76`（v9.38，763 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 763，29 个既有测试类。
- 写前通读现有全部测试文件：提取 763 个用例名逐条核对，并重点读协议/服务
  生产代码与 v9.38 文件；新文件 40 个用例名与既有 763 个零重名
  （机器核对 comm 交集只有本地 helper 名 simulateManualStart/expectError/
  dihedralJson），输入与断言组合均未出现过。
- 候选去重替换清单（8 项，详见测试文件头注释）：408 默认分支→413/425+499/599；
  timed-out 连字符→timed<NEL/NBSP>out；重复 solution_steps→重复
  score_points/pitfalls；BOM 截断→四反引号/未闭合围栏；deadline exceeded→
  request cancelled；重复 conclusion→立体几何重复 pitfalls；SSL 含 timed out→
  SSLHandshake 普通 message；OCR emoji→conclusion 代理对 emoji。
- 地理示例已清理、语文已删：新用例只用数/物/化夹具，不含地理/语文学科示例。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  NBSP(U+00A0)/VT(U+000B)/FF(U+000C) 算空白，NEL(U+0085) 不算空白；
  本轮多处以此为边界。

## 2. 新增用例（40 个，`PhotoSolveProtocolV939Test.kt`，合计 803 个）

### A. 双 Key 请求构造（7）
- NEL OCR 照常拼接、NBSP OCR 视为空白不拼接（豆包 NBSP OCR + 图仍发图）
- VT/FF OCR 视为空白：两路不拼接，豆包仍发图、DeepSeek 纯文字
- provider `豆包<NEL>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 内部含 NEL 非空白照发原样；VT/FF-only base64 退化纯文字
- OCR 含 NUL：两路请求体转义为 `\u0000`，且无 Authorization/Bearer/占位 key
- 豆包 `ep-mock-939` + 空 OCR + null 图片：退化纯文字、model 透传、方舟端点

### B. 截断 / 围栏边界（7）
- 四反引号 ````json 围栏、` ``` json ` 语言标记前空格 + 尾随说明均可解析
- 围栏未闭合但 JSON 对象完整：不判截断、七段完整
- 单引号伪 JSON、无引号键 JSON：花括号平衡非法，不判截断、原文单步兜底
- conclusion 为 NaN 字面量：对象可抠出、非字符串段降级，判空结果不判截断
- choices 信封 finish_reason=length + content 未闭合：提取逐字保留、判截断

### C. 解析类型宽容（8）
- 重复 score_points / pitfalls 键后值覆盖
- NEL-only question 原样保留且仍判完整；steps 中 NEL-only 元素保留、
  空格/NBSP-only 元素滤除
- score_points 含制表符换行单字符串收为 1 点不拆分
- 七段包在未知键 result 里：判空结果、缺失七段固定顺序全列
- 键名带前后空格（` question`/`conclusion `）忽略
- conclusion 代理对 emoji（U+1F600）逐字保留且判完整

### D. HTTP 错误组合（6）
- 413/425、499/599 默认分支保留状态码与服务端信息（599 message 含
  timeout 字样也不翻成超时文案）
- 402 body 提到 ep-、429 body 提到 Retry-After：定性文案不变、不带偏
- 404 + provider `豆包<NEL>` 走通用提示、无 ep- 提示
- 500 message 只有 NEL 原样保留进详情；只有 NBSP 回落只剩状态码
- -1 / 999 误传入 mapHttpError 落默认分支（锁定现行为）

### E. IOException 分类（5）
- BindException / NoRouteToHostException 按网络错误、详情保留
- ProtocolException / SSLHandshakeException 普通 message 按网络错误
- `timed<NEL>out` / `timed<NBSP>out` 不判超时
- 本体 message 为普通网络错误、cause 含 timeout：按网络错误（只看本体）
- request cancelled / call was canceled 按网络错误、不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- NEL-only Key trim 不去除、非哨兵：DeepSeek 空 OCR 被 OCR 门拦、豆包放行
- 哨兵两侧 NBSP/VT/FF trim 后精确命中 mock，model 回填在哨兵之前
- NEL-only model 不回填默认值原样放行；NBSP/VT model 回填 deepseek-chat
- provider `豆包<NEL>`：坏图先于 OCR 门、空 OCR 被拦、有 OCR ep 模型放行

### G. 立体几何七段结构（3）
- choices 信封带 reasoning_content 额外字段：只取 content，七段完整，
  结论精确字符串 `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- 重复 pitfalls 键后值覆盖，七段完整、结论精确字符串不受影响
- solution_steps 单字符串合写五步：收为 1 步仍判完整，结论精确字符串不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：**OK (40 tests)**，0 失败（首跑即全过）。
- 全量 30 个类合跑：**OK (803 tests)**，0 失败。旧 29 类 763 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/213/290 行），本轮
  `豆包<NEL>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；默认分支
  switch 顺序 401/402/429/404/default（第 370–374 行）与安卓一致，
  402 固定 `quotaExceeded(status: 402)`；豆包发图 `!b64.isBlank`
  （第 303 行）；截断判定与抠 JSON 逻辑同款（第 408–436 行）；
  reasoning_content 等额外字段不影响 content 提取（第 361–366 行）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **NEL(U+0085) 空白口径双端不一致（本轮新记录）**：安卓 Kotlin
   `isWhitespace/isBlank/trim` 不把 NEL 算空白（探针实测），iOS
   `String.isBlank`/trim 用 `CharacterSet.whitespacesAndNewlines`，
   其 newlines 集合含 U+0085，按空白处理。影响面：NEL-only OCR
   （安卓拼接且过 OCR 门，iOS 不拼接且 DeepSeek 被 OCR 门拦）、
   NEL-only Key（安卓按普通 Key 走，iOS trim 后为空报未配置）、
   NEL-only model（安卓原样保留，iOS 回填默认）、NEL-only
   question/step 元素完整性、500 message 只有 NEL 时详情保留与否。
   正常 OCR/Key/model 不会产生 NEL，实际影响小；如需统一口径
   （如 iOS 改自定义空白集合或安卓显式处理 NEL），请协调人定夺。
   NBSP/VT/FF 双端同为空白，无此问题。
2. **iOS 守卫顺序注释与代码不符**：第 198–202 行注释称顺序为
   key trim → 空 Key → model 回填 → 图片守卫 → 哨兵，但代码实际是
   图片尺寸守卫（第 196 行）在 modelId 回填（第 201 行）之前；
   安卓是 model 回填在读图之前。model 回填是纯函数不抛错，
   可观察行为无差异，仅注释与代码顺序不一致。
3. **豆包无图时 user content 形状双端不同**：安卓退化为纯文字
   字符串（`content` 为 String），iOS 始终发数组
   `[{type:"text",...}]`（第 302–331 行，isDoubao 分支不看有无图）。
   方舟接口是否两种形状都接受未联网验证；正常链路豆包有图，
   无图只在 jpeg 编码失败等边缘情况出现。
4. NaN 字面量 conclusion：安卓抠得出对象、判空结果报错，不走原文
   兜底（本轮已锁定）；iOS JSONSerialization 对 NaN 的处理未静态
   确认，可能走原文单步兜底，属未验证项，不下结论。
5. base64 只判空白不验编码：内部含 NEL 的 base64 也会拼进
   image_url 发出（与既有 `====`/单字符结论一致）。正常链路
   base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
