# StudyBot v9.14 Lane G — 语文零残留复核报告（只读复核）

- 基线：`origin/main = a4a0dfa`（v9.13 合入态：v912 三分支已合入）
- 分支：`v914-review`（独立 worktree `app-native-v914-review`，基于 `origin/main`）
- 日期：2026-12-11
- 校验性质：**全部为静态校验**（全库 grep + 程序化解析 + 独立计数验算）。**未做真机验证**，未发安装包。
- 范围：本 lane 只做语文零残留复核；**只读，不改 live 代码**。发现的 PENDING.md 不一致只列清单与精确修复方法，交协调人/合入 lane 执行（见 §3.3）。

## 0. 结论总览

- **语文零残留：全库 grep 共 312 行，全部已分类，live 残留 0。**（§1–§2）
- **计数自洽（以 `index.json` 实测为准）：真题目标 226 套；已结构化 84 套 / 1971 题；剩余 142 套。**`index.json` 自身三重一致：`totalQuestions` 字段 1971 = `count` 求和 1971 = 84 个数据文件实际题数求和 1971；84 个文件与索引 1:1；分科物理 51、数学 18、英语 12、化学 3；语文 0。（§3.1）
- **PENDING.md 不自洽（3 处过期，见 §3.2）：**已结构化清单 82 条（缺 2025 云南/四川物理 2 套）、待结构化小标题仍为 153 套（应为 142 套）、待结构化清单真待 147 条（应为 142 条）。三处与 v9.13 Lane E（`v913-review`，`da76595`）发现并修正过的问题完全相同——**该分支未合入 main**（`da76595` 不是 `a4a0dfa` 的祖先，`V913-REVIEW.md` 不在 main 内），修正成果在 v9.13 Lane B 的 PENDING 改写中丢失。本线按只读范围未动手改 PENDING.md，修复清单见 §3.3。
- **三份数据镜像 subject 字段仅 6 科：**真题搜索库 `papers-index.json` 480 条（物理 290、化学 51、数学 45、地理 34、生物 32、英语 28）、模拟卷 `mock-papers/index.json`（32 套，6 科）、结构化索引 `index.json`（4 科有文件，生物/地理结构化文件为 0，既有状态）；**语文科目条目 0**；三镜像 md5 全部一致。（§3.1）
- 本线改动：仅新增本报告 1 个文件；已 push 分支 `v914-review`，未合入 main、未发包。

## 1. 全库 grep 实测与分类总表

实测命令（基线 `a4a0dfa`，排除 `.git`，文本文件）：

```
grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .
find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print
```

### 1.1 结果：共 312 行，全部已分类，live 残留 0

