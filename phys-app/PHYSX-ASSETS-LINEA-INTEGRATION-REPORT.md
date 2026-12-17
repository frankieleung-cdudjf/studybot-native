# 物境 PhysX 线A高清资产集成报告（1.2.0 build 4，2026-12-17）

状态：**已集成、CI 双绿、IPA 已出；未真机点验，不得称达标/已验收。**
分支 `physx-assets-lineA-1217`（基于 BCD 集成 HEAD cfe22700），未合 main。

## 交付物
- IPA：`~/workspace/your_files/physx/PhysX-v1.2.0-d4477a2a.ipa`
  - 字节：184,542,179（184.5 MB，对标化境 ChemX 1.5.1 的 158,942,423 字节之上）
  - SHA256：98f801e36a1de3fc729da582acac6b3de7e633a559276efe30185bdbfdffd24c
  - 版本 1.2.0 (4)，bundle id com.tifen.phys，最低 iOS 18.0，未签名 SideStore 自签
- CI run 49989706965（commit d4477a2a）：build-phys-ios + screenshots 双 success
- 包内资产：477 文件（55 OBJ + 55 MTL + 361 PNG + 3 manifest 等），
  未压缩 337,845,795 字节，与资产源目录逐文件一致（diff -rq identical）

## 资产（线A扩容最终版，校验 PASS）
- 55 件逐件建模器材，1,619,226 三角面，动态件独立 group 名
  （needle/bob/slider_block/cart_body/moving_plate/parcel/coil/crank 等）
- 361 张贴图：88 套 PBR 四图（4096）+ 9 张场景/IBL 单图（8192）
- albedo 通道最大值 235（防白曝光），无重复文件，manifest 零不一致

## 接线
- `PhysHDAssets.swift`：自写字节级快速 OBJ 解析器（iOS 无
  SCNScene(mdlAsset:)/SCNNode(mdlObject:) 桥接，化境先例同结论）；
  一 group 一节点多材质 element；原型缓存 clone；材质按 usemtl 名换
  高清 PBR；贴图 ImageIO 缩略解码封顶 1024（降档明说，资产全量随包）
- Phys3D：HD 蓝展厅背景+IBL、曝光封顶、舞台/地面平铺 PBR；
  PhysMat 全部 HD 优先、缺失回退程序材质（不以灰冒充）
- gauge() 全量换 HD 电表（电流/电压/灵敏电流计，表盘正读、针 group 驱动）
- 55 件器材全量上台：电学（电源/变阻器/电阻箱/电容/螺线管/变压器/
  示波器/万用表/闸刀开关/导线/干电池/验电器/指南针/电磁铁/电动机/
  发电机）、光学（光具座/双缝/分光计/凸透镜组/三棱镜/光源）、
  力学（斜面/小车/气垫导轨/打点计时器/单摆/弹簧振子/弹簧测力计/
  天平/杠杆/滑轮/抛射器/陀螺/牛顿摆/传送带）、热学（温度计/气压计/
  量筒/水槽）、波动（水波槽/音叉）、天体（卫星）、测量（游标卡尺/
  螺旋测微器/秒表）等；动态件 group 与参数同步（滑片随 R、动极板随板距、
  线圈/摇柄随 θ、摆球随摆角、包裹随传送带等）
- DIY 台面/步骤台复用同一舞台与材质

## 降档明说（不悄悄缩水）
- 均衡档 60fps 封顶 + MSAA 2x + 阴影 1024；DIY 高清档 60fps + MSAA 4x
- 贴图资产全量高清随包（4096/8192），运行时解码封顶 1024 防爆内存/发烫/首开卡顿

## 闸门（如实）
- Gate 1 截图矩阵：88 张已逐张核（深浅 Large + AX3）；重点 scene 页
  （circuit/transformer/opticsLens/interference/pendulum/incline/
  acGenerator/capacitor/powerSource/conveyorBelt）深浅均渲染出图；
  仍有 6 张启动页未出图（diy-bench 深浅 AX3、diy-bench 浅 Large、
  diy-bench-ok 浅、experiment-electric 浅、step-emf 浅）——模拟器 Debug
  首开加载重场景超时，未全过
- Gate 1b 3D 交互扫查（360°/缩放两极/点选）：无真机/模拟器交互手段，未过
- Gate 2 用户可见文字扫描：内容审计 errors=0（例题 298、题图 192 唯一、
  考点 372、公式 158、考场解析 300、可见字符串 27205）；步骤审计
  91/91 实验、DIY 69/69、835 步全过
- Gate 2b 渲染文字回读：电路场景电表表盘 V/A 与刻度数字正读无镜像、
  无白曝光、无乱码（截图实测）；其余表盘/刻度未逐个回读，未全过
- Gate 3 题图逐题对应：审计 unique_figures=192 一致，过（同 BCD）
- Gate 4 出包如实标注：本报告即标注

## 缺什么 / 风险
- 未真机点验：首开重场景加载时长、连续运行发热/帧率、360° 旋转金属反射、
  表盘可读性、器材遮挡均以 iPhone 真机为准
- 模拟器 Debug 仍有 6 张重页面 20 秒内未出图；Release 真机预期显著更快，
  但未实测，不得宣称已解决
- 地球为风格化大陆（资产线如实标注）；部分器材在后排/前排为陈列位，
  与主演示装置并置，个别角度可能遮挡
- 中间快照（93MB）已入 git 历史，最终版提交增加仓库体积

## 真机验收清单（Victoria）
1. SideStore 安装 1.2.0(4)，冷启动进直流电路/变压器/双缝/单摆，
   计时首开出图、表盘数字正读、针随参数动
2. 360° 旋转+捏合缩放两极，金属反射/玻璃/木纹质感，无白曝光
3. 连续运行 5 分钟看发热与帧率（均衡档 60fps/MSAA2x/解码1024）
4. 抽查地球/卫星、凸透镜组、牛顿摆、电磁铁、DIY 台面
5. 深浅色+大字体各过一遍重点页
