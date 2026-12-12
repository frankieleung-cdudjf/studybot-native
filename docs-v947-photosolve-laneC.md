# StudyBot v9.47 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v947-photosolve-test`（自 `origin/main` = `e5b00bb` 切出，独立 worktree
`app-native-v947-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-947`、`ep-mock-947`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `e5b00bb`（v9.46，1083 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 1083，37 个既有测试类。
- 写前机器提取现有全部测试文件 1083 个用例名（1062 个不重名，既有类间
  有重名）逐条核对，并机器扫描既有全部 `\uXXXX` 码点、`mapHttpError`
  状态码与异常类名，重点读协议生产代码与 v9.46 文件；新文件 40 个
  用例名与既有零重名（机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（13 项，详见测试文件头注释）：空白槽 U+000C/
  非空白槽 U+FE0F→空白槽 U+2001 单字符（空白字符集已穷尽，
  U+2001 此前仅在 V942 三字符 OCR 组合出现一次）+ 非空白槽
  U+FE0E；OCR U+2067/U+2068→U+180D/U+180F；provider
  U+202B/U+202D 后缀→阿拉伯格式符 U+0600/U+0605 后缀；base64
  U+000C 退化/U+FE0F、U+FFFB 照发→U+2001 退化/U+FE0E 与非字符
  U+FFFE 照发；model U+206C/U+206D、OCR U+FFF1/U+FFF7→model
  U+FFF2/U+FFF3、OCR U+070F/U+08E2；围栏标签 U+FE0F/对象前三
  右方括号/choice 布尔与 message null、message 数组数字、content
  只有 U+FE0F→围栏标签 U+FE0E/对象前四右方括号/choice 嵌套
  数组与 message 布尔、content 只有 U+2001 返回 null 且两侧
  U+2001 包裹原样提取、content 只有 U+FE0E；脱字符分隔/
  `\uDC6` 截断→全角引号冒号分隔/`\uD` 单十六进制截断；
  420–522 等默认分支→433/434/440/441/523/524/525/526；
  顶层 body 布尔 null→body 尾带垃圾回落/尾带换行解析、
  503 U+FE0F 保留/U+000C 回落→U+FE0E 保留/U+2001 回落；
  V946 八异常类与 time/timed 插入符分类→Export/RMI Connect、
  RMI UnknownHost/ObjectStream 子类、suppressed 含 timeout、
  time<U+FE0E>out/timed<U+180D>out、西里尔同形字
  t<U+0456>meout/tim<U+0435>out（候选全角 timeout V940 已有、
  cause 含 timeout V938/V939 已有，分别被顶替）；立体几何未知
  U+FE0F 键/U+000C 空白元素/U+FE0F 步骤元素→未知 U+FE0E 键/
  U+2001 空白元素/U+FE0E 步骤元素；U+000C/U+FE0F 守卫→
  U+2001/U+FE0E 守卫；250 条 pitfalls→300 条 score_points。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+2001 算空白且 trim 去除，U+FE0E、U+180D/U+180F、
  U+FFF2–U+FFF6、U+FFFE/U+FFFF、U+2065、U+0600–U+0605、
  U+070F、U+08E2、U+FE00/U+FE01 不算空白；本轮多处以此为
  边界。探针同时证实 U+FFFE/U+FFFF/U+2065/U+0600/U+FE0E/
  U+180D/U+FFF2 在 JSON 字符串内可解析、编码原样输出，
  Export/RMI Connect/RMI UnknownHost/ObjectStream 子类实例
  均为 IOException 且非 InterruptedIOException、构造器可用。

## 2. 新增用例（40 个，`PhotoSolveProtocolV947Test.kt`，合计 1123 个）

### A. 双 Key 请求构造（7）
- 全角空格 U+2001 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+180D+U+180F：非空白，两路都拼接 OCR 段
- provider `豆包<U+0600>`/`豆包<U+0605>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+2001 退化纯文字；纯 U+FE0E 照发原样
- model 含特殊符 U+FFF2/U+FFF3 原样发出，两路无 Authorization/Bearer
- OCR 含 U+070F/U+08E2 两路原样保留
- 豆包 base64 尾带非字符 U+FFFE 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+FE0E>` 包完整对象可解析
- 完整对象前四个右方括号：仍抠出完整对象，解析完整
- 全角引号/全角冒号分隔键值花括号平衡非法：不判截断、原文兜底
- 字符串内以只写一位十六进制的转义 `\uD` 结尾：判截断、原文兜底
- 首个 choice 为嵌套数组 / message 为布尔：提取返回 null 不闪退
- content 只有 U+2001 返回 null；两侧 U+2001 包裹完整对象原样提取、解析完整
- content 只有 U+FE0E：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中 U+2001 元素滤除、U+FE0E 元素保留
- question 只有 U+180D 不算缺失；subject 只有 U+2001 只缺学科
- conclusion 含 U+0601/U+0605 原样保留，七段完整
- score 中 U+FFFF 保留/U+2001 滤除，pitfalls 中 U+FFF4 保留/U+2001 滤除
- 300 条 score_points 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+FE0E：整体忽略，七段完整
- conclusion 含未分配码点 U+2065 原样保留，七段完整
- analysis 含变体选择符 U+FE00/U+FE01 原样保留，七段完整

