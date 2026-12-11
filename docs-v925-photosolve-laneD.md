# StudyBot v9.25 Lane D — 拍照解题模拟 Key 自测继续覆盖

分支：`v925-photosolve-test`（自 origin/main `f1a6dc1` 切出，独立 worktree
`app-native-v925-photosolve-test`，未动主检出）。
只做本线，不碰其他线文件；未动 v8.3 文件（`app/`）；未动 18 道三电荷题；
不发 IPA/APK；不付费；未联网调用任何真实 AI 接口；未使用、未索要用户的真实 Key。

## 0. 自测 Key 说明（假 Key，仅测试用）

- 模拟哨兵 Key：`TEST-MOCK`（代码原有设计，精确匹配才走模拟、不联网）。
- 自编假 Key：`sk-mock-key`（**假 Key**，仅用于守卫顺序用例的占位；从未发往任何
  真实接口，也未用它做任何联网验证；401/402 等异常一律用本地模拟服务端返回验证）。

## 1. 基线

- `origin/main` = `f1a6dc1`（v9.24 已合入），与任务给定基线一致。
- 基线主线已有 **566 个** JVM 用例（16 个测试类，含 v9.23 新增的 54 个），
  与任务所述一致（grep `@Test` 计数 566，见 §4）。
- 本轮新增 **45 个**用例，合计 **611 个**。

## 2. 真实执行结果（kotlinc harness，不走 Gradle）

工具链：Temurin JDK 21.0.13.1（`~/jdk-21`，本沙箱实际可用）+
`~/workspace/.v910-toolchain` 内 kotlinc 2.0.21
+ kotlinx-serialization 1.7.3 + JUnit 4.13.2 + hamcrest 1.3；编译输出
`~/workspace/.v925-test-out`（运行时 classpath 另加 `kotlinc/lib/kotlin-stdlib.jar`，
与 v9.22/v9.23 相同）。

- 新类单独跑：首跑即 **OK (45 tests)**，0 失败，无编译期修正。
- 全量 16 个类合跑：**OK (611 tests)**，0 失败。旧 15 个类共 566 个用例，无回归。
- 总计：**611 个 JVM 用例**（566 + 45），0 失败。
- `scripts/check-photosolve-v99.py`：**33 passed, 0 failed**（与 v9.24 基线一致）。

Gradle 未在本沙箱重复尝试：v9.16 已定位 Gradle 在本沙箱因 Java 进程 TCP 被拦截
跑不起来（非代码问题），本轮按任务要求继续用 kotlinc harness 替代验证并如实标注；
真正的 `:app:testDebugUnitTest` 仍需无拦截环境重跑。

## 3. 新增用例清单（45 个，文件 `android/app/src/test/.../PhotoSolveProtocolV925Test.kt`）

### A. 双 Key 请求构造（6 个）

- `request_bothProviders_topLevelKeysExact`：顶层键集合两路完全相同
  （model / temperature / max_tokens / stream / messages）
- `request_bothProviders_systemPromptIdenticalAndHasSevenFields`：system 提示两路逐字相同，
  且含七段全部字段名
- `request_doubaoTextElementExactWithOcr`：豆包图文数组里的 text 元素全串精确
  （v9.23 只断言含 OCR）
- `request_deepSeekImageIgnoredWholeJsonHasNoImageUrl`：DeepSeek 传图时整包 JSON
  不出现 image_url / data:image
- `request_ocrBackslashRoundTrip`：OCR 含反斜杠，两路往返原样
- `request_defaultModelTrailingSpaceFallsBack`：provider 名带尾空格不算豆包，
  defaultModel/endpointUrl 回落 DeepSeek

### B. extractModelContent 边界（5 个）

- `extract_contentEmptyStringReturnsNull`：content 空串 → null
- `extract_contentBooleanReturnsNull`：content 布尔型 → null
- `extract_messageIsStringReturnsNull`：message 为字符串 → null
- `extract_choicesNotArrayReturnsNull`：choices 非数组 → null
- `extract_contentWhitespacePreservedVerbatim`：content 前后空白原样保留（不 trim）

### C. 截断 / 围栏边界（5 个）

- `truncated_bomPrefixedTruncatedIsFalse`：BOM 前缀截断不判截断
  （BOM 不在 trim 去除范围，如实锁定当前行为）
- `parse_bomPrefixedCompleteJsonParses`：BOM + 完整 JSON 仍解析出七段
- `extract_arrayBeforeObjectReturnsObject`：数组在前、对象在后，抠出对象
- `extract_bracesInsideStringValuesReturnWhole`：字符串值内花括号不破坏提取
- `parse_escapedQuotesInStringValueDecoded`：字符串值内转义引号正确解码

