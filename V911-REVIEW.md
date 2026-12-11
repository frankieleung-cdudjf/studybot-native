# StudyBot v9.11 Lane E：真 3D 抽查复核 + 语文零残留复核 + 工作区清理报告

- 基线：`origin/main = 9da4c11`（v9.10 Lane A 合入 v99 五分支后）
- 分支：`v911-review`（独立 worktree `/tmp/v911-review`，新建，不复用他人检出）
- 日期：2026-12-11
- 性质：**抽查复核 + 静态核查，不重做全量深抽；只做复核与清理，不新增模型、不改源码/数据（本报告文件除外）。未做真机验证，未发任何安装包。**
- 红线遵守：18 道三电荷题未碰；v8.3 文件（`app/`）未碰；`artifacts/` 未碰；无付费、无账单操作。

## 1. 真 3D 抽查复核

### 1.1 程序化审计（全部 185 个模型，全量跑过，非抽查）

- 模型总数 **185**，id 唯一、0 重复；分科物理 47、数学 69、化学 50、生物 19；场景 **27** 个；三镜像 12 个 JSON md5 **12/12 一致**。
- 元数据（id/name/subject/kind/data.scene/data.steps）0 缺失；参数 min/max/def 0 越界。
- 19 个 `func` 表达式：13 个直接求值通过；另 6 个（log-shift、sqrt-shift、hook、reciprocal、abs、frac-linear）在首轮采样中因定义域/渐近线奇点或审计脚本自身的 `abs` 内置屏蔽而报错——已用域内采样复核：各表达式在定义域内均有 40–71 个有限采样值，**属采样伪影，非模型缺陷**。与 v9.9/v9.10“19 个表达式全部通过”的结论一致。
- 审计脚本：`/tmp/v911-audit.py`（本机临时脚本，未入仓）；结果：`/tmp/v911-3d-audit.json`。

### 1.2 上轮返工回归（v9.9 F1–F5：main 中已合入，全部确认仍在）

| 编号 | 模型 | 核查方式 | 结果 |
|---|---|---|---|
| F1 | `chem-hbond` 氢键几何 | 从 batch 原子坐标独立重算 | 通过：O…O 2.76 Å、H…O 1.80 Å、供体角 180.0°、两 H—O—H 104.49°/104.47°、4 条 O—H 均为 0.96 Å |
| F2 | `bio-photosynthesis` 光合作用 | 双端 grep：场景 + 读数分支 | 通过：iOS `True3DViews.swift:4406` / 安卓 `True3DView.kt:3704` phase 分阶段高亮、light 驱动 O₂ 气泡数；读数区 photosynthesis 分支在 |
| F3 | `bio-nerve` 神经脉冲 | 双端 grep：场景 + 读数分支 | 通过：iOS `True3DViews.swift:4480`（`t` 驱动脉冲点 x = −1.4 + t/10×3.2，phase 标阶段）/ 安卓 `True3DView.kt:3763`；读数区 nerve 分支在 |
| F4 | `math-chart-freq` / `freq-line` / `median` 直方图组距 | 双端 grep：`w` 接线 + 哨兵修复 | 通过：双端场景与读数均读 `w`；`medianFound`/`found` 哨兵修复双端均在（iOS 4209/5163，安卓 3571/4631） |
| F5 | solid3d/sphere3d `rot` 滑杆（8 模型） | 双端 grep | 通过：iOS `buildSolid/buildSphere` 末尾 `g.eulerAngles = (0, rot, 0)`（`True3DViews.swift:1081`）；安卓 `rotMatrix(ry)` 包裹全部 Draw（`True3DView.kt:1072`） |

### 1.3 v9.10 返工项 R1–R4：main 中不存在——属待合入，非缺陷

`origin/v910-true3d-review`（2e3521b）**未合入 main**（`merge-base --is-ancestor` 为否；与 v910-mock/v910-papers/v910-photosolve 同样待合入，合入线负责）。逐项核对 main：

