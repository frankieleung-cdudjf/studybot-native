# StudyBot v9.46 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v946-photosolve-test`（自 `origin/main` = `fe964d9` 切出，独立 worktree
`app-native-v946-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-946`、`ep-mock-946`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `fe964d9`（v9.45，1043 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 1043，36 个既有测试类。
- 写前机器提取现有全部测试文件 1043 个用例名（1022 个不重名，既有类间
  有重名）逐条核对，并重点读协议生产代码与 v9.45 文件；新文件 40 个
  用例名与既有零重名（机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：U+001F 空白/U+200C
  对照→制表回车换行空白 + U+2067/U+2068 非空白对照；provider
  双向隔离符后缀→双向嵌入/覆盖符 U+202B/U+202D 后缀；base64
  U+FFFD/U+FFFA→U+000C 退化/U+FE0F 与 U+FFFB 照发；围栏标签
  U+200C/重复 content/choice 数组数字→围栏标签 U+FE0F/对象前三
  右方括号/choice 布尔与 message null、message 数组数字/content
  只有 U+FE0F；竖线分隔/\uD83 截断→脱字符分隔/\uDC6 截断；
  419–508 等默认分支→420/427/430/432/509/510/521/522；error
  布尔 null→顶层 body 布尔 null、503 U+FE0F 保留/U+000C 回落；
  HttpTimeout 与 RMI 子类→InvalidPropertiesFormat/NotLink、
  FileSystem/Filer、UserPrincipalNotFound/ChangedCharSet、
  Sasl/SkeletonNotFound（候选 RMI activation 三类在 JDK 21 已移除、
  OptionalData 构造器包私有，探针证实不可行后替换，见 §5）；
  立体几何未知 U+2062 键/U+001F 空白元素→未知 U+FE0F 键/
  U+000C 空白元素/U+FE0F 步骤元素保留；U+001F/U+200C 守卫→
  U+000C/U+FE0F 守卫。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+0009/U+000B/U+000C 算空白且 trim 去除，U+2067/U+2068、
  U+202B/U+202C/U+202D、U+206C/U+206D、U+FFFB、U+FFF1/U+FFF7、
  U+FE0F、U+180B/U+180C 不算空白；本轮多处以此为边界。探针同时
  证实本轮 8 个异常类型均为 IOException 且非
  InterruptedIOException、构造器可用，其中
  UserPrincipalNotFound/ChangedCharSet 的 message 为 null。

## 2. 新增用例（40 个，`PhotoSolveProtocolV946Test.kt`，合计 1083 个）

### A. 双 Key 请求构造（7）
- 制表/回车/换行 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+2067+U+2068：非空白，两路都拼接 OCR 段
- provider `豆包<U+202B>`/`豆包<U+202D>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+000C 退化纯文字；纯 U+FE0F 照发原样
- model 含已弃用格式符 U+206C/U+206D 原样发出，两路无 Authorization/Bearer
- OCR 含 U+FFF1/U+FFF7 两路原样保留
- 豆包 base64 尾带行间注释终止符 U+FFFB 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+FE0F>` 包完整对象可解析
- 完整对象前三个右方括号：仍抠出完整对象，解析完整
- 脱字符分隔键值花括号平衡非法：不判截断、原文兜底
- 字符串内以未写完的低代理转义 `\uDC6` 结尾：判截断、原文兜底
- 首个 choice 为布尔 / message 为 null：提取返回 null 不闪退
- message 为数组 / 数字：提取返回 null 不闪退
- content 只有 U+FE0F：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中 U+000C 元素滤除、U+FE0F 元素保留
- question 只有 U+2067 不算缺失；subject 只有 U+000C 只缺学科
- conclusion 含 U+202B/U+202C 原样保留，七段完整
- score 中 U+FFFB 保留/U+000C 滤除，pitfalls 中 U+FFF1 保留/U+000C 滤除
- 250 条 pitfalls 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+FE0F：整体忽略，七段完整
- conclusion 含已弃用格式符 U+206C/U+206D 原样保留，七段完整
- analysis 含蒙古文自由变体选择符 U+180B/U+180C 原样保留，七段完整

