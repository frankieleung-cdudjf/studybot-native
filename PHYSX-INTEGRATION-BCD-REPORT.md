# 物境 PhysX BCD 三线集成报告（physx-integration-bcd-1217）

基线 4803a64d。合入：线B physx-scenes-b-1217（b3f8b1e7，30 近似清零、
51 sceneKind 全专属）、线C physx-step3d-1217（8c4396f7，91/91 步骤
835 步 + DIY 后果台面）、线D physx-content-audit-1217（02572b8c，例题
298、题图 192、正文横线分数、硬指标 0）。版本 1.1.0 (3)。不合 main。

## 线A 未含（如实）

线A 资产包（119 贴图 / 25 器材，~/workspace/physx-assets-lineA-1217/）
未集成：需 Victoria 原话「同意在 physx 仓库建分支
physx-assets-lineA-1217、拷入线A资产包并集成、提交并 push 该分支，
不合 main、不出 IPA」放行，本轮未取得该原话，不假装已放行。
故本包仍为程序化 PBR、无外部高清资产，包体量级同 v1（约 3.3MB），
非缩水，是资产线未入包。降档明说：60fps 封顶、MSAA 2x（主舞台）/
DIY 台面 MSAA 4X、阴影图 1024/8 采样、单投影光、粒子/场线节点预算、
步骤台按需渲染。

## 冲突解决

- B→C：gen_pbxproj.py 一处，SWIFT_FILES 同时注册 Phys3DScenesB.swift
  与 PhysStepStage.swift，重生成 pbxproj。
- C→D：PhysDiy.swift 两处——后果卡合并线D PhysRichText 横线分数 +
  线C「在台面上重演后果」按钮；旧文字步骤卡按线C 删除（已由
  PhysStepStageView 3D 演出取代）。phys-steps.json 两副本取线C v2
  （91/91、835 步）再跑线D physx_fraction_normalize 归一化
  （97 字符串改写：斜线分数 18、俗分数 2、非分数斜线 77），
  shared 与 Resources 双副本逐字节一致。
- 自动合并核验：PhysIntegration implemented 55、approx 空表，
  数据 51 sceneKind 缺失 0；ExperimentsView 同时含 PhysStepStageView
  与 PhysRichText。

## 本地审计（Linux，非编译）

- scripts/physx_content_verify.py：errors=0（例题 298、题图 192 唯一
  192、考点 372、公式 158、考场解析 300、可见字符串 27205）。
- scripts/audit_physx_step3d.py：全过（91/91、DIY 69/69、835 步、
  effect 13/13）。
- 五份 JSON 双副本一致；冲突标记 0。

## CI / IPA / 闸门

- CI run 49966890655（722305cb，physx-integration-bcd-1217）：
  build-phys-ios + screenshots 双 job 全绿。
- IPA：PhysX-v1.1.0-722305cb.ipa，3,527,298 字节，
  SHA256 3565daa3f429c1a4de909ecff472d3dfdde76150a217ed2232c91bb8b4161f19；
  com.tifen.phys / 物境PhysX / 1.1.0 (3) / 最低 iOS 18.0，未签名
  SideStore 自签。包内 5 份 JSON 与审计字节一致。较 v1.0.0
  3,302,082 字节增 225,216 字节（BCD 代码+数据），非缩水；
  线A 资产未含故仍约 3.5MB 程序化 PBR 量级。
- 截图 72 张（30 页深浅 Large + 6 页深浅 AX3）逐张看：
  Large 深浅全部可读、无白曝光、无乱码、横线分数与题图正常、
  3D 场景/步骤演出/DIY 台面均有实体画面。
  AX3 缺陷如实：diy-bench 标题顶部裁切、experiment-detail 与
  scene-cyclotron 标签行右侧溢出裁切、step-pendulum 标题竖排
  占高、home 搜索框变巨大椭圆（可读）。
- Gate 1：Large 过 / AX3 未全过（上列裁切）。
  Gate 1b：未过（无触摸整圈/缩放两极/点选扫查，只有静态多机位）。
  Gate 2：过（content_verify errors=0、step3d 审计全过，
  可见字符串 27,205、硬指标 0）。
  Gate 2b：未全过（截图人工回读无镜像乱码，但无 OCR 全量回读）。
  Gate 3：过（题图 192 唯一 192，线D逐图复看）。
  Gate 4：本节如实标注。未真机，不称验收。

## 缺什么

- 线A 高清资产未含（见上）；thermal/energy 两场景为代表建模未逐条拆分。
- Gate 1b 触摸整圈旋转/缩放两极/点选扫查未过（只有多机位静态截图）；
  Gate 2b 未做 OCR 全量回读；真机帧率/发热未测，未真机不称验收。
