# StudyBot v9.23 Lane A — 地理题库删除执行报告

- 执行日期：2026-12-12
- 删除令：用户 2026-12-12 03:30 下令，最高优先级；后续全部授权同意，全程默认授权、全自动执行
- 基线：origin/main = 99ecf9a7（v9.22 已合入）
- 分支：v923-geo-delete（本分支只提交、不合入 main；不发任何安装包）

## 删除清单（删除前全库 grep 盘点、逐项核对 subject 字段后执行）

### 1. 真题库（papers-structured）
- 删除结构化地理文件 11 个（每份 paper.subject 与全部 question.subject 均为“地理”）：
  2023-jia-geography（15 题）、2024-jia-geography（15 题）、2024-anhui-geography（19 题）、
  2024-fujian-geography（19 题）、2024-gansu-geography（19 题）、2024-guangdong-geography（19 题）、
  2024-guangxi-geography（19 题）、2024-hubei-geography（18 题）、2024-hunan-geography（19 题）、
  2024-liaoning-geography（19 题）、2024-shandong-geography（19 题）；共 200 题。
- papers-structured/index.json：删除地理条目 11 条；totalQuestions 2881 → 2681；updatedAt → 2026-12-12。
- papers-index.json：删除地理条目 45 条（真题 30 条 = 15 套 × 试卷/答案各 1；模拟卷 15 条）；511 → 466 条。

### 2. 模拟卷库（mock-papers）
- 删除结构化地理文件 13 个（subject 全为“地理”，题数与索引 questionCount 一一核对）：
  2022-dongcheng-geo（19 题）、2022-guangdong-geo（6 题）、2024-guangzhou-geo（17 题）、
  2024-xicheng-geo（18 题）、2025-haidian-geo（19 题）、2025-pinggu-geo（11 题）、
  2025-wuhan-geo-g1（6 题）、2025-yuxi1-geo-g2（28 题）、2026-fuzhou6-geo（11 题）、
  2026-ganzhou13-geo-g2（6 题）、2026-guangdong-duoxiao-geo-g2（5 题）、
  2026-guangdong-moni1-geo（10 题）、2026-jining-geo（11 题）；共 167 题。
- mock-papers/index.json：删除地理条目 14 条（含仅索引未结构化的 2023 朝阳高三期末地理 1 套）；
  perSubject 删除“地理”键；scope 改为 5 科（数英物化生）；version 14 → 15；updatedAt → 2026-12-12；
  totals：papers 63 → 49、structuredPapers 55 → 42、structuredQuestions 964 → 797、
  searchIndexEntries 69 → 54（= papers-index 中 mock-* 条目数）、directPdfUrls 36 → 31（去重后直链数）；
  batch 追加 v9.23 删除注记，gaps 首条追加同款注记（历史日志原文保留，见“未动项”）。

### 3. 考点匹配池 / 习题 / 练习 / 演练 / 错题 / 收藏 / 搜索 Tab
- 匹配池无独立数据文件：iOS（MockMatching.swift / Stores.swift）与安卓（Repository.kt）均以
  papers-structured/index.json + mock-papers/index.json 为准运行时加载；上述两处索引删除后，
  地理题即退出匹配池、习题/练习/演练与搜索 Tab 索引。错题/收藏为用户端运行时数据，无内置地理题数据文件。
- 匹配池总数：3845 → 3478 题（真题结构化 2681 + 模拟卷结构化 797；共删除 367 题）。

### 4. PENDING.md（shared-data/papers-structured/PENDING.md，仅此一份，无镜像）
- 删除地理清单行 25 行：已结构化节 11 行、待结构化节 14 行（其中已结构化重复列示 10 行、待结构化/未入库 4 行）。
- 真题目标：226 套 → 211 套（目标内地理共 15 套：已结构化 11 + 待结构化 4——2024 新课标卷地理、
  2024 浙江卷地理、2022 全国乙卷地理、2022 浙江卷地理，已全部移出目标；5 科：数英物化生）。
- 已结构化：135 套 / 2881 题 → 124 套 / 2681 题；剩余：91 套 → 87 套（124 + 87 = 211）。
- 待结构化节记账注记已按实测重算：本节 144 行，其中 57 行标注“已结构化”（跨批重复列示），未标注 87 行。

### 5. mock-papers/README.md
- 追加 v9.23 Lane A 删除条目（累计数与本报告一致）。

## 分科前后计数