| # | 分类 | 行数 | 文件 / 位置 | 判定 |
|---|---|---|---|---|
| 1 | 复核报告自身 | 189 | `V97-NO-CHINESE-REVIEW.md` 121、`V99-NO-CHINESE-REVIEW.md` 22、`V911-REVIEW.md` 24、`shared-data/demo-packs/V912-REVIEW.md` 17（行 1、84、89–90、98–106、112、116–118）、`demo-packs/V99-TRUE3D-REVIEW.md` 3（行 5、28、97）、`demo-packs/V910-TRUE3D-REVIEW.md` 2（行 223、225） | 非残留：历次复核报告正文，元数据 |
| 2 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md`（行 1、3、13–15、19、23、29、33、35、39、44、49、56–57、61–63） | 非残留：v9.3 Lane C 历史报告，第 3 行为语文删除令作废声明，其余为当时已删除的语文套卷记录、分值复核与旧文件名 |
| 3 | 英语卷正文 | 78（26 条 × 三镜像） | 英语真题/模拟卷 JSON：2024 全国甲卷英语 10、2024 新高考II卷英语 4、2025 新高考II卷英语 4、2024 浙江1月英语 3、2026 新高考I卷英语 1、2025 新高考I卷英语 1、2023 新高考I卷英语 1、2023 新高考II卷英语 1、模拟卷 2023-hd2-english 1 | 非残留：全部位于 `stem` / `analysis` / `answer` 试题正文（字段路径验算见 §2.1），无一行为 `subject` / `paperId` / 索引字段 |
| 4 | 版本日志（历史） | 10 | `shared-data/mock-papers/README.md` 第 31–40 行 | 非残留：v9.5–v9.12 版本日志，含 v9.6 Lane 7 语文删除记录与各批“语文零新增” attestation；第 40 行为 v9.12 Lane A 新增日志 |
| 5 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、第 277–279 行 v9.3 批次旧注 | 非残留：历史记录与删除审计信息；已结构化与待结构化清单内语文条目 0（逐条核对，见 §3.2） |
| 6 | 索引批注 | 6（2 条 × 三镜像） | `shared-data/mock-papers/index.json`：第 2 行 `batch` 字段含两处“语文零新增（已彻底删除，本线只做 6 科）”（v9.12 Lane A 与 v9.13 Lane B 各一处）；第 145 行 `gaps` 一条“全科打包 zip（82K，含语文），无生物单科直链” | 非残留：删除声明与来源包构成说明，不是科目条目、不是数据、不是计数，故保留 |
| 7 | 中文 OCR 依赖 | 7 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt:19,139`（`ChineseTextRecognizerOptions`）、`PhotoSolveProtocolTest.kt:147`、`PhotoSolveProtocolV910Test.kt:241`（测试名含 Chinese）、`docs-v96-photosolve-lane5.md:28`、`docs-v910-photosolve-laneD.md:110` | 非残留：各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` / `"subject": "…chinese…"` | live 文件 0 命中（仅复核报告引用该检查模式本身） |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 | 唯一命中为两份复核报告文件本身；无语文数据文件 |

行数合计：189 + 18 + 78 + 10 + 4 + 6 + 7 = **312**，与实测总数一致。

与 v9.13（294 行，见 `V913-REVIEW.md` §2.1——该文件本身不在 main 内，见 §3.2）差额 **+18 行** = 复核报告自身 +17（`demo-packs/V912-REVIEW.md` 17 行，本基线新增入 main 的 v9.12 Lane E 复核报告）+ 版本日志 +1（`mock-papers/README.md` 第 40 行，v9.12 Lane A 日志）。**无任何新增 live 残留。**

补充零命中检查（已排除复核报告自身引用）：`yuwen` 4 行，全部位于复核报告内（`V97-NO-CHINESE-REVIEW.md:23`、`V99-NO-CHINESE-REVIEW.md:18`、`V911-REVIEW.md:69`、`V912-REVIEW.md:105`，均为检查模式引用）；`语文学科`、`语文题库`、`语文科目`、`七科` / `7 科` / `7 subjects` 均 0 命中；`*.swift` / `*.kt` 源码中 `语文` 0 命中（中文 OCR 相关文件命中词为英文 `Chinese`，见 #7）；`review-catalog.json`、`question-manifest.json`、`review-lessons.json`（含 iOS/Android 镜像）中 `语文` 0 次。

## 2. 逐类明细

### 2.1 英语卷正文（78 行）：字段路径验算

对 shared-data 镜像的 9 个英语文件（12 套真题英语 + 1 套模拟卷英语，共 26 条命中）做 JSON 字段路径遍历，命中分布：`stem` 18、`analysis` 6、`answer` 2，**`subject` / `paperId` / 索引类字段 0**。三镜像为同一内容复制，结论通用。典型内容：

- `"having Chinese lessons"` / `"Chinese opera"` / `"A young Chinese man"` / `"traditional Chinese herbal medicine"` 等英文题干与解析；
- 2024 全国甲卷英语 10 行中有 2 行含汉字“语文课”，位于 `analysis` 中文译文（源句 `"having Chinese lessons"` 的翻译），属英语阅读理解解析正文，不是语文科目内容。

### 2.2 其余各类的定性说明

- **#1 复核报告自身（189 行）：**6 份报告正文对语文删除令、历次 grep 统计与科目口径的叙述与引用；报告文件本身不是 App 数据、不进索引、不进匹配池、不进演练入口。
- **#2 历史报告（18 行）：**`PAPERS-MOCK-REPORT.md` 为 v9.3 Lane C 当时报告，含已删除语文套卷的当时记录（2025 新高考I/II卷语文、2024 全国甲卷语文、2024 海淀一模语文模拟卷）与 2024 II卷语文 Q18–22 分值复核记录；文件头第 3 行即删除令作废声明。历史审计信息，保留。
- **#4 版本日志（10 行）：**`mock-papers/README.md` 第 31–40 行：v9.5（语文 22 题当时计数）、v9.6-merge、v9.6 Lane 7（删除语文全部条目：模拟卷 6 套，其中结构化 2 套 44 题）、v9.7/v9.8/v9.9/v9.10/v9.11/v9.12 各批“语文零新增” attestation。
- **#5 进度文档（4 行）：**`PENDING.md` 第 3 行滚动日志含 v9.5/v9.6 语文入库与删除记录；第 277–279 行 v9.3 批次旧注（语文 3 套 68 题当时新增、2024 新高考II卷语文分值复核、2024 新高考I卷语文待核查）。历史记录；两份清单内语文条目 0（§3.2）。
- **#6 索引批注（6 行）：**`batch` 字段的“语文零新增”是删除声明；`gaps` 字段的“全科打包 zip（82K，含语文）”是来源包构成说明（该包未结构化、无生物单科直链）。两处均不是科目条目、不是数据、不是计数，故保留。
- **#7 中文 OCR（7 行）：**ML Kit 中文文本识别依赖与测试命名；各科题面均为中文，拍照解题须识别中文，与语文科目无关。iOS 端无对应命中（iOS 拍照解题 OCR 实现不在本次 grep 命中范围内）。

## 3. 计数自洽核对

### 3.1 索引 / 镜像 / 计数实测

| 检查项 | 方法 | 结果 |
|---|---|---|
| 结构化索引 `shared-data/papers-structured/index.json` | Python 解析 + 逐文件求和 | **84 套**：物理 51、数学 18、英语 12、化学 3；语文 0。`totalQuestions` 字段 1971 = `count` 求和 1971 = 84 个数据文件实际题数求和 1971，0 偏差；84 个数据文件与索引 1:1 |
| 搜索索引 `shared-data/papers-index.json` | Python 解析 | **480 条**（v9.13 实测 477 条，+3 条：数学 43→45、化学 50→51；物理 290、地理 34、生物 32、英语 28 不变）：物理 290、化学 51、数学 45、地理 34、生物 32、英语 28；语文科目条目 0；id 无重复 |
| 模拟卷索引 `shared-data/mock-papers/index.json` | Python 解析 + 逐文件求和 | totals 32 套、结构化 25 套 / 443 题；perSubject papers 8+6+3+4+3+8=32，structured 82+85+54+52+83+87=443；`structuredFile` 非空 25 条，`questionCount` 求和 443，文件全在；语文条目 0 |
| 三镜像一致性 | `md5sum` | `papers-structured/index.json`（`970f2dac81f4645164e7c710be49ba75`）、`mock-papers/index.json`（`4ac10095290394b21fdd9b3b56a40be7`）、`papers-index.json`（`c0754aee8e9b85483cf17db4e42dcbdc`）各三份 md5 均一致 |
| 复习目录 / 题库清单 | grep + 解析 | `review-catalog.json`、`question-manifest.json`、`review-lessons.json`（含镜像）的 `语文` 出现 0 次 |
| UI 硬编码 | grep Swift/Kotlin 源码 | `语文` 0 命中（OCR 除外，见 §1 #7）；科目显示按 `paper.subject` 动态取数，无硬编码语文 |

注：`papers-index.json`（480 条）是试卷 PDF 搜索库，不是 226 套目标清单；226 套目标只存在于 PENDING.md 自身的两份清单内，见 §3.2 对账。结构化索引分科只有 4 科有文件（生物/地理结构化文件为 0，既有状态，非本线范围）。

### 3.2 PENDING.md 不一致（3 处过期，本线未改，只列清单）

实测（基线 `a4a0dfa`）：

| 口径 | 现状 | 应为 |
|---|---|---|
| 已结构化清单 | 82 条 | 84 条（= 小标题 84 套 = `index.json` 84 条） |
| 待结构化小标题 | 153 套 | 142 套（226 − 84） |
| 待结构化清单真待数 | 147 条（清单 168 条中 21 条已标已结构化，168−21=147） | 142 条 |
| 目标总数 | 清单去重后 226 套 | 226 套 ✓（目标数本身正确；第 3 行最新记录“已结构化 84 套 / 1971 题；剩余 142 套”一致） |

具体问题：

1. **已结构化清单漏 2 套**：2025 云南物理、2025 四川物理已在 `index.json`（84 套内，`2025-yunnan-physics.json` / `2025-sichuan-physics.json`，各 15 题，文件在位），却只在待结构化清单（批次 2，第 116–117 行）内标注“已结构化（v9.9 Lane A）”，未列入已结构化清单，致清单 82 条 vs 小标题/index 84 套。
2. **5 条待结构化标注过期**：2024 广西/江西/海南/甘肃/贵州物理已在 v9.11 Lane C 结构化（已结构化清单第 10–14 行、`index.json` 内），但批次 2 清单内仍写“待结构化（有答案 PDF，可排期）”（第 139、145、152、162、166 行），致真待数 147 = 142 + 5。
3. **小标题过期**：`## 待结构化（153 套…）`（第 96 行）——153 是 v9.10 Lane B 后（73 套已结构化时）的数字，v9.11（+6 套）与 v9.12 合入（79 套）及 v9.13 Lane B（+5 套，84 套）后未同步。

