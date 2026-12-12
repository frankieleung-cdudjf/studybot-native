# StudyBot v9.52 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v952-photosolve-test`（基于 `origin/main` = `c1df6ad`，worktree
`app-native-v952-photosolve-test`，不合入 main）。
只做本线：不发 IPA/APK、不付费、不动 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-952`、`ep-mock-952`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- 基线 `origin/main` = `c1df6ad`，grep `@Test` 计数 1283，42 个既有测试类。
- 写前机器提取现有全部测试文件 1283 个用例名逐条核对，并机器扫描
  既有全部 `\uXXXX` 码点、`mapHttpError` 状态码与异常类名，重点读
  协议生产代码与 v9.51 文件；新文件 40 个用例名与既有零重名
  （机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：空白单字符集已
  穷尽且 U+1680 单字符各槽位 V951 已用 → 双 U+1680 组合
  （空 Key 三 U+1680、哨兵两侧各双 U+1680），非空白槽
  U+FE14 → U+FE1A（未分配码点）；OCR/provider/model/
  base64/score/pitfalls 槽位整体前移一档（U+FE1A–U+FE1F、
  U+0617–U+061B、U+089A–U+089C）；围栏标签 U+FE1A、
  对象前九右方括号、choices/message 为布尔 false
  （候选 message 为数字、content 为布尔 false 经机器扫描
  证实 V951 已用，已顶替）、content 双 U+1680 返回 null
  且两侧各双 U+1680 包裹原样提取；全角脱字符 U+FF3E 分隔、
  未写完的 tr 关键字截断（候选 tru 经扫描证实 V949 已用）；
  459–466 默认分支；503 U+FE1A 保留/双 U+1680 回落、
  body 前导 U+FE1A 与尾带双 U+1680 均回落；异常类候选
  OptionalDataException 构造器 package-private 不可用、
  JMXServerErrorException V951 已用 → InvalidObjectException
  双参构造普通/空 message 与直接 InterruptedIOException
  只有 U+FE1A 的 message、U+FE1A 包裹/插入 timeout、
  格鲁吉亚 ti<U+10D0>eout/timeou<U+10E4>；立体几何未知
  U+FE1A 键/双 U+1680 空白元素/U+FE1A 步骤元素；
  425 条 pitfalls。
- 空白口径探针实测：U+1680 算空白且 trim 去除；
  U+FE1A–U+FE1F（未分配码点）、U+0617–U+061B、
  U+089A–U+089C、U+FF3E、U+10D0/U+10E4 均不算空白；
  InvalidObjectException 双参构造为 IOException 且非
  InterruptedIOException、空 message 构造 message 为 null。

## 2. 新增用例（40 个，`PhotoSolveProtocolV952Test.kt`，合计 1323 个）

### A. 双 Key 请求构造（7）
- 双 Ogham 空格 U+1680 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+FE1A+U+FE1B：非空白，两路都拼接 OCR 段
- provider `豆包<U+0617>`/`豆包<U+0618>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 双 U+1680 退化纯文字；纯 U+FE1A 照发原样
- model 含 U+FE1C/U+FE1D 原样发出，两路无 Authorization/Bearer
- OCR 含 U+0619/U+061A 两路原样保留
- 豆包 base64 尾带阿拉伯标记 U+089A 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+FE1A>` 包完整对象可解析
- 完整对象前九个右方括号：仍抠出完整对象，解析完整
- 全角脱字符 U+FF3E 分隔键值花括号平衡非法：不判截断、原文兜底
- 值以未写完的关键字 `tr` 结尾：判截断、原文兜底
- choices 为布尔 false / message 为布尔 false：提取返回 null 不闪退
- content 双 U+1680 返回 null；两侧各双 U+1680 包裹完整对象原样提取、解析完整
- content 只有 U+FE1A：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中双 U+1680 元素滤除、U+FE1A 元素保留
- question 只有 U+FE1B 不算缺失；subject 双 U+1680 只缺学科
- conclusion 含阿拉伯分号 U+061B 与 U+FE1A 原样保留，七段完整
- score 中 U+089B 保留/双 U+1680 滤除，pitfalls 中 U+089C 保留/双 U+1680 滤除
- 425 条 pitfalls 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+FE1A：整体忽略，七段完整
- conclusion 含格鲁吉亚字母 U+10D0 原样保留，七段完整
- analysis 含 U+FE1E/U+FE1F 原样保留，七段完整

### D. HTTP 错误组合（6）
- 459/460、461/462、463/464、465/466 默认分支保留状态码与服务端信息
- 503 message 只有 U+FE1A 原样保留；双 U+1680 回落只剩状态码
- 503 body 前导 U+FE1A 回落、尾带双 U+1680 回落，信息均不透传

### E. IOException 分类（5）
- InvalidObjectException 双参构造普通 message 按网络错误，详情保留；
  直接 InterruptedIOException 只有 U+FE1A 的 message 仍按类型判超时
- InvalidObjectException 双参空 message 回落未知网络错误；
  只有 U+FE1A 的 message 详情保留
- U+FE1A 前缀/后缀包裹 `timeout` 仍含子串，判超时
- `time<U+FE1A>out` 与 `timed<U+FE1B>out` 不含英文子串，不判超时
- 格鲁吉亚字母 `ti<U+10D0>eout`/`timeou<U+10E4>` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧各双 U+1680 trim 后命中 mock（model 同类空格一并 trim），
  坏图仍优先于哨兵
- 只有三个 U+1680 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+FE1A trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+FE1A DeepSeek 放行；双 U+1680 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+FE1A 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含双 U+1680 空白元素滤除后 5 步/2 条，结论精确不变
- steps 含只有 U+FE1A 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：**OK (40 tests)**，0 失败（首编即过）。
- 全量 43 个类合跑：**OK (1323 tests)**，0 失败。旧 42 类 1283 个无回归
  （仅既有 SkeletonNotFoundException 已弃用警告，本轮无新增警告）。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+0617/U+0618>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+1680 在 Foundation `whitespacesAndNewlines`
  集合内、非空白字符 U+FE1A–U+FE1F、U+0617–U+061B、
  U+089A–U+089C、U+FF3E、U+10D0/U+10E4 均不在集合内，iOS
  `isBlank`/trim 口径与安卓一致（content 双 U+1680 时第 362 行
  trim 后为空、拒绝，同安卓返回 null；content 两侧各双 U+1680
  包裹时原样返回 content、解析侧 trim，同安卓；哨兵两侧各双
  U+1680 时第 190 行 trim 后命中 mock，同安卓）；choices 为布尔
  时 `as? [String: Any]`/数组转换失败、message 为布尔时
  `as? [String: Any]` 转换失败，与安卓返回 null 同为拒绝；
  默认分支 switch 顺序 401/402/429/404/default（第 370–374 行）
  与安卓一致，459–466 落默认分支，body 前导 U+FE1A 与尾带
  双 U+1680 时 `JSONSerialization` 解析失败回落状态码，
  同安卓；503 U+FE1A message 原样保留、双 U+1680 回落同理；
  截断判定与抠 JSON 逻辑同款，对象前九右方括号的逐个 "{"
  尝试、全角脱字符平衡兜底、未写完 tr 截断的口径相同。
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

1. **空白槽转入组合模式（延续 V951 结论）**：共同空白集单字符
   槽位已穷尽，本轮空白槽全部改用双/三 U+1680 组合；后续版本
   若继续此分布，需继续组合或换断言角度。
2. **非空白槽进入未分配码点区**：U+FE10–U+FE19 竖排形式符
   已逐轮消耗完，本轮用 U+FE1A–U+FE1F（Unicode 未分配）；
   双端均按普通非空白字符原样保留，正常链路不会产生此类值。
3. **timeout 子串判定只看连续 ASCII（延续锁定）**：U+FE1A 在
   `timeout` 前后缀包裹仍判超时、插入中间则不判；格鲁吉亚
   字母替换 m/末尾 t 的 timeout 不判。正常链路 message 为
   英文，实际影响小。
4. base64 只判空白不验编码：阿拉伯标记等不可见符也会原样
   发出（与既有结论一致）。正常链路 base64 由本机压缩生成，
   不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
