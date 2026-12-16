#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
化境 ChemX 周期表课本数值补全 / 校验（线D，2026-12-16）

数据口径（禁止编造，缺失保留 null 并在 UI 显示「—」）：
- 相对原子质量 massText：人教版高中化学附录元素周期表数值，与 IUPAC/CIAAW
  简化标准原子量一致（如 Fe 55.845、Cu 63.546）；无稳定同位素元素按课本
  以方括号标最长寿命同位素质量数（如 Tc [98]、Pm [145]，课本口径；
  IUPAC 2021 表 Tc 作 [97]，此处从课本 [98] 并在报告中注明）。
  数值字段 mass 不改（供计算器用），massText 保留尾零与方括号原样展示。
- 价电子排布 valenceConfig：由基态电子排布 electronConfig 按课本规则导出
  （主族 ns/np；副族/VIII/IB/IIB 含 (n-1)d；镧系/锕系含 (n-2)f 与 (n-1)d），
  如 Fe 3d⁶4s²、Cu 3d¹⁰4s¹、Cl 3s²3p⁵。valenceElectrons 为其电子数之和。
- 电子层排布 shellConfig：由基态电子排布展开稀有气体芯后按主量子数求和，
  如 Na「K2 L8 M1」；脚本断言各层之和 == 原子序数。
- 常见化合价 oxidationStates：高中常用氧化态（主要价态在前）；
  超重元素无已知常见化合价，只标「预测」价态，不冒充实测。
- 电负性 electronegativity / 原子半径 atomicRadiusPm /
  第一电离能 firstIonizationEnergyKJ：沿用 chem-data.json 既有精选值
  （Pauling 电负性；半径为经验/共价近似 pm，不同定义数值不同；
  电离能 kJ/mol 取整）。无可靠值者（He/Ne/Ar 电负性、Rf 起超重元素等）
  保留 null，不填假数。
- 分区 block（s/p/d/ds/f 区）、metallicity、category 沿用既有字段；
  仅修正 Lv/Ts/Og 的 metallicity 为「未知（预测…）」，原「金属」无依据。

用法：
  python3 chem-app/tools/periodic_data.py --write   # 补全三份 chem-data.json
  python3 chem-app/tools/periodic_data.py --check   # 只校验并打印计数/抽查表
三份数据须保持一致：shared（源）/ android assets / ios Resources，
CI 构建前由 shared 同步覆盖另两份。
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FILES = [
    ROOT / "chem-app/shared/chem-data.json",
    ROOT / "chem-app/android/app/src/main/assets/chem-data.json",
    ROOT / "chem-app/ios/ChemLab/Resources/chem-data.json",
]

# 相对原子质量课本展示值（Z=1..118）。方括号=无稳定同位素，
# 括号内为最长寿命同位素质量数（课本口径）。
MASS_TEXT = (
    "1.008 4.0026 6.94 9.0122 10.81 12.011 14.007 15.999 18.998 20.180 "
    "22.990 24.305 26.982 28.085 30.974 32.06 35.45 39.948 "
    "39.098 40.078 44.956 47.867 50.942 52.00 54.938 55.845 58.933 58.693 "
    "63.546 65.38 69.723 72.630 74.922 78.971 79.904 83.798 "
    "85.468 87.62 88.906 91.224 92.906 95.95 [98] 101.07 102.91 106.42 "
    "107.87 112.41 114.82 118.71 121.76 127.60 126.90 131.29 "
    "132.91 137.33 138.91 140.12 140.91 144.24 [145] 150.36 151.96 157.25 "
    "158.93 162.50 164.93 167.26 168.93 173.05 174.97 178.49 180.95 183.84 "
    "186.21 190.23 192.22 195.08 196.97 200.59 204.38 207.2 208.98 [209] "
    "[210] [222] [223] [226] [227] 232.04 231.04 238.03 [237] [244] [243] "
    "[247] [247] [251] [252] [257] [258] [259] [266] [267] [268] [269] "
    "[270] [277] [278] [281] [282] [285] [286] [289] [290] [293] [294] [294]"
).split()

