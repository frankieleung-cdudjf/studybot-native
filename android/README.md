# StudyBot v9 — 安卓原生端

Kotlin + Jetpack Compose 原生重构（v9），包名 `com.tifen.review`，显示名 StudyBot。
minSdk 26，targetSdk 34，版本 9.2.0（versionCode 3）。Kotlin 2.0.21、Compose BOM 2024.09、Gradle 8.7、AGP 8.5.2。

只做安卓，不管 iOS。iOS 端在 `../ios/`，共享数据（只读）在 `../shared-data/`，
v8.3 混合版在 `~/workspace/goals/xinjiang-gaokao-physics-tutoring/app/`——本工程绝不动那三处。

## 工程结构

```
android/
├── settings.gradle.kts / build.gradle.kts / gradle.properties
├── gradle/wrapper/gradle-wrapper.properties   # Gradle 8.7
├── gradlew / gradlew.bat
├── app/
│   ├── build.gradle.kts                      # Compose BOM 2024.09、OkHttp、DataStore、Custom Tabs
│   ├── proguard-rules.pro
│   └── src/main/
│       ├── AndroidManifest.xml               # 权限：INTERNET / CAMERA / POST_NOTIFICATIONS
│       ├── res/                              # 主题、图标、FileProvider 路径
│       ├── assets/                           # 从 ../shared-data 只读拷贝（源文件未改）
│       │   ├── review-catalog.json           # 463 模块 / 2503 考点
│       │   ├── papers-index.json             # 试卷索引（条数随入库变化，以文件实测为准）
│       │   ├── formulas.json                 # 140 条公式
│       │   ├── demo-packs/*.json             # 演示数据 201 条：真 3D 185 个（batch1–7）+ 地理 2D 16 个
│       │   ├── papers-structured/*.json      # 结构化真题（套数/题数以 index.json 实测为准）
│       │   ├── questions/vector-bank.json    # 向量库 119 道
│       │   └── question-manifest.json        # 按需下载题库清单
│       └── java/com/tifen/review/
│           ├── MainActivity.kt               # SplashScreen API + Compose 开屏 + 5 Tab 导航
│           ├── data/
│           │   ├── Models.kt                 # 全部 JSON 数据模型（kotlinx.serialization）
│           │   ├── Repository.kt             # assets 加载、真题搜索、考点匹配、DataStore
│           │   └── PdfExport.kt              # 合成套题 PDF（系统 PdfDocument）
│           ├── ui/theme/Theme.kt             # Material 3 浅色/深色
│           ├── ui/Common.kt                  # 通用做题卡（点选/填空/判分/解析折叠/收藏）
│           └── ui/screens/
│               ├── HomeScreen.kt             # 五科 → 册 → 章节 → 模块 → 考点；公式搜索；+ 菜单拍照/相册
│               ├── ExerciseScreen.kt         # 向量库 119 道 + 按需下载题库（GitHub raw）
│               ├── SearchScreen.kt           # 真题搜索/下载/预览、真题演练（结构化套数动态计数，倒计时）、考点匹配 + 合成套题 PDF
│               ├── DemoScreen.kt             # 模型列表（行内展开）+ 函数图/平抛/弹性碰撞/原电池/通用仿真
│               ├── TextbookScreen.kt         # SAF 导入 + PdfRenderer 阅读器
│               ├── BrowserScreen.kt          # Chrome Custom Tabs 内置浏览器（Bing/百度可切换）
│               └── ProfileScreen.kt          # 收藏/错题/试卷收藏/合成套题/下载管理 + 独立设置页
└── README.md
```

CI：`.github/workflows/android.yml`（JDK 21）构建签名 release APK，上传 artifact，
并发布到本仓库的 `latest-v9` Release 标签（不碰 tifen-review-app 仓库的 `latest`）。

## 已完成

