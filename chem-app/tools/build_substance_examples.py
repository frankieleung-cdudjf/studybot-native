#!/usr/bin/env python3
"""化境 ChemX 物质例题“真相关”重构（任务F，只出 IPA 方向）。

输入：
  - chem-app/ios/ChemLab/Resources/chem-data.json（378 物质，含单质 61）
  - shared-data/mock-papers/*.json + shared-data/papers-structured/*.json
    （StudyBot 化学题库：模拟 + 真题化学部分）
  - chem-app/shared/chem-questions.json（现有 53 题精选，用于审计）

真相关标准（硬门槛，缺一不入选为题库题）：
  题干核心考查该物质的性质/反应/制备/检验/计算——物质中文名/俗名/化学式
  必须出现在题干中（仅选项陪衬、仅解析提及、仅类别标签蹭到都不算）；
  换掉该物质题目不成立。同分子式异构体仅靠化学式命中不算（须中文名命中）；
  长名遮蔽（“硫酸”不因“硫酸铜”命中）。题图题（figure 字段或题干引用图/表）
  一律跳过不伪造；印刷/乱码/LaTeX 残留跳过；答案须带题库双验/独立复算
  标记且与解析一致性机检通过，否则跳过并计数披露。

题库无真相关合格题的物质用原创题补齐（标注“原创题”）：
  原创题由物质自身数据（反应方程式配平校验、摩尔质量公式复算、制备/检验/
  用途/性质字段）构造，答案由构造过程自验；重要物质另有手写原创题。

输出：
  - chem-app/ios/ChemLab/Resources/substance-examples.json（iOS 打包）
  - CHEMX-SUBSTANCE-EXAMPLES-REPORT.md（审计与覆盖计数，仓库根）
不改 shared/安卓 chem-questions.json（53 题），避免与安卓线互相覆盖；
集成时以本文件为 iOS 例题源，安卓同步另行决策。
"""
import json
import re
import glob
import hashlib
import collections
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHEM_DATA = ROOT / "chem-app/ios/ChemLab/Resources/chem-data.json"
OLD53 = ROOT / "chem-app/shared/chem-questions.json"
OUT_JSON = ROOT / "chem-app/ios/ChemLab/Resources/substance-examples.json"
OUT_REPORT = ROOT / "CHEMX-SUBSTANCE-EXAMPLES-REPORT.md"

SUB = str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789")
SUP = str.maketrans("⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻", "0123456789+-")
IMPORTANT = ["二氧化硫", "氯气", "钠", "铁", "铝", "铜", "硫", "氮气", "氧气",
             # 重要单质（任务K集成：E线新单质+既有高频单质均≥3题）
             "氢气", "溴", "碘", "硅", "镁", "锌", "钾", "钙", "氟气",
             "锂", "铬", "锰", "硒", "碳（石墨）", "磷（白磷）"]
TARGET = 2
TARGET_IMPORTANT = 3


def norm(s):
    return (s or "").translate(SUB).translate(SUP)


def plain_formula(f):
    return norm(f).replace(" ", "")


# ---------- 化学式解析（摩尔质量复算 / 方程式配平校验） ----------
ATOMIC = {
    "H": 1.008, "He": 4.003, "Li": 6.94, "Be": 9.012, "B": 10.81, "C": 12.011,
    "N": 14.007, "O": 15.999, "F": 18.998, "Na": 22.99, "Mg": 24.305,
    "Al": 26.982, "Si": 28.085, "P": 30.974, "S": 32.06, "Cl": 35.45,
    "K": 39.098, "Ca": 40.078, "Cr": 51.996, "Mn": 54.938, "Fe": 55.845,
    "Co": 58.933, "Ni": 58.693, "Cu": 63.546, "Zn": 65.38, "Br": 79.904,
    "Ag": 107.868, "I": 126.904, "Ba": 137.327, "Pb": 207.2, "Hg": 200.592,
    "Sn": 118.71, "Ti": 47.867, "V": 50.942, "Mo": 95.95, "W": 183.84,
    "Zr": 91.224, "Ce": 140.116, "Y": 88.906, "As": 74.922, "Sr": 87.62,
    "Rb": 85.468, "Cs": 132.91, "Be": 9.012, "Ti": 47.867, "V": 50.942,
    "Co": 58.933, "Ni": 58.693, "Cd": 112.41, "Au": 196.97, "Pt": 195.08,
    "W": 183.84, "Ga": 69.723, "Sn": 118.71, "Pb": 207.2, "Bi": 208.98,
    "B": 10.81, "Ge": 72.63, "Sb": 121.76, "Te": 127.6, "Se": 78.971,
    "Ne": 20.18, "Ar": 39.948, "Kr": 83.798, "Xe": 131.29, "He": 4.003,
}


def parse_formula(f):
    """返回 {元素: 个数}，解析失败返回 None。支持括号/方括号/水合物·。"""
    s = plain_formula(f).replace("[", "(").replace("]", ")")
    total = collections.Counter()
    for part in s.split("·"):
        if not part:
            continue
        m = re.match(r"^(\d+(?:\.\d+)?)(?=[A-Z(])", part)
        coef = 1.0
        if m and not re.match(r"^\d+$", part):
            coef = float(m.group(1))
            part = part[m.end():]
        stack = [collections.Counter()]
        i = 0
        ok = True
        while i < len(part):
            ch = part[i]
            if ch == "(":
                stack.append(collections.Counter())
                i += 1
            elif ch == ")":
                if len(stack) < 2:
                    ok = False
                    break
                top = stack.pop()
                i += 1
                m2 = re.match(r"\d+", part[i:])
                mult = int(m2.group()) if m2 else 1
                if m2:
                    i += len(m2.group())
                for el, n in top.items():
                    stack[-1][el] += n * mult
            elif ch.isupper():
                el = ch
                if i + 1 < len(part) and part[i + 1].islower():
                    el += part[i + 1]
                    i += 1
                i += 1
                m2 = re.match(r"\d+", part[i:])
                n = int(m2.group()) if m2 else 1
                if m2:
                    i += len(m2.group())
                stack[-1][el] += n
            else:
                ok = False
                break
        if not ok or len(stack) != 1:
            return None
        for el, n in stack[0].items():
            total[el] += n * coef
    return dict(total) if total else None


def molar_mass(f):
    comp = parse_formula(f)
    if not comp or any(el not in ATOMIC for el in comp):
        return None
    return sum(ATOMIC[el] * n for el, n in comp.items())


def split_equation(eq):
    """拆方程式两侧物种 [(系数, 化学式), ...]，失败返回 None。"""
    s = norm(eq).replace("⇌", "=").replace("→", "=")
    if s.count("=") != 1:
        return None
    sides = []
    for side in s.split("="):
        species = []
        for raw in side.split("+"):
            t = raw.strip()
            t = re.sub(r"[↑↓]$", "", t).strip()
            t = re.sub(r"\((s|l|g|aq)\)$", "", t).strip()
            if not t:
                return None
            m = re.match(r"^(\d+)(?=[A-Z(])", t)
            coef = int(m.group(1)) if m else 1
            formula = t[m.end():] if m else t
            if parse_formula(formula) is None:
                return None
            species.append((coef, formula))
        sides.append(species)
    return sides


def equation_balanced(eq):
    sides = split_equation(eq)
    if not sides:
        return False
    totals = []
    for species in sides:
        tot = collections.Counter()
        for coef, formula in species:
            for el, n in parse_formula(formula).items():
                tot[el] += coef * n
        totals.append(tot)
    return totals[0] == totals[1]


