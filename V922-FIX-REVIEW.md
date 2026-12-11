# StudyBot v9.22 Lane A 复核文档：v9.21 遗留修复

- 基线：`origin/main = 3b30116`（v9.21 merge）
- 分支：`v922-fix`（独立 worktree `app-native-v922-fix`），已 push，未合入 main，未发包
- 范围：仅 5 个文件（iOS/Android 真 3D 视图各 1、三份 `question-manifest.json`）
- 红线：未发安装包；18 道三电荷题未动；v8.3 `app/` 未动（只读核查其 `packages/` 计量）；无付费、无账单操作；未编造题目或答案；未用真实 Key、未索要 Key

## 1. Builder 兜底对齐（向量组 + 等差和）

`p(k, def) = params[k] ?? def`：数据带参时取数据 `def`，兜底只在缺参场景触发。
权威数据默认取自三镜像一致的 `demo-true3d-batch6.json`（md5 `db595405…`，三份相同）：

| 模型 | 数据默认 a | 数据默认 b | 改前 builder 兜底 | 改后 builder 兜底 |
|---|---|---|---|---|
| math-vector-proj | (2,1) | (3,0) | (2,1)/(1,2) | (2,1)/(3,0) |
| math-vector-dot | (3,0) | (2,2) | (2,1)/(1,2) | (3,0)/(2,2) |
| math-vector-angle | (3,1) | (1,3) | (2,1)/(1,2) | (3,1)/(1,3) |
| math-vector-add | (2,1) | (1,2) | (2,1)/(1,2) | 不变（已一致） |
| math-vector-coord | (2,1) | (1,2) | x1/y1/x2/y2 (2,1)/(1,2) | 不变（已一致） |
| vector-collinear / decomp | (2,1) | — | (2,1) | 不变（已一致） |
| math-chart-arith-sum | a₁=1、d=1、n=5 | — | d=2 | d=1 |

改动位置：

- iOS `ios/StudyBot/True3DViews.swift`：builder 约 :4153–4167（共享分支改为按形状取 `def` 元组）；等差和 builder :4228、:4236（`p("d", 2)` → `p("d", 1)`，含柱体项与 `Sₙ` 标签两处）。
- Android `android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt`：builder 约 :3549–3561（`when (shape)` 取 `doubleArrayOf` 默认）；等差和 builder :3599（`p("d", 2.0)` → `p("d", 1.0)`；Android builder 只有柱体，无 `Sₙ` 标签，`Sₙ` 只在读数侧）。

## 2. vector-dot / vector-angle 各自默认 + conic-chord

- **v9.21 遗留错误纠正**：v9.21 把 proj/dot/angle 三个读数侧兜底统一写成 (3,0)，但 dot、angle 各自数据默认分别是 b=(2,2)、b=(1,3)，(3,0) 只是 proj 的。本轮按“各模型自身数据声明为准”纠正：
  - dot 读数侧（iOS :5209、Android :4646）：`ax=3, ay=0, bx=2, by=2`，注释注明 v9.21 误写；
  - angle 读数侧（iOS :5214、Android :4654）：`ax=3, ay=1, bx=1, by=3`，注释注明 v9.21 误写；
  - builder 侧与读数侧同步为同一组默认（上表），缺参时画面与读数一致。
  - proj 读数侧 (3,0) 本就正确，未动；add/coord/collinear/decomp 读数侧已与数据一致，未动。
- **conic-chord**（数据 `r def=4, d def=1`）：builder 与读数两端 `p("r", 2)` → `p("r", 4)`，`d=1` 不变。iOS builder :4085、读数 :5168；Android builder :3499、读数 :4581。缺参默认弦长由 `2√(4−1)=3.46` 变为 `2√(16−1)=7.75`。
- 注意：任务只点名 bx/by，但 dot/angle 的 ax/ay 数据默认也与旧兜底 (2,1) 不同（dot a=(3,0)、angle a=(3,1)）；只改 bx/by 会导致缺参画面仍偏离数据默认画面，故四分量一并按数据声明对齐，见上表。

## 3. question-manifest.json（三份）

### 3.1 任务前提核查结果：基线三份本就相同，“三份不同”不成立

- 基线 `3b30116` 上三份 md5 均为 `3dee35582f4b552ba8ec4e03fbcb0cb6`，逐字节相同。
- 全仓库历史核查：该文件自创建提交 `f06a7e3` 起即为 `builtAt 2026-12-08 11:37、totalStructured 9115、downloadable 16 项`，从未出现过 `builtAt 09:13 / totalStructured 119 / downloadable 为空` 的版本。
- 结论：任务描述中的“09:13/119 版”在 `app-native` 仓库历史中不存在；“119”实为 builtin 向量题库的计数，不是总数。未凭猜测改写历史，见下实测。

### 3.2 以实测数据为准的逐项核对