| 库 | 删除前 | 删除后 | 删除量 |
|---|---|---|---|
| 真题结构化套数 / 题数 | 135 套 / 2881 题 | 124 套 / 2681 题 | 11 套 / 200 题 |
| 真题目标 / 剩余 | 226 套 / 91 套 | 211 套 / 87 套 | 15 套（11 已结构化 + 4 待结构化） |
| papers-index 条目 | 511 条 | 466 条 | 45 条（真题 30 + 模拟卷 15） |
| 模拟卷套数 / 结构化套数 / 题数 | 63 / 55 / 964 | 49 / 42 / 797 | 14 / 13 / 167 |
| 模拟卷 perSubject | 数学 13/185、英语 4/176、物理 7/92、化学 8/87、生物 17/257、地理 14/167 | 数学 13/185、英语 4/176、物理 7/92、化学 8/87、生物 17/257、地理 0 | 仅地理清零 |
| 模拟卷搜索库条目 / 直链 | 69 / 36 | 54 / 31 | 15 / 5 |
| 考点匹配池总数 | 3845 题 | 3478 题 | 367 题 |
| 模拟卷距每科 5000 道目标合计差 | 29036 道（6 科） | 24203 道（5 科：数学 4815、英语 4824、物理 4908、化学 4913、生物 4743） | — |

## 三镜像同步
- shared-data、ios/StudyBot/Resources、android/app/src/main/assets 三处逐一执行删除；
  三份 papers-structured/index.json、papers-index.json、mock-papers/index.json 逐字节一致（cmp 通过）。
- 删除文件总数：72 个（每镜像 24 个：真题 11 + 模拟卷 13）；修改索引 9 个（每镜像 3 个）；
  另 PENDING.md、mock-papers/README.md 各 1 个；合计变更 83 个文件。

## 校验结果（0 错误）
- 全库 JSON 解析通过；三镜像逐项复算：结构化磁盘文件 = 索引条目（shared-data 另有基线已有的
  index-additions-papers/math.json 两份非试卷文件，不计入）、每套题数 = 索引 count/questionCount、
  totalQuestions / totals / perSubject 求和、searchIndexEntries = papers-index mock 条目数、
  directPdfUrls = 去重后直链数，全部一致；paperIndexIds 无悬空引用。
- 非地理科目零误删：与 origin/main 基线逐项比对，真题分科套数（物理 69、数学 18、英语 13、化学 15、
  生物 9）、papers-index 分科条目（物理 291、数学 50、英语 29、化学 51、生物 45）、
  模拟卷分科（套数与题数）全部与删除前一致。
- subject 字段扫描：全部数据 JSON 中 subject = 地理 / geography 为 0；subject = 语文为 0，
  语文 live 残留仍为 0（“语文”二字仅存于三处非题库位置：mock 文件 answerNote 中的
  “语文零新增（已彻底删除…）”审计句、2024 全国甲卷英语阅读理解译文中的“上语文课”一词，
  均为基线已有、未动内容）。
- “地理”二字残留全部分类（均非题库数据，均保留）：
  - 生物卷题干/解析用词（2024 甘肃/河北/辽宁生物：“地理隔离”“国家地理标志产品”等，subject 均为生物）；
  - mock-papers/index.json 的 batch / gaps 历史日志原文（与语文删除先例一致：历史日志保留原文，
    仅追加最新 v9.23 注记；excluded 审计条目亦保留原文，无一题入库）；
  - PENDING.md 第 3 行历史沿革日志原文（同上，仅追加最新注记）；
  - review-catalog.json / review-lessons.json（地理复习内容）、demo-packs/demo-geo.json（图形演示 2D 模型）。
- 18 道三电荷题未动；v8.3（app/）未动；无付费、无账单操作；无安装包发出。

## 保留项（全部未动，git 状态确认）
- 地理一级菜单（册）/二级菜单（章节）/三级菜单（考点）与首页考点内容（五段式）：
  review-catalog.json、review-lessons.json 未改动。
- 地理 2D 图示：review-lessons.json 内地理图示与 demo-packs/demo-geo.json（大气环流等 2D 演示模型）未改动。
- 复习系统（CloudBase 与单文件版）、真 3D 模型（地理不在其中）、其他科目（数英物化生）一题未动。
- 注意：根目录 README.md 中“papers-index 243 套 / 已结构化 9 套”两处计数在 v9.22 基线时已过期
  （与实测 511 条 / 135 套不符），本次未动该文件（历史遗留过期表述，留待后续统一修订）。

## 未动项说明
- mock-papers/index.json 的 gaps / excluded 与 PENDING.md 历史日志中的地理旧条目按语文删除先例保留原文，
  不改写历史；最新一条注记已写明删除事实与新计数。
- 本分支未合入 main（合入由协调人统一做）；未触发任何云端编译，未发包。