### D. HTTP 错误组合（6）
- 420/427、430/432、509/510、521/522 默认分支保留状态码与服务端信息
- 503 message 只有 U+FE0F 原样保留；只有 U+000C 回落只剩状态码
- 503 顶层 body 为布尔/null：回落状态码、内容不透传

### E. IOException 分类（5）
- InvalidPropertiesFormat/NotLink 普通 message 按网络错误，详情保留
- FileSystem（拼装 message）/Filer 普通 message 按网络错误，详情保留
- UserPrincipalNotFound/ChangedCharSet 的 message 为 null：
  按网络错误且详情回落“未知网络错误”，构造参数不透传
- Sasl/SkeletonNotFound 普通 message 按网络错误，详情保留
- `time<U+FE0F>out` 与 `timed<U+2067>out` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+000C trim 后命中 mock（model 同类换页符一并 trim），
  坏图仍优先于哨兵
- 只有两个 U+000C 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+FE0F trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+FE0F DeepSeek 放行；只有 U+000C 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+FE0F 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含 U+000C 空白元素滤除后 5 步/2 条，结论精确不变
- steps 含只有 U+FE0F 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。注：沙箱 `/tmp`
已满（512M tmpfs 100%），本轮编译输出与 Java 临时目录放
`~/workspace/.v946-scratch`。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过，仅
  SkeletonNotFoundException 已弃用警告）。
- 全量 37 个类合跑：**OK (1083 tests)**，0 失败。旧 36 类 1043 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+202B/U+202D>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+0009/U+000C 在 Foundation
  `whitespacesAndNewlines` 集合内、非空白字符 U+2067/U+2068、
  U+202B–U+202D、U+206C/U+206D、U+FFFB、U+FFF1/U+FFF7、U+FE0F、
  U+180B/U+180C 均不在集合内，iOS `isBlank`/trim 口径与安卓一致
  （content 只有 U+FE0F 时第 362 行 trim 后非空、照常放行，同安卓；
  哨兵两侧 U+000C 时第 190 行 trim 后命中 mock，同安卓）；
  首个 choice 为布尔时 `[[String: Any]]` 转换失败、message 为
  null/数组/数字时 `as? [String: Any]` 失败（第 359–360 行），
  与安卓返回 null 同为拒绝；默认分支 switch 顺序
  401/402/429/404/default（第 370–374 行）与安卓一致，420/427/
  430/432/509/510/521/522 落默认分支，顶层 body 为布尔/null 时
  `as? [String: Any]` 失败（第 382 行）回落状态码同理，503
  U+FE0F message 原样保留、U+000C 回落（第 393 行）同理；
  截断判定与抠 JSON 逻辑同款（第 429–436 行），对象前三右方
  括号的逐个 "{" 尝试、脱字符分隔平衡兜底、未写完 `\uDC6`
  截断的口径相同。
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

1. **UserPrincipalNotFound/ChangedCharSet 的 message 为 null
   （本轮锁定）**：两类异常的构造参数（principal 名/charset 名）
   不进 `Throwable.message`，`classifyIOException` 因此回落
   “未知网络错误”且不透传参数。现行安卓链路不会抛这两类，
   实际影响小；同类 message 为 null 的异常都走同一回落。
2. **候选异常类在 JDK 21 不可用（本轮探针证实）**：
   `java.rmi.activation` 三类（Activation/UnknownGroup/
   ActivateFailed）已随 RMI activation 移除，
   `OptionalDataException` 构造器包私有，均不可直接构造，
   已替换为本轮 8 类。后续版本选异常类须先探针验证。
3. **U+001C–U+001F 与 NEL 空白口径双端不一致（既有，见 §4）**：
   正常链路不会出现纯分隔符输入，实际影响小。
4. base64 只判空白不验编码：变体选择符/行间注释终止符串也会
   原样发出（与既有结论一致）。正常链路 base64 由本机压缩
   生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
