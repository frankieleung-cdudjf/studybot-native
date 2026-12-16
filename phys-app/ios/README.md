# 物境 PhysX iOS（PhysLab）

高中物理独立专项 App，与化境 ChemX 同水准、蓝底调区分。先出 IPA（未签名，SideStore 自签），最低 iOS 18，Bundle ID `com.tifen.phys`，显示名「物境PhysX」，版本 1.0.0 (2)。

## 结构

```
phys-app/ios/
├── PhysLab.xcodeproj/        # 由 gen_pbxproj.py 生成（确定性 UUID）
├── gen_pbxproj.py            # 工程生成脚本（增删文件/数据后重跑）
├── make_icon.py              # 程序生成蓝底轨道摆球图标全尺寸 + 启动 Logo
└── PhysLab/
    ├── PhysLabApp.swift      # 入口 + 外观三档 + DEBUG 截图路由
    ├── RootView.swift        # 五 Tab：首页/实验/模型/考点/我的
    ├── Theme.swift           # 蓝底调视觉语言、外观三档、通用组件
    ├── Models.swift          # 数据模型（phys-data.json 解码结构）
    ├── DataStore.swift       # 数据层：读 phys-data.json，缺失回退样本
    ├── SampleData.swift      # 内置样本（12 实验/12 模型/6 册考点/16 公式/12 常数）
    ├── HomeView.swift        # 首页 + 四大重点专区（电学双层/复合场/天体圆周/波动单摆）
    ├── ExperimentsView.swift # 实验列表/详情
    ├── ModelsView.swift      # 模型列表/详情
    ├── TopicsView.swift      # 考点册→章→考点五段式
    ├── SearchView.swift      # 全局搜索
    ├── ToolsView.swift       # 公式库/常数表/计算工具
    ├── MineView.swift        # 收藏/进度 JSON 导出导入/外观/关于
    ├── Phys3D.swift          # 真 3D 参数化场景引擎（25 场景 + 双视角）
    ├── PhysDiy.swift         # DIY 实验台（69 实验/290 槽位/1160 选项）
    ├── PhysIntegration.swift # 五线集成适配：sceneKind 映射/例题考场/步骤/横线分数
    └── Resources/            # 五个 phys-*.json 数据包（与 phys-app/shared 同步）
```

## 数据接入（数据线/集成线）

把正式数据放为 `PhysLab/Resources/phys-data.json`（或 `phys-app/shared/phys-data.json`，CI 自动同步），然后重跑 `python3 gen_pbxproj.py` 注册打包。文件缺失或解码失败时 App 自动回退内置样本，不崩、不空屏；「我的 → 关于」会如实标注当前数据来源。

`phys-data.json` 顶层结构（字段缺省给默认值，未知字段忽略）：

```json
{
  "version": 1,
  "experiments": [{
    "id": "exp-pendulum-g", "title": "用单摆测重力加速度",
    "category": "波动", "summary": "…", "sceneKind": "pendulum",
    "apparatus": ["…"], "steps": ["…"], "phenomena": ["…"],
    "principle": "…", "errors": ["…"], "examPoints": ["…"],
    "exampleIds": ["q-001"], "tags": ["单摆", "波动单摆"],
    "difficulty": "重点", "durationMinutes": 25
  }],
  "models": [{
    "id": "model-orbit", "title": "卫星变轨", "category": "天体物理",
    "summary": "…", "sceneKind": "orbit", "principle": "…",
    "formulas": ["v = √(GM/r)"], "keyPoints": ["…"], "pitfalls": ["…"],
    "exampleIds": [], "tags": ["天体圆周"]
  }],
  "books": [{
    "id": "b1", "title": "必修第一册", "subtitle": "运动与力",
    "chapters": [{
      "id": "b1-c2", "title": "匀变速直线运动",
      "checkpoints": [{
        "id": "cp-001", "title": "匀变速规律",
        "core": "…", "derivation": "…", "formulas": ["v = v₀ + at"],
        "exampleNote": "…", "exampleIds": [], "pitfalls": ["…"],
        "tags": ["匀变速"]
      }]
    }]
  }],
  "formulas": [{
    "id": "f-001", "title": "单摆周期公式", "category": "波动",
    "expression": "T = 2π√(L/g)", "meaning": "…",
    "variables": ["T 周期", "L 摆长"], "conditions": "摆角小于 5°",
    "tags": ["单摆"]
  }],
  "constants": [{
    "id": "c-g", "name": "重力加速度", "symbol": "g",
    "value": "9.8", "unit": "m/s²", "note": "…"
  }]
}
```

约定：

- 分类名用架构口径：力学 / 电学 / 电磁 / 光学 / 热学 / 波动 / 原子（其余分类自动附后显示）。
- 四大重点专区按关键词/标签自动聚合：给条目打 `电学双层` / `复合场` / `天体圆周` / `波动单摆` 标签，或标题/摘要含专区关键词，即自动入区。
- `sceneKind` 取值：`pendulum` `projectile` `incline` `circular` `orbit` `electricField` `circuit` `magneticField` `compositeField` `wave` `generic`，未知值回退 `generic`。
- 考点的 `bookTitle`/`chapterTitle` 可省略，载入时按所属册章自动回填。

## 接口替换点（3D / DIY / 例题 / 考场解析线）

全部收敛在 `Phys3DPlaceholder.swift`，详情页调用方零改动：

- 3D：实现 `PhysSceneProviding.makeScene(kind:params:)` 替换程序化 SceneKit 场景；调用方只用 `PhysSceneView(sceneKind:params:)`，参数含幅度/速度/矢量开关/微观视角（电学双层）。
- DIY：替换 `PhysDIYSectionView` 内部交互（槽位/选错后果/纠错），入参 `(experimentTitle, apparatus)` 不变。
- 例题：实现 `PhysExampleProviding.examples(for:topic:)` 按 `exampleIds` 供真相关例题，替换 `SampleExampleProvider`。
- 考场解析：`Experiment.examPoints` 扩为结构化五段后替换 `PhysExamAnalysisSectionView` 渲染。

## CI

`.github/workflows/phys-ios.yml`：push `physx-**` 分支或手动 dispatch 触发，macOS runner 无签名 archive 出 IPA artifact（`PhysLab-ipa`），并跑模拟器截图矩阵（关键页 × 深/浅外观）上传 `PhysLab-screenshots`。不发布 release、不碰化境 `chem-latest`。