# ---------- 现有 53 题审计 ----------
# 逐题人工判定（核心物质 / 真相关·弱相关·无关 / 理由）。判定口径见文件头。
AUDIT53 = {
    "builtin-c01": ("碳酸钠", "真相关", "俗名与水解碱性为题干核心"),
    "builtin-c02": ("碳酸氢钠", "真相关", "热分解产物为题干核心"),
    "builtin-c03": ("氯化铁(Fe³⁺)", "真相关", "Fe³⁺特征检验为题干核心"),
    "builtin-c04": ("氯气/次氯酸", "真相关", "氯水漂白成分是核心"),
    "builtin-c05": ("二氧化硫", "真相关", "可逆漂白是核心"),
    "builtin-c06": ("氨气", "真相关", "氨的干燥剂选择是核心"),
    "builtin-c07": ("硫酸/铜", "真相关", "浓硫酸双重性质是核心"),
    "builtin-c08": ("铝/氧化铝/氢氧化铝", "真相关", "两性是核心"),
    "builtin-c09": ("氨气/氮气", "真相关", "合成氨平衡移动是核心"),
    "builtin-c10": ("锌/铜", "真相关", "原电池电极判断是核心"),
    "builtin-c11": ("盐酸", "真相关", "盐酸pH计算是核心"),
    "builtin-c12": ("氯化银", "真相关", "同离子效应是核心"),
    "builtin-c13": ("乙醇/乙醛", "真相关", "催化氧化产物是核心"),
    "builtin-c14": ("苯", "真相关", "苯的结构与取代是核心"),
    "builtin-c15": ("葡萄糖", "真相关", "醛基检验是核心"),
    "builtin-c16": ("钠/镁/铝", "真相关", "三元素递变对比，任一物质页均真相关"),
    "builtin-c17": ("无特定物质", "无关", "离子共存通用题，不考查某一物质"),
    "builtin-c18": ("氯化钠", "真相关", "物质的量计算以NaCl为载体且不可替换数据"),
    "builtin-c19": ("乙酸乙酯/碳酸钠", "真相关", "饱和碳酸钠作用是核心"),
    "builtin-c20": ("氯化钠/氯气", "真相关", "电解食盐水阳极产物是核心"),
    "builtin-s01": ("过氧化钠", "真相关", "与CO₂反应计算是核心"),
    "builtin-s02": ("铁/硫酸", "真相关", "铁与稀硫酸反应计算是核心"),
    "builtin-s03": ("盐酸/氢氧化钠", "真相关", "滴定计算是核心"),
    "builtin-s04": ("氮气/氨气", "真相关", "合成氨转化率是核心"),
    "builtin-s05": ("铝/氧化铁", "真相关", "铝热反应是核心"),
    "builtin-s06": ("二氧化硫", "真相关", "还原性判断是核心"),
    "builtin-s07": ("乙酸乙酯/乙酸/乙醇", "真相关", "酯化制备是核心"),
    "builtin-s08": ("锌/铜/硫酸铜", "真相关", "双液原电池是核心"),
    "builtin-s09": ("氯化钠", "真相关", "晶胞均摊是核心"),
    "builtin-s10": ("氯化钠", "弱相关", "配制操作通用，NaCl仅为称量载体，换溶质题目基本成立"),
    "builtin-s11": ("氯气", "真相关", "氯气制法全流程是核心"),
    "builtin-s12": ("碳酸钠/碳酸氢钠", "真相关", "除杂转化是核心"),
    "builtin-s13": ("碳/一氧化碳/二氧化碳", "真相关", "盖斯定律以碳的燃烧为核心数据"),
    "builtin-s14": ("氯化银", "真相关", "Ksp计算是核心"),
    "bq-na-1": ("钠", "真相关", "钠与水现象是核心"),
    "bq-cl2-1": ("氯气/盐酸", "真相关", "制氯气氧化还原比是核心"),
    "bq-fe-1": ("氯化亚铁(Fe²⁺)", "真相关", "Fe²⁺检验操作是核心"),
    "bq-al-1": ("铝/氧化铝/氢氧化铝", "弱相关", "题干只问两性物质类别，物质在选项中，作陪衬式命中"),
    "bq-nh3-1": ("氨气/氮气", "真相关", "合成氨条件选择是核心"),
    "bq-eq-1": ("二氧化氮/四氧化二氮", "真相关", "平衡颜色变化是核心"),
    "bq-h2so4-1": ("硫酸/铜", "真相关", "浓硫酸性质是核心"),
    "bq-na2co3-1": ("碳酸钠/碳酸氢钠", "真相关", "鉴别试剂选择是核心"),
    "bq-galv-1": ("锌/铜", "真相关", "原电池判断是核心（与builtin-c10同型重复）"),
    "bq-titr-1": ("盐酸/氢氧化钠", "弱相关", "滴定误差通用操作，酸碱仅为载体"),
    "bq-org-1": ("乙醇", "真相关", "乙醇消去条件与产物是核心"),
    "bq-benz-1": ("苯/溴", "真相关", "苯的取代是核心"),
    "bq-crystal-1": ("碳(金刚石/石墨)", "真相关", "同素异形体对比是核心"),
    "bq-so2-1": ("二氧化硫", "真相关", "SO₂通入溶液现象是核心"),
    "bq-calc-1": ("铁/硫酸铜/铜", "真相关", "置换反应计算是核心"),
    "bq-calc-2": ("盐酸/氢氧化钠", "弱相关", "pH混合计算通用，酸碱仅为载体"),
    "bq-eq-2": ("氮气/氨气", "真相关", "合成氨平衡计算是核心（与builtin-s04同型）"),
    "bq-gas-1": ("氯气/盐酸", "真相关", "被氧化HCl计算是核心"),
    "bq-org-2": ("乙酸乙酯/乙酸/乙醇", "真相关", "酯化制备是核心（与builtin-s07同型重复）"),
}


