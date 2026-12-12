#!/usr/bin/env python3
"""启动 logo 方形闪现闸门：首帧必须圆角。
检查：1) LaunchScreen 用 LaunchLogo imageView、无方形色块 logo；
2) LaunchLogo 三档资产四角全透明、中心不透明；3) SwiftUI 开屏共用同一资产；
4) Android 启动图标四角透明 + v31 系统开屏图标已声明。"""
import glob, sys
from PIL import Image
fail = []
sb = open('ios/StudyBot/LaunchScreen.storyboard', encoding='utf-8').read()
if 'image="LaunchLogo"' not in sb: fail.append('storyboard 未引用 LaunchLogo')
if 'id="logo-letter"' in sb: fail.append('storyboard 仍有方形色块+S标签')
app = open('ios/StudyBot/StudyBotApp.swift', encoding='utf-8').read()
if 'Image("LaunchLogo")' not in app: fail.append('SwiftUI 开屏未共用 LaunchLogo')
for p in sorted(glob.glob('ios/StudyBot/Assets.xcassets/LaunchLogo.imageset/*.png')):
    im = Image.open(p).convert('RGBA'); w, h = im.size
    corners = [im.getpixel(xy)[3] for xy in [(0,0),(w-1,0),(0,h-1),(w-1,h-1)]]
    if any(corners): fail.append(f'{p} 四角不透明 {corners}')
    if im.getpixel((w//2, h//2))[3] != 255: fail.append(f'{p} 中心不实')
for p in sorted(glob.glob('android/app/src/main/res/mipmap-*/ic_launcher*.png')):
    im = Image.open(p).convert('RGBA'); w, h = im.size
    if any(im.getpixel(xy)[3] for xy in [(0,0),(w-1,0),(0,h-1),(w-1,h-1)]):
        fail.append(f'{p} 四角不透明')
v31 = open('android/app/src/main/res/values-v31/themes.xml', encoding='utf-8').read()
if 'windowSplashScreenAnimatedIcon' not in v31: fail.append('Android v31 开屏图标未声明')
print('FAIL:', fail) if fail else print('launch-logo gate OK')
sys.exit(1 if fail else 0)
