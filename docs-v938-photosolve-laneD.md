# StudyBot v9.38 Lane D — 拍照解题模拟 Key 自测（+40 用例）

分支：`v938-photosolve-test`（自 `origin/main` = `0b51107` 切出，独立 worktree
`/tmp/v938-photosolve-test`，未动本地旧检出 `app-native/`（停在 `2cc9540`），
不合入 main）。
只做本线：不发 IPA/APK、不付费、不动三电荷题与 v8.3、生产代码 0 改动；
未联网调用任何真实 AI 接口，未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-key`、`ep-mock-938`、`mock-model-938`，均为测试夹具，
  不是任何真实凭据；请求体断言确认 Key 材料不进 body（v9.37 已锁，本轮
  另锁 OCR 原文含哨兵字样时仍原样保留、不误判为泄漏）。

## 1. 基线与去重

- `git fetch origin` 后 `origin/main` = `0b51107`（v9.37，723 个 JVM 用例），
  与任务给定基线一致；grep `@Test` 计数 723，28 个既有测试类。
- 写前通读现有全部测试文件：提取 723 个用例名逐条核对，并重点读
  v9.28–v9.37（每版 +6）与协议/服务生产代码；新文件 40 个用例名与既有
  723 个零重名，输入与断言组合均未出现过（机器核对：comm 交集为空）。
- 地理示例已清理、语文已删：新用例只用数/物/化等既有学科夹具，
  不含地理/语文学科示例。

## 2. 新增用例（40 个，`PhotoSolveProtocolV938Test.kt`，合计 763 个）

### A. 双 Key 请求构造（7）
- OCR 含假 data URL 与哨兵字样时 DeepSeek 仍纯文字、豆包发真图
- 豆包 `ep-mock-938` + 空 OCR + 单字符 base64：model 透传、图照发、无 OCR 段
- provider 前导空格 `" 豆包"`：端点/默认模型/发图三处回落 DeepSeek
- 零宽空格 U+200B OCR 照常拼接；全角空格 U+3000 OCR 视为空白不拼接
- 请求构造确定性（同输入逐字相同、OCR 变则体变）
- 填充符-only base64 `"===="` 非空白照发（只判空白、不验编码）
- 两路同虚构模型名时差异只在豆包 image_url 部分

### B. 截断 / 围栏边界（7）
- `~~~json` 波浪围栏、大写 ` ```JSON ` 围栏 + 尾随说明均可解析
- 数组方括号未闭合但花括号平衡、尾随逗号平衡非法 JSON：不判截断、原文兜底
- 非法花括号块在前、合法对象在后：提取返回合法者
- 转义引号后对象未闭合：判截断
- choices 信封内 content 带围栏：提取逐字保留、解析七段完整

### C. 解析类型宽容（8）
- 七段类型全错 → 空结果 + 缺失七段固定顺序全列
- 驼峰/首字母大写键（Question、solutionSteps 等）忽略，键名大小写敏感
- 重复 solution_steps 键后值覆盖；数组内重复元素不去重
- 顶层 `null`/`42`/`true` 文本原文兜底单步、不判空
- steps 混入嵌套数组/对象/布尔/null 只保留字符串
- pitfalls 含换行单字符串收为 1 点不拆分
- subject/conclusion 前后空格原样保留且仍判完整

### D. HTTP 错误组合（6）
- 404 + provider `"豆包 "`（尾随空格）走通用提示、无 ep- 提示
- 401 null body 与畸形 body 报错逐字相同
- 500 服务端 message 前后空格原样保留；message 提到 401 不翻分支
- 507 / 451 默认分支保留状态码与服务端信息
- 200 / 0 误传入 mapHttpError 落默认分支（锁定现行为）

### E. IOException 分类（5）
- `timed  out`（双空格）/ `timed\tout`（制表符）不判超时
- 纯空格 message 不走未知兜底，详情即空格串
- 本体 message 为 null、cause 含 timeout：按未知网络错误（见 §5 记录）
- EOFException 按网络错误；多行 message 第二行 timeout 判超时

### F. 手动开始守卫顺序（4）
本地复刻 `PhotoSolveService.solve` 守卫序（Key trim → 空 Key → model
trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），返回值带回填 modelId：
- 坏图先于豆包放行与小写哨兵；空 Key 先于坏图
- model 空白回填按 provider 分别取默认（哨兵路回填在哨兵之前）
- `TEST -MOCK` 内部空格非哨兵，OCR 门照常生效
- model 前后空格 trim 后 `ep-mock-938` 本体保留

### G. 立体几何七段结构（3）
- 前言 + 围栏包裹的直三棱柱二面角题：七段完整（5 步/3 得分点/2 易错点），
  结论精确字符串 `二面角钝角、正切 −√6/3。`，减号 U+2212、无 ASCII `-√`
- 结论减号以 JSON 转义 `\u2212` 给出，解码后与字面 U+2212 逐字相同
- 只缺 pitfalls 时缺失清单只有“易错点”，结论精确字符串不受影响

## 3. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain` 内
kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；
编译真实协议代码 `PhotoSolveProtocol.kt` + 测试类，运行时 classpath 另加
`kotlinc/lib/kotlin-stdlib.jar`，与既往各版相同。

- 新类单独跑：**OK (40 tests)**，0 失败（首跑即全过）。
- 全量 29 个类合跑：**OK (763 tests)**，0 失败。旧 28 类 723 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已定位，
非代码问题），不声称 Gradle 通过；真正的 `:app:testDebugUnitTest`
仍需无拦截环境重跑。

## 4. iOS 静态核对（无 Xcode，不声称编译）

- `ios/StudyBot/PhotoSolveService.swift`：provider 判定为精确
  `provider == "豆包"`（第 147/213/290 行），与本轮前导/尾随空格回落
  DeepSeek 的 JVM 断言口径一致；`modelId` 回填（第 201 行）在哨兵
  判断（第 203 行）之前，与安卓守卫序一致；豆包发图 `!b64.isBlank`
  （第 303 行）与安卓 `isNullOrBlank` 对齐。
- 静态断言脚本 38 项全过（见 §3）。Swift 未编译，真机/Xcode 验证仍待
  有 Xcode 的环境。

## 5. 发现的真实行为 / 分歧（只记录，未改生产代码）

1. `classifyIOException` 只看本体 message：cause 链里有 timeout、
   本体 message 为 null 时判未知网络错误，不判超时。现链路 OkHttp
   超时走 InterruptedIOException 分支先行拦截，实际影响小；如需改
   为遍历 cause 链，请协调人定夺。
2. 纯空格 message 不走“未知网络错误”兜底（`ifEmpty` 而非 `ifBlank`
   口径），报错详情为一串空格。仅文案观感问题。
3. 数组方括号未闭合但花括号平衡的文本（如 `{"solution_steps":["a"}`）
   不判截断、走原文单步兜底——与既有“花括号平衡不判截断”契约一致，
   本轮已锁定，非新分歧。
4. base64 只判空白不验编码：`"===="`、单字符 `"Q"` 都会拼进
   image_url 发出。正常链路 base64 由本机压缩生成，不会产生此类值。

以上均非明显 bug，未动生产代码。

## 6. 未做 / 遗留

1. Gradle 全量单测仍需无 TCP 拦截环境重跑（见 §3）。
2. iOS 无 Xcode 未编译，只做静态核对 + 断言脚本（见 §4）。
3. 本分支未合入 main，未发 IPA/APK；合入由协调人处理。
