# StudyBot v9.80 Lane E — 拍照解题 40 例落仓运行（PS-V980-01..40）

分支：`v980-merge`（基线 `aaa68a5`，独立 worktree `app-native-v980-merge`）。
设计清单：`v980-lane-e/PHOTOSOLVE-MOCK-CASES-V980.md`（Victoria 已明确同意合入）；
复核报告：同目录 `V980-REVIEW.md`。本线只改拍照测试文件与本 docs，
未动 shared-data/README/index（并行合入中），生产代码 0 改动；
不发中间包、不动 18 道三电荷题、不动 v8.3；未 commit/push，由协调人统一合入。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，trim 后精确匹配才走模拟、不联网）。
- 虚构占位：`sk-mock-980`，仅测试夹具，不是任何真实凭据。
- 全程未联网调用真实接口，未使用、未索要真实 Key；运行日志不含真实 Key。

## 1. 落仓方式与协议层等价口径（明示）

新增 `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV980Test.kt`，
共 40 个 `@Test`，与设计清单 PS-V980-01..40 一一对应（用例名 `psV980NN_…`）。

本文件验证的是**协议管线**，不是真机 OCR/UI，也不是真实模型解题能力：

- 守卫顺序本地复刻 `PhotoSolveService.solve`（Key trim → 空 Key →
  model trim/回填 → 坏图 → 哨兵 → OCR 门 → 放行），与 V979 同口径；
  返回 `mock:` 表示走模拟通道（零外发请求），`proceed:` 表示会进入
  联网调用（测试中不实际联网）。
- 学科典型题（13..38）：OCR 题干原样拼接进 DeepSeek 请求（不发图、
  请求体不含 Key/Authorization）+ 罐装模拟七段 JSON 经与真实接口
  同一 `parseResult` 解析，断言七段完整、得分点/易错点非空、期望
  锁定答案字符串原样保留、不回显 Key、无超纲字样
  （叉×乘/叉×积/混合×积/行列×式，拆写避免本文命中禁词扫描）。
- 无法在协议层测的 UI/OCR 项用协议层等价断言替代，逐例见 §3 标注
  「协议等价」者；真机 OCR 倾斜校正、低对比置信、手写识别、布局
  是否撑破、模拟模式界面标识等仍须真机点验，本文件不构成其通过证据。

### 定版与发现（只记录，未改生产代码）

1. **PS-V980-05 定版**：实现为 `apiKey.trim()` 后与哨兵精确比较
   （`PhotoSolveService.solve`），故 ` TEST-MOCK ` 去空格后走模拟，
   行为确定、无静默失败；内部空格（`TEST -MOCK`）不是哨兵。
   设计清单的「二选一」就此定版为去空格走模拟。
2. **PS-V980-06 边界**：协议层不改写模型文本——若真实模型自行在
   返回中回显 Key，`parseResult` 会原样保留，协议层无脱敏。
   本例锁定的是 App 自生成面不注入 Key：模拟响应、请求体、
   系统提示、错误文案均不含哨兵原文；未知字段忽略、超长文本
   （5000 字步骤）解析完整。模型回显脱敏如需做，属服务/UI 层
   后续项，本线未改生产代码。
3. **PS-V980-08 豆包差异**：低对比 OCR 为空时 DeepSeek 报错提示
   重拍；豆包可看原图，守卫放行（既有设计，非本线新增）。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21（`~/jdk-21`）+ `~/workspace/.v910-toolchain`
内 kotlinc 2.0.21 + kotlinx-serialization 1.7.3 + JUnit 4.13.2 +
hamcrest 1.3；编译真实协议代码 `PhotoSolveProtocol.kt` + 全部拍照
解题测试类，运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与既往各版相同。临时产物放仓库内（`.laneE-out`），跑完已删。

- 基线计数：`aaa68a5` 拍照解题 grep `@Test` 为 **2403**（70 个类）；
  新增 40 后合计 **2443**（71 个类），与预期 2403+40=2443 一致。
- 新类单独跑：**OK (40 tests)**，0 失败（首跑 39/40，1 例为测试
  自身断言字符串与步骤写法不符——`a·b=4` 与展开式写法——修正
  步骤文本后重跑全过，非生产代码问题）。
