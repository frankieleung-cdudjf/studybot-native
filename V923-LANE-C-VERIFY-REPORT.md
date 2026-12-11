# StudyBot v9.23 Lane C — 删除后核验报告（执行版）

- 核验基线：origin/main = `d459b2f`（v9.23 final，2026-12-11 20:25 UTC 合入）
- 对照基线：v9.22 `99ecf9a`
- 核验分支：`v923-laneC-verify`（本报告所在分支，只交报告，不发安装包）
- 核验方式：全新 worktree（detached HEAD `d459b2f`），全部计数逐文件实测重算，非凭印象
- 结论：**通过，可交付最终版 IPA/APK（由协调人发包）**。题库零地理残留、五科零误删、复习内容完好、三镜像一致、云端双端编译全绿。
  但有两项必须如实记录（均非 v9.23 新引入，见 §6）：①拍照解题 mock 代码里仍有一则地理 canned 示例答案（仅测试调用，生产流程不可达）；②校验脚本 `check-photosolve-v99.py` 32/33 通过，1 项失败与 v9.22 基线完全相同（既有失败）。

## 1. 题库计数对账（实测，v9.22 → v9.23）

| 库 | v9.22 | v9.23 | 变化 | 与预期是否一致 |
|---|---|---|---|---|
| 真题结构化套数 / 题数 | 135 套 / 2881 题 | 131 套 / 2796 题 | −4 套 / −85 题 | ✓（−11 套地理/200 题，+7 套物理/115 题） |
| 真题分科题数 | 数 377、英 781、物 1091、生 172、化 260、地 200 | 数 377、英 781、物 1206、生 172、化 260、地 0 | 仅物理 +115、地理清零 | ✓ |
| papers-index 条目 | 511 条（地 45） | 469 条（地 0） | −42 条 | ✓（−45 地理 +3 新增：数学 +1、生物 +2） |
| 模拟卷套数 / 结构化 / 题数 | 63 / 55 / 964 题 | 52 / 45 / 845 题 | −11 / −10 / −119 | ✓（−14 地理索引/13 文件/167 题，+3 套/48 题） |
| 模拟卷分科题数 | 数 185、英 176、物 92、化 87、生 257、地 167 | 数 202、英 176、物 92、化 87、生 288、地 0 | 数 +17、生 +31、地 −167 | ✓，与协调人数字逐字一致 |
| 考点匹配池 | 3845 题 | **3641 题** | −204 | ✓（2796 + 845 = 3641；Lane A 3478 + 115 + 48 = 3641） |
| 距 5 科 25000 道目标差 | 24155 道口径待定 | **24155 道** | — | ✓（25000 − 845 = 24155） |
| question-manifest | totalStructured 9115 | totalStructured 9115 | 0 | ✓（8996 习题包 + 119 向量题库，地理本就为 0） |

逐文件核对：
- 删除的真题结构化文件恰为 11 个地理文件：`2023-jia-geography`、`2024-anhui/fujian/gansu/guangdong/guangxi/hubei/hunan/jia/liaoning/shandong-geography`（共 200 题），无其他文件被删。
- 新增的真题结构化文件恰为 7 个 2023 物理文件：福建 16、海南 18、河北 15、湖北 15、湖南 15、江苏 16、浙江 20，共 115 题。
- 删除的模拟卷文件恰为 13 个地理文件（共 167 题）；第 14 个地理索引条目 `mock-2023-chaoyang-geo` 本就仅索引、无结构化文件。新增模拟卷恰为 3 个：`2026-hsdfz-bio-g2`（11 题）、`2026-shenzhen2-math`（17 题）、`2026-zhengzhou-bio-g2`（20 题），共 48 题。
- papers-structured/index.json 的 `count` 字段与各文件实际题数逐一比对，0 不一致；`paperIndexIds` 无悬空（全部存在于 papers-index，id 唯一）。
- papers-index 地理条目 0；mock-papers/index.json 地理条目 0；question-manifest.json 地理 0；vector-bank.json（119 题）全为物理，地理 0。

## 2. 全库 grep 分类（实测）

| 模式 | v9.22 原始行数 | v9.23 原始行数 | 分类结论 |
|---|---|---|---|
| `地理` | 2334 | **413** | 全部已分类，无题库 live 残留（见下） |
| `geography` / `Geography` | 1247 | **16** | 13 行为历史 review 文档，3 行为英语模拟卷短文“Chinese National Geography”（《中国国家地理》） |
| `dili` | 0（简报称 1，实测两版均为 0） | **0** | — |
| `"subject":"地理"` | — | **1 处** | 仅 `PhotoSolveProtocol.kt:412` mock 代码内（见 §6①），数据文件/索引中为 0 |

