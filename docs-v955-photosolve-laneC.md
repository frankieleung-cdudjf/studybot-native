# StudyBot v9.55 Lane C — 拍照解题模拟 Key 自测（+40 用例）

分支：`v955-photosolve-test`（基于 `origin/main` = `236885b`，worktree
`app-native-v955-photosolve-test`，不合入 main）。
只做本线：不发 IPA/APK、不付费、不动 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-955`、`ep-mock-955`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- 基线 `origin/main` = `236885b`，拍照解题 grep `@Test` 计数 1403，45 个既有测试类
  （含备份 `BackupEngineTest` 5 用例，主线共 1408）。
- 写前机器提取现有全部测试文件 1403 个用例名逐条核对，并机器扫描
  既有全部 `\uXXXX` 码点、`mapHttpError` 状态码与异常类名，重点读
  协议生产代码与 v9.54 文件；新文件 40 个用例名与既有零重名
  （机器核对交集为空），输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：空白槽四 U+1680
  组合 V954 已用 → 五 U+1680 组合（空 Key 六 U+1680、哨兵两侧各
  五 U+1680），非空白槽 U+FE26 → U+FE2C（组合标记；U+FE20–U+FE2B
  已逐轮消耗完，本轮用 U+FE2C–U+FE2F，analysis 槽位转入
  U+20D0/U+20D1）；OCR/provider/model/base64/score/pitfalls 槽位整体前移
  （U+FE2C–U+FE2F、U+062A–U+062E、U+08A3/U+08A4/U+08A5）；
  围栏标签 U+FE2C、对象前十二右方括号、choices 元素为负小数 -4.2/
  content 为小数 3.14（候选 choices 元素小数 4.2/content 负数 -7
  经机器扫描证实 V954 已用，已顶替）、content 五 U+1680 返回 null
  且两侧各五 U+1680 包裹原样提取；全角小于号 U+FF1C 分隔、
  未写完的指数 1e 截断（候选关键字前缀 t/tr/tru/f/fa/fal/fals/
  n/nu/nul 经扫描证实既有已用尽，改用指数截断）；483–490 默认分支；
  503 U+FE2C 保留/五 U+1680 回落、body 前导 U+FE2C 与尾带五 U+1680
  均回落；SyncFailedException 只有 U+FE2C 的 message、timeout 子串
  message、五 U+1680 message 详情保留与直接 InterruptedIOException
  只有 U+FE2C 的 message、U+FE2C 包裹/插入 timeout、格鲁吉亚
  ti<U+10D7>eout/timeou<U+10D9>（U+10D8 经扫描证实更早轮次已用，
  故跳过）；立体几何未知 U+FE2C 键/五 U+1680 空白元素/U+FE2C 步骤元素；
  275 条 pitfalls（候选 300 条经扫描证实既有已用）。
- 空白口径探针实测：U+1680 算空白且 Kotlin trim 去除；
  U+FE2C–U+FE2F（组合标记）、U+20D0/U+20D1（组合符号标记）、
  U+062A–U+062E、U+08A3/U+08A4/U+08A5、U+FF1C、U+10D6/U+10D7/U+10D9
  均不算空白；SyncFailedException 为 IOException 且非
  InterruptedIOException。
- 执行中发现并修正一处测试夹具问题（非生产 bug）：JSON 转义形
  `\\u1680` 四连未随槽位前移，首跑 1 失败，修正为五连后全过。

## 2. 新增用例（40 个，`PhotoSolveProtocolV955Test.kt`，合计 1443 个）

### A. 双 Key 请求构造（7）
- 五 Ogham 空格 U+1680 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+FE2C+U+FE2D：非空白，两路都拼接 OCR 段
- provider `豆包<U+062A>`/`豆包<U+062B>`：端点/默认模型/发图三处回落 DeepSeek
- 豆包 base64 五 U+1680 退化纯文字；纯 U+FE2C 照发原样
- model 含 U+FE2E/U+FE2F 原样发出，两路无 Authorization/Bearer，
  且流式关闭锁定（两路 `"stream":false`、无 `"stream":true`）
- OCR 含 U+062C/U+062D 两路原样保留
- 豆包 base64 尾带阿拉伯字母 U+08A5 原样发出，DeepSeek 不含该符

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+FE2C>` 包完整对象可解析
- 完整对象前十二个右方括号：仍抠出完整对象，解析完整
- 全角小于号 U+FF1C 分隔键值花括号平衡非法：不判截断、原文兜底
- 值以未写完的指数 `1e` 结尾：判截断、原文兜底
- choices 元素为负小数 -4.2 / content 为小数 3.14：提取返回 null 不闪退
- content 五 U+1680 返回 null；两侧各五 U+1680 包裹完整对象原样提取、解析完整
- content 只有 U+FE2C：提取原样返回，解析原文单步兜底

