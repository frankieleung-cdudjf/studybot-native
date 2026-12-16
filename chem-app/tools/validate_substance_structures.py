#!/usr/bin/env python3
"""化境 ChemX 线C 覆盖校验：378 物质结构定义逐个核对。

独立于生成器内部状态，只读 chem-data.json + substance-structures.json：
覆盖计数（单质61+化合物317）、结构类型/原子数/键数/双视角数据齐全、
电荷守恒、氧化数和、价键饱和、电负性差复算、分子式原子数核对
（晶体片段/混合物/高分子/封顶省略氢为例外并逐个列名）、坐标有限、
键长模型范围、已知键长白名单。退出码非 0 表示有硬错误。
"""
import json, math, re, sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHEM = ROOT / "chem-app/ios/ChemLab/Resources/chem-data.json"
STRUCT = ROOT / "chem-app/ios/ChemLab/Resources/substance-structures.json"
SUB = str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789")

def parse_formula(f):
    s = f.translate(SUB).replace(" ", "")
    total = Counter()
    for part in s.split("·"):
        m = re.match(r"^(\d+(?:\.\d+)?)(?=[A-Z(\[])", part)
        coef, rest = (float(m.group(1)), part[m.end():]) if m else (1.0, part)
        total += Counter({k: v * coef for k, v in _group(rest).items()})
    return total

def _group(s):
    stack = [Counter()]; i = 0
    while i < len(s):
        c = s[i]
        if c in "([": stack.append(Counter()); i += 1
        elif c in ")]":
            i += 1; j = i
            while j < len(s) and s[j].isdigit(): j += 1
            top = stack.pop()
            for k, v in top.items(): stack[-1][k] += v * int(s[i:j] or 1)
            i = j
        elif c.isupper():
            sym = c; i += 1
            if i < len(s) and s[i].islower(): sym += s[i]; i += 1
            j = i
            while j < len(s) and s[j].isdigit(): j += 1
            stack[-1][sym] += int(s[i:j] or 1); i = j
        else: i += 1
    return stack[0]

# 分子式原子数不直接核对的例外（逐个列名+原因）：晶体片段/网络/混合物/高分子/经验式
FORMULA_EXCEPTIONS = {
    "cmp-0010": "金刚石网络片段", "cmp-0011": "石墨双层片段", "cmp-0012": "硅网络片段",
    "cmp-0007": "S₈ 环（式量 8 倍）", "cmp-0369": "双 S₈ 环堆积示意",
    "cmp-0009": "红磷链片段", "cmp-0370": "黑磷双层片段", "cmp-0371": "C₆₀ 分子（60 碳）",
    "cmp-0372": "石墨烯单层片段", "cmp-0373": "无定形碳无序片段",
    "cmp-0044": "SiO₂ 网络片段", "cmp-0046": "P₄O₁₀ 分子（经验式 P₂O₅ 的 2 倍）",
    "cmp-0239": "As₂O₃ 单元示意（实际 As₄O₆）", "cmp-0078": "硅酸链单元示意",
    "cmp-0088": "偏铝酸单元示意", "cmp-0182": "淀粉两单元片段", "cmp-0183": "纤维素两单元片段",
    "cmp-0231": "苯酚+甲醛双组分", "cmp-0232": "尿素+甲醛双组分",
    "cmp-0166": "混合盐主体+标注", "cmp-0317": "混合电解质主体+标注",
    "cmp-0140": "明矾晶胞片段+结晶水示意", "cmp-0309": "铬钾矾片段+结晶水示意",
    "cmp-0334": "硼砂片段+结晶水示意", "cmp-0151": "碱式碳酸铜片段",
    "cmp-0303": "碱式碳酸锌片段", "cmp-0341": "过碳酸钠加合物示意",
    "cmp-0215": "水杨酸根骨架示意", "cmp-0216": "苯甲酸根骨架示意",
    "cmp-0217": "山梨酸根骨架示意", "cmp-0342": "过硼酸钠示意+结晶水",
    "cmp-0066": "WO₃ 八面体网络片段", "cmp-0326": "MoO₃ 八面体网络片段",
    "cmp-0325": "V₂O₅ 层状网络片段", "cmp-0337": "钙钛矿晶胞片段",
}
KNOWN = {0.74, 1.21, 1.10, 1.99, 2.28, 2.67, 1.42, 1.16, 1.40, 1.34, 1.20, 1.54, 1.09, 0.96, 1.01, 1.27}
MAX_ORDER_SUM = {"H":1,"C":4,"N":4,"O":3,"F":1,"Cl":7,"Br":5,"I":7,"S":6,"P":5,
                 "B":4,"Si":4,"Al":6,"Se":6,"As":5,"Sb":5,"Te":6,"Ge":4,"Pb":4,"Bi":5}

