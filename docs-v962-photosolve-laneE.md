# StudyBot v9.62 Lane E — 拍照解题模拟 Key 自测（+40 用例）

分支：`v962-review`（基于基线 `bb9282c`，fetch 核实
origin/main，worktree `app-native-v962-review`，不合入 main）。
本线与真 3D 复核同分支（报告见
`shared-data/demo-packs/V962-REVIEW.md`）。只做本线：不发
IPA/APK、不付费、不动 `app/`、不动三电荷、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-962`、`ep-mock-962`，均为测试夹具，不是任何真实凭据。

## 1. 基线与去重

- 基线 `bb9282c`，拍照解题 grep `@Test` 计数 1683，52 个既有拍照
  解题测试类（另有备份 `BackupEngineTest` 5 用例，主线共 1688）。
- 写前机器提取现有全部测试文件用例名逐条核对，并机器扫描既有全部
  `\uXXXX` 码点、`mapHttpError` 状态码、计数（pitfalls 条数、右方
  括号个数、小数样本）与异常类名；新文件 40 个用例名与既有零重名
  （机器核对交集为空；同名私有辅助函数与历轮相同，不计用例名），
  输入与断言组合均未出现过。
- 候选去重替换清单（10 项，详见测试文件头注释）：空白槽十一 U+1680
  组合 V961 已用 → 十二 U+1680 组合（空 Key 十三 U+1680、哨兵
  两侧各十二 U+1680）；非空白槽西里尔组合标记 U+0483–U+0488
  V961 已用，改西里尔符号/字母 U+0489–U+048E（扫描证实既有
  测试从未出现）；OCR/provider/model/base64/score/pitfalls 槽位
  整体前移（U+0489–U+048E、U+064D–U+0651、U+08B8/U+08B9/U+08BA）；
  围栏标签 U+0489、对象前十九右方括号、choices 元素为负小数
  -11.9/content 为小数 0.81、content 十二 U+1680 返回 null 且
  两侧各十二 U+1680 包裹原样提取；全角百分号 U+FF05 分隔、未
  写完的大写指数 4E+ 截断；571–578 默认分支（机器扫描证实从未
  用作 mapHttpError 状态码，563–570 为 V961 已用）；503 U+0489
  保留/十二 U+1680 回落、body 前导 U+0489 与尾带十二 U+1680
  均回落；SyncFailedException 只有 U+0489 的 message、timeout
  子串 message、十二 U+1680 message 详情保留与直接
  InterruptedIOException 只有 U+0489 的 message、U+0489 包裹/
  插入 timeout、格鲁吉亚 ti<U+10EF>eout/timeou<U+10F0>；立体
  几何未知 U+0489 键/十二 U+1680 空白元素/U+0489 步骤元素；
  50 条 pitfalls（扫描证实 (1..50) 计数未用）。
- 空白口径探针实测（JDK 21 Character.isWhitespace/isSpaceChar）：
  U+1680 算空白；U+0489–U+048E、U+064D–U+0651、
  U+08B8/U+08B9/U+08BA、U+FF05、U+10EF/U+10F0/U+10F1 均不算
  空白；SyncFailedException 为 IOException。

## 2. 新增用例（40 个，`PhotoSolveProtocolV962Test.kt`，合计 1723 个）

### A. 双 Key 请求构造（7，含拍照/相册识别后数理化生典型 OCR 题干）
- 十二 Ogham 空格 U+1680 OCR 视为空白不拼接（豆包仍发图）
- OCR 只有 U+0489+U+048A：非空白，两路都拼接 OCR 段
- provider `豆包<U+064D>`/`豆包<U+064E>`：端点/默认模型/发图三处
  回落 DeepSeek（OCR 为生物 AaBb 自交题干）
- 豆包 base64 十二 U+1680 退化纯文字；纯 U+0489 照发原样
- model 含 U+048B/U+048C 原样发出，两路无 Authorization/Bearer，
  且流式关闭锁定（两路 `"stream":false`、无 `"stream":true`；
  OCR 为数学导数极值题干 f(x)=x³-3x）
- OCR 含 U+064F/U+0650 两路原样保留（OCR 为化学 Zn+2HCl 方程式题干）
- 豆包 base64 尾带阿拉伯字母 U+08BA 原样发出，DeepSeek 不含该符
  （OCR 为物理 F=ma 题干）

### B. 截断 / 围栏边界（7）
- 围栏语言标签 `json<U+0489>` 包完整对象可解析
- 完整对象前十九个右方括号：仍抠出完整对象，解析完整
- 全角百分号 U+FF05 分隔键值花括号平衡非法：不判截断、原文兜底
- 值以未写完的大写指数 `4E+` 结尾：判截断、原文兜底
- choices 元素为负小数 -11.9 / content 为小数 0.81：提取返回
  null 不闪退
- content 十二 U+1680 返回 null；两侧各十二 U+1680 包裹完整
  对象原样提取、解析完整
- content 只有 U+0489：提取原样返回，解析原文单步兜底

### C. 解析类型宽容与公式渲染保留（8）
- steps 中十二 U+1680 元素滤除、U+0489 元素保留
- question 只有 U+048A 不算缺失；subject 十二 U+1680 只缺学科
- conclusion 含阿拉伯符号 U+0651 与 U+0489 原样保留，七段完整
- score 中 U+08B8 保留/十二 U+1680 滤除，pitfalls 中 U+08B9
  保留/十二 U+1680 滤除
- 50 条 pitfalls 条数与首尾顺序保留，七段完整
- 未知字段键名为 U+0489：整体忽略，七段完整
- conclusion 含格鲁吉亚字母 U+10F1 原样保留，七段完整
- analysis 含 U+048D/U+048E 原样保留，七段完整

### D. HTTP 错误组合（6）
- 571/572、573/574、575/576、577/578 默认分支保留状态码与
  服务端信息
- 503 message 只有 U+0489 原样保留；十二 U+1680 回落只剩状态码
- 503 body 前导 U+0489 回落、尾带十二 U+1680 回落，信息均不透传

### E. IOException 分类（异常/超时，5）
- SyncFailedException 只有 U+0489 的 message 按网络错误，详情
  保留；直接 InterruptedIOException 只有 U+0489 的 message 仍
  按类型判超时
- SyncFailedException message 含 `timeout` 子串判超时；只有十二
  U+1680 的 message 按网络错误、详情原样保留不回落未知网络错误
- U+0489 前缀/后缀包裹 `timeout` 仍含子串，判超时
- `time<U+0489>out` 与 `timed<U+048A>out` 不含英文子串，不判超时
- 格鲁吉亚字母 `ti<U+10EF>eout`/`timeou<U+10F0>` 不含英文子串，
  不判超时

### F. 手动开始守卫顺序（无 Key 降级等，4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key →
model trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 哨兵两侧各十二 U+1680 trim 后命中 mock（model 同类空格一并
  trim），坏图仍优先于哨兵
- 只有十三个 U+1680 的 Key trim 后为空：未配置 Key 优先于坏图
- 哨兵两侧 U+0489 trim 不去除、不是哨兵：DeepSeek 空 OCR 被门
  拦、豆包放行
- OCR 只有 U+0489 DeepSeek 放行；十二 U+1680 被门拦，豆包放行

### G. 立体几何七段结构（3）
- 未知 U+0489 键忽略，结论精确字符串
  `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- steps/pitfalls 含十二 U+1680 空白元素滤除后 5 步/2 条，结论
  精确不变
