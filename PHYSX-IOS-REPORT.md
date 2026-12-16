# 物境 PhysX iOS 骨架 UI 线报告

分支 `physx-ios-1217`（基于 `acb7fbfd`），只写 `phys-app/ios/**`、`.github/workflows/phys-ios.yml` 与本报告，未改化境、未合 main。对齐架构 `~/workspace/proactivity/physx-detailed-architecture.md`（含 2026-12-17 四大重点专区指定）。

## 做了什么

- **工程**：`phys-app/ios/PhysLab.xcodeproj`（`gen_pbxproj.py` 确定性 UUID 生成，做法同化境）+ 共享 scheme。Bundle `com.tifen.phys`，显示名「物境PhysX」，1.0.0 (1)，最低 iOS 18，未签名 SideStore 包。
- **图标**：Victoria 指定原图 `~/workspace/imagine_media/media-generation-square-app-icon-artwork-center-0-2f0339bb-47a6-4a8f-b022-ce3c649bf12d.webp`（深蓝玻璃砖 + 发光原子轨道），`make_icon.py` 按玻璃砖外框满幅裁切（132..1468）生成全尺寸 20–1024px + 启动屏圆角 LaunchLogo，无白角；集成以此为准。原图缺失时脚本回退程序生成占位。
- **五 Tab**（毛玻璃 Tab/导航栏、内容区标准卡片、外观跟随系统/浅/深三档）：
  - **首页**：搜索入口 + **四大重点专区置顶**（电学双层/复合场/天体圆周/波动单摆，2×2 大卡，专区详情含攻坚路线 + 3D 舞台 + 相关实验/模型/考点/公式自动聚合）+ 分类宫格 + 精选实验横滑 + 精选模型 + 今日例题（按日轮换专区）+ 公式/常数/工具/搜索入口。
  - **实验**：分类筛选（力学/电学/电磁/光学/热学/波动/原子…）+ 搜索；详情含 3D 舞台（幅度/速度滑杆、矢量开关、电学微观视角开关）→ 器材/步骤/现象/原理/误差 → DIY 实验台 → 考场解析 → 例题。
  - **模型**：分类筛选 + 搜索；详情含 3D 舞台 → 原理 → 核心公式 → 要点 → 易错 → 例题。
  - **考点**：册（必修1/2/3+选必1/2/3）→ 章 → 考点逐级展开（默认展开第一册第一章），详情五段式（核心/推导/公式/例题/易错）；顶部公式库/常数表/计算工具入口。
  - **我的**：收藏（实验/模型/考点/公式）、已学计数、进度 JSON 导出（分享）/导入（合并去重不覆盖，含外观恢复）、外观三档、工具入口、关于（含数据来源如实标注）。
- **全局搜索**：实验/模型/考点/公式/常数分组直达，空查询时给热门词 + 专区直达。
- **公式页/常数页/计算工具**：公式分类筛选+详情（表达式/含义/变量/条件）；常数表搜索；16 类可算小工具（单摆、波速、自由落体、匀变速、平抛、纸带、圆周、卫星、欧姆、闭合电路、交流有效值、变压器、洛伦兹半径、电场加速、碰撞、光子能量）。
- **数据层**：读 `PhysLab/Resources/phys-data.json`（CI 可从 `phys-app/shared/phys-data.json` 同步并重跑 gen 注册打包）；宽容解码（缺字段给默认值）；文件缺失/解码失败回退内置样本（12 实验/12 模型/6 册 17 考点/16 公式/12 常数，覆盖四大专区），不崩不空屏。数据格式与标签约定见 `phys-app/ios/README.md`。
- **接口层** `Phys3DPlaceholder.swift`（集成线替换点，调用方零改动）：`PhysSceneView(sceneKind:params:)` 当前为程序化 SceneKit 真场景（11 类：单摆/抛体/斜面/圆周/天体轨道/电场/电路电子流/磁场螺旋/复合场偏转/机械波/原子轨道，可旋转缩放、60fps 封顶、矢量标注、微观视角）；`PhysDIYSectionView` 可选器材校验；`PhysExampleProviding` 协议 + 原创样本例题点选判分揭晓；`PhysExamAnalysisSectionView` 要点渲染。
- **CI** `.github/workflows/phys-ios.yml`：push `physx-**`（限 phys-app/ios 与 workflow 路径）或 workflow_dispatch 触发；macos-15 + Xcode 16 无签名 archive 出 IPA artifact `PhysLab-ipa`；截图 job 模拟器矩阵（16 关键页 × 深/浅 Large + 首页/实验详情 AX3 抽查）上传 `PhysLab-screenshots`。只出 artifact，不发 release、不碰 chem-latest。

## CI 验证

- 首跑 run 49892557954 红：启动屏约束属性笔误（firstAttribute 重复），已修（34acce37）；该 run attempt 2 因 mac runner 排队 15 分钟被取消，rerun 后双 job 绿（run 49893213108）。
- 图标换指定原图后终跑 **run 49897911727 双 job 全绿**（build-phys-ios + screenshots，commit 03716814）：https://github.com/frankieleung-cdudjf/studybot-native/actions/runs/49897911727
- IPA artifact `PhysLab-ipa`（id 17048080010，2,537,182 字节，2027-01-15 到期）：PhysLab.ipa 2.4M，sha256 `f1737d9954c4a6bc09b9291a1470069a9aae18c9c91db46d9e3c5d0cc927a380`，Bundle `com.tifen.phys` / 物境PhysX / 1.0.0 (1) / 最低 iOS 18，无 phys-data.json（样本兜底，包体小是骨架无资产所致，集成数据与 3D 资产后将显著增大，不得以此包体判断缩水）。
- 截图 artifact `PhysLab-screenshots`（id 17045749363，47,345,199 字节）：36 张（16 关键页 × 深/浅 Large + 首页/实验详情 AX3 × 深/浅）。已抽看首页浅色、电学双层专区深色：四大专区置顶、3D 电场场景、滑杆/微观开关、深浅两档均正常渲染，无黑字压深底、无裁切。

## 缺口 / 待集成线

- 正式数据未入包：当前为内置样本（关于页已标注），数据线产出 `phys-data.json` 后自动接管；考点 300+/实验 80+/模型 60+/公式 120+ 为架构目标，本线只搭骨架与样本。
- 3D 为程序化 SceneKit 场景，非化境标杆级 PBR 手工建模；真 3D/步骤自动化/宏观↔微观双视角由 3D 线替换 `PhysSceneProviding` 实现。
- DIY 仅选器材校验，槽位/选错后果/纠错由 DIY 线扩；例题为原创样本，例题线按 `exampleIds` 供真相关例题；考场解析为要点列表，解析线扩结构化五段。
- 图标已换 Victoria 指定原图满幅裁切版；无 Mac Catalyst（本线只出 IPA）；未真机点验，截图闸门为模拟器图，详情页截图为独立导航栈（无底部 Tab 栏）与真机推入有别。