`地理` 413 行逐类核对（按文件归类，共 68 个文件）：
- 合法保留的复习内容：`review-catalog.json`、`review-lessons.json`、iOS/Android 镜像（地理 64 模块 / 309 考点，见 §3）。
- 他科题干用词（非地理题）：物理 `2023-fujian-physics-q06`“地理南极”；生物 `2024-gansu-biology-q01`“国家地理标志产品”、`q07`“生态地理隔离”、`2024-hebei-biology-q21`“地理隔离”、`2024-liaoning-biology-q08`（鲟类地理分布）；英语 `2025-guangzhou-english` 完形短文“Chinese National Geography”。
- 历史日志原文（未动）：`mock-papers/index.json` 的 `batch` / `gaps` / `excluded` 字段、`mock-papers/README.md`、`PENDING.md`（仅 Lane A 删除注记与记账行）、各版本 `V9xx-REVIEW.md` / `docs-v9xx-*.md`、`V923-GEO-DELETE-REPORT.md`。
- 保留菜单/注释/UI 文案：`HomeScreen.kt:429/434`（geo→地理科目映射）、`Stores.swift:26/32`（科目顺序与 fallback 映射）、`DemoScreen.kt:243`（演示包科目筛选，含地理 2D 包）、`Repository.kt:77`、`True3DView.kt:66`、`True3DViews.swift:12`（注释：地理不在真 3D 范围、保留 2D）。
- 代码级 mock 残留：见 §6①（1 则地理 canned 答案 + 提示词示例中的学科列举）。

## 3. 地理复习内容完好（逐项实测）

- `review-catalog.json`：md5 与 v9.22 完全一致（`ad588f1c…`）；地理模块 64 个（subject `geo`，id 801–864）、23 个章节组；五科模块总数 463 不变。
- `review-lessons.json`：md5 与 v9.22 完全一致（`3de2aef7…`）；总 2503 条；地理考点 309 条（模块 801–864）；抽查 `801-1`、`830-2`、`864-3` 五段式齐全（conclusion / steps / tip / figureSvg / example / pitfall 均非空）。
- `shared-data/demo-packs/demo-geo.json`：在位，md5 与 v9.22 一致（`d5e0d32a…`），16 条 2D 图示包（kind: diagram，含大气环流三圈环流）。
- 复习系统（只读核对，未改任何文件）：
  - CloudBase 线上页（2026-12-11 20:29 UTC 抓取，合入后）：“地理 64 个一级考点模块、309 条二级考点”“物理、数学、化学、生物、地理已上线”，地理必修/选必章节全列，在位。
  - 单文件五科完整版 `高中数理化生地核心提分复习系统-五科完整版.html`：mtime 2026-11-28，未动；“地理”132 处、“大气环流”6 处、“三圈环流”11 处。

## 4. 其他五科零误删与红线项

- 五科题数除 Lane B 新增（物理真题 +115、模拟卷数学 +17/生物 +31）外一题不少（见 §1 分科表）。
- 18 道三电荷题：物理模块 22 的 6 条 lesson（`22-1`–`22-6`）md5 与 v9.22 完全一致（`32ee08cd…`），0 改动。
- v8.3：`99ecf9a..d459b2f` 共 118 个文件变更，全部位于 app-native 数据镜像与 5 个文档/测试文件（`V923-GEO-DELETE-REPORT.md`、`PhotoSolveProtocolV923Test.kt`、`docs-v923-no-chinese-review.md`、`docs-v923-photosolve-laneD.md`、`docs-v923-true3d-review.md`），无 v8.3 相关改动；无冲突标记（`<<<<<<<` / `>>>>>>>` 为 0，`=======` 命中均为 Kotlin 注释分隔线）。
- 不发安装包：本次只交本报告与核验分支 commit，未发 IPA/APK；无付费、无账单操作；无编造题目或答案。

## 5. 三镜像与校验脚本

