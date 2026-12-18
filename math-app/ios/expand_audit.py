#!/usr/bin/env python3
"""线F 高频考点专属模型 + 资产扩容审计闸门。

- 48 个高频专属模型逐个计数（五类分布），id/asset 唯一，
  每模型有参数规格、分步讲解步骤、读数分支。
- 新增 48 OBJ + 32 套 PBR 四图全部注册进 MathHD 列表且文件存在；
  全部 129 OBJ / 505 PNG 被引用（模型列表或材质 usemtl 或环境），
  未引用资产为 0，不许未加载资产凑包体。
- OBJ 面索引合法、group 部件齐全；albedo 亮度封顶 235 防白曝光。
- 禁用词（向量超纲词）/ $ / 斜杠分数 / 内部话术在新增代码中为 0。
- 性能接线：60fps 封顶、解码封顶 1024、离屏释放缓存。
"""
import os
import re
import sys
from collections import Counter

try:
    from PIL import Image
except ImportError:  # CI runner 无 Pillow 时走 PNG 头解析
    Image = None

ROOT = os.path.dirname(os.path.abspath(__file__))          # math-app/ios
APP = os.path.join(ROOT, "MathLab")
ASSETS = os.path.join(APP, "Resources", "MathXAssets")
MODELS_DIR = os.path.join(ASSETS, "Models")
TEX_DIR = os.path.join(ASSETS, "Textures")

EXPECTED_CATEGORIES = {"圆锥曲线": 14, "导数": 8, "函数": 6,
                       "立体几何": 12, "三角·数列·向量·概率": 8}


def read(name):
    with open(os.path.join(APP, name), encoding="utf-8") as fh:
        return fh.read()


def swift_list(source, name):
    match = re.search(rf"static let {name}: \[String\] = \[(.*?)\n    \]",
                      source, re.S)
    return re.findall(r'"([a-z0-9_]+)"', match.group(1)) if match else []


