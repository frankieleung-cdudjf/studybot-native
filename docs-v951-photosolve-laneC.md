# StudyBot v9.51 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v951-photosolve-test`（自 `origin/main` = `ca5a9ec` 切出，独立克隆
`~/workspace/.v951-scratch/repo`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-951`、`ep-mock-951`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `ca5a9ec`（小红书试点已合入，
  1243 个 JVM 用例），与任务给定基线一致；grep `@Test` 计数 1243，
  41 个既有测试类。
- 写前机器提取现有全部测试文件 1243 个用例名逐条核对，并机器扫描
  既有全部 `\uXXXX` 码点、`mapHttpError` 状态码与异常类名，重点读
  协议生产代码与 v9.50 文件；新文件 40 个用例名与既有零重名
  （机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（13 项，详见测试文件头注释）：空白槽 U+000B
  单字符/非空白槽 U+FE0C→空白槽 U+1680 单字符（空白单字符集已
  穷尽，U+1680 此前仅在 V940 与 U+205F 组合出现）+ 非空白槽
  U+FE14；OCR U+FE0C/U+FE0D→U+FE14/U+FE15；provider
  U+060A/U+060B 后缀→U+0610/U+0611 后缀；base64 U+000B 退化/
  U+FE0C 与 U+0894 照发→U+1680 退化/U+FE14 与 U+0897 照发；
  model U+FE10/U+FE11、OCR U+060E/U+060F→model
  U+FE16/U+FE17、OCR U+0612/U+0613；围栏标签 U+FE0C/对象前七
  右方括号/choices 布尔与元素数字、content 只有 U+000B/U+FE0C
  →围栏标签 U+FE14/对象前八右方括号/message 为数字与 content
  为布尔 false、content 只有 U+1680 返回 null 且两侧 U+1680
  包裹原样提取、content 只有 U+FE14（候选 choices 元素为字符串、
  content 为布尔 true 经机器扫描证实既有已用，已顶替）；全角低线
  U+FF3F 分隔/未写完的 fals 关键字截断→全角右方括号 U+FF3D
  分隔/未写完的 nul 关键字截断；439–538 等默认分支→
  450/452/453/454/455/456/457/458（451 既有已用跳过）；body
  字符串包裹回落/前导 CRLF 解析、503 U+FE0C 保留/U+000B 回落
  →body 前导 U+1680 回落/尾带制表符解析、U+FE14 保留/U+1680
  回落；V950 异常类与 U+FE0C 包裹/插入 timeout、格鲁吉亚
  oni/eni 同形字分类→JMXServerErrorException 普通 message 与
  直接 InterruptedIOException 普通 message 仍按类型判超时、
  JMXServerErrorException 空 message 与只有 U+FE14 的 message、
  U+FE14 前后缀包裹 timeout 仍判超时、time<U+FE14>out/
  timed<U+FE15>out、格鲁吉亚同形字 t<U+10D8>meout/
  timeo<U+10E3>t（候选 SyncFailedException/SSLProtocolException
  经机器扫描证实既有已用、候选 ActivationException 在 JDK 21
  已不可用，均被 JMXServerErrorException 顶替）；立体几何未知
  U+FE0C 键/U+000B 空白元素/U+FE0C 步骤元素→未知 U+FE14 键/
  U+1680 空白元素/U+FE14 步骤元素；U+000B/U+FE0C 守卫→
  U+1680/U+FE14 守卫；450 条 pitfalls→475 条 pitfalls。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+1680 算空白且 trim 去除，U+FE14–U+FE19、U+0610–U+0616、
  U+0897–U+0899、U+FF3D、U+10D8/U+10E3 不算空白；本轮多处以
  此为边界。探针同时证实 JMXServerErrorException 为 IOException
  且非 InterruptedIOException、空 message 构造 message 为 null。

## 2. 新增用例（40 个，`PhotoSolveProtocolV951Test.kt`，合计 1283 个）

### A. 双 Key 请求构造（7）
- Ogham 空格 U+1680 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+FE14+U+FE15：非空白，两路都拼接 OCR 段
- provider `豆包<U+0610>`/`豆包<U+0611>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+1680 退化纯文字；纯 U+FE14 照发原样
- model 含竖排形式符 U+FE16/U+FE17 原样发出，两路无 Authorization/Bearer
- OCR 含 U+0612/U+0613 两路原样保留
- 豆包 base64 尾带阿拉伯标记 U+0897 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+FE14>` 包完整对象可解析
- 完整对象前八个右方括号：仍抠出完整对象，解析完整
- 全角右方括号 U+FF3D 分隔键值花括号平衡非法：不判截断、原文兜底
- 值以未写完的关键字 `nul` 结尾：判截断、原文兜底
- message 为数字 / content 为布尔 false：提取返回 null 不闪退
- content 只有 U+1680 返回 null；两侧 U+1680 包裹完整对象原样提取、解析完整
- content 只有 U+FE14：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中 U+1680 元素滤除、U+FE14 元素保留
- question 只有 U+FE15 不算缺失；subject 只有 U+1680 只缺学科
- conclusion 含 U+0614/U+0615 原样保留，七段完整
- score 中 U+0898 保留/U+1680 滤除，pitfalls 中 U+0899 保留/U+1680 滤除
- 475 条 pitfalls 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+FE14：整体忽略，七段完整
- conclusion 含阿拉伯符号 U+0616 原样保留，七段完整
- analysis 含竖排形式符 U+FE18/U+FE19 原样保留，七段完整

### D. HTTP 错误组合（6）
- 450/452、453/454、455/456、457/458 默认分支保留状态码与服务端信息
- 503 message 只有 U+FE14 原样保留；只有 U+1680 回落只剩状态码
- 503 body 前导 U+1680 回落状态码、信息不透传；尾带制表符照常解析保留信息

### E. IOException 分类（5）
- JMXServerErrorException 普通 message 按网络错误，详情保留；直接
  InterruptedIOException 普通 message 仍按类型判超时
- JMXServerErrorException 空 message 回落未知网络错误；只有 U+FE14 的 message 详情保留
- U+FE14 前缀/后缀包裹 `timeout` 仍含子串，判超时
- `time<U+FE14>out` 与 `timed<U+FE15>out` 不含英文子串，不判超时
- 格鲁吉亚同形字 `t<U+10D8>meout`/`timeo<U+10E3>t` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+1680 trim 后命中 mock（model 同类空格一并 trim），
  坏图仍优先于哨兵
- 只有两个 U+1680 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+FE14 trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+FE14 DeepSeek 放行；只有 U+1680 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+FE14 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含 U+1680 空白元素滤除后 5 步/2 条，结论精确不变
- steps 含只有 U+FE14 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。编译输出放
`~/workspace/.v951-scratch`。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过）。
- 全量 42 个类合跑：**OK (1283 tests)**，0 失败。旧 41 类 1243 个无回归
  （仅既有 SkeletonNotFoundException 已弃用警告，本轮无新增警告）。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+0610/U+0611>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+1680 在 Foundation `whitespacesAndNewlines`
  集合内、非空白字符 U+FE14–U+FE19、U+0610–U+0616、
  U+0897–U+0899、U+FF3D、U+10D8/U+10E3 均不在集合内，iOS
  `isBlank`/trim 口径与安卓一致（content 只有 U+1680 时第 362 行
  trim 后为空、拒绝，同安卓返回 null；content 两侧 U+1680 包裹时
  原样返回 content、解析侧 trim，同安卓；哨兵两侧 U+1680 时
  第 190 行 trim 后命中 mock，同安卓）；message 为数字时
  `as? [String: Any]` 转换失败（第 361 行）、content 为布尔时
  `as? String` 失败（第 361 行），与安卓返回 null 同为拒绝；
  默认分支 switch 顺序 401/402/429/404/default（第 370–374 行）
  与安卓一致，450/452/453/454/455/456/457/458 落默认分支，
  body 前导 U+1680 时 `JSONSerialization` 解析失败回落状态码、
  尾带制表符照常解析，同安卓；503 U+FE14 message 原样保留、
  U+1680 回落（第 393 行）同理；截断判定与抠 JSON 逻辑同款
  （第 429–436 行），对象前八右方括号的逐个 "{" 尝试、全角右
  方括号平衡兜底、未写完 nul 截断的口径相同。
- 分歧项（只记录，未改生产代码）：**本轮无新增双端分歧**。
  既有分歧复核仍在：U+001C–U+001F 空白口径双端不一致（安卓算
  空白、iOS 不算，v9.44/v9.45 已记录）；NEL(U+0085) 空白口径
  双端不一致（v9.39 已记录）；iOS 守卫顺序注释与代码不符
  （v9.39 已记录）；豆包无图时 user content 形状双端不同
  （v9.39 已记录）；IOException 分类双端机制不同（安卓按类型+
  message 子串、iOS 只认 `URLError.timedOut` 第 347 行，
  v9.40 已记录）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **空白字符集已穷尽（延续 V950 结论）**：Kotlin/iOS 共同空白集
   全部码点在既有 1243 个用例中均已出现，本轮空白槽只能复用
   U+1680 单字符（此前仅组合出现）。后续版本若继续此分布，
   空白槽将无新字符可用，需改组合或换断言角度。
2. **竖排形式符槽位逐轮消耗（延续 V950）**：U+FE10–U+FE13
   上轮已用，本轮用 U+FE14–U+FE19；U+FE1A 起仍未出现。
3. **timeout 子串判定只看连续 ASCII（延续锁定）**：竖排形式符
   在 `timeout` 前后缀包裹仍判超时、插入中间则不判；格鲁吉亚
   同形字拼成的 timeout 不判。正常链路 message 为英文，
   实际影响小。
4. base64 只判空白不验编码：阿拉伯标记等不可见符也会原样
   发出（与既有结论一致）。正常链路 base64 由本机压缩生成，
   不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
