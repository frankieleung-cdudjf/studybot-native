#!/usr/bin/env python3
"""化境 ChemX iOS 线C：378 物质动态原子/分子结构数据生成器。

输入 chem-data.json（61 单质 + 317 化合物 = 378），输出
chem-app/ios/ChemLab/Resources/substance-structures.json：
每个物质一份结构定义（原子坐标/键/键级/键型/电负性差/孤对电子/
形式电荷/氧化数/离子电荷/构型依据），供详情页「键视角 ⇄ 共用电子
视角」双视角真 3D 组件数据驱动渲染。

诚实边界：坐标为化学合理模型（VSEPR 几何 / 典型晶胞 / SMILES 连接
关系 + 力场式松弛），不是实验晶体学坐标；只有白名单内课本常见键长/
键角才写数值，其余一律标注「结构示意」及依据，不伪造精确数值。
大分子封顶：原子 ≤150，超限省略非极性 C-H 氢并记录 omittedHydrogens
（骨架完整）；晶体只给晶胞/片段，离子比与化学式一致处在校验器核对。
"""
import json, math, re, hashlib
from collections import Counter, defaultdict
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHEM = ROOT / "chem-app/ios/ChemLab/Resources/chem-data.json"
OUT = ROOT / "chem-app/ios/ChemLab/Resources/substance-structures.json"
MAX_ATOMS = 150

# sym: (z, 中文名, Pauling电负性(None=无常用值), 主族价电子数(None=过渡金属),
#       显示半径, CPK色, 是否金属)
ELEMENTS = {
 "H":(1,"氢",2.20,1,0.34,0xF8FAFC,False),"He":(2,"氦",None,2,0.46,0xD9F7F7,False),
 "Li":(3,"锂",0.98,1,0.72,0xCC80FF,True),"Be":(4,"铍",1.57,2,0.62,0xC2FF00,True),
 "B":(5,"硼",2.04,3,0.60,0xF9A8D4,False),"C":(6,"碳",2.55,4,0.55,0x334155,False),
 "N":(7,"氮",3.04,5,0.53,0x2563EB,False),"O":(8,"氧",3.44,6,0.53,0xDC2626,False),
 "F":(9,"氟",3.98,7,0.50,0x4ADE80,False),"Ne":(10,"氖",None,8,0.52,0xB3E3F5,False),
 "Na":(11,"钠",0.93,1,0.82,0xA855F7,True),"Mg":(12,"镁",1.31,2,0.86,0x34D399,True),
 "Al":(13,"铝",1.61,3,0.80,0xBFA6A6,True),"Si":(14,"硅",1.90,4,0.78,0xD6B48C,False),
 "P":(15,"磷",2.19,5,0.72,0xF97316,False),"S":(16,"硫",2.58,6,0.70,0xFACC15,False),
 "Cl":(17,"氯",3.16,7,0.68,0x22C55E,False),"Ar":(18,"氩",None,8,0.66,0x80D1E3,False),
 "K":(19,"钾",0.82,1,0.98,0x8F4FD8,True),"Ca":(20,"钙",1.00,2,0.90,0x65A30D,True),
 "Ti":(22,"钛",1.54,None,0.84,0xBFC2C7,True),"V":(23,"钒",1.63,None,0.82,0xA6A6AB,True),
 "Cr":(24,"铬",1.66,None,0.80,0x8A99C7,True),"Mn":(25,"锰",1.55,None,0.80,0x9C7AC7,True),
 "Fe":(26,"铁",1.83,None,0.82,0xB45309,True),"Co":(27,"钴",1.88,None,0.80,0xF090A0,True),
 "Ni":(28,"镍",1.91,None,0.80,0x50D050,True),"Cu":(29,"铜",1.90,None,0.80,0xD97706,True),
 "Zn":(30,"锌",1.65,None,0.78,0x94A3B8,True),"Ga":(31,"镓",1.81,3,0.76,0xC28F8F,True),
 "Ge":(32,"锗",2.01,4,0.76,0x668F8F,False),"As":(33,"砷",2.18,5,0.72,0xBD80E3,False),
 "Se":(34,"硒",2.55,6,0.70,0xFFA100,False),"Br":(35,"溴",2.96,7,0.74,0xA62929,False),
 "Kr":(36,"氪",3.00,8,0.70,0x5CB8D1,False),"Rb":(37,"铷",0.82,1,1.00,0x702EB0,True),
 "Sr":(38,"锶",0.95,2,0.94,0x00FF00,True),"Mo":(42,"钼",2.16,None,0.86,0x54B5B5,True),
 "Ag":(47,"银",1.93,None,0.84,0xC0C0C0,True),"Cd":(48,"镉",1.69,None,0.86,0xFFD98F,True),
 "Sn":(50,"锡",1.96,4,0.86,0x668080,True),"Sb":(51,"锑",2.05,5,0.80,0x9E63B5,False),
 "Te":(52,"碲",2.10,6,0.78,0xD47A00,False),"I":(53,"碘",2.66,7,0.80,0x940094,False),
 "Xe":(54,"氙",2.60,8,0.76,0x429EB0,False),"Cs":(55,"铯",0.79,1,1.05,0x7C3AED,True),
 "Ba":(56,"钡",0.89,2,1.00,0x00C900,True),"W":(74,"钨",2.36,None,0.86,0x2194D6,True),
 "Pt":(78,"铂",2.28,None,0.84,0xD0D0E0,True),"Au":(79,"金",2.54,None,0.84,0xFFD123,True),
 "Hg":(80,"汞",2.00,None,0.86,0xB8B8D0,True),"Pb":(82,"铅",2.33,4,0.90,0x575961,True),
 "Bi":(83,"铋",2.02,5,0.88,0x9E4FB5,True),
 "Y":(39,"钇",1.22,None,0.90,0x94FFFF,True),"Zr":(40,"锆",1.33,None,0.88,0x94E0E0,True),
 "Ce":(58,"铈",1.12,None,0.94,0xFFFFC7,True),
}
def en(el): return ELEMENTS[el][2]
def valence(el): return ELEMENTS[el][3]

SUB = str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789")
def plain(f): return f.translate(SUB).replace(" ", "")

def parse_formula(f):
    """化学式 -> Counter（支持括号/方括号/结晶水 ·nH2O/小数系数）。"""
    s = plain(f)
    total = Counter()
    for part in s.split("·"):
        m = re.match(r"^(\d+(?:\.\d+)?)(?=[A-Z(\[])", part)
        coef, rest = 1.0, part
        if m and not re.match(r"^\d+$", part):
            coef, rest = float(m.group(1)), part[m.end():]
        total += Counter({k: v * coef for k, v in _parse_group(rest).items()})
    return total

def _parse_group(s):
    stack = [Counter()]; i = 0
    while i < len(s):
        c = s[i]
        if c in "([": stack.append(Counter()); i += 1
        elif c in ")]":
            i += 1; j = i
            while j < len(s) and s[j].isdigit(): j += 1
            n = int(s[i:j] or 1); i = j
            top = stack.pop()
            for k, v in top.items(): stack[-1][k] += v * n
        elif c.isupper():
            sym = c; i += 1
            if i < len(s) and s[i].islower(): sym += s[i]; i += 1
            j = i
            while j < len(s) and s[j].isdigit(): j += 1
            stack[-1][sym] += int(s[i:j] or 1); i = j
        else: i += 1
    return stack[0]

# ---------- 结构容器 ----------
class Struct:
    def __init__(self, kind, geometry, basis, note="", angle="", hybrid="",
                 schematic=True, ions=None, transfer="", fragment=""):
        self.kind, self.geometry, self.basis, self.note = kind, geometry, basis, note
        self.angle, self.hybrid, self.schematic = angle, hybrid, schematic
        self.ions, self.transfer, self.fragment = ions or [], transfer, fragment
        self.atoms, self.bonds, self.omitted_h = [], [], 0
    def atom(self, el, pos, charge=0, formal=0, lone=None, label="", radical=0):
        self.atoms.append(dict(el=el, pos=np.array(pos, float), charge=charge,
                               formal=formal, lone=lone, label=label, radical=radical))
        return len(self.atoms) - 1
    def bond(self, a, b, order=1, kind="covalent", coord_from=None, length=None):
        if a == b: return
        for bd in self.bonds:
            if {bd["a"], bd["b"]} == {a, b} and bd["kind"] == kind: return
        self.bonds.append(dict(a=a, b=b, order=order, kind=kind,
                               coord_from=coord_from, length=length))
    def merge(self, other, offset):
        base = len(self.atoms)
        for at in other.atoms:
            self.atom(at["el"], at["pos"] + np.array(offset, float),
                      at["charge"], at["formal"], at["lone"], at["label"], at["radical"])
        for bd in other.bonds:
            self.bond(base + bd["a"], base + bd["b"], bd["order"], bd["kind"],
                      None if bd["coord_from"] is None else base + bd["coord_from"],
                      bd["length"])
        return base

