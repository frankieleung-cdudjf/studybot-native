# 物境 PhysX 例题与考场解析报告（2026-12-17）

分支 `physx-examples-1217`（基线 acb7fbfd），只写三个文件，不合 main：
- `phys-app/shared/phys-examples.json`（812,785 字节）
- `phys-app/shared/phys-exam-analysis.json`（191,547 字节）
- 本报告

## 做了什么

### 例题 phys-examples.json：296 题 / 50 主题
- 题源：题库真匹配，**原创 0 题**（每个主题在题库中都匹配到足量真相关题，无需自创）。
  - 真题库（shared-data/papers-structured 物理卷）197 题
  - 模拟题库（shared-data/mock-papers 物理卷）99 题
  - 题库物理总量 5,129 题（真题 2,258 + 模拟 2,871），经清洗过滤后候选约 2,650 题。
- 每主题 5–8 题（下限要求 ≥3，总量要求 ≥180，实际 296）。
- 重点专区加量（按架构四大专区）：电动势（直流+交流发电机）8、复合场 8、天体 8、圆周 8、匀变速 8、波动（机械波）8、单摆测 g 8、交流电 8、直流电路 8、洛伦兹力 8、双星卫星 8、竖直面圆周绳杆 8；其余主题 5–6 题。
- 结构：`{id, topicKey, topicTitle, stem, options[], answer, analysis, figure, source, bankId, difficulty}`；文件头带 topics 索引（topicKey/topicTitle/count）。
- 选择题 189 题（options 4 项，answer 为字母），非选择题（实验/解答/填空）107 题（options=[]，answer 为文本答案）。
- figure：187 题带题库原 SVG 题图，109 题 figure=null 且题干自洽；题干引用图而无图的一律跳过，未伪造。
- source 标注到卷名与题号（如「真题库·2025年北京卷物理 第12题」），bankId 保留题库原 id 可回溯。
- difficulty：1 基础 85 题、2 中档 204 题、3 较难 7 题（按解析长度与题型启发式分档，非人工标定，见缺口）。

### 考场解析 phys-exam-analysis.json：300 条 / 50 主题
- 每主题恰好 6 条（下限要求 ≥5，总量要求 ≥240，实际 300），与例题 topicKey 一一对齐。
- 五段式：`{id, topicKey, topicTitle, type, question, answer, principle, pitfall, variant}`，type 覆盖现象解释、误差分析、器材作用、操作顺序、数据处理、图像斜率截距、临界条件、模型判断、动态分析等。
- 内容为原创编写（考场问法+具体回答+原理+易错+变式），公式用真上下标、无斜杠分数。

## 清洗与校验（硬指标）
- 公式规范化：LaTeX 转 Unicode 真上下标（v₀、x²、Eₖ、θ、Ω、√、½），斜杠分数与斜杠单位全部改写（m·s⁻¹、a·b⁻¹、½ 等），全文 `/` 残留 0。
- 乱码/内部话术扫描 0：替换字符、原卷、补绘、入库、明示、推定、占位、转述、figs/ 路径、自做参考答案等标记一律剔除题源。
- 答案核对：选择题 answer 与 analysis 中「选 X」结论逐题比对，不一致的题在入选前剔除；校验脚本复核 0 不一致。
- 相关性：按 checkpointTags/tags 关键词打分 + 题干必含词 + 排除词（如圆周主题排除卫星、摩擦主题排除导轨磁场、实验主题关键词须出现在题干前段防多题拼盘），逐主题人工抽查题干后调整规则再选。
- 校验脚本结果：examples 296、topics 50、每主题 5–8；exam 300、每主题 6；id/bankId 无重复；JSON 可解析；ERRORS 0。

## 缺什么 / 缺口（如实）
- difficulty 为启发式分档（解析长度+题型），3 档只有 7 题，未做人工难度标定；如需均衡分档要再过一遍。
- 非选择题 answer 为题库文本答案，未逐题独立复算；选择题只做了答案与解析一致性核对，未逐题重做验算。
- figure 为题库原 SVG，未逐图渲染核对图题对应与清晰度（出包截图闸门时需抽查关键页）。
- 部分题干保留「如图」表述且带 SVG，App 端必须渲染 figure 字段，否则这些题不可用；figure=null 的 109 题可独立使用。
- 主题命名用英文 topicKey + 中文 topicTitle，数据线 experiments/models 若用不同 key 需做映射表对齐（本文件 topics 索引可作映射源）。
- 考场解析为原创编写，未经真机/教师审校；个别条目深度为概念级，实验类主题已覆盖操作/误差/图像，但未做到每条都带具体数值算例。

## 怎么验收
1. 跑 JSON 解析与计数：examples=296、exam entries=300、topics=50、每主题例题 ≥5、考场 ≥6。
2. 全文扫描 `/`、替换字符、内部话术词，应为 0。
3. 抽查重点专区（emf-dc-ac、compound-field、gravitation、circular-motion、uniform-acceleration、mechanical-wave、pendulum-gravity）各 2 题：题干与主题真相关、答案与解析一致、figure 能渲染。
4. App 接入后截图闸门：例题页与考场解析页深浅两档、大字体各一张，确认公式上下标与题图不裁切。
