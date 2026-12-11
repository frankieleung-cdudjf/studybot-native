# StudyBot v9.23 Lane B：语文零残留复核报告

- 基线：`origin/main = 99ecf9a7`（v9.22 已合入）。分支 `v923-intake`
- 范围：只读复核 + 本报告文件；未改任何数据与代码；18 道三电荷题、v8.3（`app/`）均未动
- 结论：语文 live 残留 **0**（全库 650 行命中逐项分类，与 v9.22 的 596 行差额 +54 行全部可解释）

## 1. 命令与总数

命令：`grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`；
`find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print`。
命中 **650 行，全部已分类，live 残留 0**。与 v9.22 的 596 行差额 **+54 行，逐项可解释，无任何新增 live 残留**。

## 2. 分类表

| # | 类别 | 行数 | 说明 |
|---|---|---|---|
| 1 | 复核报告自身引用 | 380 | `V97/V99-NO-CHINESE-REVIEW.md`（121/22）、`V911/V913/V912/V915/V916/V917/V918/V919/V920/V921/V922-REVIEW.md`（24/21/17/16/15/16/16/16/16/16/17）、`V922-FIX-REVIEW.md`（2）、`V922-MOCK-REVIEW.md`（1）、`V914-NO-CHINESE-REVIEW.md`（32）、`V99/V910/V914-TRUE3D-REVIEW.md`（3/2/1）、`docs-v921-fix-laneA.md`（3）、`docs-v923-true3d-review.md`（1）等历史报告正文（“语文删除”“语文零残留”等措辞），元数据 |
| 2 | 英语真题内容 | 78 | 英语试卷题干与解析中的 `Chinese`（如“Chinese lessons”“Chinese opera”）及中文翻译“上语文课”（2024 全国甲卷英语阅读理解解析，系对英文原句 `having Chinese lessons` 的翻译），均属英语学科内容本身，三镜像同数 |
| 3 | 模拟卷数据 | 129 | 模拟卷 `index.json` 三镜像各 12 行（批次说明与版本日志中的“语文零新增”删除声明）+ 31 套模拟卷数据文件三镜像各 1 行（`answerNote` 中的“语文零新增（已彻底删除，本线只做 5 科/6 科）”）；英语模拟卷题干中的 `Chinese` 亦属英语内容本身 |
| 4 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REVIEW.md`（v9.3 Lane C 历史报告，含删除令作废声明与当时已删除的语文套卷记录） |
| 5 | 版本日志（历史） | 22 | `shared-data/mock-papers/README.md`：v9.5–v9.23 版本日志，含语文删除记录与“语文零新增” |
| 6 | 中文 OCR 依赖与测试 | 19 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt`（`ChineseTextRecognizerOptions`，2 行）、测试名含 Chinese（`PhotoSolveProtocolTest.kt`、`PhotoSolveProtocolV910Test.kt`、`PhotoSolveProtocolV915Test.kt`、`PhotoSolveProtocolV916Test.kt`、`PhotoSolveProtocolV919Test.kt`、`PhotoSolveProtocolV920Test.kt`、`PhotoSolveProtocolV921Test.kt`、`PhotoSolveProtocolV922Test.kt`、`PhotoSolveProtocolV923Test.kt` 各 1 行，`PhotoSolveProtocolV917Test.kt` 2 行、`PhotoSolveProtocolV918Test.kt` 3 行，系用户界面语言为中文的断言）、测试注释提及“语文均未动/语文已删除”（`V914/V915/V916/V917/V918Test.kt` 各 1 行）、`docs-v96-photosolve-lane5.md`、`docs-v910-photosolve-laneD.md` 各 1 行；各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 7 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、v9.3 备注节 L330–332（已删除语文套卷的分值复核旧注）；待结构化清单内无任何语文条目 |

合计：380 + 78 + 129 + 18 + 22 + 19 + 4 = 650。

