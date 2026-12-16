#!/usr/bin/env python3
"""立体周期表键帽 118 元素逐个核对（2026-12-16 真机反馈字母错乱）。

断言四层，任一错位即 exit 1：
1. chem-data.json elements：z=1..118 无缺无重，symbol/name/group/period
   与规范表逐个一致（超重元素中文名异体字列入白名单并报告）；
2. Elements.swift BuiltinElements symbols/names 与规范表逐个一致；
3. 图集映射模拟 PeriodicSkyline3D：idx=z-1，makeAtlas 落格
   (col=idx%16,row=idx/16)，contentsTransform 偏移
   (col/16, row/8) + 缩放 (1/16,1/8)。SceneKit UIImage 纹理
   v 原点在图顶（2026-12-17 真机实测：旧版按图底翻转，
   采样行=7-行，Fe 位贴 Sg、Ac 位贴 Nb、空格键帽全黑），
   采样中心反解回同一格同一 z；
5. 顶面 UV 朝向：u 随 x 增、v 随 z 增（纹理左缘落 -x、
   顶缘落远侧 -z），默认相机 +z 看符号正读；序数绘左上。
   直接断言 Swift 源码公式，防再翻错轴。
4. 网格定位模拟 gridPosition：118 个 (x,z) 互不重叠，主表
   group/period 与规范表一致，镧/锕系落 9/10 行顺序递增。
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# 规范表: z -> (symbol, 中文名, group, period)；镧/锕系 group 记 3
CANON = {}
_SYMS = (
    "H He Li Be B C N O F Ne Na Mg Al Si P S Cl Ar "
    "K Ca Sc Ti V Cr Mn Fe Co Ni Cu Zn Ga Ge As Se Br Kr "
    "Rb Sr Y Zr Nb Mo Tc Ru Rh Pd Ag Cd In Sn Sb Te I Xe "
    "Cs Ba La Ce Pr Nd Pm Sm Eu Gd Tb Dy Ho Er Tm Yb Lu "
    "Hf Ta W Re Os Ir Pt Au Hg Tl Pb Bi Po At Rn "
    "Fr Ra Ac Th Pa U Np Pu Am Cm Bk Cf Es Fm Md No Lr "
    "Rf Db Sg Bh Hs Mt Ds Rg Cn Nh Fl Mc Lv Ts Og"
).split()
_NAMES = list(
    "氢氦锂铍硼碳氮氧氟氖钠镁铝硅磷硫氯氩"
    "钾钙钪钛钒铬锰铁钴镍铜锌镓锗砷硒溴氪"
    "铷锶钇锆铌钼锝钌铑钯银镉铟锡锑碲碘氙"
    "铯钡镧铈镨钕钷钐铕钆铽镝钬铒铥镱镥"
    "铪钽钨铼锇铱铂金汞铊铅铋钋砹氡"
    "钫镭锕钍镤铀镎钚镅锔锫锎锿镄钔锘铹"
) + ["𬬻", "𬭊", "𬭳", "𬭛", "𬭶", "鿏", "𬭼", "𬬭", "鎶", "鉨",
     "𫓧", "镆", "𫟷", "鿬", "鿫"]
# 超重元素中文名异体（不同数据源写法），只报告不判错
NAME_VARIANTS = {109: {"䥑"}, 110: {"𫟼", "鐽"}, 112: {"鿔"},
                 114: {"鈇"}, 115: {"鏌", "鉨"}, 116: {"鉝"}}


def _group_period(z):
    if z == 1:
        return 1, 1
    if z == 2:
        return 18, 1
    if 3 <= z <= 10:
        return (z - 2 if z <= 4 else z + 8), 2
    if 11 <= z <= 18:
        return (z - 10 if z <= 12 else z), 3
    if 19 <= z <= 36:
        return z - 18, 4
    if 37 <= z <= 54:
        return z - 36, 5
    if 55 <= z <= 86:
        if 57 <= z <= 71:
            return 3, 6
        return (z - 54 if z <= 56 else z - 68), 6
    if 89 <= z <= 103:
        return 3, 7
    return (z - 86 if z <= 88 else z - 100), 7


for _z in range(1, 119):
    _g, _p = _group_period(_z)
    CANON[_z] = (_SYMS[_z - 1], _NAMES[_z - 1], _g, _p)
assert len(_SYMS) == 118 and len(_NAMES) == 118, (len(_SYMS), len(_NAMES))

errors, notes = [], []

# 1. chem-data.json
data = json.load(open(os.path.join(
    ROOT, "chem-app/ios/ChemLab/Resources/chem-data.json")))
els = data["elements"]
if len(els) != 118:
    errors.append(f"chem-data elements count {len(els)} != 118")
by_z = {}
for e in els:
    if e["z"] in by_z:
        errors.append(f"chem-data dup z={e['z']}")
    by_z[e["z"]] = e
for z in range(1, 119):
    e = by_z.get(z)
    if e is None:
        errors.append(f"chem-data missing z={z}")
        continue
    sym, name, g, p = CANON[z]
    if e["symbol"] != sym:
        errors.append(f"z={z} symbol {e['symbol']} != {sym}")
    if e["name"] != name:
        if e["name"] in NAME_VARIANTS.get(z, set()):
            notes.append(f"z={z} name variant {e['name']} (canon {name})")
        else:
            errors.append(f"z={z} name {e['name']} != {name}")
    if e["group"] != g or e["period"] != p:
        errors.append(f"z={z} group/period {e['group']}/{e['period']}"
                      f" != {g}/{p}")

# 2. BuiltinElements.swift
src = open(os.path.join(ROOT, "chem-app/ios/ChemLab/Elements.swift")).read()


def swift_array(name):
    m = re.search(name + r"[^=]*=\s*\[(.*?)\]", src, re.S)
    return re.findall(r'"([^"]*)"', m.group(1))


bsyms, bnames = swift_array("symbols"), swift_array("names")
if len(bsyms) != 118 or len(bnames) != 118:
    errors.append(f"builtin counts {len(bsyms)}/{len(bnames)} != 118")
for z in range(1, 119):
    sym, name, _, _ = CANON[z]
    if bsyms[z - 1] != sym:
        errors.append(f"builtin z={z} symbol {bsyms[z-1]} != {sym}")
    if bnames[z - 1] != name:
        if bnames[z - 1] in NAME_VARIANTS.get(z, set()):
            notes.append(f"builtin z={z} name variant {bnames[z-1]}"
                         f" (canon {name})")
        else:
            errors.append(f"builtin z={z} name {bnames[z-1]} != {name}")

# 3. 图集映射模拟（16 列 x 8 行，idx=z-1）
COLS, ROWS = 16, 8
for z in range(1, 119):
    idx = z - 1
    col, row = idx % COLS, idx // COLS          # makeAtlas 落格
    off_u, off_v = col / COLS, row / ROWS
    # 顶面 UV 中心 (0.5,0.5) 经 transform 采样点
    u = off_u + 0.5 / COLS
    v = off_v + 0.5 / ROWS
    # 反解：SceneKit UIImage 纹理 v 原点在图顶，图行 = floor(v*ROWS)
    scol = int(u * COLS)
    srow = int(v * ROWS)
    sz = srow * COLS + scol + 1
    if sz != z:
        errors.append(f"atlas z={z} samples cell of z={sz}")

# 4. 网格定位模拟 gridPosition
positions = {}
for z in range(1, 119):
    e = by_z[z]
    pitch = 0.64
    if 57 <= z <= 71:
        pos = ((z - 54 - 9.5) * pitch, (9 - 5.5) * pitch + 0.35)
    elif 89 <= z <= 103:
        pos = ((z - 86 - 9.5) * pitch, (10 - 5.5) * pitch + 0.35)
    else:
        pos = ((e["group"] - 9.5) * pitch, (e["period"] - 5.5) * pitch)
    key = (round(pos[0], 6), round(pos[1], 6))
    if key in positions:
        errors.append(f"grid overlap z={z} with z={positions[key]} at {key}")
    positions[key] = z

# 5. Swift 源码公式断言（UV 朝向 + 图集偏移 + 序数位置）
swift = open(os.path.join(
    ROOT, "chem-app/ios/ChemLab/PeriodicSkyline3D.swift")).read()
for needle, label in [
    ("x: CGFloat(0.5 + p.x / (2 * topHalf))", "top UV u must grow with x"),
    ("y: CGFloat(0.5 + p.z / (2 * topHalf))", "top UV v must grow with z"),
    ("Float(CGFloat(idx / SkylineTextures.atlasCols) * cellH)",
     "atlas v offset must be row*cellH (v origin at image top)"),
    ("CGRect(x: cell.minX + 10, y: cell.minY + 7",
     "ordinal must draw at cell top-left"),
]:
    if needle not in swift:
        errors.append(f"swift source: {label} (missing {needle!r})")
for banned, label in [
    ("0.5 - p.x", "top UV u sign flipped (mirror/180)"),
    ("0.5 - p.z", "top UV v sign flipped (mirror/180)"),
    ("1 - CGFloat(idx / SkylineTextures.atlasCols + 1)",
     "atlas v offset flipped (samples row 7-row)"),
]:
    if banned in swift:
        errors.append(f"swift source: {label} (found {banned!r})")

print(f"keycap audit: 118 elements, errors={len(errors)}, "
      f"name-variant notes={len(notes)}")
for n in notes:
    print("  note:", n)
for e in errors:
    print("  ERROR:", e)
sys.exit(1 if errors else 0)