def unit(v):
    v = np.array(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-9 else np.array([1.0, 0, 0])

TETRA = [unit(v) for v in [(1,1,1),(1,-1,-1),(-1,1,-1),(-1,-1,1)]]
OCTA = [np.array(v, float) for v in [(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)]]
TRIG = [np.array([math.cos(a), math.sin(a), 0]) for a in (math.pi/2, math.pi/2+2*math.pi/3, math.pi/2+4*math.pi/3)]
SQUARE = [np.array(v, float) for v in [(1,0,0),(0,1,0),(-1,0,0),(0,-1,0)]]

# 课本/常用实验键长白名单（Å）：只有命中才写数值，其余不标
KNOWN_LENGTHS = {
    ("H","H",1):0.74, ("O","O",2):1.21, ("N","N",3):1.10, ("Cl","Cl",1):1.99,
    ("Br","Br",1):2.28, ("I","I",1):2.67, ("F","F",1):1.42,
    ("C","O",2):1.16, ("C","C",1.5):1.40, ("C","C",2):1.34, ("C","C",3):1.20,
    ("C","C",1):1.54, ("C","H",1):1.09, ("H","O",1):0.96, ("H","N",1):1.01,
    ("H","Cl",1):1.27,
}
def known_length(ea, eb, order, ctx=""):
    if ctx not in ("diatomic", "benzene", "small"): return None
    return KNOWN_LENGTHS.get((ea, eb, order)) or KNOWN_LENGTHS.get((eb, ea, order))

BOND_LEN = {1:1.45, 1.5:1.40, 2:1.28, 3:1.16}
def target_len(ea, eb, order):
    base = BOND_LEN.get(order, 1.45)
    scale = (ELEMENTS[ea][4] + ELEMENTS[eb][4]) / 1.10
    if "H" in (ea, eb): scale *= 0.82
    return base * min(max(scale, 0.72), 1.45)

# ---------- SMILES ----------
def parse_smiles(smi):
    """极简 SMILES：原子/支链/环/芳香/电荷/显式 H。返回 (atoms, bonds)。
    atoms: dict(el, formal, aromatic, h_explicit or None)"""
    atoms, bonds = [], []
    stack, rings, prev, pending = [], {}, None, None
    i = 0
    def add_atom(el, formal=0, aromatic=False, h_exp=None, bracket=False):
        nonlocal prev, pending
        idx = len(atoms)
        atoms.append(dict(el=el, formal=formal, aromatic=aromatic, h_exp=(h_exp if h_exp is not None else 0) if bracket else h_exp))
        if prev is not None:
            order = pending if pending is not None else (1.5 if aromatic and atoms[prev]["aromatic"] else 1)
            bonds.append([prev, idx, order])
        prev, pending = idx, None
        return idx
    while i < len(smi):
        c = smi[i]
        if c == "(": stack.append(prev); i += 1
        elif c == ")": prev = stack.pop(); i += 1
        elif c in "-=#:~":
            pending = {"-":1, "=":2, "#":3, ":":1.5, "~":1}[c]; i += 1
        elif c.isdigit() or c == "%":
            if c == "%": ring, i = smi[i+1:i+3], i + 3
            else: ring, i = c, i + 1
            if ring in rings:
                other, saved = rings.pop(ring)
                order = pending or saved or (1.5 if atoms[prev]["aromatic"] and atoms[other]["aromatic"] else 1)
                bonds.append([prev, other, order])
            else: rings[ring] = (prev, pending)
            pending = None
        elif c == "[":
            j = smi.index("]", i); body = smi[i+1:j]; i = j + 1
            m = re.match(r"(\d*)([A-Z][a-z]?|[a-z])(H(\d?))?([+-]\d*)?", body)
            sym, aromatic = m.group(2), m.group(2).islower()
            el = sym.capitalize()
            h_exp = None
            if m.group(3): h_exp = int(m.group(4) or 1)
            formal = 0
            if m.group(5):
                sign = 1 if m.group(5)[0] == "+" else -1
                formal = sign * int(m.group(5)[1:] or 1)
            add_atom(el, formal, aromatic, h_exp, bracket=True)
        elif c.isupper() or c in "cnos":
            two = smi[i:i+2]
            if two in ("Cl", "Br"): el, i = two, i + 2
            else: el, i = c.capitalize(), i + 1
            add_atom(el, 0, c in "cnos")
        elif c == ".": prev, pending = None, None; i += 1
        else: i += 1
    # 隐式氢
    order_sum = [0.0] * len(atoms)
    for a, b, o in bonds: order_sum[a] += o; order_sum[b] += o
    out_atoms, out_bonds = list(atoms), [list(b) for b in bonds]
    for idx, at in enumerate(atoms):
        if at["h_exp"] is not None: nh = at["h_exp"]
        elif at["aromatic"] and at["el"] in ("O", "S"): nh = 0
        elif at["aromatic"] and at["el"] == "N": nh = 0
        else:
            el, f = at["el"], at["formal"]
            if el == "C": target = 4
            elif el == "N": target = 4 if f > 0 else 3
            elif el == "O": target = 3 if f > 0 else (1 if f < 0 else 2)
            elif el in ("S", "Se"): target = next(t for t in (2, 4, 6) if t >= order_sum[idx] - 1e-6)
            elif el == "P": target = 5 if order_sum[idx] > 3 else 3
            elif el in ("F", "Cl", "Br", "I"): target = 1
            elif el == "B": target = 4 if f < 0 else 3
            elif el in ("Si",): target = 4
            elif el in ("Al",): target = 3
            else: target = round(order_sum[idx])
            nh = max(0, round(target - order_sum[idx]))
        for _ in range(nh):
            out_atoms.append(dict(el="H", formal=0, aromatic=False, h_exp=0))
            out_bonds.append([idx, len(out_atoms) - 1, 1])
    return out_atoms, out_bonds

def smiles_counts(smi):
    atoms, _ = parse_smiles(smi)
    return Counter(a["el"] for a in atoms)

# ---------- 3D 嵌入：BFS 理想角放置 + 力场式松弛 ----------
def _frame(u):
    ref = np.array([0, 0, 1.0]) if abs(u[2]) < 0.9 else np.array([0, 1.0, 0])
    e1 = unit(np.cross(u, ref)); e2 = np.cross(u, e1)
    return e1, e2

def _ideal_angle(el, degree, order_sum, aromatic):
    if aromatic: return 120.0
    if el == "O" and degree == 2: return 104.5
    if el in ("N", "P") and degree == 3 and order_sum <= 3: return 107.0
    if el in ("S", "Se") and degree == 2 and order_sum <= 2: return 99.0
    if degree >= 4: return 109.5
    if degree == 3: return 120.0
    if degree == 2: return 180.0 if order_sum >= 3 else 120.0
    return 109.5

def embed(atoms, bonds, seed_key):
    n = len(atoms)
    adj = defaultdict(list)
    for a, b, o in bonds: adj[a].append((b, o)); adj[b].append((a, o))
    order_sum = [sum(o for _, o in adj[i]) for i in range(n)]
    pos = np.zeros((n, 3)); placed = [False] * n
    # 连通分量逐个放置（混合物/盐的多个碎片横向排开）
    comp_offset = 0.0
    for start in range(n):
        if placed[start]: continue
        # 选重原子为根
        root = start
        queue = [(root, None)]; placed[root] = True
        pos[root] = [comp_offset, 0, 0]
        azimuth_seed = {}
        while queue:
            cur, parent = queue.pop(0)
            kids = [(nb, o) for nb, o in adj[cur] if not placed[nb]]
            if not kids: continue
            deg = len(adj[cur])
            ang = math.radians(_ideal_angle(atoms[cur]["el"], deg, order_sum[cur],
                                            atoms[cur]["aromatic"]))
            if parent is None:
                u = np.array([0, 0, 1.0]); base_az = 0.0
                # 根原子子方向：四面体/平面/直线
                if deg >= 4: dirs = TETRA[:]
                elif deg == 3: dirs = TRIG[:]
                elif deg == 2:
                    a2 = ang / 2
                    dirs = [np.array([math.sin(a2), math.cos(a2), 0]),
                            np.array([-math.sin(a2), math.cos(a2), 0])]
                else: dirs = [np.array([0, 1.0, 0])]
                for k, (nb, o) in enumerate(kids):
                    d = dirs[k % len(dirs)]
                    pos[nb] = pos[cur] + d * target_len(atoms[cur]["el"], atoms[nb]["el"], o)
                    placed[nb] = True; azimuth_seed[nb] = math.atan2(d[1], d[0])
                    queue.append((nb, cur))
            else:
                u = unit(pos[parent] - pos[cur])       # 指向父原子
                e1, e2 = _frame(u)
                # 交错构象：子方向方位角相对父级错开
                base_az = azimuth_seed.get(cur, 0.0) + math.pi / 3
                m = len(kids)
                for k, (nb, o) in enumerate(kids):
                    if deg == 2 and order_sum[cur] >= 3:
                        d = -u
                    else:
                        az = base_az + 2 * math.pi * k / max(m, 1) if m > 1 else base_az
                        if atoms[cur]["aromatic"] or (deg == 3 and order_sum[cur] > 3):
                            # sp2 平面：两个子方向与父方向共面
                            az = base_az + (math.pi if k % 2 else 0)
                            d = unit(math.cos(ang) * u + math.sin(ang) *
                                     (math.cos(az) * e1 + math.sin(az) * e2))
                        else:
                            d = unit(math.cos(ang) * u + math.sin(ang) *
                                     (math.cos(az) * e1 + math.sin(az) * e2))
                    pos[nb] = pos[cur] + d * target_len(atoms[cur]["el"], atoms[nb]["el"], o)
                    placed[nb] = True; azimuth_seed[nb] = base_az + 2 * math.pi * k / max(m, 1)
                    queue.append((nb, cur))
        comp_offset += max(3.2, np.max(np.linalg.norm(pos, axis=1)) + 2.6)
    pos = _relax(atoms, bonds, adj, order_sum, pos, seed_key)
    pos -= pos.mean(axis=0)
    return pos

def _relax(atoms, bonds, adj, order_sum, pos, seed_key, iters=420):
    n = len(atoms)
    if n <= 2: return pos
    rng = np.random.default_rng(int(hashlib.md5(seed_key.encode()).hexdigest()[:8], 16))
    pos = pos + rng.normal(0, 0.02, pos.shape)
    bond_target = {(a, b): target_len(atoms[a]["el"], atoms[b]["el"], o) for a, b, o in bonds}
    angle_pairs = []
    for c in range(n):
        nbs = [nb for nb, _ in adj[c]]
        ang = math.radians(_ideal_angle(atoms[c]["el"], len(nbs), order_sum[c],
                                        atoms[c]["aromatic"]))
        for x in range(len(nbs)):
            for y in range(x + 1, len(nbs)):
                la = bond_target.get((c, nbs[x])) or bond_target.get((nbs[x], c))
                lb = bond_target.get((c, nbs[y])) or bond_target.get((nbs[y], c))
                d = math.sqrt(la**2 + lb**2 - 2 * la * lb * math.cos(ang))
                angle_pairs.append((nbs[x], nbs[y], d))
    bonded = {frozenset((a, b)) for a, b, _ in bonds}
    near = {frozenset((x, y)) for x, y, _ in angle_pairs}
    radii = np.array([ELEMENTS[a["el"]][4] for a in atoms])
    lr = 0.012
    for it in range(iters):
        grad = np.zeros_like(pos)
        for (a, b), t in bond_target.items():
            d = pos[a] - pos[b]; dist = max(np.linalg.norm(d), 1e-6)
            f = 26.0 * (dist - t) / dist * d
            grad[a] -= f; grad[b] += f
        for a, b, t in angle_pairs:
            d = pos[a] - pos[b]; dist = max(np.linalg.norm(d), 1e-6)
            f = 7.0 * (dist - t) / dist * d
            grad[a] -= f; grad[b] += f
        # 非键排斥（向量化）
        diff = pos[:, None, :] - pos[None, :, :]
        dist = np.linalg.norm(diff, axis=2) + np.eye(n)
        d0 = (radii[:, None] + radii[None, :]) * 1.55
        mask = dist < d0
        for a, b in bonded | near: mask[a, b] = mask[b, a] = False
        np.fill_diagonal(mask, False)
        w = np.where(mask, 3.2 * (d0 - dist) / np.maximum(dist, 1e-6), 0.0)
        grad += np.einsum("ij,ijk->ik", w, diff)
        step = lr * (1 - it / iters * 0.75)
        pos += np.clip(grad, -2.5, 2.5) * step
    return pos

def struct_from_smiles(smi, kind, geometry, basis, note="", angle="", hybrid="",
                       seed="x", coord_bonds=(), length_ctx=""):
    atoms, bonds = parse_smiles(smi)
    pos = embed(atoms, bonds, seed)
    st = Struct(kind, geometry, basis, note, angle, hybrid)
    for at, p in zip(atoms, pos):
        st.atom(at["el"], p, formal=at["formal"])
    st.transfer = ("原子间以共用电子对结合（共价键）；共用电子视角显示每条键的共用电子对与孤对电子，"
                   "极性键的电子对偏向电负性大的原子。")
    coord_set = {frozenset(c) for c in coord_bonds}
    for a, b, o in bonds:
        kind_b = "delocalized" if o == 1.5 else "covalent"
        cf = None
        if frozenset((a, b)) in coord_set:
            kind_b = "coordinate"
            cf = a if atoms[a]["el"] in ("N", "O", "C", "Cl", "S") else b
        st.bond(a, b, o, kind_b, cf,
                known_length(atoms[a]["el"], atoms[b]["el"], o, length_ctx))
    return st

# ---------- 单质 ----------
METAL_PACKING = {  # 室温常见堆积（教材口径）；"示意"为复杂结构简化标注
 "Li":"bcc","Na":"bcc","K":"bcc","Rb":"bcc","Cs":"bcc","Ba":"bcc","Fe":"bcc",
 "V":"bcc","Cr":"bcc","W":"bcc","Mo":"bcc",
 "Al":"fcc","Cu":"fcc","Ag":"fcc","Ca":"fcc","Sr":"fcc","Ni":"fcc","Au":"fcc",
 "Pt":"fcc","Pb":"fcc",
 "Mg":"hcp","Zn":"hcp","Be":"hcp","Ti":"hcp","Co":"hcp","Cd":"hcp",
 "Hg":"示意","Mn":"示意","Ga":"示意","Sn":"示意","Bi":"示意",
}
def metal_struct(el, name):
    pack = METAL_PACKING[el]
    labels = {"bcc":("体心立方堆积（bcc）","配位数 8","晶胞含 2 个原子（8×1/8+1）"),
              "fcc":("面心立方堆积（fcc）","配位数 12","晶胞含 4 个原子（8×1/8+6×1/2）"),
              "hcp":("六方最密堆积（hcp）","配位数 12","ABAB…层状堆积，六棱柱晶胞含 6 个原子"),
              "示意":("金属晶体堆积（结构示意）","配位数见注","真实晶胞较复杂，此处以近密堆积片段示意金属键与自由电子")}
    geo, ang, note = labels[pack]
    st = Struct("金属晶体", geo, f"{name}的金属键模型：金属阳离子与自由电子海；堆积方式为教材常见结构",
                note + "。金属键无方向性、无饱和性，自由电子在整块晶体中离域运动。",
                ang, "—", schematic=(pack == "示意"),
                transfer="金属原子失去价电子形成阳离子，价电子成为整块晶体共用的自由电子海（电子气），靠静电作用把阳离子黏合在一起。")
    a = 2.9
    if pack == "bcc":
        pts = [(x, y, z) for x in (-a/2, a/2) for y in (-a/2, a/2) for z in (-a/2, a/2)] + [(0, 0, 0)]
    elif pack == "fcc":
        pts = [(x, y, z) for x in (-a/2, a/2) for y in (-a/2, a/2) for z in (-a/2, a/2)]
        pts += [(0, 0, a/2), (0, 0, -a/2), (0, a/2, 0), (0, -a/2, 0), (a/2, 0, 0), (-a/2, 0, 0)]
    elif pack == "hcp":
        pts = []
        for layer, z in enumerate((-1.25, 0.0, 1.25)):
            off = 0.0 if layer % 2 == 0 else math.pi / 6
            r = 1.5 if layer % 2 == 0 else 1.42
            for k in range(6):
                t = off + k * math.pi / 3
                pts.append((r * math.cos(t), r * math.sin(t), z))
            pts.append((0, 0, z))
    else:
        pts = [(x, y, z) for x in (-a/2, a/2) for y in (-a/2, a/2) for z in (-a/2, a/2)]
        pts += [(0, 0, a/2), (0, 0, -a/2), (0, a/2, 0), (0, -a/2, 0), (a/2, 0, 0), (-a/2, 0, 0), (0, 0, 0)]
    for p in pts: st.atom(el, p, label=el + "⁺" if False else "")
    for i in range(len(pts)):
        for j in range(i + 1, len(pts)):
            d = np.linalg.norm(np.array(pts[i]) - np.array(pts[j]))
            if d < 2.65: st.bond(i, j, 0, "metallic")
    return st

def diatomic(el, order, name, note):
    st = Struct("共价分子", "直线形双原子分子", "VSEPR/价键理论：两原子以共用电子对结合",
                note, "—", "—", schematic=False,
                transfer=f"两个{ ELEMENTS[el][1] }原子各提供电子形成 {order} 对共用电子对"
                         f"（{'单' if order==1 else '双' if order==2 else '叁'}键），无电子转移。")
    d = target_len(el, el, order)
    st.atom(el, (-d/2, 0, 0)); st.atom(el, (d/2, 0, 0))
    st.bond(0, 1, order, "covalent", length=known_length(el, el, order, "diatomic"))
    return st

def ring_atoms(st, el, n, radius, zfunc, order=1, kind="covalent"):
    base = len(st.atoms)
    for k in range(n):
        t = 2 * math.pi * k / n
        st.atom(el, (radius * math.cos(t), radius * math.sin(t), zfunc(k)))
    for k in range(n): st.bond(base + k, base + (k + 1) % n, order, kind)
    return base

def honeycomb(st, el, layers, spacing=1.42, layer_gap=1.55, order=1.33, nx=3, ny=2):
    """石墨/石墨烯蜂窝层片段。"""
    a1 = np.array([spacing * 1.5, spacing * math.sqrt(3)/2, 0])
    a2 = np.array([spacing * 1.5, -spacing * math.sqrt(3)/2, 0])
    for layer in range(layers):
        z = (layer - (layers - 1) / 2) * layer_gap
        shift = np.array([spacing * 0.5, spacing * math.sqrt(3)/6, 0]) if layer % 2 else np.zeros(3)
        pts = []
        for i in range(nx):
            for j in range(ny):
                for basis in (np.zeros(3), np.array([spacing, 0, 0])):
                    p = i * a1 + j * a2 + basis + shift + np.array([0, 0, z])
                    pts.append(p)
        pts = [p - np.mean(pts, axis=0) + np.array([0, 0, z]) for p in pts]
        base = len(st.atoms)
        for p in pts: st.atom(el, p)
        for i in range(len(pts)):
            for j in range(i + 1, len(pts)):
                if abs(np.linalg.norm(pts[i] - pts[j]) - spacing) < 0.12:
                    st.bond(base + i, base + j, order, "delocalized")

def diamond_fragment(st, el, scale=1.55):
    pts, seen = [], set()
    for i in range(-1, 2):
        for j in range(-1, 2):
            for k in range(-1, 2):
                for basis in [(0,0,0), (0.25,0.25,0.25)]:
                    p = tuple(round((c + b) * 2 * scale, 3) for c, b in zip((i, j, k), basis))
                    if max(abs(x) for x in p) <= 2.6 and p not in seen:
                        seen.add(p); pts.append(np.array(p))
    base = len(st.atoms)
    for p in pts: st.atom(el, p)
    d0 = scale * math.sqrt(3) / 2
    for i in range(len(pts)):
        for j in range(i + 1, len(pts)):
            if abs(np.linalg.norm(pts[i] - pts[j]) - d0) < 0.15:
                st.bond(base + i, base + j, 1, "covalent")
    return len(pts)

def c60_struct():
    phi = (1 + math.sqrt(5)) / 2
    verts = set()
    def add(p):
        for s1 in (1, -1):
            for s2 in (1, -1):
                for s3 in (1, -1):
                    q = tuple(round(x, 4) for x in (s1*p[0], s2*p[1], s3*p[2]))
                    verts.add(q)
    for p in [(0, 1, 3*phi), (1, 2+phi, 2*phi), (2, 1+2*phi, phi)]:
        add(p); add((p[1], p[2], p[0])); add((p[2], p[0], p[1]))
    pts = [np.array(v) for v in sorted(verts)]
    assert len(pts) == 60, len(pts)
    scale = 2.55 / max(np.linalg.norm(p) for p in pts)
    pts = [p * scale for p in pts]
    st = Struct("共价分子（同素异形体）", "截角二十面体笼状分子（12 个五边形 + 20 个六边形）",
                "C₆₀ 特征结构：每个碳 sp² 杂化，与 3 个碳相连，笼面为离域大 π 键",
                "足球状笼形分子，属分子晶体；每个碳原子只连 3 个碳，剩余 p 电子形成球面离域 π 键。",
                "五边形内角 108°、六边形内角 120°（笼面弯曲）", "C: sp²", schematic=False,
                transfer="每个碳提供 3 个电子形成 σ 键骨架，1 个 p 电子进入球面离域大 π 键。")
    for p in pts: st.atom("C", p)
    ds = sorted(np.linalg.norm(pts[i] - pts[j]) for i in range(60) for j in range(i+1, 60))
    cut = ds[89] * 1.12
    for i in range(60):
        for j in range(i + 1, 60):
            if np.linalg.norm(pts[i] - pts[j]) <= cut:
                st.bond(i, j, 1.33, "delocalized")
    return st

def single_struct(cmp_):
    cid, formula, name = cmp_["id"], plain(cmp_["formula"]), cmp_["name"]
    el = re.match(r"[A-Z][a-z]?", formula).group(0)
    if cmp_.get("subgroup") == "稀有气体":
        lone = 1 if el == "He" else 4
        st = Struct("单原子分子", "单原子（无化学键）", "稀有气体原子最外层已达稳定结构（He 2 电子、其余 8 电子）",
                    "稀有气体由单原子构成，分子间只有范德华力；共用电子视角显示其孤对电子（电子云）。",
                    "—", "—", schematic=False,
                    transfer="原子最外层电子已满，不形成共用电子对，也不发生电子转移。")
        st.atom(el, (0, 0, 0), lone=lone)
        return st
    if formula in ("H2","O2","N2","Cl2","Br2","I2","F2"):
        order = {"H2":1,"O2":2,"N2":3,"Cl2":1,"Br2":1,"I2":1,"F2":1}[formula]
        notes = {"H2":"H—H 单键，键能大；每个氢达到 2 电子稳定结构。",
                 "O2":"O=O 双键（价键模型）；每个氧保留 2 对孤电子对。真实 O₂ 还有 2 个单电子（顺磁性），价键模型未画出。",
                 "N2":"N≡N 叁键键能很大，是氮气化学性质稳定的根本原因；每个氮保留 1 对孤电子对。",
                 "Cl2":"Cl—Cl 单键，每个氯保留 3 对孤电子对。",
                 "Br2":"Br—Br 单键，每个溴保留 3 对孤电子对；常温液态靠范德华力凝聚。",
                 "I2":"I—I 单键，每个碘保留 3 对孤电子对；易升华，分子间范德华力较强。",
                 "F2":"F—F 单键，每个氟保留 3 对孤电子对；孤对排斥使 F—F 键较弱、F₂ 氧化性极强。"}
        return diatomic(el, order, name, notes[formula])
    if cid == "cmp-0025":  # O3
        return struct_from_smiles("O=[O+][O-]", "共价分子", "V形（弯曲形）",
            "VSEPR：中心氧 sp² 杂化，1 对孤电子对使分子呈 V 形；两条 O—O 键等同（共振）",
            "臭氧是极性分子，氧化性强于氧气；键长介于单、双键之间。", "约 116.8°", "中心 O: sp²",
            seed=cid, length_ctx="")
    if cid in ("cmp-0007", "cmp-0369"):  # S8
        mono = cid == "cmp-0369"
        st = Struct("共价分子", "S₈ 皇冠形环状分子" + ("（单斜硫中 S₈ 环的堆积不同）" if mono else ""),
            "硫单质由 S₈ 环状分子构成（每个硫以 2 条单键连相邻硫，保留 2 对孤电子对）",
            ("单斜硫与斜方硫同为 S₈ 环，区别在环在晶体中的堆积方式；此处以两个错位 S₈ 环示意堆积差异。"
             if mono else "斜方硫由 S₈ 皇冠形环堆积成晶体，属分子晶体。"),
            "S—S—S 约 108°", "S: sp³（近似）", schematic=mono,
            transfer="每个硫各提供 1 个电子与相邻硫形成共用电子对（S—S 单键），自身保留 2 对孤电子对。")
        ring_atoms(st, "S", 8, 1.85, lambda k: 0.42 if k % 2 else -0.42)
        if mono:
            base = len(st.atoms)
            for k in range(8):
                t = 2 * math.pi * k / 8 + 0.4
                st.atom("S", (1.85 * math.cos(t), 1.85 * math.sin(t), 2.1 + (0.42 if k % 2 else -0.42)))
            for k in range(8): st.bond(base + k, base + (k + 1) % 8, 1)
            for a in st.atoms: a["pos"] = a["pos"] - np.array([0, 0, 1.05])
        return st
    if cid == "cmp-0008":  # P4
        st = Struct("共价分子", "正四面体形 P₄ 分子", "白磷由 P₄ 分子构成：4 个磷占四面体顶点，6 条 P—P 单键",
            "键角 60° 使 P—P 键张力大，白磷活泼、易自燃；每个磷保留 1 对孤电子对。",
            "60°", "P: sp³（近似，键弯曲）", schematic=False,
            transfer="每个磷与另外 3 个磷各共用 1 对电子，自身保留 1 对孤电子对。")
        for d in TETRA: st.atom("P", d * 1.32)
        for i in range(4):
            for j in range(i + 1, 4): st.bond(i, j, 1)
        return st
    if cid == "cmp-0009":  # 红磷
        st = Struct("共价晶体（链状结构示意）", "P₄ 四面体开环连成的链状/网状结构（片段）",
            "红磷是 P₄ 四面体开环后彼此连接的链状高分子结构，此处为结构示意片段",
            "红磷无独立小分子，稳定性高于白磷；片段中每个磷仍以 3 条单键连接、保留 1 对孤电子对。",
            "约 100°（示意）", "P: sp³（近似）", schematic=True, fragment="链状片段（聚合结构省略）",
            transfer="磷原子间以共用电子对（P—P 单键）连成链，每个磷保留 1 对孤电子对。")
        pts = []
        for i in range(9):
            pts.append(np.array([i * 1.25 - 5.0, 0.75 * math.sin(i * 1.9), 0.75 * math.cos(i * 1.9)]))
        for p in pts: st.atom("P", p)
        for i in range(8): st.bond(i, i + 1, 1)
        for i in (1, 4, 7):
            idx = st.atom("P", pts[i] + np.array([0.3, 1.55, 0.4]))
            st.bond(i, idx, 1)
        return st
    if cid == "cmp-0370":  # 黑磷
        st = Struct("层状共价晶体（同素异形体）", "褶皱蜂窝层（扶手椅形褶皱）",
            "黑磷特征结构：每个磷 sp³ 与 3 个磷相连成褶皱层，层间范德华力",
            "黑磷是磷最稳定的同素异形体，层状半导体；每个磷保留 1 对孤电子对，褶皱使层有各向异性。",
            "约 96°~102°", "P: sp³", schematic=True, fragment="双层片段",
            transfer="层内磷以共用电子对相连，每个磷保留 1 对孤电子对；层间无共用电子对。")
        for layer in range(2):
            base = len(st.atoms); pts = []
            for i in range(4):
                for j in range(3):
                    x, y = i * 1.35 - 2.0, j * 1.5 - 1.5
                    z = (0.55 if (i + j) % 2 else -0.55) + layer * 1.9 - 0.95
                    pts.append(np.array([x, y, z]))
            for p in pts: st.atom("P", p)
            for i in range(len(pts)):
                for j in range(i + 1, len(pts)):
                    if np.linalg.norm(pts[i] - pts[j]) < 1.95: st.bond(base + i, base + j, 1)
        return st
    if cid == "cmp-0010":  # 金刚石
        st = Struct("共价晶体", "四面体三维网络（金刚石型）", "每个碳 sp³ 与 4 个碳以单键相连，无限延伸成三维网络",
            "金刚石硬度大、熔点高、不导电；化学式 C 表示原子个数比，无独立分子。",
            "109°28′", "C: sp³", schematic=False, fragment="网络片段（无限延伸）",
            transfer="每个碳的 4 个价电子全部与相邻碳形成共用电子对，无孤对、无自由电子。")
        diamond_fragment(st, "C"); return st
    if cid == "cmp-0011":  # 石墨
        st = Struct("层状晶体（混合型）", "层状六边形蜂窝（双层片段）",
            "石墨：层内碳 sp² 以 σ 键成六边形网，剩余 p 电子形成层内离域大 π 键；层间范德华力",
            "层内大 π 键的电子可自由移动故导电；层间易滑动故质软、有润滑性。",
            "120°", "C: sp²", schematic=False, fragment="双层片段",
            transfer="每个碳 3 个电子成 σ 键，1 个 p 电子进入层内离域大 π 键（共用电子视角以离域键呈现）。")
        honeycomb(st, "C", 2); return st
    if cid == "cmp-0372":  # 石墨烯
        st = Struct("层状晶体（同素异形体）", "单层蜂窝六边形网",
            "石墨烯是单层石墨：碳 sp² 六边形网 + 离域大 π 键",
            "单原子层厚度，导电、导热极佳，强度高。", "120°", "C: sp²",
            schematic=False, fragment="单层片段",
            transfer="每个碳 3 个 σ 键 + 1 个 p 电子离域大 π 键。")
        honeycomb(st, "C", 1, nx=4, ny=3); return st
    if cid == "cmp-0371": return c60_struct()
    if cid == "cmp-0373":  # 无定形碳
        rng = np.random.default_rng(7)
        st = Struct("共价固体（结构示意）", "无序 sp²/sp³ 混合网络（示意）",
            "无定形碳（炭黑/焦炭等）无长程有序结构，以无序碳网络示意，不代表确定晶胞",
            "含石墨微晶与无序碳，吸附性强；此处仅示意碳原子以共价键无序连接。",
            "混合（示意）", "C: sp²/sp³ 混合", schematic=True, fragment="无序网络片段",
            transfer="碳原子间以共用电子对无序连接，部分电子离域。")
        pts = []
        while len(pts) < 26:
            p = rng.normal(0, 1.55, 3)
            if all(np.linalg.norm(p - q) > 1.25 for q in pts): pts.append(p)
        for p in pts: st.atom("C", p)
        deg = [0.0] * 26
        pairs = sorted(((np.linalg.norm(pts[i] - pts[j]), i, j)
                        for i in range(26) for j in range(i + 1, 26)))
        for d, i, j in pairs:
            if d > 2.05: break
            order = 1.33 if (i + j) % 3 == 0 else 1
            if deg[i] + order <= 4.01 and deg[j] + order <= 4.01:
                st.bond(i, j, order, "delocalized" if order > 1 else "covalent")
                deg[i] += order; deg[j] += order
        return st
    if el in ("Si", "Ge"):
        st = Struct("共价晶体", "金刚石型四面体网络", f"{name}与金刚石同构：每个原子 sp³ 与 4 个同种原子单键相连",
            "半导体材料，化学式表示原子个数比。", "109°28′", f"{el}: sp³",
            schematic=False, fragment="网络片段（无限延伸）",
            transfer="每个原子 4 个价电子全部形成共用电子对。")
        diamond_fragment(st, el, 1.62); return st
    if el == "B":
        st = Struct("共价晶体（结构示意）", "B₁₂ 二十面体单元（示意）",
            "硼单质以 B₁₂ 二十面体为基本单元彼此连接，此处只画一个二十面体单元示意",
            "硼为缺电子元素，成键含多中心键，高中阶段以二十面体单元认识其结构即可。",
            "—", "—", schematic=True, fragment="B₁₂ 单元（单元间连接省略）",
            transfer="硼价电子少，单元内含多中心共用电子键（超出高中价键模型，此处以键连示意）。")
        phi = (1 + math.sqrt(5)) / 2
        verts = []
        for s1 in (1, -1):
            for s2 in (1, -1):
                verts += [(0, s1, s2 * phi), (s1, s2 * phi, 0), (s1 * phi, 0, s2)]
        pts = [unit(v) * 1.75 for v in verts]
        for p in pts: st.atom("B", p)
        for i in range(12):
            for j in range(i + 1, 12):
                if np.linalg.norm(pts[i] - pts[j]) < 2.0: st.bond(i, j, 0.6, "delocalized")
        return st
    if el in ("As", "Sb", "Bi"):
        st = Struct("层状晶体（结构示意）", "褶皱层状结构（片段）",
            f"{name}为层状结构：层内每个原子与 3 个同种原子共价相连并保留 1 对孤电子对，层间作用较弱",
            "灰砷/锑/铋呈层状，导电性介于金属与非金属之间（半金属）。",
            "约 95°（示意）", f"{el}: sp³（近似）", schematic=True, fragment="双层片段",
            transfer="层内以共用电子对相连，每个原子保留 1 对孤电子对。")
        for layer in range(2):
            base = len(st.atoms); pts = []
            for i in range(4):
                for j in range(3):
                    pts.append(np.array([i * 1.5 - 2.25, j * 1.6 - 1.6,
                                         (0.5 if (i + j) % 2 else -0.5) + layer * 2.0 - 1.0]))
            for p in pts: st.atom(el, p)
            for i in range(len(pts)):
                for j in range(i + 1, len(pts)):
                    if np.linalg.norm(pts[i] - pts[j]) < 2.15: st.bond(base + i, base + j, 1)
        return st
    if el in ("Se", "Te"):
        st = Struct("共价晶体（链状）", "螺旋链状结构（片段）",
            f"{name}由螺旋长链构成：每个原子以 2 条单键连相邻原子，保留 2 对孤电子对，链间范德华力",
            "硒/碲为半导体，链状结构决定其光电性质。", "约 103°", f"{el}: sp³（近似）",
            schematic=True, fragment="双链片段",
            transfer="链内以共用电子对相连，每个原子保留 2 对孤电子对。")
        for chain in range(2):
            base = len(st.atoms)
            for i in range(9):
                t = i * 2.2
                st.atom(el, (1.05 * math.cos(t) + chain * 2.9 - 1.45,
                             1.05 * math.sin(t), i * 0.78 - 3.1))
            for i in range(8): st.bond(base + i, base + i + 1, 1)
        return st
    if ELEMENTS[el][6]: return metal_struct(el, name)
    raise ValueError(f"单质未路由: {cid} {formula} {name}")

# ---------- 离子单元（多原子离子内部共价结构） ----------
# 单元 = (标签, 电荷, 构型说明, 原子表[(el,坐标,形式电荷)], 键表[(a,b,级,型,配位供体)])
def _unit(center, center_formal, ligands, dirs, dist=1.45):
    atoms = [(center, (0, 0, 0), center_formal)]
    bonds = []
    for (el, order, formal, extra), d in zip(ligands, dirs):
        idx = len(atoms)
        atoms.append((el, tuple(np.array(d, float) * dist), formal))
        bonds.append((0, idx, order, "covalent", None))
        if extra:  # 配体上再挂 H（OH/HCO3 等）
            hpos = np.array(d, float) * (dist + 0.92) + np.array([0.35, 0.35, 0])
            atoms.append(("H", tuple(hpos), 0))
            bonds.append((idx, len(atoms) - 1, 1, "covalent", None))
    return atoms, bonds

def ion_unit(key):
    """返回 (label, charge, geometry, atoms, bonds)。"""
    L = lambda el, o, f, x=False: (el, o, f, x)
    if key == "NH4": a, b = _unit("N", 1, [L("H",1,0)]*4, TETRA, 1.02)
    elif key == "OH": a, b = [("O",(0,0.4,0),-1),("H",(0,-0.55,0),0)], [(0,1,1,"covalent",None)]
    elif key == "SO4": a, b = _unit("S", 0, [L("O",2,0),L("O",2,0),L("O",1,-1),L("O",1,-1)], TETRA, 1.47)
    elif key == "SO3": a, b = _unit("S", 1, [L("O",2,0),L("O",1,-1),L("O",1,-1)],
                                    [unit(v) for v in [(0,1,0.35),(-0.9,-0.5,0.35),(0.9,-0.5,0.35)]], 1.45)
    elif key == "S2O3":
        a, b = _unit("S", 0, [L("O",2,0),L("O",1,-1),L("O",1,-1)], TETRA[:3], 1.47)
        a.append(("S", tuple(TETRA[3] * 1.95), -1)); b.append((0, 4, 1, "covalent", None))
    elif key == "NO3": a, b = _unit("N", 1, [L("O",2,0),L("O",1,-1),L("O",1,-1)], TRIG, 1.28)
    elif key == "NO2": a, b = _unit("N", 1, [L("O",2,0),L("O",1,-1)],
                                    [unit(v) for v in [(-0.85,0.5,0),(0.85,0.5,0)]], 1.25)
    elif key == "CO3": a, b = _unit("C", 0, [L("O",2,0),L("O",1,-1),L("O",1,-1)], TRIG, 1.30)
    elif key == "HCO3": a, b = _unit("C", 0, [L("O",2,0),L("O",1,-1),L("O",1,0,True)], TRIG, 1.30)
    elif key == "PO4": a, b = _unit("P", 0, [L("O",2,0),L("O",1,-1),L("O",1,-1),L("O",1,-1)], TETRA, 1.54)
    elif key == "HPO4": a, b = _unit("P", 0, [L("O",2,0),L("O",1,-1),L("O",1,-1),L("O",1,0,True)], TETRA, 1.54)
    elif key == "H2PO4": a, b = _unit("P", 0, [L("O",2,0),L("O",1,-1),L("O",1,0,True),L("O",1,0,True)], TETRA, 1.54)
    elif key == "ClO": a, b = [("Cl",(0,0.55,0),0),("O",(0,-0.65,0),-1)], [(0,1,1,"covalent",None)]
    elif key == "ClO3": a, b = _unit("Cl", 2, [L("O",2,0),L("O",2,0),L("O",1,-1)],
                                     [unit(v) for v in [(0,1,0.4),(-0.9,-0.5,0.4),(0.9,-0.5,0.4)]], 1.45)
    elif key == "ClO4": a, b = _unit("Cl", 3, [L("O",2,0),L("O",2,0),L("O",2,0),L("O",1,-1)], TETRA, 1.44)
    elif key == "IO3": a, b = _unit("I", 2, [L("O",2,0),L("O",2,0),L("O",1,-1)],
                                    [unit(v) for v in [(0,1,0.4),(-0.9,-0.5,0.4),(0.9,-0.5,0.4)]], 1.75)
    elif key == "MnO4": a, b = _unit("Mn", 0, [L("O",2,0)]*4, TETRA, 1.62)
    elif key == "FeO4": a, b = _unit("Fe", 0, [L("O",2,0)]*4, TETRA, 1.65)
    elif key == "CrO4": a, b = _unit("Cr", 0, [L("O",2,0),L("O",2,0),L("O",1,-1),L("O",1,-1)], TETRA, 1.65)
    elif key == "Cr2O7":
        a1, b1 = _unit("Cr", 0, [L("O",2,0),L("O",2,0),L("O",1,-1)], TETRA[:3], 1.62)
        a = [(el, tuple(np.array(p) + [-1.35, 0, 0]), f) for el, p, f in a1]
        a.append(("O", (0, 0.35, 0), 0))
        a2, b2 = _unit("Cr", 0, [L("O",2,0),L("O",2,0),L("O",1,-1)],
                       [unit(v) for v in [(0.6,0.8,0.6),(0.6,-0.8,-0.6),(1.2,0.1,0.2)]], 1.62)
        off = len(a)
        a += [(el, tuple(np.array(p) + [1.35, 0, 0]), f) for el, p, f in a2]
        b = list(b1) + [(0, 4, 1, "covalent", None), (off, 4, 1, "covalent", None)] + \
            [(off + x, off + y, o, k, c) for x, y, o, k, c in b2]
    elif key == "CN": a, b = [("C",(-0.55,0,0),-1),("N",(0.6,0,0),0)], [(0,1,3,"covalent",None)]
    elif key == "SCN":
        a = [("S",(-1.55,0,0),-1),("C",(-0.1,0,0),0),("N",(1.05,0,0),0)]
        b = [(0,1,1,"covalent",None),(1,2,3,"covalent",None)]
    elif key == "AlO2": a, b = _unit("Al", 1, [L("O",2,0),L("O",1,-1)],
                                     [np.array([-1,0,0.]), np.array([1,0,0.])], 1.65)
    elif key == "SiO3": a, b = _unit("Si", 0, [L("O",2,0),L("O",1,-1),L("O",1,-1)], TRIG, 1.62)
    elif key == "BO2": a, b = _unit("B", 0, [L("O",2,0),L("O",1,-1)],
                                    [np.array([-1,0,0.]), np.array([1,0,0.])], 1.35)
    elif key == "HSO4": a, b = _unit("S", 0, [L("O",2,0),L("O",2,0),L("O",1,-1),L("O",1,0,True)], TETRA, 1.47)
    elif key == "HSO3": a, b = _unit("S", 1, [L("O",2,0),L("O",1,-1),L("O",1,0,True)],
                                     [unit(v) for v in [(0,1,0.35),(-0.9,-0.5,0.35),(0.9,-0.5,0.35)]], 1.45)
    elif key == "WO4": a, b = _unit("W", 0, [L("O",2,0),L("O",2,0),L("O",1,-1),L("O",1,-1)], TETRA, 1.78)
    elif key == "MoO4": a, b = _unit("Mo", 0, [L("O",2,0),L("O",2,0),L("O",1,-1),L("O",1,-1)], TETRA, 1.76)
    elif key == "O2_peroxide": a, b = [("O",(-0.72,0,0),-1),("O",(0.72,0,0),-1)], [(0,1,1,"covalent",None)]
    elif key == "O2_superoxide": a, b = [("O",(-0.64,0,0),0),("O",(0.64,0,0),-1)], [(0,1,2,"covalent",None)]
    elif key == "C2_carbide": a, b = [("C",(-0.6,0,0),-1),("C",(0.6,0,0),-1)], [(0,1,3,"covalent",None)]
    elif key == "AlF6":
        a, b = _unit("Al", 3, [L("F",1,-1)]*6, OCTA, 1.85)
        b = [(x, y, 1, "coordinate", y) for x, y, o, k, c in b]
    elif key in ("FeCN6_3", "FeCN6_4"):
        a, b = [("Fe", (0,0,0), 3 if key.endswith("3") else 2)], []
        for d in OCTA:
            ci = len(a); a.append(("C", tuple(d * 1.92), -1))
            ni = len(a); a.append(("N", tuple(d * 3.05), 0))
            b += [(0, ci, 1, "coordinate", ci), (ci, ni, 3, "covalent", None)]
    elif key == "CuNH3_4":
        a, b = [("Cu", (0,0,0), 2)], []
        for d in SQUARE:
            ni = len(a); a.append(("N", tuple(d * 2.02), 0))
            b.append((0, ni, 1, "coordinate", ni))
            e1, e2 = _frame(d)
            for k in range(3):
                az = k * 2 * math.pi / 3
                hd = d * 0.36 + (math.cos(az) * e1 + math.sin(az) * e2) * 0.93
                hi = len(a)
                a.append(("H", tuple(d * 2.02 + hd * 1.0), 0))
                b.append((ni, hi, 1, "covalent", None))
    elif key == "CH3COO":
        a = [("C",(-1.15,0,0),0),("C",(0.25,0.25,0),0),("O",(0.95,1.05,0),0),("O",(0.95,-0.62,0),-1)]
        b = [(0,1,1,"covalent",None),(1,2,2,"covalent",None),(1,3,1,"covalent",None)]
        for hd in TETRA[:3]:
            hi = len(a); a.append(("H", tuple(np.array([-1.15,0,0]) + hd * 1.02), 0))
            b.append((0, hi, 1, "covalent", None))
    else: raise KeyError(key)
    meta = {
     "NH4":("NH₄⁺",1,"正四面体（1 条配位键来源）"),"OH":("OH⁻",-1,"直线形"),
     "SO4":("SO₄²⁻",-2,"正四面体"),"SO3":("SO₃²⁻",-2,"三角锥形（S 有 1 对孤电子对）"),
     "S2O3":("S₂O₃²⁻",-2,"四面体（1 个 O 被 S 取代）"),"NO3":("NO₃⁻",-1,"平面三角形"),
     "NO2":("NO₂⁻",-1,"V形（N 有 1 对孤电子对）"),"CO3":("CO₃²⁻",-2,"平面三角形"),
     "HCO3":("HCO₃⁻",-1,"平面三角形"),"PO4":("PO₄³⁻",-3,"正四面体"),
     "HPO4":("HPO₄²⁻",-2,"四面体"),"H2PO4":("H₂PO₄⁻",-1,"四面体"),
     "ClO":("ClO⁻",-1,"直线形"),"ClO3":("ClO₃⁻",-1,"三角锥形（Cl 有 1 对孤电子对）"),
     "ClO4":("ClO₄⁻",-1,"正四面体"),"IO3":("IO₃⁻",-1,"三角锥形"),
     "MnO4":("MnO₄⁻",-1,"正四面体"),"FeO4":("FeO₄²⁻",-2,"四面体"),
     "CrO4":("CrO₄²⁻",-2,"四面体"),"Cr2O7":("Cr₂O₇²⁻",-2,"两个 CrO₄ 四面体共用 1 个氧"),
     "CN":("CN⁻",-1,"直线形（C≡N 叁键）"),"SCN":("SCN⁻",-1,"直线形"),
     "AlO2":("AlO₂⁻",-1,"直线形（固体中为四面体网络简化）"),"SiO3":("SiO₃²⁻",-2,"硅氧四面体链单元简化"),
     "BO2":("BO₂⁻",-1,"直线形"),"HSO4":("HSO₄⁻",-1,"四面体"),"HSO3":("HSO₃⁻",-1,"三角锥形"),
     "WO4":("WO₄²⁻",-2,"四面体"),"MoO4":("MoO₄²⁻",-2,"四面体"),
     "O2_peroxide":("O₂²⁻（过氧根）",-2,"O—O 单键哑铃形"),"O2_superoxide":("O₂⁻（超氧根）",-1,"O=O 哑铃形"),
     "C2_carbide":("C₂²⁻（碳负离子）",-2,"C≡C 叁键哑铃形"),
     "AlF6":("AlF₆³⁻",-3,"正八面体（6 条配位键）"),
     "FeCN6_3":("Fe(CN)₆³⁻",-3,"正八面体（6 条配位键）"),"FeCN6_4":("Fe(CN)₆⁴⁻",-4,"正八面体（6 条配位键）"),
     "CuNH3_4":("Cu(NH₃)₄²⁺",2,"平面四边形（4 条配位键）"),
     "CH3COO":("CH₃COO⁻",-1,"羧酸根平面结构"),
    }[key]
    return meta[0], meta[1], meta[2], a, b

def _place_unit(st, key, center, rot=0.0):
    label, charge, geo, atoms, bonds = ion_unit(key)
    ca, sa = math.cos(rot), math.sin(rot)
    R = np.array([[ca, -sa, 0], [sa, ca, 0], [0, 0, 1.0]])
    base = len(st.atoms)
    for el, p, formal in atoms:
        st.atom(el, R @ np.array(p, float) + np.array(center, float), formal=formal)
    for a, b, o, k, cf in bonds:
        st.bond(base + a, base + b, o, k, None if cf is None else base + cf)
    return base  # 中心原子下标

ION_LABEL = {1:"⁺",2:"²⁺",3:"³⁺",4:"⁴⁺",-1:"⁻",-2:"²⁻",-3:"³⁻",-4:"⁴⁻"}
def ionic_struct(cation, ncat, anion, nanion, name, prototype="generic",
                 waters=0, extra_note="", cation_charge=None, anion_key=None):
    """cation: 元素符号或离子单元 key；anion: 元素符号或离子单元 key。"""
    cat_is_unit = cation in UNIT_KEYS
    an_is_unit = (anion_key or anion) in UNIT_KEYS
    if cat_is_unit:
        clabel, ccharge, cgeo, _, _ = ion_unit(cation)
    else:
        ccharge = cation_charge
        clabel = (cation + ION_LABEL[ccharge]) if ccharge else cation + "²⁺/³⁺（混合价）"
        cgeo = "单原子离子"
    if an_is_unit:
        alabel, acharge, ageo, _, _ = ion_unit(anion_key or anion)
    else:
        acharge = -2 if ccharge is None else -round(ccharge * ncat / nanion)
        alabel = anion + ION_LABEL[acharge]; ageo = "单原子离子"
    proto_text = {
        "nacl":"NaCl 型（面心立方晶胞，配位数 6:6）","cscl":"CsCl 型（配位数 8:8）",
        "zns":"闪锌矿型（配位数 4:4）","caf2":"萤石型（Ca²⁺ 配位 8、F⁻ 配位 4）",
        "antifluorite":"反萤石型（阳离子填四面体空隙）","rutile":"金红石型（阳离子八面体配位）",
        "corundum":"刚玉型（氧密堆积、阳离子填 2/3 八面体空隙）",
        "spinel":"尖晶石型（四面体+八面体空隙混合填充）","perovskite":"钙钛矿型（ABO₃）",
        "layered":"层状结构","generic":"离子堆积示意（交替排列，配位环境简化）",
    }[prototype]
    st = Struct("离子晶体", proto_text,
                f"由 {clabel} 与 {alabel} 按 {ncat}:{nanion} 个数比交替堆积；"
                + (f"{alabel} 内部为共价键（{ageo}），离子间为离子键。" if an_is_unit
                   else "离子间靠静电作用（离子键）结合，无独立分子。"),
                (extra_note or "离子键无方向性、无饱和性；熔融/溶于水时离子可自由移动而导电。")
                + (f" 含 {waters} 个结晶水（图中以水分子示意其配位/氢键位置）。" if waters else ""),
                "配位环境见构型", "—", schematic=(prototype == "generic"),
                ions=[dict(label=clabel, charge=ccharge, count=ncat),
                      dict(label=alabel, charge=acharge, count=nanion)],
                transfer=f"形成离子时电子由阳离子一侧转移到阴离子一侧：{clabel} 带正电荷、"
                         f"{alabel} 带 {acharge:+d} 电荷，总电荷守恒；共用电子视角显示阴离子得电子后的孤对电子与电荷标注。",
                fragment="晶胞/堆积片段（无限延伸）" if prototype != "generic" else "堆积示意片段")
    # 位置生成
    cat_pts, an_pts = [], []
    a = 2.55
    if prototype == "nacl" and ncat == nanion == 1:
        for x in (-a, 0, a):
            for y in (-a, 0, a):
                for z in (-a, 0, a):
                    (cat_pts if (round(x/a)+round(y/a)+round(z/a)) % 2 == 0 else an_pts).append((x, y, z))
    elif prototype == "cscl":
        cat_pts = [(0, 0, 0)]
        an_pts = [(x, y, z) for x in (-a, a) for y in (-a, a) for z in (-a, a)]
        cat_pts += [(x, y, z) for x in (-2*a, 2*a) for y in (0,) for z in (0,)]
    elif prototype == "caf2":
        cat_pts = [(x, y, z) for x in (-a, a) for y in (-a, a) for z in (-a, a)]
        cat_pts += [(0, 0, a), (0, 0, -a), (0, a, 0), (0, -a, 0), (a, 0, 0), (-a, 0, 0)]
        an_pts = [(x, y, z) for x in (-a/2, a/2) for y in (-a/2, a/2) for z in (-a/2, a/2)]
    elif prototype == "zns":
        an_pts = [(x, y, z) for x in (-a, a) for y in (-a, a) for z in (-a, a)]
        an_pts += [(0, 0, a), (0, 0, -a), (0, a, 0), (0, -a, 0), (a, 0, 0), (-a, 0, 0)]
        an_pts = [(x*0.82, y*0.82, z*0.82) for x, y, z in an_pts]
        cat_pts = [tuple(np.array(p) * a * 0.82) for p in
                   [(-0.5,-0.5,-0.5),(0.5,0.5,-0.5),(0.5,-0.5,0.5),(-0.5,0.5,0.5)]]
    elif prototype == "antifluorite":
        an_pts = [(x, y, z) for x in (-a, a) for y in (-a, a) for z in (-a, a)]
        an_pts += [(0, 0, a), (0, 0, -a), (0, a, 0), (0, -a, 0), (a, 0, 0), (-a, 0, 0)]
        cat_pts = [(x, y, z) for x in (-a/2, a/2) for y in (-a/2, a/2) for z in (-a/2, a/2)]
    elif prototype == "perovskite":
        cat_pts = [(x, y, z) for x in (-a, a) for y in (-a, a) for z in (-a, a)]  # Ba 角
        an_pts = [(0, 0, a), (0, 0, -a), (0, a, 0), (0, -a, 0), (a, 0, 0), (-a, 0, 0)]  # O 面心
        # Ti 体心用阳离子第二种——由调用方 extra 处理时改走 generic；此处占位后修正
        st._perovskite_center = True
    else:
        # 通用交替堆积：按化学计量比在网格上轮转放置，重复 1~2 个式量单元
        unit_size = (len(ion_unit(cation)[3]) if cat_is_unit else 1) * ncat + \
                    (len(ion_unit(anion_key or anion)[3]) if an_is_unit else 1) * nanion
        repeats = 2 if unit_size <= 22 else 1
        seq = []
        ci = ai = 0
        for _ in range(repeats * (ncat + nanion)):
            if ai >= repeats * nanion or (ci < repeats * ncat and ci / max(ncat,1) <= ai / max(nanion,1)):
                seq.append("c"); ci += 1
            else:
                seq.append("a"); ai += 1
        cols = math.ceil(math.sqrt(len(seq)))
        spacing = 3.1 if (cat_is_unit or an_is_unit) else 2.6
        for idx, who in enumerate(seq):
            layer, rem = divmod(idx, cols * 2)
            row, col = divmod(rem, cols)
            p = ((col - (cols-1)/2) * spacing, (row - 0.5) * spacing,
                 (layer - 0.5) * spacing * 0.92)
            (cat_pts if who == "c" else an_pts).append(p)
    cat_centers, an_centers = [], []
    mixed = None
    if ccharge is None and not cat_is_unit:
        total_needed = abs(acharge) * nanion * max(1, round(len(cat_pts) / max(ncat, 1)))
        base_q, rem = divmod(total_needed, len(cat_pts))
        mixed = [base_q + (1 if i < rem else 0) for i in range(len(cat_pts))]
    for i, p in enumerate(cat_pts):
        if cat_is_unit: cat_centers.append(_place_unit(st, cation, p, rot=i * 0.7))
        else:
            q = mixed[i] if mixed else ccharge
            cat_centers.append(st.atom(cation, p, charge=q,
                                       label=cation + ION_LABEL[q]))
    for i, p in enumerate(an_pts):
        if an_is_unit: an_centers.append(_place_unit(st, anion_key or anion, p, rot=i * 0.9 + 0.4))
        else:
            an_centers.append(st.atom(anion, p, charge=acharge, label=alabel))
    if getattr(st, "_perovskite_center", False):
        # BaTiO3：角 Ba、面心 O、体心 Ti
        ti = st.atom("Ti", (0, 0, 0), charge=4, label="Ti⁴⁺")
        cat_centers.append(ti)
        st.ions = [dict(label="Ba²⁺", charge=2, count=1), dict(label="Ti⁴⁺", charge=4, count=1),
                   dict(label="O²⁻", charge=-2, count=3)]
    # 离子接触（虚线示意静电作用，封顶）
    contacts = []
    for ci in cat_centers:
        for ai in an_centers:
            d = np.linalg.norm(st.atoms[ci]["pos"] - st.atoms[ai]["pos"])
            if d < 4.6: contacts.append((d, ci, ai))
    for d, ci, ai in sorted(contacts)[:110]:
        st.bond(ci, ai, 0, "ionic")
    # 结晶水
    for w in range(min(waters, 6)):
        ang = w * 2.4
        anchor = st.atoms[cat_centers[w % len(cat_centers)]]["pos"] if cat_centers else np.zeros(3)
        c = anchor + np.array([2.35 * math.cos(ang), 2.35 * math.sin(ang), 1.1 * ((w % 3) - 1)])
        oi = st.atom("O", c)
        for s in (-1, 1):
            hi = st.atom("H", c + np.array([0.72 * s, -0.55, 0.2 * s]))
            st.bond(oi, hi, 1)
        if cat_centers:
            nearest = min(cat_centers, key=lambda ci: np.linalg.norm(st.atoms[ci]["pos"] - c))
            st.bond(nearest, oi, 1, "coordinate", oi)
    if waters > 6:
        st.note += f"（图中示意其中 6 个结晶水，其余 {waters-6} 个省略显示。）"
    return st

UNIT_KEYS = {"NH4","OH","SO4","SO3","S2O3","NO3","NO2","CO3","HCO3","PO4","HPO4",
             "H2PO4","ClO","ClO3","ClO4","IO3","MnO4","FeO4","CrO4","Cr2O7","CN",
             "SCN","AlO2","SiO3","BO2","HSO4","HSO3","WO4","MoO4","O2_peroxide",
             "O2_superoxide","C2_carbide","AlF6","FeCN6_3","FeCN6_4","CuNH3_4","CH3COO"}

# ---------- 共价分子 SMILES 表（连接关系为化学事实；构象为模型松弛） ----------
# id: (SMILES, 构型, 依据/要点, 键角, 杂化)
SMILES = {
 # 无机共价分子/酸
 "cmp-0026":("O","V形（弯曲形）","VSEPR：O sp³，2 对孤电子对压缩键角；极性分子，分子间氢键","104.5°","O: sp³"),
 "cmp-0027":("OO","扭曲链状（书页形）","H—O—O—H 扭曲构象，每个 O 有 2 对孤电子对","H—O—O 约 94.8°","O: sp³"),
 "cmp-0028":("O=C=O","直线形","C sp 杂化，两个 C=O 双键；键有极性、分子非极性","180°","C: sp"),
 "cmp-0029":("[C-]#[O+]","直线形","C≡O 叁键（含 1 条配位键成分），形式电荷 C⁻/O⁺","—","C/O: sp"),
 "cmp-0030":("O=S=O","V形","S sp²，1 对孤电子对；两条 S=O 键等同（共振）","约 119°","S: sp²"),
 "cmp-0031":("O=S(=O)=O","平面三角形","S sp²，无孤电子对；单体平面三角形（固态为聚合体）","120°","S: sp²"),
 "cmp-0032":("O=[N][O]","V形","NO₂ 为奇电子分子，N 上有 1 个单电子；两条 N—O 键等同（共振）","约 134°","N: sp²"),
 "cmp-0033":("[N]=O","直线形双原子","NO 为奇电子分子，含 1 个单电子（图中以自由基点标注）","—","—"),
 "cmp-0045":("[Si]=O","双原子分子（气态）/固态聚合","SiO 气态为双原子分子，固态为无定形聚合体；此处画气态分子示意","—","—"),
 "cmp-0046":("O=P1(O)P2(O)OP(=O)(O)OP(=O)(O)O1","笼状 P₄O₁₀（经验式 P₂O₅）","五氧化二磷实际分子为 P₄O₁₀ 笼状结构：4 个 P 占四面体顶点，桥氧连接，端氧朝外","O—P—O 约 109°","P: sp³"),
 "cmp-0057":("N#[N+][O-]","直线形","N≡N⁺—O⁻ 共振杂化，直线形极性分子","180°","中心 N: sp"),
 "cmp-0058":("O=[N+]([O-])[N+](=O)[O-]","平面形（N—N 单键连接）","NO₂ 二聚体，两半平面共面，N—N 键较长较弱","O—N—O 约 135°","N: sp²"),
 "cmp-0059":("O=[N+]([O-])N=O","平面形","ON—NO₂ 结构，N—N 单键连接","—","N: sp²"),
 "cmp-0060":("O=[N+]([O-])O[N+](=O)[O-]","两个 NO₂ 经桥氧连接","O₂N—O—NO₂，桥氧 sp³ 近似","N—O—N 约 112°","N: sp²"),
 "cmp-0069":("Cl","直线形双原子","HCl 气体分子，极性共价键；溶于水电离为 H⁺ 与 Cl⁻（盐酸）","—","—"),
 "cmp-0070":("O=S(=O)(O)O","四面体（S 为中心）","硫酸分子：S sp³，2 条 S=O、2 条 S—OH；纯硫酸以分子存在","约 109°","S: sp³"),
 "cmp-0071":("O=[N+]([O-])O","平面三角形（N 为中心）","硝酸分子平面结构，N sp²","约 120°","N: sp²"),
 "cmp-0072":("O=C(O)O","平面三角形（C 为中心）","碳酸分子平面结构，易分解为 CO₂ 与 H₂O","约 120°","C: sp²"),
 "cmp-0073":("O=S(O)O","三角锥形（S 为中心）","亚硫酸分子：S 有 1 对孤电子对","约 106°","S: sp³"),
 "cmp-0074":("O=P(O)(O)O","四面体（P 为中心）","磷酸分子：1 条 P=O、3 条 P—OH，可电离出 3 个 H⁺","约 109°","P: sp³"),
 "cmp-0075":("F","直线形双原子","HF 分子极性强，分子间氢键缔合","—","—"),
 "cmp-0076":("OCl","V形（弯曲形）","次氯酸 H—O—Cl，O 有 2 对孤电子对","约 103°","O: sp³"),
 "cmp-0077":("O=NO","平面 V形","亚硝酸平面结构，N 有 1 对孤电子对","约 111°","N: sp²"),
 "cmp-0078":("O[Si](=O)O","四面体链单元（示意）","硅酸实际为硅氧四面体聚合的胶体/凝胶，H₂SiO₃ 为经验写法；此处画链单元示意","约 109°","Si: sp³"),
 "cmp-0079":("Br","直线形双原子","HBr 气体分子，极性共价键","—","—"),
 "cmp-0080":("I","直线形双原子","HI 气体分子，键较弱、易分解","—","—"),
 "cmp-0081":("O=Cl(=O)(=O)O","四面体（Cl 为中心）","高氯酸分子：3 条 Cl=O、1 条 Cl—OH，强氧化性酸","约 109°","Cl: sp³"),
 "cmp-0082":("O=Cl(=O)O","三角锥形（Cl 为中心）","氯酸分子：Cl 有 1 对孤电子对","约 106°","Cl: sp³"),
 "cmp-0083":("OB(O)O","平面三角形","硼酸平面分子，层间氢键；一元弱酸（结合 OH⁻）","120°","B: sp²"),
 "cmp-0084":("O=[Cr](=O)(O)O","四面体（Cr 为中心）","铬酸分子示意，水溶液中与重铬酸平衡","约 109°","Cr: sp³（示意）"),
 "cmp-0085":("O=[Mn](=O)(=O)O","四面体（Mn 为中心）","高锰酸分子示意，强氧化性","约 109°","Mn: sp³（示意）"),
 "cmp-0086":("S","V形（弯曲形）","H₂S：S 有 2 对孤电子对，键角小于水","约 92°","S: sp³（近似）"),
 "cmp-0087":("C#N","直线形","H—C≡N 叁键直线分子","180°","C/N: sp"),
 "cmp-0088":("O[Al]=O","链单元（示意）","偏铝酸实际为 AlOOH 等聚合体，HAlO₂ 为经验写法；此处画单元示意","—","Al: sp²（示意）"),
 "cmp-0234":("N","三角锥形","NH₃：N sp³，1 对孤电子对压缩键角；极性分子、氢键","107°","N: sp³"),
 "cmp-0235":("Cl","直线形双原子","氯化氢气体分子，极性共价键","—","—"),
 "cmp-0236":("P","三角锥形","PH₃：P 有 1 对孤电子对，键角明显小于氨","约 93.5°","P: sp³（近似）"),
 "cmp-0237":("[SiH4]","正四面体","SiH₄ 与甲烷等电子，正四面体","109°28′","Si: sp³"),
 "cmp-0238":("S=C=S","直线形","CS₂ 与 CO₂ 等电子，直线形非极性分子","180°","C: sp"),
 "cmp-0239":("O=[As]O[As]=O","笼状 As₄O₆ 单元简化","三氧化二砷实际为 As₄O₆ 笼状分子（经验式 As₂O₃），此处画 As—O—As 单元示意","—","As: sp³（近似）"),
 # 有机物
 "cmp-0167":("C","正四面体","甲烷 C sp³，4 条 C—H 单键","109°28′","C: sp³"),
 "cmp-0168":("C=C","平面形","乙烯 C sp²，C=C 含 1 个 σ 键和 1 个 π 键","约 120°","C: sp²"),
 "cmp-0169":("C#C","直线形","乙炔 C sp，C≡C 含 1 个 σ 键和 2 个 π 键","180°","C: sp"),
 "cmp-0170":("c1ccccc1","平面正六边形","苯环大 π 键，6 条 C—C 键等同（键级 1.5）","120°","C: sp²"),
 "cmp-0171":("Cc1ccccc1","苯环平面 + 甲基四面体","甲苯：苯环 sp²、甲基碳 sp³","环内 120°","环 C: sp²"),
 "cmp-0172":("CCO","链状（羟基）","乙醇：羟基 O 有 2 对孤电子对，分子间氢键","约 109°","C: sp³"),
 "cmp-0173":("CC(=O)O","平面羧基","乙酸羧基平面结构，二聚时形成氢键","约 120°","羧基 C: sp²"),
 "cmp-0174":("CC=O","平面醛基","乙醛醛基平面，C=O 双键","约 120°","醛基 C: sp²"),
 "cmp-0175":("C=O","平面三角形","甲醛平面分子","约 120°","C: sp²"),
 "cmp-0176":("Oc1ccccc1","苯环平面","苯酚：羟基与苯环共轭，酸性弱于碳酸","环内 120°","环 C: sp²"),
 "cmp-0177":("CCOC(C)=O","链状酯基","乙酸乙酯：酯基平面近似","约 120°（酯基）","酯基 C: sp²"),
 "cmp-0178":("OCC1OC(O)C(O)C(O)C1O","六元环（吡喃环，椅式近似）","葡萄糖环式结构（α/β 异构此处不区分），多羟基","约 109°","环 C: sp³"),
 "cmp-0179":("OCC1(O)OC(CO)C(O)C1O","五元环（呋喃环）","果糖环式结构，多羟基酮糖","约 109°","环 C: sp³"),
 "cmp-0180":("OCC1OC(OC2(CO)OC(CO)C(O)C2O)C(O)C(O)C1O","双环二糖","蔗糖：葡萄糖环与果糖环经糖苷键连接，无醛基","约 109°","C: sp³"),
 "cmp-0181":("OCC1OC(OC2C(O)C(O)C(O)OC2CO)C(O)C(O)C1O","双环二糖","麦芽糖：两葡萄糖环经糖苷键连接，保留半缩醛羟基","约 109°","C: sp³"),
 "cmp-0185":("OCC(O)CO","链状三羟基","甘油 3 个羟基，分子间氢键多、黏稠","约 109°","C: sp³"),
 "cmp-0186":("OCCO","链状二羟基","乙二醇 2 个羟基，防冻剂","约 109°","C: sp³"),
 "cmp-0187":("CO","链状（羟基）","甲醇羟基结构","约 109°","C: sp³"),
 "cmp-0188":("O=CO","平面羧基","甲酸兼有醛基与羧基性质","约 120°","C: sp²"),
 "cmp-0189":("O=C(O)C(=O)O","平面双羧基","草酸两羧基直接相连","约 120°","C: sp²"),
 "cmp-0190":("O=C(O)c1ccccc1","苯环 + 羧基平面","苯甲酸羧基与苯环共面","约 120°","C: sp²"),
 "cmp-0191":("O=C(O)c1ccccc1O","苯环 + 羧基/酚羟基","水杨酸分子内氢键","约 120°","C: sp²"),
 "cmp-0192":("CC(=O)Oc1ccccc1C(=O)O","苯环 + 酯基/羧基","阿司匹林：乙酰氧基与羧基邻位","约 120°","C: sp²"),
 "cmp-0193":("NC(N)=O","平面形","尿素平面结构，C=O 与两个 C—N 共轭","约 120°","C: sp²"),
 "cmp-0194":("[NH3+]CC(=O)[O-]","两性离子（固态）","甘氨酸固态为两性离子：—NH₃⁺ 与 —COO⁻，电荷守恒","约 109°","α-C: sp³"),
 "cmp-0195":("[NH3+]C(C)C(=O)[O-]","两性离子（固态）","丙氨酸两性离子结构","约 109°","α-C: sp³"),
 "cmp-0196":("CCCl","链状","氯乙烷 C—Cl 极性键","约 109°","C: sp³"),
 "cmp-0197":("CCBr","链状","溴乙烷 C—Br 键可水解/消去","约 109°","C: sp³"),
 "cmp-0198":("C=CCl","平面形","氯乙烯 C=C 双键平面结构，聚合得聚氯乙烯","约 120°","C: sp²"),
 "cmp-0199":("ClC(Cl)(Cl)Cl","正四面体","四氯化碳正四面体，非极性分子","109°28′","C: sp³"),
 "cmp-0200":("ClC(Cl)Cl","四面体","氯仿四面体构型，极性分子","约 109°","C: sp³"),
 "cmp-0201":("O=[N+]([O-])c1ccccc1","苯环 + 硝基平面","硝基苯：硝基 N 形式电荷 N⁺/O⁻","约 120°","C/N: sp²"),
 "cmp-0202":("Nc1ccccc1","苯环 + 氨基","苯胺氨基氮孤对与苯环共轭，碱性弱","环内 120°","环 C: sp²"),
 "cmp-0203":("CC(C)=O","平面羰基","丙酮羰基平面结构","约 120°","羰基 C: sp²"),
 "cmp-0204":("CCOCC","链状醚键","乙醚 C—O—C 弯曲，O 有 2 对孤电子对","C—O—C 约 112°","C: sp³"),
 "cmp-0209":("CC(O)C(=O)O","链状","乳酸含羟基与羧基，手性碳","约 109°","C: sp³"),
 "cmp-0210":("OC(=O)CC(O)(CC(=O)O)C(=O)O","链状三羧基","柠檬酸 3 个羧基 + 1 个羟基","约 109°","C: sp³"),
 "cmp-0211":("OCC(O)C1OC(=O)C(O)=C1O","五元内酯环","维生素 C 烯二醇结构，还原性强","—","C: sp²/sp³"),
 "cmp-0212":("CN1C=NC2=C1C(=O)N(C)C(=O)N2C","稠合双环平面","咖啡因嘌呤环平面结构","约 120°","环原子: sp²"),
 "cmp-0213":("CN1CCCC1c1cccnc1","吡咯烷环 + 吡啶环","尼古丁两环经单键连接","约 109°/120°","C: sp³/sp²"),
 "cmp-0214":("CC1(C)SC2C(NC(=O)Cc3ccccc3)C(=O)N2C1C(=O)O","β-内酰胺稠环","青霉素 G：四元 β-内酰胺环为抗菌活性中心","—","C: sp³/sp²"),
 "cmp-0218":("Nc1nc(N)nc(N)n1","平面三嗪环","三聚氰胺平面环 + 3 个氨基","120°","环原子: sp²"),
 "cmp-0219":("Cc1ccc(N=C=O)c(N=C=O)c1","苯环 + 异氰酸酯基","甲苯二异氰酸酯：—N=C=O 累积双键","—","C: sp²"),
 "cmp-0220":("C1CCCCC1","椅式六元环","环己烷椅式构象最稳定","约 111°","C: sp³"),
 "cmp-0221":("C1CC=CCC1","半椅式六元环","环己烯含 1 个 C=C 双键","约 120°（双键处）","C: sp²/sp³"),
 "cmp-0222":("CC(=C)C=C","链状共轭二烯","异戊二烯共轭二烯，天然橡胶单体","约 120°","C: sp²"),
 "cmp-0223":("C=CC=C","平面共轭二烯","1,3-丁二烯共轭体系","约 120°","C: sp²"),
 "cmp-0224":("C=Cc1ccccc1","苯环 + 乙烯基","苯乙烯乙烯基与苯环共轭","约 120°","C: sp²"),
 "cmp-0225":("CC=C","平面形（双键处）","丙烯 C=C 双键 + 甲基","约 120°","C: sp²/sp³"),
 "cmp-0226":("C=CC#N","链状","丙烯腈含 C=C 与 C≡N","180°（腈基）","C: sp²/sp"),
 "cmp-0227":("O=C(O)c1ccc(C(=O)O)cc1","苯环对位双羧基","对苯二甲酸（PTA），聚酯单体","约 120°","C: sp²"),
 "cmp-0228":("O=C(O)CCCCC(=O)O","链状双羧基","己二酸，尼龙-66 单体","约 109°","C: sp³"),
 "cmp-0229":("NCCCCCCN","链状双氨基","己二胺，尼龙-66 单体","约 109°","C: sp³"),
 "cmp-0230":("O=C1CCCCCN1","七元内酰胺环","己内酰胺开环聚合得尼龙-6","—","C: sp³"),
 "cmp-0246":("CC","链状","乙烷 C—C 单键，交错构象","109°28′","C: sp³"),
 "cmp-0247":("CCC","链状","丙烷碳链锯齿形","约 112°","C: sp³"),
 "cmp-0248":("CCCC","链状","正丁烷碳链","约 112°","C: sp³"),
 "cmp-0249":("CC(C)C","支链状","异丁烷中心碳连 3 个甲基","约 109°","C: sp³"),
 "cmp-0250":("CCCCC","链状","正戊烷","约 112°","C: sp³"),
 "cmp-0251":("CCC(C)C","支链状","异戊烷","约 109°","C: sp³"),
 "cmp-0252":("CC(C)(C)C","支链状（中心季碳）","新戊烷中心碳连 4 个甲基，对称性高","109°28′","C: sp³"),
 "cmp-0253":("CCCCCC","链状","正己烷","约 112°","C: sp³"),
 "cmp-0254":("CCCCCCC","链状","正庚烷","约 112°","C: sp³"),
 "cmp-0255":("CC(C)CC(C)(C)C","支链状","异辛烷支链多，辛烷值标定物","约 109°","C: sp³"),
 "cmp-0256":("CCCCCCCCCC","长链状","正癸烷长碳链锯齿形","约 112°","C: sp³"),
 "cmp-0257":("C1CC1","平面三角形环","环丙烷环张力大，键弯曲","60°（环内）","C: sp³（弯曲键）"),
 "cmp-0258":("CCC=C","链状烯烃","1-丁烯端双键","约 120°","C: sp²/sp³"),
 "cmp-0259":("CC=CC","链状烯烃","2-丁烯内双键（顺/反异构此处画一种）","约 120°","C: sp²/sp³"),
 "cmp-0260":("CC(C)=C","支链烯烃","异丁烯支链双键","约 120°","C: sp²/sp³"),
 "cmp-0261":("CCCC=C","链状烯烃","1-戊烯","约 120°","C: sp²/sp³"),
 "cmp-0262":("CC#C","链状炔烃","丙炔端叁键","180°（叁键处）","C: sp/sp³"),
 "cmp-0263":("CCC#C","链状炔烃","1-丁炔端叁键","180°（叁键处）","C: sp/sp³"),
 "cmp-0264":("CC#CC","链状炔烃","2-丁炔内叁键，对称","180°（叁键处）","C: sp/sp³"),
 "cmp-0265":("CCCO","链状醇","1-丙醇羟基在端碳","约 109°","C: sp³"),
 "cmp-0266":("CC(O)C","支链醇","2-丙醇羟基在中间碳","约 109°","C: sp³"),
 "cmp-0267":("CCCCO","链状醇","1-丁醇","约 109°","C: sp³"),
 "cmp-0268":("CCC(O)C","链状醇","2-丁醇含手性碳","约 109°","C: sp³"),
 "cmp-0269":("CC(C)(C)O","支链醇","叔丁醇中心碳连 3 甲基与羟基","约 109°","C: sp³"),
 "cmp-0270":("CCCCCO","链状醇","1-戊醇","约 109°","C: sp³"),
 "cmp-0271":("OCc1ccccc1","苯环 + 羟甲基","苯甲醇苄位羟基","约 109°","C: sp²/sp³"),
 "cmp-0272":("OC1CCCCC1","椅式环 + 羟基","环己醇椅式构象","约 111°","C: sp³"),
 "cmp-0273":("CCC(=O)O","链状羧酸","丙酸","约 120°（羧基）","C: sp²/sp³"),
 "cmp-0274":("CCCC(=O)O","链状羧酸","丁酸","约 120°（羧基）","C: sp²/sp³"),
 "cmp-0275":("C=CC(=O)O","平面共轭","丙烯酸 C=C 与羧基共轭","约 120°","C: sp²"),
 "cmp-0277":("COC=O","链状酯","甲酸甲酯","约 120°（酯基）","C: sp²/sp³"),
 "cmp-0278":("COC(C)=O","链状酯","乙酸甲酯","约 120°（酯基）","C: sp²/sp³"),
 "cmp-0279":("CCCOC(C)=O","链状酯","乙酸丙酯","约 120°（酯基）","C: sp²/sp³"),
 "cmp-0280":("CCCCOC(C)=O","链状酯","乙酸丁酯","约 120°（酯基）","C: sp²/sp³"),
 "cmp-0281":("CC(C)CCOC(C)=O","支链酯","乙酸异戊酯（香蕉香精成分）","约 120°（酯基）","C: sp²/sp³"),
 "cmp-0282":("CCOC(=O)c1ccccc1","苯环 + 酯基","苯甲酸乙酯","约 120°","C: sp²/sp³"),
 "cmp-0283":("CCC=O","链状醛","丙醛醛基","约 120°","C: sp²/sp³"),
 "cmp-0284":("CCCC=O","链状醛","丁醛","约 120°","C: sp²/sp³"),
 "cmp-0285":("O=Cc1ccccc1","苯环 + 醛基","苯甲醛醛基与苯环共轭","约 120°","C: sp²"),
 "cmp-0286":("CCC(C)=O","链状酮","2-丁酮羰基","约 120°","C: sp²/sp³"),
 "cmp-0287":("O=C1CCCCC1","环状酮","环己酮六元环羰基","约 120°","C: sp²/sp³"),
 "cmp-0288":("Cc1ccc(O)cc1","苯环对位取代","对甲苯酚","120°","环 C: sp²"),
 "cmp-0289":("Oc1ccccc1O","苯环邻位双羟基","邻苯二酚","120°","环 C: sp²"),
 "cmp-0290":("Oc1ccc(O)cc1","苯环对位双羟基","对苯二酚（氢醌），还原性","120°","环 C: sp²"),
 "cmp-0291":("Oc1cccc(O)c1","苯环间位双羟基","间苯二酚","120°","环 C: sp²"),
 "cmp-0292":("Cc1c([N+](=O)[O-])cc([N+](=O)[O-])cc1[N+](=O)[O-]","苯环三硝基","TNT 三个硝基，形式电荷 N⁺/O⁻","约 120°","C/N: sp²"),
 "cmp-0293":("[O-][N+](=O)OCC(O[N+](=O)[O-])CO[N+](=O)[O-]","链状三硝酸酯","硝化甘油：甘油三硝酸酯，含 3 个 —O—NO₂","—","C: sp³"),
}
# 长链脂肪酸/油脂：程序生成 SMILES（碳数由化学式核对）
def _fatty_acid(carbons, double_at=None):
    # HOOC-(CH2)n-CH3；double_at 为自羧基数第几个碳起双键（油酸 9-10）
    chain = []
    for i in range(2, carbons + 1):
        chain.append("C")
        if double_at and i == double_at: chain.append("=C")
    # 上面双键会多一个碳，修正：重建
    parts = ["O=C(O)"]
    i = 2
    while i <= carbons:
        if double_at and i == double_at:
            parts.append("C=C"); i += 2
        else:
            parts.append("C"); i += 1
    return "".join(parts)
SMILES["cmp-0206"] = (_fatty_acid(18), "长链羧酸（锯齿链）", "硬脂酸 C₁₈ 饱和脂肪酸长链，羧基亲水、长链疏水", "约 112°", "C: sp³")
SMILES["cmp-0207"] = (_fatty_acid(18, 9), "长链羧酸（顺式双键弯折）", "油酸 C₁₈ 不饱和脂肪酸，9-10 位顺式双键使链弯折（构象示意）", "约 120°（双键处）", "C: sp²/sp³")
SMILES["cmp-0208"] = (_fatty_acid(16), "长链羧酸（锯齿链）", "软脂酸 C₁₆ 饱和脂肪酸", "约 112°", "C: sp³")
def _tristearin():
    chain = "C" * 17  # 羰基碳 + 17 碳 = 硬脂酰 C18
    return f"{chain}C(=O)OCC(OC(=O){chain})COC(=O){chain}"
SMILES["cmp-0184"] = (_tristearin(), "甘油三酯（三条长链）",
                      "硬脂酸甘油酯：甘油骨架连 3 条 C₁₈ 长链；原子数超封顶时省略长链亚甲基氢、骨架完整",
                      "约 112°", "C: sp³")

# ---------- 离子型物质路由表 ----------
# id: (阳离子, 个数, 阴离子, 个数, 原型, 结晶水, 阳离子电荷 or None, 备注)
IONIC = {}
def _ion(ids, cat, ncat, an, nan, proto="generic", waters=0, ccharge=None, note=""):
    for i in ids: IONIC[i] = (cat, ncat, an, nan, proto, waters, ccharge, note)
# 氧化物（金属/离子型）
_ion(["cmp-0034"],"Na",2,"O",1,"antifluorite",ccharge=1,note="氧化钠为反萤石型离子晶体，O²⁻ 与水反应生成 NaOH。")
_ion(["cmp-0035"],"Na",2,"O2_peroxide",1,"generic",ccharge=1,note="过氧化钠含过氧根 O₂²⁻（O—O 单键），阳离子 Na⁺ 与阴离子个数比 2:1。")
_ion(["cmp-0050"],"K",1,"O2_superoxide",1,"generic",ccharge=1,note="超氧化钾含超氧根 O₂⁻，钾在过量氧气中燃烧的产物。")
_ion(["cmp-0049"],"K",2,"O",1,"antifluorite",ccharge=1)
_ion(["cmp-0036"],"Mg",1,"O",1,"nacl",ccharge=2,note="氧化镁为 NaCl 型离子晶体，熔点高，常用作耐火材料。")
_ion(["cmp-0043"],"Ca",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0051"],"Ba",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0068"],"Sr",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0039"],"Fe",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0063"],"Ni",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0064"],"Co",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0322"],"Mn",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0324"],"Cr",1,"O",1,"nacl",ccharge=2)
_ion(["cmp-0041"],"Cu",1,"O",1,"generic",ccharge=2,note="氧化铜为单斜晶系离子型氧化物，此处以离子堆积示意。")
_ion(["cmp-0052"],"Pb",1,"O",1,"layered",ccharge=2,note="氧化铅为层状结构，此处以层状离子堆积示意。")
_ion(["cmp-0042"],"Cu",2,"O",1,"generic",ccharge=1,note="氧化亚铜为赤铜矿型结构，Cu⁺ 线性配位，此处以离子堆积示意。")
_ion(["cmp-0054"],"Ag",2,"O",1,"generic",ccharge=1)
_ion(["cmp-0055"],"Hg",1,"O",1,"generic",ccharge=2,note="氧化汞为链状结构，此处以离子堆积示意。")
_ion(["cmp-0037","cmp-0061"],"Al",2,"O",3,"corundum",ccharge=3,note="氧化铝为刚玉型结构，硬度大；刚玉/红宝石/蓝宝石同属此结构。")
_ion(["cmp-0038"],"Fe",2,"O",3,"corundum",ccharge=3,note="氧化铁（赤铁矿）为刚玉型结构。")
_ion(["cmp-0056"],"Cr",2,"O",3,"corundum",ccharge=3)
_ion(["cmp-0323"],"Mn",2,"O",3,"generic",ccharge=3)
_ion(["cmp-0040"],"Fe",3,"O",4,"spinel",ccharge=None,note="四氧化三铁为反尖晶石型：含 Fe²⁺ 与 Fe³⁺ 两种阳离子（图中阳离子统一以 Fe 呈现，电荷按平均示意），磁性氧化物。")
_ion(["cmp-0047"],"Zn",1,"O",1,"zns",ccharge=2,note="氧化锌为纤锌矿型（与闪锌矿同为四面体配位），此处以闪锌矿型晶胞示意。")
_ion(["cmp-0067"],"Be",1,"O",1,"zns",ccharge=2,note="氧化铍为纤锌矿型四面体配位。")
_ion(["cmp-0048"],"Mn",1,"O",2,"rutile",ccharge=4,note="二氧化锰为金红石型近似结构，Mn⁴⁺ 八面体配位。")
_ion(["cmp-0053"],"Pb",1,"O",2,"rutile",ccharge=4)
_ion(["cmp-0062"],"Ti",1,"O",2,"rutile",ccharge=4,note="二氧化钛金红石型：Ti⁴⁺ 被 6 个 O²⁻ 八面体配位。")
_ion(["cmp-0065"],"Sn",1,"O",2,"rutile",ccharge=4)
_ion(["cmp-0327"],"Zr",1,"O",2,"caf2",ccharge=4,note="二氧化锆高温为萤石型立方相，常温单斜；此处以萤石型示意。")
_ion(["cmp-0328"],"Ce",1,"O",2,"caf2",ccharge=4,note="二氧化铈为萤石型结构。")
_ion(["cmp-0329"],"Y",2,"O",3,"generic",ccharge=3)
# 碱
_ion(["cmp-0089"],"Na",1,"OH",1,"layered",ccharge=1,note="氢氧化钠离子晶体：Na⁺ 与 OH⁻（O—H 共价键）交替堆积。")
_ion(["cmp-0090"],"K",1,"OH",1,"generic",ccharge=1)
_ion(["cmp-0100"],"Li",1,"OH",1,"generic",ccharge=1)
_ion(["cmp-0101"],"Ag",1,"OH",1,"generic",ccharge=1,note="氢氧化银极不稳定，迅速分解为 Ag₂O 与水；此处示意其离子组成。")
_ion(["cmp-0091"],"Ca",1,"OH",2,"layered",ccharge=2,note="氢氧化钙层状离子晶体，微溶于水。")
_ion(["cmp-0093"],"Mg",1,"OH",2,"layered",ccharge=2)
_ion(["cmp-0099"],"Ba",1,"OH",2,"generic",ccharge=2)
_ion(["cmp-0094"],"Al",1,"OH",3,"layered",ccharge=3,note="氢氧化铝层状结构，两性氢氧化物。")
_ion(["cmp-0095"],"Fe",1,"OH",3,"generic",ccharge=3)
_ion(["cmp-0096"],"Fe",1,"OH",2,"layered",ccharge=2)
_ion(["cmp-0097"],"Cu",1,"OH",2,"generic",ccharge=2)
_ion(["cmp-0098"],"Zn",1,"OH",2,"generic",ccharge=2)
# 盐：卤化物
_ion(["cmp-0102"],"Na",1,"Cl",1,"nacl",ccharge=1,note="氯化钠晶胞：Na⁺ 与 Cl⁻ 各 4 个，配位数 6:6。")
_ion(["cmp-0105"],"K",1,"Cl",1,"nacl",ccharge=1)
_ion(["cmp-0243"],"K",1,"Br",1,"nacl",ccharge=1)
_ion(["cmp-0241"],"K",1,"I",1,"nacl",ccharge=1)
_ion(["cmp-0244"],"Na",1,"F",1,"nacl",ccharge=1)
_ion(["cmp-0120"],"Ag",1,"Cl",1,"nacl",ccharge=1,note="氯化银 NaCl 型，但共价性较强、难溶于水。")
_ion(["cmp-0121"],"Ag",1,"Br",1,"nacl",ccharge=1)
_ion(["cmp-0122"],"Ag",1,"I",1,"zns",ccharge=1,note="碘化银为闪锌矿/纤锌矿型，共价性显著。")
_ion(["cmp-0116"],"Ca",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0118"],"Ba",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0145"],"Mg",1,"Cl",2,"layered",ccharge=2)
_ion(["cmp-0147"],"Zn",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0150"],"Cu",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0110"],"Fe",1,"Cl",3,"layered",ccharge=3)
_ion(["cmp-0111"],"Fe",1,"Cl",2,"layered",ccharge=2)
_ion(["cmp-0138"],"Al",1,"Cl",3,"layered",ccharge=3,note="氯化铝固态为层状结构，气态为 Al₂Cl₆ 二聚体（桥氯配位键）；熔融不导电，共价性显著。")
_ion(["cmp-0240"],"Cu",1,"Cl",1,"zns",ccharge=1)
_ion(["cmp-0304"],"Mn",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0306"],"Co",1,"Cl",2,"layered",ccharge=2)
_ion(["cmp-0308"],"Ni",1,"Cl",2,"layered",ccharge=2)
_ion(["cmp-0320"],"Pb",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0330"],"Sn",1,"Cl",2,"generic",ccharge=2)
_ion(["cmp-0331"],"Hg",1,"Cl",2,"generic",ccharge=2,note="氯化汞为分子晶体（直线形 Cl—Hg—Cl 分子），共价性强；此处以离子组成示意并标注。")
_ion(["cmp-0332"],"Hg",2,"Cl",2,"generic",ccharge=1,note="氯化亚汞含 Hg₂²⁺（Hg—Hg 键）与 Cl⁻，此处以 Hg⁺ 近似示意组成。")
_ion(["cmp-0157"],"Ca",1,"F",2,"caf2",ccharge=2,note="氟化钙萤石型晶胞：Ca²⁺ 面心立方、F⁻ 填四面体空隙。")
# 硫化物
_ion(["cmp-0127"],"Na",2,"S",1,"antifluorite",ccharge=1)
_ion(["cmp-0152"],"Fe",1,"S",1,"generic",ccharge=2)
_ion(["cmp-0153"],"Cu",1,"S",1,"generic",ccharge=2,note="硫化铜结构复杂（含 Cu⁺ 与 S—S 键成分），此处以离子组成示意。")
_ion(["cmp-0154"],"Zn",1,"S",1,"zns",ccharge=2,note="硫化锌闪锌矿型晶胞，配位数 4:4。")
_ion(["cmp-0155"],"Pb",1,"S",1,"nacl",ccharge=2)
# 碳酸盐/硫酸盐/硝酸盐等含氧酸盐
_ion(["cmp-0103"],"Na",2,"CO3",1,"generic",ccharge=1)
_ion(["cmp-0104"],"Na",1,"HCO3",1,"generic",ccharge=1)
_ion(["cmp-0106"],"K",2,"CO3",1,"generic",ccharge=1)
_ion(["cmp-0114"],"Ca",1,"CO3",1,"generic",ccharge=2,note="碳酸钙方解石型：CO₃²⁻ 平面三角形与 Ca²⁺ 交替层状排列（示意）。")
_ion(["cmp-0156"],"Ba",1,"CO3",1,"generic",ccharge=2)
_ion(["cmp-0300"],"Mg",1,"CO3",1,"generic",ccharge=2)
_ion(["cmp-0301"],"Zn",1,"CO3",1,"generic",ccharge=2)
_ion(["cmp-0302"],"Fe",1,"CO3",1,"generic",ccharge=2)
_ion(["cmp-0136"],"NH4",2,"CO3",1,"generic")
_ion(["cmp-0137"],"NH4",1,"HCO3",1,"generic")
_ion(["cmp-0129"],"Na",2,"SO4",1,"generic",ccharge=1)
_ion(["cmp-0294"],"K",2,"SO4",1,"generic",ccharge=1)
_ion(["cmp-0108"],"Cu",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0109"],"Cu",1,"SO4",1,"generic",waters=5,ccharge=2,note="五水硫酸铜中 4 个水与 Cu²⁺ 配位、1 个水以氢键连接硫酸根。")
_ion(["cmp-0112"],"Fe",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0113"],"Fe",2,"SO4",3,"generic",ccharge=3)
_ion(["cmp-0115"],"Ca",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0117"],"Ba",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0134"],"NH4",2,"SO4",1,"generic")
_ion(["cmp-0139"],"Al",2,"SO4",3,"generic",ccharge=3)
_ion(["cmp-0146"],"Mg",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0148"],"Zn",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0305"],"Mn",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0307"],"Ni",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0321"],"Pb",1,"SO4",1,"generic",ccharge=2)
_ion(["cmp-0333"],"Hg",2,"SO4",1,"generic",ccharge=1,note="硫酸亚汞含 Hg₂²⁺，此处以 Hg⁺ 近似示意组成。")
_ion(["cmp-0128"],"Na",2,"SO3",1,"generic",ccharge=1)
_ion(["cmp-0130"],"Na",2,"S2O3",1,"generic",ccharge=1)
_ion(["cmp-0107"],"K",1,"NO3",1,"generic",ccharge=1)
_ion(["cmp-0131"],"Na",1,"NO3",1,"generic",ccharge=1)
_ion(["cmp-0119"],"Ag",1,"NO3",1,"generic",ccharge=1)
_ion(["cmp-0135"],"NH4",1,"NO3",1,"generic",note="硝酸铵含 NH₄⁺ 与 NO₃⁻ 两种离子，阴阳离子内部均为共价键。")
_ion(["cmp-0149"],"Cu",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0295"],"Ca",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0296"],"Mg",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0297"],"Zn",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0298"],"Ba",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0299"],"Sr",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0319"],"Pb",1,"NO3",2,"generic",ccharge=2)
_ion(["cmp-0132"],"Na",1,"NO2",1,"generic",ccharge=1)
_ion(["cmp-0125"],"Na",1,"ClO",1,"generic",ccharge=1)
_ion(["cmp-0126"],"Ca",1,"ClO",2,"generic",ccharge=2)
_ion(["cmp-0124"],"K",1,"ClO3",1,"generic",ccharge=1)
_ion(["cmp-0242"],"K",1,"IO3",1,"generic",ccharge=1)
_ion(["cmp-0123"],"K",1,"MnO4",1,"generic",ccharge=1,note="高锰酸钾中 MnO₄⁻ 为四面体，Mn 为 +7 价。")
_ion(["cmp-0340"],"K",2,"FeO4",1,"generic",ccharge=1)
_ion(["cmp-0159"],"K",2,"Cr2O7",1,"generic",ccharge=1,note="重铬酸钾中 Cr₂O₇²⁻ 为两个 CrO₄ 四面体共用一个氧。")
_ion(["cmp-0160"],"K",2,"CrO4",1,"generic",ccharge=1)
_ion(["cmp-0133"],"NH4",1,"Cl",1,"cscl",note="氯化铵为 CsCl 型（NH₄⁺ 占体心、Cl⁻ 占顶角），NH₄⁺ 内含配位键。")
_ion(["cmp-0141"],"Na",1,"AlO2",1,"generic",ccharge=1)
_ion(["cmp-0142"],"Na",2,"SiO3",1,"generic",ccharge=1,note="硅酸钠为硅氧四面体链/网结构，水溶液称水玻璃；此处以 SiO₃²⁻ 单元示意。")
_ion(["cmp-0335"],"Ca",1,"SiO3",1,"generic",ccharge=2)
_ion(["cmp-0336"],"Ca",1,"AlO2",2,"generic",ccharge=2)
_ion(["cmp-0143"],"Ca",3,"PO4",2,"generic",ccharge=2)
_ion(["cmp-0310"],"Na",3,"PO4",1,"generic",ccharge=1)
_ion(["cmp-0311"],"Na",2,"HPO4",1,"generic",ccharge=1)
_ion(["cmp-0312"],"Na",1,"H2PO4",1,"generic",ccharge=1)
_ion(["cmp-0144","cmp-0313"],"Ca",1,"H2PO4",2,"generic",ccharge=2)
_ion(["cmp-0314"],"Na",1,"HSO3",1,"generic",ccharge=1)
_ion(["cmp-0315"],"Na",1,"HSO4",1,"generic",ccharge=1)
_ion(["cmp-0316"],"K",1,"HSO4",1,"generic",ccharge=1)
_ion(["cmp-0161"],"K",1,"SCN",1,"generic",ccharge=1)
_ion(["cmp-0245"],"Na",1,"CN",1,"nacl",ccharge=1)
_ion(["cmp-0233"],"Ca",1,"C2_carbide",1,"generic",ccharge=2,note="电石含 Ca²⁺ 与 C₂²⁻（C≡C 叁键），与水反应生成乙炔。")
_ion(["cmp-0158"],"Na",3,"AlF6",1,"generic",ccharge=1,note="冰晶石含 AlF₆³⁻ 八面体配离子（6 条 Al←F 配位键）。")
_ion(["cmp-0162"],"K",3,"FeCN6_3",1,"generic",ccharge=1,note="铁氰化钾含 Fe(CN)₆³⁻ 配离子，CN⁻ 以碳端与 Fe³⁺ 配位。")
_ion(["cmp-0163"],"K",4,"FeCN6_4",1,"generic",ccharge=1,note="亚铁氰化钾含 Fe(CN)₆⁴⁻ 配离子。")
_ion(["cmp-0164"],"CuNH3_4",1,"SO4",1,"generic",note="硫酸四氨合铜含 Cu(NH₃)₄²⁺ 配离子（4 条 Cu←N 配位键）与 SO₄²⁻。")
_ion(["cmp-0165"],"CuNH3_4",1,"Cl",2,"generic",note="氯化四氨合铜含 Cu(NH₃)₄²⁺ 配离子与 Cl⁻。")
_ion(["cmp-0338"],"Na",2,"WO4",1,"generic",ccharge=1)
_ion(["cmp-0339"],"NH4",2,"MoO4",1,"generic")
_ion(["cmp-0342"],"Na",1,"BO2",1,"generic",waters=4,ccharge=1,note="过硼酸钠含过氧键成分，此处以偏硼酸根单元 + 结晶水示意组成。")
# 有机酸盐（离子型）
_ion(["cmp-0205"],"Na",1,"CH3COO",1,"generic",ccharge=1,note="乙酸钠为离子化合物：Na⁺ 与 CH₃COO⁻（羧酸根内共价键）。")
_ion(["cmp-0216"],"Na",1,"CH3COO",1,"generic",ccharge=1,note="苯甲酸钠为 Na⁺ 与苯甲酸根离子（图中阴离子以羧酸根骨架示意，苯环省略）。")
_ion(["cmp-0215"],"Na",1,"CH3COO",1,"generic",ccharge=1,note="水杨酸钠为 Na⁺ 与水杨酸根离子（图中阴离子以羧酸根骨架示意，苯环与酚羟基省略）。")
_ion(["cmp-0217"],"K",1,"CH3COO",1,"generic",ccharge=1,note="山梨酸钾为 K⁺ 与山梨酸根离子（图中阴离子以羧酸根骨架示意，共轭链省略）。")
_ion(["cmp-0318"],"Pb",1,"CH3COO",2,"generic",ccharge=2,note="醋酸铅为 Pb²⁺ 与 2 个乙酸根离子。")