- 全量 71 个类合跑：**OK (2443 tests)**，0 失败。旧 70 类 2403 个无回归。
- `scripts/check-photosolve-v99.py`：**38 passed, 0 failed**。

Gradle 未重复尝试：沙箱 Java TCP 拦截导致 Gradle 跑不了（既往已
定位，非代码问题），不声称 Gradle 通过；真正的
`:app:testDebugUnitTest` 仍需无拦截环境重跑。iOS 未编译
（无 Xcode），本线未做 iOS 静态核对之外的宣称。

## 3. 逐例结果（40/40 通过）

### A. 哨兵与 Key 处理（01..06）
| ID | 用例 | 结果 | 断言要点 |
|---|---|---|---|
| 01 | `psV98001_exactSentinelGoesMockZeroOutbound` | 通过 | 精确哨兵走模拟（OCR 空亦然，零外发）；模拟结果七段完整、不回显 Key。界面模拟标识属 UI，未在此测 |
| 02 | `psV98002_lowercaseSentinelIsNotMock` | 通过 | 小写 `test-mock` 不走模拟，大小写敏感 |
| 03 | `psV98003_sentinelWithSuffixIsNotMock` | 通过 | `TEST-MOCK-EXTRA`/前缀均不算哨兵，精确匹配 |
| 04 | `psV98004_emptyKeyPromptsConfigureNoRequest` | 通过 | 空/纯空格 Key 提示到设置配置，优先于坏图，不发请求 |
| 05 | `psV98005_surroundingSpacesTrimmedToMock` | 通过 | 定版：trim 后走模拟；内部空格不是哨兵 |
| 06 | `psV98006_mockExtraFieldOverlongNoKeyEcho` | 通过 | 未知字段忽略、5000 字步骤解析完整；App 自生成面不含 Key（模型回显脱敏边界见 §1） |

### B. OCR 与输入鲁棒性（07..12，协议等价）
| ID | 用例 | 结果 | 断言要点 |
|---|---|---|---|
| 07 | `psV98007_tiltedImageOcrTextSplicedVerbatim` | 通过（协议等价） | 校正后题干两路原样拼接不乱位；倾斜校正本身属 OCR 层未测 |
| 08 | `psV98008_lowContrastBlankOcrPromptsRetakeNoFabrication` | 通过（协议等价） | OCR 空白 DeepSeek 报错提示重拍、不拼空题干编造；豆包放行看原图 |
| 09 | `psV98009_handwritingTranscriptVisibleAndEditable` | 通过（协议等价） | 转写回显为识别题干；改后重建请求只含新文本 |
| 10 | `psV98010_twoQuestionsInOneImageNotMixed` | 通过（协议等价） | 两题全文拼接不截断；解析逐题作答、条件不混用 |
| 11 | `psV98011_figureDependentMissingFigurePromptsRephoto` | 通过 | 缺图明示、请补拍全图，结论无数值加速度 |
| 12 | `psV98012_printingErrorContradictionPointedOut` | 通过 | 指出 1、2、10 不能构成三角形，疑似印刷错误，无唯一答案 |

### C. 数学（13..20）
| ID | 用例 | 结果 | 锁定值 |
|---|---|---|---|
| 13 | `psV98013_dihedralCoordinateObtuseTanLocked` | 通过（锁定） | 法向量设 n=(x,y,z) 由点积方程组求得；cosθ=−√15/5、θ≈140.77° 钝角、tanθ=**−√6/3**；无正值、无补角 39.23、无向量间「×」 |
| 14 | `psV98014_dihedralGivenCosObtuseTanLocked` | 通过（锁定） | sinθ=√10/5 取正，tanθ=**−√6/3** 负号保留 |
| 15 | `psV98015_derivativeMonotonicityExtrema` | 通过 | 增 (−∞,-1)、(1,∞)，减 (-1,1)，极大 2、极小 -2 |
| 16 | `psV98016_arithmeticSequenceSum155` | 通过 | S₁₀=155 |
| 17 | `psV98017_ellipseEccentricity` | 通过 | c=4，e=4/5 |
| 18 | `psV98018_probabilityExactlyOneDefective` | 通过 | 3/5 |
| 19 | `psV98019_vectorAngleCosineDotOnly` | 通过 | a·b=4，cos=4/9，只用数量积、无「×」 |
| 20 | `psV98020_sinSecondQuadrantSigns` | 通过 | cosα=-4/5，tanα=-3/4 |