以上三处与 v9.13 Lane E（`v913-review` 分支，`da76595`）发现并修正过的问题完全相同。**修正未合入 main 的证据**：`git merge-base --is-ancestor da76595 a4a0dfa` 为否，`da76595` 不是 `a4a0dfa` 的祖先；`V913-REVIEW.md` 不在 main 内；`git diff da76595 a4a0dfa -- shared-data/papers-structured/PENDING.md` 显示 v9.13 Lane B 的 PENDING 改写删掉了 `da76595` 补入的 2025 云南/四川两条、把待结构化小标题由 147 改回 153（同时正确补入了 2025 广西/江西/海南/甘肃/贵州 5 套并更新滚动日志为 84/1971/142）。

另注（非缺失，仅写法差异，已逐一按 id/file 核对）：PENDING 已结构化清单中“2022 全国甲卷理科数学”（`2022-jia-science-math`）、“2022 全国乙卷理科数学”（`2022-yi-science-math`）、“2023 全国甲卷文科数学”（`2023-jia-math-wen`）、“2025 北京物理”（`2025-beijing-physics`）、“2026 北京物理”（`2026-beijing-physics`）与 `index.json` 的科目/省份写法不同（理科/文科、北京 vs 北京卷），同套无误。其中 2025/2026 北京物理在 `index.json` 内 `province` 仍为“北京卷”（v9.9 曾统一 6 处为“北京”，这两处未覆盖），为既有写法不一致，非语文问题，留待后 lane 顺手统一，本线不动。