# 常见化合价/氧化态（Z=1..118，主要价态在前；超重元素只标预测）
OXIDATION = [
    "+1、-1", "0（无常见化合物）", "+1", "+2", "+3", "-4、+2、+4",
    "-3、+1、+2、+3、+4、+5", "-2、-1", "-1", "0（无常见化合物）",
    "+1", "+2", "+3", "+4、-4", "-3、+3、+5", "-2、+4、+6",
    "-1、+1、+3、+5、+7", "0（无常见化合物）",
    "+1", "+2", "+3", "+4、+3、+2", "+5、+4、+3、+2", "+6、+3、+2",
    "+7、+6、+4、+3、+2", "+3、+2", "+3、+2", "+2、+3", "+2、+1", "+2",
    "+3", "+4、+2", "+5、+3、-3", "+6、+4、-2", "-1、+1、+3、+5、+7", "+2",
    "+1", "+2", "+3", "+4", "+5、+3", "+6、+5、+4", "+7、+4",
    "+8、+6、+4、+3、+2", "+3", "+2、+4", "+1", "+2", "+3、+1",
    "+4、+2", "+5、+3、-3", "+6、+4、-2", "-1、+1、+5、+7", "+6、+4、+2",
    "+1", "+2", "+3", "+4、+3", "+3", "+3", "+3", "+3、+2", "+3、+2",
    "+3", "+3、+4", "+3", "+3", "+3", "+3", "+3、+2", "+3",
    "+4", "+5", "+6", "+7、+6、+4", "+8、+6、+4", "+4、+3", "+4、+2",
    "+3、+1", "+2、+1", "+1、+3", "+2、+4", "+3、+5", "+4、+2",
    "-1、+1、+5", "+2",
    "+1", "+2", "+3", "+4", "+5、+4", "+6、+5、+4、+3",
    "+5、+6、+4、+3", "+4、+6、+5、+3", "+3、+5、+6", "+3", "+3、+4",
    "+3", "+3", "+3", "+3、+2", "+2、+3", "+3",
    "无已知常见化合价（预测+4）", "无已知常见化合价（预测+5）",
    "无已知常见化合价（预测+6）", "无已知常见化合价（预测+7）",
    "无已知常见化合价（预测+8）", "无已知常见化合价（预测+3、+6）",
    "无已知常见化合价（预测+2、+4）", "无已知常见化合价（预测+1、+3）",
    "无已知常见化合价（预测+2）", "无已知常见化合价（预测+1、+3）",
    "无已知常见化合价（预测+2、+4）", "无已知常见化合价（预测+1、+3）",
    "无已知常见化合价（预测+2、+4）", "无已知常见化合价（预测-1、+1、+5）",
    "无已知常见化合价（预测+2、+4）",
]

# metallicity 修正：原数据 Lv/Ts/Og 标「金属」无实测依据
METALLICITY_FIX = {
    "Lv": "未知（预测类金属/金属）",
    "Ts": "未知（预测卤素类非金属）",
    "Og": "未知（预测稀有气体类）",
}

SUP = {"⁰": 0, "¹": 1, "²": 2, "³": 3, "⁴": 4,
       "⁵": 5, "⁶": 6, "⁷": 7, "⁸": 8, "⁹": 9}
CORE = {  # 稀有气体芯的轨道排布（展开求电子层用）
    "He": [(1, "s", 2)],
    "Ne": [(1, "s", 2), (2, "s", 2), (2, "p", 6)],
    "Ar": [(1, "s", 2), (2, "s", 2), (2, "p", 6), (3, "s", 2), (3, "p", 6)],
    "Kr": [(1, "s", 2), (2, "s", 2), (2, "p", 6), (3, "s", 2), (3, "p", 6),
           (3, "d", 10), (4, "s", 2), (4, "p", 6)],
    "Xe": [(1, "s", 2), (2, "s", 2), (2, "p", 6), (3, "s", 2), (3, "p", 6),
           (3, "d", 10), (4, "s", 2), (4, "p", 6), (4, "d", 10),
           (5, "s", 2), (5, "p", 6)],
    "Rn": [(1, "s", 2), (2, "s", 2), (2, "p", 6), (3, "s", 2), (3, "p", 6),
           (3, "d", 10), (4, "s", 2), (4, "p", 6), (4, "d", 10),
           (4, "f", 14), (5, "s", 2), (5, "p", 6), (5, "d", 10),
           (6, "s", 2), (6, "p", 6)],
}
ORBITAL = re.compile(r"([1-7])([spdf])([⁰¹²³⁴⁵⁶⁷⁸⁹]+)")


def parse_config(config):
    """'[Ar] 3d⁶ 4s²' -> (芯符号或None, [(n, 轨道, 电子数, 原文), ...])"""
    core = None
    m = re.match(r"\[([A-Z][a-z]?)\]\s*", config)
    rest = config
    if m:
        core = m.group(1)
        rest = config[m.end():]
    orbitals = []
    for n, kind, sup in ORBITAL.findall(rest):
        count = int("".join(str(SUP[c]) for c in sup))
        orbitals.append((int(n), kind, count, f"{n}{kind}{sup}"))
    return core, orbitals


