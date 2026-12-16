# 化境 ChemX 安卓整改线 G 报告（例题库 / 考场解析 / DIY parity）

分支 `chemx-android-parity-1216`，基线 `github/main` @ `471970f8`
（本仓 `origin` 是本地旧路径 remote，远端 main 为 `github/main`，与清查台账基线一致）。
未 push main、未集成、未出 APK。**本机无 JDK，未编译，待 CI**；代码核对 ≠ vivo X100 真机验收。

## 三项计数与覆盖

### 1) 例题库：53 题全量入 assets
- iOS 侧题源查清：无 chem-questions.json 文件，iOS 全量是 `Questions.swift`
  内置精选 34 题（选择 20 / 解答 14）；安卓原内置 19 题（选择 14 / 解答 5）。
- `chem-app/shared/gen_chem_questions.py` 从两端源码导出合并去重 53 题
  （选择 34 / 解答 19）写入 `chem-questions.json`（shared + 安卓 assets 两份字节一致；
  iOS 题源仍是 Swift 内置表，未在 iOS Resources 放未注册文件）。
- 斜杠分数（1/8 等）已转 `\frac{}{}` 横杠分数；上下标沿用 Unicode 规范写法。
- 接通入口：题库页（全量可搜可筛）、实验详情（新增）、物质/化合物/反应详情（既有
  QuestionSection，匹配升级为 substances/checkpoints/tags 强匹配 + 题干弱匹配）。
- 交互：选择题点选可改选，点「提交答案」才判对错并展开解析（提交前不显示答案），
  可再试一次；解答题点开才看分步解答与答案。答题记录只在提交时写入。
- 覆盖（按现匹配逻辑模拟）：实验 110/111、化合物 326/342、反应约 345/353
  有强/弱匹配题；其余详情页给精选通用题兜底，不空区。关联物质字段 55 个、
  考点 28 个、标签 108 个。
- 明说：这是与 iOS 同口径的精选例题（53 题），不是 StudyBot 五科大题库；
  不再是 18/19 题兜底冒充，题库页与首页均如实显示 53 题。

### 2) 考场解析：703 条全量入安卓
- `exam-analysis.json` 复制入安卓 assets，shared / iOS Resources / 安卓 assets
  三份字节一致（md5 38422673…）。
- 111/111 实验、每实验 ≥6 条、总计 703 条；五段「问题→具体回答→原理→
  易错点→变式」字段全非空（校验脚本逐条核）。
- 展示：实验详情下方专门区域（不在 3D 模型里堆字），点「看回答」才展开五段。

### 3) DIY：7 大类全量移植
- `diy-lab.json` 复制入安卓 assets，三份字节一致（md5 ff13f8d5…）。
- 计数：7 大类（制备 21 / 原理 21 / 有机 18 / 性质 14 / 鉴别 13 / 定量 12 /
  电化学 12）、111 实验、381 槽位、1415 选项（每槽恰 1 个正确、每选项有
  后果/纠错反馈）、268 个条件滑杆、556 个微观粒子、432 条点一下揭晓。
- 交互：选器材/试剂/电极（RadioButton 点选）→ 调条件（Slider）→ 开始反应；
  搭建阶段不泄露对错，开始后选错给出真实后果与纠错、可重选重搭，选对显示
  成功现象与进度（可暂停/重搭）；电化学有导线接通/断开、交换接法开关，
  断路开始会报断路后果；宏观搭建 ↔ 微观粒子切换（粒子身份/角色/电荷/
  起止/轨迹方向动画 + 逐粒子说明）；反应后点一下揭晓 432 问。
- 入口紧凑：首页「更多工具」一个 chip、实验列表一条紧凑卡、实验详情一条
  紧凑卡，不占首页大片。新增路由 DiyHub / DiyCategory / DiyBuild（28→31 条）。
- 3D 接口（缺口明说）：DIY 页微观舞台是 2D 粒子动画 + 标注，未内嵌 GL 3D；
  装置 3D 走既有 `Route.Experiment3D` 入口（搭建页「打开 3D 装置」），
  GL 渲染修复归线 A，线 A 修好后该入口即通，本线未改 gl3d 任何文件。