### 3.3 PENDING.md 修复清单（交协调人 / 合入 lane 执行）

1. 已结构化清单补入 2025 云南物理、2025 四川物理两条（全文照搬其批次 2 清单内第 116–117 行的 v9.9 Lane A 批注，置于 v9.10 组之后、v9.8 组之前——即恢复 `da76595` 的补入）。
2. 批次 2 清单内 2024 广西/江西/海南/甘肃/贵州物理 5 条（第 139、145、152、162、166 行）由“待结构化（有答案 PDF，可排期）”改为“已结构化（v9.11 Lane C）”（恢复 `da76595` 的修改）。
3. 小标题 `待结构化（153 套…）`（第 96 行）→ `（142 套…）`（恢复 `da76595` 的修改）。
4. 注意：`da76595` 的 PENDING.md 整体不可直接覆盖——其已结构化小标题为 79 套 / 1893 题（v9.13 前状态），与本基线 84 套 / 1971 题冲突；应只取上述三处条目级修改，合到 `a4a0dfa` 的 PENDING.md 上。修复后应满足：已结构化清单 84 条、待结构化清单真待 142 条、去重总数 226 套。

## 4. 红线遵守情况与改动清单

- 未发任何 IPA/APK；18 道三电荷题未碰；v8.3（`app/` 目录）未碰；无付费、无账单操作；未合入 main。
- 本线动手清理：语文 0 处（无 live 残留可清）；PENDING.md 0 处（§3.2 的 3 处过期只列清单，按只读范围未改，交协调人）。
- 改动文件：仅新增本报告 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md`。
- 分支 HEAD（push 后）：见提交记录；`git worktree list` 中 `app-native-v914-review` 为本次独立 worktree。

## 5. 未完成项 / 移交

- **PENDING.md 3 处过期修正（§3.3）待合入 lane 执行**，并建议合入时复核：v9.13 Lane E 的 `V913-REVIEW.md`（`da76595`）至今未入 main，其真 3D 抽查结论（36/36 通过）与 PENDING 修正是否仍需以某种形式归档，由协调人定。
- 语文 live 残留 0，无修复项移交。
- 真机验证不在本 lane 范围内（静态校验已完成；真机效果须在用户 iPhone 17 Pro Max 上验证，本报告不声称已真机验证）。