### D. parseResult 类型宽容（6 个）

- `parse_analysisAsNestedObjectFallsBackEmpty`：analysis 嵌套对象置空
- `parse_pitfallsAsNestedObjectFilteredToEmpty`：pitfalls 嵌套对象置空列表
- `parse_scorePointsNumericFallsBackEmpty`：score_points 数字型置空列表
- `parse_questionAsArrayFallsBackEmpty`：question 数组型置空
- `parse_duplicateSubjectKeyKeepsLast`：subject 重复键取后者
- `parse_mockTypeFillBlankReturnsTwo`：填空题型 mock，结论精确为“答案：2。”

### E. mapHttpError 更多分支（6 个）

- `map_400WithMessageKeepsStatusAndMessage`：400 带服务端信息，全文精确
- `map_502ChineseMessageKept`：502 中文服务端信息，全文精确
- `map_402ExactFullString`：402 全文精确
- `map_500MessageAsObjectFallsBackToStatusOnly`：message 为对象，只剩状态码
- `map_500ErrorNullFallsBackToStatusOnly`：error 为 null，只剩状态码
- `map_500TopLevelMessageIgnored`：顶层 message（不在 error 之下）被忽略

### F. classifyIOException 更多边界（6 个）

- `classify_timeOutWithSpaceIsNotTimeout`："time out" 带空格不判超时
- `classify_timeOutSplitByNewlineIsNotTimeout`："time\nout" 被换行切断不判超时
- `classify_socketTimeoutNullMessageIsTimeout`：SocketTimeoutException 空 message
  仍由类型分支判超时
- `classify_sslPlainMessageIsNetwork`：SSLException 纯文本走网络错误
- `networkError_emptyDetailPreservedVerbatim`：networkError 空详情原样保留
  （回落只在 classifyIOException 里）
- `errors_noKeyAndOcrExactFullStrings`：noApiKeyError / ocrEmptyError 全文精确

### G. 手动开始守卫顺序（6 个，复刻 Service.solve 守卫链）

- `manualStart_emptyKeyBeatsBadBitmap`：空 Key 优先于坏图
- `manualStart_badBitmapBeatsMockSentinel`：坏图优先于哨兵（TEST-MOCK 也要先读图）
- `manualStart_mockBeatsOcrGateEvenWithBlankModel`：哨兵优先于 OCR 门（即使模型为空）
- `manualStart_blankModelFallsBackToDoubaoVision`：空白模型回落豆包视觉模型名
- `manualStart_epModelPreservedVerbatim`：ep- 接入点模型名原样保留
- `manualStart_deepSeekBlankOcrNeverReachesApi`：DeepSeek 空白 OCR 到不了调接口

### H. 立体几何七段结构：新题三棱锥 D-ABC（5 个）

新题（与 v9.10 直三棱柱题不同题）：三棱锥 D-ABC，DA⊥平面 ABC，
AB=AC=3√2，∠BAC=90°，DA=√6，M 为 BC 中点，求二面角 D-BC-A 的正切值。
锐角正切 √6/3 经 AM=3 验算无误（BC=6，AM=BC/2=3，tan∠DMA=DA/AM=√6/3）；
钝角判断沿用 v9.10/v9.7 二面角夹具的“由图可知”写法（解析层负号门禁，非几何证明）。

- `dihedral_newProblem_sevenSegmentsComplete`：七段齐全，4 步 / 3 得分点 / 2 易错点
- `dihedral_newProblem_conclusionExactString`：结论精确字符串为
  “二面角钝角、正切 −√6/3：二面角 D-BC-A 为钝角，其正切值为 −√6/3。”，
  含“二面角钝角、正切 −√6/3”，负号为 U+2212（非 ASCII 连字符）
- `dihedral_newProblem_stepsArithmeticAndObtuseJudgment`：步骤含 BC=6、AM=3、
  tan∠DMA=√6/3 与钝角判断；题干含全部给定量
- `dihedral_newProblem_viaDoubaoEnvelope`：豆包整包端到端，结论仍精确
- `dihedral_newProblem_missingOnlyPitfalls`：只缺易错点，缺失清单为 ["易错点"]

## 4. 生产代码改动确认：0 行

- `git status`（本分支）：仅新增测试文件
  `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolV925Test.kt`
  与本文档 `docs-v925-photosolve-laneD.md`；
  `android/app/src/main/`、`ios/`、`app/`（v8.3）及拍照解题生产代码 0 行改动。
- 逐类 `@Test` 计数（grep，与 JUnit 实跑数一致）：
  LaneAFixes 10、Protocol 20、V97 23、V99 45、V910 29、V914 27、V915 44、
  V916 43、V917 43、V918 44、V919 42、V920 43、V921 53、V922 46、V923 54、
  V925 45，合计 611。
