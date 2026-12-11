# StudyBot v9.27 Lane A：README 过期数字统一重写 + index-additions 13 题核查

分支：`v927-readme`（从 `origin/main` = `1f1bf84` 切出）。日期：2026-12-12。
只做文档与注释中的过期数字重写 + 两份已合入暂存片段的清理；不发 IPA/APK；不动 `app/`（v8.3）、不动 18 道三电荷题；不编造题目或答案；未删其他科目任何一题；未重新加入地理题；不付费、不动账单。

## 0. 基线与方法

- 基线：`origin/main` `1f1bf84`（v9.26 merge）。本地主检出 `app-native` 停留在旧版 `2cc9540`，未用作基线。
- 方法：全部数字均为本轮对 `index.json` / 数据文件实测（Python `json.load` 逐文件计数、题数求和、md5 三镜像比对），非沿用旧文案。
- 口径：`papers-structured/index.json`（`papers` 数组 `count` 求和 = `totalQuestions` = 各数据文件 `questions` 求和，三路一致才采信）。

## 1. 实测当前真实计数（2026-12-12，`1f1bf84`）

| 项目 | 实测 | 备注 |
|---|---|---|
| 已结构化真题 | 145 套 / 3108 题 | 物理 84/1335、数学 20/423、英语 15/885、化学 17/293、生物 9/172；数据文件 145 个，求和 3108，`totalQuestions` 3108 |
| 真题目标 / 待结构化 | 目标 211 套，剩余 66 套 | 据 `papers-structured/PENDING.md`（已为最新，无需改动） |
| 模拟卷 | 63 套，结构化 56 套 / 1002 题 | 数学 16/235、物理 10/139、生物 21/308、英语 4/176、化学 12/144；另 7 套仅索引；数据文件 56 个，求和 1002 |
| 真题库索引 `papers-index.json` | 480 条（275 套试卷 + 205 份答案） | 分科物理 294、化学 55、数学 53、生物 49、英语 29；其中模拟卷 68 条（63 试卷 + 5 答案） |
| 无对应答案文件的真题试卷 | 12 套 | 2022–2026 新高考I/II卷：数学 5 套（2022-II、2023-I、2023-II、2025-I、2026-II）、英语 7 套（2022-I、2022-II、2023-I、2023-II、2025-I、2026-I、2026-II）；另 58 套模拟卷无独立答案文件 |
| 复习系统 | 463 模块 / 2503 考点 | 物理 150/868、数学 91/463、生物 88/503、化学 70/360、地理 64/309；`review-lessons.json` 2503 条 |
| 公式库 | 140 条 | `count` 字段与数组长度一致 |
| 演示数据 `demo-packs/` | 201 条 = 真 3D 185 + 地理 2D 16 | 真 3D batch1–7：13/10/35/31/28/50/18，id 唯一；`demo-geo.json` 16 条；旧 `demo-math/physics/chem/bio.json` 均为空数组 `[]`（内容已全部迁入真 3D 分包） |
| App 演示列表总数 | iOS 205 行 / 安卓 204 行 | 数据 201 + 代码内置：iOS 4 个（正弦/平抛/弹性碰撞/原电池）、安卓 3 个（平抛/弹性碰撞/原电池；正弦由函数图表达式求值器实现，不占列表行） |
| 习题总量 | 9115 道 = 向量库 119 + 按需下载 8996（16 包） | `question-manifest.json`：`downloadable` 16 包求和 8996；旧文案把 9115 误作“按需下载包”数 |
| 考点匹配池 | 119 + 3108 = 3227 道 | 向量库 + 结构化真题 |
| 版本 | 9.2.0（versionCode / build 3） | 两端构建文件实测一致，未变 |

## 2. 重写前后关键数字对照