# ---------- 特殊结构 ----------
def sio2_struct():
    st = Struct("共价晶体", "硅氧四面体三维网络", "每个 Si 与 4 个 O 单键相连（sp³ 四面体），每个 O 连接 2 个 Si，无限延伸",
                "二氧化硅无独立分子，化学式由 Si:O=1:2 个数比得出；硬度大、熔点高。",
                "O—Si—O 109°28′", "Si: sp³", schematic=False, fragment="网络片段（无限延伸）",
                transfer="Si—O 为极性共价键，共用电子对偏向氧；无孤立离子。")
    si_pts = [np.zeros(3)] + [d * 2.05 for d in TETRA]
    si_idx = [st.atom("Si", p) for p in si_pts]
    for d, sidx in zip(TETRA, si_idx[1:]):
        oi = st.atom("O", d * 1.08)
        st.bond(si_idx[0], oi, 1); st.bond(oi, sidx, 1)
    for sidx, d in zip(si_idx[1:], TETRA):
        for d2 in TETRA:
            if np.dot(d, d2) < 0.5:
                oi = st.atom("O", si_pts[si_idx.index(sidx)] + d2 * 1.08)
                st.bond(sidx, oi, 1)
    return st

def octa_network(el, name, note, layers=1):
    st = Struct("共价/离子混合晶体（结构示意）", f"{el}O₆ 八面体共角连接网络（片段）",
                f"{name}由 {el}O₆ 八面体共用顶点氧连接成网络，此处为结构示意片段",
                note, "O—" + el + "—O 约 90°/180°", "—", schematic=True,
                fragment="八面体网络片段",
                transfer=f"{el}—O 键具强极性，共用电子对显著偏向氧，兼具离子性。")
    centers = []
    for layer in range(layers):
        for i in range(2):
            for j in range(2):
                centers.append(np.array([(i - 0.5) * 3.1, (j - 0.5) * 3.1, layer * 3.1 - (layers-1)*1.55]))
    cidx = [st.atom(el, p) for p in centers]
    oxy = {}
    for ci, c in zip(cidx, centers):
        for d in OCTA:
            p = c + d * 1.55
            key = tuple(np.round(p, 2))
            if key not in oxy: oxy[key] = st.atom("O", p)
            st.bond(ci, oxy[key], 1)
    return st

