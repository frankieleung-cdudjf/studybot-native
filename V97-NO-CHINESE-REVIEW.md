# StudyBot v9.7 Lane 5：语文零残留复核报告

- 复核分支：`v97-no-chinese-check`（基于 `origin/main` = `41190b5`，v9.6 final）
- 复核日期：2026-12-11
- 结论：**live 残留 0，通过。** 全库无任何语文索引条目、数据文件、匹配池条目、演练入口、科目计数或 UI 文案残留。
- 本线动手清理：**0 处**（无 live 残留可清；未改任何文件，只新增本报告）。

## 1. grep 方法与命中总数

```sh
grep -rn --exclude-dir=.git '语文' .          # 28 行
grep -rni --exclude-dir=.git 'chinese' .      # 84 行
grep -rn --exclude-dir=.git -i -E '语文|chinese' .  # 108 个不重复行（4 行同时含两词）
find . -iname '*chinese*' -o -name '*语文*'    # 0 个文件
```

| 关键词 | 行数 | 分布 |
|---|---|---|
| 语文 | 28 | 历史报告/日志 22 行（PAPERS-MOCK-REPORT.md 15、PENDING.md 4、mock-papers/README.md 3）+ 英语卷解析文本 6 行（2024-quanguojiajuan-english.json ×3 镜像，各 2 行） |
| chinese（不分大小写） | 84 | 英语卷正文内容 75 行 + 历史报告文件名 4 行 + 安卓中文 OCR 依赖/代码 4 行 + 拍照解题 lane 文档 1 行 |
| 合计不重复行 | 108 | 见附录 |

补充核查（均为 0 命中）：`yuwen`、`语文学科`、`语文题库`、`语文科目`；`"subject": "...chinese..."`；`"paperId": "...chinese..."`；`七科` / `7 科` / `7 subjects`（全库文本文件，不含 artifacts）。

## 2. 逐项判定

### 2.1 历史日志 —— 保留（审计追溯），共 26 行

| 文件 | 行 | 内容要点 | 判定 |
|---|---|---|---|
| `shared-data/papers-structured/PAPERS-MOCK-REPORT.md` | 1, 3, 13–15, 19, 23, 29, 33, 35, 39, 44, 49, 56–57, 61–63（15 行 语文 + 4 行 chinese） | v9.3 Lane C 历史报告：语文套卷分值复核与入库记录；第 3 行已有明确作废声明：「语文删除令作废声明……本报告中涉及语文套卷的条目均已作废，仅作历史追溯」；61–63 行的 `*-chinese.json` 文件名均为已删除文件的历史提及 | 历史，保留 |
| `shared-data/papers-structured/PENDING.md` | 3, 261–263（4 行；任务简述称 3 行，实测为 4 行） | 第 3 行为 2026-12-11 滚动更新日志，含语文套卷入库记录与删除记录：「按用户语文删除令移除全部语文套卷 11 套 / 252 题……真题目标由 243 套减为 227 套（6 科）；已结构化 52 套 / 1473 题；剩余 175 套」；261–263 行为 v9.3 批次旧注 | 历史，保留 |
| `shared-data/mock-papers/README.md` | 31–33（3 行） | 版本更新日志：v9.5/v9.6-merge 旧计数含语文，第 33 行（v9.6 Lane 7）即删除记录：「按用户指令删除语文全部条目（模拟卷 6 套，其中结构化 2 套 44 题；搜索库 6 条）；当前累计 20 套、结构化 8 套 165 题（数学 12、英语 83、物理 18、生物 11、地理 35、化学 6）」 | 历史，保留 |

计数自洽复核：PENDING.md「243→227 套」差 16 套 = 已结构化删除 11 套 + 待结构化清单中删除 5 套（报告第 56 行提及的 2026 I/II 卷语文、2023 II 卷语文等正在待办清单中）；结构化 63−11=52 套、1725−252=1473 题、剩余 180−5=175 套，全部吻合。待结构化清单本身已无语文条目（全文件仅上述 4 行含语文）。

### 2.2 英语科目正文内容 —— 非残留，保留，共 81 行

英语真题/模拟卷题干、解析、范文中的 `Chinese` / `China` / `语文` 属于英语学科内容本身，与语文科目无关：