- R1 烧杯 `c` 死滑杆：`cRate` 双端 0 命中——未合入。
- R2 bio3d 读数回显（ecosystem/evolution/protein）：读数区无分支（仅场景分支存在）——未合入。
- R3 iOS mol3d 读数对齐：iOS 仍为参数回显 + CPK 说明（`True3DViews.swift:4886`）——未合入。
- R4 数据文案 4 处：main 仍为旧文案——hook“拐点在 x=±√(b/a)”、haber“液氨从塔顶出”、cone-unfold“拖动进程：侧面由圆锥展开成扇形”、pendulum“摆角 <5° 时做简谐运动”——未合入。

以上 4 项留给合入线 / 下一批，不列为本线返工。

### 1.4 抽查样本（返工集外，静态核查 6 个）

`phys-capacitor`（Q=600 μC、E=1.8 mJ，公式独立复算一致）、`math-solid-sphere`（r=3 时 S=V=113.10）、`chem-co2`（直线 180°、C—O 1.16 Å）、`bio-mitosis-3d`（4 步骤、mitosis3d 场景、phase/prog 参数齐全）、`phys-kepler`（a=2 → T=2.83 年）、`math-conic-ellipse`（a=3、b=2）。6 个全部通过，无概念错误、无参数缺失。

### 1.5 结论

- **新增返工清单：0 项。** 未发现形似不合格的模型；F1–F5 回归全部通过；R1–R4 缺席系待合入，不计入缺陷。
- 局限：本线只做抽查与静态核查，未重做全量深抽；v9.10 已深抽的 126 个模型中除上述样本外未逐项复核；无真机验证（无云端模拟、无 IPA/APK），双端渲染效果以静态校验为准。

## 2. 语文零残留复核（基线 9da4c11，全库 grep 实测）

实测命令（排除 `.git`，文本文件）：

```
grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .
find . -path ./.git -prune -o \( -iname '*chinese*' -o -iname '*语文*' \) -print
```

### 2.1 结果：共 263 行，全部已分类，live 残留 0

| # | 分类 | 行数 | 文件 / 位置 | 判定 |
|---|---|---|---|---|
| 1 | 复核报告自身 | 143 | `V97-NO-CHINESE-REVIEW.md` 121 行 + `V99-NO-CHINESE-REVIEW.md` 22 行 | 非残留：复核报告正文，元数据 |
| 2 | 历史报告 | 18 | `shared-data/papers-structured/PAPERS-MOCK-REPORT.md` | 非残留：v9.3 Lane C 历史报告，第 3 行已有明确作废声明（语文删除令），其余为当时已删除的语文套卷记录与旧文件名 |
| 3 | 英语卷正文 | 78（26 条 × 三镜像） | 英语真题/模拟卷 JSON（2024 全国甲卷英语 10、2024/2025 新高考II卷英语各 4、2024 浙江1月英语 3、2026 新高考I卷英语 1、2025 新高考I卷英语 1、2023 新高考I/II卷英语各 1、模拟卷 2023-hd2-english 1） | 非残留：全部位于 `stem` / `analysis` / `answer` 试题正文（如 "having Chinese lessons" 释义、"Chinese opera"），无一行为 `subject` / `paperId` / 索引字段 |
| 4 | 版本日志（历史） | 6 | `shared-data/mock-papers/README.md` 第 31–36 行 | 非残留：v9.5–v9.9 版本日志，含语文删除记录与“语文零新增” attestation |
| 5 | 进度文档（历史） | 4 | `shared-data/papers-structured/PENDING.md`：第 3 行滚动日志（v9.5/v9.6 入库与删除记录）、第 268–270 行 v9.3 批次旧注 | 非残留：历史记录与删除审计信息；待结构化清单内无任何语文条目 |
| 6 | 索引批注 | 6（2 条 × 三镜像） | `shared-data/mock-papers/index.json`：`batch` 字段“语文零新增（已彻底删除，本线只做 6 科）”；`gaps` 一条“全科打包 zip（82K，含语文），无生物单科直链” | 非残留：删除声明与来源包构成说明，不是科目条目、不是数据、不是计数，故保留 |
| 7 | 中文 OCR 依赖 | 5 | `android/app/build.gradle.kts:78`（`text-recognition-chinese:16.0.0`）、`PhotoSolveService.kt:19,135`（`ChineseTextRecognizerOptions`）、`PhotoSolveProtocolTest.kt:147`（测试名 `errorMessages_areUserFacingChinese`）、`docs-v96-photosolve-lane5.md:1` | 非残留：各科题面均为中文，拍照解题依赖中文 OCR，与语文科目无关 |
| 8 | 真 3D 复核报告 | 3 | `shared-data/demo-packs/V99-TRUE3D-REVIEW.md`（第 5、28、97 行） | 非残留：复核报告正文（“不动语文”“语文检查”“0 语文残留”），元数据 |
| 9 | 科目字段命中 | 0 | 全库 `"subject": "语文"` / `"subject": "...chinese..."` / `yuwen` / `语文学科` / `语文题库` / `语文科目` / `七科`（已排除两份复核报告自身引用） | live 文件 0 命中 |
| 10 | 文件名 | 0 | `*chinese*` / `*语文*` 文件名 | 唯一命中为两份复核报告文件本身；无语文数据文件 |