def p4o10_struct():
    st = Struct("共价分子", "笼状 P₄O₁₀ 分子（经验式 P₂O₅）",
                "4 个 P 占四面体顶点，6 个桥氧连棱，4 个端氧朝外以 P=O 双键连接",
                "五氧化二磷实际分子式为 P₄O₁₀，强吸水性，作干燥剂。", "O—P—O 约 109°", "P: sp³",
                schematic=False, transfer="P—O 共用电子对偏向氧；端氧 P=O 双键含 2 对共用电子。")
    p_idx = [st.atom("P", d * 1.55) for d in TETRA]
    for i in range(4):
        for j in range(i + 1, 4):
            oi = st.atom("O", (TETRA[i] + TETRA[j]) * 0.92)
            st.bond(p_idx[i], oi, 1); st.bond(p_idx[j], oi, 1)
    for d, pi in zip(TETRA, p_idx):
        oi = st.atom("O", d * 3.0)
        st.bond(pi, oi, 2)
    return st

def polymer_struct(kind_name):
    # 纤维素/淀粉：两个葡萄糖单元经糖苷键连接的片段（聚合度省略）
    smi = ("OCC1OC(OC2C(O)C(O)C(O)OC2CO)C(O)C(O)C1O" if kind_name == "cellulose"
           else "OCC1OC(OC2C(O)C(O)C(O)OC2CO)C(O)C(O)C1O")
    st = struct_from_smiles(smi, "高分子（片段）", "葡萄糖单元链（两单元片段）",
        "淀粉/纤维素为葡萄糖单元聚合的长链高分子，(C₆H₁₀O₅)n；此处画两个单元片段，聚合度省略",
        ("纤维素为 β-1,4 糖苷键直链，分子间氢键多，不溶于水。" if kind_name == "cellulose"
         else "淀粉为 α-糖苷键链（直链淀粉螺旋、支链淀粉分支），遇碘变蓝。"),
        "约 109°", "C: sp³", seed=kind_name)
    st.fragment = "高分子片段（聚合度 n 省略，式量按重复单元 C₆H₁₀O₅）"
    st.schematic = True
    return st