- `语文` 6 行：`shared-data/papers-structured/2024-quanguojiajuan-english.json` 第 589、610 行（及 iOS/Android 两镜像），解析文本「和家庭教师一起上语文课」是对英语题干 `having Chinese [lessons]` 的中文释义。
- `chinese` 75 行：9 个英语卷文件（shared-data）及其 iOS/Android 镜像中的题干/解析/答案，如 `A young Chinese man ___ me on the train`、`practice my Chinese`、`Chinese cultural elements`、`Chinese opera` 等；另 2 行为英语作文范文答案中的 `Chinese transport` / `my name ... Chinese teacher`。逐行核查：无一行为 `subject` / `paperId` / 索引字段，全部为试题正文。
- 涉及文件：`2023-newgaokao1-english.json`、`2023-newgaokao2-english.json`、`2024-newgaokao2-english.json`、`2024-quanguojiajuan-english.json`、`2024-zhejiang1-english.json`、`2025-newgaokao1-english.json`、`2025-newgaokao2-english.json`、`2026-newgaokao1-english.json`、`2023-hd2-english.json`（模拟卷）。

### 2.3 中文 OCR 依赖 —— 非残留，保留，共 5 行

| 文件 | 行 | 说明 |
|---|---|---|
| `android/app/build.gradle.kts` | 78 | `com.google.mlkit:text-recognition-chinese:16.0.0`：拍照解题的中文字符 OCR 引擎。各科试卷题面均为中文，删之则拍照解题无法识别任何中文题目，与语文科目无关 |
| `android/app/src/main/java/com/tifen/review/data/PhotoSolveService.kt` | 19, 129 | `ChineseTextRecognizerOptions` 引入与使用，同上 |
| `android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolTest.kt` | 147 | 测试名 `errorMessages_areUserFacingChinese`：断言报错信息面向中文用户，与科目无关 |
| `docs-v96-photosolve-lane5.md` | 28 | v9.6 拍照解题 lane 文档对上述依赖的记录 |

### 2.4 二进制构建产物 —— 非 live 源码，不动

`artifacts/` 下 v9.1–v9.3 时期的旧 IPA/APK 二进制文件 grep 命中 `chinese`（内含英语卷内容与 ML Kit 库字符串）。属已生成的旧包，非 live 清单；按红线不发包、不动，本次不处理，随 v9.7 最终版构建自然取代。

## 3. live 清单复核（逐项为 0）

| 检查项 | 方法 | 结果 |
|---|---|---|
| 索引条目 | `shared-data/papers-structured/index.json`（52 套 / 1473 题）、`shared-data/mock-papers/index.json`（20 套 / 165 题）、`shared-data/papers-index.json`（467 条）及 iOS/Android 全部镜像：`subject` 字段分布 | 仅 6 科：数英物化生地；语文 0。结构化索引科目：物理 22、数学 18、英语 12；模拟卷 perSubject：数学 4、英语 3、物理 2、化学 5、生物 3、地理 3；搜索索引 467 条：物理 286、化学 48、数学 40、地理 34、生物 31、英语 28 |
| 数据文件 | `find` 含 `chinese` / `语文` 的文件名 | 0 个；v9.6 Lane 7 提交 `6cba150` 已删 11 套结构化语文卷 + 2 套结构化模拟语文卷（× shared-data / iOS / Android 三镜像），另清搜索库 6 条 |
| 匹配池 | `ios/StudyBot/MockMatching.swift` 按 `paper.subject` 动态汇总，无硬编码科目；`Stores.swift` 匹配池同样取自数据 | 无语文来源数据可入池，0 |
| 演练入口 | iOS `SearchViews.swift` / `Stores.swift`、安卓 `SearchScreen.kt` / `Repository.kt`：科目筛选取自索引数据 | 无语文入口，0 |
| 科目计数 | `Stores.swift:27 subjectOrder = ["physics", "math", "chem", "bio", "geo"]`；安卓 `DemoScreen.kt:243`、`HomeScreen.kt:425-431` 同为 5 科映射（复习系统 5 科；英语仅试卷库）；全库无 `七科/7科/7 subjects` | 语文 0；未发现以 7 科计数的残留常量 |
| UI 文案 / 代码 | Swift + Kotlin 全库 grep 语文 | 0 行 |
| 18 道三电荷题 | 未触碰相关数据（本线未改任何数据文件） | 不受影响 |

## 4. 清理结果

- 本线动手清理条目：**0**。复核未发现任何 live 残留，无文件需要修改。
- 未改 Lane 1/2 正在修改的两个索引文件：经核查，`shared-data/papers-structured/index.json` 与 `shared-data/mock-papers/index.json` 中**本来就没有语文残留**（见第 3 节），故**合入时无待处理语文残留**，无需 Lane 1/2 额外处理。
- 未动 v8.3 文件、未发 IPA/APK、无付费操作。

