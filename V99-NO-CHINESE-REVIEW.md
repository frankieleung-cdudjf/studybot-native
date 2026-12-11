# StudyBot v9.9 Lane E：语文零残留复核报告（全库 grep 实测完成）

- 复核分支：`v99-no-chinese-check`（基于 `origin/main` = `0b60502`，v9.8 final）
- 复核日期：2026-12-11
- 工作区：`/tmp/v910-merge`（v9.10 Lane A 独立 worktree，`v910-merge` 分支，HEAD = `0b60502`）
- 结论：**live 语文残留 0，通过。** 索引、数据文件、匹配池、演练入口、科目计数、UI 文案中均无语文科目残留；计数自洽（见第 3 节）。
- 说明：本报告取代 `app-native-v99-nochinese` 工作区中未提交的同名草稿（该草稿因系统安全提示拦截未能执行全库 grep 与 push，本轮在 v9.10 Lane A 检出上重做全部实测，数据以本报告为准）。

## 0. 方法

全库实测命令（基线 `0b60502`，排除 `.git`，文本文件）：

```
grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .
find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print
```

另做补充零命中检查：`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` / `7 科` / `7 subjects`（均 0 命中，已排除本报告与 V97 报告自身引用）。
三镜像一致性用 `md5sum` 实测；计数用 Python 解析 `index.json` 实测求和。

## 1. grep 实测结果：共 237 行，全部已分类，live 残留 0

| # | 分类 | 行数 | 文件 / 位置 | 判定 |
|---|---|---|---|---|
| 1 | 复核报告自身 | 121 | `V97-NO-CHINESE-REVIEW.md` | 非残留：v9.7 复核报告正文，元数据 |
| 2 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md` | 非残留：v9.3 Lane C 历史报告，第 3 行已有明确作废声明（语文删除令），其余为当时已删除的语文套卷记录与旧文件名 |
| 3 | 英语卷正文 | 78（26 条 × 三镜像） | 英语真题/模拟卷 JSON：2024 全国甲卷英语 10、2024 新高考II卷英语 4、2025 新高考II卷英语 4、2024 浙江1月英语 3、2026 新高考I卷英语 1、2025 新高考I卷英语 1、2023 新高考I卷英语 1、2023 新高考II卷英语 1、模拟卷 2023-hd2-english 1 | 非残留：全部位于 `stem` / `analysis` / `answer` 试题正文（如 "having Chinese lessons" 释义、"read and write her Chinese upside down"、"Chinese opera"、"A young Chinese man"），无一行为 `subject` / `paperId` / 索引字段 |
| 4 | 版本日志（历史） | 5 | `shared-data/mock-papers/README.md` 第 31–35 行 | 非残留：v9.5/v9.6/v9.7/v9.8 版本日志，含 v9.6 Lane 7 语文删除记录 |
| 5 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、第 268–270 行 v9.3 批次旧注 | 非残留：历史记录与删除审计信息；待结构化清单内无任何语文条目（逐条核对，见 3.3） |
| 6 | 索引批注 | 6（2 条 × 三镜像） | `shared-data/mock-papers/index.json`：`batch` 字段“语文零新增（已彻底删除，本线只做 6 科）”；`gaps` 一条“全科打包 zip（82K，含语文），无生物单科直链” | 非残留：删除声明与来源包构成说明，不是科目条目、不是数据、不是计数，故保留 |
| 7 | 中文 OCR 依赖 | 5 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt:19,135`（`ChineseTextRecognizerOptions`）、`PhotoSolveProtocolTest.kt:147`（测试名 `errorMessages_areUserFacingChinese`）、`docs-v96-photosolve-lane5.md:1` | 非残留：各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 8 | 科目字段命中 | 0 | 全库 `"subject": "语文"` / `"subject": "...chinese..."` / `"paperId": "...chinese..."` | 唯一一次字面命中在 `V97-NO-CHINESE-REVIEW.md:23`（该报告引用检查模式本身），live 文件 0 命中 |
| 9 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 | 唯一命中为 `V97-NO-CHINESE-REVIEW.md` 报告文件本身；无语文数据文件 |

行数合计：121 + 18 + 78 + 5 + 4 + 6 + 5 = 237，与实测总数一致。

## 2. 索引 / 镜像 / UI 实测

