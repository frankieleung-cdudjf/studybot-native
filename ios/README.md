# StudyBot v9 — iOS 原生端（SwiftUI）

iOS 27 HIG / Liquid Glass 规范：iOS SwiftUI 原生重构，Xcode 16+，iOS 16+（iPad 第9代 iPadOS 16.6.1 可装；MeshGradient 等 iOS 18 效果旧系统等价回落），
Bundle ID `com.tifen.review`，显示名 StudyBot，版本 12.0.1（构建 7）；同一工程经 Mac Catalyst 出 Mac 版（macOS 15+）。
未签名 IPA，SideStore 自签安装。本目录只含 iOS 工程，绝不动 `android/`、
`shared-data/` 与 v8.3 混合版（`../app/`）。

## 工程结构

```
ios/
├── gen_pbxproj.py            # 生成 StudyBot.xcodeproj/project.pbxproj 的脚本（确定性 UUID）
├── StudyBot.xcodeproj/
│   └── project.pbxproj       # 手写工程（无 XcodeGen 依赖，CI 可直接编）
└── StudyBot/
    ├── StudyBotApp.swift     # App 入口、开屏（Logo 缩放淡入约 1.0s）、5 Tab
    ├── Models.swift          # 全部数据模型（与 shared-data 实际结构一一对应）
    ├── Stores.swift          # DataStore / 收藏错题 / DownloadManager / 考点匹配 / 套题 PDF
    ├── ExprEval.swift        # 函数表达式解析器 + 采样（零点/极值/渐近线断开）
    ├── HomeViews.swift       # 首页：五科 → 册 → 章节 → 模块五段式；公式搜索；拍照/相册
    ├── ExerciseViews.swift   # 习题：向量库 119 道 + 8996 道按需下载包（16 包），共 9115 道
    ├── SearchViews.swift     # 搜索：真题库/下载/预览/真题演练/考点匹配
    ├── DemoViews.swift       # 图形演示：函数图 Charts + 各类 Canvas 渲染器
    ├── PhysSimViews.swift    # 物理仿真：平抛 / 弹性碰撞 / 原电池 / 通用读数
    ├── TextbookBrowserProfileViews.swift  # 教材 / 内置浏览器 / 我的 / 设置
    ├── Info.plist            # 权限说明（相机/相册）、LaunchScreen、Bundle 信息

    ├── Assets.xcassets/      # AppIcon（1024）+ AccentColor
    └── Resources/            # shared-data 的只读拷贝（进 Bundle，不改源文件）
        ├── review-catalog.json / papers-index.json / formulas.json
        ├── question-manifest.json / vector-bank.json
        ├── demo-packs/*.json
        └── papers-structured/*.json
```

## 已完成

- 启动开屏：SwiftUI 开屏（Logo 缩放淡入约 1.0s 再过渡首页），冷启动首帧只许是开屏。
- 底部 Tab（5 个）：首页 / 习题 / 教材 / 搜索 / 我的；系统原生 TabView + toolbar 材质（ultraThinMaterial，降低透明度时改 regularMaterial）；Tab 切换保留状态。
- 首页：五科卡片（模块数 / 考点数 / 已学进度）→ 册 → 章节 → 模块 → 考点五段式详情（核心结论 / 要点 / 公式 / 关键词 / 考频），可标记已学；顶部搜索栏即时筛选模块；工具区：公式搜索（条数以 formulas.json 实测为准、界面动态计数，表格展示）、图形演示、内置浏览器、+ 菜单（拍照 / 相册，PHPicker + Camera，权限提前申请；已接通 DeepSeek / 豆包在线解题：本机 OCR 识别题干 + 用户 Key 调接口，按高考答题卡标准出完整解析；无 Key 时明确提示去设置填写）。
- 习题：向量库 119 道可做（单选点选、多选、判断、填空输入、解答/实验自评；判分、解析默认折叠展开、收藏/错题写入本地）；8996 道（16 包）按 manifest 从 GitHub raw 按需下载（下载/暂停/续传/删除，解析失败友好提示）。连同向量库，习题总量 9115 道。
- 搜索：试卷库本地模糊搜（索引条数以 papers-index.json 实测为准、界面动态计数；年份/省份/科目/关键词，多命中倒序）；每行右侧下载按钮（URLSession，进度 + 暂停/续传/删除）；在线预览（PDFKit，不用下载）；真题演练入口（结构化套数/题数以 papers-structured/index.json 实测为准、界面动态计数，按 duration 倒计时，粉笔式作答，客观题自动判分，主观题自评，每题答案默认折叠）；考点匹配（分词 + 子串 + 同义词 + 兜底推荐，对向量库+结构化真题+结构化模拟卷可匹配题（道数界面动态计数），批量选、一键生成套题 PDF 存入“合成套题”）。
- 图形演示：模型列表（学科/年级筛选 + 搜索），点一行在该行下方内联展开（紧贴该行）；函数图用 Swift Charts（参数滑杆实时重绘，零点/极值标注，渐近线断开）；物理/化学/生物/地理用 SwiftUI Canvas 动态仿真；重点实现：正弦函数、平抛、弹性碰撞、原电池（可点导线通断、电流表指针动画、电子粒子流动、离子移动、实时读数）；其余模型按 kind 通用渲染器 + 参数滑杆 + 动态画布。
- 教材：书架（UIDocumentPicker 导入 PDF/Word，异常捕获友好提示不崩溃）、PDF 阅读器（PDFKit；缩放仅在阅读器内允许）。
- 内置浏览器：SFSafariViewController（不用 iframe/WKWebView 嵌 Bing/百度）；地址栏 + 搜索框（Bing/百度可切换，默认 Bing）、历史/收藏（本地存）、多标签用列表管理、文件下载（走下载管理“浏览器”分组）、视频由系统原生播放。
- 我的：收藏集 / 错题集 / 试卷收藏（只存索引 id）/ 合成套题 / 下载管理（题库/真题/浏览器三个分组）/ 设置（独立页，与我的页彻底隔离）。打卡、今日目标、每日打卡等已删除功能不出现。
- 规范：safeArea 全靠系统安全区；Dynamic Type；点击区 ≥44pt；原生 Button；点击状态校验、缺数据弹提示不静默；异步加载有 loading；禁强制解包（全工程 0 处 `try!`/`as!`/`fatalError`）；UI 更新主线程；权限提前申请；手势默认禁缩放（仅 PDF 阅读器与模型画布内允许）；动效只用 transform/opacity 系弹簧动画；深色/浅色、无障碍降低透明度适配。