## 5. 附录：108 行 grep 命中清单（内容截断至 160 字符）

> 原始完整输出行过长（个别单行 JSON 超 10 万字符），此处每行截断至 160 字符；行号与文件准确。`语文` 原始 28 行、`chinese` 原始 84 行，4 行同时含两词，故不重复行 108。截断导致个别行的关键词落在 160 字符之外，附录内 `grep -c` 会低于原始计数，以第 1 节原始计数为准。

```
./shared-data/papers-structured/2024-zhejiang1-english.json:524: "stem": "A young Chinese man ___ me on the train.",
./shared-data/papers-structured/2024-zhejiang1-english.json:547: "stem": "My ___ friend spoke virtually no English, so I happily took the 24 to practice my Chinese.",
./shared-data/papers-structured/2024-zhejiang1-english.json:570: "stem": "My 23 friend spoke virtually no English, so I happily took the ___ to practice my Chinese.",
./shared-data/papers-structured/2024-newgaokao2-english.json:840: "stem": "阅读下面短文, 在空白处填入 1 个适当的单词或括号内单词的正确形式。 Chinese cultural elements commemorating (纪念) Tang Xianzu, ___ is known as “the Shakespeare of Asia,” add an i
./shared-data/papers-structured/2024-newgaokao2-english.json:984: "stem": "___ (recall)watching a Chinese opera version of Shakespeare’s play Richard III in Shanghai and meeting Chinese actors who came to Stratford a few
./shared-data/papers-structured/2024-newgaokao2-english.json:1002: "stem": "___ (recall)watching a Chinese opera version of Shakespeare’s play Richard III in Shanghai and meeting Chinese actors who came to Stratford a few
./shared-data/papers-structured/2024-newgaokao2-english.json:1005: "analysis": "参考答案：and。句意：回忆起几年前在上海观看莎士比亚戏剧《理查三世》的中国版，并遇见前来斯特拉特福德表演《牡丹亭》 部分片段的中国演员时，Edmondson 说：“听到中文，看到汤显祖的戏剧是如何被表演的，非常激动人心。”空前“hear the Chinese language”
./shared-data/papers-structured/2025-newgaokao2-english.json:840: "stem": "Yet now, I live in the countryside of Zhejiang, China with my Chinese husband and his family, ___ bamboo and tea bushes (灌木) grow wild in the mou
./shared-data/papers-structured/2025-newgaokao2-english.json:858: "stem": "Yet now, I live in the countryside of Zhejiang, China with my Chinese husband and his family, ___ bamboo and tea bushes (灌木) grow wild in the mou
./shared-data/papers-structured/2025-newgaokao2-english.json:1038: "stem": "阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。 “What is your name? ” is a question most frequently asked when people meet for the first time. But for me,
./shared-data/papers-structured/2025-newgaokao2-english.json:1040: "answer": "In a class discussion, I was invited to explain the meaning of my name. Standing up, I felt a mix of nervousness and excitement. “My name, Qiuy
./shared-data/papers-structured/2024-quanguojiajuan-english.json:526: "analysis": "句意：她没有机会上学。根据下文“The only opportunity she could seize to study was when her brother was having Chinese lessons with the family tutor”可推知，祖母生活的
./shared-data/papers-structured/2024-quanguojiajuan-english.json:581: "stem": "The only opportunity she could seize to ___27___ was when her brother was having Chinese lessons with the family tutor.（见原卷短文）",
./shared-data/papers-structured/2024-quanguojiajuan-english.json:589: "analysis": "句意：她唯一能抓住的学习机会是当她的哥哥和家庭教师一起上语文课的时候。根据上文“She did not have a chance to go to school”以及下文“with the family tutor”可推知，此处指祖母不被允许上学，自己找机会学习。",
./shared-data/papers-structured/2024-quanguojiajuan-english.json:602: "stem": "The only opportunity she could seize to study was when her brother was having Chinese ___28___ with the family tutor.（见原卷短文）",
./shared-data/papers-structured/2024-quanguojiajuan-english.json:610: "analysis": "句意：她唯一能抓住的学习机会是当她的哥哥和家庭教师一起上语文课的时候。根据上文“having Chinese”以及下文“with the family tutor”可推知，此处指祖母的哥哥和家庭教师一起上语文课。",
./shared-data/papers-structured/2024-quanguojiajuan-english.json:631: "analysis": "句意：她会安静地坐在长长的餐桌的另一端，仔细地听着。根据上文“The only opportunity she could seize to study was when her brother was having Chinese lessons with the family
./shared-data/papers-structured/2024-quanguojiajuan-english.json:644: "stem": "This training taught her to read and write her Chinese upside down — a skill that has turned out to be quite ___30___, especially whenever we sha
./shared-data/papers-structured/2024-quanguojiajuan-english.json:652: "analysis": "句意：这项训练教会了她把中文倒过来读和写——这项技能被证明是非常实用的，尤其是当我们分享报纸的时候。根据上文“This training taught her to read and write her Chinese upside down”以及下文“especially whe
./shared-data/papers-structured/2024-quanguojiajuan-english.json:1051: "stem": "英语课要求做课堂展示，请你根据所给图片，以 Development of Transport in China 为题写一篇发言稿。注意：1. 词数 100 左右；2. 题目和首句已为你写好。Development of Transport in China. From the vehicl
./shared-data/papers-structured/2024-quanguojiajuan-english.json:1053: "answer": "参考范文：Development of Transport in China. From the vehicle of horses to today's convenient transport, Chinese transport has seen enormous develop
./shared-data/papers-structured/2023-newgaokao1-english.json:1280: "stem": "Xiao long bao (soup dumplings) those amazing constructions of delicate dumpling wrappers, encasing hot, ___ (taste) soup and sweet, fresh meat, a
./shared-data/papers-structured/2023-newgaokao2-english.json:1348: "stem": "They talk to the flood of international tourists and to ___ (visit) Chinese zookeepers who often come to check on the pandas, which are on loan f
./shared-data/papers-structured/2025-newgaokao1-english.json:1280: "stem": "An exhibition at the Jiushi Art Museum in Shanghai is featuring artwork inspired by Go, or weiqi in Chinese, ___ originated in China more than 4,
./shared-data/papers-structured/2026-newgaokao1-english.json:1280: "stem": "It is also common for them ___ (hold) on traditional Chinese holidays such as the Spring Festival, also known as the Chinese New Year, and Mid-Au
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:1: # StudyBot v9.3 Lane C 报告：真题继续结构化 + 模拟卷 Batch 2 + 2024 II 语文分值复核
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:3: > 【2026-12-11 语文删除令作废声明】按用户指令，语文已从真题库全部删除（本报告中涉及语文套卷的条目均已作废，仅作历史追溯；模拟卷语文文件另由模拟卷 lane 处理）。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:13: | 2025 新高考I卷语文 | 23 | 150 | 12 / 11 | 语言文字运用分值据教师版核实（18:4, 19:3, 20:3, 21:4, 22:4） |
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:14: | 2025 新高考II卷语文 | 23 | 150 | 12 / 11 | 语言文字运用分值据权威解析页核实（18:3, 19:3, 20:3, 21:3, 22:6）；阅读 III Q13/Q14 拆分 5/6 为流传教师版拆分，未见官方逐题表 |
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:15: | 2024 全国甲卷语文 | 22 | 150 | 13 / 9 | 语言文字运用 Q18 5 / Q20 3 为通行拆分，已在 answerNote 标注待官方逐题表复核；作文范文为节录 |
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:19: 分科小计：语文 3 套 / 68 题；英语 1 套 / 52 题；物理 1 套 / 20 题；数学 0（走图片 OCR 线，本线未碰）。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:23: 校验：`validate_v93.py`（题号连续唯一、分值和 = 总分、选项/答案格式）对 7 个文件（含修正后的 2024 II 语文与模拟卷海淀语文）**0 错误**。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:29: | 2024 年北京市海淀区高三语文模拟卷（一模） | 语文 | 22 | 已结构化（`2024-haidian-chinese.json`），试卷与参考答案合刊，逐题分值齐全；各节分值 18/28/20/18/66 核对无误 |
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:33: 累计：模拟卷 11 套 / 30 题 → **14 套 / 52 题**（语文 22、数学 12、物理 18；英语、化学、生物、地理可匹配题数仍为 0）。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:35: 与 5000 道/科目标的差距：语文 4978、数学 4988、英语 5000、物理 4982、化学 5000、生物 5000、地理 5000（合计 52 / 35000，约 0.15%）。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:39: ## 3. 2024 II 语文 Q18–22 分值复核：已修正（原推断值有误）
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:44: - 2024 新高考II卷语文试卷节标题：三、语言文字运用（20分）；（一）语言文字运用Ⅰ（本题共2小题，9分）；（二）语言文字运用Ⅱ（本题共3小题，11分）。5+4=9、4+4+3=11，与修正值吻合。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:49: 同源待复核：2024 新高考I卷语文 Q18–22（5/2/4/4/3）与同一学术表一致，暂按原值；2024 全国甲卷语文 Q18 5 / Q20 3 拆分仍待官方逐题表复核；2024 上海卷物理文本层仅 11,820 字节，疑似不完整，结构化前须先核对页数与题量。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:56: - 扫描版需 OCR 的套卷（2026 II卷英语、2026 I卷语文、2023 II卷语文等）：本机无 tesseract，未硬拆，仍在 PENDING.md 待结构化清单中。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:57: - 2024 II 语文 Q18–22 原推断值：已按复核结论修正，不再作为官方分值使用。
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:61: - 新增：`shared-data/papers-structured/2025-newgaokao1-chinese.json`、`2025-newgaokao2-chinese.json`、`2024-quanguojiajuan-chinese.json`、`2024-quanguojiajuan-english
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:62: - 新增：`shared-data/mock-papers/2024-haidian-chinese.json`；更新：`shared-data/mock-papers/index.json`
./shared-data/papers-structured/PAPERS-MOCK-REPORT.md:63: - 更新：`shared-data/papers-structured/PENDING.md`、`shared-data/papers-structured/2024-newgaokao2-chinese.json`（分值修正）
./shared-data/papers-structured/PENDING.md:3: 生成日期：2026-12-11（2026-12-11 v9.4 Lane C 更新：物理新增 5 套（2024/2025/2026 浙江、2024/2025 江苏）共 87 题。2026-12-11 v9.5 Lane 3 更新：新增 2023 新高考I卷英语 67 题。2026-12-11 v9.5 Lane 3 更
./shared-data/papers-structured/PENDING.md:261: - 本批新增 5 套 / 140 题：语文 3 套（2025 I/II、2024 全国甲卷）68 题，英语 1 套（2024 全国甲卷，52 题，不含听力） ，物理 1 套（2024 北京，20 题）。校验脚本（题号连续唯一、分值和 = 总分、选项/答案格式）0 错误。
./shared-data/papers-structured/PENDING.md:262: - 2024 新高考II卷语文分值复核完成：语言文字运用 Q18–22 由推断值 4/3/4/4/3 修正为 5/4/4/4/3（节 20 分，Ⅰ 9 分、Ⅱ 11 分）；同轮发现文言文阅读原计 22 分与官方节标题“文言文阅读（本题共5小题，20分）”不符，Q14 由 5 分修正为 3 分；修正后总分仍 150 分。
./shared-data/papers-structured/PENDING.md:263: - 待核查：2024 上海卷物理文本层仅 11,820 字节，疑似不完整，结构化前须先核对页数与题量；2024 新高考I卷语文 Q18 5 / Q20 3 分值拆分与本批 II 卷同源，暂按原值，待下轮复核。
./shared-data/mock-papers/2023-hd2-english.json:1: {"answerNote":"答案为据原卷试题文本逐题核对：完形填空 1-10、语法填空 11-20、阅读理解 21-34、七选五 35-39 共 39 道客观题均据题干与原文语境核对；未找到本卷官方答案文件（book118 试下载仅含试题前半部分、无答案解析页，菁优网原题页不含答案），客观题答案为据题核对结果，非官方
./shared-data/mock-papers/README.md:31: - v9.5-mock（2026-12-11）：累计 18 套、结构化 6 套 98 题（语文 22、数学 12、物理 18、生物 11、地理 35、化学 0、英语 0）；本批新增 4 套（2024 海淀一模化学、石景山一模生物、西城一模地理、广州三模生物），结构化新增 46 题（广州三模地理 17、西城一模地理 18
./shared-data/mock-papers/README.md:32: - v9.6-merge（2026-12-11）：合入 v9.4-C-batch3（2026 高三 4 套：石景山一模语文 22 题、海淀查漏补缺英语 44 题结构化）与 v9.5-mock（2024 高三 4 套 + 答案补齐），两边新增套数/题数/perSubject/gaps 全保留、无一丢失；累计 22 套、结
./shared-data/mock-papers/README.md:33: - v9.6 Lane 7（2026-12-11）：按用户指令删除语文全部条目（模拟卷 6 套，其中结构化 2 套 44 题；搜索库 6 条）；当前累计 20 套、结构化 8 套 165 题（数学 12、英语 83、物理 18、生物 11、地理 35、化学 6），搜索库条目 25，直链文件 15 个（去重后）。
./android/app/src/main/java/com/tifen/review/data/PhotoSolveService.kt:19: import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
./android/app/src/main/java/com/tifen/review/data/PhotoSolveService.kt:129: ChineseTextRecognizerOptions.Builder().build())
./android/app/src/main/assets/papers-structured/2024-zhejiang1-english.json:524: "stem": "A young Chinese man ___ me on the train.",
./android/app/src/main/assets/papers-structured/2024-zhejiang1-english.json:547: "stem": "My ___ friend spoke virtually no English, so I happily took the 24 to practice my Chinese.",
./android/app/src/main/assets/papers-structured/2024-zhejiang1-english.json:570: "stem": "My 23 friend spoke virtually no English, so I happily took the ___ to practice my Chinese.",
./android/app/src/main/assets/papers-structured/2024-newgaokao2-english.json:840: "stem": "阅读下面短文, 在空白处填入 1 个适当的单词或括号内单词的正确形式。 Chinese cultural elements commemorating (纪念) Tang Xianzu, ___ is known as “the Shakespeare of Asia,” add an i
./android/app/src/main/assets/papers-structured/2024-newgaokao2-english.json:984: "stem": "___ (recall)watching a Chinese opera version of Shakespeare’s play Richard III in Shanghai and meeting Chinese actors who came to Stratford a few
./android/app/src/main/assets/papers-structured/2024-newgaokao2-english.json:1002: "stem": "___ (recall)watching a Chinese opera version of Shakespeare’s play Richard III in Shanghai and meeting Chinese actors who came to Stratford a few
./android/app/src/main/assets/papers-structured/2024-newgaokao2-english.json:1005: "analysis": "参考答案：and。句意：回忆起几年前在上海观看莎士比亚戏剧《理查三世》的中国版，并遇见前来斯特拉特福德表演《牡丹亭》 部分片段的中国演员时，Edmondson 说：“听到中文，看到汤显祖的戏剧是如何被表演的，非常激动人心。”空前“hear the Chinese language”
./android/app/src/main/assets/papers-structured/2025-newgaokao2-english.json:840: "stem": "Yet now, I live in the countryside of Zhejiang, China with my Chinese husband and his family, ___ bamboo and tea bushes (灌木) grow wild in the mou
./android/app/src/main/assets/papers-structured/2025-newgaokao2-english.json:858: "stem": "Yet now, I live in the countryside of Zhejiang, China with my Chinese husband and his family, ___ bamboo and tea bushes (灌木) grow wild in the mou
./android/app/src/main/assets/papers-structured/2025-newgaokao2-english.json:1038: "stem": "阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。 “What is your name? ” is a question most frequently asked when people meet for the first time. But for me,
./android/app/src/main/assets/papers-structured/2025-newgaokao2-english.json:1040: "answer": "In a class discussion, I was invited to explain the meaning of my name. Standing up, I felt a mix of nervousness and excitement. “My name, Qiuy
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:526: "analysis": "句意：她没有机会上学。根据下文“The only opportunity she could seize to study was when her brother was having Chinese lessons with the family tutor”可推知，祖母生活的
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:581: "stem": "The only opportunity she could seize to ___27___ was when her brother was having Chinese lessons with the family tutor.（见原卷短文）",
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:589: "analysis": "句意：她唯一能抓住的学习机会是当她的哥哥和家庭教师一起上语文课的时候。根据上文“She did not have a chance to go to school”以及下文“with the family tutor”可推知，此处指祖母不被允许上学，自己找机会学习。",
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:602: "stem": "The only opportunity she could seize to study was when her brother was having Chinese ___28___ with the family tutor.（见原卷短文）",
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:610: "analysis": "句意：她唯一能抓住的学习机会是当她的哥哥和家庭教师一起上语文课的时候。根据上文“having Chinese”以及下文“with the family tutor”可推知，此处指祖母的哥哥和家庭教师一起上语文课。",
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:631: "analysis": "句意：她会安静地坐在长长的餐桌的另一端，仔细地听着。根据上文“The only opportunity she could seize to study was when her brother was having Chinese lessons with the family
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:644: "stem": "This training taught her to read and write her Chinese upside down — a skill that has turned out to be quite ___30___, especially whenever we sha
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:652: "analysis": "句意：这项训练教会了她把中文倒过来读和写——这项技能被证明是非常实用的，尤其是当我们分享报纸的时候。根据上文“This training taught her to read and write her Chinese upside down”以及下文“especially whe
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:1051: "stem": "英语课要求做课堂展示，请你根据所给图片，以 Development of Transport in China 为题写一篇发言稿。注意：1. 词数 100 左右；2. 题目和首句已为你写好。Development of Transport in China. From the vehicl
./android/app/src/main/assets/papers-structured/2024-quanguojiajuan-english.json:1053: "answer": "参考范文：Development of Transport in China. From the vehicle of horses to today's convenient transport, Chinese transport has seen enormous develop
./android/app/src/main/assets/papers-structured/2023-newgaokao1-english.json:1280: "stem": "Xiao long bao (soup dumplings) those amazing constructions of delicate dumpling wrappers, encasing hot, ___ (taste) soup and sweet, fresh meat, a
./android/app/src/main/assets/papers-structured/2023-newgaokao2-english.json:1348: "stem": "They talk to the flood of international tourists and to ___ (visit) Chinese zookeepers who often come to check on the pandas, which are on loan f
./android/app/src/main/assets/papers-structured/2025-newgaokao1-english.json:1280: "stem": "An exhibition at the Jiushi Art Museum in Shanghai is featuring artwork inspired by Go, or weiqi in Chinese, ___ originated in China more than 4,
./android/app/src/main/assets/papers-structured/2026-newgaokao1-english.json:1280: "stem": "It is also common for them ___ (hold) on traditional Chinese holidays such as the Spring Festival, also known as the Chinese New Year, and Mid-Au
./android/app/src/main/assets/mock-papers/2023-hd2-english.json:1: {"answerNote":"答案为据原卷试题文本逐题核对：完形填空 1-10、语法填空 11-20、阅读理解 21-34、七选五 35-39 共 39 道客观题均据题干与原文语境核对；未找到本卷官方答案文件（book118 试下载仅含试题前半部分、无答案解析页，菁优网原题页不含答案），客观题答案为据题核对结果，非官方
./android/app/src/test/java/com/tifen/review/data/PhotoSolveProtocolTest.kt:147: fun errorMessages_areUserFacingChinese() {
./android/app/build.gradle.kts:78: implementation("com.google.mlkit:text-recognition-chinese:16.0.0")
./ios/StudyBot/Resources/papers-structured/2024-zhejiang1-english.json:524: "stem": "A young Chinese man ___ me on the train.",
./ios/StudyBot/Resources/papers-structured/2024-zhejiang1-english.json:547: "stem": "My ___ friend spoke virtually no English, so I happily took the 24 to practice my Chinese.",
./ios/StudyBot/Resources/papers-structured/2024-zhejiang1-english.json:570: "stem": "My 23 friend spoke virtually no English, so I happily took the ___ to practice my Chinese.",
./ios/StudyBot/Resources/papers-structured/2024-newgaokao2-english.json:840: "stem": "阅读下面短文, 在空白处填入 1 个适当的单词或括号内单词的正确形式。 Chinese cultural elements commemorating (纪念) Tang Xianzu, ___ is known as “the Shakespeare of Asia,” add an i
./ios/StudyBot/Resources/papers-structured/2024-newgaokao2-english.json:984: "stem": "___ (recall)watching a Chinese opera version of Shakespeare’s play Richard III in Shanghai and meeting Chinese actors who came to Stratford a few
./ios/StudyBot/Resources/papers-structured/2024-newgaokao2-english.json:1002: "stem": "___ (recall)watching a Chinese opera version of Shakespeare’s play Richard III in Shanghai and meeting Chinese actors who came to Stratford a few
./ios/StudyBot/Resources/papers-structured/2024-newgaokao2-english.json:1005: "analysis": "参考答案：and。句意：回忆起几年前在上海观看莎士比亚戏剧《理查三世》的中国版，并遇见前来斯特拉特福德表演《牡丹亭》 部分片段的中国演员时，Edmondson 说：“听到中文，看到汤显祖的戏剧是如何被表演的，非常激动人心。”空前“hear the Chinese language”
./ios/StudyBot/Resources/papers-structured/2025-newgaokao2-english.json:840: "stem": "Yet now, I live in the countryside of Zhejiang, China with my Chinese husband and his family, ___ bamboo and tea bushes (灌木) grow wild in the mou
./ios/StudyBot/Resources/papers-structured/2025-newgaokao2-english.json:858: "stem": "Yet now, I live in the countryside of Zhejiang, China with my Chinese husband and his family, ___ bamboo and tea bushes (灌木) grow wild in the mou
./ios/StudyBot/Resources/papers-structured/2025-newgaokao2-english.json:1038: "stem": "阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。 “What is your name? ” is a question most frequently asked when people meet for the first time. But for me,
./ios/StudyBot/Resources/papers-structured/2025-newgaokao2-english.json:1040: "answer": "In a class discussion, I was invited to explain the meaning of my name. Standing up, I felt a mix of nervousness and excitement. “My name, Qiuy
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:526: "analysis": "句意：她没有机会上学。根据下文“The only opportunity she could seize to study was when her brother was having Chinese lessons with the family tutor”可推知，祖母生活的
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:581: "stem": "The only opportunity she could seize to ___27___ was when her brother was having Chinese lessons with the family tutor.（见原卷短文）",
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:589: "analysis": "句意：她唯一能抓住的学习机会是当她的哥哥和家庭教师一起上语文课的时候。根据上文“She did not have a chance to go to school”以及下文“with the family tutor”可推知，此处指祖母不被允许上学，自己找机会学习。",
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:602: "stem": "The only opportunity she could seize to study was when her brother was having Chinese ___28___ with the family tutor.（见原卷短文）",
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:610: "analysis": "句意：她唯一能抓住的学习机会是当她的哥哥和家庭教师一起上语文课的时候。根据上文“having Chinese”以及下文“with the family tutor”可推知，此处指祖母的哥哥和家庭教师一起上语文课。",
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:631: "analysis": "句意：她会安静地坐在长长的餐桌的另一端，仔细地听着。根据上文“The only opportunity she could seize to study was when her brother was having Chinese lessons with the family
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:644: "stem": "This training taught her to read and write her Chinese upside down — a skill that has turned out to be quite ___30___, especially whenever we sha
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:652: "analysis": "句意：这项训练教会了她把中文倒过来读和写——这项技能被证明是非常实用的，尤其是当我们分享报纸的时候。根据上文“This training taught her to read and write her Chinese upside down”以及下文“especially whe
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:1051: "stem": "英语课要求做课堂展示，请你根据所给图片，以 Development of Transport in China 为题写一篇发言稿。注意：1. 词数 100 左右；2. 题目和首句已为你写好。Development of Transport in China. From the vehicl
./ios/StudyBot/Resources/papers-structured/2024-quanguojiajuan-english.json:1053: "answer": "参考范文：Development of Transport in China. From the vehicle of horses to today's convenient transport, Chinese transport has seen enormous develop
./ios/StudyBot/Resources/papers-structured/2023-newgaokao1-english.json:1280: "stem": "Xiao long bao (soup dumplings) those amazing constructions of delicate dumpling wrappers, encasing hot, ___ (taste) soup and sweet, fresh meat, a
./ios/StudyBot/Resources/papers-structured/2023-newgaokao2-english.json:1348: "stem": "They talk to the flood of international tourists and to ___ (visit) Chinese zookeepers who often come to check on the pandas, which are on loan f
./ios/StudyBot/Resources/papers-structured/2025-newgaokao1-english.json:1280: "stem": "An exhibition at the Jiushi Art Museum in Shanghai is featuring artwork inspired by Go, or weiqi in Chinese, ___ originated in China more than 4,
./ios/StudyBot/Resources/papers-structured/2026-newgaokao1-english.json:1280: "stem": "It is also common for them ___ (hold) on traditional Chinese holidays such as the Spring Festival, also known as the Chinese New Year, and Mid-Au
./ios/StudyBot/Resources/mock-papers/2023-hd2-english.json:1: {"answerNote":"答案为据原卷试题文本逐题核对：完形填空 1-10、语法填空 11-20、阅读理解 21-34、七选五 35-39 共 39 道客观题均据题干与原文语境核对；未找到本卷官方答案文件（book118 试下载仅含试题前半部分、无答案解析页，菁优网原题页不含答案），客观题答案为据题核对结果，非官方
./docs-v96-photosolve-lane5.md:28: - **安卓 `build.gradle.kts`**：新增 `com.google.mlkit:text-recognition-chinese:16.0.0`（本机 OCR）与 `testImplementation("junit:junit:4.13.2")`。
```