| 位置 | 改前（过期） | 改后（实测） |
|---|---|---|
| 根 README：`papers-index.json` | 477 条（272 套 + 205 份） | 480 条（275 套 + 205 份） |
| 根 README：`papers-structured/` | 9 套 / 215 题 | 145 套 / 3108 题（+ 目标 211 套 / 剩余 66 套） |
| 根 README：`demo-packs/` | 172 个模型数据 | 201 条：真 3D 185 + 地理 2D 16（旧 4 科包已空） |
| 根 README：`questions/` | 向量库 119 道 + 清单 | 119 + 按需下载 8996（16 包），共 9115 道；匹配池 3227 道 |
| 根 README | 无模拟卷条目 | 新增：模拟卷 63 套 / 结构化 56 套 / 1002 题 |
| 安卓 README：结构图 | papers-index 477 条；papers-structured 9 套/215 题；demo-packs“见已知出入” | 480 条；145 套/3108 题；201 条（真 3D 185 + 地理 2D 16） |
| 安卓 README：搜索 | 演练 9 套；匹配 119+215 题 | 演练 145 套/3108 题；匹配 119+3108=3227 道 |
| 安卓 README：“模型数出入”节 | 104 条（29/26/21/12/16），列表 107 个，缺约 68 条待补 | 删除该节，改为已核对无出入：数据 201 条 + 内置 3 个 = 204 行 |
| 安卓 README：“其余 9115 道题” | 9115 道只做了清单 | 8996 道（16 包）；连同向量库 119 道共 9115 道 |
| 安卓 README：“真题覆盖” | 9 套（215 题），其余 234 套仅 PDF | 145 套（3108 题），其余 66 套仅 PDF；模拟卷 63 套 |
| iOS README：习题 | 向量库 119 + 9115 道按需下载包 | 向量库 119 + 8996 道（16 包），共 9115 道 |
| iOS README：搜索 | 477 条（272+205）；演练 9 套/215 题；匹配 119+215=334 道 | 480 条（275+205）；演练 145 套/3108 题；匹配 119+3108=3227 道 |
| iOS README：演示模型 | 104 个 + 4 内置 = 108，缺约 68 条待补 | 201 条（真 3D 185 + 地理 2D 16）+ 4 内置 = 205 |
| iOS README：真题演练 | 仅 9 套（215 题），其余 234 套仅 PDF | 145 套（3108 题），其余 66 套仅 PDF；模拟卷 63 套 |
| iOS README：真题答案缺口 | 仍缺 18 份（2017–2021 全国卷数学答案） | 仍缺 12 份（2022–2026 新高考I/II卷数学 5 套 + 英语 7 套，逐套列出）；另 58 套模拟卷无独立答案文件 |
| iOS 代码注释/文案（同框架过期数字） | `DemoViews.swift:1` 100 个数据模型；`Models.swift:2-3,109` 172 个；`SearchViews.swift:1` 442 条索引；`Stores.swift:123` 5 个分包文件、`:163` 其余 172 个；“关于”文案 100 个 + 442 条 | 依次改为 201 个（真 3D 185 + 地理 2D 16）；201 个；480 条；12 个分包文件；其余 201 个；“关于”文案 201 个 + 480 条 |
| 安卓代码 | 无硬编码过期数字（演示数、演练数均为动态读取） | 未动 |

未动（经核查已是最新）：`shared-data/demo-packs/TRUE3D-INVENTORY.md`（已写 185/185 完成、App 模型总数 201）、`shared-data/papers-structured/PENDING.md`（已为 145 套 / 3108 题 / 剩余 66 套）、五份 `*-REFERENCE-REVIEW.md` 与 `PHYSICS-REFERENCE-SUPPLEMENT.md`（2026-12-11 历史复核报告，写的是当时旧包实测数，不改历史）、`V9xx-REVIEW.md` 等历史报告（同理不改）。

## 3. index-additions 13 题核查结论：不应补，已全部合入；暂存文件已删除

### 3.1 两个文件是什么