def main():
    data = json.loads(CHEM_DATA.read_text(encoding="utf-8"))
    compounds = data["compounds"]
    by_id = {c["id"]: c for c in compounds}
    by_name = {}
    for c in compounds:
        by_name.setdefault(c["name"], []).append(c)
    formula_owners = collections.defaultdict(list)
    for c in compounds:
        formula_owners[plain_formula(c["formula"])].append(c["id"])
    all_names = sorted({c["name"] for c in compounds}, key=len, reverse=True)

    # ---------- 题库池 ----------
    pool = []
    for pat, kind in [("shared-data/mock-papers/*.json", "模拟"),
                      ("shared-data/papers-structured/*.json", "真题")]:
        for p in sorted(glob.glob(str(ROOT / pat))):
            d = json.loads(Path(p).read_text(encoding="utf-8"))
            for q in d.get("questions", []):
                if q.get("subject") == "化学":
                    q = dict(q)
                    q["_pool"] = kind
                    q["_paperNote"] = d.get("answerNote", "")
                    pool.append(q)
    pool_by_id = {}
    for q in pool:
        pool_by_id.setdefault(q.get("id", ""), q)

    # ---------- 文本清洗（LaTeX 转普通写法、电荷上标、去内部话术） ----------
    SUPMAP = str.maketrans("0123456789+-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻")
    SUBMAP = str.maketrans("0123456789", "₀₁₂₃₄₅₆₇₈₉")

    SUBLETTER = {"a": "ₐ", "e": "ₑ", "h": "ₕ", "i": "ᵢ", "j": "ⱼ",
                 "k": "ₖ", "l": "ₗ", "m": "ₘ", "n": "ₙ", "o": "ₒ",
                 "p": "ₚ", "r": "ᵣ", "s": "ₛ", "t": "ₜ", "u": "ᵤ",
                 "v": "ᵥ", "x": "ₓ", "A": "ₐ", "-": "₋", "+": "₊"}
    ELEMENTS = ("H He Li Be B C N O F Ne Na Mg Al Si P S Cl Ar K Ca Sc Ti "
                "V Cr Mn Fe Co Ni Cu Zn Ga Ge As Se Br Kr Rb Sr Y Zr Nb Mo "
                "Tc Ru Rh Pd Ag Cd In Sn Sb Te I Xe Cs Ba La Ce Pr Nd Pm Sm "
                "Eu Gd Tb Dy Ho Er Tm Yb Lu Hf Ta W Re Os Ir Pt Au Hg Tl Pb "
                "Bi Po At Rn").split()

    def subscript_plain_formulas(s):
        """普通写法化学式数字转下标（H2O→H₂O、Fe2(SO4)3→Fe₂(SO₄)₃）；
        只转能完整解析为元素序列的词元，变量/单位/编号不动。"""
        def parse(tok):
            i, has_digit, out = 0, False, ""
            while i < len(tok):
                if tok[i] in "()[]":
                    out += tok[i]; i += 1
                    while i < len(tok) and tok[i].isdigit():
                        out += tok[i].translate(SUBMAP)
                        has_digit = True; i += 1
                    continue
                matched = None
                for el in sorted(ELEMENTS, key=len, reverse=True):
                    if tok.startswith(el, i):
                        matched = el; break
                if not matched:
                    return None
                out += matched; i += len(matched)
                while i < len(tok) and tok[i].isdigit():
                    out += tok[i].translate(SUBMAP)
                    has_digit = True; i += 1
            return out if has_digit else None

        def repl(m):
            tok = m.group(0)
            if tok in ("cm3", "m3", "dm3", "mm3"):
                return tok
            return parse(tok) or tok
        return re.sub(r"(?<![A-Za-z0-9])(?:[A-Z][a-z]?\d*|\([A-Z][^()]*\)\d*|"
                      r"\[[A-Z][^\[\]]*\]\d*)+(?![A-Za-z0-9])", repl, s)

    def clean_text(t):
        s = t or ""
        s = s.replace("$", "")
        # 全角数学符号转常规写法（方程式＋＝＜＞等）
        s = s.translate(str.maketrans("＋＝＜＞－［］═", "+=<->[]="))
        s = s.replace("===", "=").replace("-->", "→")
        s = re.sub(r"\\mathrm\{([^}]*)\}", r"\1", s)
        s = re.sub(r"\\text\{([^}]*)\}", r"\1", s)
        s = re.sub(r"\\sqrt\{([^{}]+)\}", r"√\1", s)
        s = s.replace("\\times", "×").replace("\\cdot", "·")
        s = s.replace("\\le", "≤").replace("\\ge", "≥")
        s = s.replace("\\Delta", "Δ").replace("\\rightarrow", "→")
        s = s.replace("\\rightleftharpoons", "⇌").replace("\\uparrow", "↑")
        s = s.replace("\\downarrow", "↓").replace("\\approx", "≈")
        def sub_brace(m):
            inner = m.group(1)
            if re.fullmatch(r"[一-鿿]+", inner):
                return m.group(0)  # _{正} 等保留基线偏移标记
            return "".join(SUBLETTER.get(ch, ch.translate(SUBMAP))
                           for ch in inner)
        s = re.sub(r"_\{([^{}]+)\}", sub_brace, s)
        s = re.sub(r"(?<=[A-Za-z)\]])_(\d)", lambda m: m.group(1).translate(SUBMAP), s)
        s = s.replace("K_w", "Kw")
        s = re.sub(r"(?<![A-Za-z])Ka([12])", lambda m: "Kₐ" + m.group(1).translate(SUBMAP), s)
        s = re.sub(r"([A-Z])==([A-Z])", r"\1=\2", s)
        s = re.sub(r"(?<=[A-Za-z])_A(?![A-Za-z])", "ₐ", s)
        # 斜杠分数转横杠分数标记（手写式，渲染组件确认）
        s = re.sub(r"(?<![\w/.])(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)"
                   r"(?![\w/])", r"\\frac{\1}{\2}", s)
        s = re.sub(r"(?<![\w/.])([a-z])\s*/\s*(\d+)(?![\w/])",
                   r"\\frac{\1}{\2}", s)
        s = re.sub(r"\^\{([0-9.+-]+)\}",
                   lambda m: m.group(1).replace(".", "·").translate(SUPMAP), s)
        s = re.sub(r"\^\{([0-9]+[+-])",
                   lambda m: m.group(1).translate(SUPMAP), s)
        s = re.sub(r"\^([0-9+-])", lambda m: m.group(1).translate(SUPMAP), s)
        # 电荷普通写法 -> 上标；多原子离子先行（NH4+→NH₄⁺、CO32-→CO₃²⁻），
        # 再单元素离子（Fe3+→Fe³⁺），最后普通化学式数字下标。
        def poly_charge(m):
            base = re.sub(r"\d", lambda d: d.group(0).translate(SUBMAP),
                          m.group(1))
            return base + (m.group(2) + m.group(3)).translate(SUPMAP)
        s = re.sub(r"(?<![A-Za-z0-9])(NH4|H3O|HCO3|HSO4|CO3|SO4|NO3|PO4|"
                   r"CrO4|MnO4|ClO3|ClO4|OH)([23]?)([+-])(?![0-9A-Za-z])",
                   poly_charge, s)
        s = re.sub(r"(?<![A-Za-z0-9])(Fe|Al|Ca|Mg|Zn|Cu|Ba|Sr|Mn|Co|Ni|"
                   r"Pb|Sn|Hg|Cr|Cd|Ga|In|Bi|Sb|Au|Pt|Pd|S|O)([23])([+-])"
                   r"(?![0-9A-Za-z])",
                   lambda m: m.group(1) + (m.group(2) + m.group(3))
                   .translate(SUPMAP), s)
        s = re.sub(r"(?<=\])([1-4])([+-])(?![0-9A-Za-z])",
                   lambda m: (m.group(1) + m.group(2)).translate(SUPMAP), s)
        s = subscript_plain_formulas(s)
        s = re.sub(r"(?<=[A-Za-z₀-₉)])([+-])(?=[\s，。；：、）)]|$)",
                   lambda m: m.group(1).translate(SUPMAP), s)
        # 汉字语境半角标点转全角；含汉字括号组转全角括号
        s = re.sub(r"([一-鿿]),", r"\1，", s)
        s = re.sub(r"([一-鿿]);", r"\1；", s)
        s = re.sub(r"([一-鿿]):", r"\1：", s)
        s = re.sub(r"(?<=[A-Za-z₀-₉])\+(?=\()", " + ", s)
        s = re.sub(r"\(([^()]*[一-鿿][^()]*)\)",
                   lambda m: "（" + m.group(1).replace(",", "，") + "）", s)
        # 内部话术括注
        s = re.sub(r"[（(][^）)]*(?:原卷|独立复算|双验|预览|官方答案|自制|题干据|选项化学式据)[^）)]*[）)]", "", s)
        s = re.sub(r"(?:原参考答案对照|官方答案核对|自制复算|独立复算|双验一致|与原参考答案双验一致|与官方答案一致)[^。；：:]*[。；：:]?", "", s)
        s = re.sub(r"^双验[（(][^）)]*[）)]\s*[:：]?\s*", "", s)
        s = re.sub(r"^双验\s*[:：]\s*", "", s)
        s = re.sub(r"官方答案\s*[A-D]\s*[；;，,]\s*", "", s)
        s = re.sub(r"（无原答案[^）)]*）", "", s)
        # 独立成句的内部话术整句删除
        s = re.sub(r"[^。；]*(?:自制参考答案|原卷|官方答案|双验通过|独立复算一致|与原答案[^。；]*一致)[^。；]*[。；]", "", s)
        s = re.sub(r"自制参考答案[。；]?", "", s)
        # 内部话术残留（原答案/官方参考答案/自制答案/复算一致/自做）
        s = re.sub(r"官方参考答案\s*[A-D]\s*[。；，,]?", "", s)
        s = re.sub(r"无原(?:参考)?答案[，,]?自(?:做并|解)[。；，,]?", "", s)
        s = re.sub(r"自制答案[，；。]?", "", s)
        s = re.sub(r"原答案\s*[A-D]\s*[，；。]?", "", s)
        s = re.sub(r"[，；]?复算一致(?:（[^）]*）)?[。；]?", "。", s)
        s = re.sub(r"。。+", "。", s)
        return s.strip(" ；;")

    # ---------- 质量门槛 ----------
    skip = collections.Counter()

    def quality(q):
        stem = q.get("stem") or ""
        opts = q.get("options") or []
        ans = (q.get("answer") or "").strip()
        ana = q.get("analysis") or ""
        if re.search(r"如图|下图|图示|装置图|流程图|曲线图|图像|示意图", stem) and not q.get("figure"):
            return "题图引用但无图(缺图跳过)"
        if re.search(r"下表|表中数据|见原卷", stem):
            return "题表引用(缺表跳过)"
        if re.search(r"阅读下列材料|完成\d+[~～-]\d+题|阅读材料", stem):
            return "共享材料题(子题与物质对应不明确)"
        if len(opts) != 4:
            return "非四选项选择题"
        if len(ans) != 1 or ans not in "ABCD":
            return "答案非单选字母"
        if not (15 <= len(stem) <= 420):
            return "题干长度异常"
        if any(not (1 <= len(o) <= 180) for o in opts):
            return "选项长度异常"
        if len(ana) < 25:
            return "解析过短"
        blob = clean_text(stem + " ".join(opts) + ana)
        if re.search(r"�|\\(?!frac\{)|□|_{2,}|预览截断|公式缺失|印刷错误|印刷问题|疑为[^。；]*印刷", blob):
            return "乱码/LaTeX残留/印刷问题"
        if not re.search(r"双验|独立复算", ana + q.get("_paperNote", "")):
            return "无双验/独立复算标记(答案未核对)"
        # 答案字母与解析一致性：解析须提到正确字母或不与之矛盾
        m = re.findall(r"(?:故选|选|答案为|答案是|官方答案)\s*([A-D])", ana)
        if m and ans not in m:
            return "答案与解析字母不一致(复算不符)"
        return None

    eligible = []
    for q in pool:
        reason = quality(q)
        if reason:
            skip[reason] += 1
        else:
            eligible.append(q)

    # ---------- 真相关匹配 ----------
    def aliases_of(c):
        out = []
        for a in c.get("searchAliases", []):
            if re.fullmatch(r"[一-鿿]{2,}", a or "") and a != c["name"]:
                out.append(a)
        return out

    longer_names = {c["id"]: [n for n in all_names
                              if len(n) > len(c["name"]) and c["name"] in n]
                    for c in compounds}

    def stem_hits(c, stem):
        """返回命中类型集合；长名遮蔽 + 同式异构体化学式不算。"""
        s = norm(stem)
        masked = s
        for n in longer_names[c["id"]]:
            if n in masked:
                masked = masked.replace(n, "□" * len(n))
        for extra in ["硅酸盐", "硫酸盐", "碳酸盐", "硝酸盐", "磷酸盐",
                      "硫代硫酸", "二氯乙烯", "三氯乙烯", "氯化物", "氧化物",
                      "氢氧化物", "有机物", "化合物", "混合物"]:
            if extra in masked and c["name"] in extra and c["name"] != extra:
                masked = masked.replace(extra, "□" * len(extra))
        hits = set()
        if len(c["name"]) >= 2:
            for m in re.finditer(re.escape(c["name"]), masked):
                nxt = masked[m.end():m.end() + 1]
                prv = masked[m.start() - 1:m.start()]
                if nxt in "盐酯根" and not c["name"].endswith(nxt):
                    continue
                if prv == "代":
                    continue
                # 名称作更长物质名后缀（如氨基苯甲醛、氮氧化铝）不算命中
                if prv and "\u4e00" <= prv <= "\u9fff" and prv not in \
                        "将向用取与和对是为含加通滴注浓稀饱金单纯液固气热冷":
                    continue
                hits.add("name")
                break
        for a in aliases_of(c):
            mm = masked
            for n in all_names:
                if len(n) > len(a) and a in n and n in mm:
                    mm = mm.replace(n, "□" * len(n))
            if a in mm:
                hits.add("alias")
                break
        f = plain_formula(c["formula"])
        if len(formula_owners[f]) == 1 and len(f) >= 2:
            if re.search(r"(?<![A-Za-z0-9])" + re.escape(f) + r"(?![A-Za-z0-9])", s):
                hits.add("formula")
        if len(c["name"]) == 1:
            if re.search(r"(金属|单质)?" + c["name"] +
                         r"(与|和|的|在|是|投入|放入|燃烧|反应|单质|粉|块|片|丝|粒|条|和水|与水)",
                         masked):
                hits.add("name")
            # 单质化学式（Na/Fe/Al/Cu/S 等）：边界须非字母数字，且非常见离子写法
            if c["category"] == "单质" and len(f) >= 1 and len(formula_owners[f]) == 1:
                if re.search(r"(?<![A-Za-z0-9])" + re.escape(f) +
                             r"(?![A-Za-z0-9+(])", s):
                    hits.add("formula")
        return hits

    # 预计算每道合格题命中的物质（用于多物质罗列惩罚与评分）
    q_hits = {}   # qid -> {compound_id: hits}
    candidates = collections.defaultdict(list)  # compound_id -> [(score, q)]
    for q in eligible:
        hits_map = {}
        for c in compounds:
            h = stem_hits(c, q["stem"])
            if h:
                hits_map[c["id"]] = h
        q_hits[q["id"]] = hits_map

    for q in eligible:
        hits_map = q_hits[q["id"]]
        stem = q["stem"]
        tags_blob = " ".join(q.get("checkpointTags") or []) + " " + \
            " ".join(q.get("tags") or [])
        for cid, h in hits_map.items():
            c = by_id[cid]
            score = 0
            if "name" in h:
                score += 40
            if "formula" in h:
                score += 40
            if "alias" in h:
                score += 25
            if c["name"] in tags_blob or plain_formula(c["formula"]) in norm(tags_blob):
                score += 15
            # 题干中出现次数（核心程度）
            score += min(stem.count(c["name"]), 3) * 5
            # 多物质罗列题惩罚：命中物质越多，单个物质越像陪衬
            if len(hits_map) > 5:
                score -= (len(hits_map) - 5) * 8
            if re.search(r"下列物质中|下列各组物质|下列各组离子", stem) and len(hits_map) >= 4:
                score -= 30
            # 核心信号：考点标签命中 / 题干以该物质为主语 / 多次出现 / 选项多处提及
            opts_blob = " ".join(q.get("options") or [])
            core = False
            if c["name"] in tags_blob or plain_formula(c["formula"]) in norm(tags_blob):
                core = True
            if re.search(r"(关于|将|向|用|取|加入|通入|滴加)" + re.escape(c["name"]) +
                         r"|" + re.escape(c["name"]) + r"(的|与|和|在|是|通入|溶液|固体|气体|反应)",
                         stem):
                core = True
            if stem.count(c["name"]) >= 2:
                core = True
            if opts_blob.count(c["name"]) >= 2:
                core = True
            fplain = plain_formula(c["formula"])
            if len(fplain) >= 2 and len(formula_owners[fplain]) == 1:
                if norm(stem).count(fplain) >= 2 or norm(opts_blob).count(fplain) >= 2:
                    core = True
                if re.search(re.escape(fplain) + r"(的|与|和|通入|反应)",
                             norm(stem)):
                    core = True
            if re.search(r"(^|[，。；：、（(])" + re.escape(c["name"]), stem):
                core = True
            if re.search(r"下列实验装置|下列装置|四图分别为|表格转述|表格：|等元素|下列有关物质性质或用途|下列说法正确的是（表格", stem):
                score -= 40
            if q["_pool"] == "真题":
                score += 6
            if 40 <= len(stem) <= 220:
                score += 5
            if len(q.get("analysis") or "") >= 80:
                score += 5
            if c["name"] in ("水", "二氧化碳", "氧气", "氢气"):
                core = bool(c["name"] in tags_blob or re.search(
                    r"关于" + c["name"] + r"|" + c["name"] + r"(的电离|的性质|与|和|通入|反应)",
                    stem))
            candidates[cid].append((score if core else score - 100, q))
    for cid in candidates:
        candidates[cid].sort(key=lambda x: (-x[0], x[1]["id"]))

    # ---------- 清洗题库题文本（去内部话术） ----------
    def clean_analysis(ana, ans):
        return clean_text(ana)

    def pitfalls_of(q, c):
        ana = clean_analysis(q.get("analysis") or "", q.get("answer"))
        for sent in re.split(r"[。；]", ana):
            if re.search(r"注意|不能|易错|误区|并非|不要混淆|区别", sent) and 8 <= len(sent) <= 90:
                return sent.strip() + "。"
        if re.search(r"不正确|错误的是|不能|不属于", q["stem"]):
            return "题干问的是不正确/不能的一项，先逐项判断真伪，再选与题意相反者。"
        return f"先判断{c['name']}在题中是反应物、产物还是检验对象，再对照其性质逐项排除。"

    def difficulty_of(q):
        stem = q["stem"]
        d = 2
        if re.search(r"计算|mol|物质的量|浓度|转化率|平衡常数|Ksp|pH", stem):
            d += 1
        if len(stem) > 200:
            d += 1
        return min(d, 5)

    selected = {}          # qid -> 输出题 dict
    assignments = collections.defaultdict(list)  # compound_id -> [qid]
    reuse = collections.Counter()

    def add_bank(c, q):
        qid = q["id"]
        if qid not in selected:
            opts = [clean_text(re.sub(r"^[A-D][.、．:：)）]\s*", "", o.strip()))
                    for o in q["options"]]
            ana = clean_analysis(q.get("analysis") or "", q["answer"])
            selected[qid] = {
                "id": "bank-" + qid,
                "kind": "选择题",
                "stem": clean_text(q["stem"]),
                "options": opts,
                "answerIndex": "ABCD".index(q["answer"].strip()),
                "answer": q["answer"].strip(),
                "analysis": ana,
                "steps": [],
                "substanceId": c["id"],
                "substanceIds": [c["id"]],
                "substances": [c["name"], c["formula"]],
                "sourceType": "题库",
                "sourceRef": qid,
                "source": f"{q['_pool']}题库精选",
                "checkpoints": [clean_text(x) for x in (q.get("checkpointTags") or [])[:4]],
                "tags": (q.get("tags") or [])[:4],
                "pitfalls": pitfalls_of(q, c),
                "difficulty": difficulty_of(q),
                "figureSVG": re.sub(r"<title>[^<]*</title>", "",
                                     q.get("figure") or ""),
            }
        elif c["id"] not in selected[qid]["substanceIds"]:
            selected[qid]["substanceIds"].append(c["id"])
            if c["name"] not in selected[qid]["substances"]:
                selected[qid]["substances"].append(c["name"])
        assignments[c["id"]].append("bank-" + qid)
        reuse[qid] += 1

    # 稀缺物质优先选，同一题最多服务 2 个物质
    order = sorted(compounds,
                   key=lambda c: (len(candidates.get(c["id"], [])), c["id"]))
    for c in order:
        target = TARGET_IMPORTANT if c["name"] in IMPORTANT else TARGET
        for score, q in candidates.get(c["id"], []):
            if len(assignments[c["id"]]) >= target:
                break
            if score < 45:      # 弱相关不入选
                continue
            if reuse[q["id"]] >= 2:
                continue
            if "bank-" + q["id"] in assignments[c["id"]]:
                continue
            add_bank(c, q)

    # ---------- 原创题 ----------
    def seed_rng(c, salt):
        h = int(hashlib.sha1((c["id"] + salt).encode()).hexdigest()[:8], 16)
        return h

    def shuffle_options(correct, distractors, c, salt):
        opts = [correct] + distractors[:3]
        # 确定性洗牌
        keyed = sorted(range(4),
                       key=lambda i: hashlib.sha1(
                           (c["id"] + salt + str(i)).encode()).hexdigest())
        shuffled = [opts[i] for i in keyed]
        return shuffled, shuffled.index(correct)

    def fmt_num(x):
        if abs(x - round(x)) < 1e-9:
            return str(int(round(x)))
        return ("%.4f" % x).rstrip("0").rstrip(".")

    originals = []

    def add_original(c, kind, stem, options, answer_index, answer,
                     analysis, steps, checkpoints, pitfalls, difficulty=2):
        n = sum(1 for o in originals if o["substanceId"] == c["id"]) + 1
        q = {
            "id": f"orig-{c['id']}-{n}",
            "kind": kind,
            "stem": clean_text(stem),
            "options": [clean_text(o) for o in options],
            "answerIndex": answer_index,
            "answer": clean_text(answer),
            "analysis": clean_text(analysis),
            "steps": [clean_text(x) for x in steps],
            "substanceId": c["id"],
            "substanceIds": [c["id"]],
            "substances": [c["name"], c["formula"]],
            "sourceType": "原创",
            "sourceRef": "",
            "source": "原创题",
            "checkpoints": [clean_text(x) for x in checkpoints],
            "tags": [c["category"], c["name"]],
            "pitfalls": clean_text(pitfalls),
            "difficulty": difficulty,
            "figureSVG": "",
        }
        originals.append(q)
        assignments[c["id"]].append(q["id"])
        return q

    def clean_field(text):
        s = (text or "").strip()
        s = re.sub(r"（见[^）]*）", "", s)
        s = re.sub(r"\(见[^)]*\)", "", s)
        return s.strip(" ；;。")

    GENERIC = ["按特征反应检验", "见反应方程式", "密封保存", "阴凉处",
               "由相应原料", "经分离提纯得", "相应单质在氧气中",
               "与酸/碱反应的产物检验对应", "按特征反应"]

    def field_question(c, field, label, salt):
        correct = clean_field(c.get(field) or "")
        if len(correct) < 8 or any(g in correct for g in GENERIC):
            return False
        if c["name"] in correct and field == "preparation" and len(correct) < 14:
            return False
        pool_d = []
        for other in compounds:
            if other["id"] == c["id"] or other["category"] != c["category"]:
                continue
            t = clean_field(other.get(field) or "")
            if len(t) < 8 or t == correct or any(g in t for g in GENERIC):
                continue
            if c["name"] in t or plain_formula(c["formula"]) in norm(t):
                continue
            pool_d.append(t)
        if len(pool_d) < 3:
            return False
        pool_d.sort(key=lambda t: hashlib.sha1(
            (c["id"] + salt + t).encode()).hexdigest())
        distractors = []
        for t in pool_d:
            if all(t not in d and d not in t for d in distractors):
                distractors.append(t)
            if len(distractors) == 3:
                break
        if len(distractors) < 3:
            return False
        if field == "preparation":
            def strip_product(t):
                return re.sub(r"[，,]?\s*(?:冷却结晶|过滤、洗涤、干燥)?得[^，。；]*$", "", t).strip(" ，,")
            correct = strip_product(correct)
            distractors = [strip_product(d) for d in distractors]
            if len(correct) < 8 or len(set(distractors + [correct])) < 4:
                return False
        opts, idx = shuffle_options(correct, distractors, c, salt)
        add_original(
            c, "选择题",
            f"下列哪一项是{c['name']}（{c['formula']}）的{label}？",
            opts, idx, "ABCD"[idx],
            f"{c['name']}的{label}：{correct}。其余选项分别是同类其他物质的{label}，"
            f"与{c['name']}的组成和性质不对应。",
            [], (c.get("examTags") or [c["name"] + "的性质"])[:3],
            f"不要把同类物质的{label}张冠李戴到{c['name']}上，先看物质名称与化学式再选。")
        return True

    def reaction_question(c, salt):
        """方程式缺空/计量比题：方程式须配平校验通过且含该物质。"""
        eqs = []
        for eq in c.get("relatedReactions") or []:
            if not equation_balanced(eq):
                continue
            sides = split_equation(eq)
            flat = [f for side in sides for _, f in side]
            if plain_formula(c["formula"]) in [plain_formula(f) for f in flat]:
                eqs.append((eq, sides))
        if not eqs:
            return False
        eqs.sort(key=lambda x: hashlib.sha1(
            (c["id"] + salt + x[0]).encode()).hexdigest())
        eq, sides = eqs[0]
        flat = [(coef, f) for side in sides for coef, f in side]
        target_coef = next(coef for coef, f in flat
                           if plain_formula(f) == plain_formula(c["formula"]))
        others = [(coef, f) for coef, f in flat
                  if plain_formula(f) != plain_formula(c["formula"])]
        if not others:
            return False
        ocoef, oformula = others[0]
        g = __import__("math").gcd(target_coef, ocoef)
        ratio = f"{target_coef // g} : {ocoef // g}"
        wrong = []
        for a, b in [(ocoef // g, target_coef // g),
                     (target_coef + 1, ocoef), (1, 1), (2, 1), (1, 2), (3, 1), (1, 3)]:
            r = f"{a} : {b}"
            if a * ocoef == b * target_coef:   # 等值比也算正确，不能作干扰项
                continue
            if any(a * int(w.split(" : ")[1]) == b * int(w.split(" : ")[0])
                   for w in wrong):            # 干扰项之间也不能等值
                continue
            if r != ratio and r not in wrong:
                wrong.append(r)
        opts, idx = shuffle_options(ratio, wrong[:3], c, salt)
        target_side = 0 if any(plain_formula(f) == plain_formula(c["formula"])
                               for _, f in sides[0]) else 1
        other_side = 0 if any(plain_formula(f) == plain_formula(oformula)
                              for _, f in sides[0]) else 1
        verb_t = "参加反应" if target_side == 0 else "生成"
        verb_o = "参加反应" if other_side == 0 else "生成"
        add_original(
            c, "选择题",
            f"反应 {eq} 中，{verb_t}的{c['name']}（{c['formula']}）"
            f"与{verb_o}的{oformula}的物质的量之比为",
            opts, idx, "ABCD"[idx],
            f"方程式中{c['formula']}的化学计量数为{target_coef}，{oformula}的化学计量数为{ocoef}，"
            f"物质的量之比等于计量数之比，即 {target_coef} : {ocoef} = {ratio}。",
            [], (c.get("examTags") or [c["name"] + "的反应"])[:3],
            "物质的量之比等于化学计量数之比，不要用质量之比代替；注意比的先后顺序与题干一致。")
        return True

    def calc_question(c, salt):
        mm = molar_mass(c["formula"])
        if mm is None or not c.get("molarMass"):
            return False
        if abs(mm - c["molarMass"]) > max(1.5, mm * 0.02):
            return False
        if c["name"] in ("淀粉", "纤维素") or "混合" in c["name"]:
            return False
        n = [0.10, 0.20, 0.25, 0.50][seed_rng(c, salt) % 4]
        mass = round(mm * n, 2)
        # 用展示质量反算，确保选项唯一且答案自洽
        n_back = mass / mm
        correct = fmt_num(round(n_back, 3)) + " mol"
        wrong = []
        for k in (0.5, 2, 0.25, 4, 1.5):
            v = fmt_num(round(n_back * k, 3)) + " mol"
            if v != correct and v not in wrong:
                wrong.append(v)
        opts, idx = shuffle_options(correct, wrong[:3], c, salt)
        add_original(
            c, "选择题",
            f"{fmt_num(mass)} g {c['name']}（{c['formula']}，摩尔质量约为 "
            f"{fmt_num(round(mm, 1))} g·mol⁻¹）的物质的量约为",
            opts, idx, "ABCD"[idx],
            f"n = m ÷ M = {fmt_num(mass)} g ÷ {fmt_num(round(mm, 1))} g·mol⁻¹ "
            f"≈ {correct}。",
            [], ["物质的量与摩尔质量"],
            "先由化学式确认摩尔质量，再用 n = m ÷ M；注意单位 g 与 g·mol⁻¹ 相消得 mol。",
            difficulty=2)
        return True

    def property_question(c, salt):
        points = [clean_field(p) for p in (c.get("chemicalPoints") or [])]
        points = [p for p in points if len(p) >= 6]
        if not points:
            return False
        correct = points[seed_rng(c, salt) % len(points)]
        # 干扰项：同类物质的性质，且须含可区分标记（其他物质名/式/特征词），
        # 且不与正确项互相包含，降低“也成立”风险
        pool_d = []
        for other in compounds:
            if other["id"] == c["id"] or other["category"] != c["category"]:
                continue
            for p in other.get("chemicalPoints") or []:
                t = clean_field(p)
                if len(t) < 8 or t == correct or t in correct or correct in t:
                    continue
                if c["name"] in t:
                    continue
                pool_d.append(t)
        if len(pool_d) < 3:
            return False
        pool_d.sort(key=lambda t: hashlib.sha1(
            (c["id"] + salt + t).encode()).hexdigest())
        distractors = []
        for t in pool_d:
            if all(t not in d and d not in t for d in distractors):
                distractors.append(t)
            if len(distractors) == 3:
                break
        if len(distractors) < 3:
            return False
        opts, idx = shuffle_options(correct, distractors, c, salt)
        add_original(
            c, "选择题",
            f"下列关于{c['name']}（{c['formula']}）化学性质的说法正确的是",
            opts, idx, "ABCD"[idx],
            f"{c['name']}的化学性质：{correct}。其余选项描述的是同类其他物质的性质，"
            f"不能套用到{c['name']}上。",
            [], (c.get("examTags") or [c["name"] + "的性质"])[:3],
            f"同类物质性质相近但不相同，逐项核对该性质是否属于{c['name']}。")
        return True

    def solve_question(c, salt):
        eqs = [eq for eq in (c.get("relatedReactions") or [])
               if equation_balanced(eq)]
        if not eqs:
            return False
        eqs.sort(key=lambda e: hashlib.sha1(
            (c["id"] + salt + e).encode()).hexdigest())
        eq = eqs[0]
        sides = split_equation(eq)
        flat = [(coef, f) for side in sides for coef, f in side]
        mine = [(coef, f) for coef, f in flat
                if plain_formula(f) == plain_formula(c["formula"])]
        others = [(coef, f) for coef, f in flat
                  if plain_formula(f) != plain_formula(c["formula"])]
        if not mine or not others:
            return False
        tcoef = mine[0][0]
        ocoef, oformula = others[0]
        given = 0.20
        result = given * ocoef / tcoef
        steps = [
            f"方程式：{eq}。",
            f"{c['formula']}与{oformula}的化学计量数之比为 {tcoef} : {ocoef}。",
            f"n({oformula}) = {fmt_num(given)} mol × {ocoef} ÷ {tcoef} "
            f"= {fmt_num(round(result, 3))} mol。",
        ]
        add_original(
            c, "解答题",
            f"已知反应 {eq}。若有 {fmt_num(given)} mol {c['name']}（{c['formula']}）"
            f"参加反应（或生成），计算同时参加反应（或生成）的 {oformula} "
            f"的物质的量，并写出计量数之比。",
            [], None, f"n({oformula}) = {fmt_num(round(result, 3))} mol",
            "\n".join(steps), steps,
            (c.get("examTags") or [c["name"] + "的反应"])[:3],
            "物质的量之比等于化学计量数之比；先写出配平的方程式再换算。",
            difficulty=3)
        return True

    # 手写原创题（重要物质保底与质量锚点）
    HAND = {
        "二氧化硫": [(
            "将 SO₂ 分别通入品红溶液和酸性 KMnO₄ 溶液，下列说法正确的是",
            ["两处褪色原理相同，都是强氧化漂白",
             "品红褪色是化合漂白、加热可复原；KMnO₄ 褪色体现 SO₂ 的还原性",
             "品红褪色体现还原性；KMnO₄ 褪色是化合漂白",
             "SO₂ 不能使酸性 KMnO₄ 溶液褪色"], 1,
            "SO₂ 与品红结合生成不稳定无色物质，加热分解复原，属可逆化合漂白；"
            "SO₂ 中 S 为 +4 价，可被 KMnO₄ 氧化为 +6 价，体现还原性。",
            ["二氧化硫的性质与漂白"], "区分 SO₂ 的漂白性与还原性：使品红褪色是漂白，使溴水/KMnO₄ 褪色是还原性。")],
        "氯气": [(
            "用 NaOH 溶液吸收多余氯气时，反应的离子方程式正确的是",
            ["Cl₂ + OH⁻ = Cl⁻ + ClO⁻ + H₂O",
             "Cl₂ + 2OH⁻ = Cl⁻ + ClO⁻ + H₂O",
             "Cl₂ + 2OH⁻ = 2Cl⁻ + H₂O",
             "Cl₂ + OH⁻ = ClO⁻ + H⁺"], 1,
            "Cl₂ + 2NaOH = NaCl + NaClO + H₂O，离子方程式为 "
            "Cl₂ + 2OH⁻ = Cl⁻ + ClO⁻ + H₂O，氯元素 0 价歧化为 −1 价与 +1 价。",
            ["氯气的性质"], "氯气与碱反应是歧化反应，产物同时含 Cl⁻ 与 ClO⁻，注意配平与电荷守恒。")],
        "钠": [(
            "将一小块钠投入 CuSO₄ 溶液中，下列现象与解释正确的是",
            ["析出红色铜，钠置换出铜",
             "先与水反应生成 NaOH，再生成蓝色 Cu(OH)₂ 沉淀，无铜析出",
             "无明显现象",
             "生成黑色 CuO 沉淀"], 1,
            "钠先与水剧烈反应：2Na + 2H₂O = 2NaOH + H₂↑；生成的 NaOH 与 CuSO₄ "
            "反应生成蓝色 Cu(OH)₂ 沉淀。钠不直接置换溶液中的铜。",
            ["钠的性质"], "活泼金属投入盐溶液先与水反应，不能按金属活动性顺序直接置换。")],
        "铁": [(
            "向 FeCl₂ 溶液中滴加 KSCN 溶液无明显现象，再滴加氯水后溶液变血红色。下列解释正确的是",
            ["Fe²⁺ 与 SCN⁻ 结合显血红色",
             "氯水将 Fe²⁺ 氧化为 Fe³⁺，Fe³⁺ 与 SCN⁻ 结合显血红色",
             "氯水与 KSCN 反应显血红色",
             "FeCl₂ 被氯水还原为铁"], 1,
            "Fe²⁺ 不与 SCN⁻ 显色；Cl₂ 氧化 Fe²⁺ 为 Fe³⁺（2Fe²⁺ + Cl₂ = 2Fe³⁺ + 2Cl⁻），"
            "Fe³⁺ + 3SCN⁻ = Fe(SCN)₃，溶液变血红色。这是检验 Fe²⁺ 的常用方法。",
            ["铁盐与亚铁盐的检验"], "检验 Fe²⁺ 要先加 KSCN 无现象、再加氧化剂变红，两步缺一不可。")],
        "铝": [(
            "铝片既能溶于盐酸又能溶于 NaOH 溶液，下列说法正确的是",
            ["与盐酸反应生成 AlCl₃ 和 H₂，与 NaOH 反应不生成气体",
             "两反应都生成 H₂，与 NaOH 反应生成 NaAlO₂",
             "与 NaOH 反应时 NaOH 是氧化剂",
             "铝在冷的浓硫酸中剧烈反应"], 1,
            "2Al + 6HCl = 2AlCl₃ + 3H₂↑；2Al + 2NaOH + 2H₂O = 2NaAlO₂ + 3H₂↑。"
            "后一反应中水是氧化剂，NaOH 起溶解氧化膜与生成偏铝酸盐的作用；"
            "铝在冷浓硫酸中钝化。",
            ["铝的性质"], "铝与强碱反应放氢气，氧化剂是水不是 NaOH。")],
        "铜": [(
            "铜与稀硝酸反应的离子方程式正确的是",
            ["Cu + 2H⁺ = Cu²⁺ + H₂↑",
             "3Cu + 8H⁺ + 2NO₃⁻ = 3Cu²⁺ + 2NO↑ + 4H₂O",
             "Cu + 4H⁺ + 2NO₃⁻ = Cu²⁺ + 2NO₂↑ + 2H₂O",
             "Cu + 2NO₃⁻ = Cu²⁺ + 2NO₂↑"], 1,
            "铜不与稀盐酸、稀硫酸反应，但稀硝酸有强氧化性："
            "3Cu + 8HNO₃(稀) = 3Cu(NO₃)₂ + 2NO↑ + 4H₂O；浓硝酸则生成 NO₂。",
            ["铜的性质", "硝酸的强氧化性"], "区分稀硝酸生成 NO、浓硝酸生成 NO₂；铜与酸反应不放氢气。")],
        "硫": [(
            "硫在空气中燃烧与在氧气中燃烧，下列说法正确的是",
            ["空气中蓝紫色火焰，氧气中淡蓝色火焰",
             "空气中淡蓝色火焰，氧气中蓝紫色火焰，产物都是 SO₂",
             "氧气中产物是 SO₃",
             "硫燃烧需催化剂"], 1,
            "S + O₂ 点燃= SO₂。硫在空气中淡蓝色火焰，在氧气中蓝紫色火焰；"
            "SO₂ 催化氧化才生成 SO₃，硫直接燃烧不生成 SO₃。",
            ["硫的性质"], "硫燃烧产物是 SO₂ 不是 SO₃；火焰颜色与氧气浓度有关。")],
        "氮气": [(
            "氮气化学性质稳定、常作保护气的主要原因是",
            ["氮气密度比空气小",
             "氮分子中氮氮三键键能大，难以断裂",
             "氮气难溶于水",
             "氮气不支持燃烧"], 1,
            "N₂ 分子中两个氮原子以三键结合，键能大、分子结构稳定，常温下难以"
            "与其他物质反应，故可作保护气；但在高温、放电或催化剂条件下仍可反应"
            "（合成氨、与氧气生成 NO 等）。",
            ["氮气的性质"], "氮气稳定源于氮氮三键，不等于完全不反应。")],
        "氧气": [(
            "下列关于氧气的说法正确的是",
            ["氧气具有可燃性，可作燃料",
             "氧气具有助燃性，带火星木条复燃可检验氧气",
             "氧气与所有物质反应都生成氧化物且放热",
             "工业上电解水是制取氧气的主要方法"], 1,
            "氧气助燃不燃烧；检验氧气用带火星木条复燃。工业制氧主要用分离液态空气法，"
            "电解水成本高不是工业主法。",
            ["氧气的性质与制备"], "区分助燃性与可燃性；工业制氧是物理分离液态空气。")],
    }

    hand_used = 0
    for c in compounds:
        target = TARGET_IMPORTANT if c["name"] in IMPORTANT else TARGET
        if len(assignments[c["id"]]) >= target:
            continue
        # 手写题优先（重要物质）
        for stem, opts, idx, ana, cps, pit in HAND.get(c["name"], []):
            if len(assignments[c["id"]]) >= target:
                break
            add_original(c, "选择题", stem, opts, idx, "ABCD"[idx], ana, [],
                         cps, pit, difficulty=3)
            hand_used += 1
        generators = [
            lambda: reaction_question(c, "rxn"),
            lambda: field_question(c, "preparation", "制备方法", "prep"),
            lambda: field_question(c, "test", "检验方法", "test"),
            lambda: property_question(c, "prop"),
            lambda: field_question(c, "uses", "主要用途", "uses"),
            lambda: calc_question(c, "calc"),
            lambda: solve_question(c, "solve"),
            lambda: reaction_question(c, "rxn2"),
            lambda: property_question(c, "prop2"),
            lambda: calc_question(c, "calc2"),
        ]
        rot = seed_rng(c, "gen-order") % len(generators)
        generators = generators[rot:] + generators[:rot]
        for gen in generators:
            if len(assignments[c["id"]]) >= target:
                break
            gen()

    # 仍不足者如实记录（不伪造）
    shortfall = [(c["id"], c["name"], len(assignments[c["id"]]))
                 for c in compounds
                 if len(assignments[c["id"]]) <
                 (TARGET_IMPORTANT if c["name"] in IMPORTANT else TARGET)]

    questions = list(selected.values()) + originals
    # 排序：按物质 id、题库在前
    questions.sort(key=lambda q: (q["substanceId"],
                                  0 if q["sourceType"] == "题库" else 1, q["id"]))

    # ---------- 校验 ----------
    visible = []
    for q in questions:
        visible += [q["stem"], q["analysis"], q["pitfalls"], q["source"]]
        visible += q["options"] + q["steps"] + q["checkpoints"]
    blob = "\n".join(visible)
    garble_hits = {
        "替换字符�": blob.count("�"),
        "LaTeX残留(\\frac为横杠分数渲染标记不计)": len(re.findall(r"\\(?!frac\{)|\$", blob)),
        "JSON外露": len(re.findall(r"\"id\"|substanceId|\{\"", blob)),
        "内部话术": len(re.findall(
            r"双验|独立复算|官方答案|自制参考答案|入库|原卷|题库文件|兜底|lane|TODO|待补充", blob)),
        "分值小数": len(re.findall(r"\d+\.\d{3,}\s*分|100\.000|3\.00000", blob)),
        "图示占位(无图却引用)": sum(1 for q in questions
                                   if re.search(r"如图|下图", q["stem"]) and not q.get("figureSVG")),
    }
    # 上下标：化学式中数字应为下标或可被 subscriptedFormula 处理的普通写法；
    # 检查上标电荷丢失的典型残留（如 Fe3+ 应为 Fe³⁺）——题库原文写法计入软保留
    charge_plain = len(re.findall(r"(?<![A-Za-z])[A-Z][a-z]?\d\+|(?<![A-Za-z])[A-Z][a-z]?\d-", blob))

    bank_assign = sum(1 for c in compounds for qid in assignments[c["id"]]
                      if qid.startswith("bank-"))
    orig_assign = sum(1 for c in compounds for qid in assignments[c["id"]]
                      if qid.startswith("orig-"))
    covered = sum(1 for c in compounds if assignments[c["id"]])
    covered2 = sum(1 for c in compounds if len(assignments[c["id"]]) >= 2)
    imp_ok = [c["name"] for c in compounds if c["name"] in IMPORTANT
              and len(assignments[c["id"]]) >= TARGET_IMPORTANT]
    per_cat = collections.Counter()
    per_cat_bank = collections.Counter()
    for c in compounds:
        per_cat[c["category"]] += 1
        if any(qid.startswith("bank-") for qid in assignments[c["id"]]):
            per_cat_bank[c["category"]] += 1
    no_bank = [c for c in compounds
               if not any(qid.startswith("bank-") for qid in assignments[c["id"]])]

    out = {
        "version": 2,
        "note": "物质真相关例题：题库精选（带题号）+ 原创题（标注原创题）",
        "questions": questions,
    }
    OUT_JSON.write_text(json.dumps(out, ensure_ascii=False, indent=1),
                        encoding="utf-8")
    size = OUT_JSON.stat().st_size

    # ---------- 审计 53 ----------
    old = json.loads(OLD53.read_text(encoding="utf-8"))["questions"]
    audit_counter = collections.Counter(v[1] for v in AUDIT53.values())
    # 现有匹配覆盖模拟：53 题 substances/tags 能直达的物质数（粗估）
    touched = set()
    for q in old:
        for s in (q.get("substances") or []) + (q.get("tags") or []):
            for c in compounds:
                if s in (c["name"], c["formula"]) or s in aliases_of(c):
                    touched.add(c["id"])

    lines = []
    lines.append("# 化境 ChemX 物质例题“真相关”重构报告（任务F，任务K集成重跑）\n")
    lines.append("基线：D集成 fa8ec94f + E单质扩充（378物质/单质61）；"
                 "任务K总集成重跑本生成器覆盖378物质，只出 IPA，不合 main。\n")
    lines.append("## 1. 现有 53 题审计\n")
    lines.append(f"- 53 题构成：iOS 内置精选 34 题（Questions.swift 硬编码）+ 安卓内置 19 题"
                 f"（chem-questions.json）；iOS 运行时只加载 34 题，53 题文件未进 iOS 包。")
    lines.append(f"- 逐题判定：真相关 {audit_counter['真相关']} 题、弱相关 "
                 f"{audit_counter['弱相关']} 题、无关 {audit_counter['无关']} 题"
                 f"（口径：题干核心考查该物质，换掉该物质题目不成立）。")
    lines.append(f"- 53 题 substances/tags 能直达的物质约 {len(touched)}/{len(compounds)}；其余物质在旧逻辑下"
                 f"只能靠类别标签弱匹配（score=5）或通用精选兜底，即与物质无关的题"
                 f"会出现在物质详情页——这是本次重构要消除的问题。")
    lines.append("- 重复同型：原电池 3 题、乙酸乙酯制备 3 题、合成氨平衡 3 题，"
                 "占用名额但不扩覆盖。\n")
    lines.append("| 题号 | 核心物质 | 判定 | 理由 |")
    lines.append("|---|---|---|---|")
    for q in old:
        core, verdict, reason = AUDIT53.get(q["id"], ("?", "未判定", ""))
        lines.append(f"| {q['id']} | {core} | {verdict} | {reason} |")
    lines.append("\n## 2. 题库匹配与覆盖\n")
    lines.append(f"- 题库池：模拟+真题化学共 {len(pool)} 题"
                 f"（模拟 {sum(1 for q in pool if q['_pool']=='模拟')}、"
                 f"真题 {sum(1 for q in pool if q['_pool']=='真题')}）；"
                 f"通过质量门槛（四选项单选、题图随题或无图引用、解析完整、双验/独立复算标记、"
                 f"答案字母与解析一致）{len(eligible)} 题。")
    lines.append(f"- 入选：唯一题库题 {len(selected)} 道，服务物质指派 {bank_assign} 次"
                 f"（一题最多服务 2 个真相关物质）；入选率 = {len(selected)}/{len(pool)}"
                 f" = {len(selected)/len(pool):.1%}（占合格池 {len(selected)/len(eligible):.1%}），"
                 f"未把整个题库无筛选塞入。")
    lines.append(f"- 原创题 {len(originals)} 道（指派 {orig_assign} 次），全部标注“原创题”；"
                 f"其中重要物质手写原创实际启用 {hand_used} 道（题库已满 3 题的重要物质不重复加题）。")
    lines.append(f"- 覆盖：物质 {len(compounds)} 种，有真相关例题 {covered} 种，"
                 f"≥2 题 {covered2} 种；重要物质 ≥3 题 {len(imp_ok)}/{len(IMPORTANT)}"
                 f"（{'、'.join(imp_ok)}）。")
    lines.append(f"- 无题库真相关合格题、靠原创补齐的物质 {len(no_bank)} 种"
                 f"（多为冷门氧化物/盐/有机同系物，题库中或无题、或仅选项陪衬、"
                 f"或题图缺失/答案未核对被跳过）。")
    lines.append(f"- 未达目标物质 {len(shortfall)} 种："
                 + ("、".join(f"{n}({k}题)" for _, n, k in shortfall) or "无"))
    lines.append("\n| 类别 | 物质数 | 有题库真相关题 |")
    lines.append("|---|---|---|")
    for cat, n in per_cat.most_common():
        lines.append(f"| {cat} | {n} | {per_cat_bank[cat]} |")
    lines.append("\n### 跳过计数（题库池，首个命中原因）\n")
    lines.append("| 原因 | 题数 |")
    lines.append("|---|---|")
    for reason, n in skip.most_common():
        lines.append(f"| {reason} | {n} |")
    lines.append("\n## 3. 包体影响\n")
    lines.append(f"- 新增 `substance-examples.json`：{len(questions)} 道题、{size} 字节"
                 f"（约 {size/1024:.0f} KB），iOS Resources 打包；旧 53 题文件 39 KB 不动。")
    fig_n = sum(1 for q in questions if q.get("figureSVG"))
    lines.append(f"- 题图题 {fig_n} 道带 SVG 图随题入包（图随题走）；无图却引用图的题已跳过计数。\n")
    lines.append("## 4. 校验\n")
    lines.append(f"- 答案核对：入选题库题 {len(selected)} 道全部带双验/独立复算标记且"
                 f"答案字母与解析一致性机检通过（通过率 100%，不一致者已跳过计数）；"
                 f"原创题答案由构造自验（方程式配平校验、摩尔质量公式复算、"
                 f"计量比计算）。未逐题人工重解全部题库题，此为明说边界。")
    for k, v in garble_hits.items():
        lines.append(f"- 用户可见文字扫描「{k}」：{v}")
    lines.append(f"- 电荷普通写法软保留（如 Fe3+ 形式）：{charge_plain} 处，"
                 f"为题库原文写法，界面 subscriptedFormula 处理下标；"
                 f"未声称 100% 手写式。")
    lines.append("- 每题带 substanceId/substanceIds、sourceType（题库/原创）、"
                 "sourceRef（题库题号）、checkpoints、difficulty、pitfalls。\n")
    lines.append("## 5. 未验证项与冲突点\n")
    lines.append("- 未真机点验（选择题点选+提交后判分、物质页例题区、搜索）；"
                 "任务K出 IPA 后待 Victoria iPhone 点验，不称已验收。")
    lines.append("- 与 E 线（新单质扩充）：任务K已在 E 合并后重跑本脚本，覆盖 378 物质"
                 "（含单质 61，新36单质真相关例题补齐，重要单质≥3题）；"
                 "substanceId 以 chem-data 物质 id 为准。")
    lines.append("- 与 D 集成线：本线新增 substance-examples.json 并注册 pbxproj/gen_pbxproj；"
                 "shared/安卓 chem-questions.json（53 题）未动，安卓例题仍为旧 53，"
                 "同步与否由集成线决策，避免两线互相覆盖。")
    lines.append("- gen_pbxproj.py 原 OPTIONAL 列表缺 diy-lab/exam-analysis，"
                 "本线已补齐，防止重跑生成工程时丢资源（集成时注意合并）。")
    lines.append("- 同分子式重复物质条目（如 Al₂O₃ 氧化铝/刚玉、HCl 盐酸/氯化氢、"
                 "C 金刚石/石墨、KNO₃ 硝酸钾/混合盐）各自独立配题；"
                 "仅靠化学式命中的题库题不指派给任一重复条目，防张冠李戴。")
    OUT_REPORT.write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(f"pool={len(pool)} eligible={len(eligible)} bank_unique={len(selected)} "
          f"bank_assign={bank_assign} originals={len(originals)} "
          f"total={len(questions)} covered={covered}/{len(compounds)} "
          f">=2:{covered2} shortfall={shortfall}")
    print("skip:", dict(skip))
    print("garble:", garble_hits, "charge_plain:", charge_plain)
    print(f"size={size} no_bank={len(no_bank)} imp_ok={imp_ok}")


if __name__ == "__main__":
    main()
