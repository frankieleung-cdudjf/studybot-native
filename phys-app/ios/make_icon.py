#!/usr/bin/env python3
"""物境 PhysX 图标生成：优先用指定原图满幅裁切，缺失时程序生成占位。

指定原图（2026-12-17 Victoria 拍板，集成以此为准）：
~/workspace/imagine_media/media-generation-square-app-icon-artwork-center-0-2f0339bb-47a6-4a8f-b022-ce3c649bf12d.webp
（1600×1600 深蓝玻璃砖 + 发光原子轨道；裁切框为玻璃砖外框
132..1468，满幅无白角，iOS 圆角遮罩自然切齐玻璃边框。）
原图不在本机时回退程序生成蓝底轨道摆球占位图。
输出：
- PhysLab/Assets.xcassets/AppIcon.appiconset/icon-<px>.png 全尺寸
  + Contents.json（iphone/ipad/ios-marketing）
- PhysLab/Assets.xcassets/LaunchLogo.imageset/launch-logo@1x/2x/3x.png
  （圆角版，启动屏与我的页共用）
"""
import json
import math
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.abspath(__file__))
ICONSET = os.path.join(ROOT, "PhysLab/Assets.xcassets/AppIcon.appiconset")
LAUNCHSET = os.path.join(ROOT, "PhysLab/Assets.xcassets/LaunchLogo.imageset")
S = 1024


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def draw_icon(size=S):
    img = Image.new("RGB", (size, size))
    px = img.load()
    top = (4, 32, 92)       # 深空蓝
    mid = (6, 74, 196)      # 电光蓝
    bottom = (30, 150, 245)  # 天青
    for y in range(size):
        t = y / size
        c = lerp(top, mid, t * 2) if t < 0.5 else lerp(mid, bottom, (t - 0.5) * 2)
        for x in range(size):
            # 对角微光：右上略亮
            glow = max(0.0, (x / size * 0.5 + (1 - y / size) * 0.5 - 0.55)) * 36
            px[x, y] = tuple(min(255, int(v + glow)) for v in c)
    img = img.convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    cx, cy = size * 0.50, size * 0.54

    # 星点
    for (x, y, r, a) in [(0.14, 0.16, 7, 150), (0.86, 0.14, 9, 170),
                         (0.78, 0.30, 5, 120), (0.18, 0.78, 6, 110),
                         (0.90, 0.82, 7, 130), (0.08, 0.45, 5, 100)]:
        d.ellipse([x * size - r, y * size - r, x * size + r, y * size + r],
                  fill=(255, 255, 255, a))

    # 三条原子轨道椭圆（旋转叠加，天青发光描边）
    for angle, alpha in [(-28, 235), (32, 200), (88, 165)]:
        layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        rx, ry = size * 0.40, size * 0.155
        ld.ellipse([cx - rx, cy - ry, cx + rx, cy + ry],
                   outline=(140, 220, 255, alpha), width=max(6, size // 90))
        layer = layer.rotate(angle, resample=Image.BICUBIC, center=(cx, cy))
        img.alpha_composite(layer)
    d = ImageDraw.Draw(img, "RGBA")

    # 轨道电子（小亮球，落在轨道上）
    for (ang, dist, r) in [(205, 0.40, 26), (18, 0.40, 22), (118, 0.30, 19)]:
        ex = cx + math.cos(math.radians(ang)) * dist * size
        ey = cy + math.sin(math.radians(ang)) * dist * size * 0.62
        d.ellipse([ex - r - 10, ey - r - 10, ex + r + 10, ey + r + 10],
                  fill=(120, 210, 255, 70))
        d.ellipse([ex - r, ey - r, ex + r, ey + r], fill=(190, 238, 255, 255))
        d.ellipse([ex - r * 0.45, ey - r * 0.55, ex + r * 0.1, ey - r * 0.05],
                  fill=(255, 255, 255, 235))

    # 中央核：径向渐变球（多层同心圆模拟光泽）
    nucleus_r = size * 0.155
    for i in range(28, 0, -1):
        t = i / 28
        r = nucleus_r * t
        c = lerp((255, 214, 120), (245, 128, 20), t)
        off = nucleus_r * 0.34 * (1 - t)
        d.ellipse([cx - r - off, cy - r - off, cx + r - off, cy + r - off],
                  fill=c + (255,))
    d.ellipse([cx - nucleus_r * 0.52, cy - nucleus_r * 0.72,
               cx - nucleus_r * 0.05, cy - nucleus_r * 0.28],
              fill=(255, 255, 255, 200))

    # 单摆：顶部支点 + 摆线 + 琥珀摆球（右下，呼应波动单摆专区）
    pivot = (size * 0.50, size * 0.055)
    bob = (size * 0.735, size * 0.335)
    d.line([pivot, bob], fill=(235, 245, 255, 235), width=max(5, size // 140))
    d.ellipse([pivot[0] - 15, pivot[1] - 15, pivot[0] + 15, pivot[1] + 15],
              fill=(235, 245, 255, 255))
    br = size * 0.062
    d.ellipse([bob[0] - br - 14, bob[1] - br - 14, bob[0] + br + 14, bob[1] + br + 14],
              fill=(255, 180, 60, 80))
    for i in range(18, 0, -1):
        t = i / 18
        r = br * t
        c = lerp((255, 226, 150), (250, 150, 25), t)
        off = br * 0.3 * (1 - t)
        d.ellipse([bob[0] - r - off, bob[1] - r - off,
                   bob[0] + r - off, bob[1] + r - off], fill=c + (255,))
    return img.convert("RGB")


def rounded(img, radius_ratio=0.225):
    size = img.width
    mask = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, size, size], radius=int(size * radius_ratio), fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(img, (0, 0))
    out.putalpha(mask)
    return out


SOURCE = os.path.expanduser(
    "~/workspace/imagine_media/"
    "media-generation-square-app-icon-artwork-center-0-"
    "2f0339bb-47a6-4a8f-b022-ce3c649bf12d.webp")
SOURCE_CROP = (132, 132, 1468, 1468)  # 玻璃砖外框满幅裁切


def load_master():
    if os.path.exists(SOURCE):
        src = Image.open(SOURCE).convert("RGB")
        print("icon source:", SOURCE, src.size, "crop", SOURCE_CROP)
        return src.crop(SOURCE_CROP).resize((S, S), Image.LANCZOS)
    print("icon source missing, procedural placeholder")
    return draw_icon(S)


def main():
    os.makedirs(ICONSET, exist_ok=True)
    os.makedirs(LAUNCHSET, exist_ok=True)
    master = load_master()
    master.save(os.path.join(ICONSET, "icon-1024.png"))

    # (idiom, point size, scale) -> pixel size
    entries = [
        ("iphone", 20, 2), ("iphone", 20, 3),
        ("iphone", 29, 2), ("iphone", 29, 3),
        ("iphone", 40, 2), ("iphone", 40, 3),
        ("iphone", 60, 2), ("iphone", 60, 3),
        ("ipad", 20, 1), ("ipad", 20, 2),
        ("ipad", 29, 1), ("ipad", 29, 2),
        ("ipad", 40, 1), ("ipad", 40, 2),
        ("ipad", 76, 1), ("ipad", 76, 2),
        ("ipad", 83.5, 2),
        ("ios-marketing", 1024, 1),
    ]
    images = []
    done = set()
    for idiom, points, scale in entries:
        px_size = int(points * scale)
        name = f"icon-{px_size}.png"
        if px_size not in done:
            master.resize((px_size, px_size), Image.LANCZOS).save(
                os.path.join(ICONSET, name))
            done.add(px_size)
        size_str = f"{points:g}x{points:g}"
        images.append({"filename": name, "idiom": idiom,
                       "scale": f"{scale}x", "size": size_str})
    with open(os.path.join(ICONSET, "Contents.json"), "w") as f:
        json.dump({"images": images,
                   "info": {"author": "xcode", "version": 1}}, f, indent=2)

    for scale, px_size in [(1, 120), (2, 240), (3, 360)]:
        rounded(master.resize((px_size, px_size), Image.LANCZOS)).save(
            os.path.join(LAUNCHSET, f"launch-logo@{scale}x.png"))
    print("icons:", sorted(done), "->", ICONSET)
    print("launch logo ->", LAUNCHSET)


if __name__ == "__main__":
    main()