| 检查项 | 方法 | 结果 |
|---|---|---|
| 结构化索引 `shared-data/papers-structured/index.json` | Python 解析 | 59 套：物理 27、数学 18、英语 12、化学 2；语文 0。`count` 求和 1579 = `totalQuestions: 1579` |
| 搜索索引 `shared-data/papers-index.json` | Python 解析 | 467 条：物理 286、化学 48、数学 40、地理 34、生物 31、英语 28；语文科目条目 0；浙江化学条目 0（见 PENDING 清理说明） |
| 模拟卷索引 `shared-data/mock-papers/index.json` | Python 解析 | 21 套、结构化 14 套 / 269 题；`perSubject` papers 5+3+2+5+3+3=21，structured 31+83+25+44+32+54=269；14 个结构化文件逐个求和 = 269；`questionCount` 求和 = 269 |
| 三镜像一致性 | `md5sum` | `papers-structured/index.json` 三份 md5 均为 `a663de7e…`；`mock-papers/index.json` 三份均为 `18598ab7…`；`papers-index.json` 三份均为 `d153d674…` |
| 复习目录 / 题库清单 | grep + 解析 | `review-catalog.json` subject 仅 `physics/math/chem/bio/geo`（88/70/64/91/150，无语文、无英语）；`question-manifest.json` 与 `review-lessons.json` 的 `语文` 出现 0 次 |
| UI 硬编码 | grep Swift/Kotlin 源码 | `语文` 0 命中；`Stores.swift` 科目显示映射仅物理/数学/化学/生物/地理五科；`MockMatching.swift` 与 `SearchScreen.kt` / `Repository.kt` 按 `paper.subject` 动态取数，无硬编码科目；无语文来源数据可入匹配池 |
| 匹配池题数 | 索引求和 | 真题可匹配 1579 题 + 模拟卷可匹配 269 题 = 1848 题（均为 6 科） |

## 3. 计数自洽复核

### 3.1 真题：目标 / 已结构化 / 剩余 —— 吻合

- 目标：227 套 = 243 − 16；16 = 已结构化删除 11 套 + 待结构化清单内删除 5 套（PENDING.md 第 3 行删除记录原文）。
- 已结构化：59 套 / 1579 题。核对链：52 套 / 1473 题（v9.6 删除后）+ v9.7 Lane 1 的 5 套 / 80 题 + v9.8 Lane B 的 2 套 / 26 题 = 59 套 / 1579 题；与 `index.json` 一致；分科 18 + 12 + 27 + 2 = 59。
- 剩余：227 − 59 = 168 套；PENDING.md 第 3 行最新记录亦为“剩余 168 套”。吻合。
- 待结构化清单实数复核：批次 1 待 0 套（7 套全已结构化）+ 批次 2 待 70 套 + 批次 3 待 98 套 = **168 套**，与 227 − 59 一致。清单内无任何语文条目。

### 3.2 模拟卷：分科与 totals —— 吻合

- `mock-papers/index.json`：`totals` 为 21 套、结构化 14 套 / 269 题；分科与文件求和全部吻合（见第 2 节）；距每科 5000 道目标差 29731 道（30000 − 269）。
- 附带发现（与语文无关，交 v9.10 Lane A 清理）：`gaps` 为多代追加式日志，旧条目未更新，如“化学：可匹配题数仍为 0”“目标差距：当前可匹配题数 76 道”等已被后续条目覆盖的过期描述。

### 3.3 PENDING.md 发现（与语文无关，交 v9.10 Lane A 清理）

- **“待结构化（170 套）”小标题过期**：标题写 170 套，实测待结构化清单 168 套（v9.8 新增 2 套后标题未同步减 2）。
- **批次 2 清单疑似重复条目**：“2024 浙江化学”与“2024 浙江卷化学”并列两条（同年同省同科），疑似重复列入或 1 月/6 月卷未作区分。

## 4. 红线遵守情况

- 未发任何 IPA/APK；18 道三电荷题未碰；v8.3 文件未碰；`artifacts/` 未碰；无付费、无账单操作。
- 本线动手清理：**0 处**（无 live 残留可清；只新增本报告文件，未改任何源码/数据）。

## 5. 本报告与 v9.7 报告的差异说明

- v9.7 实测（基线 `41190b5`）为 108 个不重复行；本次实测（基线 `0b60502`）为 237 行。差额主因：①本次计入 `V97-NO-CHINESE-REVIEW.md` 报告自身 121 行（v9.7 当时该文件尚不存在）；②三镜像重复计数（英语卷正文 26 条 × 3 份 = 78 行）；③ `mock-papers/README.md` 版本日志新增 2 行、`PAPERS-MOCK-REPORT.md` 计数口径差异 1 行。无任何新增 live 残留。