- `shared-data/papers-structured/index-additions-math.json`：v9.3 Lane A（2026-12-11，commit `418cf08`，merge `a985f2d`）数学真题图片 OCR 入库 11 套 / 233 题的**索引条目暂存片段**，供总协调合并进 `index.json`（见同目录 `OCR-MATH-REPORT.md:70`）。
- `shared-data/papers-structured/index-additions-papers.json`：同批配套暂存片段，2 套 / 72 题（2024 全国甲卷英语 52 题、2024 北京物理 20 题）。
- 两文件合计 13 条 / 305 题。仅存在于 `shared-data/`，**不入 iOS / 安卓镜像**（V916–V920 REVIEW 已明确此口径）；无任何代码或脚本引用（全库 grep 仅历史 .md 报告提及）。

### 3.2 逐条核对结果（13/13 已在 `index.json`）

| # | id | 科目 / 年份 | 暂存 count | index count | 数据文件题数 | 结论 |
|---|---|---|---|---|---|---|
| 1 | 2024-newgaokao1-math | 数学 2024 | 19 | 19 | 19 | 已在 index，字段全同 |
| 2 | 2024-newgaokao2-math | 数学 2024 | 19 | 19 | 19 | 已在 index，字段全同 |
| 3 | 2022-newgaokao1-math | 数学 2022 | 22 | 22 | 22 | 已在 index，字段全同 |
| 4 | 2026-newgaokao1-math | 数学 2026 | 19 | 19 | 19 | 已在 index，字段全同 |
| 5 | 2024-beijing-math | 数学 2024 | 21 | 21 | 21 | 已在 index，字段全同 |
| 6 | 2024-tianjin-math | 数学 2024 | 20 | 20 | 20 | 已在 index，字段全同 |
| 7 | 2022-zhejiang-math | 数学 2022 | 22 | 22 | 22 | 已在 index，字段全同 |
| 8 | 2022-yi-science-math | 数学 2022 | 23 | 23 | 23 | 已在 index；index 侧 answerNote 多一句选考说明（Q22/Q23 二选一），以 index 为准 |
| 9 | 2022-jia-science-math | 数学 2022 | 23 | 23 | 23 | 同上，index 侧 answerNote 多一句选考说明 |
| 10 | 2023-jia-math-wen | 数学 2023 | 23 | 23 | 23 | 同上，index 侧 answerNote 多一句选考说明 |
| 11 | 2022-newgaokao2-math | 数学 2022 | 22 | 22 | 22 | 已在 index，字段全同 |
| 12 | 2024-quanguojiajuan-english | 英语 2024 | 52 | 52 | 52 | 已在 index，字段全同 |
| 13 | 2024-beijing-physics | 物理 2024 | 20 | 20 | 20 | 已在 index；province 由暂存的“北京卷”规范为 index 的“北京”，以 index 为准 |

- `index.json` 现为 145 套 / `totalQuestions` 3108，`count` 求和 3108，145 个数据文件题数求和 3108，三路一致。**补录会造成 13 套重复**，故不应补。
- 唯一差异是 index 侧更新（3 条 answerNote 追加选考说明、1 条 province 规范化），证明 index 是合并后的新版、暂存文件是过期快照。
- 处理：`git rm` 删除两份暂存文件（数据文件与 index 条目均保留，零题目损失）。历史报告（`OCR-MATH-REPORT.md`、`PAPERS-MOCK-REPORT.md`、V9xx REVIEW）中提及两文件的文字是历史记录，不改。

## 4. 全库校验结果（本分支实测）

