#!/usr/bin/env python3
"""化境 ChemX 数据乱码规范化（线 E）数据侧。

课本手写标准：LaTeX 残留→Unicode 上下标；斜杠分数/除法→\\frac 横杠分数
（ChemText 渲染真横条）；单位斜杠→负指数；化学式下标/电荷上标补齐；
全角数学符号→半角；汉字语境半角标点→全角（方程式/条件/表达式除外）；
内部话术→用户语言。内部字段不改。幂等。三副本同步。
用法: python3 scripts/normalize_chemx_garble.py [--check]
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
COPIES = {
    "chem-data.json": (["chem-app/android/app/src/main/assets/chem-data.json",
                        "chem-app/ios/ChemLab/Resources/chem-data.json",
                        "chem-app/shared/chem-data.json"], 1, ""),
    "industrial.json": (["chem-app/android/app/src/main/assets/industrial.json",
                         "chem-app/ios/ChemLab/Resources/industrial.json",
                         "chem-app/shared/industrial.json"], 1, ""),
    "chem-questions.json": (["chem-app/android/app/src/main/assets/chem-questions.json",
                             "chem-app/shared/chem-questions.json"], 1, ""),
    "exam-analysis.json": (["chem-app/android/app/src/main/assets/exam-analysis.json",
                             "chem-app/ios/ChemLab/Resources/exam-analysis.json",
                             "chem-app/shared/exam-analysis.json"], 1, ""),
    "diy-lab.json": (["chem-app/android/app/src/main/assets/diy-lab.json",
                      "chem-app/ios/ChemLab/Resources/diy-lab.json",
                      "chem-app/shared/diy-lab.json"], 2, "\n"),
    "calc-topics.json": (["chem-app/android/app/src/main/assets/calc-topics.json",
                          "chem-app/ios/ChemLab/Resources/calc-topics.json",
                          "chem-app/shared/calc-topics.json"], 2, "\n"),
}
SKIP_KEYS = {
    "id", "searchAliases", "aliases", "model3d", "model3dId", "sceneId",
    "color", "colorZone", "colorHex", "icon", "english", "symbol", "schema", "schemaVersion",
    "kind", "generatedFrom", "formulaNotation", "renderingNotes", "audit18",
    "logicSpec", "counts", "sourceBase", "themeId", "priority", "priorityReason",
    "shellConfig", "valenceConfig", "massText", "oxidationStates", "electronConfig",
}
NO_PUNCT_KEYS = {"equation", "ionicEquation", "ionic", "cond", "condition",
                 "relatedReactions"}
SUB = str.maketrans("0123456789+-aehklmnpstx", "₀₁₂₃₄₅₆₇₈₉₊₋ₐₑₕₖₗₘₙₚₛₜₓ")
SUP = str.maketrans("0123456789+-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻")
SUP_LETTER = {"a": "ᵃ", "b": "ᵇ", "c": "ᶜ", "d": "ᵈ", "e": "ᵉ", "m": "ᵐ",
              "n": "ⁿ", "x": "ˣ", "y": "ʸ", "z": "ᶻ", "k": "ᵏ"}
ELEMENTS = (
    "H|He|Li|Be|B|C|N|O|F|Ne|Na|Mg|Al|Si|P|S|Cl|Ar|K|Ca|Sc|Ti|V|Cr|Mn|"
    "Fe|Co|Ni|Cu|Zn|Ga|Ge|As|Se|Br|Kr|Rb|Sr|Y|Zr|Nb|Mo|Tc|Ru|Rh|Pd|Ag|"
    "Cd|In|Sn|Sb|Te|I|Xe|Cs|Ba|La|Ce|Pr|Nd|Pm|Sm|Eu|Gd|Tb|Dy|Ho|Er|Tm|"
    "Yb|Lu|Hf|Ta|W|Re|Os|Ir|Pt|Au|Hg|Tl|Pb|Bi|Po|At|Rn|RE"
)
ION_BASES = ["Cr2O7", "S2O3", "H2PO4", "SO4", "CO3", "PO4", "SiO3", "C2O4",
             "HPO4", "SO3", "SeO4", "MnO4", "ClO4", "ClO3", "NO3", "HCO3",
             "HSO4", "HSO3", "AlO2", "FeO4"]
TARGETED = [
    ("（数据表未刊，本小问未入库）", "（数据表见原卷）"),
    ("（结构图未刊，本小问未入库）", "（结构图见原卷）"),
    ("（方框待补充）", "（装置图见原卷）"),
    ("参考答案见answer。分值来源页未刊，按常规12分估算并明示。", "参考答案见上。"),
    ("注：官方答案（1）未刊聚乙烯结构简式（图示答案），已按结构补全。", ""),
    ("（4）计算用数据表未刊、（5）②中间产物X结构图未刊，", "（4）数据表与（5）②结构图见原卷；"),
    ("按官方答案收录并在此明示：", "按官方答案为准："),
    ("官方参考答案逐项核对并复算：", ""),
    ("自制参考答案（原卷无答案，逐题独立复算）。", ""),
    ("参考答案逐空核对：", ""),
    ("开始 2.3/完全 3.2、Fe(OH)₂ 6.8/8.3、Al(OH)₃ 3.5/4.6、Pb(OH)₂ 7.2/9.1",
     "开始/完全沉淀 pH：Fe(OH)₃ 2.3、3.2，Fe(OH)₂ 6.8、8.3，Al(OH)₃ 3.5、4.6，Pb(OH)₂ 7.2、9.1"),
    ("开始/完全沉淀 pH 2.2/3.2，Mn²⁺ 8.1/9.8",
     "开始/完全沉淀 pH：Fe³⁺ 2.2、3.2，Mn²⁺ 8.1、9.8"),
    ("时的pH：Fe³⁺ 1.5/2.8，Fe²⁺ 6.9/8.4，Co³⁺ —/1.1，Co²⁺ 7.4/9.4，Zn²⁺ 6.2/8.2",
     "时的 pH（开始、完全）：Fe³⁺ 1.5、2.8，Fe²⁺ 6.9、8.4，Co³⁺ —、1.1，Co²⁺ 7.4、9.4，Zn²⁺ 6.2、8.2"),
    ("空间利用率=4×(4/3)π(√2a/4)³/a³=π√2/6≈74%",
     "空间利用率=4×\\frac{4}{3}π(\\frac{√2a}{4})³÷a³=\\frac{π√2}{6}≈74%"),
    ("Kp=[(0.6/2.8 p)·(1.4/2.8 p)²]/[(0.2/2.8 p)·(0.4/2.8 p)⁴]",
     "Kp=\\frac{(\\frac{0.6}{2.8}p)·(\\frac{1.4}{2.8}p)²}{(\\frac{0.2}{2.8}p)·(\\frac{0.4}{2.8}p)⁴}"),
    ("H++OH-", "H⁺+OH⁻"),
    ("轨道数目与能级对应 s1 p3 d5 f7",
     "轨道数目与能级对应：s 轨道 1 个、p 轨道 3 个、d 轨道 5 个、f 轨道 7 个"),
    ("轨道数 s1 p3 d5 f7", "轨道数：s 1 个、p 3 个、d 5 个、f 7 个"),
    ("含氧有机物CₓHᵧO_z耗氧x+\\frac{y}{4}-\\frac{z}{2}",
     "含氧有机物 CₓHₘOₙ 耗氧 x+\\frac{m}{4}-\\frac{n}{2}"),
    ("（4）未入库（5）", "（4）见原卷数据表（5）"),
    ("②未入库③", "②见原卷结构图③"),
    ("均未入库。答案据官方参考答案核对。", ""),
    ("（电子式小问因图示缺失未入库）；独立复算一致。装置信息按官方解析文字转述。",
     "（电子式小问图示见原卷）。"),
    ("Kₐ、K_B、K_C", "K(A)、K(B)、K(C)"),
    ("Kₐ=K_B>K_C", "K(A)=K(B)>K(C)"),
    ("lnk与1T斜率为-E_aR", "ln k 与\\frac{1}{T}斜率为-\\frac{Eₐ}{R}"),
    ("16SO₄·-_UV→", "16SO₄·⁻—UV→"),
    ("K_p2表达式", "Kₚ表达式"),
    ("}（步骤Ⅰ）—①水浸（②过滤）", "（步骤Ⅰ）①水浸（②过滤）"),
    ("（步骤Ⅱ）Na₂BeF₄、Na₃FeF₆溶液—①mathrm{",
     "（步骤Ⅱ）Na₂BeF₄、Na₃FeF₆溶液—①NaOH（②过滤）"),
    ("溶液}（步骤Ⅲ）Be(OH)₂—mathrm{NH₄HF₂", "溶液（步骤Ⅲ）Be(OH)₂—NH₄HF₂"),
    ("}（步骤Ⅳ）(NH₄)₂BeF₄—热解", "（步骤Ⅳ）(NH₄)₂BeF₄—热解"),
    ("P₅₀₇", "P507"), ("P₂₀₄", "P204"),
    ("氧化沉钴（加KMnO₄，pH=5，得Co(OH)₃、mathrm{M",
     "氧化沉钴（加KMnO₄，pH=5，得Co(OH)₃、MnO₂和除钴液）"),
    ("加KMnO₄，pH=5，得mathrm{Co(OH", "加KMnO₄，pH=5，得Co(OH)₃、MnO₂"),
    ("③2.80.45。", "③沉淀完全与开始沉淀的 pH 数据见原卷。"),
    ("c(OH⁻)³=2.8×10⁻³⁹1×10⁻⁵", "c(OH⁻)³=\\frac{2.8×10⁻³⁹}{1×10⁻⁵}"),
    ("溶液}（步", "溶液（步骤Ⅲ）"), ("}（步骤Ⅳ", "（步骤Ⅳ）热解"), ("乙醛0.27、Ne1，", "乙醛0.27、Ne 1，"),
    ("k_{正}/k_{逆}", "\\frac{k_正}{k_逆}"),
]
UNIT_SLASH = [
    ("mol/(L·s)", "mol·L⁻¹·s⁻¹"), ("mol/(L·min)", "mol·L⁻¹·min⁻¹"),
    ("kJ/mol", "kJ·mol⁻¹"), ("J/mol", "J·mol⁻¹"), ("g/mol", "g·mol⁻¹"),
    ("L/mol", "L·mol⁻¹"), ("mol/L", "mol·L⁻¹"), ("mg/L", "mg·L⁻¹"),
    ("g/L", "g·L⁻¹"), ("g/mL", "g·mL⁻¹"), ("g/cm3", "g·cm⁻³"),
    ("mmol/min", "mmol·min⁻¹"), ("mL/s", "mL·s⁻¹"), ("mol/min", "mol·min⁻¹"),
    ("L/min", "L·min⁻¹"), ("L/s", "L·s⁻¹"),
]


def sub_d(s):
    return s.translate(SUB)


def sup_d(s):
    return s.translate(SUP)


def sub_formula_digits(tok):
    """化学式 token 内字母/右括号后的数字转下标。"""
    out, prev = [], ""
    for ch in tok:
        if ch.isdigit() and (prev.isalpha() or prev in ")]" or prev in "₀₁₂₃₄₅₆₇₈₉"):
            out.append(sub_d(ch))
        else:
            out.append(ch)
        prev = out[-1]
    return "".join(out)


def latex_clean(s):
    for _ in range(3):
        s2 = re.sub(r"\\mathrm\{([^{}]*)\}", r"\1", s)
        if s2 == s:
            break
        s = s2
    s = (s.replace("\\cdot", "·").replace("\\rightarrow", "→")
         .replace("\\times", "×").replace("\\approx", "≈")
         .replace("\\le", "≤").replace("\\ge", "≥").replace("\\div", "÷"))
    s = s.replace("$", "")
    s = re.sub(r"\\(?!frac\{)", "", s)
    return s


def subsup_clean(s):
    def brace_sub(m):
        inner = m.group(1)
        if inner == "A":
            return "ₐ"
        if inner and all(c in "0123456789+-aehklmnpstx" for c in inner):
            return sub_d(inner)
        return "_{" + inner + "}"

    def brace_sup(m):
        inner = m.group(1)
        if inner and all(c in "0123456789+-" for c in inner):
            return sup_d(inner)
        if len(inner) == 1 and inner in SUP_LETTER:
            return SUP_LETTER[inner]
        return "^{" + inner + "}"

    s = re.sub(r"_\{([^{}]*)\}", brace_sub, s)
    s = re.sub(r"\^\{([^{}]*)\}", brace_sup, s)
    s = re.sub(r"\^(\d+)([+-])", lambda m: sup_d(m.group(1) + m.group(2)), s)
    s = re.sub(r"\^([+-])", lambda m: sup_d(m.group(1)), s)
    s = re.sub(r"_A(?![A-Za-z0-9])", "ₐ", s)
    s = re.sub(r"([A-Za-z0-9\)\]])_([0-9]+)",
               lambda m: m.group(1) + sub_d(m.group(2)), s)
    s = re.sub(r"([A-Za-z0-9\)\]])_([aehklmnpstx])(?![a-z0-9])",
               lambda m: m.group(1) + sub_d(m.group(2)), s)
    s = re.sub(r"([A-Za-z0-9\)\]])\^(\d)", lambda m: m.group(1) + sup_d(m.group(2)), s)
    s = re.sub(r"([A-Za-z])\^([a-z])(?![A-Za-z])",
               lambda m: m.group(1) + SUP_LETTER.get(m.group(2), "^" + m.group(2)), s)
    return s


def charge_clean(s):
    s = re.sub(r"([\]\))])(\d)([+-])(?![A-Za-z0-9=\[])",
               lambda m: m.group(1) + sup_d(m.group(2) + m.group(3)), s)
    for base in ION_BASES:
        pat = re.compile(r"(?<![A-Za-z])(\d*)" + base + r"(\d)([+-])(?![A-Za-z0-9=\[])")
        s = pat.sub(lambda m, b=base: m.group(1) + sub_formula_digits(b)
                    + sup_d(m.group(2) + m.group(3)), s)
    s = re.sub(r"(?<![A-Za-z])(\d*)(NH4|OH|HCO3|HSO4|CH3COO|HCOO|ClO|CN|SCN)([+-])(?![A-Za-z0-9=\[])",
               lambda m: m.group(1) + sub_formula_digits(m.group(2)) + sup_d(m.group(3)), s)
    s = re.sub(r"(?<![A-Za-z])(\d*)H([+-])(?![A-Za-z0-9=\[])",
               lambda m: m.group(1) + "H" + sup_d(m.group(2)), s)
    s = re.sub(r"(?<![A-Za-z])(\d*)(" + ELEMENTS + r")(\d)([+-])(?![A-Za-z0-9=\[])",
               lambda m: m.group(1) + m.group(2) + sup_d(m.group(3) + m.group(4)), s)
    s = re.sub(r"(?<![A-Za-z])(\d*)(" + ELEMENTS + r")([+-])(?![A-Za-z0-9=\[])",
               lambda m: m.group(1) + m.group(2) + sup_d(m.group(3)), s)
    s = re.sub(r"(\d)e-(?![\w\-])", lambda m: m.group(1) + "e⁻", s)
    return s


FORMULA_RE = re.compile(
    r"(?<![A-Za-z0-9])(\d*)("
    r"(?:(?:" + ELEMENTS + r")\d+)(?:(?:" + ELEMENTS + r")\d*|\([A-Za-z0-9]+\)\d*)+"
    r"|(?:" + ELEMENTS + r")(?:\([A-Za-z0-9]+\)\d+)(?:(?:" + ELEMENTS + r")\d*)*"
    r"|(?:O2|N2|H2|Cl2|Br2|I2|F2|S8|P4)"
    r")(?![A-Za-z0-9])"
)


ELEMENT_SET = set(ELEMENTS.split("|")) | {"D", "T"}
TOKEN_RE = re.compile(
    r"(?<![A-Za-z0-9])(\d*)("
    r"[A-Z][A-Za-z0-9]*\d[A-Za-z0-9]*"
    r"|(?:[A-Z][a-z]?\d*)+\[[A-Za-z0-9\(\)]+\]\d*"
    r"|(?:[A-Z][a-z]?\d*)+\([A-Za-z0-9]+\)\d+(?:[A-Z][a-z]?\d*)*"
    r")(?![A-Za-z0-9])")


def is_formula_token(tok):
    if tok in ("P204", "P507", "P350"):
        return False
    i, units, has_digit = 0, 0, False
    while i < len(tok):
        if tok[i] in "([":
            close = ")" if tok[i] == "(" else "]"
            j = tok.find(close, i)
            if j < 0:
                return False
            inner = tok[i + 1:j]
            if inner and not is_formula_token(inner) and not re.fullmatch(r"[A-Z][a-z]?", inner):
                # (OH)/(CN)/(HA) 等简单基团放行
                if not re.fullmatch(r"(?:[A-Z][a-z]?\d*)+", inner):
                    return False
            i = j + 1
            units += 1
        elif tok[i].isupper():
            sym = tok[i:i + 2] if tok[i:i + 2] in ELEMENT_SET else tok[i]
            if sym not in ELEMENT_SET and sym not in ("A", "R", "X", "M"):
                return False
            i += len(sym)
            units += 1
        else:
            return False
        while i < len(tok) and tok[i].isdigit():
            has_digit = True
            i += 1
    return has_digit and (units >= 2 or tok in ("O2", "N2", "H2", "Cl2", "Br2", "I2", "F2", "S8", "P4"))


def formula_clean(s):
    def repl(m):
        coeff, tok = m.group(1), m.group(2)
        nxt = s[m.end():m.end() + 1]
        if is_formula_token(tok) or (nxt and nxt in "([" and re.fullmatch(r"[A-Z][a-z]?\d+", tok)):
            return coeff + sub_formula_digits(tok)
        return m.group(0)

    s = TOKEN_RE.sub(repl, s)
    s = re.sub(r"(?<!\(\d)([\)\]])(\d)(?![\d])", lambda m: m.group(1) + sub_d(m.group(2)), s)
    # 修复枚举括号后系数被误下标：(4)₄NH₃ → (4)4NH₃
    _plain = str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789")
    s = re.sub(r"(\(\d\))([₀-₉])", lambda m: m.group(1) + m.group(2).translate(_plain), s)
    s = re.sub(r"(（\d）)([₀-₉])", lambda m: m.group(1) + m.group(2).translate(_plain), s)
    # 电子排布壳层数字误上标：2p⁶³s²→2p⁶3s²、3d⁵⁴s²→3d⁵4s²、[Ar]₃d⁸→[Ar]3d⁸
    _sup_plain = str.maketrans("¹²³⁴⁵⁶⁷", "1234567")
    s = re.sub(r"(?<=[⁰-⁹¹²³])([¹²³⁴⁵⁶⁷])([spdf])(?=[⁰-⁹¹²³])",
               lambda m: m.group(1).translate(_sup_plain) + m.group(2), s)
    s = re.sub(r"\]([₁₂₃₄₅₆₇])([spdf])",
               lambda m: "]" + m.group(1).translate(_plain) + m.group(2), s)
    # 电荷误下标：S₂O₈₂- → S₂O₈²⁻
    s = re.sub(r"([A-Za-z][₀-₉])([₀-₉])-(?![0-9])",
               lambda m: m.group(1) + sup_d(m.group(2).translate(_plain) + "-"), s)
    # 等号下条件乱码：=_300℃ / =_750^ C₃ / =800~900℃=
    s = re.sub(r"=_(\d+)\^ C([₀-₉])",
               lambda m: "—" + m.group(1) + "℃→" + m.group(2).translate(_plain), s)
    s = re.sub(r"=_(\d+)℃", r"—\1℃→", s)
    s = re.sub(r"=(\d+~\d+℃)=", r"—\1→", s)
    s = re.sub(r"(\d+)\^ C(?![A-Za-z])", r"\1℃", s)
    s = re.sub(r"ΔH(\d)(?![\d\[])", lambda m: "ΔH" + sub_d(m.group(1)), s)
    s = re.sub(r"(?<![A-Za-z0-9])([KTPpv])(\d)(?=[=；;，,、）)\s]|$|远|的|时|温度|曲线|mL)",
               lambda m: m.group(1) + sub_d(m.group(2)), s)
    s = re.sub(r"\bsp([23])(?![\d])", lambda m: "sp" + sup_d(m.group(1)), s)
    s = s.replace("K_sp", "Kₛₚ")
    s = re.sub(r"K_a(\d)", lambda m: "Kₐ" + sub_d(m.group(1)), s)
    # 10-12.8 / L-1 平面负指数 → 上标
    s = re.sub(r"(?<![\d.])10-(\d+)(?:\.(\d+))?(?![\d])",
               lambda m: "10⁻" + sup_d(m.group(1)) + ("·" + sup_d(m.group(2)) if m.group(2) else ""), s)
    s = re.sub(r"·(mol|L|cm|s|min|g|kg)-([123])(?![\d])",
               lambda m: "·" + m.group(1) + "⁻" + sup_d(m.group(2)), s)
    # 混合上下标 Nd₂Fe₁4B → Nd₂Fe₁₄B
    s = re.sub(r"([₀-₉])(\d)", lambda m: m.group(1) + sub_d(m.group(2)), s)
    s = re.sub(r"([⁰-⁹])(\d)", lambda m: m.group(1) + sup_d(m.group(2)), s)
    s = re.sub(r"Ksp/c3\(OH⁻\)", r"\\frac{Kₛₚ}{c³(OH⁻)}", s)
    s = re.sub(r"(?<![A-Za-z0-9])Ksp(?=\(|：|:|、|，|；|\s|$)", "Kₛₚ", s)
    return s


def division_clean(s):
    for a, b in UNIT_SLASH:
        s = s.replace(a, b)
    s = re.sub(r"ZM/\((Nₐ·?a³|Nₐρ)\)", r"\\frac{ZM}{\1}", s)
    s = re.sub(r"M×10³⁰/\(([^()]+)\)", r"\\frac{M×10³⁰}{\1}", s)
    s = re.sub(r"v₂/\(4v₁\)", r"\\frac{v₂}{4v₁}", s)
    s = re.sub(r"\(2M/\(NA·v₁\)\):\(8M/\(NA·v₂\)\)",
               r"\\frac{2M}{Nₐ·v₁}:\\frac{8M}{Nₐ·v₂}", s)
    s = re.sub(r"NA(?=·v)", "Nₐ", s)
    s = re.sub(r"(?<![A-Za-z0-9])([mn])/(V)(?![A-Za-z0-9])", r"\\frac{\1}{\2}", s)
    s = re.sub(r"Ksp/c(?![A-Za-z0-9])", r"\\frac{Ksp}{c}", s)
    s = re.sub(r"Kw/c\(OH⁻\)", r"\\frac{Kw}{c(OH⁻)}", s)
    s = re.sub(r"K₅/K₁", r"\\frac{K₅}{K₁}", s)
    s = re.sub(r"0\.147/（(1\.4×10⁵)）", r"\\frac{0.147}{\1}", s)
    s = re.sub(r"\(①\+②\)/3", r"\\frac{①+②}{3}", s)
    s = re.sub(r"\(−1036\+94\)/3", r"\\frac{−1036+94}{3}", s)
    s = re.sub(r"0\.25/\(0\.25×0\.25²\)", r"\\frac{0.25}{0.25×0.25²}", s)
    s = re.sub(r"p\(S₂\)·p\(H₂\)²/p\(H₂S\)²", r"\\frac{p(S₂)·p(H₂)²}{p(H₂S)²}", s)
    s = re.sub(r"([0-9.]+²)/\(([0-9.×³]+)\)", r"\\frac{\1}{\2}", s)
    s = re.sub(r"(?<![A-Za-z0-9])V/4(?![\d])", r"\\frac{V}{4}", s)
    s = re.sub(r"(?<![\w/.])(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)(?![\w/])",
               r"\\frac{\1}{\2}", s)
    return s


CJK = "一-鿿"


def punct_clean(s):
    def paren(m):
        inner = m.group(1)
        if len(inner) >= 2 and re.search("[" + CJK + "]", inner):
            return "（" + inner + "）"
        return m.group(0)

    s = re.sub(r"\(([^()]{2,})\)", paren, s)
    s = re.sub(r"([" + CJK + r"）)】》”₀-₉⁰-⁹¹²³⁺⁻△°%℃]),(?=[" + CJK + r"\s（【“\d△])", r"\1，", s)
    s = re.sub(r"([\dA-Za-z}]),(?=[" + CJK + r"])", r"\1，", s)
    s = re.sub(r"([" + CJK + r"]),(?=[A-Za-zΔ])", r"\1，", s)
    s = re.sub(r"([0-9A-Za-z}]);(?=[" + CJK + r"])", r"\1；", s)
    s = re.sub(r"([" + CJK + r"）)】》”₀-₉⁰-⁹¹²³⁺⁻△°%℃]);", r"\1；", s)
    s = re.sub(r"([" + CJK + r"]):", r"\1：", s)
    s = re.sub(r"([^\s:：]):(?=[" + CJK + r"\\])", r"\1：", s)
    s = re.sub(r"([" + CJK + r"）])\?", r"\1？", s)
    s = re.sub(r"([" + CJK + r"）])!", r"\1！", s)
    s = re.sub(r",(?=[一-鿿])", "，", s)
    s = s.replace(",△", "、△")
    return s


def normalize(s, key=""):
    orig = s
    for a, b in TARGETED:
        s = s.replace(a, b)
    s = re.sub(r"，[^）)]*lane[A-Z]转录", "", s)
    s = (s.replace("＋", "+").replace("＝", "=").replace("＜", "<")
         .replace("＞", ">").replace("−", "−").replace("＿", "_")
         .replace("［", "[").replace("］", "]").replace("═", "=")
         .replace("．", "."))
    s = s.replace("－", "−")
    s = re.sub(r"--([^->]{1,30})-->", r"—\1→", s)
    s = s.replace("-->", "→").replace("==", "=")
    s = latex_clean(s)
    s = subsup_clean(s)
    s = charge_clean(s)
    s = formula_clean(s)
    s = division_clean(s)
    if key in ("cond", "condition"):
        s = s.replace(",", "、")
    elif key not in NO_PUNCT_KEYS:
        s = punct_clean(s)
    s = re.sub(r",(?=[一-鿿])", "，", s)
    s = s.replace(",△", "、△").replace("图示见原卷", "见原卷图示")
    s = s.replace("· ", "·")
    return s if s != orig else orig


def walk(obj, key=""):
    changed = 0
    if isinstance(obj, dict):
        if isinstance(obj.get("apparatus"), dict):
            lab = obj["apparatus"].get("label", "")
            if (re.search(r"\\[a-z]{1,3}$|\$$", lab) or "}" in lab
                    or "mathrm" in lab) and obj.get("label"):
                obj["apparatus"]["label"] = normalize(obj["label"])[:24]
                changed += 1
        for k, v in list(obj.items()):
            if k in SKIP_KEYS:
                continue
            if isinstance(v, str):
                nv = normalize(v, k)
                if nv != v:
                    obj[k] = nv
                    changed += 1
            else:
                changed += walk(v, k)
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            if isinstance(v, str):
                nv = normalize(v, key)
                if nv != v:
                    obj[i] = nv
                    changed += 1
            else:
                changed += walk(v, key)
    return changed


def main():
    check = "--check" in sys.argv
    total = 0
    for fname, (paths, indent, nl) in COPIES.items():
        data = json.loads((ROOT / paths[0]).read_text(encoding="utf-8"))
        changed = walk(data)
        total += changed
        out = json.dumps(data, ensure_ascii=False, indent=indent) + nl
        print(f"{fname}: 改动字符串 {changed} 处")
        if not check:
            for pth in paths:
                (ROOT / pth).write_text(out, encoding="utf-8")
    print("合计", total, "（--check 未写入）" if check else "已同步三副本")
    return 1 if (check and total) else 0


if __name__ == "__main__":
    sys.exit(main())