行数合计：143 + 18 + 78 + 6 + 4 + 6 + 5 + 3 = 263，与实测总数一致。

### 2.2 与 v9.9 实测（237 行，基线 0b60502）的差额对账

+26 行 = V99 复核报告自身新增 22 行 + V99-TRUE3D-REVIEW.md 新增 3 行 + mock-papers/README.md 新增 1 行（v9.9 版本日志，第 36 行“语文零新增”）。**无任何新增 live 残留。**

### 2.3 索引 / 计数实测（9da4c11）

- `shared-data/papers-index.json`：**468 条**（paper 248 + answer 220），分科物理 287、化学 48、数学 40、地理 34、生物 31、英语 28；**语文科目条目 0**。
- `shared-data/papers-structured/index.json`：已结构化 **61 套 / 1609 题**（`totalQuestions: 1609`），分科与 v9.10 合入一致；语文 0。
- `shared-data/mock-papers/index.json`：`totals` 为 22 套、结构化 16 套 / 306 题；语文 0。
- PENDING.md 待结构化标题已为 **165 套**（v9.10 Lane A 已清理，目标 226 套 − 已结构化 61 套 = 165，吻合）。

## 3. 工作区清理

### 3.1 删除的工作区旧草稿（1 个）

- `~/workspace/goals/xinjiang-gaokao-physics-tutoring/app-native-v99-nochinese`（分支 `v99-no-chinese-check`，HEAD `0b60502`）——已用 `git worktree remove --force` 删除，目录已不存在，`git worktree list` 中无残留。
- 删除前核对：
  - 该检出 `git status` 干净，仅 1 个未跟踪文件 `V99-NO-CHINESE-REVIEW.md`（77 行，为 v9.9 Lane E 的**部分完成草稿**，当时全库 grep 与 push 被系统安全提示拦截）。
  - 该草稿已被取代：`origin/v99-no-chinese-check`（5307a2a，v9.9 Lane E 全库 grep 实测完成版）已推送，且已合入 main（`266b4c8`），main 中的同名文件即完成版；草稿与完成版逐行 diff 证实完成版覆盖并取代了草稿内容。
  - 本地分支 HEAD `0b60502` 是 `origin/v99-no-chinese-check` 的祖先（`merge-base --is-ancestor` 为真），无未 push 的独有提交（ahead=0）。
  - 结论：删除不丢失任何独有内容。

### 3.2 删除的本地旧分支（17 个，均已合入 main 且远端已有）

逐个核对依据：`git branch --merged origin/main` 包含；远端 `origin/<分支>` 存在；`rev-list --count origin/<分支>..<分支>`（ahead）= 0；未被任何 worktree 检出。删除均用 `git branch -d`（安全删除，拒绝未合入者）执行：