def main():
    chem = json.loads(CHEM.read_text())["compounds"]
    doc = json.loads(STRUCT.read_text())
    structs = doc["structures"]; elements = doc["elements"]
    errors, warnings = [], []
    by_id = {s["id"]: s for s in structs}
    singles = [c for c in chem if c["category"] == "单质"]
    print(f"物质总数={len(chem)} 单质={len(singles)} 化合物={len(chem)-len(singles)} "
          f"结构定义={len(structs)}")
    if len(by_id) != len(structs): errors.append("结构 id 重复")
    missing = [c["id"] + " " + c["name"] for c in chem if c["id"] not in by_id]
    extra = [i for i in by_id if i not in {c['id'] for c in chem}]
    if missing: errors.append(f"缺结构 {len(missing)}: {missing}")
    if extra: errors.append(f"多余结构: {extra}")
    kinds = Counter(); formula_checked = formula_ok = 0
    charge_checked = oxidation_checked = 0
    max_atoms = max_bonds = 0
    for c in chem:
        s = by_id.get(c["id"])
        if not s: continue
        kinds[s["kind"]] += 1
        atoms, bonds = s["atoms"], s["bonds"]
        max_atoms = max(max_atoms, len(atoms)); max_bonds = max(max_bonds, len(bonds))
        tag = f"{c['id']} {c['name']}"
        if not (1 <= len(atoms) <= doc["caps"]["maxAtoms"]):
            errors.append(f"{tag} 原子数 {len(atoms)} 超封顶")
        if len(atoms) > 1 and not bonds: errors.append(f"{tag} 多原子无键")
        for field in ("kind", "geometry", "basis", "transfer"):
            if not s[field]: errors.append(f"{tag} 缺 {field}")
        # 双视角数据：共价/配位/离域键须有键级；离子/金属须有转移说明
        cov = [b for b in bonds if b["kind"] in ("covalent", "coordinate", "delocalized")]
        ion = [b for b in bonds if b["kind"] in ("ionic", "metallic")]
        if cov and any(b["order"] <= 0 for b in cov): errors.append(f"{tag} 共价键级≤0")
        if ion and not s["transfer"]: errors.append(f"{tag} 离子/金属缺电子转移说明")
        if any(b["kind"] == "coordinate" and b["coordFrom"] is None for b in bonds):
            errors.append(f"{tag} 配位键缺供体")
        # 坐标/键
        order_sum = [0.0] * len(atoms)
        for b in bonds:
            if not (0 <= b["a"] < len(atoms) and 0 <= b["b"] < len(atoms)):
                errors.append(f"{tag} 键下标越界"); continue
            pa, pb = atoms[b["a"]], atoms[b["b"]]
            d = math.dist((pa["x"], pa["y"], pa["z"]), (pb["x"], pb["y"], pb["z"]))
            if b["kind"] in ("covalent", "coordinate", "delocalized"):
                order_sum[b["a"]] += b["order"]; order_sum[b["b"]] += b["order"]
                if len(atoms) <= 80 and b["kind"] != "coordinate" and not (0.4 < d < 3.4): warnings.append(f"{tag} 模型键距 {d:.2f} 异常 {pa['el']}-{pb['el']}")
            if b["length"] is not None and b["length"] not in KNOWN:
                errors.append(f"{tag} 非白名单键长数值 {b['length']}")
            ea, eb = elements[pa["el"]]["en"], elements[pb["el"]]["en"]
            if ea is not None and eb is not None:
                if abs(abs(ea - eb) - (b["deltaEN"] or 0)) > 0.011:
                    errors.append(f"{tag} 电负性差复算不符")
        for a in atoms:
            if a["el"] not in elements: errors.append(f"{tag} 元素 {a['el']} 不在元素表")
            if not all(math.isfinite(a[k]) for k in "xyz"): errors.append(f"{tag} 坐标非有限")
        # 价键饱和（主族共价）
        for i, a in enumerate(atoms):
            cap = MAX_ORDER_SUM.get(a["el"])
            if cap and order_sum[i] > cap + 0.01:
                errors.append(f"{tag} {a['el']} 键级和 {order_sum[i]} 超价键上限 {cap}")
        # 电荷守恒：形式电荷 + 离子电荷 = 0（中性物质/片段按式量比）
        total_charge = sum(a["formal"] + a["charge"] for a in atoms)
        if s["kind"] == "共价分子" or s["kind"].startswith("单原子"):
            charge_checked += 1
            if total_charge != 0: errors.append(f"{tag} 分子总电荷 {total_charge}≠0")
        # 氧化数和（全部原子有氧化数且为分子时）
        if all(a["oxidation"] is not None for a in atoms) and s["kind"] == "共价分子" and not s["omittedHydrogens"]:
            oxidation_checked += 1
            if abs(sum(a["oxidation"] for a in atoms)) > 0.01:
                warnings.append(f"{tag} 氧化数和 {sum(a['oxidation'] for a in atoms)}≠0")
        # 分子式原子数核对
        if s["kind"] in ("共价分子", "单原子分子", "分子缔合（氢键）") \
                and c["id"] not in FORMULA_EXCEPTIONS:
            formula_checked += 1
            want = {k: int(v) for k, v in parse_formula(c["formula"]).items()}
            got = Counter(a["el"] for a in atoms)
            if s["omittedHydrogens"]: got["H"] += s["omittedHydrogens"]
            if dict(got) == want: formula_ok += 1
            else: errors.append(f"{tag} 原子数与化学式不符 got={dict(got)} want={want}")
    print("结构类型分布:", dict(kinds.most_common()))
    print(f"单结构最大原子={max_atoms} 最大键={max_bonds}")
    print(f"分子式原子数核对 {formula_ok}/{formula_checked}（例外 {len(FORMULA_EXCEPTIONS)} 个逐个列名于脚本）")
    print(f"电荷守恒核对(分子)={charge_checked} 氧化数和核对={oxidation_checked}")
    for w in warnings[:40]: print("WARN", w)
    if len(warnings) > 40: print(f"... 另有 {len(warnings)-40} 条警告")
    for e in errors: print("ERROR", e)
    print(f"结果: {'通过' if not errors else '失败'} errors={len(errors)} warnings={len(warnings)}")
    return 1 if errors else 0

if __name__ == "__main__":
    sys.exit(main())