def mixture_struct(parts, note):
    """parts: [(SMILES, 偏移x)] 多分子并排。"""
    st = Struct("混合物（双组分示意）", "两种组分并排示意", note, note, "—", "—",
                schematic=True, fragment="混合物两组分各画一个分子/式量单元",
                transfer="组分内部成键见各分子；组分之间无化学键。")
    for smi, off in parts:
        sub = struct_from_smiles(smi, "共价分子", "", "", seed=smi)
        st.merge(sub, (off, 0, 0))
    return st

def special_struct(cid, cmp_):
    if cid == "cmp-0044": return sio2_struct()
    if cid == "cmp-0046": return p4o10_struct()
    if cid == "cmp-0066": return octa_network("W", "三氧化钨", "WO₃ 为 WO₆ 八面体共角网络，黄色粉末。")
    if cid == "cmp-0326": return octa_network("Mo", "三氧化钼", "MoO₃ 为层状八面体网络。", layers=2)
    if cid == "cmp-0325":
        st = octa_network("V", "五氧化二钒", "V₂O₅ 为层状结构（VO₅ 四方锥/VO₆ 八面体），接触法制硫酸催化剂；此处以八面体网络示意。", layers=2)
        return st
    if cid == "cmp-0337":
        return ionic_struct("Ba", 1, "O", 3, cmp_["name"], "perovskite", cation_charge=2,
                            extra_note="钛酸钡为钙钛矿型：Ba²⁺ 占立方顶角、O²⁻ 占面心、Ti⁴⁺ 占体心，铁电材料。")
    if cid == "cmp-0140":  # 明矾
        st = ionic_struct("K", 1, "SO4", 2, cmp_["name"], "generic", waters=6, cation_charge=1,
                          extra_note="明矾 KAl(SO₄)₂·12H₂O：含 K⁺、Al³⁺、SO₄²⁻ 与 12 个结晶水（图中示意 6 个水，Al³⁺ 在图中以水合配位环境呈现）。")
        # 补 Al3+ 中心
        al = st.atom("Al", (0, 3.4, 0), charge=3, label="Al³⁺")
        st.ions.insert(1, dict(label="Al³⁺", charge=3, count=1))
        return st
    if cid == "cmp-0309":  # 铬钾矾
        st = ionic_struct("K", 1, "SO4", 2, cmp_["name"], "generic", waters=6, cation_charge=1,
                          extra_note="硫酸铬钾 KCr(SO₄)₂·12H₂O 为矾类：含 K⁺、Cr³⁺、SO₄²⁻ 与 12 个结晶水（图中示意 6 个）。")
        st.atom("Cr", (0, 3.4, 0), charge=3, label="Cr³⁺")
        st.ions.insert(1, dict(label="Cr³⁺", charge=3, count=1))
        return st
    if cid == "cmp-0334":  # 硼砂
        st = ionic_struct("Na", 2, "BO2", 4, cmp_["name"], "generic", waters=6, cation_charge=1,
                          extra_note="硼砂 Na₂B₄O₇·10H₂O：含 B₄O₇²⁻（硼氧环状阴离子，图中以 BO₂ 单元组合示意）与 10 个结晶水（示意 6 个）。")
        return st
    if cid == "cmp-0151":  # 碱式碳酸铜
        st = ionic_struct("Cu", 2, "CO3", 1, cmp_["name"], "generic", cation_charge=2,
                          extra_note="碱式碳酸铜 Cu₂(OH)₂CO₃（铜绿）含 Cu²⁺、OH⁻ 与 CO₃²⁻；图中以碳酸根为阴离子主体，氢氧根以备注说明。")
        for s in (-1, 1):
            oi = st.atom("O", (s * 3.4, 2.6, 0), formal=-1)
            hi = st.atom("H", (s * 3.4, 3.55, 0))
            st.bond(oi, hi, 1)
        st.ions.append(dict(label="OH⁻", charge=-1, count=2))
        return st
    if cid == "cmp-0303":  # 碱式碳酸锌
        st = ionic_struct("Zn", 5, "CO3", 2, cmp_["name"], "generic", cation_charge=2,
                          extra_note="碱式碳酸锌 Zn₅(CO₃)₂(OH)₆ 含 Zn²⁺、CO₃²⁻ 与 OH⁻（氢氧根以备注说明，图中以碳酸根为主体）。")
        st.ions.append(dict(label="OH⁻", charge=-1, count=6))
        return st
    if cid == "cmp-0341":  # 过碳酸钠
        st = ionic_struct("Na", 2, "CO3", 1, cmp_["name"], "generic", cation_charge=1,
                          extra_note="过碳酸钠 Na₂CO₃·1.5H₂O₂ 为碳酸钠与过氧化氢的加合物，图中以碳酸根主体 + 过氧化氢分子示意。")
        sub = struct_from_smiles("OO", "共价分子", "", "", seed=cid)
        st.merge(sub, (4.2, 2.4, 0))
        return st
    if cid == "cmp-0276":  # 油酸钠
        smi = _fatty_acid(18, 9).replace("O=C(O)", "O=C([O-])", 1)
        st = struct_from_smiles(smi, "离子化合物（长链羧酸盐）", "长链羧酸根 + Na⁺",
            "油酸钠（肥皂主要成分）：亲水羧酸根与疏水长链，Na⁺ 与羧酸根离子键结合",
            "在水中形成胶束去污；长链含顺式双键弯折。", "约 120°（双键处）", "C: sp²/sp³", seed=cid)
        # 羧酸根 O- 附近放 Na+
        o_idx = [i for i, a in enumerate(st.atoms) if a["el"] == "O"]
        c = np.mean([st.atoms[i]["pos"] for i in o_idx], axis=0)
        na = st.atom("Na", c + np.array([0.4, 2.5, 0.6]), charge=1, label="Na⁺")
        for i in o_idx: st.bond(na, i, 0, "ionic")
        st.ions = [dict(label="Na⁺", charge=1, count=1),
                   dict(label="C₁₇H₃₃COO⁻", charge=-1, count=1)]
        st.transfer = "Na 失去电子成为 Na⁺，羧酸根带负电荷，离子键结合；长链内为共价键。"
        return st
    if cid == "cmp-0182": return polymer_struct("starch")
    if cid == "cmp-0183": return polymer_struct("cellulose")
    if cid == "cmp-0231":
        return mixture_struct([("Oc1ccccc1", -3.4), ("C=O", 3.2)],
                              "酚醛树脂单体为苯酚与甲醛两种分子（混合物），缩聚成酚醛树脂；图中并排画两分子。")
    if cid == "cmp-0232":
        return mixture_struct([("NC(N)=O", -3.2), ("C=O", 3.0)],
                              "脲醛树脂单体为尿素与甲醛两种分子（混合物），缩聚成脲醛树脂；图中并排画两分子。")
    if cid == "cmp-0166":
        st = ionic_struct("K", 1, "NO3", 1, cmp_["name"], "generic", cation_charge=1,
                          extra_note="硝酸钾与硝酸钠混合盐：含 K⁺、Na⁺ 与 NO₃⁻（图中以 KNO₃ 式量单元为主体，Na⁺ 另行标注）。")
        st.atom("Na", (3.8, 2.8, 0), charge=1, label="Na⁺")
        st.ions.append(dict(label="Na⁺", charge=1, count=1))
        return st
    if cid == "cmp-0317":
        st = ionic_struct("NH4", 1, "Cl", 1, cmp_["name"], "generic",
                          extra_note="氯化铵与氯化锌混合电解质：含 NH₄⁺、Zn²⁺ 与 Cl⁻（图中以 NH₄Cl 单元为主体，Zn²⁺ 另行标注）。")
        st.atom("Zn", (3.8, 2.8, 0), charge=2, label="Zn²⁺")
        st.ions.append(dict(label="Zn²⁺", charge=2, count=1))
        return st
    if cid == "cmp-0092":  # 氨水
        st = struct_from_smiles("N.O", "分子缔合（氢键）", "NH₃ 与 H₂O 氢键缔合",
            "一水合氨 NH₃·H₂O：氨分子与水分子以氢键结合，弱电离出 NH₄⁺ 与 OH⁻",
            "氨水中大部分以 NH₃ 分子存在，显弱碱性。", "NH₃ 107°、H₂O 104.5°", "N/O: sp³", seed=cid)
        # 氢键：N 与水 O 之间虚线（kind=hydrogen）
        n_idx = next(i for i, a in enumerate(st.atoms) if a["el"] == "N")
        o_idx = next(i for i, a in enumerate(st.atoms) if a["el"] == "O")
        st.bond(n_idx, o_idx, 0, "hydrogen")
        st.transfer = "NH₃ 的氮孤对电子与水形成氢键；少量 NH₃ 与水反应转移质子生成 NH₄⁺ 与 OH⁻。"
        return st
    return None

