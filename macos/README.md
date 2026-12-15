# StudyBot Mac（旧原生版，已退役）

> v12 起 Mac 版改为 iOS 工程经 Mac Catalyst 与手机端同源全量复刻，
> 构建见 `.github/workflows/macos.yml`（产物发布到 `studybot-mac-latest`）。
> 本目录旧原生空壳版不再参与构建，仅保留历史参考。

# StudyBot Mac

原生 SwiftUI macOS 14+ 桌面版（`NavigationSplitView` 侧边栏 + 系统 material 观感；
不使用 macOS 26 的 `glassEffect`，不冒称原生液态玻璃 API）。

## 功能

- **首页**：真实统计（习题总量、考点、公式、演示模型、已看/收藏、学科与题型分布），全部由 Bundle 数据实测计算。
- **习题 9115 道**：15 个题库包 8996 道（`StudyBotMac/Resources/exercise-packs/`）+ 向量库 119 道，全部随包离线，不再走下载；全局搜题、包内搜题、题目详情（题干/题图 SVG/选项点选判对错/答案/解析/收藏）。
- **复习考点**：`review-catalog.json` 463 模块 / 2503 条考点，学科筛选 + 关键词搜索，模块详情含二级考点与核心公式。
- **公式**：`formulas.json` 全量，学科筛选 + 关键词搜索。
- **演示目录**：`demo-packs/` 172 个模型目录检索（名称/关键词/考点/别名），详情含说明、公式、对应考点与可调参数；3D 场景渲染仍在 iOS/Android 版，Mac 版不冒充。
- **设置**：外观（跟随系统/浅/深）、默认显示答案、题目字号、清空已看与收藏；同时接入系统 Settings 场景（⌘,）。

## 构建

GitHub Actions：`.github/workflows/macos.yml`（macos-15，xcodebuild 未签名构建，
zip `.app` 上传 artifact 并发布到 `studybot-mac-latest` 标签）。

本地（需 macOS + Xcode 16）：

```bash
cd macos
xcodebuild -project StudyBotMac.xcodeproj -scheme StudyBotMac \
  -configuration Release -destination 'generic/platform=macOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO build
```

未签名包首次打开如被 Gatekeeper 拦截：右键 App → 打开，
或在「系统设置 → 隐私与安全性」中允许。

- Bundle ID：`com.tifen.review.mac`，版本 11.0.0，最低 macOS 14.0。