| 检查项 | 结果 |
|---|---|
| 全库 JSON 校验 | 665 个 JSON 文件（shared-data + iOS Resources + 安卓 assets 三镜像），**0 个无效** |
| 禁词扫描（叉乘 / 叉积 / 混合积 / 行列式） | 教学内容与代码（全部 `*.json` + `*.swift` + `*.kt`）：**0 命中**。全库另有 60 处命中，全部位于历史 .md 审计报告（V9xx REVIEW / MOCK-REPORT / docs-v9xx），上下文均为复述禁令本身（如“向量法不许用叉乘”“全文禁词 0 命中”），非教学内容，不改历史 |
| 语文 live 残留 | **0**。`subject` 字段全库仅 5 科（数英物化生），无语文试卷/题目/索引条目，无 `*chinese*` 数据文件。残留字面命中全部分类：JSON 51 处均为 `answerNote`/批次日志中的“语文零新增（已彻底删除，本线只做 5/6 科）”删除声明、英语阅读理解原文中的“语文课”（2024 全国甲卷英语）、或未入库来源说明中的“含语文”；代码 12 处均为安卓测试文件注释（“语文均未动”“语文已删除”）；其余在历史 .md 报告中 |
| 地理题库 live 残留（菜单 / 考点 / 2D 图除外） | **0**。无地理试卷数据文件（`papers-structured/`、`mock-papers/` 均无 geo 文件）；三份索引 `subject` 字段仅 5 科；`papers-structured` 数据文件内 11 处“地理”均为物理/生物题内的正常词汇（地理南极/北极、国家地理标志产品、地理隔离）；`mock-papers/index.json` 内 119 处均为未入库来源说明（`gaps`/`excluded`）与删除声明；保留项在位：复习目录地理 64 模块 / 309 考点、`review-lessons` 地理五段式、`demo-geo.json` 16 个 2D 模型 |
| 三镜像一致性 | 抽查 10 个关键文件 md5 三镜像完全一致（review-catalog、papers-index、formulas、question-manifest、mock index、demo-geo、demo-math、true3d-batch1/7、vector-bank；iOS 的 vector-bank 在 Resources 根目录、内容一致）；`papers-structured/index.json` 三镜像 md5 一致（`11a87bd0…`）；index-additions 两文件仅 shared-data 有，不入镜像，删除后无镜像残留 |
| 18 道三电荷题 / `app/` | 未动（本分支改动文件清单见 §5，无相关文件） |
| 云端编译 | 本线只改文档与注释，未改任何构建逻辑与数据；未触发构建（不发包）。合并后由 CI 按常规流程验证即可 |

## 5. 改动文件清单（本分支）

- `README.md` — 共享数据计数统一重写 + index-additions 处理注记
- `android/README.md` — 结构图、搜索、演示模型、其余题数、真题覆盖重写
- `ios/README.md` — 习题、搜索、演示模型、真题演练、答案缺口重写
- `ios/StudyBot/DemoViews.swift` — 首行注释 100 → 201
- `ios/StudyBot/Models.swift` — 两处注释 172 → 201
- `ios/StudyBot/SearchViews.swift` — 首行注释 442 → 480
- `ios/StudyBot/Stores.swift` — 分包文件数 5 → 12、其余模型 172 → 201
- `ios/StudyBot/TextbookBrowserProfileViews.swift` — “关于”文案 100 个 + 442 条 → 201 个 + 480 条
- 删除：`shared-data/papers-structured/index-additions-math.json`、`shared-data/papers-structured/index-additions-papers.json`

## 6. 遗留与说明

- “9115 道”的旧口径在两平台 README 与既往报告中多次出现：实测为**总量** 9115 = 向量库 119 + 按需下载 8996（16 包），本轮已在三份 README 内统一为此口径；历史报告中的旧写法不追改。
- iOS “关于”文案中的结构化真题套数/题数是运行时动态取数（`store.structuredPapers`），本轮只改了其中硬编码的演示模型数与索引条数。
- 模拟卷 63 套中 7 套仅索引（广东化学 01/02、广州生物、绍兴/台州高一数学、石景山物理、广州生物 G2）与 v9.26 口径一致，未变。
- 镜像比对附带发现（本线未动，留待定夺）：`shared-data/questions/manifest.json` 为 2026-12-08 旧清单（`totalStructured` 119、`downloadable` []），仅 shared-data 与安卓镜像有，iOS 镜像无；现行清单是三镜像一致的根目录 `question-manifest.json`（16 包 / 8996 道）。旧文件是否删除，由后续 lane 定夺。
