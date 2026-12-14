#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
化境ChemX 真 3D 资产生成器（原创程序化资产，无第三方素材）。

生成内容（全部写入本脚本所在目录，或 --out 指定目录）：
  textures/   2048x2048 PBR 贴图集：<name>_albedo/_normal/_roughness[/_metalness].png
  environment_lab.png   2048x1024 等距柱状实验室环境图（IBL）
  models/     20 件精细仪器 OBJ（带 UV/法线）+ materials.mtl
  contact-sheet.png     预览拼图
  manifest.json / README.md

约定：
  - 法线为切线空间 OpenGL Y+，由高度场中心差分求导：n = normalize(-dh/du, +dh/drow, 1)
    （图像行向下，v 轴向上，故 Ny 与行向导数同号；凸起顶部绿通道亮。）
  - roughness / metalness 为单通道灰度图（L 模式），albedo / normal 为 RGB。
  - 拉丝/木纹方向沿纹理 V 轴，映射到回转体与杆件时沿其轴向。
  - 模型单位为米，Y 轴向上，原点在底座中心；回转体分段 >= 96。
  - 固定种子，完全可复现：python3 generate_assets.py
依赖：numpy、Pillow。
"""
import argparse, hashlib, json, math, os, sys, time
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SEED = 20261214
S = 2048                      # 贴图边长
ROOT = os.path.dirname(os.path.abspath(__file__))

# ---------------------------------------------------------------- 噪声工具
_coord_cache = {}

def _coords(fx, fy, shape):
    key = (fx, fy, shape)
    if key in _coord_cache:
        return _coord_cache[key]
    h, w = shape
    xs = np.arange(w, dtype=np.float32) / w * fx
    ys = np.arange(h, dtype=np.float32) / h * fy
    x0 = np.floor(xs).astype(np.int32); y0 = np.floor(ys).astype(np.int32)
    tx = xs - x0; ty = ys - y0
    sx = tx * tx * (3 - 2 * tx); sy = ty * ty * (3 - 2 * ty)   # smoothstep
    out = (x0 % fx, (x0 + 1) % fx, sx, y0 % fy, (y0 + 1) % fy, sy)
    _coord_cache[key] = out
    return out

def value_noise(rng, fx, fy=None, shape=(S, S)):
    """可平铺的值噪声，fx/fy 为横/纵方向格子数（各向异性靠两者之比）。"""
    fy = fx if fy is None else fy
    grid = rng.random((fy, fx), dtype=np.float32)
    x0, x1, sx, y0, y1, sy = _coords(fx, fy, shape)
    a = grid[np.ix_(y0, x0)]; b = grid[np.ix_(y0, x1)]
    c = grid[np.ix_(y1, x0)]; d = grid[np.ix_(y1, x1)]
    top = a + (b - a) * sx[None, :]
    bot = c + (d - c) * sx[None, :]
    return top + (bot - top) * sy[:, None]

def fbm(rng, base=4, octaves=5, gain=0.55, aniso=1.0, shape=(S, S)):
    """分形噪声 0..1。aniso>1 表示纵向频率更高（横向拉长的纹理）。"""
    total = np.zeros(shape, np.float32); amp, norm = 1.0, 0.0
    fx, fy = base, max(1, int(round(base * aniso)))
    for _ in range(octaves):
        total += amp * value_noise(rng, fx, fy, shape)
        norm += amp; amp *= gain; fx *= 2; fy *= 2
    return total / norm

def ridged(n):
    return 1.0 - np.abs(2.0 * n - 1.0)

def blur(a, r):
    """可平铺盒式模糊（累积和实现）。"""
    if r <= 0:
        return a
    for axis in (0, 1):
        pad = np.concatenate([np.take(a, range(-r, 0), axis), a,
                              np.take(a, range(0, r), axis)], axis)
        cs = np.cumsum(pad, axis, dtype=np.float64)
        cs = np.concatenate([np.zeros_like(np.take(cs, [0], axis)), cs], axis)
        hi = np.take(cs, range(2 * r + 1, 2 * r + 1 + a.shape[axis]), axis)
        lo = np.take(cs, range(0, a.shape[axis]), axis)
        a = ((hi - lo) / (2 * r + 1)).astype(np.float32)
    return a

def voronoi(rng, cells):
    """可平铺 Voronoi：返回 (F1 距离, F2-F1 边距, 胞 id 哈希值 0..1)。"""
    cell = S / cells
    jx = (rng.random((cells, cells), dtype=np.float32) - 0.5) * 0.8
    jy = (rng.random((cells, cells), dtype=np.float32) - 0.5) * 0.8
    ids = rng.random((cells, cells), dtype=np.float32)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    cx = (xx / cell).astype(np.int32); cy = (yy / cell).astype(np.int32)
    f1 = np.full((S, S), 1e9, np.float32); f2 = np.full((S, S), 1e9, np.float32)
    best = np.zeros((S, S), np.float32)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gx, gy = cx + dx, cy + dy
            sx = (gx + 0.5 + jx[gy % cells, gx % cells]) * cell
            sy = (gy + 0.5 + jy[gy % cells, gx % cells]) * cell
            d = (xx - sx) ** 2 + (yy - sy) ** 2
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            best = np.where(closer, ids[gy % cells, gx % cells], best)
            f1 = np.where(closer, d, f1)
    return np.sqrt(f1) / cell, (np.sqrt(f2) - np.sqrt(f1)) / cell, best

def strokes(rng, count, angle_deg, spread_deg, len_range, width=1, shape=(S, S)):
    """随机划痕/纤维线条层 0..1（方向带抖动）。"""
    img = Image.new('L', (shape[1], shape[0]), 0)
    dr = ImageDraw.Draw(img)
    for _ in range(count):
        x, y = rng.random(2) * shape[1], rng.random(2)[0] * shape[0]
        x = float(rng.random() * shape[1]); y = float(rng.random() * shape[0])
        ang = math.radians(angle_deg + rng.normal(0, spread_deg))
        ln = float(rng.uniform(*len_range))
        dr.line([x, y, x + ln * math.cos(ang), y + ln * math.sin(ang)],
                fill=int(rng.integers(90, 256)), width=width)
    return np.asarray(img, np.float32) / 255.0

def speckles(rng, count, radius=1):
    a = np.zeros((S, S), np.float32)
    a[rng.integers(0, S, count), rng.integers(0, S, count)] = 1.0
    return np.clip(blur(a, radius) * (2 * radius + 1) ** 2 * 0.55, 0, 1)

def fingerprints(rng, rough, height, count=7, strength=0.30):
    """在粗糙度/高度上压入指纹状同心脊纹（椭圆掩膜）。"""
    for _ in range(count):
        r = int(rng.integers(70, 150))
        cx, cy = int(rng.integers(r, S - r)), int(rng.integers(r, S - r))
        yy, xx = np.mgrid[-r:r, -r:r].astype(np.float32)
        ang = rng.uniform(0, math.pi)
        u = xx * math.cos(ang) + yy * math.sin(ang)
        v = (-xx * math.sin(ang) + yy * math.cos(ang)) * 1.35
        d = np.sqrt(u * u + v * v)
        mask = np.clip(1 - d / r, 0, 1) ** 1.5
        ridge = 0.5 + 0.5 * np.sin(d * 0.55 + 2.2 * np.sin(u * 0.02))
        sl = np.s_[cy - r:cy + r, cx - r:cx + r]
        rough[sl] += mask * ridge * strength
        height[sl] += mask * (ridge - 0.5) * 0.012
    return rough, height

def lerp_color(c1, c2, t):
    c1 = np.array(c1, np.float32); c2 = np.array(c2, np.float32)
    return c1[None, None, :] + (c2 - c1)[None, None, :] * t[:, :, None]

def shade(albedo, factor):
    return albedo * factor[:, :, None]

def height_to_normal(height, strength):
    """高度场 -> 切线空间法线（OpenGL Y+），中心差分、可平铺。"""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5 * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5 * strength
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5

def save_png(arr, path):
    img = Image.fromarray(np.clip(arr * 255 + 0.5, 0, 255).astype(np.uint8))
    img.save(path, compress_level=5)
    return img

# ---------------------------------------------------------------- 材质构建
# 每个构建器返回 dict(albedo, height, roughness, metalness|None, normal_strength)
def mat_bench(rng):
    grain = fbm(rng, 6, 6); fine = fbm(rng, 96, 3)
    vein = np.clip(ridged(fbm(rng, 3, 5)) - 0.86, 0, 1) * 6
    alb = lerp_color((0.055, 0.058, 0.065), (0.13, 0.135, 0.15), grain)
    alb = shade(alb, 0.90 + 0.18 * fine)
    alb += vein[:, :, None] * np.array([0.045, 0.048, 0.052], np.float32)
    sp = speckles(rng, 26000, 1)                       # 矿物颗粒（石英/云母亮点）
    alb += sp[:, :, None] * np.array([0.16, 0.15, 0.13], np.float32)
    sp2 = speckles(rng, 9000, 1)
    alb += sp2[:, :, None] * np.array([0.05, 0.06, 0.08], np.float32)
    scr = blur(strokes(rng, 260, 0, 55, (60, 700)), 1)  # 使用划痕
    alb += scr[:, :, None] * 0.10
    stain = np.clip(fbm(rng, 2, 4) - 0.62, 0, 1) * 1.6  # 试剂渍
    alb = alb * (1 - stain[:, :, None] * 0.35) + stain[:, :, None] * np.array([0.03, 0.035, 0.02], np.float32)
    height = grain * 0.010 + fine * 0.006 + sp * 0.004 - scr * 0.006 - vein * 0.003
    rough = 0.34 + 0.30 * fbm(rng, 5, 5) + scr * 0.18 + stain * 0.22 - vein * 0.08
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=450)

def mat_brushed_steel(rng):
    streak = fbm(rng, 220, 4, aniso=0.012)             # 沿 V 的拉丝（横向高频）
    streak2 = fbm(rng, 60, 4, aniso=0.03)
    smudge = fbm(rng, 3, 4)
    alb = lerp_color((0.42, 0.44, 0.47), (0.62, 0.64, 0.67), streak * 0.7 + streak2 * 0.3)
    alb = shade(alb, 0.92 + 0.13 * smudge)
    scr = blur(strokes(rng, 180, 90, 4, (80, 900)), 1)  # 沿拉丝方向的划痕
    alb += scr[:, :, None] * 0.08
    height = streak * 0.006 + streak2 * 0.004 - scr * 0.004
    rough = 0.24 + 0.22 * streak + 0.16 * smudge + scr * 0.10
    metal = 0.96 - 0.14 * np.clip(smudge - 0.6, 0, 1) * 2
    return dict(albedo=alb, height=height, roughness=rough, metalness=metal, ns=610)

def mat_cast_iron(rng):
    f1, edge, cid = voronoi(rng, 90)
    pits = np.clip(1 - f1 * 2.6, 0, 1) ** 2             # 砂眼凹坑
    grain = fbm(rng, 48, 5); coarse = fbm(rng, 6, 5)
    rust = np.clip(fbm(rng, 4, 5) - 0.58, 0, 1) * 2.2
    alb = lerp_color((0.13, 0.13, 0.135), (0.24, 0.24, 0.25), grain * 0.6 + coarse * 0.4)
    alb = shade(alb, 1 - pits * 0.45)
    alb = alb * (1 - rust[:, :, None] * 0.75) + rust[:, :, None] * np.array([0.30, 0.16, 0.08], np.float32)
    sp = speckles(rng, 14000, 1)
    alb += sp[:, :, None] * 0.05
    height = grain * 0.014 + coarse * 0.010 - pits * 0.020 + rust * 0.006
    rough = 0.58 + 0.30 * grain + pits * 0.18 + rust * 0.22
    metal = 0.92 - rust * 0.62 - pits * 0.15
    return dict(albedo=alb, height=height, roughness=rough, metalness=metal, ns=310)

def mat_glass(rng):
    tint = fbm(rng, 3, 4); dust = speckles(rng, 5000, 1)
    alb = lerp_color((0.94, 0.965, 0.97), (0.985, 0.995, 1.0), tint)
    alb = shade(alb, 1 - dust * 0.05)
    scr = blur(strokes(rng, 420, 0, 80, (30, 520)), 1)  # 微划痕
    alb += scr[:, :, None] * 0.012
    rough = 0.045 + 0.05 * fbm(rng, 5, 4) + scr * 0.16 + dust * 0.10
    height = scr * -0.0022 + fbm(rng, 24, 3) * 0.0012
    rough, height = fingerprints(rng, rough, height, count=9, strength=0.30)
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=460)

def mat_rubber(rng):
    grain = fbm(rng, 110, 4); f1, edge, cid = voronoi(rng, 160)
    mold = np.clip(edge * 6, 0, 1)                      # 模具细纹
    scuff = blur(strokes(rng, 150, 0, 70, (40, 420)), 2)
    alb = lerp_color((0.05, 0.05, 0.053), (0.11, 0.11, 0.115), grain)
    alb = shade(alb, 0.85 + 0.3 * mold)
    alb += scuff[:, :, None] * 0.055
    bloom = np.clip(fbm(rng, 4, 4) - 0.66, 0, 1) * 1.8  # 喷霜发白
    alb += bloom[:, :, None] * 0.045
    height = grain * 0.010 + mold * 0.004 - scuff * 0.003
    rough = 0.80 + 0.15 * grain + bloom * 0.08 - scuff * 0.10
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=275)

def mat_ceramic(rng):
    peel = fbm(rng, 40, 4)                              # 釉面橘皮
    craze = np.clip(ridged(fbm(rng, 7, 5)) - 0.93, 0, 1) * 10   # 开片细纹
    tint = fbm(rng, 3, 4)
    alb = lerp_color((0.90, 0.905, 0.89), (0.97, 0.97, 0.955), tint)
    alb = shade(alb, 1 - craze * 0.10)
    sp = speckles(rng, 3500, 1)
    alb -= sp[:, :, None] * np.array([0.10, 0.08, 0.05], np.float32)
    height = peel * 0.0035 - craze * 0.002
    rough = 0.10 + 0.16 * peel + craze * 0.22 + sp * 0.15
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=1980)

def mat_cork(rng):
    f1, edge, cid = voronoi(rng, 92)
    pores = np.clip(1 - f1 * 2.2, 0, 1) ** 1.6          # 孔隙
    grain = fbm(rng, 36, 5)
    alb = lerp_color((0.52, 0.38, 0.24), (0.72, 0.56, 0.38), cid * 0.55 + grain * 0.45)
    alb = shade(alb, 1 - pores * 0.68)
    dark = np.clip(fbm(rng, 9, 4) - 0.62, 0, 1) * 1.8
    alb = shade(alb, 1 - dark * 0.35)
    height = grain * 0.012 - pores * 0.026 + cid * 0.004
    rough = 0.82 + 0.20 * grain + pores * 0.06
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=180)

def mat_copper(rng):
    streak = fbm(rng, 160, 4, aniso=0.02)
    oxide = np.clip(fbm(rng, 4, 6) - 0.55, 0, 1) * 2.4  # 氧化斑
    verd = np.clip(fbm(rng, 6, 5) - 0.68, 0, 1) * 2.6   # 铜绿
    alb = lerp_color((0.55, 0.26, 0.14), (0.78, 0.42, 0.24), streak)
    alb = alb * (1 - oxide[:, :, None] * 0.8) + oxide[:, :, None] * np.array([0.30, 0.17, 0.10], np.float32)
    alb = alb * (1 - verd[:, :, None] * 0.85) + verd[:, :, None] * np.array([0.22, 0.52, 0.45], np.float32)
    scr = blur(strokes(rng, 160, 90, 5, (60, 760)), 1)
    alb += scr[:, :, None] * np.array([0.10, 0.05, 0.02], np.float32)
    height = streak * 0.005 + oxide * 0.006 + verd * 0.008 - scr * 0.003
    rough = 0.28 + 0.20 * streak + oxide * 0.34 + verd * 0.40
    metal = 0.98 - oxide * 0.55 - verd * 0.80
    return dict(albedo=alb, height=height, roughness=rough, metalness=metal, ns=940)

def mat_zinc(rng):
    f1, edge, cid = voronoi(rng, 46)                    # 结晶晶粒（锌花）
    facet = 0.35 + 0.65 * cid
    streak = fbm(rng, 90, 3, aniso=0.05)
    whiterust = np.clip(fbm(rng, 5, 5) - 0.60, 0, 1) * 2.2
    alb = lerp_color((0.38, 0.42, 0.47), (0.62, 0.66, 0.70), facet * 0.75 + streak * 0.25)
    alb = shade(alb, 0.72 + 0.28 * np.clip(edge * 5, 0, 1))
    alb = alb * (1 - whiterust[:, :, None] * 0.8) + whiterust[:, :, None] * np.array([0.80, 0.82, 0.80], np.float32)
    height = cid * 0.006 + streak * 0.003 - np.clip(1 - edge * 5, 0, 1) * 0.005 + whiterust * 0.005
    rough = 0.42 + 0.28 * (1 - facet) + whiterust * 0.38
    metal = 0.95 - whiterust * 0.72
    return dict(albedo=alb, height=height, roughness=rough, metalness=metal, ns=320)

def mat_teal_plastic(rng):
    grain = fbm(rng, 150, 3)                            # 细咬花纹
    flow = fbm(rng, 8, 4, aniso=0.25)                   # 注塑流痕
    alb = lerp_color((0.015, 0.30, 0.34), (0.03, 0.42, 0.46), flow * 0.7 + grain * 0.3)
    scr = blur(strokes(rng, 220, 0, 65, (30, 480)), 1)
    alb += scr[:, :, None] * np.array([0.05, 0.10, 0.10], np.float32)
    scuff = np.clip(fbm(rng, 6, 4) - 0.64, 0, 1) * 1.7
    alb += scuff[:, :, None] * np.array([0.03, 0.06, 0.06], np.float32)
    height = grain * 0.0045 + flow * 0.002 - scr * 0.0025
    rough = 0.30 + 0.20 * grain + scr * 0.16 + scuff * 0.20
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=860)

def mat_paper_label(rng):
    fiber = fbm(rng, 130, 3, aniso=0.35)
    pulp = fbm(rng, 22, 4)
    alb = lerp_color((0.86, 0.84, 0.78), (0.95, 0.94, 0.90), pulp * 0.6 + fiber * 0.4)
    fib = blur(strokes(rng, 2600, 0, 90, (14, 90)), 0) / 1.0   # 纸纤维
    alb = shade(alb, 1 - np.clip(fib, 0, 1) * 0.10)
    stain = np.clip(fbm(rng, 3, 4) - 0.66, 0, 1) * 1.8
    alb = alb * (1 - stain[:, :, None] * 0.5) + stain[:, :, None] * np.array([0.78, 0.68, 0.50], np.float32)
    # 印刷版式：边框 + 横线 + 红色竖线（标签面，UV 0..1 整面使用）
    img = Image.fromarray(np.clip(alb * 255, 0, 255).astype(np.uint8))
    dr = ImageDraw.Draw(img)
    dr.rectangle([70, 70, S - 71, S - 71], outline=(52, 64, 88), width=10)
    dr.rectangle([104, 104, S - 105, S - 105], outline=(52, 64, 88), width=3)
    for i in range(9):
        y = 420 + i * 168
        dr.line([190, y, S - 190, y], fill=(120, 140, 170), width=4)
    dr.line([330, 190, 330, S - 190], fill=(178, 84, 84), width=5)
    alb = np.asarray(img, np.float32) / 255.0
    alb = shade(alb, 0.97 + 0.05 * fiber)               # 印刷后仍透纸纹
    height = fiber * 0.004 + pulp * 0.003 - np.clip(fib, 0, 1) * 0.0015
    rough = 0.78 + 0.20 * fiber + stain * 0.05
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=730)

def mat_wood(rng):
    warp = fbm(rng, 4, 5)
    xx = np.arange(S, dtype=np.float32)[None, :] / S
    rings = 0.5 + 0.5 * np.sin((xx * 46 + warp * 3.2) * 2 * math.pi)   # 年轮（沿 V 向）
    rings = rings ** 1.6
    grain = fbm(rng, 160, 4, aniso=0.015)               # 纵向木纤维
    alb = lerp_color((0.36, 0.23, 0.13), (0.62, 0.44, 0.27), rings * 0.65 + grain * 0.35)
    pore = speckles(rng, 20000, 1) * (0.4 + 0.6 * rings)
    alb = shade(alb, 1 - pore * 0.28)
    for _ in range(4):                                  # 木节
        r = int(rng.integers(60, 130))
        cx, cy = int(rng.integers(r + 40, S - r - 40)), int(rng.integers(r + 40, S - r - 40))
        yy, xxx = np.mgrid[-r:r, -r:r].astype(np.float32)
        d = np.sqrt((xxx * 1.0) ** 2 + (yy * 0.55) ** 2)
        knot = np.clip(1 - d / r, 0, 1)
        kr = 0.5 + 0.5 * np.sin(d * 0.32)
        sl = np.s_[cy - r:cy + r, cx - r:cx + r]
        alb[sl] = alb[sl] * (1 - knot[:, :, None] * 0.75) + \
            knot[:, :, None] * (np.array([0.30, 0.19, 0.10], np.float32) * (0.6 + 0.7 * kr[:, :, None]))
    seam = np.zeros((S, S), np.float32)                 # 拼板缝（每 512px 一块板）
    for x in (0, 512, 1024, 1536):
        seam[:, max(0, x - 2):x + 3] = 1.0
    seam = blur(seam, 1)
    alb = shade(alb, 1 - seam * 0.55)
    scr = blur(strokes(rng, 140, 90, 6, (60, 640)), 1)
    alb += scr[:, :, None] * 0.05
    height = rings * 0.006 + grain * 0.005 - pore * 0.004 - seam * 0.010 - scr * 0.003
    rough = 0.52 + 0.26 * (1 - rings) + seam * 0.18 + scr * 0.12
    return dict(albedo=alb, height=height, roughness=rough, metalness=None, ns=435)

MATERIALS = [
    # name, builder, 中文名, 用途
    ('bench',         mat_bench,         '深色实验台石材', '实验台面/桌面大面，耐酸碱环氧树脂石材质感'),
    ('brushed_steel', mat_brushed_steel, '拉丝不锈钢',     '铁架台杆、夹具、天平梁柱、金属件'),
    ('cast_iron',     mat_cast_iron,     '铸铁',           '铁架台底座、铁圈、重型支架'),
    ('glass',         mat_glass,         '玻璃',           '全部玻璃器皿（配合透明/折射材质，albedo 近白）'),
    ('rubber',        mat_rubber,        '橡胶',           '胶头滴管胶帽、塞子、垫脚、软管'),
    ('ceramic',       mat_ceramic,       '陶瓷釉面',       '坩埚、蒸发皿、研钵、燃烧匙'),
    ('cork',          mat_cork,          '软木',           '瓶塞、圆底烧瓶垫圈、夹子衬垫'),
    ('copper',        mat_copper,        '铜',             '铜电极、导线、酒精灯灯芯座、铜片'),
    ('zinc',          mat_zinc,          '锌',             '锌电极、锌粒/锌片（结晶锌花）'),
    ('teal_plastic',  mat_teal_plastic,  '青色塑料',       '活塞手柄、试剂瓶盖、塑料夹具、洗瓶'),
    ('paper_label',   mat_paper_label,   '纸标签',         '试剂瓶标签、温度计刻度背板（UV 整面 0..1）'),
    ('wood',          mat_wood,          '木材',           '天平台座、试管架、木垫块'),
]
METALS = {'brushed_steel', 'cast_iron', 'copper', 'zinc'}

def build_textures(out_dir):
    tex_dir = os.path.join(out_dir, 'textures'); os.makedirs(tex_dir, exist_ok=True)
    entries = []
    for i, (name, builder, cn, usage) in enumerate(MATERIALS):
        rng = np.random.default_rng(SEED + i * 7919)
        t0 = time.time(); m = builder(rng)
        dither = (rng.random((S, S, 1), dtype=np.float32) - 0.5) / 255.0
        maps = {'albedo': np.clip(m['albedo'] + dither, 0, 1),
                'normal': height_to_normal(m['height'], m['ns']),
                'roughness': np.clip(m['roughness'], 0.02, 1.0)}
        if name in METALS:
            maps['metalness'] = np.clip(m['metalness'], 0, 1)
        files = {}
        for kind, arr in maps.items():
            fn = f'{name}_{kind}.png'; path = os.path.join(tex_dir, fn)
            save_png(arr, path)
            files[kind] = {'file': f'textures/{fn}', 'bytes': os.path.getsize(path),
                           'mode': 'RGB' if arr.ndim == 3 else 'L',
                           'mean': round(float(arr.mean()), 4),
                           'std': round(float(arr.std()), 4)}
        entries.append({'name': name, 'cn_name': cn, 'usage': usage,
                        'normal_strength': m['ns'], 'maps': files})
        print(f'  texture {name}: {sum(f["bytes"] for f in files.values())/1e6:.2f} MB '
              f'({time.time()-t0:.1f}s)', flush=True)
    return entries

# ---------------------------------------------------------------- 环境图 IBL
def build_environment(out_dir):
    """2048x1024 等距柱状实验室：窗光、顶灯、台面反射带、试剂架剪影。"""
    W, H = 2048, 1024
    rng = np.random.default_rng(SEED + 4242)
    yy = np.arange(H, dtype=np.float32)[:, None] / H
    xx = np.arange(W, dtype=np.float32)[None, :] / W
    # 垂直分层：天花 / 墙面 / 台面 / 地面；水平方向窗光余弦调制（保证左右接缝连续）
    img = np.zeros((H, W, 3), np.float32)
    bands = [(0.00, (0.62, 0.64, 0.66)), (0.16, (0.78, 0.80, 0.80)),
             (0.52, (0.72, 0.74, 0.73)), (0.56, (0.16, 0.17, 0.19)),
             (0.66, (0.10, 0.11, 0.12)), (0.72, (0.42, 0.43, 0.44)),
             (1.00, (0.30, 0.31, 0.32))]
    for (y0, c0), (y1, c1) in zip(bands, bands[1:]):
        m = (yy >= y0) & (yy < y1)
        t = np.clip((yy - y0) / max(y1 - y0, 1e-6), 0, 1)
        col = np.array(c0, np.float32) * (1 - t) + np.array(c1, np.float32) * t
        img += m[:, :, None] * col[:, None, :]
    daylight = 0.82 + 0.38 * np.cos((xx - 0.30) * 2 * math.pi) ** 2
    img *= daylight[:, :, None] * np.array([1.02, 1.0, 0.94], np.float32)
    pil = Image.fromarray(np.clip(img * 255, 0, 255).astype(np.uint8))
    dr = ImageDraw.Draw(pil, 'RGBA')
    # 窗户（左侧主光源）：亮面 + 窗框 + 远景楼宇剪影
    for wx in (300, 560, 820):
        dr.rectangle([wx, 190, wx + 220, 540], fill=(238, 246, 252, 255))
        for i in range(5):
            bx = wx + 12 + i * 44
            bh = int(rng.integers(70, 190))
            dr.rectangle([bx, 540 - bh, bx + 34, 540], fill=(168, 188, 204, 160))
        for i in range(1, 4):
            dr.line([wx + i * 55, 190, wx + i * 55, 540], fill=(90, 96, 102, 255), width=7)
        dr.line([wx, 365, wx + 220, 365], fill=(90, 96, 102, 255), width=7)
        dr.rectangle([wx, 190, wx + 220, 540], outline=(70, 76, 82, 255), width=10)
    # 天花灯带（透视收缩的灯盘阵列）
    for row, (ly, lh, lw) in enumerate([(36, 26, 300), (92, 20, 240), (138, 15, 190)]):
        for lx in range(-100, W, 430):
            off = row * 70
            dr.rounded_rectangle([lx + off, ly, lx + off + lw, ly + lh], 8,
                                 fill=(252, 250, 240, 255))
    # 通风柜（右侧）
    dr.rectangle([1420, 210, 1830, 560], fill=(196, 202, 204, 255))
    dr.rectangle([1460, 250, 1790, 500], fill=(120, 140, 148, 255))
    dr.rectangle([1460, 250, 1790, 330], fill=(214, 228, 232, 200))
    dr.line([1460, 500, 1790, 500], fill=(60, 66, 70, 255), width=8)
    # 试剂架 + 瓶子剪影（背面墙）
    bottle_cols = [(150, 90, 40), (60, 110, 130), (90, 130, 80), (170, 170, 175), (120, 70, 90)]
    for shelf_y in (300, 410, 520):
        dr.rectangle([60, shelf_y + 64, 280, shelf_y + 74], fill=(96, 100, 104, 255))
        dr.rectangle([1860, shelf_y + 64, 2040, shelf_y + 74], fill=(96, 100, 104, 255))
        for base_x, span in ((66, 208), (1866, 168)):
            x = base_x
            while x < base_x + span - 22:
                bw = int(rng.integers(16, 34)); bh = int(rng.integers(38, 64))
                c = bottle_cols[int(rng.integers(0, len(bottle_cols)))]
                dr.rounded_rectangle([x, shelf_y + 64 - bh, x + bw, shelf_y + 64], 4, fill=c + (235,))
                dr.rectangle([x + bw // 3, shelf_y + 52 - bh, x + 2 * bw // 3, shelf_y + 64 - bh],
                             fill=c + (235,))
                x += bw + int(rng.integers(3, 10))
    # 白板
    dr.rectangle([1080, 230, 1380, 470], fill=(240, 242, 240, 255), outline=(120, 126, 130, 255), width=6)
    for i in range(6):
        y = 268 + i * 32
        dr.line([1110, y, 1110 + int(rng.integers(140, 240)), y], fill=(140, 160, 190, 170), width=5)
    # 台面反射带：窗光与顶灯在深色台面上的拉长高光
    for rx, rw, alpha in ((330, 190, 66), (590, 190, 60), (850, 190, 52),
                          (120, 260, 30), (1500, 300, 34), (1900, 200, 28)):
        dr.rounded_rectangle([rx, 588, rx + rw, 632], 20, fill=(225, 238, 248, alpha))
    # 台面上的器皿剪影（烧杯/瓶）
    for gx, gw, gh in ((420, 54, 84), (700, 40, 66), (1180, 62, 92), (1620, 46, 74), (1960, 52, 80)):
        dr.rounded_rectangle([gx, 578 - gh, gx + gw, 578], 6, fill=(170, 200, 210, 120),
                             outline=(230, 242, 246, 170), width=3)
    pil = pil.filter(ImageFilter.GaussianBlur(2.2))
    arr = np.asarray(pil, np.float32) / 255.0
    arr += (rng.random(arr.shape, dtype=np.float32) - 0.5) * 0.012
    # 左右接缝羽化，保证等距柱状环绕连续
    blend = 64
    left = arr[:, :blend].copy(); right = arr[:, -blend:].copy()
    t = (np.arange(blend, dtype=np.float32) / blend)[None, :, None]
    arr[:, :blend] = left * (0.5 + 0.5 * t) + right[:, ::-1] * (0.5 - 0.5 * t)
    arr[:, -blend:] = right * (0.5 + 0.5 * t[:, ::-1]) + left[:, ::-1] * (0.5 - 0.5 * t[:, ::-1])
    path = os.path.join(out_dir, 'environment_lab.png')
    save_png(np.clip(arr, 0, 1), path)
    print(f'  environment_lab.png: {os.path.getsize(path)/1e6:.2f} MB', flush=True)
    return {'file': 'environment_lab.png', 'bytes': os.path.getsize(path),
            'width': W, 'height': H, 'mode': 'RGB',
            'usage': '等距柱状环境图，供 IBL/反射探针：左侧窗光主光源、顶灯阵列、'
                     '深色台面反射带、通风柜与试剂架；左右接缝已羽化可环绕'}

# ---------------------------------------------------------------- 网格基础
class Part:
    __slots__ = ('v', 'vt', 'vn', 'f')
    def __init__(self):
        self.v, self.vt, self.vn, self.f = [], [], [], []
    def add_v(self, p, uv, n):
        self.v.append(tuple(float(x) for x in p))
        self.vt.append(tuple(float(x) for x in uv))
        ln = math.sqrt(sum(x * x for x in n)) or 1.0
        self.vn.append(tuple(float(x) / ln for x in n))
        return len(self.v) - 1

class Model:
    def __init__(self, name, cn, desc, usage):
        self.name, self.cn, self.desc, self.usage = name, cn, desc, usage
        self.v, self.vt, self.vn, self.f = [], [], [], []   # f: (i,j,k, material, group)
        self.parts = []
    def add(self, part, material, group, R=None, t=(0, 0, 0)):
        base = len(self.v)
        for p, uv, n in zip(part.v, part.vt, part.vn):
            if R is not None:
                p = tuple(sum(R[i][j] * p[j] for j in range(3)) + t[i] for i in range(3))
                n = tuple(sum(R[i][j] * n[j] for j in range(3)) for i in range(3))
            elif t != (0, 0, 0):
                p = tuple(p[i] + t[i] for i in range(3))
            self.v.append(p); self.vt.append(uv); self.vn.append(n)
        for a, b, c in part.f:
            self.f.append((a + base, b + base, c + base, material, group))
        if group not in self.parts:
            self.parts.append(group)
        return self

def Rx(a): c, s = math.cos(a), math.sin(a); return ((1, 0, 0), (0, c, -s), (0, s, c))
def Ry(a): c, s = math.cos(a), math.sin(a); return ((c, 0, s), (0, 1, 0), (-s, 0, c))
def Rz(a): c, s = math.cos(a), math.sin(a); return ((c, -s, 0), (s, c, 0), (0, 0, 1))
def Rmul(A, B):
    return tuple(tuple(sum(A[i][k] * B[k][j] for k in range(3)) for j in range(3)) for i in range(3))

def _sub(a, b): return tuple(a[i] - b[i] for i in range(3))
def _add(a, b): return tuple(a[i] + b[i] for i in range(3))
def _mul(a, s): return tuple(x * s for x in a)
def _dot(a, b): return sum(a[i] * b[i] for i in range(3))
def _cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def _norm(a):
    ln = math.sqrt(_dot(a, a)) or 1.0
    return tuple(x / ln for x in a)

def lathe(profile, seg=128, v_mode='y', deform=None, theta0=0.0, theta1=2 * math.pi,
          closed_caps=False, u_full=True):
    """回转体。profile 为 (r,y) 剖面线，遍历方向须使材料内侧在左（外法线取切线右侧）。
    双壁玻璃器皿的剖面即：外底中心 -> 外壁上行 -> 卷边 -> 内壁下行 -> 内底中心。"""
    part = Part()
    ys = [p[1] for p in profile]; ymin, ymax = min(ys), max(ys)
    arc_len = [0.0]
    for i in range(1, len(profile)):
        arc_len.append(arc_len[-1] + math.hypot(profile[i][0] - profile[i-1][0],
                                                profile[i][1] - profile[i-1][1]))
    total_arc = arc_len[-1] or 1.0
    full = abs((theta1 - theta0) - 2 * math.pi) < 1e-9
    rings = []
    for i, (r, y) in enumerate(profile):
        # 剖面切线（中心差分）-> 外法线 (ny, -nr) 的 (r,y) 分量
        r0, y0 = profile[max(i - 1, 0)]; r1, y1 = profile[min(i + 1, len(profile) - 1)]
        tr, ty = r1 - r0, y1 - y0
        ln = math.hypot(tr, ty) or 1.0
        nr, ny = ty / ln, -tr / ln
        v = (y - ymin) / max(ymax - ymin, 1e-9) if v_mode == 'y' else arc_len[i] / total_arc
        if r < 1e-7:
            rings.append([part.add_v((0, y, 0), (0.5, v), (0, ny, 0))])
            continue
        ring = []
        steps = seg if full else seg
        for j in range(steps + 1):
            th = theta0 + (theta1 - theta0) * j / steps
            rr, yy2 = (deform(th, r, y) if deform else (r, y))
            u = th / (2 * math.pi) if u_full else j / steps
            ring.append(part.add_v((rr * math.cos(th), yy2, rr * math.sin(th)), (u, v),
                                   (nr * math.cos(th), ny, nr * math.sin(th))))
        rings.append(ring)
    def idx(ring, j):
        return ring[0] if len(ring) == 1 else ring[j]
    for i in range(len(profile) - 1):
        for j in range(seg):
            A, B = idx(rings[i], j), idx(rings[i], j + 1)
            C, D = idx(rings[i + 1], j + 1), idx(rings[i + 1], j)
            if len({A, D, C}) == 3: part.f.append((A, D, C))
            if len({A, C, B}) == 3: part.f.append((A, C, B))
    if closed_caps and not full:
        # 部分回转的两个端面：剖面多边形扇形三角化
        cr = sum(p[0] for p in profile) / len(profile)
        cy = sum(p[1] for p in profile) / len(profile)
        for th, flip in ((theta0, False), (theta1, True)):
            n = (-math.sin(th), 0, math.cos(th))
            if flip: n = _mul(n, -1)
            cen = part.add_v((cr * math.cos(th), cy, cr * math.sin(th)), (0.5, 0.5), n)
            cap_profile = profile[:-1] if profile[0] == profile[-1] else profile
            pts = [part.add_v((r * math.cos(th), y, r * math.sin(th)),
                              (r * 8, y * 8), n) for r, y in cap_profile]
            for k in range(len(pts)):
                a, b = pts[k], pts[(k + 1) % len(pts)]
                part.f.append((cen, b, a) if flip else (cen, a, b))
    return part

def arc_pts(cr, cy, rad, a0, a1, n):
    """(r,y) 平面圆弧点列，角度自 +r 轴起逆时针。"""
    return [(cr + rad * math.cos(a0 + (a1 - a0) * i / n),
             cy + rad * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]

def smooth_profile(pts, per=6):
    """Catmull-Rom 平滑剖面控制点。"""
    if len(pts) < 3:
        return pts
    ext = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(len(ext) - 3):
        p0, p1, p2, p3 = ext[i:i + 4]
        for k in range(per):
            t = k / per; t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[d]) + (-p0[d] + p2[d]) * t +
                             (2 * p0[d] - 5 * p1[d] + 4 * p2[d] - p3[d]) * t2 +
                             (-p0[d] + 3 * p1[d] - 3 * p2[d] + p3[d]) * t3) for d in (0, 1)))
    out.append(pts[-1])
    return [(max(r, 0.0), y) for r, y in out]

def cylinder(p1, p2, r1, r2=None, seg=96, caps=True, rings=1):
    r2 = r1 if r2 is None else r2
    part = Part()
    axis = _norm(_sub(p2, p1))
    helper = (0, 1, 0) if abs(axis[1]) < 0.9 else (1, 0, 0)
    u = _norm(_cross(axis, helper)); w = _cross(axis, u)
    length = math.sqrt(_dot(_sub(p2, p1), _sub(p2, p1)))
    ring_idx = []
    for i in range(rings + 1):
        t = i / rings
        cen = _add(p1, _mul(_sub(p2, p1), t)); r = r1 + (r2 - r1) * t
        slope = (r2 - r1) / max(length, 1e-9)
        ring = []
        for j in range(seg + 1):
            th = 2 * math.pi * j / seg
            radial = _add(_mul(u, math.cos(th)), _mul(w, math.sin(th)))
            n = _norm(_sub(radial, _mul(axis, slope)))
            ring.append(part.add_v(_add(cen, _mul(radial, r)), (j / seg, t), n))
        ring_idx.append(ring)
    for i in range(rings):
        for j in range(seg):
            A, B = ring_idx[i][j], ring_idx[i][j + 1]
            C, D = ring_idx[i + 1][j + 1], ring_idx[i + 1][j]
            part.f.append((A, B, C)); part.f.append((A, C, D))
    if caps:
        for cen, r, sgn, vv in ((p1, r1, -1, 0.0), (p2, r2, 1, 1.0)):
            if r < 1e-7:
                continue
            n = _mul(axis, sgn)
            cidx = part.add_v(cen, (0.5, vv), n)
            rim = []
            for j in range(seg + 1):
                th = 2 * math.pi * j / seg
                radial = _add(_mul(u, math.cos(th)), _mul(w, math.sin(th)))
                rim.append(part.add_v(_add(cen, _mul(radial, r)),
                                      (0.5 + 0.5 * math.cos(th), vv), n))
            for j in range(seg):
                if sgn > 0: part.f.append((cidx, rim[j], rim[j + 1]))
                else: part.f.append((cidx, rim[j + 1], rim[j]))
    return part

def box(center, size, R=None):
    part = Part()
    hx, hy, hz = (s / 2 for s in size)
    faces = [  # (法线, 四角偏移)
        ((1, 0, 0), [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
        ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
        ((0, 1, 0), [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
        ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
        ((0, 0, 1), [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
        ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)]),
    ]
    for n, corners in faces:
        idx = []
        for k, off in enumerate(corners):
            p = off
            if R is not None:
                p = tuple(sum(R[i][j] * off[j] for j in range(3)) for i in range(3))
                nn = tuple(sum(R[i][j] * n[j] for j in range(3)) for i in range(3))
            else:
                nn = n
            idx.append(part.add_v(_add(center, p), ((k % 2), (k // 2)), nn))
        part.f.append((idx[0], idx[1], idx[2])); part.f.append((idx[0], idx[2], idx[3]))
    return part

def sphere(center, radii, seg=96, rings=48, phi0=0.0, phi1=math.pi):
    """椭球（phi 自 +Y 极角），可取部分作穹顶/帽。"""
    part = Part(); rx, ry, rz = radii
    rows = []
    for i in range(rings + 1):
        phi = phi0 + (phi1 - phi0) * i / rings
        sp, cp = math.sin(phi), math.cos(phi)
        if sp < 1e-6:
            rows.append([part.add_v(_add(center, (0, ry * cp, 0)), (0.5, 1 - i / rings),
                                    (0, cp, 0))])
            continue
        row = []
        for j in range(seg + 1):
            th = 2 * math.pi * j / seg
            p = (rx * sp * math.cos(th), ry * cp, rz * sp * math.sin(th))
            n = (p[0] / (rx * rx), p[1] / (ry * ry), p[2] / (rz * rz))
            row.append(part.add_v(_add(center, p), (j / seg, 1 - i / rings), n))
        rows.append(row)
    def idx(row, j):
        return row[0] if len(row) == 1 else row[j]
    for i in range(rings):
        for j in range(seg):
            A, B = idx(rows[i], j), idx(rows[i], j + 1)
            C, D = idx(rows[i + 1], j + 1), idx(rows[i + 1], j)
            if len({A, B, C}) == 3: part.f.append((A, B, C))
            if len({A, C, D}) == 3: part.f.append((A, C, D))
    return part

def torus(center, R, r, axis=(0, 1, 0), seg=96, tube_seg=20, arc=2 * math.pi, phase=0.0):
    part = Part()
    axis = _norm(axis)
    helper = (0, 1, 0) if abs(axis[1]) < 0.9 else (1, 0, 0)
    u = _norm(_cross(axis, helper)); w = _cross(axis, u)
    rows = []
    steps = seg if arc >= 2 * math.pi - 1e-9 else max(8, int(seg * arc / (2 * math.pi)))
    for i in range(steps + 1):
        th = phase + arc * i / steps
        radial = _add(_mul(u, math.cos(th)), _mul(w, math.sin(th)))
        cen = _add(center, _mul(radial, R))
        row = []
        for j in range(tube_seg + 1):
            ph = 2 * math.pi * j / tube_seg
            n = _add(_mul(radial, math.cos(ph)), _mul(axis, math.sin(ph)))
            row.append(part.add_v(_add(cen, _mul(n, r)), (i / steps, j / tube_seg), n))
        rows.append(row)
    for i in range(steps):
        for j in range(tube_seg):
            A, B = rows[i][j], rows[i][j + 1]
            C, D = rows[i + 1][j + 1], rows[i + 1][j]
            part.f.append((A, D, C)); part.f.append((A, C, B))
    return part

def tube_curve(points, r, seg=24, r_end=None):
    """沿折线/曲线扫掠圆管（导线、盐桥、螺纹、链条）。"""
    part = Part()
    pts = [tuple(p) for p in points]
    tangents = []
    for i in range(len(pts)):
        a = pts[max(i - 1, 0)]; b = pts[min(i + 1, len(pts) - 1)]
        tangents.append(_norm(_sub(b, a)))
    helper = (0, 1, 0) if abs(tangents[0][1]) < 0.9 else (1, 0, 0)
    normal = _norm(_cross(tangents[0], helper))
    rows = []
    for i, (p, tan) in enumerate(zip(pts, tangents)):
        normal = _norm(_sub(normal, _mul(tan, _dot(normal, tan))))
        binormal = _cross(tan, normal)
        rr = r if r_end is None else r + (r_end - r) * i / max(len(pts) - 1, 1)
        row = []
        for j in range(seg + 1):
            th = 2 * math.pi * j / seg
            n = _add(_mul(normal, math.cos(th)), _mul(binormal, math.sin(th)))
            row.append(part.add_v(_add(p, _mul(n, rr)), (j / seg, i / max(len(pts) - 1, 1)), n))
        rows.append(row)
    for i in range(len(pts) - 1):
        for j in range(seg):
            A, B = rows[i][j], rows[i][j + 1]
            C, D = rows[i + 1][j + 1], rows[i + 1][j]
            part.f.append((A, B, C)); part.f.append((A, C, D))
    for p, tan, row, sgn in ((pts[0], tangents[0], rows[0], -1),
                             (pts[-1], tangents[-1], rows[-1], 1)):
        n = _mul(tan, sgn)
        cidx = part.add_v(p, (0.5, 0.5), n)
        for j in range(seg):
            if sgn > 0: part.f.append((cidx, row[j], row[j + 1]))
            else: part.f.append((cidx, row[j + 1], row[j]))
    return part

def polyhedron(verts, faces):
    """平面多面体（天平梁等），逐面法线。"""
    part = Part()
    for face in faces:
        pts = [verts[i] for i in face]
        n = _norm(_cross(_sub(pts[1], pts[0]), _sub(pts[2], pts[0])))
        idx = [part.add_v(p, (p[0] * 6 + 0.5, p[1] * 6 + 0.5), n) for p in pts]
        for k in range(1, len(idx) - 1):
            part.f.append((idx[0], idx[k], idx[k + 1]))
    return part

def arc_band(r, y, h, theta_c, width, thick=0.00045, seg=None):
    """贴在圆柱面上的弧形刻度带（带厚度与端面）。"""
    profile = [(r, y), (r + thick, y), (r + thick, y + h), (r, y + h), (r, y)]
    seg = seg or max(6, int(96 * width / (2 * math.pi)))
    return lathe(profile, seg=seg, v_mode='arc', theta0=theta_c - width / 2,
                 theta1=theta_c + width / 2, closed_caps=True)

def tick_marks(model, r, heights, theta_c=math.pi / 2, group='graduation_ticks',
               material='dark_marking', long_every=5):
    """正面弧形刻度线：长/中/短三档。"""
    for i, y in enumerate(heights):
        w = 0.85 if i % long_every == 0 else (0.55 if i % (long_every // 2 or 1) == 0 else 0.34)
        model.add(arc_band(r, y, 0.0009, theta_c, w), material, group)

def glass_vessel_profile(r_out, h, wall=0.0016, base_t=0.004, r_in_top=None,
                         shoulder=None, neck_r=None, neck_top=None, flare=0.0):
    """直筒/带肩玻璃器皿双壁剖面：外底->外壁->(肩->颈)->卷边->内壁->内底。"""
    r_in = r_out - wall
    pts = [(0.0, 0.0), (r_out * 0.82, 0.0)]
    pts += arc_pts(r_out * 0.82, 0.006, 0.006, -math.pi / 2, 0, 4)[1:] \
        if r_out > 0.02 else [(r_out, 0.004)]
    # 上面圆角半径需与 r_out 匹配，修正末点半径
    pts[-1] = (r_out, pts[-1][1])
    top_y = neck_top if neck_top else h
    if shoulder is not None and neck_r is not None:
        pts.append((r_out, shoulder))
        pts += smooth_profile([(r_out, shoulder), (r_out * 0.97, shoulder + (top_y - shoulder) * 0.35),
                               (neck_r * 1.25, shoulder + (top_y - shoulder) * 0.72),
                               (neck_r, shoulder + (top_y - shoulder) * 0.86)], 5)[1:]
        pts.append((neck_r, top_y - 0.004))
        rim_r = neck_r + flare
    else:
        pts.append((r_out, h - 0.004))
        rim_r = r_out + flare
    # 卷边（外翻小圆环）后转入内壁
    pts += arc_pts(rim_r - 0.0022, top_y - 0.0022, 0.0022, 0, math.pi, 6)[1:]
    inner_top_r = (neck_r - wall) if neck_r else r_in
    pts.append((inner_top_r, top_y - 0.007))
    if shoulder is not None and neck_r is not None:
        pts.append((inner_top_r, shoulder + (top_y - shoulder) * 0.80))
        pts += smooth_profile([(inner_top_r, shoulder + (top_y - shoulder) * 0.80),
                               (neck_r * 1.1, shoulder + (top_y - shoulder) * 0.55),
                               (r_in * 0.96, shoulder + 0.012), (r_in, shoulder - 0.01)], 5)[1:]
    pts.append((r_in, base_t + 0.006))
    pts += arc_pts(r_in - 0.006, base_t + 0.006, 0.006, 0, -math.pi / 2, 4)[1:] \
        if r_in > 0.012 else [(r_in * 0.7, base_t)]
    pts.append((0.0, base_t))
    return pts

# ---------------------------------------------------------------- 仪器模型
def spout_deform(theta_c=0.0, y0=0.09, strength=0.006):
    """在杯口一侧压出导流嘴：近口沿处外扩并下沉（角度高斯衰减）。"""
    def deform(th, r, y):
        d = math.atan2(math.sin(th - theta_c), math.cos(th - theta_c))
        g = math.exp(-(d / 0.42) ** 2) * max(0.0, min(1.0, (y - y0) / 0.012))
        return r + strength * g, y - strength * 0.55 * g
    return deform

def stopcock(model, y, tube_r, group='stopcock'):
    """滴定管/分液漏斗活塞：横向阀体、锥形旋塞、青色塑料翼形手柄。"""
    model.add(cylinder((-tube_r - 0.004, y, 0), (tube_r + 0.004, y, 0),
                       tube_r + 0.0035, seg=96), 'glass', group + '_barrel')
    model.add(cylinder((tube_r + 0.002, y, 0), (tube_r + 0.016, y, 0),
                       tube_r + 0.0028, tube_r + 0.0012, seg=96), 'frosted_glass', group + '_plug')
    model.add(cylinder((-tube_r - 0.010, y, 0), (-tube_r - 0.003, y, 0),
                       tube_r + 0.0016, seg=96), 'frosted_glass', group + '_plug_tail')
    hx = tube_r + 0.020
    model.add(box((hx, y, 0), (0.007, 0.034, 0.011)), 'teal_plastic', group + '_handle')
    model.add(sphere((hx, y + 0.017, 0), (0.0055, 0.0055, 0.007), seg=96, rings=24),
              'teal_plastic', group + '_handle')
    model.add(sphere((hx, y - 0.017, 0), (0.0055, 0.0055, 0.007), seg=96, rings=24),
              'teal_plastic', group + '_handle')

def build_models():
    models = []
    # 1 烧杯 ------------------------------------------------------------
    m = Model('beaker', '烧杯', '250 mL 双壁玻璃烧杯：壁厚 1.6 mm、卷边口、导流嘴、正面弧形刻度',
              '配制/加热溶液；glass 材质 + dark_marking 刻度')
    m.add(lathe(glass_vessel_profile(0.042, 0.105), seg=128,
                deform=spout_deform(0.0, 0.088, 0.007)), 'glass', 'double_wall_body')
    tick_marks(m, 0.042, [0.018 + i * 0.0085 for i in range(10)])
    m.add(arc_band(0.042, 0.052, 0.020, math.pi / 2 + 1.15, 0.55, thick=0.00035),
          'frosted_glass', 'frosted_label_patch')
    models.append(m)
    # 2 试管 ------------------------------------------------------------
    m = Model('test_tube', '试管', '圆底双壁试管：半球底、外翻卷边口',
              '少量试剂反应/加热；glass 材质')
    prof = [(0.0, 0.0)] + arc_pts(0.0, 0.009, 0.009, -math.pi / 2, 0, 10)[1:]
    prof += [(0.009, 0.142)]
    prof += arc_pts(0.0095, 0.146, 0.0026, -math.pi / 2, math.pi * 0.85, 8)[1:]
    prof += [(0.0076, 0.140), (0.0076, 0.012)]
    prof += arc_pts(0.0, 0.012, 0.0076, 0, -math.pi / 2, 10)[1:]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_body')
    models.append(m)
    # 3 锥形瓶 ----------------------------------------------------------
    m = Model('conical_flask', '锥形瓶', '250 mL 锥形瓶：锥体双壁、圆肩过渡、直颈卷边、刻度',
              '滴定/振荡反应；glass 材质')
    prof = [(0.0, 0.0), (0.036, 0.0)]
    prof += arc_pts(0.036, 0.006, 0.006, -math.pi / 2, 0, 4)[1:]
    prof[-1] = (0.042, 0.006)
    prof += smooth_profile([(0.042, 0.006), (0.038, 0.030), (0.028, 0.062),
                            (0.019, 0.090), (0.0165, 0.102)], 6)[1:]
    prof += [(0.0165, 0.140)]
    prof += arc_pts(0.0152, 0.1428, 0.0028, 0, math.pi, 6)[1:]
    prof += [(0.0148, 0.138), (0.0148, 0.104)]
    prof += smooth_profile([(0.0148, 0.104), (0.017, 0.090), (0.026, 0.062),
                            (0.036, 0.030), (0.0402, 0.010)], 6)[1:]
    prof += [(0.034, 0.004), (0.0, 0.004)]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_body')
    for i, y in enumerate([0.020 + k * 0.011 for k in range(6)]):
        r_at = 0.042 - (y - 0.006) * 0.30
        m.add(arc_band(r_at, y, 0.0009, math.pi / 2, 0.8 if i % 2 == 0 else 0.5),
              'dark_marking', 'graduation_ticks')
    models.append(m)
    # 4 圆底烧瓶 --------------------------------------------------------
    m = Model('round_flask', '圆底烧瓶', '球体双壁圆底烧瓶 + 直颈磨口 + 软木垫圈',
              '加热回流/蒸馏；glass + cork 垫圈')
    R, cy = 0.050, 0.051
    outer = [(max(R * math.sin(a), 0.0), cy - R * math.cos(a))
             for a in [i / 28 * 2.80 for i in range(29)]]          # 底极点->颈根
    prof = outer + [(0.0165, 0.118), (0.0165, 0.150)]
    prof += arc_pts(0.0152, 0.1528, 0.0028, 0, math.pi, 6)[1:]
    prof += [(0.0148, 0.146), (0.0148, 0.116)]
    Ri = R - 0.0018
    prof += [(max(Ri * math.sin(a), 0.0), cy - Ri * math.cos(a))
             for a in [2.80 - i / 28 * 2.80 for i in range(1, 29)]]
    prof.append((0.0, cy - Ri))
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_body')
    m.add(torus((0, 0.011, 0), 0.034, 0.0085, seg=128, tube_seg=24), 'cork', 'cork_support_ring')
    m.add(cylinder((0, 0.128, 0), (0, 0.150, 0), 0.0168, seg=96, caps=False),
          'frosted_glass', 'ground_joint_band')
    models.append(m)
    # 5 容量瓶 ----------------------------------------------------------
    m = Model('volumetric_flask', '容量瓶', '平底梨形瓶体、细长颈、颈部标线环、磨口玻璃塞',
              '配制准确浓度溶液；glass + frosted_glass 塞')
    prof = [(0.0, 0.0), (0.030, 0.0)]
    prof += arc_pts(0.030, 0.007, 0.007, -math.pi / 2, 0, 4)[1:]
    prof[-1] = (0.037, 0.007)
    prof += smooth_profile([(0.037, 0.007), (0.039, 0.028), (0.033, 0.058),
                            (0.018, 0.082), (0.0105, 0.096)], 6)[1:]
    prof += [(0.0105, 0.168)]
    prof += arc_pts(0.0094, 0.1706, 0.0026, 0, math.pi, 6)[1:]
    prof += [(0.0088, 0.164), (0.0088, 0.098)]
    prof += smooth_profile([(0.0088, 0.098), (0.016, 0.082), (0.031, 0.058),
                            (0.0372, 0.028), (0.0352, 0.009)], 6)[1:]
    prof += [(0.028, 0.004), (0.0, 0.004)]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_body')
    m.add(torus((0, 0.148, 0), 0.0107, 0.00055, seg=128, tube_seg=8),
          'dark_marking', 'calibration_ring')
    stopper = [(0.0, 0.150), (0.0078, 0.150), (0.0088, 0.170), (0.0135, 0.174),
               (0.0135, 0.180), (0.010, 0.186), (0.0, 0.187)]
    m.add(lathe(stopper, seg=96), 'frosted_glass', 'ground_glass_stopper')
    models.append(m)
    # 6 滴定管 ----------------------------------------------------------
    m = Model('burette', '滴定管', '50 mL 酸式滴定管：长管双壁、51 道刻度环几何、活塞、尖嘴、上口喇叭',
              '滴定量取液体；glass + teal_plastic 活塞手柄')
    prof = [(0.0, 0.0), (0.0016, 0.0), (0.0022, 0.018), (0.0042, 0.045),
            (0.0042, 0.072), (0.0072, 0.088), (0.0072, 0.600)]
    prof += arc_pts(0.0098, 0.606, 0.0042, -math.pi / 2, math.pi * 0.8, 8)[1:]
    prof += [(0.0056, 0.598), (0.0056, 0.092), (0.0028, 0.072), (0.0028, 0.048),
             (0.0011, 0.020), (0.0, 0.006)]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_tube')
    for i in range(51):                                    # 0..50 mL 刻度环
        y = 0.565 - i * 0.0092
        major = (i % 5 == 0)
        m.add(torus((0, y, 0), 0.00725, 0.00042 if major else 0.00028,
                    seg=96, tube_seg=6), 'dark_marking', 'graduation_rings')
        if major:
            m.add(arc_band(0.0072, y - 0.0035, 0.0008, math.pi / 2, 1.5),
                  'dark_marking', 'graduation_long_ticks')
    stopcock(m, 0.062, 0.0042)
    models.append(m)
    # 7 漏斗 ------------------------------------------------------------
    m = Model('funnel', '漏斗', '60 度锥形漏斗：双壁锥体、卷边、长颈管、内壁导流棱',
              '过滤/转移液体；glass 材质')
    prof = [(0.0, 0.0), (0.0032, 0.0), (0.0032, 0.085)]
    prof += smooth_profile([(0.0032, 0.085), (0.006, 0.096), (0.020, 0.112),
                            (0.038, 0.130), (0.046, 0.140)], 5)[1:]
    prof += arc_pts(0.0452, 0.1428, 0.0028, 0, math.pi, 6)[1:]
    prof += smooth_profile([(0.0424, 0.140), (0.036, 0.128), (0.018, 0.110),
                            (0.0048, 0.096), (0.0018, 0.088)], 5)[1:]
    prof += [(0.0018, 0.004), (0.0, 0.004)]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_cone_and_stem')
    for k in range(3):                                     # 内壁三条导流棱
        th = k * 2 * math.pi / 3 + 0.5
        p1 = (0.005 * math.cos(th), 0.098, 0.005 * math.sin(th))
        p2 = (0.040 * math.cos(th), 0.136, 0.040 * math.sin(th))
        m.add(cylinder(p1, p2, 0.0011, 0.0011, seg=96), 'glass', 'inner_ribs')
    models.append(m)
    # 8 分液漏斗 --------------------------------------------------------
    m = Model('sep_funnel', '分液漏斗', '梨形分液漏斗：双壁球体、上口磨口塞、下活塞与尖嘴管',
              '萃取分液；glass + frosted_glass + teal_plastic')
    prof = [(0.0, 0.0), (0.0018, 0.0), (0.0026, 0.030), (0.0044, 0.052),
            (0.0044, 0.078), (0.008, 0.092)]
    prof += smooth_profile([(0.008, 0.092), (0.026, 0.104), (0.038, 0.130),
                            (0.036, 0.162), (0.022, 0.188), (0.0135, 0.200)], 6)[1:]
    prof += [(0.0135, 0.222)]
    prof += arc_pts(0.0124, 0.2246, 0.0026, 0, math.pi, 6)[1:]
    prof += [(0.0118, 0.218), (0.0118, 0.202)]
    prof += smooth_profile([(0.0118, 0.202), (0.020, 0.186), (0.034, 0.160),
                            (0.0362, 0.130), (0.024, 0.106), (0.0062, 0.094)], 6)[1:]
    prof += [(0.0028, 0.080), (0.0028, 0.054), (0.0012, 0.032), (0.0, 0.008)]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_pear_body')
    stopcock(m, 0.066, 0.0044)
    stopper = [(0.0, 0.204), (0.0108, 0.204), (0.0118, 0.222), (0.016, 0.226),
               (0.016, 0.232), (0.012, 0.238), (0.0, 0.239)]
    m.add(lathe(stopper, seg=96), 'frosted_glass', 'ground_glass_stopper')
    models.append(m)
    # 9 集气瓶 ----------------------------------------------------------
    m = Model('gas_jar', '集气瓶', '厚壁集气瓶：磨口瓶口、毛玻璃盖片带提钮、底座环',
              '收集/贮存气体；glass + frosted_glass 盖')
    m.add(lathe(glass_vessel_profile(0.040, 0.180, wall=0.0026, base_t=0.006), seg=128),
          'glass', 'thick_double_wall_body')
    m.add(cylinder((0, 0.164, 0), (0, 0.180, 0), 0.0404, seg=128, caps=False),
          'frosted_glass', 'ground_rim_band')
    lid = [(0.0, 0.180), (0.046, 0.180), (0.046, 0.185), (0.040, 0.188),
           (0.012, 0.190), (0.010, 0.198), (0.014, 0.204), (0.0, 0.206)]
    m.add(lathe(lid, seg=128), 'frosted_glass', 'ground_glass_lid_with_knob')
    m.add(torus((0, 0.006, 0), 0.0395, 0.0032, seg=128, tube_seg=16), 'glass', 'base_ring')
    models.append(m)
    # 10 试剂瓶 ---------------------------------------------------------
    m = Model('reagent_bottle', '试剂瓶', '棕色细口试剂瓶：圆肩、磨口塞、正面纸标签弧面片',
              '贮存试剂；amber_glass + paper_label')
    m.add(lathe(glass_vessel_profile(0.034, 0.135, wall=0.0022, base_t=0.005,
                                     shoulder=0.098, neck_r=0.0135, neck_top=0.135,
                                     flare=0.0015), seg=128),
          'amber_glass', 'double_wall_body')
    stopper = [(0.0, 0.118), (0.0108, 0.118), (0.0122, 0.136), (0.017, 0.140),
               (0.017, 0.146), (0.013, 0.152), (0.0, 0.153)]
    m.add(lathe(stopper, seg=96), 'frosted_glass', 'ground_glass_stopper')
    label_prof = [(0.0342, 0.026), (0.0349, 0.026), (0.0349, 0.082), (0.0342, 0.082),
                  (0.0342, 0.026)]
    m.add(lathe(label_prof, seg=48, v_mode='y', theta0=math.pi / 2 - 0.95,
                theta1=math.pi / 2 + 0.95, closed_caps=True, u_full=False),
          'paper_label', 'curved_paper_label')
    models.append(m)
    # 11 冷凝管 ---------------------------------------------------------
    m = Model('condenser', '冷凝管', '直形冷凝管：内管贯通、外套管双壁、上下斜支管带宝塔纹、磨口接头、冷却水层',
              '蒸馏冷凝；glass + liquid_blue 冷却水')
    inner = [(0.0, 0.0), (0.0085, 0.0), (0.0085, 0.030), (0.0115, 0.040),
             (0.0115, 0.330), (0.0135, 0.345), (0.0135, 0.375)]
    inner += arc_pts(0.0122, 0.3776, 0.0026, 0, math.pi, 6)[1:]
    inner += [(0.0118, 0.372), (0.0118, 0.348), (0.0098, 0.332), (0.0098, 0.042),
              (0.0068, 0.032), (0.0068, 0.004), (0.0, 0.004)]
    m.add(lathe(inner, seg=128), 'glass', 'inner_tube')
    jacket = [(0.0118, 0.055), (0.021, 0.062), (0.0235, 0.078), (0.0235, 0.292),
              (0.021, 0.308), (0.0118, 0.315), (0.0118, 0.308), (0.0195, 0.300),
              (0.0215, 0.290), (0.0215, 0.080), (0.0195, 0.070), (0.0118, 0.062),
              (0.0118, 0.055)]
    m.add(lathe(jacket, seg=128), 'glass', 'outer_jacket_double_wall')
    water = [(0.0122, 0.066), (0.0212, 0.072), (0.0212, 0.288), (0.0122, 0.298),
             (0.0122, 0.066)]
    m.add(lathe(water, seg=96), 'liquid_blue', 'cooling_water_layer')
    for y_base, sgn, grp in ((0.082, -1, 'lower_hose_barb'), (0.288, 1, 'upper_hose_barb')):
        # 斜支管 + 三级宝塔纹（防滑脱）
        direction = _norm((0.82 * sgn, 0.45 * sgn, 0))
        p0 = (0.016 * sgn, y_base, 0)
        p1 = _add(p0, _mul(direction, 0.052))
        m.add(cylinder(p0, p1, 0.0058, 0.0048, seg=96), 'glass', grp)
        for k in range(3):
            c = _add(p0, _mul(direction, 0.018 + k * 0.011))
            m.add(cylinder(_add(c, _mul(direction, -0.003)), _add(c, _mul(direction, 0.003)),
                           0.0072 - k * 0.0006, 0.0056 - k * 0.0006, seg=96), 'glass', grp + '_ribs')
    m.add(cylinder((0, 0.345, 0), (0, 0.372, 0), 0.0138, seg=96, caps=False),
          'frosted_glass', 'ground_joint_top')
    m.add(cylinder((0, 0.004, 0), (0, 0.028, 0), 0.0088, seg=96, caps=False),
          'frosted_glass', 'ground_joint_bottom')
    models.append(m)
    # 12 酒精灯 ---------------------------------------------------------
    m = Model('alcohol_lamp', '酒精灯', '玻璃灯体带燃料液面、铜灯芯座、棉灯芯焦头、旁置玻璃灯帽',
              '加热热源；glass + copper + rubber(焦头)')
    body = [(0.0, 0.0), (0.030, 0.0)]
    body += arc_pts(0.030, 0.006, 0.006, -math.pi / 2, 0, 4)[1:]
    body[-1] = (0.036, 0.006)
    body += smooth_profile([(0.036, 0.006), (0.037, 0.026), (0.030, 0.052),
                            (0.017, 0.068), (0.0135, 0.074)], 6)[1:]
    body += [(0.0135, 0.082)]
    body += arc_pts(0.0124, 0.0846, 0.0026, 0, math.pi, 6)[1:]
    body += [(0.0118, 0.078), (0.0118, 0.072)]
    body += smooth_profile([(0.0118, 0.072), (0.016, 0.064), (0.028, 0.050),
                            (0.0352, 0.026), (0.0342, 0.009)], 6)[1:]
    body += [(0.027, 0.004), (0.0, 0.004)]
    m.add(lathe(body, seg=128), 'glass', 'double_wall_reservoir')
    fuel = [(0.0, 0.005), (0.0335, 0.005), (0.0345, 0.024), (0.032, 0.040), (0.0, 0.040)]
    m.add(lathe(fuel, seg=96), 'liquid_amber', 'fuel_liquid')
    m.add(cylinder((0, 0.074, 0), (0, 0.090, 0), 0.0125, 0.0105, seg=96),
          'copper', 'wick_holder')
    m.add(torus((0, 0.088, 0), 0.0108, 0.0018, seg=96, tube_seg=12), 'copper', 'wick_holder_rim')
    m.add(cylinder((0, 0.082, 0), (0, 0.104, 0), 0.0042, 0.0036, seg=96),
          'paper_label', 'cotton_wick')
    m.add(cylinder((0, 0.100, 0), (0, 0.106, 0), 0.0037, 0.0030, seg=96),
          'rubber', 'charred_wick_tip')
    cap = [(0.0, 0.0495), (0.013, 0.0495)]
    cap += arc_pts(0.013, 0.034, 0.0155, math.pi / 2, 0, 8)[1:]
    cap += [(0.0285, 0.0), (0.031, 0.0), (0.031, 0.034)]
    cap += arc_pts(0.013, 0.034, 0.018, 0, math.pi / 2, 8)[1:]
    cap.append((0.0, 0.052))
    m.add(lathe(cap, seg=128), 'glass', 'glass_cap_beside', t=(0.082, 0, 0.012))
    models.append(m)
    # 13 铁架台 ---------------------------------------------------------
    m = Model('stand', '铁架台', '实验台面石材板（可隐藏分组）+ 铸铁底座（叠层）+ 不锈钢杆 + 铁圈 + 双爪夹（螺杆螺纹/翼形旋钮/软木衬垫）',
              '固定/支撑加热装置；bench + cast_iron + brushed_steel + cork')
    m.add(box((0, -0.013, 0), (0.310, 0.026, 0.210)), 'bench', 'bench_top_slab')
    m.add(box((0, 0.009, 0), (0.210, 0.018, 0.135)), 'cast_iron', 'cast_iron_base')
    m.add(box((0, 0.021, 0), (0.190, 0.008, 0.118)), 'cast_iron', 'cast_iron_base_step')
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add(cylinder((sx * 0.092, 0.0, sz * 0.054), (sx * 0.092, 0.004, sz * 0.054),
                           0.011, seg=96), 'rubber', 'rubber_feet')
    rod_x = -0.078
    m.add(cylinder((rod_x, 0.020, 0), (rod_x, 0.620, 0), 0.006, seg=96),
          'brushed_steel', 'vertical_rod')
    m.add(sphere((rod_x, 0.622, 0), (0.0075, 0.0075, 0.0075), seg=96, rings=24),
          'brushed_steel', 'rod_top_cap')
    m.add(cylinder((rod_x, 0.020, 0), (rod_x, 0.045, 0), 0.013, 0.009, seg=96),
          'cast_iron', 'rod_socket')
    # 铁圈：水平圆环 + 横臂 + 十字夹头
    ring_y, ring_cx = 0.300, 0.030
    m.add(torus((ring_cx, ring_y, 0), 0.052, 0.0042, seg=128, tube_seg=20),
          'cast_iron', 'iron_ring')
    m.add(cylinder((rod_x, ring_y, 0), (ring_cx - 0.048, ring_y, 0), 0.0042, seg=96),
          'cast_iron', 'iron_ring_arm')
    m.add(box((rod_x, ring_y, 0), (0.030, 0.028, 0.030)), 'cast_iron', 'bosshead_ring')
    m.add(cylinder((rod_x, ring_y, -0.030), (rod_x, ring_y, -0.016), 0.004, seg=96),
          'brushed_steel', 'bosshead_screw')
    m.add(box((rod_x, ring_y, -0.034), (0.030, 0.009, 0.007)), 'teal_plastic', 'bosshead_wing_knob')
    # 双爪夹（上方）：横臂、固定爪/活动爪弧形爪片、螺杆与旋钮
    clamp_y = 0.470
    m.add(box((rod_x, clamp_y, 0), (0.030, 0.028, 0.030)), 'cast_iron', 'bosshead_clamp')
    m.add(cylinder((rod_x, clamp_y, 0), (0.005, clamp_y, 0), 0.0045, seg=96),
          'brushed_steel', 'clamp_arm')
    for sgn, grp in ((1, 'clamp_jaw_fixed'), (-1, 'clamp_jaw_moving')):
        jaw_pts = [(0.005 + 0.030 * math.sin(a), clamp_y + 0.004 * math.sin(a * 2),
                    sgn * (0.016 - 0.013 * math.sin(a))) for a in
                   [i / 14 * math.pi * 0.92 for i in range(15)]]
        m.add(tube_curve(jaw_pts, 0.0036, seg=24), 'brushed_steel', grp)
        pad_pts = [(0.005 + 0.030 * math.sin(a), clamp_y,
                    sgn * (0.0135 - 0.011 * math.sin(a))) for a in
                   [0.35 + i / 10 * 2.1 for i in range(11)]]
        m.add(tube_curve(pad_pts, 0.0026, seg=24), 'cork', grp + '_cork_pad')
    screw_pts = []                                     # 螺杆螺纹（螺旋扫掠）
    for i in range(121):
        t = i / 120; a = t * math.pi * 2 * 14
        screw_pts.append((-0.012 + t * 0.030, clamp_y - 0.020 + 0.0032 * math.cos(a),
                          0.0032 * math.sin(a)))
    m.add(cylinder((-0.014, clamp_y - 0.020, 0), (0.020, clamp_y - 0.020, 0),
                   0.0032, seg=96), 'brushed_steel', 'clamp_screw_shaft')
    m.add(tube_curve(screw_pts, 0.0011, seg=16), 'brushed_steel', 'clamp_screw_thread')
    m.add(cylinder((-0.026, clamp_y - 0.020, 0), (-0.014, clamp_y - 0.020, 0),
                   0.009, seg=96), 'teal_plastic', 'clamp_knob')
    for k in range(8):                                 # 旋钮防滑凸棱
        a = k * math.pi / 4
        m.add(box((-0.020, clamp_y - 0.020 + 0.0095 * math.cos(a), 0.0095 * math.sin(a)),
                  (0.011, 0.0035, 0.0035), R=Rx(a)), 'teal_plastic', 'clamp_knob_ribs')
    models.append(m)
    # 14 坩埚 -----------------------------------------------------------
    m = Model('crucible', '坩埚', '陶瓷坩埚：厚壁锥杯、釉面带、旁置带提钮坩埚盖',
              '高温灼烧固体；ceramic 材质')
    prof = [(0.0, 0.0), (0.017, 0.0)]
    prof += arc_pts(0.017, 0.005, 0.005, -math.pi / 2, 0, 4)[1:]
    prof[-1] = (0.022, 0.005)
    prof += smooth_profile([(0.022, 0.005), (0.026, 0.022), (0.030, 0.042),
                            (0.0315, 0.052)], 5)[1:]
    prof += arc_pts(0.0298, 0.0538, 0.0026, 0, math.pi, 6)[1:]
    prof += smooth_profile([(0.0272, 0.050), (0.0255, 0.040), (0.0215, 0.020),
                            (0.018, 0.009)], 5)[1:]
    prof += [(0.012, 0.006), (0.0, 0.006)]
    m.add(lathe(prof, seg=128), 'ceramic', 'thick_wall_cup')
    m.add(torus((0, 0.046, 0), 0.0308, 0.0016, seg=128, tube_seg=12),
          'teal_plastic', 'glaze_band')
    lid = [(0.0, 0.0), (0.034, 0.0), (0.034, 0.004), (0.028, 0.009), (0.012, 0.012),
           (0.009, 0.018), (0.013, 0.023), (0.0, 0.025)]
    m.add(lathe(lid, seg=128), 'ceramic', 'lid_with_knob_beside', t=(0.078, 0, 0.010))
    models.append(m)
    # 15 蒸发皿 ---------------------------------------------------------
    m = Model('evaporating_dish', '蒸发皿', '浅口陶瓷蒸发皿：双壁弧面、导流嘴、底足环',
              '蒸发浓缩溶液；ceramic 材质')
    prof = [(0.0, 0.002), (0.020, 0.002), (0.020, 0.0), (0.026, 0.0)]
    prof += smooth_profile([(0.026, 0.0), (0.040, 0.006), (0.052, 0.018),
                            (0.058, 0.032), (0.059, 0.038)], 6)[1:]
    prof += arc_pts(0.0572, 0.0398, 0.0026, 0, math.pi, 6)[1:]
    prof += smooth_profile([(0.0546, 0.036), (0.050, 0.024), (0.038, 0.012),
                            (0.022, 0.007), (0.0, 0.006)], 6)[1:]
    m.add(lathe(prof, seg=128, deform=spout_deform(0.0, 0.026, 0.005)),
          'ceramic', 'double_wall_dish')
    models.append(m)
    # 16 温度计 ---------------------------------------------------------
    m = Model('thermometer', '温度计', '红液温度计：玻璃杆、感温泡、红色液柱、纸刻度背板与刻度齿、顶部挂环',
              '测温；glass + mercury_red + paper_label')
    m.add(sphere((0, 0.016, 0), (0.0085, 0.016, 0.0085), seg=96, rings=40),
          'glass', 'bulb')
    m.add(sphere((0, 0.014, 0), (0.0062, 0.0125, 0.0062), seg=96, rings=32),
          'mercury_red', 'red_liquid_bulb')
    stem = [(0.0, 0.020), (0.0058, 0.020), (0.0058, 0.300)]
    stem += arc_pts(0.0048, 0.3022, 0.0022, 0, math.pi, 6)[1:]
    stem += [(0.0038, 0.298), (0.0038, 0.026), (0.0, 0.026)]
    m.add(lathe(stem, seg=96), 'glass', 'glass_stem_double_wall')
    m.add(box((0, 0.165, -0.0022), (0.0072, 0.250, 0.0012)), 'paper_label', 'scale_backing_strip')
    m.add(cylinder((0, 0.020, 0.0012), (0, 0.212, 0.0012), 0.0011, seg=96),
          'mercury_red', 'red_liquid_column')
    m.add(cylinder((0, 0.212, 0.0012), (0, 0.292, 0.0012), 0.00055, seg=96),
          'glass', 'capillary_above_column')
    for i in range(31):                                # 刻度齿（长/短）
        y = 0.045 + i * 0.0082
        wdt = 0.0048 if i % 5 == 0 else 0.0028
        m.add(box((-0.0036 + wdt / 2, y, 0.0008), (wdt, 0.0007, 0.0006)),
              'dark_marking', 'scale_ticks')
    m.add(torus((0, 0.312, 0), 0.0075, 0.0016, axis=(0, 0, 1), seg=96, tube_seg=16),
          'glass', 'hanging_ring')
    models.append(m)
    # 17 胶头滴管 -------------------------------------------------------
    m = Model('dropper', '胶头滴管', '玻璃滴管：锥形尖嘴双壁、管内液柱、橡胶胶帽带防滑棱',
              '移取少量液体；glass + rubber')
    prof = [(0.0, 0.0), (0.0011, 0.0), (0.0018, 0.016), (0.0038, 0.038),
            (0.0046, 0.052), (0.0046, 0.128)]
    prof += arc_pts(0.0040, 0.1304, 0.0022, 0, math.pi, 6)[1:]
    prof += [(0.0034, 0.126), (0.0034, 0.054), (0.0026, 0.040), (0.0009, 0.018),
             (0.0, 0.006)]
    m.add(lathe(prof, seg=128), 'glass', 'double_wall_pipette')
    liquid = [(0.0, 0.008), (0.0010, 0.008), (0.0024, 0.040), (0.0031, 0.054),
              (0.0031, 0.082), (0.0, 0.082)]
    m.add(lathe(liquid, seg=96), 'liquid_blue', 'liquid_column')
    bulb = [(0.0, 0.122), (0.0058, 0.122), (0.0062, 0.134)]
    bulb += smooth_profile([(0.0062, 0.134), (0.0115, 0.144), (0.0130, 0.158),
                            (0.0095, 0.172), (0.0, 0.177)], 6)[1:]
    m.add(lathe(bulb, seg=128), 'rubber', 'rubber_bulb')
    for k in range(3):
        m.add(torus((0, 0.150 + k * 0.008, 0), 0.0126 - abs(k - 1) * 0.0009, 0.0011,
                    seg=128, tube_seg=10), 'rubber', 'bulb_grip_rings')
    m.add(sphere((0, -0.0035, 0), (0.0022, 0.0032, 0.0022), seg=96, rings=24),
          'liquid_blue', 'hanging_droplet')
    models.append(m)
    # 18 研钵 -----------------------------------------------------------
    m = Model('mortar', '研钵', '陶瓷研钵：厚壁碗、底足、导流嘴；旁置斜放研杵（杵头+柄）',
              '研磨固体；ceramic 材质')
    prof = [(0.0, 0.004), (0.030, 0.004), (0.030, 0.0), (0.038, 0.0)]
    prof += smooth_profile([(0.038, 0.0), (0.052, 0.010), (0.060, 0.030),
                            (0.062, 0.052), (0.061, 0.062)], 6)[1:]
    prof += arc_pts(0.0588, 0.0642, 0.0032, 0, math.pi, 6)[1:]
    prof += smooth_profile([(0.0556, 0.060), (0.052, 0.038), (0.042, 0.020),
                            (0.024, 0.013), (0.0, 0.012)], 6)[1:]
    m.add(lathe(prof, seg=128, deform=spout_deform(0.0, 0.048, 0.005)),
          'ceramic', 'thick_wall_bowl')
    m.add(torus((0, 0.056, 0), 0.0612, 0.0018, seg=128, tube_seg=12),
          'teal_plastic', 'glaze_band')
    pestle = [(0.0, 0.0), (0.013, 0.0)]
    pestle += smooth_profile([(0.013, 0.0), (0.016, 0.012), (0.013, 0.026),
                              (0.0085, 0.042), (0.008, 0.085), (0.010, 0.104),
                              (0.0, 0.110)], 5)[1:]
    m.add(lathe(pestle, seg=128), 'ceramic', 'pestle_beside',
          R=Rz(math.radians(-80)), t=(0.088, 0.016, 0.018))
    models.append(m)
    # 19 托盘天平 -------------------------------------------------------
    m = Model('balance', '托盘天平', '托盘天平：木底座、钢立柱、横梁、指针刻度盘、双盘三链悬挂、调平螺脚、砝码组',
              '称量；wood + brushed_steel + cast_iron')
    m.add(box((0, 0.014, 0), (0.340, 0.028, 0.150)), 'wood', 'wooden_base')
    m.add(box((0, 0.032, 0), (0.310, 0.008, 0.126)), 'wood', 'wooden_base_step')
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add(cylinder((sx * 0.150, 0.004, sz * 0.058), (sx * 0.150, 0.014, sz * 0.058),
                           0.010, seg=96), 'cast_iron', 'leveling_feet')
            m.add(cylinder((sx * 0.150, 0.0, sz * 0.058), (sx * 0.150, 0.005, sz * 0.058),
                           0.014, seg=96), 'rubber', 'leveling_foot_pads')
    m.add(cylinder((0, 0.036, 0), (0, 0.300, 0), 0.009, 0.006, seg=96),
          'brushed_steel', 'pillar')
    m.add(cylinder((0, 0.036, 0), (0, 0.062, 0), 0.024, 0.014, seg=96),
          'cast_iron', 'pillar_socket')
    m.add(sphere((0, 0.308, 0), (0.009, 0.009, 0.009), seg=96, rings=24),
          'copper', 'pillar_top_knob')
    beam_y = 0.292
    beam_verts = [(-0.185, beam_y - 0.004, -0.004), (0.185, beam_y - 0.004, -0.004),
                  (0.185, beam_y + 0.004, -0.004), (0.030, beam_y + 0.011, -0.004),
                  (-0.030, beam_y + 0.011, -0.004), (-0.185, beam_y + 0.004, -0.004),
                  (-0.185, beam_y - 0.004, 0.004), (0.185, beam_y - 0.004, 0.004),
                  (0.185, beam_y + 0.004, 0.004), (0.030, beam_y + 0.011, 0.004),
                  (-0.030, beam_y + 0.011, 0.004), (-0.185, beam_y + 0.004, 0.004)]
    beam_faces = [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11),
                  (1, 7, 6, 0), (2, 8, 7, 1), (3, 9, 8, 2),
                  (4, 10, 9, 3), (5, 11, 10, 4), (0, 6, 11, 5)]
    m.add(polyhedron(beam_verts, beam_faces), 'brushed_steel', 'beam')
    for sx in (-1, 1):                                 # 游码刻度齿 + 平衡螺母
        for i in range(10):
            m.add(box((sx * (0.035 + i * 0.013), beam_y + 0.0065, 0.0045),
                      (0.0016, 0.006, 0.0012)), 'dark_marking', 'beam_scale_ticks')
        m.add(cylinder((sx * 0.185, beam_y, 0), (sx * 0.205, beam_y, 0), 0.008, seg=96),
              'copper', 'balance_nuts')
        m.add(cylinder((sx * 0.160, beam_y - 0.012, 0), (sx * 0.160, beam_y - 0.002, 0),
                       0.0012, 0.005, seg=96), 'brushed_steel', 'knife_edges')
    m.add(cylinder((0, beam_y - 0.105, 0.006), (0, beam_y, 0.006), 0.0016, 0.0026, seg=96),
          'copper', 'pointer')
    m.add(box((0, 0.175, 0.010), (0.052, 0.034, 0.003)), 'paper_label', 'pointer_scale_plate')
    for i in range(11):
        m.add(box((-0.020 + i * 0.004, 0.186, 0.012), (0.0012, 0.009 if i == 5 else 0.006, 0.001)),
              'dark_marking', 'pointer_scale_ticks')
    pan_prof = [(0.0, 0.0), (0.030, 0.0)]
    pan_prof += smooth_profile([(0.030, 0.0), (0.048, 0.004), (0.056, 0.012),
                                (0.057, 0.016)], 5)[1:]
    pan_prof += arc_pts(0.0558, 0.0176, 0.0022, 0, math.pi, 6)[1:]
    pan_prof += smooth_profile([(0.0536, 0.014), (0.045, 0.007), (0.028, 0.0035),
                                (0.0, 0.003)], 5)[1:]
    for sx in (-1, 1):
        pan_cx, pan_y = sx * 0.160, 0.150
        m.add(lathe(pan_prof, seg=128), 'brushed_steel', 'weighing_pans', t=(pan_cx, pan_y, 0))
        for k in range(3):                             # 三链悬挂
            a = k * 2 * math.pi / 3 + 0.5
            top = (pan_cx, beam_y - 0.012, 0)
            rim = (pan_cx + 0.054 * math.cos(a), pan_y + 0.015, 0.054 * math.sin(a))
            m.add(cylinder(top, rim, 0.0011, seg=96), 'brushed_steel', 'pan_chains')
            m.add(torus(rim, 0.004, 0.0011, axis=_norm(_sub(rim, top)), seg=96, tube_seg=10),
                  'brushed_steel', 'pan_chain_rings')
    for i, (wx, wr, wh) in enumerate(((0.105, 0.016, 0.026), (0.140, 0.013, 0.020),
                                      (0.168, 0.010, 0.015))):   # 砝码组
        m.add(cylinder((wx, 0.036, 0.042), (wx, 0.036 + wh, 0.042), wr, wr * 0.82, seg=96),
              'cast_iron', 'calibration_weights')
        m.add(sphere((wx, 0.040 + wh, 0.042), (wr * 0.42,) * 3, seg=96, rings=20),
              'cast_iron', 'calibration_weight_knobs')
    models.append(m)
    # 20 原电池 ---------------------------------------------------------
    m = Model('cell', '原电池', '铜锌原电池：玻璃槽、电解液、锌片/铜片电极、盐桥 U 形管带棉塞、导线与接线柱',
              '电化学演示；glass + zinc + copper + liquid_blue')
    m.add(lathe(glass_vessel_profile(0.058, 0.115, wall=0.0024, base_t=0.005), seg=128),
          'glass', 'glass_vessel_double_wall')
    liquid = [(0.0, 0.006), (0.053, 0.006), (0.0545, 0.020), (0.0545, 0.082), (0.0, 0.082)]
    m.add(lathe(liquid, seg=128), 'liquid_blue', 'electrolyte')
    for sx, mat_name, grp in ((-1, 'zinc', 'zinc_electrode'), (1, 'copper', 'copper_electrode')):
        m.add(box((sx * 0.034, 0.072, 0), (0.004, 0.128, 0.046)), mat_name, grp)
        m.add(box((sx * 0.034, 0.012, 0), (0.006, 0.010, 0.050)), mat_name, grp + '_foot')
        m.add(cylinder((sx * 0.034, 0.136, 0), (sx * 0.034, 0.150, 0), 0.004, seg=96),
              'brushed_steel', grp + '_terminal_post')
        m.add(cylinder((sx * 0.034, 0.144, 0), (sx * 0.034, 0.152, 0), 0.008, seg=96),
              'teal_plastic' if sx < 0 else 'mercury_red', grp + '_terminal_cap')
    bridge_pts = []                                    # 盐桥：倒 U 形管
    for i in range(41):
        a = math.pi * i / 40
        bridge_pts.append((-0.034 * math.cos(a), 0.052 + 0.105 * math.sin(a) ** 0.72,
                           -0.033))
    m.add(tube_curve(bridge_pts, 0.0062, seg=32), 'glass', 'salt_bridge_u_tube')
    m.add(tube_curve(bridge_pts[3:-3], 0.0046, seg=32), 'liquid_amber', 'salt_bridge_gel')
    for sx in (-1, 1):
        m.add(cylinder((sx * 0.034, 0.040, -0.033), (sx * 0.034, 0.058, -0.033),
                       0.0052, seg=96), 'paper_label', 'salt_bridge_cotton_plugs')
    wire_pts = []                                      # 外电路导线（悬垂弧线）
    for i in range(41):
        t = i / 40
        wire_pts.append((-0.034 + 0.068 * t, 0.152 + 0.055 * math.sin(math.pi * t)
                         - 0.018 * math.sin(2 * math.pi * t), 0.030))
    m.add(tube_curve(wire_pts, 0.0018, seg=24), 'copper', 'external_wire')
    m.add(box((0, 0.205, 0.030), (0.030, 0.020, 0.012)), 'teal_plastic', 'load_resistor')
    for sx in (-1, 1):
        m.add(cylinder((sx * 0.015, 0.205, 0.030), (sx * 0.024, 0.205, 0.030),
                       0.0016, seg=96), 'copper', 'load_leads')
    models.append(m)
    return models

# ---------------------------------------------------------------- 材质库 MTL
# 运行时材质：12 个基础材质（各有贴图）+ 6 个变体（复用贴图 + 颜色/透明度因子）
RUNTIME_MATERIALS = {
    'bench':         dict(tex='bench', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'brushed_steel': dict(tex='brushed_steel', kd=(1, 1, 1), opacity=1.0, metallic=1.0, rough_mul=1.0),
    'cast_iron':     dict(tex='cast_iron', kd=(1, 1, 1), opacity=1.0, metallic=1.0, rough_mul=1.0),
    'glass':         dict(tex='glass', kd=(1, 1, 1), opacity=0.22, metallic=0.0, rough_mul=1.0,
                          transmission=0.92, ior=1.5, thickness_m=0.002),
    'frosted_glass': dict(tex='glass', kd=(0.96, 0.98, 0.98), opacity=0.48, metallic=0.0,
                          rough_mul=6.0, transmission=0.55, ior=1.5, thickness_m=0.002),
    'amber_glass':   dict(tex='glass', kd=(0.42, 0.20, 0.045), opacity=0.38, metallic=0.0,
                          rough_mul=1.4, transmission=0.72, ior=1.5, thickness_m=0.004),
    'rubber':        dict(tex='rubber', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'ceramic':       dict(tex='ceramic', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'cork':          dict(tex='cork', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'copper':        dict(tex='copper', kd=(1, 1, 1), opacity=1.0, metallic=1.0, rough_mul=1.0),
    'zinc':          dict(tex='zinc', kd=(1, 1, 1), opacity=1.0, metallic=1.0, rough_mul=1.0),
    'teal_plastic':  dict(tex='teal_plastic', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'paper_label':   dict(tex='paper_label', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'wood':          dict(tex='wood', kd=(1, 1, 1), opacity=1.0, metallic=0.0, rough_mul=1.0),
    'liquid_blue':   dict(tex='glass', kd=(0.10, 0.34, 0.78), opacity=0.58, metallic=0.0,
                          rough_mul=1.6, transmission=0.65, ior=1.33),
    'liquid_amber':  dict(tex='glass', kd=(0.72, 0.42, 0.10), opacity=0.62, metallic=0.0,
                          rough_mul=1.6, transmission=0.60, ior=1.36),
    'dark_marking':  dict(tex='rubber', kd=(0.55, 0.55, 0.58), opacity=1.0, metallic=0.0, rough_mul=0.8),
    'mercury_red':   dict(tex='glass', kd=(0.78, 0.05, 0.045), opacity=0.92, metallic=0.0, rough_mul=2.0),
}

def write_mtl(models_dir):
    lines = ['# 化境ChemX 运行时材质库（原创程序化 PBR 贴图）',
             '# map_Pr=粗糙度 map_Pm=金属度 norm=切线空间法线(OpenGL Y+)', '']
    for name, p in RUNTIME_MATERIALS.items():
        tex = p['tex']
        lines.append(f'newmtl {name}')
        lines.append('Ka 0.050 0.050 0.050')
        lines.append('Kd %.3f %.3f %.3f' % p['kd'])
        ks = 0.9 if p['metallic'] else 0.35
        lines.append(f'Ks {ks:.3f} {ks:.3f} {ks:.3f}')
        lines.append(f'Ns {220 if p["opacity"] < 1 else 90}')
        lines.append(f'd {p["opacity"]:.2f}')
        lines.append('illum 2')
        lines.append(f'map_Kd ../textures/{tex}_albedo.png')
        lines.append(f'norm ../textures/{tex}_normal.png')
        lines.append(f'map_Pr ../textures/{tex}_roughness.png')
        if tex in METALS:
            lines.append(f'map_Pm ../textures/{tex}_metalness.png')
        lines.append('')
    path = os.path.join(models_dir, 'materials.mtl')
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write('\n'.join(lines))
    return path

def write_obj(model, models_dir):
    path = os.path.join(models_dir, model.name + '.obj')
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write(f'# 化境ChemX 原创程序化模型：{model.cn} ({model.name})\n')
        fh.write(f'# {model.desc}\n# 单位：米，Y 轴向上，原点在底座中心\n')
        fh.write('mtllib materials.mtl\n')
        fh.write(f'o {model.name}\n')
        for x, y, z in model.v:
            fh.write(f'v {x:.6f} {y:.6f} {z:.6f}\n')
        for u, v in model.vt:
            fh.write(f'vt {u:.5f} {v:.5f}\n')
        for x, y, z in model.vn:
            fh.write(f'vn {x:.5f} {y:.5f} {z:.5f}\n')
        cur = None
        for a, b, c, mat, grp in model.f:
            if (grp, mat) != cur:
                fh.write(f'g {grp}\nusemtl {mat}\n')
                cur = (grp, mat)
            fh.write(f'f {a+1}/{a+1}/{a+1} {b+1}/{b+1}/{b+1} {c+1}/{c+1}/{c+1}\n')
    return path

# ---------------------------------------------------------------- 验证
def verify_obj(path):
    nv = nvt = nvn = nf = 0
    verts, faces, groups, mats = [], [], set(), set()
    bad_index = degenerate = 0
    with open(path, encoding='utf-8') as fh:
        for line in fh:
            if line.startswith('v '):
                nv += 1; verts.append(tuple(float(x) for x in line.split()[1:4]))
            elif line.startswith('vt '):
                nvt += 1
            elif line.startswith('vn '):
                nvn += 1
            elif line.startswith('g '):
                groups.add(line.split()[1])
            elif line.startswith('usemtl '):
                mats.add(line.split()[1])
            elif line.startswith('f '):
                nf += 1
                idx = []
                for tok in line.split()[1:4]:
                    parts = tok.split('/')
                    if len(parts) != 3 or not all(parts):
                        bad_index += 1
                    idx.append(int(parts[0]) - 1)
                if len(set(idx)) < 3:
                    degenerate += 1
                faces.append(idx)
    for idx in faces:
        if any(i < 0 or i >= nv for i in idx):
            bad_index += 1
    zero_area = 0; volume6 = 0.0
    for a, b, c in faces:
        pa, pb, pc = verts[a], verts[b], verts[c]
        cr = _cross(_sub(pb, pa), _sub(pc, pa))
        if _dot(cr, cr) < 1e-24:
            zero_area += 1
        volume6 += _dot(pa, _cross(pb, pc))
    xs, ys, zs = zip(*verts)
    return {'vertices': nv, 'uvs': nvt, 'normals': nvn, 'faces': nf,
            'groups': sorted(groups), 'materials': sorted(mats),
            'bad_face_refs': bad_index, 'degenerate_faces': degenerate,
            'zero_area_faces': zero_area,
            'signed_volume_m3': round(volume6 / 6.0, 8),
            'bbox_min_m': [round(min(xs), 5), round(min(ys), 5), round(min(zs), 5)],
            'bbox_max_m': [round(max(xs), 5), round(max(ys), 5), round(max(zs), 5)],
            'bbox_size_m': [round(max(xs) - min(xs), 5), round(max(ys) - min(ys), 5),
                            round(max(zs) - min(zs), 5)]}

def verify_textures(tex_entries, out_dir):
    checks = []
    for e in tex_entries:
        for kind, f in e['maps'].items():
            with Image.open(os.path.join(out_dir, f['file'])) as im:
                arr = np.asarray(im, np.float32) / 255.0
                ok_size = im.size == (S, S)
                ok_mode = im.mode == ('RGB' if kind in ('albedo', 'normal') else 'L')
                extra = {}
                if kind == 'normal':
                    extra['mean_rgb'] = [round(float(arr[:, :, i].mean()), 3) for i in range(3)]
                    extra['blue_mean_ok'] = bool(arr[:, :, 2].mean() > 0.72)
                checks.append({'file': f['file'], 'size': list(im.size), 'mode': im.mode,
                               'std': round(float(arr.std()), 4),
                               'ok': bool(ok_size and ok_mode and arr.std() > 0.004), **extra})
    return checks

# ---------------------------------------------------------------- 预览拼图
MAT_COLORS = {
    'bench': (52, 55, 62), 'brushed_steel': (168, 174, 182), 'cast_iron': (74, 76, 80),
    'glass': (178, 222, 232), 'frosted_glass': (214, 230, 232), 'amber_glass': (150, 88, 34),
    'rubber': (40, 40, 44), 'ceramic': (238, 238, 232), 'cork': (176, 138, 92),
    'copper': (196, 110, 62), 'zinc': (150, 160, 172), 'teal_plastic': (18, 128, 138),
    'paper_label': (238, 232, 214), 'wood': (150, 104, 64), 'liquid_blue': (52, 120, 210),
    'liquid_amber': (206, 140, 48), 'dark_marking': (30, 32, 38), 'mercury_red': (206, 42, 38),
}

def _font(size, bold=False):
    name = 'DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf'
    try:
        return ImageFont.truetype(f'/usr/share/fonts/truetype/dejavu/{name}', size)
    except OSError:
        return ImageFont.load_default()

def render_model_thumb(model, w, h):
    img = Image.new('RGB', (w, h), (30, 34, 42))
    dr = ImageDraw.Draw(img)
    ang = math.radians(-28); ca, sa = math.cos(ang), math.sin(ang)
    proj = [(x * ca + z * sa, y, -x * sa + z * ca) for x, y, z in model.v]
    xs = [p[0] for p in proj]; ys = [p[1] for p in proj]
    scale = min((w - 24) / max(max(xs) - min(xs), 1e-6),
                (h - 24) / max(max(ys) - min(ys), 1e-6))
    ox = w / 2 - (min(xs) + max(xs)) / 2 * scale
    oy = h / 2 + (min(ys) + max(ys)) / 2 * scale
    light = _norm((-0.45, 0.75, 0.65))
    draw_list = []
    for k in range(len(model.f)):
        a, b, c, mat, grp = model.f[k]
        depth = (proj[a][2] + proj[b][2] + proj[c][2]) / 3
        n = tuple((model.vn[a][i] + model.vn[b][i] + model.vn[c][i]) / 3 for i in range(3))
        n_rot = (n[0] * ca + n[2] * sa, n[1], -n[0] * sa + n[2] * ca)
        if n_rot[2] < -0.02:                          # 背面剔除
            continue
        shade_f = 0.38 + 0.72 * max(0.0, _dot(_norm(n_rot), light))
        base = MAT_COLORS.get(mat, (180, 180, 180))
        col = tuple(min(255, int(v * shade_f)) for v in base)
        pts = [(proj[i][0] * scale + ox, oy - proj[i][1] * scale) for i in (a, b, c)]
        draw_list.append((depth, pts, col))
    for depth, pts, col in sorted(draw_list, key=lambda d: d[0]):
        dr.polygon(pts, fill=col)
    return img

def build_contact_sheet(out_dir, tex_entries, models):
    W, H = 2560, 2060
    sheet = Image.new('RGB', (W, H), (22, 26, 33))
    dr = ImageDraw.Draw(sheet)
    dr.text((30, 18), 'ChemX True-3D Assets — PBR textures / IBL / instruments',
            font=_font(30, True), fill=(238, 242, 246))
    # 左：贴图集（每行一材质：albedo / normal / roughness）
    thumb, label_w, x0, y0 = 148, 168, 30, 86
    for j, kind in enumerate(('albedo', 'normal', 'roughness')):
        dr.text((x0 + label_w + j * (thumb + 8) + 6, y0 - 26), kind,
                font=_font(19, True), fill=(170, 205, 220))
    for i, e in enumerate(tex_entries):
        y = y0 + i * (thumb + 8)
        dr.text((x0, y + 58), e['name'], font=_font(19, True), fill=(232, 238, 242))
        metal = ' +metalness' if 'metalness' in e['maps'] else ''
        dr.text((x0, y + 86), f"2048px{metal}", font=_font(15), fill=(150, 162, 174))
        for j, kind in enumerate(('albedo', 'normal', 'roughness')):
            with Image.open(os.path.join(out_dir, e['maps'][kind]['file'])) as im:
                sheet.paste(im.convert('RGB').resize((thumb, thumb), Image.LANCZOS),
                            (x0 + label_w + j * (thumb + 8), y))
    # 右上：环境图
    rx = x0 + label_w + 3 * (thumb + 8) + 36
    dr.text((rx, y0 - 26), 'environment_lab.png  2048x1024 equirect IBL',
            font=_font(19, True), fill=(170, 205, 220))
    with Image.open(os.path.join(out_dir, 'environment_lab.png')) as im:
        sheet.paste(im.resize((880, 440), Image.LANCZOS), (rx, y0))
    dr.text((rx + 896, y0 + 8), '12 PBR materials\n40 maps @2048\n\n20 instruments\nOBJ + UV + normals\n\nglass: double wall\n+ rim / ground joint\ngraduations: ring\n+ arc tick geometry',
            font=_font(21), fill=(205, 216, 226), spacing=7)
    # 右下：模型网格 5x4
    gy = y0 + 462
    cell_w, cell_h = 356, 368
    for i, model in enumerate(models):
        cx = rx + (i % 5) * (cell_w + 6)
        cy = gy + (i // 5) * (cell_h + 6)
        sheet.paste(render_model_thumb(model, cell_w, cell_h - 34), (cx, cy))
        dr.text((cx + 8, cy + cell_h - 30), f"{model.name}  {len(model.v)}v/{len(model.f)}f",
                font=_font(17, True), fill=(232, 238, 242))
    path = os.path.join(out_dir, 'contact-sheet.png')
    sheet.save(path, compress_level=5)
    print(f'  contact-sheet.png: {os.path.getsize(path)/1e6:.2f} MB', flush=True)
    return {'file': 'contact-sheet.png', 'bytes': os.path.getsize(path),
            'width': W, 'height': H, 'usage': '预览拼图（贴图/环境/模型），非运行时资产'}

# ---------------------------------------------------------------- README
def write_readme(out_dir, manifest):
    t = manifest['totals']
    lines = [
        '# 化境ChemX 真 3D 资产库', '',
        '原创程序化生成的 PBR 贴图、实验室 IBL 环境图与精细仪器 OBJ 模型库，',
        '由 `generate_assets.py` 以固定种子生成，可完全复现（numpy + Pillow）。', '',
        f"- 贴图：{t['texture_maps']} 张 2048×2048（{t['materials']} 种材质）",
        f"- 模型：{t['models']} 件 OBJ，共 {t['model_vertices']:,} 顶点 / {t['model_faces']:,} 面",
        f"- 环境图：environment_lab.png 2048×1024 等距柱状（IBL）",
        f"- 全部文件总字节：{t['total_bytes_all_files']:,}（约 {t['total_bytes_all_files']/1e6:.1f} MB）",
        '', '## 目录', '',
        '```',
        'textures/            <name>_albedo/_normal/_roughness[/_metalness].png',
        'models/              20 件 .obj + materials.mtl（贴图路径 ../textures/…）',
        'environment_lab.png  实验室环境图（IBL / 反射探针）',
        'contact-sheet.png    预览拼图',
        'manifest.json        机器可读清单：计数、字节、校验、运行时引用映射',
        'generate_assets.py   生成器（python3 generate_assets.py 重新生成全部）',
        '```', '',
        '## 贴图约定', '',
        '- albedo / normal 为 RGB，roughness / metalness 为单通道灰度（L）。',
        '- 法线为切线空间 OpenGL Y+，由高度场中心差分求导生成，非纯色占位。',
        '- 金属（拉丝钢/铸铁/铜/锌）另带 metalness 图，氧化/锈蚀区金属度降低。',
        '- 拉丝与木纹方向沿纹理 V 轴：映射到回转体/杆件时沿其轴向。',
        '- paper_label 为整面版式（边框+横线），UV 按 0..1 整面使用。',
        '- glass 的 albedo 近白，靠运行时 transmission/opacity 呈现玻璃质感；',
        '  粗糙度图含指纹脊纹与微划痕，法线含对应凹凸。', '',
        '## 材质表', '',
        '| 材质 | 中文 | 贴图 | 用途 |', '|---|---|---|---|',
    ]
    for e in manifest['textures']:
        maps = '/'.join(e['maps'].keys())
        lines.append(f"| {e['name']} | {e['cn_name']} | {maps} | {e['usage']} |")
    lines += ['', '运行时另有 6 个变体材质（复用贴图 + 因子，见 materials.mtl 与',
              'manifest.json 的 runtime_materials）：frosted_glass（磨口）、amber_glass（棕色瓶）、',
              'liquid_blue / liquid_amber（液体）、dark_marking（刻度）、mercury_red（红液）。', '',
              '## 模型表', '',
              '| 模型 | 中文 | 顶点 | 面 | 尺寸 m (x×y×z) | 说明 |',
              '|---|---|---:|---:|---|---|']
    for m in manifest['models']:
        size = '×'.join(f"{v:.3f}" for v in m['bbox_size_m'])
        lines.append(f"| {m['name']} | {m['cn_name']} | {m['vertices']:,} | {m['faces']:,} "
                     f"| {size} | {m['description']} |")
    lines += ['', '## 模型约定', '',
              '- 单位米，Y 轴向上，原点在底座中心（滴管液滴、铁架台台面板略低于原点）。',
              '- 回转体分段 96–128；玻璃器皿为双壁剖面（壁厚 + 卷边/磨口），非单面壳。',
              '- 刻度为真实几何：滴定管 51 道刻度环 + 长刻度弧带，其余器皿为弧形刻度齿。',
              '- 每个部件为独立分组（g），材质以 usemtl 引用 materials.mtl；',
              '  铁架台的 bench_top_slab 分组可按场景需要隐藏。',
              '- UV 为每部件 0..1（标签弧面整面映射）；如需统一纹理密度可在运行时调 repeat。',
              '', '## 运行时接入提示', '',
              '1. 加载 models/*.obj + materials.mtl，贴图按 ../textures/ 相对路径解析；',
              '   若引擎不支持 MTL 的 map_Pr/map_Pm/norm 扩展，按 manifest.json 的',
              '   runtime_materials 映射手动绑定 albedo/normal/roughness/metalness。',
              '2. environment_lab.png 作为等距柱状 IBL 环境（场景环境光/反射）。',
              '3. glass/frosted_glass/amber_glass/liquid_* 建议用 transmission + IOR +',
              '   thickness（参数在 manifest），无透射管线时退回 opacity 混合。',
              '4. 所有运行时资产均被引用：12 种贴图经 materials.mtl 绑定到模型材质',
              '   （bench 经铁架台台面板分组），环境图经 manifest 的 ibl 槽位引用；',
              '   contact-sheet / README / manifest 为预览与文档，不进运行时包。', '']
    path = os.path.join(out_dir, 'README.md')
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write('\n'.join(lines))
    return path

# ---------------------------------------------------------------- 主流程
def sha256_of(path):
    h = hashlib.sha256()
    with open(path, 'rb') as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()

def main():
    ap = argparse.ArgumentParser(description='生成化境ChemX 真 3D 资产')
    ap.add_argument('--out', default=ROOT, help='输出目录（默认脚本所在目录）')
    args = ap.parse_args()
    out_dir = os.path.abspath(args.out)
    os.makedirs(os.path.join(out_dir, 'textures'), exist_ok=True)
    os.makedirs(os.path.join(out_dir, 'models'), exist_ok=True)
    if os.path.abspath(__file__) != os.path.join(out_dir, 'generate_assets.py'):
        import shutil; shutil.copyfile(__file__, os.path.join(out_dir, 'generate_assets.py'))
    import shutil as _sh; _sh.rmtree(os.path.join(out_dir, '__pycache__'), ignore_errors=True)
    t_start = time.time()
    print('[1/5] PBR 贴图集 2048x2048 ...', flush=True)
    tex_entries = build_textures(out_dir)
    print('[2/5] 环境图 IBL ...', flush=True)
    env_entry = build_environment(out_dir)
    print('[3/5] 仪器模型 OBJ ...', flush=True)
    models = build_models()
    models_dir = os.path.join(out_dir, 'models')
    write_mtl(models_dir)
    model_entries = []
    for model in models:
        path = write_obj(model, models_dir)
        v = verify_obj(path)
        entry = {'name': model.name, 'cn_name': model.cn, 'file': f'models/{model.name}.obj',
                 'bytes': os.path.getsize(path), 'description': model.desc,
                 'usage': model.usage, 'parts': model.parts, **v}
        model_entries.append(entry)
        print(f"  model {model.name}: {v['vertices']}v {v['faces']}f "
              f"{entry['bytes']/1e6:.2f} MB parts={len(model.parts)}", flush=True)
        assert v['bad_face_refs'] == 0 and v['degenerate_faces'] == 0, model.name
        assert v['vertices'] == v['uvs'] == v['normals'], model.name
    print('[4/5] 预览拼图 + 验证 ...', flush=True)
    sheet_entry = build_contact_sheet(out_dir, tex_entries, models)
    tex_checks = verify_textures(tex_entries, out_dir)
    assert all(c['ok'] for c in tex_checks), [c for c in tex_checks if not c['ok']]
    with Image.open(os.path.join(out_dir, 'environment_lab.png')) as im:
        env_arr = np.asarray(im, np.float32) / 255.0
    seam_diff = float(np.abs(env_arr[:, 0] - env_arr[:, -1]).mean())
    used_materials = sorted({mat for e in model_entries for mat in e['materials']})
    used_textures = sorted({RUNTIME_MATERIALS[m]['tex'] for m in used_materials})
    all_textures = sorted(e['name'] for e in tex_entries)
    manifest = {
        'name': 'chem-true3d-assets', 'title': '化境ChemX 真 3D 资产库',
        'generator': 'generate_assets.py', 'seed': SEED,
        'conventions': {
            'texture_size_px': S, 'normal_space': 'tangent-space OpenGL Y+ (from heightfield)',
            'roughness_metalness_channels': 'single-channel grayscale (L)',
            'model_units': 'meters', 'model_up_axis': 'Y',
            'lathe_segments': '96-128', 'glassware': 'double-wall profile with wall thickness + rolled/ground rim',
        },
        'textures': tex_entries,
        'environment': env_entry,
        'ibl': {'slot': 'scene_environment', 'file': 'environment_lab.png',
                'projection': 'equirectangular', 'width': 2048, 'height': 1024},
        'runtime_materials': {
            name: {'texture_set': p['tex'],
                   'maps': {k: f"textures/{p['tex']}_{k}.png" for k in
                            (['albedo', 'normal', 'roughness'] +
                             (['metalness'] if p['tex'] in METALS else []))},
                   'base_color_factor': list(p['kd']), 'opacity': p['opacity'],
                   'metallic_factor': p['metallic'], 'roughness_multiplier': p['rough_mul'],
                   **({'transmission': p['transmission'], 'ior': p['ior']} if 'transmission' in p else {}),
                   **({'thickness_m': p['thickness_m']} if 'thickness_m' in p else {})}
            for name, p in RUNTIME_MATERIALS.items()},
        'models': model_entries,
        'preview': sheet_entry,
        'verification': {
            'texture_checks': tex_checks,
            'texture_maps_checked': len(tex_checks),
            'all_textures_ok': all(c['ok'] for c in tex_checks),
            'environment_seam_mean_abs_diff': round(seam_diff, 5),
            'models_checked': len(model_entries),
            'all_models_parse_ok': all(e['bad_face_refs'] == 0 and e['degenerate_faces'] == 0
                                       and e['vertices'] == e['uvs'] == e['normals']
                                       for e in model_entries),
            'materials_used_by_models': used_materials,
            'texture_sets_referenced_by_models': used_textures,
            'texture_sets_unreferenced': [t for t in all_textures if t not in used_textures],
        },
    }
    manifest['totals'] = {
        'materials': len(tex_entries),
        'texture_maps': sum(len(e['maps']) for e in tex_entries),
        'texture_bytes': sum(f['bytes'] for e in tex_entries for f in e['maps'].values()),
        'models': len(model_entries),
        'model_vertices': sum(e['vertices'] for e in model_entries),
        'model_faces': sum(e['faces'] for e in model_entries),
        'model_bytes': sum(e['bytes'] for e in model_entries),
        'environment_bytes': env_entry['bytes'],
        'preview_bytes': sheet_entry['bytes'],
    }
    # README 先行（内含总数），随后文件清单 + manifest 自身字节迭代收敛
    manifest['totals']['total_bytes_all_files'] = 0
    write_readme(out_dir, manifest)
    for _ in range(4):
        files = []
        for base, dirs, names in os.walk(out_dir):
            dirs[:] = [d for d in dirs if d != '__pycache__']
            for fn in sorted(names):
                rel = os.path.relpath(os.path.join(base, fn), out_dir)
                if rel == 'manifest.json':
                    continue
                p = os.path.join(base, fn)
                files.append({'file': rel, 'bytes': os.path.getsize(p), 'sha256': sha256_of(p)})
        files.sort(key=lambda f: f['file'])
        manifest['files'] = files
        manifest['totals']['file_count_excluding_manifest'] = len(files)
        manifest_path = os.path.join(out_dir, 'manifest.json')
        with open(manifest_path, 'w', encoding='utf-8') as fh:
            json.dump(manifest, fh, ensure_ascii=False, indent=2)
        total = sum(f['bytes'] for f in files) + os.path.getsize(manifest_path)
        if manifest['totals']['total_bytes_all_files'] == total:
            break
        manifest['totals']['total_bytes_all_files'] = total
        write_readme(out_dir, manifest)
    print('[5/5] manifest.json + README.md 完成', flush=True)
    print(json.dumps(manifest['totals'], ensure_ascii=False, indent=2))
    print(f"总耗时 {time.time()-t_start:.1f}s，输出目录 {out_dir}")

if __name__ == '__main__':
    main()