- builtin：`shared-data/questions/vector-bank.json` 实数 119 道（ID `PHY-11-0001`–`PHY-11-0119`），与 manifest 一致。
- downloadable 16 项：逐项数本地上传源 `app/packages/*.json`（v8.3 目录，只读核查，未修改），题数全部与 manifest `count`/`structured` 一致，求和 8996；`119 + 8996 = 9115 = totalStructured` ✓。
- bytes：16 项中 15 项与本地文件字节数一致；唯一偏差 `chem-xb1-ch3`：manifest 记 379872，本地文件与 GitHub 托管文件均为 **383112**（GitHub Contents API 实测 `size: 383112`，sha `317b52a0…`；其余 15 项托管 size 亦逐项核对一致：2438459、9232、207532、30025、2、650177、932745、971656、1348178、3662176、5998068、4028835、4467519、2408597、370034）。
  - 成因：manifest 建于 2026-12-08 11:37；其后 v7 数据修复提交 `d1f4cf2`（2026-12-08 23:11 +0800，化学 6 道单选去重字母、46 道截断答案补全）改了该文件并重新上传，manifest 的 bytes 未同步刷新。题数未变（176 道），只改 bytes。
- `totalPdfPacks: 2` 与 `pdfPacks` 2 条一致；`chitoh` 占位文件 2 字节（`[]`）与托管一致。

### 3.3 再生权威 manifest

- 仅改两处：`chem-xb1-ch3.bytes` 379872 → 383112；`builtAt` 2026-12-08 11:37 → **2026-12-12 03:13**（再生时间戳）。其余内容逐字节保留（1 空格缩进格式、末尾无换行均保留）。
- 三份同步为同一内容，新 md5 均为 `b12f7e099287f41ff45ab89f71bfc787`：`shared-data/question-manifest.json`、`ios/StudyBot/Resources/question-manifest.json`、`android/app/src/main/assets/question-manifest.json`。
- 范围说明：本 manifest 只覆盖 builtin 向量题库 + 16 个 downloadable 练习包；真题/模拟卷由 `papers-index.json` 与 mock-papers 索引另行管理（`papers-index.json` 科目分布：数学 49、物理 291、英语 29、化学 51、地理 43、生物 44，共 507 条，无语文），不在本次再生范围内。

## 4. 改后验证

- **JSON 有效**：三镜像全部 `*.json` 解析通过，0 失效。
- **三镜像 md5 一致**：manifest 三份 `b12f7e09…`；demo-true3d-batch6.json 三份 `db595405…`（未改动）。
- **数值复算**（Python 独立复算，与代码公式同口径）：
  - 向量组 a=(2,1)、b=(3,0)：a·b = 6 ✓；投影数量 = 6/3 = 2.00 ✓；θ = arccos(6/(√5·3)) = 26.57° ✓；
  - 等差和 a₁=1、d=1、n=5：逐项 1,2,3,4,5，S₅ = 15 ✓；
  - dot 自身默认 a=(3,0)、b=(2,2)：a·b = 6；
  - angle 自身默认 a=(3,1)、b=(1,3)：θ = arccos(6/10) = 53.13°；
  - chord r=4、d=1：l = 2√15 = 7.75（旧 r=2 时为 3.46）。
- **禁词**：`叉乘|叉积|混合积|行列式` 在 `*.json` + `*.swift` + `*.kt` 全库 0 命中。
- **语文 live 残留 0**：沿用 v9.21 口径 `grep -rnI --exclude-dir=.git -e '语文' -e 'chinese' -e 'Chinese' .`，共 596 行（v9.21 时 563 行，+33 行全部落在非 live 分类：复核报告 .md 402 行、英语试卷内容 Chinese、模拟卷/真题索引与“语文零新增”删除声明 JSON 177 行、测试注释 16 行 kt、`build.gradle.kts` 1 行）；生产代码仅 2 行 ML Kit `ChineseTextRecognizerOptions`（OCR 中文识别器标识，非语文学科内容，与 v9.21 相同）；`papers-index.json` 科目 6 科无语文；本线改动的 5 个文件 0 命中。
- **改动面**：`git diff --stat` 5 文件，+47/−26 行；三电荷题、v8.3、其余模型与数据均未动。
- **编译**：本机无 swiftc/kotlinc/gradle，未做本地编译；双端编译走 CI（同以往 lane）。

## 5. 遗留观察（本次未改，超出本线范围）

- `conic-circle-std` / `conic-line-circle` / `conic-tangent` 的 `r` 兜底 builder 与读数均为 2、自洽，但数据默认均为 `r=3`（与 conic-chord 同类问题，仅 chord 在本线任务内）。建议后续 lane 一并按数据声明对齐。
- `chart-sum-geo` 的 `q`/`n` 兜底 builder 与读数均为 0.5/5、自洽，但数据默认 `q=2、n=10`（q=2、n=10 时柱体过高，疑为刻意取的展示默认值，需定夺后再动，本轮未改）。
- `vector-decomp` / `vector-collinear` 的 builder 共享分支仍会算一份无用的 bx/by 默认（画面未使用，外层箭头已抑制），无功能影响。
