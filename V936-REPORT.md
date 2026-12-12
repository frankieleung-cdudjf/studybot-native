# StudyBot v9.36 批次报告

基线：origin/main 59d251a（v9.35，双端云端编译全绿）。本轮在分支 v936 合入 main 并走免费 GitHub 标准 runner 双端云端编译验证；未手动发任何 IPA/APK、未手动建 Release（workflow 自带 latest-v9 刷新属既有行为）；未动 18 道三电荷题、v8.3 文件；未付费、未动账单；拍照只用模拟 Key，未使用/索要真实 Key。

## 1. 真题结构化 +2 套 / +37 题
2021 湖南化学 19 题（75 分钟、100 分；单选 10×3＋多选 4×4＋必考 12/13/14＋选考 18/19 各 15 分二选一）与 2021 湖南物理 18 题（75 分钟、100 分；单选 6×4＋多选 4×5＋实验 6/9＋解答 13/15＋选考 (15+16)/(17+18) 各 13 分二选一），按 PENDING 顺序推进（湖南化学→湖南物理）。
源：papers-index 所列 GitHub raw 试卷/答案 PDF（下载字节数与索引 size 逐一一致）；化学卷 8 页全部渲染逐页转录核对，Q18 晶胞密度 740×10²¹/(N_A·abc)、Q19 同分异构体 15 种及峰面积比结构 p-HO-C₆H₄-C(CH₃)₂-CHO 据推导核定；物理学生卷中文字体未嵌入（渲染为空白），题干据公开全文（gengsan PDF 文本）与本地教师版公式层交叉核对，Q11 数据表、Q12 电路图以文字描述关键信息，图题作文字描述。
选择题答案：化学 1.A 2.B 3.C 4.C 5.D 6.D 7.B 8.A 9.C 10.B 11.BC 12.B 13.AD 14.D（与入库 JSON answerNote 一致；草稿此行曾误抄模拟卷答案，已更正）；物理 1.D 2.D 3.C 4.B 5.C 6.A 7.AC 8.ABD 9.AB 10.CD 15.BDE 17.ACE。
产物：papers-structured/2021-hunan-chemistry.json、2021-hunan-physics.json 三镜像同步，index.json 新增两条（paperIndexIds 经 papers-index 核对为 2021-HUN-chemistry-paper/answer、2021-HUN-physics-paper/answer），totalQuestions 3664→3701；PENDING.md 与三份 README 数字同步。
累计真题 **175 套 / 3701 题**，目标 211 套，**剩余 36 套**（gaps 2：2025 上海物理、2024 浙江生物仍无可用公开全文，留 gaps 未编造；2021 批次 3（福建/辽宁/重庆物理）+ 2020 批次 10 + 2019/2018/2017 各 7）。下轮按 PENDING：2021 福建物理起。

## 2. 模拟卷 +1 套 / +18 题（化学+高二双优先）
雅礼中学 2026 年下学期高二期中化学（高考直通车来源页全文＋参考答案逐题核对，https://app.gaokaozhitongche.com/newsexam/h/EMQ487vD）：18 题全入库（单选 14×3＋解答 14/14/14/16，分值源页明示）；Q16(1) 源页印作 Pt(T)，据答案解析为 Pt(I)，已在解析注明；图题以文字描述关键图信息。
产物：mock-papers/2026-yali-chemistry-g2.json 三镜像同步，index.json 新增条目 mock-2026-yali-chemistry-g2（高二、湖南、化学、2026、75 分钟、objective 14、subjective 4），batch 文案已更新。
本轮另核不合格候选（避免重复核验）：21cnjy 多套高二化学（需登录）、夜雨聆风高二化学开学考两套（仅前 5 页预览）、e-huaxue 点数下载、时而学小程序；任务清单已核不合格候选未重复核验。
累计模拟卷 **72 套、结构化 65 套 / 1158 题**（数学 235、英语 176、物理 217、化学 222、生物 308），距 25000 道目标差 **23842 道**（数学 4765、英语 4824、物理 4783、化学 4778、生物 4692）；高一+高二结构化由 255 题增至 273 题。地理/语文零新增。

## 3. 拍照解题 +6 用例（已实跑）
PhotoSolveProtocolV936Test.kt 新增 6 例：化学/英语 mock 完整与 subject 回显、空步骤与空结论判不完整、extractModelContent null content/缺 message、429/500 文案保留状态码、timeout 分类、截断判定边界。已入 android/app/src/test/java/com/tifen/review/data/。
合入时以系统 JDK 21 + kotlinc 编译真实 PhotoSolveProtocol.kt 与全部 27 个测试类，JUnitCore 实跑结果：**OK (717 tests)**。Gradle 环境与真机未验证，不声称已验过。

## 4. 真 3D 复抽（四科样本池已枯竭，复抽最久样本）
185 个计数复核：batch1–7 = 13/10/35/31/28/50/18，合计 185。
复抽 batch3 第 3–7 个（接 v9.35 batch3 前 2 个）：phys-ac、phys-power、phys-efield-lines、phys-centripetal、phys-kepler，engine 均为 scenekit，params/data 等键齐全。
结论 5/5 静态一致，无返工项。无真机验证，不声称已验过；演示空间标准本轮未改渲染层。

## 5. 零残留审计与合入核对
shared-data 全部 JSON 文本检索：`"subject": "语文"` 命中 0；`"subject": "地理"` 命中 0（地理菜单/考点/2D 图保留口径不变）。
合入实测：真题 175 套 / 3701 题（index count 合计 3701，剩 36 套）；模拟卷 72 套 / 结构化 65 套 / 1158 题（逐文件实数 1158，化学 222，高一高二 273 题，距 25000 差 23842）；拍照 717 用例实跑 OK；新增三份 JSON 与两份 index.json 三镜像 md5 一致（安卓/iOS 镜像目录逐文件一致，shared-data 另有 PENDING 等文档属既有差异）。