- 启动开屏：SplashScreen API + Compose 开屏（Logo 弹簧缩放淡入约 1.0s 再进首页），冷启动首帧只许是开屏。
- 底部导航 5 个（Material 3 NavigationBar）：首页 / 习题 / 教材 / 搜索 / 我的；NavHost + saveState/restoreState，切换保留状态。
- 首页：五科卡片（各科模块数与考点数）→ 册 → 章节 → 模块 → 考点详情（公式 + 考点列表）；公式搜索（条数以 formulas.json 实测为准，表格式卡片展示）；图形演示、浏览器入口；+ 菜单拍照（TakePicture，权限/设备先查）/ 相册（PickVisualMedia），拍照解题已接通 DeepSeek / 豆包在线接口（本机 ML Kit 中文 OCR + 用户 Key，按高考答题卡标准出完整解析；无 Key 明确提示、失败明确报错可重试）。
- 习题：向量库 119 道可做（单选点选、填空输入、判分、解析默认折叠、收藏/错题写入 DataStore）；按需下载题库清单（GitHub raw 流式下载，进度显示）。
- 搜索：真题库本地模糊搜（年份/省份/科目/关键词，倒序）；每行右侧下载按钮（OkHttp 流式下载到应用目录，进度 + 删除）；在线预览（PdfRenderer 阅读器 / 系统查看）；真题演练（结构化套数/题数以 papers-structured/index.json 实测为准、界面动态计数，按 duration 倒计时，粉笔式作答，客观题自动判分，答案默认折叠）；考点匹配（分词 + 子串 + 同义词表，对向量库+结构化真题+结构化模拟卷可匹配题强相关筛选，道数动态计数，逐行列出，批量勾选一键生成套题 PDF 存入“合成套题”）。
- 图形演示：模型列表（学科筛选 + 搜索），点一行在该行下方内联展开；函数图用 Compose Canvas 画 y=f(x)（自写表达式求值器，参数滑杆实时重绘，零点/极值/渐近线虚实标注）；物理/化学/生物/地理模型按 kind 通用渲染器 + 参数滑杆 + 动态画布；必做四项齐全——正弦函数（正弦余弦叠加）、平抛、弹性碰撞、原电池（可点导线开关通断、电流表指针动画、电子粒子流动、离子移动、实时读数）。
- 教材：SAF 导入 PDF/Word（异常捕获友好提示不崩溃）；PDF 阅读器（PdfRenderer，可缩放仅在阅读器内）。
- 内置浏览器：Chrome Custom Tabs（不用 WebView 嵌 Bing/百度，避开 X-Frame-Options）；地址栏 + 搜索框（Bing/百度可切换，默认 Bing）、历史/收藏本地存、多标签用列表管理；视频由 Custom Tab 原生播放。
- 我的：收藏集 / 错题集 / 试卷收藏（只存索引 id）/ 合成套题 / 下载管理（题库 / 真题 / 浏览器三个分组）；设置独立页，与我的页彻底隔离；API Key 存在本机 DataStore。
- 规范：安全区走 Scaffold 内边距；点击区 ≥44dp；原生 Button；缺数据弹提示不静默；异步加载有 loading；判空保护、无强制解包（`?.` 与 Elvis）；UI 更新主线程（StateFlow + LaunchedEffect）；权限提前申请；手势默认禁缩放（仅图片/模型画布内允许）；动效用弹簧动画。

## 未完成 / 已知缺口（不写成已完成）

- **演示模型（2026-12-12 实测，已核对无出入）**：`shared-data/demo-packs/` 数据共 **201 条**——真 3D 185 个（batch1–7：13/10/35/31/28/50/18，数理化生四科）+ 地理 2D 16 个；旧 `demo-math/physics/chem/bio.json` 已为空数组（内容全部迁入真 3D 分包）。App 加载全部 201 条 + 代码内建 3 个必做仿真（平抛 / 弹性碰撞 / 原电池，数据包无此三项），列表共 204 个（正弦函数由函数图表达式求值器实现，不占列表行）。
- **其余 8996 道题**：只做了清单 + 按需下载到应用目录，下载后的 JSON 尚未解析进做题界面（v9.1）。连同向量库 119 道，习题总量 9115 道。
- **拍照解题联网调用**：v9.6 已接通。API Key 存在本机 DataStore；DeepSeek 走 deepseek-chat（纯文字，靠本机 OCR 供题干），豆包走方舟视觉模型（可直传图片，接入点 ID 可在设置里改）。仍需用户在真机用自己的 Key 实测（本机无真 Key 可用，TEST-MOCK 只走模拟返回）。
- **真题覆盖**：演练与考点匹配含已结构化真题（2026-12-12 v9.50 合入后实测 210 套 / 4234 题，随入库变化、以 papers-structured/index.json 为准）；目标 211 套中其余未结构化套卷仅有 PDF，不进演练/匹配池（App 内按 211 目标口径动态计算，见 `shared-data/papers-structured/PENDING.md`）。模拟卷按 `mock-papers/index.json` 索引加载（2026-12-13 v9.89 工作包合入后实测 960 套、结构化 953 套 / 13156 题）。
- **进度统计**：首页模块进度暂显示“未开始”，随做题记录更新的统计在 v9.1。
- **真机验证**：未在真机安装测试（云端构建验证通过后需 iPhone/安卓真机复核）；120Hz 高帧率目标未实测。
- **18 道三电荷题**：未动，等用户 A/B 定夺。

## 构建方法

本地（需 JDK 17+ 与 Android SDK API 34）：

```bash
cd android
./gradlew assembleDebug      # 调试包
./gradlew assembleRelease    # 发布包（debug keystore 签名，见下）
```

云端：推送到 `main` 即触发 `.github/workflows/android.yml`（JDK 21），
产物在 Actions 的 `studybot-v9-android-apk` artifact 与 `latest-v9` Release。

## 签名方式

release 构建用 **debug keystore** 签名（`app/build.gradle.kts` 中
`signingConfig = signingConfigs.getByName("debug")`）。
仓库不托管正式 release keystore，避免私钥进公开仓库；正式上架前再替换为正式
keystore 并把密码放进 GitHub Secrets、改工作流读取。debug 包（assembleDebug）
的 applicationId 带 `.debug` 后缀，与 release 包可并存。