# ---------- 定稿：孤对/形式电荷/氧化数/极性/封顶 ----------
def finalize(st, cmp_):
    # 原子数封顶：省略非极性 C-H 氢
    if len(st.atoms) > MAX_ATOMS:
        deg = Counter()
        for bd in st.bonds: deg[bd["a"]] += 1; deg[bd["b"]] += 1
        keep, remap = [], {}
        for i, at in enumerate(st.atoms):
            is_ch = at["el"] == "H" and any(
                st.atoms[bd["b"] if bd["a"] == i else bd["a"]]["el"] == "C"
                for bd in st.bonds if i in (bd["a"], bd["b"]))
            if is_ch and len(st.atoms) - st.omitted_h > MAX_ATOMS:
                st.omitted_h += 1; continue
            remap[i] = len(keep); keep.append(at)
        st._omitted_order = {}
        for bd in st.bonds:
            for end in (bd["a"], bd["b"]):
                if end in remap and (bd["a"] not in remap or bd["b"] not in remap):
                    st._omitted_order[remap[end]] = st._omitted_order.get(remap[end], 0) + bd["order"]
        st.atoms = keep
        st.bonds = [dict(bd, a=remap[bd["a"]], b=remap[bd["b"]],
                         coord_from=None if bd["coord_from"] is None else remap[bd["coord_from"]])
                    for bd in st.bonds if bd["a"] in remap and bd["b"] in remap]
        st.note += f"（显示封顶 {MAX_ATOMS} 原子：省略 {st.omitted_h} 个非极性 C—H 氢，骨架与极性氢完整。）"
    # 键级和与孤对电子
    order_sum = [0.0] * len(st.atoms)
    donor_extra = [0.0] * len(st.atoms)
    for bd in st.bonds:
        if bd["kind"] in ("covalent", "coordinate", "delocalized"):
            order_sum[bd["a"]] += bd["order"]; order_sum[bd["b"]] += bd["order"]
            if bd["kind"] == "coordinate" and bd["coord_from"] is not None:
                donor_extra[bd["coord_from"]] += bd["order"]
    for idx, extra in getattr(st, "_omitted_order", {}).items():
        order_sum[idx] += extra
    for i, at in enumerate(st.atoms):
        el, v = at["el"], valence(at["el"])
        if at["lone"] is None:
            if at["charge"] != 0 and order_sum[i] == 0:
                # 单原子离子：主族按满壳层，过渡金属不标孤对
                if v is not None:
                    lone_e = v - at["charge"]
                    at["lone"] = max(lone_e, 0) / 2
                else: at["lone"] = -1
            elif v is None:
                at["lone"] = -1  # 过渡金属中心：d 电子不以孤对呈现
            elif st.kind.startswith("金属"):
                at["lone"] = -1
            else:
                lone_e = v - at["formal"] - order_sum[i] - donor_extra[i]
                if abs(lone_e) < 0.26: lone_e = 0
                at["lone"] = round(max(lone_e, 0) / 2, 2)
                if lone_e == 1: at["radical"] = 1
        # 氧化数：电负性分配
        at["oxidation"] = _oxidation(st, i, order_sum)
    # 居中 + 尺度归一（最大半径约 3.4，供渲染统一取景；相对比例保留）
    pts = np.array([a["pos"] for a in st.atoms])
    pts = pts - pts.mean(axis=0)
    extent = max(np.linalg.norm(pts, axis=1).max(), 0.8)
    scale = 5.2 / extent if extent > 5.2 else (1.25 if extent < 1.2 else 1.0)
    pts = pts * scale
    for at, p in zip(st.atoms, pts): at["pos"] = p
    return st

