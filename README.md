# StudyBot v9 — 原生重构

iOS 27 HIG / Liquid Glass 规范原生重构：iOS SwiftUI + 安卓 Kotlin/Compose。

- `ios/` — iOS SwiftUI 工程（Xcode 16+，iOS 18+，Xcode Cloud / GitHub Actions macOS runner 构建未签名 IPA，SideStore 自签）
- `android/` — 安卓 Kotlin + Jetpack Compose 工程（GitHub Actions 构建签名 APK）
- `shared-data/` — 只读复用的真实数据（从 v8 混合版只读拷贝，不改源数据；以下计数为 2026-12-12 v9.40 基线（c211a89）实测；真题/模拟卷计数随入库变化，以各自 index.json 与 PENDING.md 实测为准，三份 README 口径一致）：
  - `review-catalog.json` — 五科复习系统 463 模块 / 2503 考点（物理 150/868、数学 91/463、生物 88/503、化学 70/360、地理 64/309）
  - `review-lessons.json` — 2503 考点五段式全文（核心结论 / 推导过程·理解技巧 / 形象图示 SVG 预渲染 /
    对应例题完整解答+点评 / 易错提醒；另 210 条带本节方程式），键 "<moduleId>-<pointIndex>"。
    来源：五科完整版原始 DATA（lessons）逐字段原样接入；v9.2 Lane E 恢复 v9 导数据时丢掉的字段。
  - `papers-index.json` — 试卷索引 497 条（292 套试卷 + 205 份答案；分科物理 299、化学 60、数学 57、生物 49、英语 32；其中模拟卷 85 条=80 套试卷+5 份答案，非模拟卷 412 条；12 套真题试卷暂无对应答案文件，见 iOS README）
  - `papers-structured/` — 已结构化真题 199 套 / 4068 题；目标 211 套，剩余 12 套待结构化（见 `papers-structured/PENDING.md`；App 内未结构化数按 211 目标口径动态计算）
  - `mock-papers/` — 模拟卷 89 套，其中结构化 82 套 / 1612 题（数学 319、物理 304、生物 308、英语 355、化学 326 题），另 7 套仅索引（以 `mock-papers/index.json` totals 实测为准）
  - `formulas.json` — 公式库 140 条
  - `demo-packs/` — 图形演示数据 201 条：真 3D 185 个（`demo-true3d-batch1–7.json`：13/10/35/31/28/50/18，数理化生四科，id 唯一）+ 地理 2D 图 16 个（`demo-geo.json`）；旧 `demo-math/physics/chem/bio.json` 已为空数组（内容全部迁入真 3D 分包）。App 列表另加代码内置模型：iOS 4 个（正弦/平抛/弹性碰撞/原电池，共 205 行）、安卓 3 个（平抛/弹性碰撞/原电池，共 204 行；正弦由函数图表达式求值器实现，不占列表行）
  - `questions/` — 题库：向量库 119 道 + 按需下载 8996 道（`question-manifest.json` 16 包），共 9115 道；考点匹配池 = 向量库 + 结构化真题 + 结构化模拟卷（道数界面动态计数，以各 index.json 实测为准）

18 道第九章三电荷题仍未动，等用户 A/B 定夺。

> 注（v9.27 Lane A）：`papers-structured/index-additions-math.json` 与 `index-additions-papers.json` 是 v9.3 Lane A 的索引条目暂存片段（11 + 2 = 13 套），其 13 条已全部合入 `index.json`（逐条核对：id、count 与数据文件题数一致；index 侧 3 条 answerNote 追加选考说明、1 条 province 由“北京卷”规范为“北京”，以 index 为准），暂存文件已删除，不再补录。详见 `docs-v927-readme-laneA.md`。
