# 物境 PhysX 五线集成报告（physx-integration-1217）

基线：iOS 骨架线 `physx-ios-1217`（2432daec，图标为 Victoria 指定原图）。
合入：数据线 phys-data.json（考点 372 / 实验 91 / 模型 84 / 公式 158 /
sceneKind 51 枚举）、3D 线 Phys3D.swift（25 场景，56ce8a55）、例题线
phys-examples.json（296 题）+ phys-exam-analysis.json（300 条，bf08f898）、
DIY 线 PhysDiy.swift + phys-diy.json（69 实验/290 槽位/1160 选项）+
phys-steps.json（69 实验 367 步，0910e4bc）。只出 IPA，不合 main。
版本升 1.0.0 (2)。

## 接线

- **数据**：五份 JSON 同步 `phys-app/shared/` 与
  `PhysLab/Resources/`，gen_pbxproj 注册打包，CI 从 shared 同步全部
  JSON 后重跑 gen。DataStore 新增扁平 schema 解码映射（册→章→考点
  372、实验大类按章归类、focusArea 转专区标签），骨架嵌套 schema
  兼容兜底、样本兜底保留。
- **3D**：删 Phys3DPlaceholder.swift，实验/模型/专区详情直用
  PhysSceneView(sceneKind:params:dualView:)（双视角开）。数据 51 枚举
  → 3D 25 场景：21 个直达、30 个近似映射（映射表在
  PhysIntegration.swift，如 tickerTape→uniformAccel、
  velocitySelector→compositeField、connectedBodies→atwood、
  resonance→damped），变轨/双星标题细化 orbitTransfer；未知枚举
  回退斜面台不崩。
- **DIY**：首页 DIY 入口卡 + 实验详情 DIY 区 + 我的页入口，均推入
  PhysDiyView（去掉其自带 NavigationStack 避免嵌套，外观 key 与
  App 三档统一 `phys.appearance.mode`）。
- **例题/考场解析**：按 topicKey 关键词别名打分映射到实验/模型/
  专区/考点/公式详情（脚本验证覆盖：实验 91/91、模型 84/84、
  考点标题+章名 372/372、公式 158/158）。例题每页 4 题，选择题
  支持多选点选、提交后揭晓对错与解析，解答题点开看参考答案；
  187 题题图 SVG 原图渲染（WKWebView 禁 JS、白底卡）。考场解析
  每页 6 条五段式点开揭晓（答/理/坑/变）。
- **步骤编排**：实验详情新增步骤编排演示（上一步/下一步/自动
  播放、动作中文名、镜头提示、自动化叙事），标题二元组匹配
  phys-steps.json，52/91 个实验命中展示；DIY 台内 69 实验步骤
  播放器全量。
- **横线分数**：公式表达式 ⁄ 排为真横线分数（分子上/分母下/横线
  只覆盖分子分母），公式库/公式详情/模型核心公式/考点公式统一
  PhysFormulaText。
- **文字清洗**：例题 source 中损坏的 URL 与内部话术（公开预览/
  原卷/自制参考答案等）已清洗 19+4 处；DIY 文本斜杠分数改写
  15 处。硬指标扫描：占位/待补充/TODO/原卷/公开预览/自制参考/
  补绘/入库/替换字符均为 0（8.000×10³、1.000 cm 为题面有效
  数字，非分值格式问题）。

## CI / IPA / 闸门

（CI 跑完回填）

## 缺什么（如实）

- 3D 25 场景覆盖数据 51 枚举靠近似映射 30 个，非逐枚举专属场景；
  数据线 params 未逐项接 3D 滑杆（3D 用自身参数规格与默认值）。
- 步骤编排在实验详情命中 52/91，未命中实验不显示该区（DIY 台内
  69 全量）；步骤为编排数据+文字播放器，3D 内逐帧夹具演出未接。
- 例题映射为关键词打分，非逐题人工对位；每页只展示映射主题前
  4 题、考场解析前 6 条，全量在数据包内。
- 正文行内 ⁄（考点推导等句子中）仍以分数斜线呈现，横线分数只覆盖
  独立公式行。
- DIY 台面器材为抽象建模（DIY 线已标注），非逐实验真实装置。
- 未真机点验：3D 帧率/发热、SVG 题图清晰度、深浅色与大字体以
  模拟器截图闸门为准，真机结论待 Victoria 点验。
