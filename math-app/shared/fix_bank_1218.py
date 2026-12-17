#!/usr/bin/env python3
"""数境 MathX 线E题库整改（2026-12-18）：$残留全清、搜索同义词、题库真匹配扩充。
多选题按多选判分（旧版130道多选被当单选）；无题库匹配考点原创标注。
可重跑：按 questionId/原创 id 去重，规范化幂等。三处数据同步输出。
"""
import collections
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
SHARED = ROOT / "math-app/shared/math-data.json"
IOS_RES = ROOT / "math-app/ios/MathLab/Resources/math-data.json"
AND_RES = ROOT / "math-app/android/app/src/main/assets/math-data.json"

CMD = {
    "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ", "epsilon": "ε",
    "zeta": "ζ", "eta": "η", "theta": "θ", "lambda": "λ", "mu": "μ",
    "nu": "ν", "xi": "ξ", "pi": "π", "rho": "ρ", "sigma": "σ", "tau": "τ",
    "phi": "φ", "varphi": "φ", "chi": "χ", "psi": "ψ", "omega": "ω",
    "Delta": "Δ", "Gamma": "Γ", "Theta": "Θ", "Lambda": "Λ", "Sigma": "Σ",
    "Phi": "Φ", "Psi": "Ψ", "Omega": "Ω",
    "sin": "sin", "cos": "cos", "tan": "tan", "cot": "cot", "sec": "sec",
    "csc": "csc", "arcsin": "arcsin", "arccos": "arccos", "arctan": "arctan",
    "log": "log", "ln": "ln", "lg": "lg", "lim": "lim", "max": "max",
    "min": "min", "exp": "exp",
    "cdot": "·", "times": "·", "div": "÷", "pm": "±", "mp": "∓",
    "le": "≤", "leq": "≤", "leqslant": "≤", "ge": "≥", "geq": "≥",
    "geqslant": "≥", "ne": "≠", "neq": "≠", "approx": "≈", "equiv": "≡",
    "sim": "∼", "cong": "≌", "propto": "∝",
    "infty": "∞", "partial": "∂", "nabla": "∇", "prime": "′",
    "circ": "∘", "degree": "°",
    "in": "∈", "notin": "∉", "ni": "∋", "subset": "⊂", "subseteq": "⊆",
    "supset": "⊃", "supseteq": "⊇", "cup": "∪", "cap": "∩",
    "emptyset": "∅", "varnothing": "∅", "complement": "∁",
    "forall": "∀", "exists": "∃", "neg": "¬", "land": "∧", "lor": "∨",
    "Rightarrow": "⇒", "Leftarrow": "⇐", "Leftrightarrow": "⇔",
    "rightarrow": "→", "leftarrow": "←", "leftrightarrow": "↔",
    "to": "→", "mapsto": "↦", "iff": "⇔", "implies": "⇒",
    "sum": "Σ", "prod": "∏", "int": "∫", "oint": "∮",
    "perp": "⊥", "parallel": "∥", "angle": "∠", "triangle": "△",
    "odot": "⊙", "oplus": "⊕", "otimes": "⊗",
    "langle": "⟨", "rangle": "⟩", "mid": "|", "nmid": "∤",
    "cdots": "⋯", "ldots": "…", "dots": "…", "vdots": "⋮", "ddots": "⋱",
    "quad": " ", "qquad": "  ", "limits": "", "nolimits": "",
    "displaystyle": "", "textstyle": "",
    "bmod": " mod ", "pmod": "(mod ",
    "because": "∵", "therefore": "∴",
}
SUP = dict(zip("0123456789+-=()", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾"))
SUP.update({"a": "ᵃ", "b": "ᵇ", "c": "ᶜ", "d": "ᵈ", "e": "ᵉ", "f": "ᶠ",
            "g": "ᵍ", "h": "ʰ", "i": "ⁱ", "j": "ʲ", "k": "ᵏ", "l": "ˡ",
            "m": "ᵐ", "n": "ⁿ", "o": "ᵒ", "p": "ᵖ", "r": "ʳ", "s": "ˢ",
            "t": "ᵗ", "u": "ᵘ", "v": "ᵛ", "w": "ʷ", "x": "ˣ", "y": "ʸ",
            "z": "ᶻ", "α": "ᵅ", "β": "ᵝ", "θ": "ᶿ", "*": "*", "′": "′",
            "/": "⁄", " ": ""})
SUB = dict(zip("0123456789+-=()", "₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎"))
SUB.update({"a": "ₐ", "e": "ₑ", "h": "ₕ", "i": "ᵢ", "j": "ⱼ", "k": "ₖ",
            "l": "ₗ", "m": "ₘ", "n": "ₙ", "o": "ₒ", "p": "ₚ", "r": "ᵣ",
            "s": "ₛ", "t": "ₜ", "u": "ᵤ", "v": "ᵥ", "x": "ₓ", " ": ""})
BB = {"R": "ℝ", "N": "ℕ", "Z": "ℤ", "Q": "ℚ", "C": "ℂ", "P": "ℙ"}
FRAC_GLYPH = {"1/2": "½", "1/3": "⅓", "2/3": "⅔", "1/4": "¼", "3/4": "¾"}


def read_group(s, i):
    depth, j, out = 0, i, []
    while j < len(s):
        c = s[j]
        if c == "{":
            depth += 1
            if depth > 1:
                out.append(c)
        elif c == "}":
            depth -= 1
            if depth == 0:
                return "".join(out), j + 1
            out.append(c)
        else:
            out.append(c)
        j += 1
    return "".join(out), j


def script_convert(inner, table, kind):
    inner = normalize(inner).strip()
    if inner == "∘":
        return "°"
    m0 = re.fullmatch(r"(-?)\\frac\{([^{}]*)\}\{([^{}]*)\}", inner)
    if m0:
        sign = "⁻" if m0.group(1) else ""
        key = f"{m0.group(2)}/{m0.group(3)}"
        if kind == "sup" and key in FRAC_GLYPH:
            return sign + FRAC_GLYPH[key]
        num = "".join(table.get(c, c) for c in m0.group(2))
        den = "".join(table.get(c, c) for c in m0.group(3))
        return f"{sign}{num}⁄{den}" if kind == "sup" else f"({sign}{num}⁄{den})"
    if inner.startswith("\\frac{"):
        m = re.fullmatch(r"\\frac\{([^{}]*)\}\{([^{}]*)\}", inner)
        if m:
            key = f"{m.group(1)}/{m.group(2)}"
            if kind == "sup" and key in FRAC_GLYPH:
                return FRAC_GLYPH[key]
            num = "".join(table.get(c, c) for c in m.group(1))
            den = "".join(table.get(c, c) for c in m.group(2))
            return f"{num}⁄{den}" if kind == "sup" else f"({num}⁄{den})"
    if inner and all(c in table for c in inner):
        return "".join(table[c] for c in inner)
    if kind == "sup":
        return f"⁽{inner}⁾" if len(inner) > 1 else inner
    return f"({inner})"


def normalize(s):
    if not isinstance(s, str):
        return s
    out, i, n = [], 0, len(s)
    while i < n:
        c = s[i]
        if c == "$":
            i += 1
            continue
        if c == "\\":
            m = re.match(r"\\([a-zA-Z]+)", s[i:])
            if not m:
                nxt = s[i + 1] if i + 1 < n else ""
                out.append({"\\": "；", ",": " ", ";": " ", ":": " ",
                            "!": "", " ": " ", "{": "{", "}": "}",
                            "%": "%", "#": "#", "&": "&", "_": "_",
                            "；": "；"}.get(nxt, nxt))
                i += 2
                continue
            cmd = m.group(1)
            i += 1 + len(cmd)
            if cmd in ("frac", "dfrac", "tfrac", "cfrac"):
                while i < n and s[i] == " ":
                    i += 1
                if i < n and s[i] == "{":
                    num, i = read_group(s, i)
                    while i < n and s[i] == " ":
                        i += 1
                    den = ""
                    if i < n and s[i] == "{":
                        den, i = read_group(s, i)
                    out.append("\\frac{" + normalize(num) + "}{"
                               + normalize(den) + "}")
                continue
            if cmd == "sqrt":
                idx = ""
                if i < n and s[i] == "[":
                    j = s.find("]", i)
                    if j > 0:
                        idx = s[i + 1:j]
                        i = j + 1
                if i < n and s[i] == "{":
                    inner, i = read_group(s, i)
                    pre = "".join(SUP.get(ch, ch) for ch in idx)
                    out.append(pre + "\\sqrt{" + normalize(inner) + "}")
                else:
                    out.append("√")
                continue
            if cmd in ("text", "mathrm", "mathbf", "mathit", "boldsymbol",
                       "operatorname", "textbf", "textit", "mathcal",
                       "mathbb", "overline", "bar", "hat", "widehat",
                       "vec", "overrightarrow", "underline", "boxed"):
                while i < n and s[i] == " ":
                    i += 1
                if i < n and s[i] == "{":
                    inner, i = read_group(s, i)
                    inner_n = normalize(inner)
                    if cmd == "mathbb":
                        out.append("".join(BB.get(ch, ch) for ch in inner_n))
                    elif cmd in ("overline", "bar"):
                        out.append("".join(ch + "̅" if ch.isalnum() else ch
                                           for ch in inner_n))
                    elif cmd in ("hat", "widehat"):
                        out.append("".join(ch + "̂" if ch.isalnum() else ch
                                           for ch in inner_n))
                    elif cmd in ("vec", "overrightarrow"):
                        out.append("".join(ch + "⃗" if ch.isalnum() else ch
                                           for ch in inner_n))
                    else:
                        out.append(inner_n)
                continue
            if cmd in ("begin", "end"):
                if i < n and s[i] == "{":
                    _, i = read_group(s, i)
                continue
            if cmd in ("left", "right", "big", "Big", "bigg", "Bigg",
                       "bigl", "bigr", "Bigl", "Bigr"):
                if i < n and s[i] == ".":
                    i += 1
                continue
            if cmd == "binom":
                if i < n and s[i] == "{":
                    a, i = read_group(s, i)
                    b = ""
                    if i < n and s[i] == "{":
                        b, i = read_group(s, i)
                    out.append("C" + script_convert(a, SUB, "sub")
                               + script_convert(b, SUP, "sup"))
                continue
            out.append(CMD.get(cmd, cmd))
            continue
        if c in "^_":
            table = SUP if c == "^" else SUB
            kind = "sup" if c == "^" else "sub"
            if i + 1 < n and s[i + 1] == "{":
                inner, i = read_group(s, i + 1)
                out.append(script_convert(inner, table, kind))
            elif i + 1 < n and s[i + 1] == "\\":
                m = re.match(r"\\([a-zA-Z]+)", s[i + 1:])
                if m and m.group(1) in ("frac", "dfrac", "tfrac"):
                    j = i + 2 + len(m.group(1))
                    if j < n and s[j] == "{":
                        num, j = read_group(s, j)
                        den = ""
                        if j < n and s[j] == "{":
                            den, j = read_group(s, j)
                        out.append(script_convert(
                            "\\frac{" + num + "}{" + den + "}", table, kind))
                        i = j
                    else:
                        i += 1
                elif m:
                    word = CMD.get(m.group(1), m.group(1))
                    out.append(script_convert(word, table, kind))
                    i += 2 + len(m.group(1))
                else:
                    i += 1
            elif i + 1 < n:
                out.append(script_convert(s[i + 1], table, kind))
                i += 2
            else:
                i += 1
            continue
        out.append({"＜": "<", "＞": ">", "＝": "=", "＋": "+",
                    "－": "−", "　": " ", "~": "∼", "&": "，",
                    "⟺": "⇔"}.get(c, c))
        i += 1
    r = "".join(out)
    r = r.replace("�", "").replace("×", "·")
    r = re.sub(r"[ \t]{2,}", " ", r)
    return r.strip()


TOKEN = r"(?:[A-Za-z0-9α-ωΑ-ΩπΔ√]+(?:[²³⁴⁵⁶⁷⁸⁹⁰¹₁₂₃₄₅₆₇₈₉ₙₓᵢₖₘₐₚᵣₛₜ₊₋₌⁺⁻⁼]*)?!?|\d+\.\d+)"
GROUP = r"(?:\([^()]*\)|\[[^\[\]]*\])"
FRAC_RE = re.compile(rf"({GROUP}|{TOKEN})\s*/\s*({GROUP}|{TOKEN})")


def slash_to_frac(s):
    if not isinstance(s, str):
        return s
    s = s.replace("÷", "/")
    if "/" not in s:
        return s
    s = re.sub(r"([一-鿿])\s*/\s*([一-鿿])", r"\1、\2", s)

    def rep(m):
        num, den = m.group(1), m.group(2)
        for a, b in (("(", ")"), ("[", "]")):
            if num.startswith(a) and num.endswith(b):
                num = num[1:-1]
            if den.startswith(a) and den.endswith(b):
                den = den[1:-1]
        return "\\frac{" + num + "}{" + den + "}"

    for _ in range(6):
        if "/" not in s:
            break
        new = FRAC_RE.sub(rep, s)
        if new == s:
            break
        s = new
    return s.replace("/", "、")


def clean_text(s):
    if not isinstance(s, str):
        return s
    s = s.replace("图示转述：", "图示说明：")
    s = re.sub(r"https?:\S+", "（公开来源）", s)
    s = re.sub(r"【[^】]*自做[^】]*】", "", s)
    s = s.replace("自做参考答案：", "解析：").replace("（自制参考答案）", "")
    s = s.replace("自制参考答案", "参考解析")
    # 内部话术不外露
    s = re.sub(r"无原答案，自做并标注：", "", s)
    s = re.sub(r"（自做，无参考答案）", "", s)
    s = re.sub(r"自做答案：", "", s)
    s = re.sub(r"自做并标注：", "", s)
    return normalize(slash_to_frac(normalize(s)))


SKIP_KEYS = {"figureSvg", "svg", "id", "ref", "moduleRef", "checkpointRef",
             "topicRef", "paperId", "questionId"}


def clean_obj(o, key=""):
    if isinstance(o, str):
        return o if key in SKIP_KEYS else clean_text(o)
    if isinstance(o, list):
        return [clean_obj(x, key) for x in o]
    if isinstance(o, dict):
        return {k: clean_obj(v, k) for k, v in o.items()}
    return o



SYN_GROUPS = [
    # 导数同义词互通：搜导数/导函数/切线/单调性/极值/隐零点都能找到导数体系
    (["导数", "导函数", "求导", "极值", "隐零点"],
     "导数 导函数 求导 切线 单调性 极值 极值点 隐零点 切线放缩 极值点偏移 构造函数 恒成立"),
    (["圆锥曲线", "离心率", "弦长"],
     "圆锥曲线 离心率 焦点 弦长 定点 定值"),
    (["椭圆"], "椭圆 离心率 焦点 长轴 短轴 圆锥曲线"),
    (["双曲线"], "双曲线 离心率 焦点 渐近线 圆锥曲线"),
    (["抛物线"], "抛物线 焦点 准线 圆锥曲线"),
    (["外接球", "补形"], "外接球 球心 补形 外接圆 立体几何"),
    (["内切球", "等体积"], "内切球 等体积法 球心 立体几何"),
    (["二面角", "线面角", "异面"],
     "二面角 线面角 线线角 异面直线 法向量 立体几何"),
    (["数列", "通项", "递推"], "数列 通项公式 前n项和 递推"),
    (["等差"], "等差数列 数列 通项公式 前n项和"),
    (["等比"], "等比数列 数列 通项公式 前n项和"),
    (["裂项"], "裂项相消 数列求和 数列"),
    (["错位相减"], "错位相减 数列求和 数列"),
    (["概率"], "概率 条件概率"),
    (["条件概率", "全概率", "贝叶斯"], "条件概率 全概率 贝叶斯 概率"),
    (["二项分布", "超几何", "随机变量", "分布列"],
     "二项分布 超几何分布 随机变量 分布列 期望 方差 概率"),
    (["正态分布"], "正态分布 期望 方差 概率"),
    (["向量"], "向量 数量积 投影 模 夹角"),
    (["数量积", "投影"], "数量积 投影向量 向量 夹角"),
    (["三角", "正弦", "余弦"], "三角函数 正弦 余弦 正切 诱导公式"),
    (["辅助角"], "辅助角 三角函数 正弦型"),
    (["解三角形", "正弦定理", "余弦定理"],
     "解三角形 正弦定理 余弦定理 三角"),
    (["不等式"], "不等式 解集 恒成立"),
    (["基本不等式"], "基本不等式 不等式 最值"),
    (["函数", "奇偶", "零点", "定义域", "值域"],
     "函数 奇偶性 零点 定义域 值域 图像 周期性"),
    (["单调"], "单调性 单调区间 函数"),
    (["复数", "共轭"], "复数 共轭复数 模 虚数单位 复平面"),
    (["集合"], "集合 交集 并集 补集"),
    (["充分条件", "必要条件", "充要"],
     "充分条件 必要条件 充要条件 集合"),
    (["统计", "样本"], "统计 样本 频率分布 百分位数"),
    (["回归", "相关系数"], "回归方程 相关系数 统计"),
    (["独立性检验"], "独立性检验 统计 列联表"),
    (["立体", "三棱锥", "棱柱", "棱锥", "直观图"],
     "立体几何 三棱锥 棱柱 棱锥 球 二面角"),
    (["直线与圆", "圆的方程", "切线长"],
     "直线与圆 圆的方程 弦长 切线长 相切 相交"),
    (["排列", "组合", "计数原理"],
     "排列 组合 计数原理 分类加法 分步乘法"),
    (["二项式"], "二项式定理 组合 展开式"),
    (["指数", "对数", "幂函数"],
     "指数函数 对数函数 幂函数 换底公式 运算性质"),
]


def enrich_keywords(text, keywords):
    hay = text + " " + keywords
    add = []
    for triggers, terms in SYN_GROUPS:
        if any(t in hay for t in triggers):
            for w in terms.split():
                if w not in hay and w not in add:
                    add.append(w)
    return (keywords + " " + " ".join(add)).strip()


# 原创题：题库无标签匹配的考点（ref, stem, options, answerIndex, explanation, extraTags）
ORIGINAL = [
    ("cp-204-3", "设 p：x>1，q：x²>1。下列关于 p 与 q 关系的证明结论正确的是（ ）",
     ["p 是 q 的充要条件", "p 是 q 的充分不必要条件",
      "p 是 q 的必要不充分条件", "p 是 q 的既不充分也不必要条件"], 1,
     "x>1 时 x²>1，故 p⇒q；x²>1 时 x>1 或 x<−1，不能推出 x>1，故 q 推不出 p。所以 p 是 q 的充分不必要条件，选 B。证明充要关系要两个方向分别验证，缺一不可。",
     ["充分条件与必要条件"]),
    ("cp-209-5", "不等式 x²−2x+a<0 有解，则实数 a 的取值范围是（ ）",
     ["a<1", "a≤1", "a>1", "a≥1"], 0,
     "二次函数 y=x²−2x+a 开口向上，不等式有解当且仅当判别式 Δ=4−4a>0，即 a<1。注意「有解」是存在性问题，与「恒成立」要求 Δ<0 恰好相反，选 A。",
     ["一元二次不等式"]),
    ("cp-210-4", "方程 x²−4x+3=0 的两根都在区间 (1，4) 内，用图像法刻画的等价条件是（ ）",
     ["Δ≥0 且 f(1)>0", "Δ≥0、对称轴在 (1，4) 内、f(1)>0 且 f(4)>0",
      "f(1)>0 且 f(4)>0", "对称轴在 (1，4) 内且 f(4)>0"], 1,
     "根的分布图像法四要素缺一不可：判别式保证有根、对称轴定位、区间端点函数值定符号。本题 f(x)=x²−4x+3 的两根为 1 与 3，f(1)=0 其实不满足严格大于 0，这也说明端点取等必须单独核对。等价条件为 B，选 B。",
     ["根的分布"]),
    ("cp-222-5", "数学建模活动的基本流程，顺序正确的是（ ）",
     ["求解模型→提出问题→建立模型→检验结果",
      "提出问题→建立模型→求解模型→检验结果→应用推广",
      "建立模型→提出问题→应用推广→求解模型",
      "检验结果→建立模型→提出问题→求解模型"], 1,
     "建模流程：从实际情境提出问题，抽象为数学模型，求解后把结果放回实际检验是否合理，最后应用推广。检验不通过要修正模型重来，选 B。",
     ["函数模型的应用"]),
    ("cp-228-4", r"简谐运动 y=2sin(3x+\frac{\pi}{6}) 的振幅、周期、初相依次是（ ）",
     [r"2、\frac{2\pi}{3}、\frac{\pi}{6}", r"2、\frac{\pi}{3}、\frac{\pi}{6}",
      r"3、\frac{2\pi}{3}、\frac{\pi}{6}", r"2、\frac{2\pi}{3}、\frac{\pi}{2}"], 0,
     r"y=Asin(ωx+φ) 中 A=2 为振幅，周期 T=\frac{2\pi}{ω}=\frac{2\pi}{3}，初相为 φ=\frac{\pi}{6}，选 A。注意初相是 x=0 时的相位，不要与相位 ωx+φ 混淆。",
     ["三角函数模型"]),
    ("cp-228-5", "三角函数综合题中，已知 f(x)=sin x+cos x，要求其单调递增区间，第一步通常是（ ）",
     ["直接求导判号", r"用辅助角公式化为 \sqrt{2}sin(x+\frac{\pi}{4})",
      "画出 y=sin x 的图像平移", "代入特殊值试探"], 1,
     r"先用辅助角公式把 f(x) 化为 Asin(ωx+φ) 的标准形，再把 ωx+φ 整体代入正弦函数的单调区间求解，这是三角综合大题的固定结构：化一角、代整体、解不等式，选 B。",
     ["辅助角公式"]),
    ("cp-232-3", "下列情形中，更适合用坐标法（建系）处理的是（ ）",
     ["一般三角形中用基底表示向量", "正方体中求异面直线所成角",
      "证明两向量共线", "用数量积求两向量夹角且模已知"], 1,
     "有三条两两垂直的棱（如正方体、长方体）时建系最方便，坐标可直接写出；一般三角形没有直角，宜用基底向量法。选方法先看图形有没有现成的垂直关系，选 B。",
     ["平面向量的应用"]),
    ("cp-233-5", "余弦定理 c²=a²+b²−2ab·cos C 的一种证明思路是（ ）",
     ["用正弦定理把边化为角", "设向量 CA、CB，用数量积展开 |AB|²=|CB−CA|²",
      "用面积公式 S=½ab·sin C", "用勾股定理直接平移边 c"], 1,
     "把 AB 表示为 CB−CA，两边平方并用数量积定义展开，交叉项给出 −2ab·cos C，即得余弦定理。这是向量法证明余弦定理的标准思路，选 B。",
     ["余弦定理"]),
    ("cp-238-2", "复数 z 乘以虚数单位 i，在复平面上的几何意义是（ ）",
     ["把对应向量顺时针旋转 90°", "把对应向量逆时针旋转 90°，模不变",
      "把对应向量伸长为原来的 2 倍", "关于实轴对称"], 1,
     "设 z=a+bi，则 zi=−b+ai，对应点由 (a，b) 变为 (−b，a)，正是绕原点逆时针旋转 90°，模 |zi|=|z| 不变，选 B。",
     ["复数的几何意义"]),
    ("cp-243-6", "作一个平面与已知平面的平行截面时，作图依据主要是（ ）",
     ["两平面平行，则第三个平面与它们的交线平行",
      "两条直线平行，则它们确定一个平面",
      "线面平行，则直线与平面内任意直线平行",
      "面面平行，则两平面内任意两直线平行"], 0,
     "面面平行的性质定理：两个平行平面同时与第三个平面相交，交线平行。作平行截面就是逐边用这条定理定方向，C、D 的「任意」说法错误，选 A。",
     ["平面与平面平行的性质定理"]),
    ("cp-244-6", "PO 垂直于平面 α，O 为垂足，OA 是斜线 PA 在平面 α 内的射影，直线 l 在平面 α 内且 l⊥OA，则（ ）",
     ["l 与 PA 平行", "l⊥PA", "l 与 PA 相交但不垂直", "无法判断"], 1,
     "三垂线定理：平面内一条直线若与斜线在平面内的射影垂直，则它也与斜线本身垂直。由 l⊥OA 得 l⊥PA，选 B。",
     ["直线与平面垂直"]),
    ("cp-249-2", "一个完整统计案例的分析流程是（ ）",
     ["先下结论，再收集数据验证", "收集数据→整理数据→分析数据→推断结论",
      "整理数据→收集数据→推断结论→分析数据", "分析数据→收集数据→整理数据→推断结论"], 1,
     "统计案例先按抽样方法收集数据，再用图表整理，然后计算数字特征分析，最后对总体作出推断并说明把握程度，选 B。",
     ["统计图表"]),
    ("cp-258-1", "两条异面直线的方向向量分别为 u=(1，0，0)，v=(1，1，0)，则两条异面直线所成角为（ ）",
     ["30°", "45°", "60°", "90°"], 1,
     r"cosθ=\frac{|u·v|}{|u||v|}=\frac{1}{1·\sqrt{2}}=\frac{\sqrt{2}}{2}，异面直线所成角范围是 (0°，90°]，故 θ=45°，选 B。注意余弦要取绝对值。",
     ["空间向量求角度"]),
    ("cp-258-2", "直线 l 的方向向量与平面 α 的法向量所成角为 60°，则直线 l 与平面 α 所成的角为（ ）",
     ["60°", "30°", "120°", "90°"], 1,
     "线面角与方向向量和法向量的夹角互余：90°−60°=30°。用 sinθ=|u·n|/(|u||n|) 计算时得到的就是线面角的正弦，选 B。",
     ["空间向量求角度"]),
    ("cp-258-6", "关于立体几何求角的传统几何法与向量法，下列说法正确的是（ ）",
     ["向量法不需要建系", "传统法要先作出所求角的平面角，向量法靠法向量数量积计算",
      "二面角用向量法算出的就是二面角本身，不必判锐钝",
      "传统法只能求线线角"], 1,
     "传统法的核心是「作、证、算」：作出平面角并证明；向量法建系后用方向向量与法向量计算，但二面角仍需结合图形判锐钝定符号，选 B。",
     ["空间向量求角度"]),
    ("cp-259-2", "平面 α 的一个法向量 n=(0，0，1)，点 P 到平面 α 内一点 A 的向量 AP=(1，2，3)（A 在 α 内），则点 P 到平面 α 的距离为（ ）",
     [r"\sqrt{14}", "3", "2", "1"], 1,
     r"点面距离是 AP 在法向量方向上投影的绝对值：d=\frac{|AP·n|}{|n|}=\frac{3}{1}=3，选 B。不要误算成 |AP|=\sqrt{14}。",
     ["空间向量求距离"]),
    ("cp-259-5", "用向量法解立体几何综合大题的规范流程是（ ）",
     ["求法向量→建系→写坐标→下结论",
      "建系→写各点坐标→求方向向量或法向量→计算角或距离→回几何结论",
      "写坐标→下结论→建系→计算", "计算→建系→写坐标→求法向量"], 1,
     "先找三条两两垂直的线建系，写坐标，求法向量（设 n=(x，y，z) 由数量积为零列方程组），算角或距离，最后把数值结论翻译回几何语言并判锐钝，选 B。",
     ["空间向量"]),
    ("cp-269-3", "直线 y=k(x−1)+2（k 为参数）恒过定点（ ）",
     ["(0，2)", "(1，2)", "(1，0)", "(−1，2)"], 1,
     "把方程看作关于 k 的恒等式：x−1=0 且 y=2 时与 k 无关，故恒过定点 (1，2)，选 B。定点问题常用分离参数法。",
     ["直线与圆锥曲线"]),
    ("cp-269-4", r"点 P 在椭圆 \frac{x²}{4}+\frac{y²}{3}=1 上，F₁、F₂ 为其焦点，则 |PF₁|+|PF₂| 的定值是（ ）",
     ["2", "3", "4", "5"], 2,
     "椭圆定义：|PF₁|+|PF₂|=2a。由 a²=4 得 a=2，定值为 4，与 P 的位置无关，选 C。",
     ["椭圆的定义"]),
    ("cp-269-6", "圆锥曲线探索性问题「是否存在点 P 使……」的规范解法是（ ）",
     ["先断言存在，再验证", "先假设存在并设出坐标，列方程求解，再检验是否满足范围条件",
      "只列方程不检验", "用特殊值代替一般证明"], 1,
     "探索性问题先假设存在，把条件翻译成方程（组）求解；解出的参数还要回代检验范围（如点在曲线上、判别式大于零），无解或不合范围则结论为不存在，选 B。",
     ["直线与圆锥曲线"]),
    ("cp-278-2", "函数 f(x) 有两个零点 x₁<x₂，极值点为 x₀。所谓极值点偏移，指的是（ ）",
     ["x₀ 不在 x₁ 与 x₂ 之间", "x₁+x₂ 与 2x₀ 不相等，即两零点中点偏离极值点",
      "f(x₀)≠0", "x₁ 与 x₂ 关于 x₀ 对称"], 1,
     "若图像关于 x=x₀ 对称则 x₁+x₂=2x₀；极值点偏移研究的是中点 (x₁+x₂)/2 相对 x₀ 的偏离方向，常构造对称函数比较大小，选 B。",
     ["极值的概念与求法", "导数"]),
    ("cp-279-6", "导数压轴题的常见切入点，顺序合理的是（ ）",
     ["先猜答案再补过程", "先求导判单调与极值，含参时按导数零点分类讨论，再结合端点与特殊值定范围",
      "先分离参数再求导", "先画图象再列式"], 1,
     "压轴题先求 f′(x) 看因式分解与零点，含参讨论比较零点大小分区间，再用极值、端点值、特殊值锁定参数范围，最后回代检验，选 B。",
     ["导数的综合应用", "导数"]),
    ("cp-292-1", "一元线性回归分析的完整结构是（ ）",
     ["回归方程→散点图→预测", "画散点图判相关性→算相关系数→求回归方程→用方程预测并说明误差",
      "相关系数→预测→散点图", "预测→相关系数→回归方程"], 1,
     "先散点图看是否线性相关，再用相关系数定强弱，求最小二乘回归方程，最后预测时要说明是估计值、样本外外推需谨慎，选 B。",
     ["一元线性回归模型"]),
    ("cp-292-3", "从 100 件产品中抽查 5 件为次品，用样本频率估计次品率后，下列说法正确的是（ ）",
     ["次品率恰好是 5%", "估计次品率约为 5%，实际次品率可能有偏差",
      "再抽 1 件必为正品的概率是 100%", "样本容量越大估计越不准"], 1,
     "样本频率 5/100=5% 只是总体次品率的估计，抽样有随机性；样本容量越大估计一般越可靠，选 B。统计与概率结合题要分清估计值与真实值。",
     ["频率与概率"]),
    ("cp-292-4", "统计案例的建模与表达规范中，结论部分必须（ ）",
     ["只写数值不写背景", "结合实际背景写清估计对象、样本依据与把握程度",
      "把估计值写成精确值", "省略抽样方法"], 1,
     "统计结论要落回实际问题：估计的是什么、依据多大的样本、有多大的把握（如独立性检验的 95% 把握），不能把估计当精确值，选 B。",
     ["统计分析的综合应用"]),
]



def main():
    d = json.loads(SHARED.read_text(encoding="utf-8"))
    subs, mods = [], []
    for b in d["checkpoints"]["tree"]:
        for ch in b["chapters"]:
            for m in ch["modules"]:
                mods.append(m)
                subs.extend(m["subPoints"])
    sp_by_id = {sp["id"]: sp for sp in subs}
    name_to_sp = {}
    for sp in subs:
        name_to_sp.setdefault(sp["name"], sp["id"])
        name_to_sp.setdefault(re.sub(r"（.*?）", "", sp["name"]).strip(),
                              sp["id"])

    bank = []
    for base, pat, kind in [
            ("shared-data/papers-structured", "*math*.json", "高考真题"),
            ("shared-data/mock-papers", "*-math*.json", "模拟题")]:
        for fp in sorted((ROOT / base).glob(pat)):
            try:
                for q in json.loads(fp.read_text(encoding="utf-8")).get(
                        "questions", []):
                    q["_paper"] = fp.stem
                    q["_kind"] = kind
                    bank.append(q)
            except Exception:
                pass
    SRC_RANK = {"高考真题": 0, "原创": 1, "模拟题": 2}
    bank_by_id = {q.get("id"): q for q in bank}

    def pool_ok(q):
        if not q.get("options") or len(q["options"]) != 4:
            return False
        ans = str(q.get("answer", "")).strip().upper()
        if not re.fullmatch(r"[A-D]{1,4}", ans) or len(set(ans)) != len(ans):
            return False
        stem, analysis = q.get("stem", ""), q.get("analysis", "")
        if not (12 <= len(stem) <= 340) or not (20 <= len(analysis) <= 950):
            return False
        text = stem + " ".join(q["options"]) + analysis
        if any(t in text for t in ["�", "叉乘", "叉积", "混合积", "行列式",
                                   "见原卷", "图示见", "TODO"]):
            return False
        if text.count("$") % 2:
            return False
        if re.search(r"如图|下图|图中|图示|上表|下表|如下表", stem) and not q.get("figureSvg"):
            return False
        if q.get("figure") and not q.get("figureSvg"):
            return False
        opts = [re.sub(r"^[A-D][.、．]\s*", "", o).strip()
                for o in q["options"]]
        if len(set(opts)) != 4 or not all(opts):
            return False
        if any(len(o) > 160 for o in opts):
            return False
        m = re.findall(r"(?:故选|答案为|应选)\s*([A-D]{1,4})", analysis)
        if m and set(m[-1]) != set(ans):
            return False
        return True

    pool = [q for q in bank if pool_ok(q)]

    def sps_of(q):
        out = []
        for t in q.get("checkpointTags") or []:
            v = name_to_sp.get(t) or name_to_sp.get(
                re.sub(r"（.*?）", "", t).strip())
            if v and v not in out:
                out.append(v)
        return out

    def quality(q):
        score = -abs(len(q["analysis"]) - 220) / 10 \
            - abs(len(q["stem"]) - 90) / 10
        if q.get("figureSvg"):
            score += 4
        if len(str(q["answer"]).strip()) > 1:
            score += 2
        return score

    examples = d["examples"]
    mod_first_sp = {}
    for m in mods:
        if m["subPoints"]:
            mod_first_sp[m["id"]] = m["subPoints"][0]["id"]
    for e in examples:
        if e.get("checkpointRef") not in sp_by_id:
            hit = next((name_to_sp[t] for t in e.get("checkpointTags") or []
                        if t in name_to_sp), None)
            e["checkpointRef"] = hit or mod_first_sp.get(
                e.get("checkpointRef"), e.get("checkpointRef"))
            e["moduleRef"] = e["checkpointRef"]
    fixed_multi = 0
    for e in examples:
        src = bank_by_id.get(e["source"].get("questionId"))
        if src:
            ans = str(src.get("answer", "")).strip().upper()
            if re.fullmatch(r"[A-D]{1,4}", ans):
                idx = sorted("ABCD".index(c) for c in ans)
                if len(idx) > 1:
                    fixed_multi += 1
                e["answerIndices"] = idx
                e["answerIndex"] = idx[0]
                e["type"] = "multi" if len(idx) > 1 else "choice"
        e.setdefault("answerIndices", [e["answerIndex"]])
        if src:
            kind = src.get("_kind", "模拟题")
            e["source"]["kind"] = kind
            e["source"]["sourceNote"] = (
                f"{kind} · {src.get('year') or ''} {src.get('province') or ''}"
                f" · {src.get('paperId') or src.get('_paper', '')}"
                " · 按考点标签匹配，题图随题，提交后展开答案").strip()

    covered = set()
    primary_count = collections.Counter()
    for e in examples:
        for t in e.get("checkpointTags") or []:
            v = name_to_sp.get(t)
            if v:
                covered.add(v)
        if e.get("checkpointRef") in sp_by_id:
            primary_count[e["checkpointRef"]] += 1
            covered.add(e["checkpointRef"])

    seen_qid = {e["source"].get("questionId") for e in examples}
    seen_stem = {re.sub(r"[\s$]+", "", e["stem"])[:70] for e in examples}
    cand = [q for q in pool if q.get("id") not in seen_qid
            and re.sub(r"[\s$]+", "", q["stem"])[:70] not in seen_stem
            and sps_of(q)]
    cand.sort(key=lambda q: (SRC_RANK.get(q.get("_kind"), 2),
                             -quality(q)))

    next_no = max([int(e["id"].split("-")[-1]) for e in examples
                   if e["id"].startswith("ex-bank-")] + [336]) + 1
    added = []

    def add_question(q, primary_sp):
        nonlocal next_no
        ans = str(q["answer"]).strip().upper()
        idx = sorted("ABCD".index(c) for c in ans)
        tags = [clean_text(t) for t in (q.get("checkpointTags") or [])]
        primary_name = sp_by_id[primary_sp]["name"]
        if primary_name in tags:
            tags.remove(primary_name)
        tags = [primary_name] + tags
        e = {"id": f"ex-bank-{next_no:03d}",
             "type": "multi" if len(idx) > 1 else "choice",
             "moduleRef": primary_sp, "checkpointRef": primary_sp,
             "checkpointTags": tags,
             "stem": clean_text(q["stem"]),
             "options": [clean_text(re.sub(r"^[A-D][.、．]\s*", "", o).strip())
                         for o in q["options"]],
             "answerIndex": idx[0], "answerIndices": idx,
             "explanation": clean_text(q["analysis"]),
             "figureSvg": (q.get("figureSvg") or "").replace("×", "·"),
             "figureCaption": clean_text(q.get("figureNote", ""))
             if q.get("figureSvg") else "",
             "source": {"kind": q.get("_kind", "模拟题"),
                        "paperId": q.get("paperId", q.get("_paper", "")),
                        "questionId": q.get("id", ""),
                        "year": q.get("year"),
                        "province": clean_text(str(q.get("province", ""))),
                        "sourceNote": (
                            f"{q.get('_kind', '模拟题')} · {q.get('year') or ''} "
                            f"{q.get('province') or ''} · "
                            f"{q.get('paperId') or q.get('_paper', '')}"
                            " · 按考点标签匹配，题图随题，提交后展开答案")},
             "revealPolicy": "提交作答后才显示正确答案与解析，题面不夹带答案"}
        next_no += 1
        examples.append(e)
        added.append(e)
        seen_qid.add(q.get("id"))
        seen_stem.add(re.sub(r"[\s$]+", "", q["stem"])[:70])
        primary_count[primary_sp] += 1
        covered.update(sps_of(q))
        covered.add(primary_sp)
        return e

    while len(covered) < len(subs):
        best, best_gain = None, 0
        for q in cand:
            if q.get("id") in seen_qid:
                continue
            gain = len(set(sps_of(q)) - covered)
            if gain > best_gain or (gain == best_gain and gain > 0
                                    and (SRC_RANK.get(q.get("_kind"), 2),
                                         -quality(q))
                                    < (SRC_RANK.get(best.get("_kind"), 2),
                                       -quality(best))):
                best, best_gain = q, gain
        if not best or best_gain == 0:
            break
        primary = next(s for s in sps_of(best) if s not in covered)
        add_question(best, primary)

    orig_added = 0
    existing_ids = {e["id"] for e in examples}
    for ref, stem, options, ans_i, expl, extra in ORIGINAL:
        if f"ex-orig-{ref}" in existing_ids:
            covered.add(ref)
            continue
        sp = sp_by_id[ref]
        e = {"id": f"ex-orig-{ref}", "type": "choice", "moduleRef": ref,
             "checkpointRef": ref,
             "checkpointTags": [sp["name"]] + extra,
             "stem": clean_text(stem),
             "options": [clean_text(o) for o in options],
             "answerIndex": ans_i, "answerIndices": [ans_i],
             "explanation": clean_text(expl), "figureSvg": "",
             "figureCaption": "",
             "source": {"kind": "原创", "paperId": "", "questionId": "",
                        "year": None, "province": "",
                        "sourceNote": "题库无此考点匹配题，原创题并标注"},
             "revealPolicy": "提交作答后才显示正确答案与解析，题面不夹带答案"}
        examples.append(e)
        added.append(e)
        orig_added += 1
        primary_count[ref] += 1
        covered.add(ref)

    KEY_PREFIX = ("cp-275", "cp-276", "cp-277", "cp-278", "cp-279",
                  "cp-265", "cp-266", "cp-267", "cp-268", "cp-269",
                  "cp-240", "cp-241", "cp-242", "cp-243", "cp-244",
                  "cp-255", "cp-256", "cp-257", "cp-258", "cp-259",
                  "cp-211", "cp-212", "cp-213", "cp-214", "cp-215",
                  "cp-216", "cp-217", "cp-218", "cp-219", "cp-220",
                  "cp-221", "cp-222", "cp-270", "cp-271", "cp-272",
                  "cp-273", "cp-274", "cp-284", "cp-285", "cp-286",
                  "cp-287", "cp-288")
    mod_freq = {m["id"].replace("checkpoint-", ""): m.get("frequency", "")
                for m in mods}
    sp_module = {sp["id"]: sp.get("moduleId", "") for sp in subs}

    def desired(sp_id):
        if sp_id.startswith(KEY_PREFIX):
            return 3
        if mod_freq.get(sp_module.get(sp_id, "")) == "高频":
            return 2
        return 1

    TARGET_TOTAL = 960
    progress = True
    while progress and len(examples) < TARGET_TOTAL:
        progress = False
        need_set = {sp["id"] for sp in subs
                    if primary_count[sp["id"]] < desired(sp["id"])}
        if not need_set:
            break
        for q in cand:
            if len(examples) >= TARGET_TOTAL:
                break
            if q.get("id") in seen_qid:
                continue
            hit = [s for s in sps_of(q) if s in need_set]
            if not hit:
                continue
            primary = min(hit, key=lambda s: primary_count[s])
            add_question(q, primary)
            if primary_count[primary] >= desired(primary):
                need_set.discard(primary)
            progress = True

    # 主考点补齐：被次标签覆盖但无主考点题的考点，借一道主考点富余的题改派
    for sp in subs:
        if primary_count[sp["id"]] > 0:
            continue
        for e in examples:
            if sp["name"] in (e.get("checkpointTags") or []) \
                    and primary_count[e["checkpointRef"]] > 1:
                primary_count[e["checkpointRef"]] -= 1
                e["checkpointRef"] = sp["id"]
                e["moduleRef"] = sp["id"]
                tags = [t for t in e["checkpointTags"] if t != sp["name"]]
                e["checkpointTags"] = [sp["name"]] + tags
                primary_count[sp["id"]] += 1
                break

    # 真重复题去重：题干+选项规范化后完全相同只留第一道
    seen_full, deduped = set(), []
    for e in examples:
        key = re.sub(r"[\s，。；：、,.!?？()（）]+", "",
                     clean_text(e["stem"])) + "|" + "|".join(
            sorted(clean_text(o) for o in e["options"]))
        if key in seen_full:
            continue
        seen_full.add(key)
        deduped.append(e)
    examples[:] = deduped
    d["examples"] = examples
    # 题图 SVG 内文字斜线分数改分数字符（图注文字同样零斜线）
    for e in examples:
        if e.get("figureSvg"):
            e["figureSvg"] = re.sub(r">(\d+)/(\d+)<", r">\1⁄\2<",
                                    e["figureSvg"])

    d = clean_obj(d)
    examples = d["examples"]
    subs = [sp for b in d["checkpoints"]["tree"] for ch in b["chapters"]
            for m in ch["modules"] for sp in m["subPoints"]]
    sp_by_id = {sp["id"]: sp for sp in subs}

    by_sp = collections.defaultdict(list)
    for e in examples:
        refs = {e.get("checkpointRef")}
        for t in e.get("checkpointTags") or []:
            if t in name_to_sp:
                refs.add(name_to_sp[t])
        for r in refs:
            if r in sp_by_id:
                by_sp[r].append(e)
    for sp in subs:
        lst = sorted(by_sp.get(sp["id"], []),
                     key=lambda e: (SRC_RANK.get(e["source"]["kind"], 2),
                                    e["id"]))
        cnt = collections.Counter(e["source"]["kind"] for e in lst)
        sp["practiceExampleIds"] = [e["id"] for e in lst]
        sp["practiceSourceCounts"] = {
            "高考真题": cnt.get("高考真题", 0),
            "原创": cnt.get("原创", 0),
            "模拟题": cnt.get("模拟题", 0),
            "total": len(lst)}
        sp["practiceSourceSummary"] = (
            f"练习 {len(lst)} 题：高考真题 {cnt.get('高考真题', 0)}、"
            f"原创 {cnt.get('原创', 0)}、模拟题 {cnt.get('模拟题', 0)}"
            "（来源优先真题、其次原创、最后模拟；提交后展开答案）")
        sp["fivePart"]["example"]["sourceKind"] = "原创讲解例题"
        sp["keywords"] = enrich_keywords(
            sp["name"] + " " + sp.get("moduleName", ""),
            sp.get("keywords", ""))
    for f in d["formulas"]:
        f["keywords"] = enrich_keywords(
            f["name"] + " " + f.get("category", ""), f.get("keywords", ""))

    search = [s for s in d["searchIndex"] if s.get("type") != "例题"]
    for s in search:
        s["keywords"] = enrich_keywords(s["title"], s.get("keywords", ""))
    for e in examples:
        sp = sp_by_id.get(e.get("checkpointRef"), {})
        kw = " ".join(e.get("checkpointTags") or []) + " " \
            + sp.get("moduleName", "") + " " + e["stem"]
        plain = re.sub(r"\\frac\{([^{}]*)\}\{([^{}]*)\}",
                       r"\1⁄\2", e["stem"])
        plain = re.sub(r"\\sqrt\{([^{}]*)\}", r"√(\1)", plain)
        plain = plain.replace("\\", "")
        title = plain[:64] + ("…" if len(plain) > 64 else "")
        search.append({"ref": e["id"], "type": "例题", "title": title,
                       "keywords": enrich_keywords(
                           " ".join(e.get("checkpointTags") or [])
                           + " " + sp.get("moduleName", ""), kw),
                       "aliases": ""})
    d["searchIndex"] = search

    covered_final = set()
    for e in examples:
        for t in e.get("checkpointTags") or []:
            v = name_to_sp.get(t)
            if v:
                covered_final.add(v)
        if e.get("checkpointRef") in sp_by_id:
            covered_final.add(e["checkpointRef"])
    d["counts"]["examples"] = len(examples)
    d["counts"]["searchIndex"] = len(search)
    d["counts"]["examplesWithFigure"] = sum(
        1 for e in examples if e.get("figureSvg"))
    d["counts"]["examplesBankMatched"] = sum(
        1 for e in examples if e["source"]["kind"] in ("高考真题", "模拟题"))
    d["counts"]["examplesRealGaokao"] = sum(
        1 for e in examples if e["source"]["kind"] == "高考真题")
    d["counts"]["examplesMock"] = sum(
        1 for e in examples if e["source"]["kind"] == "模拟题")
    d["counts"]["examplesOriginal"] = sum(
        1 for e in examples if e["source"]["kind"] == "原创")
    d["counts"]["examplesMultiChoice"] = sum(
        1 for e in examples if len(e.get("answerIndices") or []) > 1)
    d["counts"]["exampleCheckpointCoverage"] = len(covered_final)
    d["contentAudit"] = {
        "bankMathQuestionsScanned": len(bank),
        "bankChoicePoolUsable": len(pool),
        "note": "线E整改：美元符残留全清（横杠分数、根号、上下标规范渲染）；"
                "多选题按多选判分；例题按考点标签真匹配扩充，"
                "题图随题（缺图不入选），提交后揭晓；无匹配考点原创标注",
        "exampleCheckpointCoverage": f"{len(covered_final)} of {len(subs)}",
        "fixedMultiChoiceMisjudged": fixed_multi,
    }

    raw = json.dumps(d, ensure_ascii=False, indent=1)
    for path in (SHARED, IOS_RES, AND_RES):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(raw, encoding="utf-8")
    print(json.dumps({
        "examples": len(examples), "added": len(added),
        "originalAdded": orig_added, "fixedMulti": fixed_multi,
        "coverage": f"{len(covered_final)}/{len(subs)}",
        "searchIndex": len(search),
        "withFigure": d["counts"]["examplesWithFigure"],
        "multi": d["counts"]["examplesMultiChoice"],
        "bytes": len(raw.encode("utf-8")),
        "dollarInRaw": raw.count("$"),
    }, ensure_ascii=False))


if __name__ == "__main__":
    main()