### D. HTTP 错误组合（6）
- 433/434、440/441、523/524、525/526 默认分支保留状态码与服务端信息
- 503 message 只有 U+FE0E 原样保留；只有 U+2001 回落只剩状态码
- 503 body 尾带垃圾回落状态码、内容不透传；尾带换行照常解析保留信息

### E. IOException 分类（5）
- Export/RMI Connect 普通 message 按网络错误，详情保留
- RMI UnknownHost/ObjectStream 子类实例普通 message 按网络错误，详情保留
- suppressed 里含 timeout、本体 message 普通：按网络错误，详情保留本体
- `time<U+FE0E>out` 与 `timed<U+180D>out` 不含英文子串，不判超时
- 西里尔同形字 `t<U+0456>meout`/`tim<U+0435>out` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+2001 trim 后命中 mock（model 同类全角空格一并 trim），
  坏图仍优先于哨兵
- 只有两个 U+2001 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+FE0E trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+FE0E DeepSeek 放行；只有 U+2001 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+FE0E 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含 U+2001 空白元素滤除后 5 步/2 条，结论精确不变
- steps 含只有 U+FE0E 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。注：沙箱 `/tmp`
已满（tmpfs 100%，JVM 共享内存警告），本轮编译输出与 Java 临时目录放
`~/workspace/.v947-scratch`。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过）。
- 全量 38 个类合跑：**OK (1123 tests)**，0 失败。旧 37 类 1083 个无回归
  （仅既有 SkeletonNotFoundException 已弃用警告）。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+0600/U+0605>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+2001 在 Foundation `whitespacesAndNewlines`
  集合内、非空白字符 U+FE0E、U+180D/U+180F、U+FFF2–U+FFF6、
  U+FFFE/U+FFFF、U+2065、U+0600–U+0605、U+070F、U+08E2、
  U+FE00/U+FE01 均不在集合内，iOS `isBlank`/trim 口径与安卓
  一致（content 只有 U+2001 时第 362 行 trim 后为空、拒绝，
  同安卓返回 null；content 两侧 U+2001 包裹时原样返回 content、
  解析侧 trim，同安卓；哨兵两侧 U+2001 时第 190 行 trim 后
  命中 mock，同安卓）；首个 choice 为嵌套数组时
  `[[String: Any]]` 转换失败、message 为布尔时
  `as? [String: Any]` 失败（第 359–360 行），与安卓返回 null
  同为拒绝；默认分支 switch 顺序 401/402/429/404/default
  （第 370–374 行）与安卓一致，433/434/440/441/523/524/525/526
  落默认分支，body 尾带垃圾时 `JSONSerialization` 解析失败
  （第 382 行）回落状态码、尾带换行照常解析，同安卓；503
  U+FE0E message 原样保留、U+2001 回落（第 393 行）同理；
  截断判定与抠 JSON 逻辑同款（第 429–436 行），对象前四右方
  括号的逐个 "{" 尝试、全角引号冒号平衡兜底、未写完 `\uD`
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

1. **空白字符集已穷尽（本轮锁定）**：Kotlin/iOS 共同空白集
   全部码点在既有 1083 个用例中均已出现，本轮空白槽只能复用
   U+2001 单字符（此前仅组合出现）。后续版本若继续此分布，
   空白槽将无新字符可用，需改组合或换断言角度。
2. **suppressed 异常不参与分类（本轮锁定）**：本体 message
   普通、suppressed 里含 timeout 时按网络错误处理，与既有
   cause 不参与分类同理。现行安卓链路不会构造 suppressed
   链，实际影响小。
3. **非字符/未分配码点照常透传（本轮锁定）**：U+FFFE/U+FFFF/
   U+2065 在请求构造、JSON 解析中均原样保留、不清洗。正常
   链路 base64 与模型返回不会产生此类值，实际影响小。
4. base64 只判空白不验编码：文本呈现选择符/非字符串也会
   原样发出（与既有结论一致）。正常链路 base64 由本机压缩
   生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