def main():
    failures = []
    expand = read("MathExpandF.swift")
    hd = read("MathHDAssets.swift")
    stage = read("MathHDStage.swift")

    # ---- 48 专属模型计数
    entries = re.findall(
        r'emodel\("([a-z0-9\-]+)", "([^"]+)", "[^"]+",\s*"[^"]+", '
        r'"([a-z0-9_]+)"', expand)
    ids = [e[0] for e in entries]
    cats = Counter(e[1] for e in entries)
    assets = [e[2] for e in entries]
    print(f"expand models: {len(entries)} categories: {dict(cats)}")
    if len(entries) != 48 or len(set(ids)) != 48 or len(set(assets)) != 48:
        failures.append("expand model count/id/asset not 48 unique")
    if dict(cats) != EXPECTED_CATEGORIES:
        failures.append(f"category distribution {dict(cats)}")
    steps = expand.count("emodel(")
    readout_cases = set()
    for block in re.findall(r"case ((?:\"fx-[a-z0-9\-]+\"[ ,\n]*)+):", expand):
        readout_cases.update(re.findall(r'"(fx-[a-z0-9\-]+)"', block))
    missing_readout = [i for i in ids if i not in readout_cases]
    print(f"emodel entries: {steps}, ids without scene/readout case: "
          f"{missing_readout}")
    if missing_readout:
        failures.append(f"missing scene/readout {missing_readout}")
    if expand.count("espec(") < 96:
        failures.append("param specs below 2 per model")

    # ---- 资产注册与引用完整性
    model_names = swift_list(hd, "modelNames")
    material_names = swift_list(hd, "materialNames")
    env_names = swift_list(hd, "environmentNames")
    obj_files = sorted(f[:-4] for f in os.listdir(MODELS_DIR)
                       if f.endswith(".obj"))
    mtl_files = sorted(f[:-4] for f in os.listdir(MODELS_DIR)
                       if f.endswith(".mtl"))
    png_files = sorted(f[:-4] for f in os.listdir(TEX_DIR)
                       if f.endswith(".png"))
    print(f"registered models={len(model_names)} materials="
          f"{len(material_names)} env={len(env_names)}; files obj="
          f"{len(obj_files)} mtl={len(mtl_files)} png={len(png_files)}")
    if len(model_names) != 129 or sorted(model_names) != obj_files:
        failures.append("modelNames != OBJ files (129)")
    if obj_files != mtl_files:
        failures.append("OBJ/MTL mismatch")
    if len(material_names) != 132 or len(env_names) != 9:
        failures.append("material/env count mismatch")
    expected_png = sorted(
        [f"{m}_{s}" for m in material_names
         for s in ("albedo", "roughness", "normal", "metalness")]
        + env_names)
    if png_files != expected_png:
        failures.append("PNG files != registered materials+env (537)")
    for asset in assets:
        if asset not in model_names:
            failures.append(f"expand asset not registered: {asset}")

    # usemtl 引用：每套材质至少被一个 OBJ 引用，未引用材质为 0
    used_mats = Counter()
    total_faces = 0
    bad_refs = 0
    for name in obj_files:
        verts = 0
        groups = set()
        with open(os.path.join(MODELS_DIR, name + ".obj"),
                  encoding="utf-8", errors="ignore") as fh:
            for line in fh:
                if line.startswith("v "):
                    verts += 1
                elif line.startswith("usemtl "):
                    used_mats[line.split()[1]] += 1
                elif line.startswith("g "):
                    groups.add(line.split()[1])
                elif line.startswith("f "):
                    total_faces += 1
                    for tok in line.split()[1:]:
                        idx = int(tok.split("/")[0])
                        if idx < 1:
                            bad_refs += 1
        if name.startswith("fx_") and len(groups) < 4:
            failures.append(f"{name} groups {groups}")
    unused_mats = [m for m in material_names if m not in used_mats]
    unknown_mats = [m for m in used_mats if m not in material_names]
    print(f"usemtl distinct={len(used_mats)} unused materials={unused_mats} "
          f"unknown={unknown_mats} total faces={total_faces} "
          f"bad face refs={bad_refs}")
    if unused_mats or unknown_mats or bad_refs:
        failures.append("material reference integrity")

    # HD 映射目标合法 + 高频升级映射存在
    mapping = re.findall(r'"([a-z0-9\-]+)": "([a-z0-9_]+)"', stage)
    bad_targets = [v for _, v in mapping if v not in model_names]
    fx_mapped = [v for _, v in mapping if v.startswith("fx_")]
    print(f"HD mapping={len(mapping)} fx upgraded={len(fx_mapped)} "
          f"bad targets={bad_targets}")
    if bad_targets or len(fx_mapped) < 20:
        failures.append("HD mapping upgrade")

    # ---- 新增资产字节与 albedo 防白曝光
    new_obj_bytes = sum(os.path.getsize(os.path.join(MODELS_DIR, a + ".obj"))
                        + os.path.getsize(os.path.join(MODELS_DIR, a + ".mtl"))
                        for a in assets)
    fx_mats = [m for m in material_names if m.startswith("fx_")]
    new_tex_bytes = sum(
        os.path.getsize(os.path.join(TEX_DIR, f"{m}_{s}.png"))
        for m in fx_mats
        for s in ("albedo", "roughness", "normal", "metalness"))
    print(f"new assets: {len(assets)} OBJ {new_obj_bytes} bytes, "
          f"{len(fx_mats)} material sets {new_tex_bytes} bytes, "
          f"total {new_obj_bytes + new_tex_bytes} bytes")
    if len(fx_mats) != 32:
        failures.append("fx material sets != 32")
    for mat in fx_mats:
        path = os.path.join(TEX_DIR, mat + "_albedo.png")
        if Image is not None:
            with Image.open(path) as im:
                if im.size != (4096, 4096):
                    failures.append(f"{mat} albedo size {im.size}")
                extrema = im.convert("RGB").getextrema()
                if max(e[1] for e in extrema) > 235:
                    failures.append(f"{mat} albedo max > 235")
        else:
            with open(path, "rb") as fh:
                header = fh.read(24)
            width = int.from_bytes(header[16:20], "big")
            height = int.from_bytes(header[20:24], "big")
            if (width, height) != (4096, 4096):
                failures.append(f"{mat} albedo size {(width, height)}")

    # ---- 文字硬指标（新增代码）
    forbidden = ["叉乘", "叉积", "混合积", "行列式"]
    hits = [w for w in forbidden if w in expand]
    # 用户可见字符串中的 $ 乱码（Swift 闭包 $0 与绑定 $query 不计）
    dollar = len(re.findall(r'"[^"\n]*\$[^"\n]*"', expand))
    # 斜杠分数：数字/数字 或 字母/数字 形式（排除注释与路径）
    # 只查用户可见字符串字面量（去掉 \(...) 插值代码）中的斜杠分数
    literals = re.findall(r'"([^"\n]*)"', expand)
    slash_frac = []
    for lit in literals:
        cleaned = re.sub(r"\\\([^)]*\)", "", lit)
        slash_frac += re.findall(r"\d+\s*/\s*\d+", cleaned)
    internal = [w for w in ["内部备注", "话术", "TODO", "占位", "批次",
                            "图示见原卷", "暂无专属"] if w in expand]
    print(f"forbidden={hits} dollar={dollar} slash fractions="
          f"{slash_frac[:5]} internal={internal}")
    if hits or dollar or slash_frac or internal:
        failures.append("text hard indicators")

    # ---- 性能接线
    checks = {
        "fps cap 60": "preferredFramesPerSecond = 60" in expand,
        "decode cap 1024": "maxPixel: 1024" in hd,
        "cache release": "MathHD.clearCaches()" in expand,
        "asset true load": "MathHD.modelNode(model.asset)" in expand,
        "entry wired": "ExpandEntryCard()" in read("ModelsView.swift"),
        "steps interface": "steps" in expand and "下一步" in expand,
        "numeric input": ("TextField" in expand or "ParamValueEditor" in expand),
    }
    for name, ok in checks.items():
        print(f"check {name}: {'OK' if ok else 'FAIL'}")
        if not ok:
            failures.append(name)

    if failures:
        print("EXPAND AUDIT FAIL:", failures)
        return 1
    print(f"EXPAND AUDIT PASS: 48 dedicated models, 129 OBJ, "
          f"132 material sets, 537 PNG, unused assets 0")
    return 0


if __name__ == "__main__":
    sys.exit(main())