### C. 解析类型宽容（8）
- steps 中五 U+1680 元素滤除、U+FE2C 元素保留
- question 只有 U+FE2D 不算缺失；subject 五 U+1680 只缺学科
- conclusion 含阿拉伯字母 U+062E 与 U+FE2C 原样保留，七段完整
- score 中 U+08A3 保留/五 U+1680 滤除，pitfalls 中 U+08A4 保留/五 U+1680 滤除
- 275 条 pitfalls 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+FE2C：整体忽略，七段完整
- conclusion 含格鲁吉亚字母 U+10D6 原样保留，七段完整
- analysis 含 U+20D0/U+20D1 原样保留，七段完整

### D. HTTP 错误组合（6）
- 483/484、485/486、487/488、489/490 默认分支保留状态码与服务端信息
- 503 message 只有 U+FE2C 原样保留；五 U+1680 回落只剩状态码
- 503 body 前导 U+FE2C 回落、尾带五 U+1680 回落，信息均不透传

### E. IOException 分类（5）
- SyncFailedException 只有 U+FE2C 的 message 按网络错误，详情保留；
  直接 InterruptedIOException 只有 U+FE2C 的 message 仍按类型判超时
- SyncFailedException message 含 `timeout` 子串判超时；
  只有五 U+1680 的 message 按网络错误、详情原样保留不回落未知网络错误
- U+FE2C 前缀/后缀包裹 `timeout` 仍含子串，判超时
- `time<U+FE2C>out` 与 `timed<U+FE2D>out` 不含英文子串，不判超时
- 格鲁吉亚字母 `ti<U+10D7>eout`/`timeou<U+10D9>` 不含英文子串，不判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧各五 U+1680 trim 后命中 mock（model 同类空格一并 trim），
  坏图仍优先于哨兵
- 只有六个 U+1680 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+FE2C trim 不去除、不是哨兵：DeepSeek 空 OCR 被门拦、豆包放行
- OCR 只有 U+FE2C DeepSeek 放行；五 U+1680 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+FE2C 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含五 U+1680 空白元素滤除后 5 步/2 条，结论精确不变
- steps 含只有 U+FE2C 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 全部测试类，运行时 classpath
另加 `kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：**OK (40 tests)**，0 失败（首跑 1 失败为测试夹具
  JSON 转义槽位未前移，修正后全过，见 §1）。
- 全量 46 个类合跑：**OK (1443 tests)**，0 失败。旧 45 类 1403 个无回归
  （仅既有 SkeletonNotFoundException 已弃用警告，本轮无新增警告）。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213/290 行），本轮
  `豆包<U+062A/U+062B>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+1680 在 Foundation `whitespacesAndNewlines`
  集合内、非空白字符 U+FE2C–U+FE2F、U+20D0/U+20D1、U+062A–U+062E、
  U+08A3/U+08A4/U+08A5、U+FF1C、U+10D6/U+10D7/U+10D9 均不在集合内，
  iOS `isBlank`/trim 口径与安卓一致（content 五 U+1680 时第 362 行
  trim 后为空、拒绝，同安卓返回 null；content 两侧各五 U+1680
  包裹时原样返回 content、解析侧 trim，同安卓；哨兵两侧各五
  U+1680 时第 190 行 trim 后命中 mock，同安卓）；choices 元素为
  负小数时 `as? [[String: Any]]` 转换失败、content 为小数时
  `as? String` 转换失败，与安卓返回 null 同为拒绝；
  请求体 `"stream": false`（第 333 行）与安卓流式关闭锁定一致；
  默认分支 switch 顺序 401/402/429/404/default（第 370–374 行）
  与安卓一致，483–490 落默认分支，body 前导 U+FE2C 与尾带
  五 U+1680 时 `JSONSerialization` 解析失败回落状态码，
  同安卓；503 U+FE2C message 原样保留、五 U+1680 回落同理；
  截断判定与抠 JSON 逻辑同款，对象前十二右方括号的逐个 "{"
  尝试、全角小于号平衡兜底、未写完指数 1e 截断的口径相同。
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

1. **空白槽组合继续加长（延续 V954 结论）**：共同空白集单字符
   槽位已穷尽，本轮空白槽改用五/六 U+1680 组合；后续版本
   若继续此分布，需继续组合或换断言角度。
2. **非空白槽组合标记区耗尽、转入符号标记区**：U+FE20–U+FE2B
   已逐轮消耗完，本轮用 U+FE2C–U+FE2F（组合标记末段）且
   analysis 槽位转入 U+20D0/U+20D1（组合符号标记）；双端均按
   普通非空白字符原样保留，正常链路不会产生此类值。
3. **timeout 子串判定只看连续 ASCII（延续锁定）**：U+FE2C 在
   `timeout` 前后缀包裹仍判超时、插入中间则不判；格鲁吉亚
   字母替换 m/末尾 t 的 timeout 不判；非 InterruptedIOException
   子类（SyncFailedException）message 含 timeout 子串同样判超时。
   正常链路 message 为英文，实际影响小。
4. base64 只判空白不验编码：阿拉伯字母等字符也会原样
   发出（与既有结论一致）。正常链路 base64 由本机压缩生成，
   不会产生此类值。
5. **截断关键字前缀已穷尽**：t/tr/tru/f/fa/fal/fals/n/nu/nul
   均已用，本轮改用未写完指数 `1e` 截断，判定口径不变。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