def valence_config(el):
    """课本价电子排布：主族只取 ns/np，副族含 (n-1)d，f 区含 (n-2)f。"""
    _, orbitals = parse_config(el["electronConfig"])
    period, block = el["period"], el["block"]
    kept = []
    for n, kind, count, text in orbitals:
        if block == "p区" and n < period:
            continue  # 如 Ga 的 3d¹⁰、Au 的 4f¹⁴ 不计入主族价电子
        if block in ("d区", "ds区") and kind == "f":
            continue  # Hf 5d²6s²、Au 5d¹⁰6s¹，不带已填满的 4f¹⁴/5f¹⁴
        kept.append((n, kind, count, text))
    return "".join(t for _, _, _, t in kept), sum(c for _, _, c, _ in kept)


def shell_config(el):
    """电子层排布：展开芯后按主量子数求和，如 Na -> 'K2 L8 M1'。"""
    core, orbitals = parse_config(el["electronConfig"])
    shells = {}
    for n, _kind, count in (CORE[core] if core else []):
        shells[n] = shells.get(n, 0) + count
    for n, _kind, count, _text in orbitals:
        shells[n] = shells.get(n, 0) + count
    assert sum(shells.values()) == el["z"], (el["symbol"], shells)
    letters = "KLMNOPQ"
    return " ".join(f"{letters[n - 1]}{shells[n]}" for n in sorted(shells))


def enrich(elements):
    assert len(elements) == 118, len(elements)
    assert len(MASS_TEXT) == 118 and len(OXIDATION) == 118
    for i, el in enumerate(sorted(elements, key=lambda e: e["z"])):
        assert el["z"] == i + 1, el
        valence, valence_count = valence_config(el)
        el["massText"] = MASS_TEXT[i]
        el["valenceConfig"] = valence
        el["valenceElectrons"] = valence_count
        el["shellConfig"] = shell_config(el)
        el["oxidationStates"] = OXIDATION[i]
        if el["symbol"] in METALLICITY_FIX:
            el["metallicity"] = METALLICITY_FIX[el["symbol"]]
    return elements


def check(elements, label):
    els = sorted(elements, key=lambda e: e["z"])
    def count(key):
        return sum(1 for e in els if e.get(key) not in (None, "", 0, -1))
    print(f"[{label}] 元素 {len(els)}，Z {els[0]['z']}..{els[-1]['z']}，"
          f"缺号 {sorted(set(range(1, 119)) - {e['z'] for e in els})}")
    for key in ("massText", "valenceConfig", "shellConfig", "oxidationStates",
                "electronConfig", "block", "metallicity", "category",
                "name", "english", "symbol"):
        print(f"  {key}: {count(key)}/118 非空")
    for key in ("electronegativity", "atomicRadiusPm",
                "firstIonizationEnergyKJ"):
        missing = [e["symbol"] for e in els if e.get(key) is None]
        print(f"  {key}: {count(key)}/118 有值，缺失保留 null: {missing}")
    bracket = [f"{e['symbol']}{e['massText']}" for e in els
               if str(e.get("massText", "")).startswith("[")]
    print(f"  方括号质量数 {len(bracket)} 个: {' '.join(bracket)}")
    # 一致性断言：电子层和=Z、价电子数=价层排布电子数、mass 与 massText 数值一致
    for e in els:
        assert shell_config(e) == e["shellConfig"], e["symbol"]
        v, vc = valence_config(e)
        assert v == e["valenceConfig"] and vc == e["valenceElectrons"], e["symbol"]
        assert abs(float(e["massText"].strip("[]")) - e["mass"]) < 0.005, e["symbol"]
    print("  断言通过: 电子层和=Z、价电子排布/数一致、massText 与 mass 数值一致")
    print("  抽查: Z 符号 相对原子质量 价电子排布 电子层 化合价 电负性 半径pm 电离能")
    for sym in ("H", "C", "O", "Na", "Cl", "Fe", "Cu", "Zn", "Ag", "Au",
                "U", "Tc", "Pm"):
        e = next(x for x in els if x["symbol"] == sym)
        print(f"    {e['z']} {sym} {e['massText']} {e['valenceConfig']} "
              f"{e['shellConfig']} {e['oxidationStates']} "
              f"{e['electronegativity']} {e['atomicRadiusPm']} "
              f"{e['firstIonizationEnergyKJ']}")


def main():
    write = "--write" in sys.argv
    blobs = []
    for path in FILES:
        data = json.loads(path.read_text(encoding="utf-8"))
        if write:
            enrich(data["elements"])
            # indent=1 与原文件格式一致（已验证 round-trip 逐字节相同），
            # 新字段追加在元素对象末尾，diff 只含新增行。
            path.write_text(
                json.dumps(data, ensure_ascii=False, indent=1) + "\n",
                encoding="utf-8")
            print(f"已写入 {path.relative_to(ROOT)}")
        blobs.append(path.read_bytes())
        check(data["elements"], str(path.relative_to(ROOT)))
    assert len(set(blobs)) == 1, "三份 chem-data.json 不一致"
    print("三份 chem-data.json 逐字节一致，JSON 合法")


if __name__ == "__main__":
    main()