def _oxidation(st, i, order_sum):
    at = st.atoms[i]; el = at["el"]; v = valence(el)
    if at["charge"] != 0 and order_sum[i] == 0: return at["charge"]
    if st.kind.startswith("金属"): return 0
    if v is None:
        # 过渡金属中心：由配体/形式电荷粗估，标为形式电荷近似
        return at["formal"] if at["formal"] else None
    lone_e = (at["lone"] if at["lone"] and at["lone"] > 0 else 0) * 2 + at["radical"]
    assigned = lone_e + 2 * getattr(st, "_omitted_order", {}).get(i, 0)
    for bd in st.bonds:
        if bd["kind"] not in ("covalent", "coordinate", "delocalized"): continue
        if i not in (bd["a"], bd["b"]): continue
        other = st.atoms[bd["b"] if bd["a"] == i else bd["a"]]
        ea, eb = en(el), en(other["el"])
        if ea is None or eb is None or abs(ea - eb) < 1e-9:
            assigned += bd["order"]  # 平分：每键得 order 个电子
        elif ea > eb: assigned += 2 * bd["order"]
    return round(v - assigned, 2)

def build(cmp_):
    cid = cmp_["id"]
    if cmp_["category"] == "单质": st = single_struct(cmp_)
    elif (sp := special_struct(cid, cmp_)) is not None: st = sp
    elif cid in SMILES:
        smi, geo, basis, angle, hybrid = SMILES[cid]
        ctx = "benzene" if cid == "cmp-0170" else ("small" if cid in
              ("cmp-0026","cmp-0028","cmp-0167","cmp-0168","cmp-0169","cmp-0234") else "")
        st = struct_from_smiles(smi, "共价分子", geo, basis,
                                angle=angle, hybrid=hybrid, seed=cid, length_ctx=ctx)
        if cid in ("cmp-0026",): st.note = "水分子 V 形，氧有 2 对孤电子对；分子间氢键使沸点反常高。"
        st.transfer = "原子间以共用电子对结合（共价键）；共用电子视角显示每条键的共用电子对与孤对电子，极性键的电子对偏向电负性大的原子。"
    elif cid in IONIC:
        cat, ncat, an, nan, proto, waters, ccharge, note = IONIC[cid]
        st = ionic_struct(cat, ncat, an, nan, cmp_["name"], proto, waters, note, ccharge)
    else:
        raise ValueError(f"未路由物质: {cid} {cmp_['formula']} {cmp_['name']} {cmp_['category']}")
    return finalize(st, cmp_)