## 未完成 / 已知缺口（诚实清单，不冒充已完成）

- 演示模型：shared-data 的 demo-packs 实测共 **201 条**——真 3D 185 个（batch1–7：13/10/35/31/28/50/18，数理化生四科）+ 地理 2D 16 个；旧 demo-math/physics/chem/bio.json 已为空数组（内容全部迁入真 3D 分包）。App 如实加载这 201 个 + 4 个代码内置模型（正弦/平抛/弹性碰撞/原电池），共 205 个。
- 真题演练含已结构化套卷（2026-12-12 v9.50 合入后实测 210 套 / 4234 题，随入库变化、以 papers-structured/index.json 为准）；目标 211 套中其余未结构化套卷仅有 PDF，暂不支持在线演练与考点匹配（App 内按 211 目标口径动态计算，见 `shared-data/papers-structured/PENDING.md`）。模拟卷按 mock-papers/index.json 索引加载（2026-12-13 v9.89 工作包合入后实测 960 套、结构化 953 套 / 13156 题）。
- 真题答案仍缺 12 份：2022–2026 年新高考I/II卷数学 5 套（2022-II、2023-I、2023-II、2025-I、2026-II）与英语 7 套（2022-I、2022-II、2023-I、2023-II、2025-I、2026-I、2026-II）暂无对应答案文件；另 92 套模拟卷无独立答案文件（papers-index 同基线实测：309 套试卷 / 205 份答案，其中模拟卷 97 套试卷 / 5 份答案）。
- 拍照解题：v9.6 已接通（本机 Vision OCR + 用户自己的 DeepSeek/豆包 Key 调在线接口，按高考答题卡标准出完整解析；无 Key 明确提示、调用失败明确报错可重试）。仍需用户在 iPhone 真机用自己的 Key 实测（本机无真 Key 可用，TEST-MOCK 只走模拟返回）。
- 云端模拟器安装测试：GitHub runner 无虚拟化，无法做真机/模拟器安装测试；需用户在 iPhone 真机复核（Tab 切换、下载断点续传、PDF/Word 导入、拍照解题、液态玻璃外观）。
- 本地构建：开发机为 Linux，无 Xcode/Swift；`swiftc` 语法自查与 `xcodebuild -list` 无法在本地跑，改为：静态自查（括号平衡、禁强制解包、JSON 校验）+ GitHub Actions macOS runner 实编验证。
- 18 道第九章三电荷题：未动，等用户 A/B 定夺。

## 构建方法

### CI（推荐）

推送到 `main` 即触发 `.github/workflows/ios.yml`（路径 `ios/**` 或工作流本身变化时）：
macOS 15 runner + Xcode 16 → `xcodebuild archive`（未签名）→ 打包 IPA →
上传 artifact `StudyBot-v9-ipa` → 发布到本仓库 `latest-v9` 标签（Release）。

### 本地（需 Mac + Xcode 16+）

```bash
cd ios
python3 gen_pbxproj.py        # 仅在增删文件后需要重新生成工程文件
xcodebuild -list -project StudyBot.xcodeproj
xcodebuild -project StudyBot.xcodeproj -scheme StudyBot -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/StudyBot.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO
# 手工打包 IPA：
APP_PATH=$(ls -d build/StudyBot.xcarchive/Products/Applications/*.app)
mkdir -p Payload && cp -R "$APP_PATH" Payload/
zip -r StudyBot-v9.ipa Payload
```

IPA 为未签名包，需用 SideStore 自签后安装到 iPhone。
