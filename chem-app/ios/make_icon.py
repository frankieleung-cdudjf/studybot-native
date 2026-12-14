#!/usr/bin/env python3
"""生成化境 ChemRealm 原创 Logo（Victoria 定版：试管 + 原子轨道，橙红渐变）。

产出：
- AppIcon 1024x1024 PNG（无透明通道）：橙红渐变底 + 白色描边试管
  + 环绕的原子轨道椭圆与电子点，全部原创绘制。
- LaunchLogo.imageset（@1x/@2x/@3x，圆角透明）：启动图与关于页同款 Logo。
用法：python3 make_icon.py
"""
import math
import os

from PIL import Image, ImageDraw

SIZE = 1024
SS = 4  # 超采样抗锯齿
W = SIZE * SS
HERE = os.path.dirname(os.path.abspath(__file__))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def draw_logo() -> Image.Image:
    img = Image.new("RGB", (W, W))
    px = img.load()
    top_left = (255, 122, 24)      # 橙
    bottom_right = (214, 36, 32)   # 红
    for y in range(W):
        for x in range(0, W, 4):
            t = (x + y) / (2 * W)
            color = lerp(top_left, bottom_right, t)
            for dx in range(4):
                px[x + dx, y] = color

    d = ImageDraw.Draw(img, "RGBA")
    cx, cy = W // 2, int(W * 0.52)
    white = (255, 255, 255, 255)

    # 背景柔光圆
    d.ellipse([cx - 340 * SS, cy - 340 * SS, cx + 340 * SS, cy + 340 * SS],
              fill=(255, 255, 255, 30))
    d.ellipse([cx - 255 * SS, cy - 255 * SS, cx + 255 * SS, cy + 255 * SS],
              fill=(255, 255, 255, 22))

    # ---- 原子轨道：三条倾斜椭圆环绕试管 ----
    orbit_w, orbit_h = 800 * SS, 300 * SS
    electrons = []
    for angle in (-28, 28, 90):
        layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.ellipse([cx - orbit_w // 2, cy - orbit_h // 2,
                    cx + orbit_w // 2, cy + orbit_h // 2],
                   outline=(255, 255, 255, 215), width=13 * SS)
        layer = layer.rotate(angle, resample=Image.BICUBIC, center=(cx, cy))
        img.paste(Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB"),
                  (0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        # 电子点落在轨道上（参数角取不同位置）
        for theta_deg, r in [(18, 30), (205, 22)]:
            theta = math.radians(theta_deg)
            ex = (orbit_w / 2) * math.cos(theta)
            ey = (orbit_h / 2) * math.sin(theta)
            a = math.radians(-angle)
            rx = cx + ex * math.cos(a) - ey * math.sin(a)
            ry = cy + ex * math.sin(a) + ey * math.cos(a)
            electrons.append((rx, ry, r * SS))

    # ---- 试管（居中，圆底） ----
    tube_half = 118 * SS
    mouth_y = 205 * SS
    bottom_y = 835 * SS
    line = 36 * SS
    # 管身半透明填充
    d.rounded_rectangle([cx - tube_half, mouth_y, cx + tube_half, bottom_y],
                        radius=tube_half, fill=(255, 255, 255, 52))
    # 液体（下部，波浪液面）
    liquid_y = 575 * SS
    liquid = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ld = ImageDraw.Draw(liquid)
    inner_half = tube_half - 16 * SS
    inner_bottom = bottom_y - 14 * SS
    # 液体 = 矩形（液面到圆心）+ 底部半圆
    ld.rectangle([cx - inner_half, liquid_y,
                  cx + inner_half, inner_bottom - inner_half],
                 fill=(255, 255, 255, 235))
    ld.pieslice([cx - inner_half, inner_bottom - 2 * inner_half,
                 cx + inner_half, inner_bottom],
                start=0, end=180, fill=(255, 255, 255, 235))
    img.paste(Image.alpha_composite(img.convert("RGBA"), liquid).convert("RGB"),
              (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    wave = []
    for i in range(41):
        x = cx - tube_half + 18 * SS + int((2 * tube_half - 36 * SS) * i / 40)
        y = liquid_y + int(math.sin(i / 40 * math.pi * 2.5) * 10 * SS)
        wave.append((x, y))
    d.line(wave, fill=white, width=15 * SS)
    # 液体气泡（橙红点）
    for bx, by, r in [(-48, 700, 26), (38, 745, 34), (52, 650, 18), (-20, 790, 15)]:
        x, y, rr = cx + bx * SS, by * SS, r * SS
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(232, 72, 32, 150))
    # 管口上方升起的气泡
    for bx, by, r in [(-36, 330, 17), (34, 275, 23), (-4, 215, 13)]:
        x, y, rr = cx + bx * SS, by * SS, r * SS
        if y - rr > mouth_y + 10 * SS:
            d.ellipse([x - rr, y - rr, x + rr, y + rr],
                      outline=(255, 255, 255, 220), width=8 * SS)
    # 试管描边：两侧竖线 + 圆底弧
    d.line([(cx - tube_half, mouth_y), (cx - tube_half, bottom_y - tube_half)],
           fill=white, width=line)
    d.line([(cx + tube_half, mouth_y), (cx + tube_half, bottom_y - tube_half)],
           fill=white, width=line)
    d.arc([cx - tube_half, bottom_y - 2 * tube_half,
           cx + tube_half, bottom_y], start=0, end=180, fill=white, width=line)
    # 管口横线（略宽于管身，圆头）
    d.line([(cx - tube_half - 36 * SS, mouth_y),
            (cx + tube_half + 36 * SS, mouth_y)], fill=white, width=line)
    for ex in (cx - tube_half - 36 * SS, cx + tube_half + 36 * SS):
        d.ellipse([ex - line // 2, mouth_y - line // 2,
                   ex + line // 2, mouth_y + line // 2], fill=white)

    # ---- 电子点（压在轨道最上层） ----
    for rx, ry, rr in electrons:
        d.ellipse([rx - rr - 7 * SS, ry - rr - 7 * SS,
                   rx + rr + 7 * SS, ry + rr + 7 * SS],
                  fill=(255, 255, 255, 90))
        d.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=white)

    return img.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    icon = draw_logo()
    assets = os.path.join(HERE, "ChemLab", "Assets.xcassets")
    dest = os.path.join(assets, "AppIcon.appiconset", "icon-1024.png")
    icon.save(dest, "PNG")
    print("wrote", dest, icon.size, icon.mode, os.path.getsize(dest), "bytes")

    # LaunchLogo：圆角透明版，供启动图与关于页
    launch_dir = os.path.join(assets, "LaunchLogo.imageset")
    os.makedirs(launch_dir, exist_ok=True)
    for scale, px_size in [(1, 120), (2, 240), (3, 360)]:
        logo = icon.resize((px_size, px_size), Image.LANCZOS).convert("RGBA")
        mask = Image.new("L", (px_size, px_size), 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            [0, 0, px_size, px_size], radius=int(px_size * 0.24), fill=255)
        logo.putalpha(mask)
        path = os.path.join(launch_dir, f"launch-logo@{scale}x.png")
        logo.save(path, "PNG")
        print("wrote", path, logo.size, os.path.getsize(path), "bytes")
    contents = (
        '{"images":['
        '{"filename":"launch-logo@1x.png","idiom":"universal","scale":"1x"},'
        '{"filename":"launch-logo@2x.png","idiom":"universal","scale":"2x"},'
        '{"filename":"launch-logo@3x.png","idiom":"universal","scale":"3x"}],'
        '"info":{"author":"xcode","version":1}}\n'
    )
    with open(os.path.join(launch_dir, "Contents.json"), "w") as f:
        f.write(contents)
    print("wrote", os.path.join(launch_dir, "Contents.json"))


if __name__ == "__main__":
    main()