def main():
    data = json.loads(CHEM.read_text())
    compounds = data["compounds"]
    structures = []
    for cmp_ in compounds:
        st = build(cmp_)
        atoms = [dict(el=a["el"], x=round(float(a["pos"][0]), 3),
                      y=round(float(a["pos"][1]), 3), z=round(float(a["pos"][2]), 3),
                      charge=a["charge"], formal=a["formal"],
                      lone=(None if a["lone"] == -1 else a["lone"]),
                      oxidation=a["oxidation"], label=a["label"],
                      radical=a["radical"]) for a in st.atoms]
        bonds = []
        for bd in st.bonds:
            ea, eb = st.atoms[bd["a"]]["el"], st.atoms[bd["b"]]["el"]
            delta = None
            if en(ea) is not None and en(eb) is not None:
                delta = round(abs(en(ea) - en(eb)), 2)
            bonds.append(dict(a=bd["a"], b=bd["b"], order=bd["order"], kind=bd["kind"],
                              coordFrom=bd["coord_from"], length=bd["length"], deltaEN=delta))
        structures.append(dict(
            id=cmp_["id"], name=cmp_["name"], formula=cmp_["formula"],
            category=cmp_["category"], kind=st.kind, geometry=st.geometry,
            basis=st.basis, note=st.note, angle=st.angle, hybrid=st.hybrid,
            schematic=st.schematic, fragment=st.fragment, ions=st.ions,
            transfer=st.transfer, omittedHydrogens=st.omitted_h,
            atoms=atoms, bonds=bonds))
    elements = {sym: dict(z=z, cn=cn, en=e, valence=v, radius=r, hex=f"{h:06X}", metal=m)
                for sym, (z, cn, e, v, r, h, m) in ELEMENTS.items()}
    out = dict(version=1, caps=dict(maxAtoms=MAX_ATOMS, maxElectronDots=260,
                                    maxLonePairMarkers=120, fpsCap=60),
               elements=elements, structures=structures)
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")))
    kinds = Counter(s["kind"] for s in structures)
    print(f"structures={len(structures)} atoms={sum(len(s['atoms']) for s in structures)} "
          f"bonds={sum(len(s['bonds']) for s in structures)} bytes={OUT.stat().st_size}")
    for k, v in kinds.most_common(): print(f"  {k}: {v}")

if __name__ == "__main__":
    main()
