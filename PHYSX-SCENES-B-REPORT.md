# 物境 PhysX 慢工升级报告（physx-scenes-b-1217）

基线：`physx-integration-1217`（4803a64d）。独立 worktree/分支，只 push 本分支，
不合 main、不出 IPA 交付（CI 按 phys-ios.yml 自动构建验证，artifact 不作交付包）。

## 做了什么

- 新增 `phys-app/ios/PhysLab/Phys3DScenesB.swift`（约 2830 行）：v1 的 30 个
近似映射 sceneKind 逐个改为专属真 3D 场景，每场景含自己的装置建模、
2–4 个参数滑杆、实时读数（与 3D 同一套物理公式）、宏观↔微观/场双视角、
矢量箭头开关、billboard 标签（任意角度正读不镜像）。相机沿用自研轨道
相机：yaw 360° 无钳制、pitch ±80°、捏合缩放、双击复位。
- 30 个专属场景：atomic 玻尔能级/光谱、boardBlock 板块相对滑动、
connectedBodies 连接体整体隔离、conveyorBelt 传送带共速划痕（含反向初速）、
cyclotron 回旋加速螺旋、doppler 波前压缩、doubleRod 双棒共速、
electronDrift 电子漂移 vs 电场光速、emWave 电磁波 E/B 垂直传播、
energy 机械能账本、forceSynthesis 平行四边形、frameField 线框进出磁场
Φ-t/i-t 同步图、freeFall 频闪、hallEffect 霍尔电压极性、lcOscillation
电场能↔磁场能、magneticCircle 有界磁场临界、massSpectrometer 同位素分离、
nuclear α/β/γ 偏转+半衰期统计、polarization 马吕斯定律、powerSource
U-I 描点拟合+电源内部微观、reactance 感抗容抗相位、rectifier 整流滤波波形、
resonance 巴顿摆、sensor 热敏/光敏分压校准、shielding 法拉第笼/尖端放电、
standingWave 节点波腹、thermal 油膜法、tickerTape 纸带点距、
totalReflection 临界角+光纤、velocitySelector 三粒子轨迹对比。
- 接线（最小改动，防与其他线冲突）：Phys3D.swift 标题/微观名/公式/参数/
读数/分发六处回退到线 B 目录；PhysIntegration.swift 的 implemented 扩为
55（25+30），approx 近似映射表清零（保留空表兼容）；gen_pbxproj.py 注册
新文件并重生成 pbxproj。
- 计数（脚本逐个核对）：数据 51 sceneKind 全部直达专属场景（21 原直达 +
30 本线新增），近似映射 30→0；线 B 覆盖实验/模型条目 73/175（其余
102 条原已直达）；titles/microNames/formulas/specs/readouts/dispatch/
场景函数各 30/30 对齐；实验 91、模型 84 总数不变。
- 降档明说（与 v1 一致）：60fps 封顶、MSAA 2x、阴影图 1024/8 采样、
单投影光、粒子/场线节点预算；程序化 PBR、无外部高清资产（资产线 A 负责）。

## 缺什么 / 未验证

- 未真机点验：360° 旋转手感、标签可读性、帧率发热待 iPhone 实测；
Gate 1b 交互扫查与 Gate 2b 渲染文字回读未过（需模拟器截图逐张看 +
标签像素回读），本线只做了数据层计数与文字扫描（内部话术/占位 0，
「电源内部」等为正常物理表述）。
- thermal 一个场景以油膜法为代表，表面张力/毛细/热机/熵增等同 kind 条目
共用此场景，未逐条拆分；energy 以机械能轨道为代表，机车启动未单独建模。
两处如需再拆分，建议集成时按标题细化映射（同 orbit→orbitTransfer 先例）。
- 部分场景为物理正确的示意模型（如回旋轨迹螺线、双棒指数趋近共速、
传感器电阻经验公式），读数公式为课本公式，动画时间尺度经压缩。

## 怎么验收（集成出包后真机）

1. 电学：electronDrift 看电子慢漂移 vs 电场脉冲；powerSource 拖 R 看
U-I 工作点沿直线移动、截距=E；velocitySelector 拖 v₀ 看三轨迹与当前轨迹。
2. 磁场复合：cyclotron 螺旋半径渐增；magneticCircle 拖 B/v/宽度看穿出↔
返回临界；massSpectrometer 两同位素底片分离随质量比变化。
3. 力学天体波动：boardBlock 拖拉力看打滑临界；conveyorBelt 反向初速看
划痕；standingWave 切 n 看节点波腹；resonance 改驱动摆长看共振转移。
4. 每场景整圈旋转+缩放两极+双视角切换，查遮挡/白曝光/标签乱码；
持续运行几分钟看发热掉帧。

## CI 验证

- run 49955893052（f80cce36）：build-phys-ios 与 screenshots 双 job 全绿。
  编译期修过三目运算符 `?`/`??` 空格与冒号空格三处（23db0415→f80cce36）。
- 截图 artifact 已产出但本线未逐张看、未做标签像素回读，Gate 1/1b/2b
  仍按未过标注，集成时补。