- 本文件禁词 0 命中；只用 `TEST-MOCK` 哨兵与
  `sk-mock-key` 虚构占位，不联网。

## 5. 本轮锁定的真实行为（首跑即通过的边界确认）

1. **provider 名精确相等扩展到默认模型/端点**：“豆包 ”（带尾空格）与 "DOUBAO"
   均回落 DeepSeek 默认模型与端点——守卫链与默认模型都不做 provider 名 trim。
2. **extractModelContent 不 trim**：content 前后空白原样保留，只判非空。
3. **BOM 不在判定口径内**：`trim()` 不去除 U+FEFF，BOM 前缀的截断 JSON 不判截断，
   但 BOM 前缀的完整 JSON 仍能抠出对象并解析（`extractJsonObject` 用 `indexOf('{')`）。
4. **默认分支只认 `error.message`**：message 为对象、error 为 null、message 在顶层，
   一律只剩 "HTTP $status"。
5. **超时子串必须连续**："time out"（带空格）与 "time\nout"（被换行切断）都不含
   "timeout" / "timed out"，走网络错误。
6. **Service.solve 守卫顺序**：空 Key → 模型回落 → 读图 → 哨兵 → OCR 门；
   坏图优先于哨兵（模拟路径也要先读图，坏图不返回假成功），哨兵优先于 OCR 门。
7. **新二面角题结论门禁**：结论精确字符串含“二面角钝角、正切 −√6/3”，
   负号为 U+2212；锐角正切 √6/3 由 AM=3 验算无误。

## 6. iOS 侧等价行为静态核查（grep/源码核对，未声称 Xcode 编译）

核对文件：`ios/StudyBot/PhotoSolveService.swift`（557 行，与 v9.23 核对时行数一致）。
本轮新增锁定的行为，在 iOS 源码中对应如下（分歧仍在，协调人定夺）：

1. **extract 不 trim**：与 iOS `extractModelContent` 一致（取 content 后仅判空，
   未见 trim），本轮 B 组 `extract_contentWhitespacePreservedVerbatim` 两侧相符。
2. **BOM 口径**：iOS `isTruncatedJSON`（约第 413–415 行）同样先 trim 再判是否以 "{"
   开头，用的是 `trimmingCharacters(in: .whitespacesAndNewlines)`；按 Apple 对该字符集的
   公开成员说明，U+FEFF 不在其中，iOS 很可能与安卓行为一致（BOM 不判截断），
   但本轮未跑 Swift 验证，此处只作源码比对、不作定论。
3. **默认分支只认 error.message**：iOS `mapHttpError` 默认分支同样解析
   `error.message`，message 为对象/顶层 message 的回落行为与安卓一致（源码同款结构）。
4. **守卫顺序**：iOS `solve` 同样先判空 Key、再读图、哨兵在 OCR 门之前，
   与本轮 G 组复刻的安卓顺序一致；模型回落（空模型取默认）两侧均在调接口前完成。

其余契约点与安卓一致（抽查未变）；v9.23 第 6 节的两处既有细微分歧
（isComplete 空白判定、豆包图片守卫）未变，未统一。

## 7. 未验证 / 仍需真机 + 真实 Key 验证的事项

1. Gradle 全量单测（`:app:testDebugUnitTest`）仍需在能跑 Gradle 的环境重跑；本轮沿用 kotlinc harness 替代验证（Gradle 在本沙箱因 Java 进程 TCP 被拦截跑不起来，已定位非代码问题，本轮未重复尝试）。
2. 真实 DeepSeek / 豆包 Key 的在线链路（OCR → 调接口 → 解析）仍需真机 + 真实 Key 验证；本轮全部用 TEST-MOCK 哨兵与本地模拟服务端返回，未联网。
3. iOS 侧未做 Xcode 编译验证；本轮只做源码静态核对；BOM 口径在 iOS 是否一致待核实。
4. 第 6 节的两处既有细微分歧（isComplete 空白判定、豆包图片守卫）未统一，需协调人定夺。
5. 本分支未合入 main，合入由协调人统一做。

## 8. 遗留问题

- 无新增失败用例；611/611 全绿。
- v9.24 遗留仍在（本线无关，未动）：两处读数兜底默认值与数据默认值不一致待对齐；
  生物 3D 抽查样本池已抽完，后续复抽最久样本；第 6 节的两处分歧未统一。
- 本轮新增的 `simulateSolveStart` 模拟器复刻的是 Service.solve 守卫链；若后续 Service
  改动守卫顺序或错误文案，需同步更新模拟器与用例（模拟器本身不在生产代码中，
  改动不影响 App 行为）。
