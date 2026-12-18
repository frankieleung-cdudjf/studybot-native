# 化境ChemX · macOS（Mac Catalyst）适配（线D）

与 iOS 同一工程、同一 scheme（`ChemLab`）同源构建，不另建 Mac 工程。
本轮双平台为 iOS + macOS，暂不做安卓；包体无上限。

## 工程配置（`ChemLab.xcodeproj/project.pbxproj`，target Debug/Release）

- `SUPPORTS_MACCATALYST = YES`
- `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO`（只出 Catalyst 入口，不与 Designed for iPad 混淆）
- `DERIVE_MACCATALYST_PRODUCT_BUNDLE_IDENTIFIER = NO`（与 iOS 同 `com.tifen.chem`）
- `MACOSX_DEPLOYMENT_TARGET = 15.0` → **最低 macOS 15.0**（2026-12-19 iOS 最低降至 16.0 时 Mac 目标保持 15.0 不变，不扩大 Mac 兼容面）
- `IPHONEOS_DEPLOYMENT_TARGET = 16.0`（iPad 第9代 iPadOS 16.6.1 可装；`TARGETED_DEVICE_FAMILY = "1,2"` universal 不变）
- `ENABLE_HARDENED_RUNTIME = YES`（为将来签名/公证预留；CI 未签名构建不嵌入 runtime 标志）
- `SDKROOT = iphoneos`、`TARGETED_DEVICE_FAMILY = "1,2"` 保持不变（Catalyst 正确形态）
- `gen_pbxproj.py` 的 `tgt_common` 已同步以上设置；注意该脚本的
  `SWIFT_FILES` 清单落后于手工加入的文件（DiyLab/ExamAnalysis 等），
  重跑前须先补齐清单，否则会丢文件——本次未重跑。
- `Info.plist` 增加 `NSSupportsAutomaticGraphicsSwitching = true`
  （双显卡 Mac 自动切换，3D 场景走独显）。
- AppIcon 增加 `mac` idiom 全尺寸（16/32/128/256/512 @1x/@2x，
  由 1024 原图缩放生成 `icon-mac-*.png`）。

## 窗口与交互

- 默认窗口 1280×860（约 3:2），`windowResizability(.contentMinSize)`；
  Catalyst 下 RootView 最小 960×640，周期表 18 列与 3D 详情不被压扁。
- 菜单栏/快捷键：⌘1 首页、⌘2 化合物、⌘3 实验、⌘4 元素周期表、
  ⌘5 收藏；外观三档（跟随系统/浅色/深色）可在菜单栏直接切换，
  与设置页同一 `AppStorage`，两端一致。
- 鼠标 orbit：全部 SCNView 经 `Chem3D.configure`
  （`allowsCameraControl` + `orbitTurntable` + inertia），Mac 上即
  鼠标拖拽旋转、滚轮缩放、Option 拖拽平移；点选原子/钻进标签的
  tap 手势在 Catalyst 下对应鼠标单击。
- 周期表：默认竖屏、点「横屏」才横屏是 iOS 规则不变；Mac 无设备
  方向，`Orientation.request` 在 Catalyst 下直接返回，横屏按钮
  隐藏，宽窗适宽全表、格宽封顶 76 防超宽屏巨块，窄窗仍可横滑。

## 渲染红线（两端同一代码，未放宽）

- 帧率硬上限 60fps（`RenderSettings.effectiveFPS` 钳制 +
  `Chem3D.configure`/`Industrial3D` 显式 `min(..., 60)`）
- MSAA ≤ 2x（`antialiasingCap` 封顶 2，低功耗/发烫关）
- 阴影贴图 ≤ 1024（`shadowMapSize` 768/1024）
- 外观三档跟随系统/浅色/深色不变

## CI（`.github/workflows/chem-macos.yml`）

push main 且 `chem-app/ios/**` 变更（或手动 dispatch）时，
macos-15 + Xcode 16 以
`generic/platform=macOS,variant=Mac Catalyst` 未签名构建，
校验 `SUPPORTS_MACCATALYST/MACOSX_DEPLOYMENT_TARGET`、Bundle ID、
`LSMinimumSystemVersion`、可执行文件架构与随包 `chem-data.json`，
整包 ad-hoc 签名（Apple Silicon 启动必需）后 ditto 打
`ChemLab-macOS.zip`，artifact 名 `ChemLab-mac-app`，
发布到 `chem-mac-latest` 标签（不碰 `chem-latest`/`latest-v9`/
`studybot-mac-latest`）。

首次打开被 Gatekeeper 拦截：右键 App → 打开，或「系统设置 →
隐私与安全性」允许；仍提示损坏时执行
`xattr -dr com.apple.quarantine /Applications/ChemLab.app`。

## 缺口 / 未验证（诚实标注）

- 本机无 Xcode，未做真编译、未出包、未真机/真 Mac 点验；
  以上为配置与代码级适配，首个 CI 构建才是编译验证。
- 未签名/ad-hoc 签名分发：无开发者证书、无公证、无 App Sandbox
  entitlements；上架 App Store 或正式公证分发时需补签名、沙盒与
  文件访问权限（JSON 导入导出走系统文件选择器，沙盒下可用）。
- Catalyst 为 iPad 式界面缩放（非原生 AppKit 侧边栏布局）；
  Tab 栏、导航、sheet 形态与 iPad 一致，宽窗内容区是否过疏
  需真 Mac 点验后决定是否做 Mac 专属布局分支。
- 与线B（调光 05a618a8）、线C（标杆 83c61d27）同基线 fd8e8aed
  并行，合入时注意 `True3DEngine.swift`/`PeriodicTableView.swift`
  的小冲突面（本线只动 configure 注释与周期表按钮/格宽钳制）。
