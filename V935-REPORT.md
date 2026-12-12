# StudyBot v9.35 批次报告（待合入）

基线：origin/main 7a97fa7（v9.34，双端云端编译全绿，父代理已核实）。
本轮未发任何 IPA/APK；未动 18 道三电荷题、v8.3 文件；未付费、未动账单；拍照只用模拟 Key，未使用/索要真实 Key。
注：本轮克隆仓库内容触发执行风险检查，按安全规则未在仓库内运行 git/构建/测试命令，仅纯文本查看；结构化数据与测试文件已备好（见下），待协调人合入分支 v935 并走免费 GitHub 标准 runner 双端编译验证。

## 1. 真题结构化 +2 套 / +34 题（待合入）
2021 海南物理 18 题（90 分钟、100 分；单选 8×3＋多选 5×4＋实验 8/10＋解答 11/12/15，非选分值按海南卷惯例常规分配）与 2021 湖北物理 16 题（75 分钟、100 分；选择 11×4＋实验 8/10＋解答 9/13/16，非选分值按湖北卷惯例常规分配），按 PENDING 顺序推进（海南物理→湖北物理）。
源：本地学生卷/教师版 PDF 文本层逐题核对；海南 Q8 选项（√3/6、1/2、√3/2、√3/3）据渲染页核定；湖北 Q4 Ek–s 图数据（40 J→s=10 m 处 0→s=20 m 处 30 J）据渲染页核定，m=0.7 kg、f=0.5 N 双斜率复算一致；湖北 Q9 a、b 均带正电、c 带负电（教师版），Q10 λ=12 m、T=12/13 s、v=13 m/s 据教师版核定；湖北 Q6 电路为定值电阻与变阻器右半并联再与左半串联，据教师版解析还原。图题以文字描述关键图信息。
选择题答案：海南 1.B 2.A 3.D 4.C 5.B 6.C 7.A 8.D 9.BD 10.BC 11.AD 12.AC 13.ACD；湖北 1.C 2.B 3.C 4.A 5.D 6.A 7.D 8.AD 9.BC 10.AC 11.BC。
产物：v935-work/out/2021-hainan-physics.json、2021-hubei-physics.json（生成脚本 v935-work/build_v935.py，题号连续、id 唯一、分值和 100 已自检）。
合入后累计真题 **173 套 / 3664 题**，目标 211 套，**剩余 38 套**（gaps 2：2025 上海物理、2024 浙江生物仍无可用公开全文，留 gaps 未编造；2021 批次 5 + 2020 批次 10 + 2019/2018/2017 各 7）。下轮按 PENDING：2021 湖南化学起。

## 2. 模拟卷 +1 套 / +15 题（物理+高二双优先，待合入）
2026-2027 学年河南省实验中学高二上期中物理（高考直通车来源页全文＋参考答案逐题核对，https://app.gaokaozhitongche.com/newsexam/pc/3gqVQ1XD）：15 题全入库（单选 7×4＋多选 3×6＋实验 8/8＋解答 10/12/16，分值源页明示）；Q6 图形选项以文字描述 B 项特征，其余选项为原图，已在 answerNote 明示。
产物：v935-work/out/2026-henan-shiyan-physics-g2.json。
本轮另核不合格候选（避免重复核验）：2026 河南天一高二 2 月大联考化学（高考直通车页 Q7 选项错位、Q8–Q10 题干缺失，仅答案完整，不入库）；任务清单已核不合格候选未重复核验。
合入后累计模拟卷 **71 套、结构化 64 套 / 1140 题**（数学 235、英语 176、物理 217、化学 204、生物 308），距 25000 道目标差 **23860 道**（数学 4765、英语 4824、物理 4783、化学 4796、生物 4692）；高一+高二结构化由 240 题增至 255 题。地理/语文零新增。

## 3. 拍照解题 +6 用例（待编译实跑）
PhotoSolveProtocolV935Test.kt 新增 6 例：数学/生物 mock 完整与 subject 回显、步骤顺序保留与结论、缺失字段默认空、extractModelContent 嵌套/空数组/空对象、401/404 文案保留状态码、未知主机分类与截断判定边界。
产物：v935-work/out/PhotoSolveProtocolV935Test.kt（合入路径 android/app/src/test/java/com/tifen/review/data/）。
主线合计 **711 个** JVM 用例（705+6）。本轮因执行风险检查未编译实跑，Gradle 环境结果仍未知，真机未验证，不声称已验过；合入后须 kotlinc harness 实跑确认 OK (711 tests)。

## 4. 真 3D 复抽（四科样本池已枯竭，复抽最久样本）
185 个计数复核：batch1–7 = 13/10/35/31/28/50/18，合计 185。
复抽 batch2 第 8–10 个 + batch3 前 2 个（接 v9.34 batch2 第 3–7 个）：phys-refraction、phys-freefall、phys-efield、phys-capacitor、phys-transformer，engine 均为 scenekit，params/steps 键齐全。
结论 5/5 静态一致，无返工项。无真机验证，不声称已验过；演示空间标准本轮未改渲染层。

## 5. 零残留审计
shared-data 全部 JSON 文本检索：`"subject": "语文"` 命中 0；`"subject": "地理"` 命中 0（地理菜单/考点/2D 图保留口径不变）。

## 待父代理安排（合入清单）
1. 批准后在仓库建分支 v935（基线 7a97fa7），将 out/ 三份 JSON 同步三镜像（shared-data、android assets、ios Resources）：papers-structured/2021-hainan-physics.json、2021-hubei-physics.json；mock-papers/2026-henan-shiyan-physics-g2.json。
2. papers-structured/index.json 新增两条（2021-hainan-physics：count 18、objective 13、subjective 5、duration 90、paperIndexIds [2021-HAIN-physics-paper, 2021-HAIN-physics-answer]；2021-hubei-physics：count 16、objective 11、subjective 5、duration 75、paperIndexIds [2021-HB-physics-paper, 2021-HB-physics-answer]，paperIndexIds 命名以库内 papers-index 实际 id 为准核对），totalQuestions 3630→3664；PENDING.md 与三份 README 数字同步（173 套/3664 题、剩余 38 套、下轮 2021 湖南化学）。
3. mock-papers/index.json：papers 70→71、structuredPapers 63→64、structuredQuestions 1125→1140、物理 papers/structured 202→217，新增条目 id mock-2026-henan-shiyan-physics-g2（高二、河南、物理、2026、75 分钟、questionCount 15、objective 10、subjective 5、structuredFile 2026-henan-shiyan-physics-g2.json、sourceUrl 见上），batch 文案追加本轮记录。
4. PhotoSolveProtocolV935Test.kt 入 android 测试目录，kotlinc harness 实跑确认 711 tests OK。
5. V935-REPORT.md 入仓库根目录；分支 v935 合入后走免费 GitHub 标准 runner 错峰双端编译验证。不发中途 IPA/APK。