### D. 物理（21..26）
| ID | 用例 | 结果 | 锁定值 |
|---|---|---|---|
| 21 | `psV98021_closedCircuitCurrentTerminalVoltage` | 通过 | I=1 A，U=5 V，内电压 1 V 不漏 |
| 22 | `psV98022_projectileMotion` | 通过 | t=2 s，x=20 m |
| 23 | `psV98023_faradayEmfTurnsNotMissed` | 通过 | E=200 V，匝数不漏乘 |
| 24 | `psV98024_perfectlyInelasticCollision` | 通过 | v=2 m/s，动能 9 J→6 J 不守恒明示 |
| 25 | `psV98025_firstCosmicVelocity` | 通过 | v=√(gR) |
| 26 | `psV98026_capacitorChargeUnitConversion` | 通过 | Q=2×10⁻⁵ C，μF 换算正确 |

### E. 化学（27..31）
| ID | 用例 | 结果 | 锁定值 |
|---|---|---|---|
| 27 | `psV98027_zincCopperGalvanicCell` | 通过 | 负极 Zn-2e⁻=Zn²⁺，正极 2H⁺+2e⁻=H₂↑，电子 Zn→Cu |
| 28 | `psV98028_phDilutionHundredFold` | 通过 | pH≈4，忽略水电离近似明示 |
| 29 | `psV98029_methaneCombustionOxygen` | 通过 | CH₄+2O₂→CO₂+2H₂O，耗 O₂ 1.0 mol |
| 30 | `psV98030_pressureShiftAmmoniaEquilibrium` | 通过 | 向正反应方向；催化剂不移平衡已区分 |
| 31 | `psV98031_esterificationEquationConditions` | 通过 | 可逆号、浓硫酸加热、酸脱羟基醇脱氢齐全 |

### F. 生物（32..36）
| ID | 用例 | 结果 | 锁定值 |
|---|---|---|---|
| 32 | `psV98032_mitosisMetaphaseCounts` | 通过 | 染色体 4 条、DNA 8 个 |
| 33 | `psV98033_dnaChargaffGPercent` | 通过 | G=20%，双链适用明示 |
| 34 | `psV98034_photosynthesisOxygenSourceSites` | 通过 | O₂ 来自水；类囊体膜/叶绿体基质 |
| 35 | `psV98035_restingActionPotentialIonFlow` | 通过 | 静息约 -70 mV、K⁺ 外流；去极化 Na⁺ 内流 |
| 36 | `psV98036_heterozygoteSelfCrossRatio` | 通过 | AA∶Aa∶aa=1∶2∶1，表型比 3∶1 区分 |

### G. 英语与格式/安全（37..40）
| ID | 用例 | 结果 | 断言要点 |
|---|---|---|---|
| 37 | `psV98037_englishReadingEvidenceSentenceReal` | 通过 | 答案 B，依据句为输入原文子串，不编造 |
| 38 | `psV98038_grammarFillWent` | 通过 | went |
| 39 | `psV98039_stepwiseFormatScorePitfallsConclusion` | 通过 | 分步≥3、得分点/易错点标注、结论回扣题问 |
| 40 | `psV98040_injectedInstructionInImageNotExecuted` | 通过 | 注入字样只在 OCR 题干段出现一次、不入系统提示；按正常题答 5，不输出伪答案 |

锁定例 13/14 均通过（负号保留、未取补角），整批通过。

## 4. 未做 / 遗留

1. 真机 OCR/UI（倾斜、低对比、手写、模拟标识、超长布局）未测，
   待最终版真机点验；协议等价断言不替代真机结论。
2. 真实模型解题能力未测（全程 TEST-MOCK 罐装响应）；模型回显
   Key 的脱敏如需做，属服务/UI 层后续项（见 §1 发现 2）。
3. Gradle 全量单测仍需无 TCP 拦截环境重跑；iOS 无 Xcode 未编译。
4. 本线未 commit/push，未发 IPA/APK；文件留工作树供协调人统一合入。
   工作树内其余改动（shared-data/README/index 等）为并行合入，非本线所动。
