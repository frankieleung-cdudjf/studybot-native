#!/usr/bin/env python3
"""Generate 数境MathX app icon + launch logo (original artwork).

靛蓝→紫→青对角渐变底 + 白色正弦曲线 + 坐标轴 + 琥珀焦点圆点，
与 App 内品牌色一致。输出 AppIcon 各尺寸与 LaunchLogo 三倍图。
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.abspath(__file__))
ICON_DIR = os.path.join(ROOT, "MathLab", "Assets.xcassets",
                        "AppIcon.appiconset")
LAUNCH_DIR = os.path.join(ROOT, "MathLab", "Assets.xcassets",
                          "LaunchLogo.imageset")
S = 1024


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def render(size=S):
    img = Image.new("RGB", (size, size))
    px = img.load()
    c1, c2, c3 = (38, 48, 160), (124, 58, 237), (14, 165, 233)
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size)
            px[x, y] = lerp(c1, c2, t * 2) if t < 0.5 else lerp(c2, c3, t * 2 - 1)
    d = ImageDraw.Draw(img, "RGBA")
    u = size / 1024
    # 网格
    for i in range(1, 8):
        p = i * size / 8
        d.line([(p, 0), (p, size)], fill=(255, 255, 255, 26), width=max(1, int(2 * u)))
        d.line([(0, p), (size, p)], fill=(255, 255, 255, 26), width=max(1, int(2 * u)))
    # 坐标轴
    d.line([(120 * u, 512 * u), (930 * u, 512 * u)], fill=(255, 255, 255, 200),
           width=max(2, int(10 * u)))
    d.line([(512 * u, 900 * u), (512 * u, 110 * u)], fill=(255, 255, 255, 200),
           width=max(2, int(10 * u)))
    # 正弦曲线（发光双描边）
    pts = []
    for i in range(241):
        x = 110 + i * (804 / 240)
        y = 512 - 300 * math.sin((x - 110) / 804 * 2.4 * math.pi)
        pts.append((x * u, y * u))
    d.line(pts, fill=(34, 211, 238, 120), width=max(3, int(46 * u)), joint="curve")
    d.line(pts, fill=(255, 255, 255, 255), width=max(2, int(26 * u)), joint="curve")
    # 抛物线（琥珀，淡）
    pts2 = []
    for i in range(161):
        x = 220 + i * (584 / 160)
        y = 820 - 0.0016 * (x - 512) ** 2
        pts2.append((x * u, y * u))
    d.line(pts2, fill=(245, 158, 11, 190), width=max(2, int(16 * u)), joint="curve")
    # 焦点圆点
    for cx, cy, r, col in [(512, 212, 34, (245, 158, 11, 255)),
                           (512, 512, 22, (255, 255, 255, 255))]:
        d.ellipse([(cx - r) * u, (cy - r) * u, (cx + r) * u, (cy + r) * u], fill=col)
    return img


def main():
    os.makedirs(ICON_DIR, exist_ok=True)
    os.makedirs(LAUNCH_DIR, exist_ok=True)
    master = render()
    for px in [20, 29, 40, 58, 60, 76, 80, 87, 120, 152, 167, 180, 1024]:
        master.resize((px, px), Image.LANCZOS).save(
            os.path.join(ICON_DIR, f"icon-{px}.png"))
    for scale, px in [(1, 120), (2, 240), (3, 360)]:
        master.resize((px, px), Image.LANCZOS).save(
            os.path.join(LAUNCH_DIR, f"launch-logo@{scale}x.png"))
    print("icons written to", ICON_DIR)


if __name__ == "__main__":
    main()
