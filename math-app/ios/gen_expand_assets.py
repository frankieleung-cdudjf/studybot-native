#!/usr/bin/env python3
"""线F 高频考点专属模型资产生成器（原创程序生成，固定种子可复现）。

48 件专属 OBJ（每件独立几何：曲线管线/曲面/玻璃实体/棱边/标记球/
坐标架/底座，group 分部件）+ 32 套 PBR 四图（4096，albedo 亮度
封顶 235 防白曝光，图版类无文字故无镜像乱码风险）。
全部资产经 MathHD.modelNames/materialNames 注册并在高频模型详情页
与高清展厅真加载；expand_audit.py 校验未引用资产为 0。
用法：python3 gen_expand_assets.py [--textures-only|--models-only]
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(ROOT, "MathLab", "Resources", "MathXAssets")
MODELS_DIR = os.path.join(ASSETS, "Models")
TEX_DIR = os.path.join(ASSETS, "Textures")

# 24 套新 PBR 材质：(名, 主色 RGB, 辅色 RGB, 图案, 金属度, 粗糙度)
MATERIALS = [
    ("fx_glass_cyan", (64, 170, 205), (150, 225, 240), "waves", 0.0, 0.12),
    ("fx_glass_violet", (120, 90, 205), (195, 170, 245), "waves", 0.0, 0.12),
    ("fx_metal_copper", (175, 105, 62), (225, 165, 110), "brushed", 0.95, 0.32),
    ("fx_metal_titanium", (140, 150, 165), (205, 215, 228), "brushed", 0.95, 0.28),
    ("fx_enamel_indigo", (52, 62, 165), (105, 120, 225), "speckle", 0.1, 0.22),
    ("fx_enamel_teal", (28, 140, 140), (95, 205, 195), "speckle", 0.1, 0.22),
    ("fx_enamel_amber", (205, 140, 38), (245, 195, 95), "speckle", 0.1, 0.25),
    ("fx_enamel_rose", (200, 85, 115), (245, 160, 180), "speckle", 0.1, 0.25),
    ("fx_marble_blue", (70, 105, 175), (200, 220, 240), "marble", 0.05, 0.3),
    ("fx_marble_violet", (105, 80, 165), (215, 200, 240), "marble", 0.05, 0.3),
    ("fx_carbon_weave", (32, 36, 48), (78, 88, 110), "weave", 0.4, 0.45),
    ("fx_brushed_gold", (190, 150, 62), (240, 210, 130), "brushed", 0.98, 0.26),
    ("fx_chalk_grid", (42, 72, 66), (120, 165, 150), "grid", 0.0, 0.8),
    ("fx_graph_glow", (30, 48, 95), (95, 165, 225), "grid", 0.0, 0.5),
    ("fx_pearl_mint", (150, 215, 190), (225, 245, 235), "waves", 0.2, 0.2),
    ("fx_obsidian_blue", (22, 30, 58), (70, 95, 160), "marble", 0.3, 0.18),
    ("fx_wood_maple", (185, 140, 92), (230, 195, 150), "wood", 0.0, 0.62),
    ("fx_leather_navy", (38, 52, 92), (85, 105, 150), "speckle", 0.0, 0.72),
    ("fx_ceramic_sky", (130, 185, 225), (215, 238, 250), "waves", 0.0, 0.16),
    ("fx_rubber_slate", (52, 60, 72), (105, 118, 135), "speckle", 0.0, 0.9),
    ("fx_hologram_grid", (40, 90, 150), (140, 225, 245), "grid", 0.6, 0.15),
    ("fx_sandstone", (195, 165, 120), (235, 215, 180), "speckle", 0.0, 0.85),
    ("fx_ice_crystal", (165, 215, 240), (235, 250, 255), "marble", 0.1, 0.1),
    ("fx_velvet_indigo", (58, 48, 115), (120, 105, 185), "waves", 0.0, 0.95),
    ("fx_marble_mint", (80, 170, 150), (210, 240, 225), "marble", 0.05, 0.3),
    ("fx_marble_rose", (180, 110, 130), (245, 215, 225), "marble", 0.05, 0.3),
    ("fx_ice_violet", (150, 140, 220), (230, 225, 250), "marble", 0.1, 0.12),
    ("fx_carbon_blue", (28, 42, 78), (80, 110, 170), "weave", 0.4, 0.42),
    ("fx_wood_oak", (165, 120, 75), (220, 185, 140), "wood", 0.0, 0.6),
    ("fx_glass_amber", (215, 160, 70), (250, 220, 160), "waves", 0.0, 0.14),
    ("fx_enamel_mint", (70, 190, 160), (170, 240, 215), "speckle", 0.1, 0.24),
    ("fx_metal_bronze", (150, 105, 60), (210, 170, 115), "brushed", 0.95, 0.34),
]
MAT_NAMES = [m[0] for m in MATERIALS]

# 48 件专属模型：(资产名, 形状, 主材质下标, 辅材质下标, 种子)
MODELS = [
    ("fx_ellipse_moving_rig", "ellipse", 0, 3, 11),
    ("fx_hyperbola_moving_rig", "hyperbola", 1, 2, 12),
    ("fx_parabola_moving_rig", "parabola", 4, 11, 13),
    ("fx_chord_length_rig", "ellipse_chord", 5, 11, 14),
    ("fx_half_chord_rig", "circle_chord", 18, 2, 15),
    ("fx_midchord_pointdiff_rig", "ellipse_chord", 6, 3, 16),
    ("fx_focal_chord_rig", "parabola_chord", 7, 11, 17),
    ("fx_eccentricity_rig", "ellipse", 8, 11, 18),
    ("fx_line_conic_rig", "hyperbola_chord", 9, 3, 19),
    ("fx_fixed_point_rig", "parabola_chord", 20, 2, 20),
    ("fx_fixed_value_rig", "ellipse_chord", 21, 11, 21),
    ("fx_conic_tangent_rig", "ellipse_tangent", 22, 2, 22),
    ("fx_locus_moving_rig", "ellipse", 23, 11, 23),
    ("fx_conic_area_rig", "ellipse_chord", 14, 3, 24),
    ("fx_hidden_zero_rig", "surface_deriv", 4, 11, 31),
    ("fx_tangent_scale_rig", "surface_exp", 5, 2, 32),
    ("fx_construct_function_rig", "surface_deriv", 6, 3, 33),
    ("fx_extremum_shift_rig", "surface_deriv", 7, 11, 34),
    ("fx_deriv_zero_count_rig", "surface_cubic", 8, 2, 35),
    ("fx_common_tangent_rig", "surface_cubic", 9, 11, 36),
    ("fx_param_monotone_rig", "surface_cubic", 20, 3, 37),
    ("fx_prove_ineq_rig", "surface_exp", 22, 11, 38),
    ("fx_transform_rig", "surface_sine", 0, 11, 41),
    ("fx_zero_count_rig", "surface_cubic", 1, 2, 42),
    ("fx_always_exists_rig", "surface_deriv", 18, 11, 43),
    ("fx_parity_symmetry_rig", "surface_sine", 14, 3, 44),
    ("fx_piecewise_zero_rig", "surface_abs", 21, 11, 45),
    ("fx_hook_extremum_rig", "surface_hook", 23, 2, 46),
    ("fx_circ_corner_rig", "tet_sphere", 0, 11, 51),
    ("fx_circ_prism_rig", "prism_sphere", 5, 3, 52),
    ("fx_circ_pyramid_rig", "pyramid_sphere", 6, 11, 53),
    ("fx_circ_cone_rig", "cone_sphere", 7, 2, 54),
    ("fx_insc_cone_rig", "cone_sphere", 18, 11, 55),
    ("fx_insc_pyramid_rig", "pyramid_sphere", 14, 3, 56),
    ("fx_tet_corner_rig", "tet_solid", 8, 2, 57),
    ("fx_tet_opposite_rig", "tet_solid", 9, 11, 58),
    ("fx_line_plane_angle_rig", "prism_angle", 20, 3, 59),
    ("fx_dihedral_rig", "prism_angle", 22, 11, 60),
    ("fx_point_plane_dist_rig", "prism_angle", 23, 2, 61),
    ("fx_skew_dist_rig", "prism_angle", 21, 11, 62),
    ("fx_sine_five_points_rig", "unit_circle", 0, 11, 71),
    ("fx_triangle_solve_rig", "triangle", 5, 2, 72),
    ("fx_seq_arith_rig", "bars_arith", 6, 11, 73),
    ("fx_seq_geo_rig", "bars_geo", 7, 3, 74),
    ("fx_vec_projection_rig", "vectors", 8, 11, 75),
    ("fx_vec_equal_sum_rig", "vectors", 9, 2, 76),
    ("fx_prob_binomial_rig", "bars_binom", 20, 11, 77),
    ("fx_prob_normal_rig", "bell", 22, 3, 78),
]
assert len(MODELS) == 48 and len(MATERIALS) == 32


# ---------------------------------------------------------------- textures

def fbm(rng, size, octaves=(8, 16, 32, 64)):
    out = np.zeros((size, size), np.float32)
    amp = 1.0
    for octv in octaves:
        small = rng.normal(0, 1, (octv, octv)).astype(np.float32)
        img = Image.fromarray(
            ((small - small.min()) / (small.ptp() + 1e-6) * 255
             ).astype(np.uint8)).resize((size, size), Image.BICUBIC)
        out += amp * (np.asarray(img, np.float32) / 127.5 - 1)
        amp *= 0.55
    return out

def height_field(pattern, rng, size=1024):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    u, v = x / size, y / size
    if pattern == "waves":
        h = np.sin((u * 9 + np.sin(v * 6.28) * 0.8) * 6.28) * 0.5 \
            + np.sin((v * 13 + u * 3) * 6.28) * 0.3
    elif pattern == "brushed":
        rows = rng.normal(0, 1, (256, 1)).astype(np.float32)
        streak = np.asarray(Image.fromarray(
            ((rows - rows.min()) / (rows.ptp() + 1e-6) * 255
             ).astype(np.uint8)).resize((size, size), Image.BICUBIC),
            np.float32) / 127.5 - 1
        h = streak * 0.8 + fbm(rng, size, (8, 16, 32)) * 0.35
    elif pattern == "marble":
        turb = np.zeros((size, size), np.float32)
        for octv, amp in [(4, 1.0), (8, 0.5), (16, 0.25), (32, 0.12)]:
            small = rng.normal(0, 1, (octv, octv)).astype(np.float32)
            turb += amp * np.asarray(Image.fromarray(
                ((small - small.min()) / (small.ptp() + 1e-6) * 255
                 ).astype(np.uint8)).resize((size, size), Image.BICUBIC),
                np.float32) / 127.5 - amp
        h = np.sin((u * 5 + v * 2 + turb * 1.6) * 6.28)
    elif pattern == "grid":
        gx = np.abs(((u * 16) % 1) - 0.5)
        gy = np.abs(((v * 16) % 1) - 0.5)
        h = np.where(np.minimum(gx, gy) < 0.045, 1.0, -0.4).astype(np.float32)
        h = np.asarray(Image.fromarray(
            ((h + 0.4) / 1.4 * 255).astype(np.uint8)
        ).filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 127.5 - 1
    elif pattern == "weave":
        h = np.sin(u * 6.28 * 32) * np.sin(v * 6.28 * 32)
    elif pattern == "wood":
        warp = fbm(rng, size, (4, 8, 16)) * 0.35
        h = np.sin((v * 18 + warp + np.sin(u * 6.28) * 0.4) * 6.28)
    else:  # speckle: 低频橘皮（fbm，非逐像素噪声）
        h = fbm(rng, size) + np.sin((u * 4 + v * 3) * 6.28) * 0.25
    return h.astype(np.float32)


def gen_textures():
    os.makedirs(TEX_DIR, exist_ok=True)
    total = 0
    for idx, (name, base, accent, pattern, metal, rough) in enumerate(MATERIALS):
        rng = np.random.default_rng(20261218 + idx * 97)
        h = height_field(pattern, rng)
        t = np.clip((h - h.min()) / (h.ptp() + 1e-6), 0, 1)[..., None]
        base_a = np.array(base, np.float32)
        acc_a = np.array(accent, np.float32)
        albedo = base_a * (1 - t) + acc_a * t
        alb_img = Image.fromarray(
            np.clip(albedo, 0, 235).astype(np.uint8)).resize(
                (4096, 4096), Image.BICUBIC)
        alb = np.clip(np.asarray(alb_img, np.float32), 0, 235)
        alb = np.round(alb / 8) * 8  # 色阶量化控制体积（同既有资产做法）
        assert alb.max() <= 235
        Image.fromarray(alb.astype(np.uint8)).save(
            os.path.join(TEX_DIR, name + "_albedo.png"),
            compress_level=6)
        # 法线：由高度梯度求（切线空间，绿通道向上，与既有资产一致）
        gy, gx = np.gradient(h)
        n = np.dstack([-gx * 2.2, gy * 2.2, np.ones_like(h)])
        n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
        n_img = Image.fromarray(
            ((n * 0.5 + 0.5) * 255).astype(np.uint8)).resize(
                (4096, 4096), Image.BICUBIC)
        n_q = (np.round(np.asarray(n_img, np.float32) / 12) * 12).astype(np.uint8)
        Image.fromarray(n_q).save(
            os.path.join(TEX_DIR, name + "_normal.png"),
            compress_level=6)
        for suffix, center, spread in (("roughness", rough, 0.35),
                                       ("metalness", metal, 0.12)):
            arr = np.clip((center + (t[..., 0] - 0.5) * spread) * 255,
                          0, 255)
            img = Image.fromarray(arr.astype(np.uint8)).resize(
                (4096, 4096), Image.BICUBIC).convert("RGB")
            q = (np.round(np.asarray(img, np.float32) / 12) * 12).astype(np.uint8)
            Image.fromarray(q).save(
                os.path.join(TEX_DIR, f"{name}_{suffix}.png"),
                compress_level=6)
        size = sum(os.path.getsize(os.path.join(TEX_DIR, f"{name}_{s}.png"))
                   for s in ("albedo", "normal", "roughness", "metalness"))
        total += size
        print(f"texture {name}: {size} bytes")
    print(f"textures total: {total} bytes, {len(MATERIALS)} sets")


# ---------------------------------------------------------------- mesh kit
class Part:
    def __init__(self):
        self.v, self.n, self.uv, self.f = [], [], [], []

    def add_quad(self, pts, uvs):
        a, b, c = (np.array(p, float) for p in pts[:3])
        fn = np.cross(b - a, c - a)
        ln = np.linalg.norm(fn)
        fn = fn / ln if ln > 1e-12 else np.array([0.0, 1.0, 0.0])
        base = len(self.v)
        for p, t in zip(pts, uvs):
            self.v.append(tuple(p))
            self.n.append(tuple(fn))
            self.uv.append(t)
        for tri in [(0, 1, 2), (0, 2, 3)]:
            self.f.append(tuple(base + i for i in tri))


def tube(part, points, radius, seg=18, closed=False):
    pts = [np.array(p, float) for p in points]
    if closed:
        pts = pts + [pts[0]]
    rings = []
    for i, p in enumerate(pts):
        if i == 0:
            tang = pts[1] - pts[0]
        elif i == len(pts) - 1:
            tang = pts[-1] - pts[-2]
        else:
            tang = pts[i + 1] - pts[i - 1]
        tang = tang / (np.linalg.norm(tang) + 1e-12)
        ref = np.array([0.0, 0.0, 1.0])
        if abs(np.dot(tang, ref)) > 0.9:
            ref = np.array([0.0, 1.0, 0.0])
        side = np.cross(tang, ref)
        side /= np.linalg.norm(side) + 1e-12
        up = np.cross(side, tang)
        ring = []
        for j in range(seg):
            ang = 2 * math.pi * j / seg
            direction = math.cos(ang) * side + math.sin(ang) * up
            ring.append((p + radius * direction, direction))
        rings.append(ring)
    base = len(part.v)
    for i, ring in enumerate(rings):
        for j, (pos, direction) in enumerate(ring):
            part.v.append(tuple(pos))
            part.n.append(tuple(direction))
            part.uv.append((j / seg * 4, i / max(len(rings) - 1, 1) * 8))
    for i in range(len(rings) - 1):
        for j in range(seg):
            a = base + i * seg + j
            b = base + i * seg + (j + 1) % seg
            c = base + (i + 1) * seg + (j + 1) % seg
            d = base + (i + 1) * seg + j
            part.f.append((a, b, c))
            part.f.append((a, c, d))


def sphere(part, center, radius, lon=44, lat=30):
    c = np.array(center, float)
    base = len(part.v)
    for i in range(lat + 1):
        phi = math.pi * i / lat
        for j in range(lon + 1):
            theta = 2 * math.pi * j / lon
            direction = np.array([math.sin(phi) * math.cos(theta),
                                  math.cos(phi),
                                  math.sin(phi) * math.sin(theta)])
            part.v.append(tuple(c + radius * direction))
            part.n.append(tuple(direction))
            part.uv.append((j / lon * 3, i / lat * 2))
    for i in range(lat):
        for j in range(lon):
            a = base + i * (lon + 1) + j
            b, cc, d = a + 1, a + lon + 2, a + lon + 1
            part.f.append((a, d, cc))
            part.f.append((a, cc, b))


def box(part, center, size, subdiv=10):
    cx, cy, cz = center
    hx, hy, hz = (s / 2 for s in size)
    faces = [
        ([(cx - hx, cy + hy, cz - hz), (cx + hx, cy + hy, cz - hz),
          (cx + hx, cy + hy, cz + hz), (cx - hx, cy + hy, cz + hz)], 0, 2),
        ([(cx - hx, cy - hy, cz + hz), (cx + hx, cy - hy, cz + hz),
          (cx + hx, cy - hy, cz - hz), (cx - hx, cy - hy, cz - hz)], 0, 2),
        ([(cx - hx, cy - hy, cz + hz), (cx - hx, cy + hy, cz + hz),
          (cx + hx, cy + hy, cz + hz), (cx + hx, cy - hy, cz + hz)], 0, 1),
        ([(cx + hx, cy - hy, cz - hz), (cx + hx, cy + hy, cz - hz),
          (cx - hx, cy + hy, cz - hz), (cx - hx, cy - hy, cz - hz)], 0, 1),
        ([(cx + hx, cy - hy, cz + hz), (cx + hx, cy + hy, cz + hz),
          (cx + hx, cy + hy, cz - hz), (cx + hx, cy - hy, cz - hz)], 2, 1),
        ([(cx - hx, cy - hy, cz - hz), (cx - hx, cy + hy, cz - hz),
          (cx - hx, cy + hy, cz + hz), (cx - hx, cy - hy, cz + hz)], 2, 1),
    ]
    for corners, ui, vi in faces:
        p = [np.array(q, float) for q in corners]
        for i in range(subdiv):
            for j in range(subdiv):
                def at(s, t):
                    return (p[0] * (1 - s) * (1 - t) + p[1] * s * (1 - t)
                            + p[2] * s * t + p[3] * (1 - s) * t)
                s0, s1 = i / subdiv, (i + 1) / subdiv
                t0, t1 = j / subdiv, (j + 1) / subdiv
                part.add_quad(
                    [tuple(at(s0, t0)), tuple(at(s1, t0)),
                     tuple(at(s1, t1)), tuple(at(s0, t1))],
                    [(s0 * 3, t0 * 3), (s1 * 3, t0 * 3),
                     (s1 * 3, t1 * 3), (s0 * 3, t1 * 3)])


def surface(part, func, nx=92, nz=92, x_range=(-3.4, 3.4), z_range=(-2.2, 2.2)):
    base = len(part.v)
    eps = 0.02
    for i in range(nx + 1):
        x = x_range[0] + (x_range[1] - x_range[0]) * i / nx
        for j in range(nz + 1):
            z = z_range[0] + (z_range[1] - z_range[0]) * j / nz
            y = func(x, z)
            dydx = (func(x + eps, z) - func(x - eps, z)) / (2 * eps)
            dydz = (func(x, z + eps) - func(x, z - eps)) / (2 * eps)
            n = np.array([-dydx, 1.0, -dydz])
            n /= np.linalg.norm(n) + 1e-12
            part.v.append((x, y, z))
            part.n.append(tuple(n))
            part.uv.append((i / nx * 4, j / nz * 4))
    for i in range(nx):
        for j in range(nz):
            a = base + i * (nz + 1) + j
            b, c, d = a + nz + 1, a + nz + 2, a + 1
            part.f.append((a, b, c))
            part.f.append((a, c, d))


def polyhedron(part, verts, faces, subdiv=16):
    for face in faces:
        pts = [np.array(verts[i], float) for i in face]
        for k in range(1, len(pts) - 1):
            a, b, c = pts[0], pts[k], pts[k + 1]
            fn = np.cross(b - a, c - a)
            fn /= np.linalg.norm(fn) + 1e-12
            grid = {}
            base = len(part.v)
            for i in range(subdiv + 1):
                for j in range(subdiv + 1 - i):
                    p = a + (b - a) * i / subdiv + (c - a) * j / subdiv
                    grid[(i, j)] = len(part.v) - base
                    part.v.append(tuple(p))
                    part.n.append(tuple(fn))
                    part.uv.append((i / subdiv * 2, j / subdiv * 2))
            for i in range(subdiv):
                for j in range(subdiv - i):
                    part.f.append((base + grid[(i, j)], base + grid[(i + 1, j)],
                                   base + grid[(i, j + 1)]))
                    if j < subdiv - i - 1:
                        part.f.append((base + grid[(i + 1, j)],
                                       base + grid[(i + 1, j + 1)],
                                       base + grid[(i, j + 1)]))


def edges_tube(part, verts, faces, radius=0.035):
    seen = set()
    for face in faces:
        for i in range(len(face)):
            a, b = face[i], face[(i + 1) % len(face)]
            key = tuple(sorted((a, b)))
            if key in seen:
                continue
            seen.add(key)
            tube(part, [verts[a], verts[b]], radius, seg=14)


def lathe(part, profile, seg=72):
    base = len(part.v)
    for i, (r, y) in enumerate(profile):
        for j in range(seg + 1):
            theta = 2 * math.pi * j / seg
            part.v.append((r * math.cos(theta), y, r * math.sin(theta)))
            part.n.append((math.cos(theta), 0.35, math.sin(theta)))
            part.uv.append((j / seg * 6, i / max(len(profile) - 1, 1) * 3))
    for i in range(len(profile) - 1):
        for j in range(seg):
            a = base + i * (seg + 1) + j
            b, c, d = a + 1, a + seg + 2, a + seg + 1
            part.f.append((a, b, c))
            part.f.append((a, c, d))


# ---------------------------------------------------------------- shapes
def curve_points(shape, seed):
    rng = np.random.default_rng(seed)
    a = 2.6 + rng.uniform(-0.25, 0.25)
    b = 1.7 + rng.uniform(-0.2, 0.2)
    if shape.startswith("ellipse"):
        return [[(a * math.cos(t), b * math.sin(t), 0.0)
                 for t in np.linspace(0, 2 * math.pi, 300)]], a, b
    if shape.startswith("hyperbola"):
        branches = []
        for sign in (1, -1):
            branches.append([(sign * a * math.cosh(t), b * math.sinh(t), 0.0)
                             for t in np.linspace(-1.05, 1.05, 200)])
        return branches, a, b
    if shape.startswith("parabola"):
        p = 1.5 + rng.uniform(-0.2, 0.3)
        return [[(y * y / (2 * p) - 1.6, y, 0.0)
                 for y in np.linspace(-3.1, 3.1, 280)]], p, b
    if shape == "circle_chord":
        r = 2.4
        return [[(r * math.cos(t), r * math.sin(t), 0.0)
                 for t in np.linspace(0, 2 * math.pi, 300)]], r, b
    if shape == "unit_circle":
        return [[(2.2 * math.cos(t), 2.2 * math.sin(t), 0.0)
                 for t in np.linspace(0, 2 * math.pi, 300)]], 2.2, b
    if shape == "bell":
        return [[(x, 2.6 * math.exp(-x * x / 2.2) - 1.8, 0.0)
                 for x in np.linspace(-3.6, 3.6, 280)]], a, b
    raise ValueError(shape)


SURFACES = {
    "surface_deriv": lambda x, z: 0.32 * (x ** 3 / 3 - x) * math.cos(z * 0.55) - 0.2,
    "surface_exp": lambda x, z: 0.55 * math.exp(0.55 * x) * math.cos(z * 0.5) - 1.1,
    "surface_cubic": lambda x, z: 0.30 * (x ** 3 - 3 * x) * math.cos(z * 0.5),
    "surface_sine": lambda x, z: 1.25 * math.sin(x * 1.35) * math.cos(z * 0.7),
    "surface_abs": lambda x, z: 0.85 * abs(x) * math.cos(z * 0.45) - 0.9,
    "surface_hook": lambda x, z: (0.55 * x + 0.9 / max(abs(x), 0.35)
                                  * (1 if x >= 0 else -1)) * math.cos(z * 0.4) * 0.8,
}


def build_model(name, shape, main_mat, accent_mat, seed):
    parts = []  # (group, material, Part)

    def new_part(group, mat):
        p = Part()
        parts.append((group, mat, p))
        return p

    # 底座 + 坐标架（每件都有，材质轮换保证 32 套全被引用）
    base = new_part("base", MAT_NAMES[(seed + 5) % 32])
    box(base, (0, -3.05, 0), (8.4, 0.42, 5.6), subdiv=12)
    frame = new_part("frame", accent_mat)
    tube(frame, [(-3.9, -2.8, 0), (3.9, -2.8, 0)], 0.045, seg=14)
    tube(frame, [(0, -2.8, 0), (0, 3.4, 0)], 0.045, seg=14)
    tube(frame, [(0, -2.8, -2.4), (0, -2.8, 2.4)], 0.035, seg=12)
    for gx in np.linspace(-3.6, 3.6, 13):
        tube(frame, [(gx, -2.82, -2.3), (gx, -2.82, 2.3)], 0.012, seg=6)
    for gz in np.linspace(-2.1, 2.1, 8):
        tube(frame, [(-3.8, -2.82, gz), (3.8, -2.82, gz)], 0.012, seg=6)

    main = new_part("curve", main_mat)
    markers = new_part("markers", accent_mat)
    glass = new_part("glass", MAT_NAMES[(seed + 9) % 32])

    if shape in SURFACES:
        surface(main, SURFACES[shape])
        pts = [(x, SURFACES[shape](x, 0) + 0.06, 0.0)
               for x in np.linspace(-3.3, 3.3, 260)]
        tube(markers, pts, 0.055, seg=16)
        for mx in (-1.6, 0.0, 1.6):
            sphere(markers, (mx, SURFACES[shape](mx, 0) + 0.06, 0), 0.16)
    elif shape in ("tet_solid", "tet_sphere"):
        verts = [(-1.9, -2.2, -1.4), (2.1, -2.2, -1.2),
                 (0.1, -2.2, 2.0), (-1.7, 1.9, -1.3)]
        faces = [(0, 2, 1), (0, 1, 3), (1, 2, 3), (2, 0, 3)]
        polyhedron(glass, verts, faces)
        edges_tube(main, verts, faces, 0.05)
        for v in verts:
            sphere(markers, v, 0.15)
        if shape == "tet_sphere":
            sphere(glass, (0.1, -0.55, -0.25), 2.35, lon=64, lat=44)
            sphere(markers, (0.1, -0.55, -0.25), 0.17)
    elif shape in ("prism_sphere", "prism_angle"):
        verts = [(-2.0, -2.2, -1.3), (2.0, -2.2, -1.3), (0.0, -2.2, 1.9),
                 (-2.0, 1.6, -1.3), (2.0, 1.6, -1.3), (0.0, 1.6, 1.9)]
        faces = [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4),
                 (2, 0, 3, 5)]
        polyhedron(glass, verts, faces)
        edges_tube(main, verts, faces, 0.05)
        for v in verts:
            sphere(markers, v, 0.14)
        if shape == "prism_sphere":
            sphere(glass, (0, -0.3, 0.05), 2.5, lon=64, lat=44)
            sphere(markers, (0, -0.3, 0.05), 0.17)
        else:
            tube(markers, [verts[0], verts[5]], 0.055, seg=16)
            tube(markers, [verts[0], (0.0, -2.2, 0.3)], 0.04, seg=14)
            arc = [(-2.0 + 1.5 * math.cos(t), -2.2 + 1.15 * math.sin(t),
                    -1.3 + 0.65 * math.sin(t))
                   for t in np.linspace(0, 0.85, 60)]
            tube(markers, arc, 0.035, seg=12)
    elif shape in ("pyramid_sphere",):
        verts = [(-2.1, -2.2, -1.7), (2.1, -2.2, -1.7), (2.1, -2.2, 1.7),
                 (-2.1, -2.2, 1.7), (0, 2.0, 0)]
        faces = [(0, 3, 2, 1), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]
        polyhedron(glass, verts, faces)
        edges_tube(main, verts, faces, 0.05)
        for v in verts:
            sphere(markers, v, 0.15)
        sphere(glass, (0, -0.75, 0), 1.85, lon=64, lat=44)
        sphere(markers, (0, -0.75, 0), 0.17)
        tube(markers, [(0, -2.2, 0), (0, 2.0, 0)], 0.035, seg=12)
    elif shape in ("cone_sphere",):
        profile = [(2.15 * (1 - i / 40), -2.2 + 4.3 * i / 40)
                   for i in range(41)]
        lathe(glass, profile)
        lathe(main, [(2.18, -2.2), (2.18, -2.05), (0.02, 2.12)], seg=48)
        sphere(glass, (0, -0.95, 0), 1.28, lon=64, lat=44)
        sphere(markers, (0, -0.95, 0), 0.17)
        tube(markers, [(0, -2.2, 0), (0, 2.1, 0)], 0.035, seg=12)
    elif shape.startswith("bars"):
        rng = np.random.default_rng(seed)
        if shape == "bars_arith":
            heights = [0.7 + 0.42 * i for i in range(9)]
        elif shape == "bars_geo":
            heights = [0.35 * (1.42 ** i) for i in range(8)]
        else:
            heights = [4.6 * math.exp(-((i - 5) ** 2) / 5.5)
                       for i in range(11)]
        for i, h in enumerate(heights):
            x = -3.3 + i * (6.6 / max(len(heights) - 1, 1))
            box(main if i % 2 == 0 else glass, (x, -2.8 + h / 2, 0),
                (0.52, h, 0.52), subdiv=6)
            sphere(markers, (x, -2.8 + h + 0.18, 0), 0.13)
        tube(markers, [(-3.3 + i * (6.6 / max(len(heights) - 1, 1)),
                        -2.62 + h, 0.45) for i, h in enumerate(heights)],
             0.04, seg=14)
    elif shape == "vectors":
        origin = (-2.4, -2.0, 0)
        tips = [(1.8, 1.6, 0.6), (2.6, -0.4, -0.8), (0.2, 2.6, -1.2)]
        for tip in tips:
            tube(main, [origin, tip], 0.07, seg=18)
            sphere(markers, tip, 0.19)
            tube(glass, [tip, (tip[0], -2.8, tip[2])], 0.025, seg=10)
        sphere(markers, origin, 0.2)
        tube(markers, [tips[0], tips[1]], 0.045, seg=14)
        arc = [(-2.4 + 1.7 * math.cos(t), -2.0 + 1.7 * math.sin(t), 0.2)
               for t in np.linspace(0.05, 0.75, 60)]
        tube(markers, arc, 0.035, seg=12)
        box(glass, (0.2, -0.2, -0.1), (5.6, 0.08, 3.4), subdiv=14)
    elif shape == "triangle":
        verts = [(-2.9, -2.2, 0), (3.0, -2.2, 0), (0.7, 2.3, 0)]
        polyhedron(glass, verts, [(0, 1, 2)], subdiv=30)
        edges_tube(main, verts, [(0, 1, 2)], 0.06)
        for v in verts:
            sphere(markers, v, 0.18)
        tube(markers, [verts[2], (0.7, -2.2, 0)], 0.04, seg=14)
        tube(markers, [verts[0], (1.85, 0.05, 0)], 0.04, seg=14)
        arc = [(-2.9 + 1.3 * math.cos(t), -2.2 + 1.3 * math.sin(t), 0.1)
               for t in np.linspace(0, 0.9, 60)]
        tube(markers, arc, 0.035, seg=12)
    else:
        branches, a, b = curve_points(shape, seed)
        for pts in branches:
            tube(main, pts, 0.075, seg=20,
                 closed=shape.startswith(("ellipse", "circle", "unit")))
        # 玻璃衬板（曲线所在平面，半透明质感由材质承担）
        box(glass, (0, 0.1, -0.55), (7.6, 6.2, 0.1), subdiv=16)
        if shape.startswith("ellipse"):
            c = math.sqrt(max(a * a - b * b, 0.01))
            foci = [(-c, 0, 0), (c, 0, 0)]
            p = (a * math.cos(0.9), b * math.sin(0.9), 0)
        elif shape.startswith("hyperbola"):
            c = math.sqrt(a * a + b * b)
            foci = [(-c, 0, 0), (c, 0, 0)]
            p = (a * math.cosh(0.55), b * math.sinh(0.55), 0)
        elif shape.startswith("parabola"):
            foci = [(-1.6 + a / 2, 0, 0)]
            p = (1.2 * 1.2 / (2 * a) - 1.6, 1.2, 0)
            tube(markers, [(-1.6 - a / 2, -3.0, 0), (-1.6 - a / 2, 3.0, 0)],
                 0.04, seg=14)
        elif shape == "circle_chord":
            foci = [(0, 0, 0)]
            p = (a * math.cos(0.7), a * math.sin(0.7), 0)
        elif shape == "unit_circle":
            foci = [(0, 0, 0)]
            p = (2.2 * math.cos(0.85), 2.2 * math.sin(0.85), 0)
            tube(markers, [(0, 0, 0), p], 0.055, seg=16)
            tube(markers, [p, (p[0], 0, 0)], 0.04, seg=14)
            tube(markers, [(0, 0, 0), (p[0], 0, 0)], 0.04, seg=14)
            sine_pts = [(x, 1.5 * math.sin((x + 3.4) * 0.85), 1.15)
                        for x in np.linspace(-3.4, 3.4, 200)]
            tube(markers, sine_pts, 0.045, seg=14)
        else:  # bell
            foci = [(0, -1.8, 0)]
            p = (1.0, 2.6 * math.exp(-1 / 2.2) - 1.8, 0)
            box(glass, (0, -0.4, -0.3), (2.0, 2.8, 0.08), subdiv=12)
        for f in foci:
            sphere(markers, f, 0.19)
            tube(markers, [f, p], 0.045, seg=14)
        sphere(markers, p, 0.22)
        if "chord" in shape or "tangent" in shape:
            q = (-p[0] * 0.82, -p[1] * 0.9 + 0.55, 0)
            sphere(markers, q, 0.19)
            tube(markers, [p, q], 0.065, seg=18)
            mid = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0)
            sphere(markers, mid, 0.15)
            tube(markers, [(0, 0, 0), mid], 0.035, seg=12)
    return parts


def write_obj(name, parts):
    lines = [f"# {name} - MathX high-frequency dedicated model (original)"]
    offset = 1
    mats = []
    for group, mat, part in parts:
        if mat not in mats:
            mats.append(mat)
        lines.append(f"g {group}")
        lines.append(f"usemtl {mat}")
        for v in part.v:
            lines.append(f"v {v[0]:.5f} {v[1]:.5f} {v[2]:.5f}")
        for t in part.uv:
            lines.append(f"vt {t[0]:.5f} {t[1]:.5f}")
        for n in part.n:
            lines.append(f"vn {n[0]:.5f} {n[1]:.5f} {n[2]:.5f}")
        for f in part.f:
            idx = [offset + i for i in f]
            lines.append("f " + " ".join(f"{i}/{i}/{i}" for i in idx))
        offset += len(part.v)
    path = os.path.join(MODELS_DIR, name + ".obj")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    with open(os.path.join(MODELS_DIR, name + ".mtl"), "w",
              encoding="utf-8") as fh:
        for mat in mats:
            fh.write(f"newmtl {mat}\nKd 0.800 0.800 0.800\n"
                     f"map_Kd ../Textures/{mat}_albedo.png\n\n")
    faces = sum(len(p.f) for _, _, p in parts)
    return os.path.getsize(path), faces


def gen_models():
    os.makedirs(MODELS_DIR, exist_ok=True)
    total = 0
    for name, shape, main_i, accent_i, seed in MODELS:
        parts = build_model(name, shape, MAT_NAMES[main_i],
                            MAT_NAMES[accent_i], seed)
        size, faces = write_obj(name, parts)
        total += size
        print(f"model {name}: {size} bytes, {faces} faces")
    print(f"models total: {total} bytes, {len(MODELS)} pieces")


if __name__ == "__main__":
    if "--models-only" not in sys.argv:
        gen_textures()
    if "--textures-only" not in sys.argv:
        gen_models()
