# v9.87 3D 图形演示全量动画修复报告

Victoria 真机截图：播放无动静、化学静止仪器。授权：2026-12-13 00:15「同意」
（处理克隆仓库、运行脚本测试构建并 push main）。

## 审计（scripts/audit_3d_animation.py，逐模型计数）

模型总数 205 = 真 3D 185（数69/物47/化50/生19）+ 地理 2D 16 + 内置 4（正弦/平抛/弹性碰撞/原电池）。
27 类场景：curve51 bio19 mol17 solid15 beaker13 circuit8 lattice8 reaction6 lens6 track6
wave5 piston5 sphere4 magnet3 orbit3 efield2 vessel2 electro2 plant2 及 field/mitosis/
groove/drop/decay/pendulum/doubleslit/collision 各 1。

修复前：
- 播放驱动：iOS 定时器只对 groove3d（1/205）推进 progress，其余点播放纹丝不动；
  安卓渲染器内部 playT 自行循环，与进程滑杆/读数脱节（滑杆不动）。
- 场景随进程变化：iOS 75/185、安卓 60/185；125 个模型至少一端静态
  （curve51/bio19/mol17/lattice8/piston5/sphere4/efield2/vessel2/decay1/doubleslit1
  构建不引用 progress，solid15 安卓端静态）。
- 滑杆联动：progress 与 params["prog"] 单向（参数→进程），读 prog 的场景
  （工业反应器/有丝分裂/电路充电）拖进程滑杆不动。

## 修复（双端同口径）

1. 播放驱动全量：iOS Timer / 安卓 LaunchedEffect 对全部 205 模型推进 progress
   单数据源；圆槽按真实物理时长播完停住，其余 8 秒一轮自动循环；
   播完再点播放从 0 重播。进程滑杆改为连续（去 step 跳变）。
2. 滑杆联动：progress ↔ params["prog"] 双向同步；安卓渲染器删除内部 playT，
   场景/滑杆/实时读数/步骤高亮全部随同一 progress。2D 地理/内置画布 t 改为
   progress 驱动，播放与拖杆一致。读数面板首行加进程百分比实时变化。
3. 进程动态层 buildProgressOverlay（双端，覆盖全部 27 类场景，标注走
   lbl-letter/fx，坐标/字母/数值/纯模型开关与 360° 旋转缩放照常）：
   - 化学 beaker/reaction/electro/plant：气泡连续上升、沉淀/产物层随进程增厚、
     液面上方气体逸出、电子/离子定向移动带身份标注（e⁻/离子、气体↑、沉淀生成）；
     原有变色/液面/析出随进程保留。
   - 数学 curve：动点 P 沿函数（表达式求值）/椭圆（焦半径连线）/圆/抛物线/双曲线
     描迹并标注坐标，向量/统计扫描线推进；solid/sphere：截面平面扫掠+动点。
   - 生物 bio/mitosis：物质/能量粒子沿螺旋路径流动。
   - 物理：piston 分子热运动、efield/field/magnet/circuit 试探电荷/e⁻ 定向移动、
     vessel 粒子运动、decay 未衰变核随进程减少、doubleslit/lens/wave 光子/波前传播、
     track/orbit/drop/pendulum/collision/groove 轨迹进度辉光；mol/lattice 电子绕核+离子迁移。

修复后审计：播放驱动全量 True（双端）、场景随进程变化 185/185（双端）、
滑杆 prog 同步 True（双端）、静态模型 0，AUDIT PASS。

## 编译与边界

- 双端免费编译：GitHub Actions（ios.yml/android.yml），结果见提交后 CI。
  本地无 Swift/Kotlin 编译器、Gradle wrapper 下载受阻，未本地编译，不冒充。
- 不发中间包；18 道不动；v8.3 不动；不付费。
- 真机效果（播放动静、化学现象、360°/标注/读数）待 Victoria 在 iPhone 点验，
  未真机验证前不宣称已修复到真机。