- steps 含只有 U+0489 的元素保留共 6 步，结论精确不变

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain`
内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 +
hamcrest 1.3；编译真实协议代码 `PhotoSolveProtocol.kt` + 全部拍照
解题测试类，运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与既往各版相同。

- 新类单独跑：**OK (40 tests)**，0 失败。
- 全量 53 个类合跑：**OK (1723 tests)**，0 失败。旧 52 类 1683 个
  无回归（仅既有 SkeletonNotFoundException 已弃用警告，本轮无新增
  警告）。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已
定位，非代码问题），不声称 Gradle 通过；真正的
`:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

核对 `ios/StudyBot/PhotoSolveService.swift`（573 行）与安卓一致性：

- 一致项：provider 精确 `== "豆包"`（第 147/169/213 行），本轮
  `豆包<U+064D/U+064E>` 回落 DeepSeek 的 JVM 断言口径与 iOS 相同；
  本轮空白字符 U+1680 在 Foundation `whitespacesAndNewlines` 集合
  内、非空白字符 U+0489–U+048E、U+064D–U+0651、
  U+08B8/U+08B9/U+08BA、U+FF05、U+10EF/U+10F0/U+10F1 均不在
  集合内，iOS `isBlank`（第 26 行）/trim 口径与安卓一致（content
  十二 U+1680 时 trim 后为空、拒绝，同安卓返回 null；哨兵两侧各
  十二 U+1680 trim 后命中 mock，同安卓）；choices 元素为负小数时
  `as? [[String: Any]]` 转换失败、content 为小数时 `as? String`
  转换失败，与安卓返回 null 同为拒绝；默认分支顺序
  401/402/429/404/default 与安卓一致，571–578 落默认分支，body
  前导 U+0489 与尾带十二 U+1680 时 `JSONSerialization` 解析失败
  回落状态码，同安卓；截断判定与抠 JSON 逻辑同款，对象前十九
  右方括号的逐个 "{" 尝试、全角百分号平衡兜底、未写完大写指数
  4E+ 截断的口径相同。
- 分歧项（只记录，未改生产代码）：**本轮无新增双端分歧**。既有分歧
  复核仍在：U+001C–U+001F 空白口径双端不一致（安卓算空白、iOS
  不算，v9.44/v9.45 已记录）；NEL(U+0085) 空白口径双端不一致
  （v9.39 已记录）；iOS 守卫顺序注释与代码不符（v9.39 已记录）；
  豆包无图时 user content 形状双端不同（v9.39 已记录）；
  IOException 分类双端机制不同（安卓按类型+message 子串、iOS 只认
  `URLError.timedOut`，v9.40 已记录）。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证
  仍待有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. **空白槽组合继续加长（延续 V961 结论）**：共同空白集单字符槽位
   已穷尽，本轮空白槽改用十二/十三 U+1680 组合；后续版本若继续
   此分布，需继续组合或换断言角度。
2. **非空白槽继续前移**：西里尔组合标记 U+0483–U+0488 已用，
   本轮改用西里尔符号/字母 U+0489–U+048E；双端均按普通非空白
   字符原样保留，正常链路不会产生此类值。
3. **timeout 子串判定只看连续 ASCII（延续锁定）**：U+0489 在
   `timeout` 前后缀包裹仍判超时、插入中间则不判；格鲁吉亚字母
   替换 m/末尾 t 的 timeout 不判；非 InterruptedIOException 子类
   （SyncFailedException）message 含 timeout 子串同样判超时。正常
   链路 message 为英文，实际影响小。
4. base64 只判空白不验编码：阿拉伯字母等字符也会原样发出（与既有
   结论一致）。正常链路 base64 由本机压缩生成，不会产生此类值。
5. **截断样本继续推进**：关键字前缀已穷尽、未写完指数
   1e+/1e-/1E-/1E+/2E+/3E+ 已用，本轮改用未写完大写指数 `4E+`
   截断，判定口径不变。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
