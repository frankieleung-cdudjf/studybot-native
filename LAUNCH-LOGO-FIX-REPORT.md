# 启动 logo 方形闪现修复（2026-12-13，真机视频逐帧确认）

根因：iOS 冷启动先显示 LaunchScreen.storyboard，旧版 logo 是无圆角的蓝色
UIView 色块 + S 标签（方形）；进 SwiftUI 开屏后才变成圆角 28 的
RoundedRectangle —— 先方形后圆角。

修复：
- 新增 `LaunchLogo.imageset`（96/192/288px）：#2F6FED 圆角底（半径 28/96）
  + 白色粗体 S，四角全透明，首帧即圆角。
- LaunchScreen.storyboard：方形色块+标签换成 LaunchLogo imageView（96×96，
  约束不变）。
- SwiftUI SplashView 共用同一 LaunchLogo 资产，启动图→开屏形状零变化。
- Android 审计：启动图标四角本就透明、Compose 开屏无方形块；补
  values-v31 `windowSplashScreenAnimatedIcon=@mipmap/ic_launcher`，
  Android 12+ 系统开屏首帧即圆角遮罩图标。
- 闸门 `scripts/check_launch_logo.py`：资产四角透明、storyboard/开屏共用
  资产、安卓图标与 v31 声明，防方形回归。

备注：桌面 App 图标是另一设计（蓝框+白框+蓝点，非 S），本次未动。