差额 +54 行的构成（逐项核对）：`V922-REVIEW.md` 自身 +17 行（该报告写于 v9.22 测量之后，故未计入 596 行）
+ `V922-FIX-REVIEW.md` +2 行 + `V922-MOCK-REPORT.md` +1 行 + `PhotoSolveProtocolV922Test.kt` +1 行
+ `shared-data/mock-papers/README.md` +1 行（v9.22 Lane C 条目）
+ 模拟卷数据文件 +12 行（v9.22 Lane C 新增 4 套模拟卷数据文件，每镜像 +1 行“语文零新增”声明；4×3 = 12）
+ 模拟卷 `index.json` +6 行（每镜像 +2 行：v9.22 Lane C 批次条目与 2024 广州三模生物缺口注记“全科打包 zip（含语文）”）
+ 2023 甲卷英语 +3 行（`2023-jia-english.json`，v9.22 合入后新增，三镜像各 1 行，属英语内容本身）
+ 本轮 v9.23 Lane B 新增：3 套模拟卷数据文件 +9 行（每镜像 +1 行“语文零新增”声明；3×3 = 9）
+ `docs-v923-true3d-review.md` +1 行 + `PhotoSolveProtocolV923Test.kt` +1 行。
合计 17+2+1+1+1+12+6+3+9+1+1 = 54，与 596 → 650 一致。

## 3. 专项核查（live 残留 0 的直接证据）

| # | 检查项 | 结果 |
|---|---|---|
| 8 | 科目字段命中 | 全库 `"subject": "语文"` 字面命中 13 行，全部位于复核报告正文（报告引用该检查模式本身，V911/V913/V99/V912/V915/V916/V917/V918/V919/V920/V921/V922/V914-NO-CHINESE 各 1 行；v9.22 时为 12 行，本轮 +1 行即 `V922-REVIEW.md` 自身），live 文件 0 命中；`yuwen`、`语文学科`、`语文题库`、`语文科目`、`七科` 仅复核报告文件命中，live 文件 0 命中 |
| 9 | 文件名 | `*chinese*` / `*语文*` 文件名 0 个数据文件（命中仅为 `V97/V99-NO-CHINESE-REVIEW.md` 与 `shared-data/papers-structured/V914-NO-CHINESE-REVIEW.md` 三份复核报告文件本身，无语文数据文件） |
| 10 | Swift/Kotlin 源码 | Swift 源码中 `语文` 0 命中；Kotlin 非测试源码命中仅为上表 #6 的 OCR 依赖（`build.gradle.kts`、`PhotoSolveService.kt` 的 `ChineseTextRecognizerOptions`），无语文科目逻辑 |
| 11 | 本轮新增文件 | 7 套新真题物理文件（2023 江苏/河北/浙江/海南/湖北/湖南/福建）`语文`/`Chinese` 0 命中；3 套新模拟卷文件各仅 1 行 `answerNote` 中的“语文零新增”删除声明，无语文题目 |

补充：`shared-data/papers-index.json` 514 条（paper 293 + answer 221），分科物理 291、化学 51、数学 51、地理 45、生物 47、英语 29，
**语文科目条目 0**；其中 mock 条目 72 条（`examType: mock`），与模拟卷 `index.json` 的 `totals.searchIndexEntries: 72` 一致
（v9.22 时 507 条 / mock 65 条；v9.22 Lane C 的 4 套模拟卷 paper 条目使总数 507→511，本轮补入 3 套新模拟卷 paper 条目
`mock-2026-shenzhen2-math-paper`、`mock-2026-zhengzhou-bio-g2-paper`、`mock-2026-hsdfz-bio-g2-paper` 后 511→514，
三镜像已同步；answer 条目 221 未变）。
`shared-data/papers-structured/index.json` 已结构化 142 套 / 2996 题，分科物理 76、数学 18、化学 15、英语 13、地理 11、生物 9，语文 0；
`shared-data/mock-papers/index.json` 66 套，分科数学 14、英语 4、物理 7、化学 8、生物 19、地理 14，语文 0。

## 4. PENDING 一致性复核（顺带）

- `shared-data/papers-structured/index.json`：142 套，各套 `count` 之和 = 2996 = `totalQuestions`，一致。
- `PENDING.md`：标题“已结构化（142 套 / 2996 题）”，头行 v9.23 Lane B 更新“共 226 套；已结构化 142 套 / 2996 题；剩余 84 套”，
  142 + 84 = 226，一致；已结构化清单 bullet 数 142，与标题一致。
- 本轮 PENDING 无需修正（v9.22 修正的记账过期注记未复发）。
- 本分支未合入 main，合入由协调人统一做。
