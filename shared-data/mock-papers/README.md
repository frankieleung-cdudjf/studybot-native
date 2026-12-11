# 模拟卷库 mock-papers（StudyBot v9.2 Lane D）

近五年（2022–2026）全国各地高中模拟试卷超级扩库。只收公开可免费获取的渠道，
付费墙、网盘付费、需破解/绕过登录的一律不用；搜不到就写进缺口清单，不许编造。

## 目录

- `index.json`：模拟卷总索引（唯一事实源）。每套卷含试卷文件与答案文件各自的
  文件名、直链 `url`（有才填，无则为 `null`）、来源页 `sourceUrl`、来源名
  `sourceName`、可信度 `credibility`（官方公开 / 学校公开 / 公开转载）、
  年级 `grade`、是否已结构化 `structuredFile` / `questionCount`。
- `2025-guangzhou-math.json`、`2025-haidian-physics.json`：已结构化的题级 JSON，
  与 `shared-data/papers-structured/*.json` 完全同一套 schema（`StructuredPaperFile`），
  iOS / 安卓复用各自现有模型解析，零模型改动。
- 本目录文件随安装包内置（小体量结构化数据）；试卷 PDF 本身走按需下载，不塞进包。

## 计数口径（报告里分开数，不许混淆）

- 搜索库套数 = `index.json` 的 `papers` 套数（本批 11 套）。
- 搜索库条目数 = 追加进 `papers-index.json` 的条目数（本批 12 条：11 试卷 + 1 答案）。
- 可匹配题数 = 结构化题级 JSON 的题目数之和（本批 30 题：数学 12 + 物理 18）。
  只有结构化拆成题级数据的模拟卷进考点匹配池，仅有 PDF 的不算。
- 直链数 = 有可直接下载 PDF 的 `url` 的文件数（本批 4 个）。
- 累计数以 `index.json` 的 `totals` 为准（截至 v9.6 Lane 7：20 套、搜索库条目 25、可匹配 165 题、直链文件 15 个；直链按去重后文件数计，v9.5-mock 的 16 为含合刊重复的出现次数）。

## 入库标准与分批

- 目标：每科高一至高三一共 5000 道左右，6 科约 30000 道；以搜集极限为准。
- 分批顺序：2025–2026 高三卷 → 2024 高三卷 → 高一高二卷 → 2022–2023 卷。
- 本批（batch1）只做了第一批的开头：2025 年高三卷 11 套，结构化 2 套 30 题。
- v9.5-mock（2026-12-11）：累计 18 套、结构化 6 套 98 题（语文 22、数学 12、物理 18、生物 11、地理 35、化学 0、英语 0）；本批新增 4 套（2024 海淀一模化学、石景山一模生物、西城一模地理、广州三模生物），结构化新增 46 题（广州三模地理 17、西城一模地理 18、石景山一模生物 11），补齐广州三模化学/地理/生物三份独立答案文件与 2025 海淀一模生物独立答案文件；高一高二卷本批实查未入库（小程序取卷/付费墙/通用卷），2022–2023 卷尚未开始。详见 `index.json` 的 `gaps` 与 `excluded`。
- v9.6-merge（2026-12-11）：合入 v9.4-C-batch3（2026 高三 4 套：石景山一模语文 22 题、海淀查漏补缺英语 44 题结构化）与 v9.5-mock（2024 高三 4 套 + 答案补齐），两边新增套数/题数/perSubject/gaps 全保留、无一丢失；累计 22 套、结构化 8 套 164 题（语文 44、数学 12、英语 44、物理 18、生物 11、地理 35、化学 0），搜索库条目 27，直链文件 14 个（去重后）。
- v9.6 Lane 7（2026-12-11）：按用户指令删除语文全部条目（模拟卷 6 套，其中结构化 2 套 44 题；搜索库 6 条）；当前累计 20 套、结构化 8 套 165 题（数学 12、英语 83、物理 18、生物 11、地理 35、化学 6），搜索库条目 25，直链文件 15 个（去重后）。
- 每批更新 `index.json` 的 `totals` / `perSubject` / `gaps`，不要只给总数。

## 命名

`年份 + 省市 + 年级 + 科目 + 模拟卷`，如“2025年广东省广州市高三数学模拟卷”；
同一省市科目多套时括号加考试名区分，如“（三校二月一模）”“（2026届零模）”。
试卷与答案各自一个文件、彻底分开；答案合刊于同一 PDF 的，在 `note` 里写明。

## App 接入

- iOS：`ios/StudyBot/MockMatching.swift`（`MockMatching.loadMockPapers()` 按
  `mock-papers/index.json` 索引加载结构化文件；`mockIndexEntries()` 备用映射），
  `Stores.swift` 的 `allPracticeQuestions` 追加模拟卷题目，与真题同一套
  `matchQuestions` 逻辑；`SearchViews.swift` 的搜索头与匹配说明改为动态计数。
- 安卓：`Repository.kt` 加载 `assets/mock-papers/index.json` 与结构化文件，
  并入 `matchQuestions` / `allDoable` 的题池；`Models.kt` 增加 `MockIndex` 模型。
- `papers-index.json`（三处镜像同步追加）里的模拟卷条目带 `examType: "mock"`、
  `grade`、`source`、`credibility`、`sourceUrl`；无直链的条目 `url` 缺省，
  App 内下载按钮置灰（`PaperRowView` 已有 `entry.url == nil` 置灰逻辑），
  在线预览对无地址条目显示“该试卷没有在线地址。”（`OnlinePDFView.load()` 已处理）。
- 后续补直链：把 PDF 传到 GitHub 仓库后，只需把 `index.json` 与
  `papers-index.json` 里对应条目的 `url` 填上，无需改代码。