| 分支 | 删除时 HEAD | 备注 |
|---|---|---|
| v92-fivepart | efc5d7d | 与远端一致 |
| v92-mock | fe7f43f | 与远端一致 |
| v92-models | 0afcbb2 | 与远端一致 |
| v92-papers | 247e43c | 与远端一致 |
| v92-ui | 83ae5cd | 与远端一致 |
| v93-fixes | cb1c36f | 与远端一致 |
| v93-math-ocr | 418cf08 | 与远端一致 |
| v93-papers-mock | a274a9d | 与远端一致 |
| v93-true3d | 415ef95 | 与远端一致 |
| v96-mock | dcb08d5 | 与远端一致；首次 `-d` 因上游错指 `origin/v95-mock` 被拒，先 `--set-upstream-to=origin/v96-mock` 更正后再 `-d` 成功（非强制删除） |
| v97-mock | 41190b5 | 本地 behind 远端 1 提交，ahead=0，无独有内容 |
| v97-no-chinese-check | da20b67 | 与远端一致 |
| v97-papers | 821b223 | 与远端一致 |
| v97-true3d-review | bd3d30c | 与远端一致 |
| v98-mock | d18e044 | 与远端一致 |
| v98-papers | 9a5f438 | 与远端一致 |
| v99-no-chinese-check | 0b60502 | 随 §3.1 工作区删除后删分支；本地 behind 远端 1 提交（5307a2a），ahead=0 |

删除后本地剩余 25 个分支；远端分支未动（本线只删本地分支指针）。

### 3.3 保留的分支（未删，原因逐项）

- **按任务保留**：`main`、全部 `v910-*`（v910-merge/v910-mock/v910-papers/v910-photosolve/v910-true3d）、全部 `v911-*`（v911-mock/v911-papers/v911-review）。注：v911-mock/v911-papers/v911-review 在 `--merged` 列表中出现只因其 HEAD 即 origin/main，不代表已完成，绝不能按“已合入”删。
- **未合入 main**：v910-mock、v910-papers、v910-true3d（待合入线合入）、v94-papers、v94-phys-review、v97-photosolve-test。
- **已合入 main 但远端不存在**（按任务“远端已有”条件保留）：v96-buildfix、v96-final、v96-integrate、v97-mock-fixed、v98-integrate。
- **已合入 main 且远端已有，但仍被其他 worktree 检出**（任务只授权删 v99-nochinese 一个工作区，其余检出未授权动）：v94-groove、v96-no-chinese、v96-papers、v96-photosolve、v96-true3d、v99-mock、v99-papers、v99-photosolve-test、v99-true3d-review。待其 worktree 退役后可再删分支。

## 4. 交合入线的事项（本线未改，只记录）

- **Models.swift:65 与 Models.kt:66 过期注释**：仍为“442 条：227 套试卷 + 215 份答案”。按任务由合入线修正，本线未碰。
- **任务书给定的修正值本身已过期，需合入线重测后再写**：本线实测 `papers-index.json` 为 **468 条**（paper 248 + answer 220），不是任务书所称 467 条（v9.9 在 0b60502 测得 467 条；v9.10 合入 v99-papers 后 +1 条，物理 286→287）。目标套数 226 套无误（PENDING.md 已为 226−61=165）。建议修正为“468 条：226 套试卷 + 242 份答案”（合入线请以合入后实测为准）。
- **同文件另两处过期注释**（亦请合入线一并核对）：`Models.swift:198` 与 `Models.kt:158` 仍为“结构化真题（14 套 / 442 题）”，实测已为 **61 套 / 1609 题**。

## 5. 遗留问题

1. **`/tmp` tmpfs 已满（512M，100%）**：各 lane worktree（v910-*/v911-*，每份约 58M）占满。本线工作正常，但后续 lane 在 /tmp 新建 worktree 或写临时文件可能失败；建议父级协调清理已废弃的 /tmp 旧检出（本线未擅自删他人检出）。本线排序等临时操作已改用 `~/tmp-scratch`。
2. v910 四分支（mock/papers/true3d/photosolve）仍待合入 main；R1–R4 修复在合入后才生效，合入后建议对 R1–R4 做一次回归确认。
3. 真 3D 仍无真机验证；185 个模型中除本报告点名者外，本线未逐项人工复核（程序化审计全量 0 问题）。
4. 本线动手清理：语文 0 处（无 live 残留可清）；真 3D 0 处（无新增返工）。
