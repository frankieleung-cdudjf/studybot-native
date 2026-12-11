# StudyBot v9 — 原生重构

iOS 27 HIG / Liquid Glass 规范原生重构：iOS SwiftUI + 安卓 Kotlin/Compose。

- `ios/` — iOS SwiftUI 工程（Xcode 16+，iOS 18+，Xcode Cloud / GitHub Actions macOS runner 构建未签名 IPA，SideStore 自签）
- `android/` — 安卓 Kotlin + Jetpack Compose 工程（GitHub Actions 构建签名 APK）
- `shared-data/` — 只读复用的真实数据（从 v8 混合版只读拷贝，不改源数据）：
  - `review-catalog.json` — 五科复习系统 463 模块 / 2503 考点（要点名 / 公式 / 关键词）
  - `review-lessons.json` — 2503 考点五段式全文（核心结论 / 推导过程·理解技巧 / 形象图示 SVG 预渲染 /
    对应例题完整解答+点评 / 易错提醒；另 210 条带本节方程式），键 "<moduleId>-<pointIndex>"。
    来源：五科完整版原始 DATA（lessons）逐字段原样接入；v9.2 Lane E 恢复 v9 导数据时丢掉的字段。
  - `papers-index.json` — 真题库索引 477 条（272 套试卷 + 205 份答案，试卷+答案分离，GitHub raw 按需下载）
  - `papers-structured/` — 已结构化真题 9 套 / 215 题
  - `formulas.json` — 公式库 140 条
  - `demo-packs/` — 图形演示 172 个模型数据
  - `questions/` — 题库（向量库 119 道 + 清单）

18 道第九章三电荷题仍未动，等用户 A/B 定夺。
