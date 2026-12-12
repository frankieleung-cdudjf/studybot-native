# StudyBot v9.48 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v948-photosolve-test`（自 `origin/main` = `aa503fa` 切出，独立 worktree
`app-native-v948-photosolve`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-948`、`ep-mock-948`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `aa503fa`（v9.47，1123 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 1123，38 个既有测试类。
- 写前机器提取现有全部测试文件 1123 个用例名（1102 个不重名，既有类间
  有重名）逐条核对，并机器扫描既有全部 `\uXXXX` 码点、`mapHttpError`
  状态码与异常类名，重点读协议生产代码与 v9.47 文件；新文件 40 个
  用例名与既有零重名（机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（13 项，详见测试文件头注释）：空白槽 U+2001/
  非空白槽 U+FE0E→空白槽 U+2003 单字符（空白字符集已穷尽，
  U+2003 此前仅在 V941 三字符 OCR 组合出现一次）+ 非空白槽
  U+FE02；OCR U+180D/U+180F→U+FE02/U+FE03；provider
  U+0600/U+0605 后缀→U+0602/U+0603 后缀；base64 U+2001 退化/
  U+FE0E、U+FFFE 照发→U+2003 退化/U+FE02 与 U+0890 照发；
  model U+FFF2/U+FFF3、OCR U+070F/U+08E2→model U+FFF5/U+FFF6、
  OCR U+061D/U+08E1；围栏标签 U+FE0E/对象前四右方括号/choice
  嵌套数组与 message 布尔、content 只有 U+2001/U+FE0E→围栏
  标签 U+FE02/对象前五右方括号/choices 字符串与 content 嵌套
  数组、content 只有 U+2003 返回 null 且两侧 U+2003 包裹原样
  提取、content 只有 U+FE02；全角引号冒号分隔/`\uD` 截断→
  全角竖线 U+FF5C 分隔/裸 `\u` 截断；433–526 等默认分支→
  435/436/442/443/527/528/529/530；body 尾带垃圾回落/尾带
  换行解析、503 U+FE0E 保留/U+2001 回落→body 前导垃圾回落/
  前导换行解析、U+FE02 保留/U+2003 回落；V947 异常类与
  suppressed/西里尔同形字分类→SkeletonMismatch/IIOInvalidTree、
  CharacterCoding 空 message 与只有 U+FE02 的 message、
  U+FE02 前后缀包裹 timeout 仍判超时、time<U+FE02>out/
  timed<U+FE03>out、希腊同形字 time<U+03BF>ut/tim<U+03B5>out
  （候选 RMI AlreadyBound 经探针证实不是 IOException、
  直属 Exception，不可传入 classifyIOException，已被
  SkeletonMismatch 顶替）；立体几何未知 U+FE0E 键/U+2001
  空白元素/U+FE0E 步骤元素→未知 U+FE02 键/U+2003 空白
  元素/U+FE02 步骤元素；U+2001/U+FE0E 守卫→U+2003/U+FE02
  守卫；300 条 score_points→350 条 pitfalls。
- 空白口径实测（kotlinc 探针）：Kotlin `Char.isWhitespace` 下
  U+2003 算空白且 trim 去除，U+FE02–U+FE05、U+0602–U+0604、
  U+061D、U+08E1、U+0890、U+FFF5/U+FFF6、U+FF5C、
  U+03BF/U+03B5 不算空白；本轮多处以此为边界。探针同时证实
  SkeletonMismatch/IIOInvalidTree/CharacterCoding 均为
  IOException 且非 InterruptedIOException、构造器可用
  （CharacterCoding 无参构造 message 为 null），RMI
  AlreadyBound 不是 IOException。

## 2. 新增用例（40 个，`PhotoSolveProtocolV948Test.kt`，合计 1163 个）

### A. 双 Key 请求构造（7）
- EM SPACE U+2003 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+FE02+U+FE03：非空白，两路都拼接 OCR 段
- provider `豆包<U+0602>`/`豆包<U+0603>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 纯 U+2003 退化纯文字；纯 U+FE02 照发原样
- model 含特殊符 U+FFF5/U+FFF6 原样发出，两路无 Authorization/Bearer
- OCR 含 U+061D/U+08E1 两路原样保留
- 豆包 base64 尾带阿拉伯镑号标记 U+0890 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+FE02>` 包完整对象可解析
- 完整对象前五个右方括号：仍抠出完整对象，解析完整
- 全角竖线 U+FF5C 分隔键值花括号平衡非法：不判截断、原文兜底
- 字符串内以裸转义 `\u`（零位十六进制）结尾：判截断、原文兜底
- choices 为字符串 / content 为嵌套数组：提取返回 null 不闪退
- content 只有 U+2003 返回 null；两侧 U+2003 包裹完整对象原样提取、解析完整
- content 只有 U+FE02：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中 U+2003 元素滤除、U+FE02 元素保留
- question 只有 U+FE03 不算缺失；subject 只有 U+2003 只缺学科
- conclusion 含 U+0602/U+0604 原样保留，七段完整
- score 中 U+FFF5 保留/U+2003 滤除，pitfalls 中 U+FFF6 保留/U+2003 滤除
- 350 条 pitfalls 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+FE02：整体忽略，七段完整
- conclusion 含阿拉伯文末标记 U+061D 原样保留，七段完整
- analysis 含变体选择符 U+FE04/U+FE05 原样保留，七段完整

### D. HTTP 错误组合（6）
- 435/436、442/443、527/528、529/530 默认分支保留状态码与服务端信息
- 503 message 只有 U+FE02 原样保留；只有 U+2003 回落只剩状态码
- 503 body 前导垃圾回落状态码、内容不透传；前导换行照常解析保留信息

### E. IOException 分类（5）
- SkeletonMismatch/IIOInvalidTree 普通 message 按网络错误，详情保留
- CharacterCoding 空 message 回落未知网络错误；只有 U+FE02 的 message 详情保留
- U+FE02 前缀/后缀包裹 `timeout` 仍含子串，判超时
- `time<U+FE02>out` 与 `timed<U+FE03>out` 不含英文子串，不判超时
- 希腊同形字 `time<U+03BF>ut`/`tim<U+03B5>out` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧 U+2003 trim 后命中 mock（model 同类空格一并 trim），
  坏图仍优先于哨兵
- 只有两个 U+2003 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+FE02 trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+FE02 DeepSeek 放行；只有 U+2003 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+FE02 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含 U+2003 空白元素滤除后 5 步/2 条，结论精确不变
- steps 含只有 U+FE02 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。注：沙箱 `/tmp`
已满（tmpfs 100%，JVM 共享内存警告），本轮编译输出与 Java 临时目录放
`~/workspace/.v948-scratch`。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过）。
- 全量 39 个类合跑：**OK (1163 tests)**，0 失败。旧 38 类 1123 个无回归
  （仅既有 SkeletonNotFoundException 已弃用警告；本轮新类
  SkeletonMismatch 已加 `@Suppress("DEPRECATION")`，无新增警告）。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+0602/U+0603>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+2003 在 Foundation `whitespacesAndNewlines`
  集合内、非空白字符 U+FE02–U+FE05、U+0602–U+0604、U+061D、
  U+08E1、U+0890、U+FFF5/U+FFF6、U+FF5C、U+03BF/U+03B5
  均不在集合内，iOS `isBlank`/trim 口径与安卓一致（content
  只有 U+2003 时第 362 行 trim 后为空、拒绝，同安卓返回
  null；content 两侧 U+2003 包裹时原样返回 content、解析侧
  trim，同安卓；哨兵两侧 U+2003 时第 190 行 trim 后命中
  mock，同安卓）；choices 为字符串时 `[[String: Any]]`
  转换失败（第 359 行）、content 为嵌套数组时 `as? String`
  失败（第 361 行），与安卓返回 null 同为拒绝；默认分支
  switch 顺序 401/402/429/404/default（第 370–374 行）与
  安卓一致，435/436/442/443/527/528/529/530 落默认分支，
  body 前导垃圾时 `JSONSerialization` 解析失败（第 382 行）
  回落状态码、前导换行照常解析，同安卓；503 U+FE02
  message 原样保留、U+2003 回落（第 393 行）同理；截断
  判定与抠 JSON 逻辑同款（第 429–436 行），对象前五右方
  括号的逐个 "{" 尝试、全角竖线平衡兜底、裸 `\u` 截断的
  口径相同。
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

1. **空白字符集已穷尽（延续 V947 结论）**：Kotlin/iOS 共同空白集
   全部码点在既有 1123 个用例中均已出现，本轮空白槽只能复用
   U+2003 单字符（此前仅组合出现）。后续版本若继续此分布，
   空白槽将无新字符可用，需改组合或换断言角度。
2. **变体选择符照常透传（本轮锁定）**：U+FE02–U+FE05 在请求
   构造、JSON 解析、HTTP message 中均原样保留、不清洗，与
   U+FE0E/U+FE0F 同理。正常链路不会产生此类值，实际影响小。
3. **timeout 子串判定只看连续 ASCII（本轮锁定）**：变体选择符
   在 `timeout` 前后缀包裹仍判超时、插入中间则不判；希腊
   同形字拼成的 timeout 不判。正常链路 message 为英文，
   实际影响小。
4. base64 只判空白不验编码：阿拉伯镑号标记等不可见符也会
   原样发出（与既有结论一致）。正常链路 base64 由本机压缩
   生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