- 条件滑杆缺口明说：源数据无条件正确区间，滑杆只调值展示，不编造判分；
  电化学交换接法只反转微观流向展示，不编造对错判定。

## 现代安卓适配（Victoria 新要求落实）
- 不强行苹果风：新页面全部 Material3/Compose 原生控件（Card、FilterChip、
  RadioButton、Slider、Switch、Button/OutlinedButton、OutlinedTextField、
  LinearProgressIndicator）；底部 Tab 换 Material3 NavigationBar +
  NavigationBarItem（系统手势条 insets 由组件处理）。
- 预测性返回：Manifest `enableOnBackInvokedCallback=true` +
  `PredictiveBackHandler`，边缘手势进度驱动页面缩放/位移/透明度，
  取消回弹、完成才出栈（activity-compose 1.9.2，待 CI 编译确认）。
- edge-to-edge：沿用 `enableEdgeToEdge()` + statusBarsPadding，
  NavigationBar 处理底部 insets；外观跟随系统/浅色/深色三档沿用 Palette，
  新页面颜色全走 Palette（选择题对错色改半透明底，深浅两档都可读）。
- 手势不冲突：DIY/例题全点选，无横向拖拽；Slider 在内容区内，不抢边缘返回。
- 字体缩放：新页面字号走 MaterialTheme.typography、无固定高度
  （min 高度 ≥48dp 触控区），大字体不裁切；顺手修实验详情难度行 FlowRow
  换行 + 不软换行，防「难度竖排」。
- 动画保留丝滑质感：展开/收起 AnimatedVisibility、粒子轨迹动画、反应进度。
- 内部话术：新页面用户可见文案无「真 3D/逐件建模/PBR/兜底」等工程词
  （仅代码注释保留来源说明）。

## 改动文件
- 新增数据：`chem-app/android/app/src/main/assets/{chem-questions,diy-lab,exam-analysis}.json`、
  `chem-app/shared/chem-questions.json`
- 新增代码：`ParityData.kt`（考场/DIY 数据模型与容错加载）、`ExamAnalysis.kt`、
  `DiyLab.kt`（Hub/大类/搭建/微观/揭晓）
- 修改代码：`Questions.kt`（匹配 + 提交判分 UI + 题库页）、`Data.kt`
  （ChemQuestion 增 substances/checkpoints + 解析）、`MainActivity.kt`
  （3 路由 + ParityData 加载 + 预测性返回 + NavigationBar）、`Home.kt`
  （DIY chip + 题数）、`Experiments.kt`（DIY 入口 + 考场解析 + 例题 +
  难度行换行）、`AndroidManifest.xml`（预测性返回 opt-in）
- 新增脚本：`chem-app/shared/gen_chem_questions.py`（题库导出）、
  `chem-app/shared/validate_parity.py`（三份一致 + 计数校验）

## 校验
- `python3 chem-app/shared/validate_parity.py` 全部通过：三份一致（diy/exam/
  chem-data）、例题两份一致、703/111/≥6/五段非空、DIY 7/111/381/1415/
  556/432、每槽 1 正确、反馈全非空、例题 53（34/19）结构完整。
- 三个 JSON `json.tool` 解析通过；生成脚本可重复运行且结果不变。
- 无 JDK：未编译、未跑单测、未出 APK，待 CI；vivo X100 真机未验
  （预测性返回手势、NavigationBar insets、大字体、深浅两档须真机点验）。

## 与其他线冲突风险
- 线 B（方程式，25af2f4f）：同改 `Data.kt`、`Experiments.kt`（本线改
  ChemQuestion 解析与详情页尾部新增区块，B 线改方程式渲染区）——中风险，
  集成时按区块合并；本线未改 Equation.kt/Substance.kt。
- 线 C（周期表数据，5fbef4da）：同改 `Data.kt`（不同区域）、改 chem-data
  三份（本线未改 chem-data）——低-中风险。
- 线 A（3D）：本线未改 gl3d/Experiment3D.kt，只新增路由指向它；
  若 A 线改 MainActivity 导航/返回，与预测性返回/NavigationBar 可能冲突——中风险。
- 线 D/E（文案/乱码）：若改 Questions/Experiments/Home 文案，与本线同文件
  ——中风险；本线新文案已避内部话术，乱码扫描请覆盖新增三文件与三 JSON。