- 三镜像（shared-data / android assets / iOS Resources）共同文件 md5 **0 不一致**；差异仅为 shared-data 独有的 demo-packs review 文档（不随包发布）与 iOS 端 `vector-bank.json` 的根路径副本（与 `shared-data/questions/vector-bank.json` md5 一致）。
- `shared-data/demo-packs/groove-verify.py`：**全部通过**（能量守恒偏差等 7 项均在允差内）。
- `scripts/check-photosolve-v99.py`：**32 通过 / 1 失败**，与 v9.22 基线实测结果完全相同（见 §6②）。严格说“0 错误”未达成，但该失败为既有失败、与地理删除无关。

## 6. 必须如实记录的两项遗留

### ① 拍照解题 mock 代码中的地理 canned 示例（代码级残留，低风险，需协调人定夺是否清理）

- `android/app/src/main/java/com/tifen/review/data/PhotoSolveProtocol.kt:410–424`（`"地理" -> return """{"question":"读中国东部季风区气候图，判断甲地（华北平原）的气候类型…","subject":"地理",…}"""`）与 `ios/StudyBot/PhotoSolveService.swift:536–550` 同款 canned 内容；另两端提示词模板示例学科列举含地理（`PhotoSolveProtocol.kt:85`、`PhotoSolveService.swift:162` 的 `"学科，如数学/物理/化学/生物/英语/地理"`）。
- 定性：这是一则写死的 mock 示例答案，不是题库数据——不在搜索/演练/匹配/习题/错题/收藏的任何数据文件与索引中；`mockResultFor` / `mockResponseJsonFor` 在生产代码中无调用方，仅测试调用（`PhotoSolveProtocolV99Test.kt:132`、`PhotoSolveProtocolV917Test.kt:401` 断言其存在）。v9.22 基线中已原样存在，非 Lane A/B 引入。用户删除令针对“地理题库”，此 mock 是否在清理范围内由协调人/用户定夺；Lane C 按核验职责只报告、不自行改代码。

### ② 校验脚本 1 项既有失败（与地理删除无关）

- `scripts/check-photosolve-v99.py`：`FAIL B-V99-5 402 余额不足文案`——脚本要求 iOS 端含文案 `账户余额不足（接口返回 402）`（`check-photosolve-v99.py:68`），实测缺失；但 402/429 映射分开、402 文案不含“限流”等相邻检查均通过。v9.22 基线同脚本同为 32/33，失败项完全相同，故为既有失败，非 v9.23 回归。

## 7. 语文 live 残留：仍为 0

- 全库 grep（`语文` / `chinese` / `Chinese`）：v9.23 原始 653 行；同法重测 v9.22 为 636 行（简报称 596，系计数口径差异；两版均按同一方法实测）。增加的 17 行来自 v9.23 新增文档与测试文件（“语文零残留/语文零新增”等注记）及 Lane B 新文件 answerNote 中的同款注记，三镜像放大所致。
- 分类：数据文件中的 `语文` 命中均为英语卷中文翻译（如 `2024-quanguojiajuan-english` analysis“上语文课的时候”）或 answerNote 历史注记“语文零新增（已彻底删除，本线只做 6 科）”；`Chinese` 命中均为英语阅读短文（如 Confucius / Chinese history）；`"subject":"语文"` 在代码与数据中为 0，仅在 review 文档中被作为审计 grep 模式引用（31 行，均为文档）。**live 语文题库残留 = 0**。

## 8. 云端编译（push 触发 run，headSha 已核对）

本次 push（`d459b2f`）触发的两个工作流均 **completed / success**：

| 工作流 | Run 编号 | headSha | 结论 | 耗时 | 触发时间（UTC） |
|---|---|---|---|---|---|
| iOS v9 Build | 48868751726 | `d459b2f6936e31fa82acac0717cee88d44025323` | success | 2m18s | 2026-12-11 20:26:07 |
| Android (StudyBot v9) | 48868749718 | `d459b2f6936e31fa82acac0717cee88d44025323` | success | 1m58s | 2026-12-11 20:26:06 |

按既有设计，main push 会自动更新 latest-v9 release（历批既有行为，非本次手动发包）；本次未独立 dispatch 任何工作流、无需另跑 scratch 验证（双端已绿）。未下载、未转发任何安装包。

## 附：Lane B 分支说明复核

- Lane B（`93843bc`）最初只在本地、由协调人补推后合入：属实（合入提交 `d459b2f` 的第二父提交即 `93843bc`）。
- Lane B 的 papers-index 只新增 3 条 mock 条目：属实（469 = 466 + 3；数学 +1、生物 +2；物理 papers-index 保持 291 条，因 7 套新物理卷的 paper 条目基线里已有，结构化文件为新增）。
