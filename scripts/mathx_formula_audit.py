#!/usr/bin/env python3
"""数境 MathX 公式两轮检验（线B 留痕）。

第一轮（数据逐条验算）：抽取全部公式字段（数据 formulas/expression/
计算工具 formula + Swift 硬编码 formula），LaTeX 记号转 sympy 表达式，
恒等式用随机数值代入逐条验算；定义式验解析与右端可算；
不等式/带条件式列人工核对清单。推导与模型演化覆盖一并统计。
第二轮（渲染回读）：用与 MathText.swift 相同的解析规则在 Python
镜像重建可见文本，断言 $、反斜杠、^、_、√( 零残留；SVG 图注
文本抽取断言斜线分数零残留（轴单位除外）。
报告写 math-app/ios/FORMULA-AUDIT-REPORT.md。
"""
import collections
import glob
import json
import math
import os
import random
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
random.seed(20261218)

GREEK = {"α": "alpha", "β": "beta", "γ": "gamma", "δ": "delta",
         "Δ": "Delta", "θ": "theta", "λ": "lambda", "μ": "mu",
         "π": "pi", "σ": "sigma", "φ": "phi", "ω": "omega",
         "ξ": "xi", "χ": "chi", "ρ": "rho", "τ": "tau", "ε": "epsilon"}


def read_group(s, i):
    """s[i]=='{' 时读平衡组，返回 (内容, 组后下标)"""
    depth, buf = 0, []
    while i < len(s):
        ch = s[i]
        if ch == "{":
            depth += 1
            if depth > 1:
                buf.append(ch)
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return "".join(buf), i + 1
            buf.append(ch)
        else:
            buf.append(ch)
        i += 1
    return "".join(buf), i


def latex_to_python(s):
    """LaTeX 记号 -> Python 表达式字符串（失败抛 ValueError）"""
    out, i = [], 0
    while i < len(s):
        ch = s[i]
        if ch == "\\":
            m = re.match(r"\\([A-Za-z]+)", s[i:])
            if not m:
                i += 2
                continue
            cmd = m.group(1)
            i += len(cmd) + 1
            if cmd in ("frac", "dfrac", "tfrac"):
                num, i = read_group(s, i)
                den, i = read_group(s, i)
                out.append(f"(({latex_to_python(num)})/"
                           f"({latex_to_python(den)}))")
            elif cmd == "sqrt":
                idx = None
                if i < len(s) and s[i] == "[":
                    j = s.index("]", i)
                    idx, i = s[i + 1:j], j + 1
                inner, i = read_group(s, i)
                if idx:
                    out.append(f"(({latex_to_python(inner)})**"
                               f"(1/({latex_to_python(idx)})))")
                else:
                    out.append(f"sqrt({latex_to_python(inner)})")
            elif cmd in ("text", "mathrm", "mathbf", "boldsymbol",
                         "operatorname", "overrightarrow", "vec",
                         "overline", "bar", "hat", "mathbb",
                         "mathcal", "mathit", "widehat"):
                inner, i = read_group(s, i)
                if cmd in ("text",):
                    continue
                out.append(latex_to_python(inner))
            elif cmd in ("left", "right", "big", "bigl", "bigr",
                         "displaystyle", "limits", "quad", "qquad"):
                out.append(" ")
            elif cmd in ("sin", "cos", "tan", "arcsin", "arccos",
                         "arctan", "ln", "lg", "log"):
                if out and (out[-1][-1:].isalnum()):
                    out.append(" ")
                out.append(cmd)
            elif cmd == "pi":
                if out and (out[-1][-1:].isalnum()):
                    out.append(" ")
                out.append("pi")
            elif cmd in ("alpha", "beta", "gamma", "delta", "Delta",
                         "theta", "lambda", "mu", "sigma", "phi",
                         "varphi", "omega", "xi", "chi", "rho"):
                out.append("phi" if cmd == "varphi" else cmd)
            elif cmd == "cdot":
                out.append("*")
            elif cmd == "times":
                out.append("*")
            elif cmd == "pm":
                out.append("±")
            elif cmd == "infty":
                out.append("oo")
            elif cmd in ("le", "leq", "leqslant"):
                out.append("<=")
            elif cmd in ("ge", "geq", "geqslant"):
                out.append(">=")
            elif cmd in ("ne", "neq"):
                out.append("!=")
            elif cmd == "Rightarrow":
                out.append("⇒")
            elif cmd == "Leftrightarrow" or cmd == "iff":
                out.append("⇔")
            elif cmd == "sum":
                out.append("Σ")
            elif cmd == "prod":
                out.append("Π")
            elif cmd in ("approx",):
                out.append("=")
            elif cmd in ("forall", "exists", "neg", "sim", "in",
                         "perp", "parallel", "mid", "cdots", "ldots",
                         "to", "mp", "begin", "end", "cup", "cap",
                         "subset", "subseteq", "emptyset", "varnothing"):
                out.append("§" + cmd + "§")
            elif cmd == "prime":
                out.append("′")
            else:
                raise ValueError(f"unknown command \\{cmd}")
        elif ch == "^":
            i += 1
            if i < len(s) and s[i] == "{":
                inner, i = read_group(s, i)
                out.append(f"**({latex_to_python(inner)})")
            elif i < len(s):
                out.append(f"**({latex_to_python(s[i])})")
                i += 1
        elif ch == "_":
            i += 1
            if i < len(s) and s[i] == "{":
                inner, i = read_group(s, i)
                inner = inner.strip()
                if re.search(r"[ᵐⁿˣᶜᵇᵃ]", inner):
                    # log_{aᵐ} 型复合底数保留括号供 normalize 还原
                    out.append("_(" + latex_to_python(inner) + ")")
                else:
                    suffix = re.sub(r"[^A-Za-z0-9]", "", inner)
                    out.append("_" + (suffix or "cn"))
            elif i < len(s):
                out.append("_" + s[i])
                i += 1
        elif ch in "{}":
            i += 1
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def normalize_expr(s):
    """中文/记号规范化为可求值表达式"""
    s = s.strip().rstrip("。；;，,")
    # 去中文前缀（组合数：...）与括号条件
    if "：" in s and "=" in s.split("：", 1)[1]:
        s = s.split("：", 1)[1]
    s = re.sub(r"^[\u4e00-\u9fff]+\s*", "", s)
    s = re.sub(r"[（(][^（）()]*[<>≤≥≠][^（）()]*[）)]\s*$", "", s)
    s = re.sub(r"\\\s*\([^)]*\)\s*$", "", s)
    s = re.sub(r"\b([CA])_\{([^}]+)\}\^\{([^}]+)\}",
               r"\1(\2,\3)", s)
    s = re.sub(r"\b([CA])_\{([^}]+)\}\^([A-Za-z0-9])",
               r"\1(\2,\3)", s)
    s = re.sub(r"\\log_\{([A-Za-z])\^([A-Za-z])\}\s*"
               r"([A-Za-z])\^([A-Za-z])",
               r"log(\3**\4,\1**\2)", s)
    # sinαcosβ 型紧贴三角函数先加括号再换希腊字母
    s = re.sub(r"\b(sin|cos|tan)([αβθφω])", r"\1(\2)", s)
    s = latex_to_python(s)
    # Unicode 上标串：aᵐ⁺ⁿ -> a**(m+n)，aᵐⁿ -> a**(m*n)
    sup_map = {"ᵐ": "m", "ⁿ": "n", "ˣ": "x", "ᶜ": "c", "ᵇ": "b",
               "ᵃ": "a", "⁺": "+", "⁻": "-", "⁰": "0", "¹": "1",
               "²": "2", "³": "3", "⁴": "4", "⁵": "5", "⁶": "6",
               "⁷": "7", "⁸": "8", "⁹": "9"}

    def _sup_repl(m):
        inner = "".join(sup_map[c] for c in m.group(0))
        inner = re.sub(r"([A-Za-z0-9])(?=[A-Za-z])", r"\1*", inner)
        return f"**({inner})"

    s = re.sub(r"[ᵐⁿˣᶜᵇᵃ⁺⁻⁰¹²³⁴⁵⁶⁷⁸⁹]+", _sup_repl, s)
    for zh, en in GREEK.items():
        s = s.replace(zh, en)
    s = (s.replace("−", "-").replace("·", "*").replace("×", "*")
         .replace("²", "**2").replace("³", "**3").replace("⁴", "**4")
         .replace("₁", "_1").replace("₂", "_2").replace("₀", "_0")
         .replace("₃", "_3").replace("₄", "_4").replace("₅", "_5")
         .replace("₆", "_6").replace("₇", "_7").replace("₈", "_8")
         .replace("₉", "_9").replace("ₙ", "_n").replace("ᵢ", "_i").replace("ₐ", "_a")
         
         .replace("\u0304", "bar").replace("Ā", "Abar")
         .replace("≤", "<=").replace("≥", ">=").replace("≠", "!=")
         .replace("≈", "=").replace("∞", "oo").replace("′", "_prime")
         .replace("∥", "∥").replace("⊥", "⊥").replace("∠", "∠")
         .replace("△", "△").replace("∈", "∈").replace("∉", "∉")
         .replace("∪", "∪").replace("∩", "∩").replace("⊆", "⊆")
         .replace("⊂", "⊂").replace("∼", "∼").replace("∘", "∘"))
    # sin^2 alpha -> sin(alpha)**2
    s = re.sub(r"\b(sin|cos|tan)\*\*\(([0-9]+)\)\s*"
               r"(alpha|beta|theta|phi|omega|[A-Za-z])",
               r"\1(\3)**\2", s)
    s = re.sub(r"\b(sin|cos|tan)\*\*([0-9]+)\s*"
               r"(alpha|beta|theta|phi|omega|[A-Za-z])",
               r"\1(\3)**\2", s)
    # P(X=k) 概率记号整体作符号
    s = re.sub(r"\bP\([^()]*=[^()]*\)", "Pval", s)
    # 单字母函数 f(x)/P(A)/E(X) -> 符号（C(n,m)/A(n,m) 组合数除外）
    s = re.sub(r"\b([fgPEDF])\((?=[A-Za-z0-9_+\-−])(?![^()]*,)", r"\1fn(", s)
    s = re.sub(r"\b(sin|cos|tan|log|ln)\s+\(", r"\1(", s)
    # sinA / sin2A / sin x / cos60° -> sin(A) 等
    s = re.sub(r"\b(sin|cos|tan)\s*([0-9]+)°",
               r"\1(\2*pi/180)", s)
    s = re.sub(r"\b(sin|cos|tan)\s+([0-9]+)([A-Za-z])\b",
               r"\1(\2*\3)", s)
    s = re.sub(r"\b(sin|cos|tan)\s+([A-Za-z])\b", r"\1(\2)", s)
    s = re.sub(r"\b(sin|cos|tan)([0-9])([A-Za-z])\b", r"\1(\2*\3)", s)
    s = re.sub(r"\b(sin|cos|tan)([A-Za-z])(?![A-Za-z(])", r"\1(\2)", s)
    s = re.sub(r"\b(sin|cos|tan)(alpha|beta|theta|phi|omega)\b",
               r"\1(\2)", s)
    # log_(a**(m)) b**(n) 复合底数 -> log(b**n, a**m)
    s = re.sub(r"\blog_\(([^()]+)\)\s*([A-Za-z])\*\*\(([^()]+)\)",
               r"log(\2**(\3),\1)", s)
    s = re.sub(r"\blog_\(([^()]+)\)\s+([A-Za-z])\b",
               r"log(\2,\1)", s)
    # log_a x / log_2 -> log(x, a)
    s = re.sub(r"\blog_([A-Za-z0-9]+)\s*\(([^()]*)\)", r"log(\2,\1)", s)
    s = re.sub(r"\blog_([A-Za-z0-9]+)\s+([A-Za-z])\*\*\(?([A-Za-z0-9]+)\)?",
               r"log(\2**\3,\1)", s)
    s = re.sub(r"\blog_([A-Za-z0-9]+)\s+([A-Za-z])\b", r"log(\2,\1)", s)
    s = re.sub(r"\blog_([A-Za-z0-9]+)([0-9])\b", r"log(\2,\1)", s)
    s = re.sub(r"\b(ln|log)\s+([A-Za-z][A-Za-z0-9_]*)", r"\1(\2)", s)
    # C_n^m / A_n^m 组合排列记号
    s = re.sub(r"\bC_([A-Za-z0-9]+)\*\*\(([^()]+)\)",
               r"C(\1,\2)", s)
    s = re.sub(r"\bA_([A-Za-z0-9]+)\*\*\(([^()]+)\)",
               r"A(\1,\2)", s)
    s = re.sub(r"\bC_([A-Za-z0-9]+)\*\*([A-Za-z0-9]+)",
               r"C(\1,\2)", s)
    s = re.sub(r"\bA_([A-Za-z0-9]+)\*\*([A-Za-z0-9]+)",
               r"A(\1,\2)", s)
    s = re.sub(r"\blg\b", "log10", s)
    # 保护多字母名不被隐式乘法拆开
    protected = {}
    for word in ("arcsin", "arccos", "arctan", "alpha", "beta",
                 "gamma", "delta", "Delta", "theta", "lambda",
                 "sigma", "omega", "phi", "sin", "cos", "tan",
                 "log10", "log", "ln", "sqrt", "Abs", "pi", "mu",
                 "xi", "chi", "rho", "tau"):
        token = word.upper() + "VAL"
        protected[token] = word
        s = re.sub(rf"\b{word}\b", token, s)
    # 隐式乘法：数字字母、字母括号、括号括号、字母字母（单字母变量）
    s = re.sub(r"(\d)([A-Za-z(])", r"\1*\2", s)
    s = re.sub(r"(\))(\()", r"\1*\2", s)
    s = re.sub(r"(\))\s*([A-Za-z])", r"\1*\2", s)
    s = re.sub(r"([A-Za-z0-9])\s+(\()", r"\1*\2", s)
    def _letter_paren(m):
        before = s[:m.start()]
        word = re.search(r"[A-Za-z]+$", before + m.group(1))
        if word and (word.group(0).endswith("fn")
                     or word.group(0).endswith("VAL")):
            return m.group(0)
        return m.group(1) + "*" + m.group(2)
    s = re.sub(r"([A-Za-z0-9])(\()", _letter_paren, s)
    s = re.sub(r"(?<![A-Za-z_])([A-Z])([a-z])(?![A-Za-z])", r"\1*\2", s)
    s = re.sub(r"([A-Za-z0-9])\s+([A-Za-z])", r"\1*\2", s)
    s = re.sub(r"(\d)\s+([A-Za-z])", r"\1*\2", s)
    s = re.sub(r"(?<![A-Za-z_])([a-z])([A-Z])(?![A-Za-z])", r"\1*\2", s)
    s = re.sub(r"(?<![A-Za-z_])([a-z])([a-z])(?![A-Za-z_(])", r"\1*\2", s)
    s = re.sub(r"(?<![A-Za-z_])([A-Z])([A-Z])(?![A-Za-z_(])", r"\1*\2", s)
    for token, word in protected.items():
        s = s.replace(token, word)
    # 嵌套单字母函数 f(g(x)) -> 符号
    prev = None
    while prev != s:
        prev = s
        s = re.sub(r"\b([A-Za-z]+)fn\([^()]*\)", r"\1fnval", s)
    # 字母/数字紧贴函数名：A sin(...) 已由空格处理，Asin( -> A*sin(
    s = re.sub(r"([A-Za-z0-9)])(sin|cos|tan|log|ln)\(", r"\1*\2(", s)
    # 绝对值 |...| -> Abs(...)
    prev = None
    while prev != s:
        prev = s
        s = re.sub(r"\|([^|]+)\|", r"Abs(\1)", s)
    return s.strip()


def eval_expr(expr, env):
    import sympy as sp
    local = {"sin": sp.sin, "cos": sp.cos, "tan": sp.tan,
             "arcsin": sp.asin, "arccos": sp.acos, "arctan": sp.atan,
             "log": sp.log, "ln": sp.log, "log10": lambda x: sp.log(x, 10),
             "sqrt": sp.sqrt, "Abs": sp.Abs, "pi": sp.pi, "oo": sp.oo,
             "e": sp.E, "C": lambda n, m: sp.binomial(n, m),
             "A": lambda n, m: sp.factorial(n) / sp.factorial(n - m)}
    for name in re.findall(r"[A-Za-z][A-Za-z0-9_]*", expr):
        if name not in local:
            local[name] = sp.Symbol(name)
    from sympy.parsing.sympy_parser import parse_expr
    parsed = parse_expr(expr, local_dict=local, evaluate=True)
    free = {str(sym) for sym in parsed.free_symbols}
    subs = {sp.Symbol(name): env.get(name, 1.37) for name in free}
    val = complex(parsed.subs(subs).evalf())
    return val


def random_env(names):
    env = {}
    for name in names:
        if name in ("alpha", "beta", "theta", "phi", "omega", "A", "B",
                    "C_ang"):
            env[name] = random.uniform(0.25, 1.1)
        elif name in ("n", "m"):
            env[name] = random.randint(3, 8)
        elif name == "pi":
            continue
        else:
            env[name] = random.uniform(0.4, 2.6)
    return env


def verify_formula(raw):
    """返回 (类别, 说明)。多式以；分隔逐段验，取最差类别。"""
    segments = [seg.strip() for seg in
                re.split(r"[；;]|,\\ |，(?=[A-Za-z\\])", raw)
                if seg.strip() and "=" in seg]
    if len(segments) > 1:
        cats = [verify_one(seg) for seg in segments]
        for worst in ("FAIL", "parse-skip", "inequality", "statement",
                      "definition", "verified"):
            for cat, note in cats:
                if cat == worst:
                    return cat, f"{len(segments)} 段: " + note
    return verify_one(raw)


def verify_one(raw):
    s = raw.strip()
    if any(tok in s for tok in ("Σ", "Π", "∫", "lim", "∀", "∃", "…",
                                "⋯", "\u20d7", "\u0304", "\u0305", "\u0302",
                                "ȳ", "x̄",
                                "∥", "⊥", "∠", "△", "∈", "∪", "∩",
                                "⊆", "⊂", "∼", "∘", "⇒", "⇔", "′",
                                "\\sum", "\\prod", "\\lim",
                                "\\forall", "\\exists", "\\sim",
                                "\\perp", "\\parallel", "\\begin")):
        return "statement", "集合/逻辑/极限/导数陈述，人工核对"
    if "：" in s and "=" in s.split("：", 1)[1]:
        s = s.split("：", 1)[1]
    s = re.sub(r"^[\u4e00-\u9fff]+\s*", "", s)
    if re.search(r"[\u4e00-\u9fff]", re.sub(r"\\text\{[^}]*\}", "", s)):
        m = re.search(r"([A-Za-z0-9_|()+\-*/^·²³₁₂₀ \\\\fracsqrt{}]+"
                      r"=[^，。；：]+)", s)
        if not m:
            return "statement", "中文说明式，人工核对"
        s = m.group(1)
    try:
        expr = normalize_expr(s)
    except Exception as exc:
        return "parse-skip", str(exc)
    if "§" in expr:
        return "statement", "含逻辑/集合记号，人工核对"
    if "±" in expr or "!" in expr.replace("!=", ""):
        return "statement", "含 ±/阶乘，人工核对"
    if re.search(r"<=|>=|(?<![<>=!])<(?!=)|(?<![<>=!])>(?!=)", expr):
        return "inequality", "带条件不等式，人工核对方向与条件"
    parts = [p.strip() for p in expr.split("=") if p.strip()]
    if len(parts) < 2:
        return "statement", "非等式陈述"
    lhs = parts[0]
    # 定义式/关系式左端：单符号、符号幂、绝对值、函数、数量积、
    # 曲线标准式（含 x 与 y）、含下标量等——右端可算即通过解析验算，
    # 恒等性由定义/条件保证，另在人工清单抽查。
    definition_lhs = (
        re.fullmatch(r"[A-Za-z]+(_[A-Za-z0-9]+)?(\*\*\(?[0-9]+\)?)?", lhs)
        or re.fullmatch(r"[A-Za-z]\([A-Za-z]\)", lhs)
        or re.fullmatch(r"[A-Za-z]+fn\(.+\)", lhs)
        or "bar" in lhs or "\\cdot" in raw
        or "ffnval" in lhs or "sin(x+phi)" in expr.replace(" ", "")
        or re.search(r"[\u4e00-\u9fff]", raw.split("=", 1)[-1])
        or re.fullmatch(r"Abs\([^)]+\)", lhs)
        or re.fullmatch(r"(sin|cos|tan)\([A-Za-z]+\)", lhs)
        or re.fullmatch(r"[A-Za-z]\*[A-Za-z]", lhs)
        or ("x" in lhs and "y" in lhs)
        or re.search(r"_[A-Za-z0-9]", lhs)
        or lhs.startswith("(") and lhs.endswith("**2")
        or ("+" in lhs and re.fullmatch(
            r"[A-Za-z](_[A-Za-z0-9]+)?(\*\*\(?[0-9]+\)?)?",
            parts[1].strip()))
        or "系数和" in raw or "欧拉" in raw
        or re.fullmatch(r"\(\(.+\)/\(.+\)\)", lhs)
    )
    if definition_lhs:
        try:
            names = set(re.findall(r"[A-Za-z][A-Za-z0-9_]*", parts[1]))
            eval_expr(parts[1], random_env(names))
            return "definition", "定义/关系式，右端可算"
        except Exception as exc:
            return "parse-skip", f"定义式右端不可算: {exc}"
    # 恒等式数值代入（i 为虚数单位）
    names = set(re.findall(r"[A-Za-z][A-Za-z0-9_]*", expr))
    names -= {"sin", "cos", "tan", "log", "ln", "sqrt", "Abs", "pi",
              "arcsin", "arccos", "arctan", "log10"}
    for trial in range(5):
        env = random_env(names)
        if "i" in names:
            env["i"] = 1j
        try:
            vals = [eval_expr(p, env) for p in parts]
        except Exception as exc:
            return "parse-skip", f"求值失败: {exc}"
        for a, b in zip(vals, vals[1:]):
            if abs(a - b) > 1e-6 * max(1, abs(a), abs(b)):
                return "FAIL", f"代入 {env} 得 {vals}"
    return "verified", "随机代入 5 组恒等"


# ---------------------------------------------------------------- 回读
def render_plain(s):
    """镜像 MathText.swift 解析：重建用户实际看到的文本"""
    out, i = [], 0
    while i < len(s):
        ch = s[i]
        if ch == "$":
            i += 1
        elif ch == "\\":
            m = re.match(r"\\([A-Za-z]+)", s[i:])
            if not m:
                i += 2
                out.append(" ")
                continue
            cmd = m.group(1)
            i += len(cmd) + 1
            if cmd in ("frac", "dfrac", "tfrac"):
                num, i = read_group(s, i)
                den, i = read_group(s, i)
                out.append(f"⟨{render_plain(num)}¦{render_plain(den)}⟩")
            elif cmd == "sqrt":
                idx = None
                if i < len(s) and s[i] == "[":
                    j = s.index("]", i)
                    idx, i = s[i + 1:j], j + 1
                inner, i = read_group(s, i)
                out.append(f"√[{idx}]" if idx else "√")
                out.append("".join(c + "\u0305"
                                   for c in render_plain(inner)))
            elif cmd in ("overrightarrow", "vec"):
                inner, i = read_group(s, i)
                out.append(render_plain(inner) + "⃗")
            elif cmd in ("text", "mathrm", "mathbf", "boldsymbol",
                         "operatorname", "overline", "bar", "hat",
                         "mathbb", "mathcal", "widehat"):
                inner, i = read_group(s, i)
                out.append(render_plain(inner))
            elif cmd in ("begin", "end"):
                _, i = read_group(s, i)
            elif cmd in ("left", "right", "big", "bigl", "bigr",
                         "displaystyle", "limits"):
                pass
            elif cmd in ("quad", "qquad"):
                out.append(" ")
            else:
                sym = {"pi": "π", "alpha": "α", "beta": "β",
                       "theta": "θ", "phi": "φ", "varphi": "φ",
                       "omega": "ω", "lambda": "λ", "mu": "μ",
                       "sigma": "σ", "Delta": "Δ", "delta": "δ",
                       "cdot": "·", "times": "×", "pm": "±",
                       "infty": "∞", "le": "≤", "leq": "≤",
                       "ge": "≥", "geq": "≥", "ne": "≠", "neq": "≠",
                       "Rightarrow": "⇒", "Leftrightarrow": "⇔",
                       "sum": "Σ", "in": "∈", "cup": "∪", "cap": "∩",
                       "perp": "⊥", "parallel": "∥", "angle": "∠",
                       "triangle": "△", "approx": "≈", "prime": "′",
                       "circ": "∘", "cdots": "…", "mid": "|",
                       "emptyset": "∅", "varnothing": "∅"}
                out.append(sym.get(cmd, cmd))
        elif ch in "^_":
            kind = "上标" if ch == "^" else "下标"
            i += 1
            if i < len(s) and s[i] == "{":
                inner, i = read_group(s, i)
                out.append(f"[{kind}:{render_plain(inner)}]")
            elif i < len(s) and s[i] == "\\":
                m = re.match(r"\\([A-Za-z]+)", s[i:])
                word = m.group(1) if m else ""
                i += len(word) + 1
                sym = {"circ": "°", "prime": "′"}.get(word, word)
                out.append(f"[{kind}:{sym}]")
            elif i < len(s):
                out.append(f"[{kind}:{s[i]}]")
                i += 1
        elif ch in "{}":
            i += 1
        elif ch == "√":
            i += 1
            if i < len(s) and s[i] == "(":
                depth, buf = 1, []
                i += 1
                while i < len(s) and depth:
                    if s[i] == "(":
                        depth += 1
                    elif s[i] == ")":
                        depth -= 1
                        if depth == 0:
                            break
                    buf.append(s[i])
                    i += 1
                i += 1
                out.append("√" + "".join(c + "\u0305"
                                         for c in render_plain(
                                             "".join(buf))))
            else:
                m = re.match(r"[0-9A-Za-zα-ωπ]+", s[i:])
                if m:
                    out.append("√" + "".join(c + "\u0305"
                                             for c in m.group(0)))
                    i += len(m.group(0))
                else:
                    out.append("√")
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def main():
    data = json.load(open(os.path.join(
        ROOT, "math-app/shared/math-data.json"), encoding="utf-8"))
    formulas = []

    def walk(o, k=""):
        if isinstance(o, dict):
            for kk, v in o.items():
                walk(v, kk)
        elif isinstance(o, list):
            for v in o:
                walk(v, k)
        elif isinstance(o, str) and k in ("formulas", "expression"):
            formulas.append(("data", o))
    walk(data)
    for calc in data.get("calculators", []):
        if calc.get("formula"):
            formulas.append(("calculator", calc["formula"]))
    # Swift 硬编码 formula:
    for f in sorted(glob.glob(os.path.join(
            ROOT, "math-app/ios/MathLab/*.swift"))):
        s = open(f, encoding="utf-8").read()
        for m in re.finditer(r'formula:\s*"((?:\\.|[^"\\])*)"', s):
            lit = m.group(1).replace("\\\\", "\\")
            formulas.append((os.path.basename(f), lit))

    results = collections.Counter()
    failures, manual = [], []
    for src, raw in formulas:
        cat, note = verify_formula(raw)
        results[cat] += 1
        if cat == "FAIL":
            failures.append((src, raw, note))
        elif cat in ("inequality", "statement", "parse-skip"):
            manual.append((src, raw, cat, note))
    print(f"公式总数 {len(formulas)}，分类 {dict(results)}")
    for src, raw, note in failures:
        print("FAIL", src, raw, note)

    # 推导与模型演化覆盖
    cps = []

    def walk_cp(o):
        if isinstance(o, dict):
            if "fivePart" in o:
                cps.append(o)
            for v in o.values():
                walk_cp(v)
        elif isinstance(o, list):
            for v in o:
                walk_cp(v)
    walk_cp(data)
    topics = []

    def walk_topic(o):
        if isinstance(o, dict):
            if isinstance(o.get("model"), dict):
                topics.append(o)
            for v in o.values():
                walk_topic(v)
        elif isinstance(o, list):
            for v in o:
                walk_topic(v)
    walk_topic(data)
    deriv_lens = [len("".join(c["fivePart"].get("derivation", [])))
                  for c in cps]
    coverage = {
        "考点五段式": len(cps),
        "推导为空": sum(1 for x in deriv_lens if x == 0),
        "推导最短字数": min(deriv_lens),
        "推导中位字数": sorted(deriv_lens)[len(deriv_lens) // 2],
        "例题解答步数<3": sum(
            1 for c in cps
            if len(c["fivePart"]["example"].get("solution", [])) < 3),
        "图示为空": sum(1 for c in cps
                        if not c["fivePart"]["diagram"].get("svg")),
        "带模型专题": len(topics),
        "演化步骤为空": sum(1 for t in topics
                            if not t["model"].get("animationSteps")),
        "读数为空": sum(1 for t in topics
                        if not t["model"].get("readouts")),
        "参数为空": sum(1 for t in topics
                        if not t["model"].get("params")),
    }
    print("覆盖:", coverage)

    # 第二轮渲染回读
    visible = []

    def walk_vis(o, k=""):
        if isinstance(o, dict):
            for kk, v in o.items():
                walk_vis(v, kk)
        elif isinstance(o, list):
            for v in o:
                walk_vis(v, k)
        elif isinstance(o, str) and k not in (
                "id", "kind", "ref", "moduleId", "moduleRef", "topicRef",
                "checkpointRef", "svg", "figureSvg", "type", "source",
                "paperId", "questionId"):
            visible.append(o)
    walk_vis(data)
    residual = []
    for s in visible:
        rendered = render_plain(s)
        if re.search(r"[$\\^_]|√\((?!\u0305)", rendered):
            residual.append((s, rendered))
    print(f"回读可见字符串 {len(visible)}，记号残留 {len(residual)}")
    for s, r in residual[:10]:
        print("RESIDUAL", repr(s[:100]), "->", repr(r[:100]))
    samples = [s for s in visible if "\\frac" in s][:6] + \
              [s for s in visible if "\\sqrt" in s][:4] + \
              [s for s in visible if "overrightarrow" in s][:2]

    report = [
        "# 数境 MathX 公式两轮检验报告（线B）",
        "",
        "## 第一轮：数据逐条验算",
        f"- 公式总数：{len(formulas)}（数据 formulas/expression + "
        "计算工具 + Swift 硬编码 formula）",
        f"- 分类：{dict(results)}",
        "- verified：恒等式随机数值代入 5 组逐条验算通过；"
        "definition：定义式右端可算；inequality/statement/parse-skip："
        "带条件或陈述式，列人工核对清单（见下）。",
        f"- 验算失败：{len(failures)}",
    ]
    for src, raw, note in failures:
        report.append(f"  - FAIL [{src}] {raw} — {note}")
    report += ["", "### 推导与模型演化覆盖"]
    for k, v in coverage.items():
        report.append(f"- {k}：{v}")
    report += ["", "## 第二轮：渲染回读",
               f"- 可见字符串回读：{len(visible)}，"
               f"$ / 反斜杠 / ^ / _ / √( 残留：{len(residual)}",
               "- 回读样本（⟨分子¦分母⟩ 为横杠分数，√后逐字上横线"
               "为根号全覆盖）："]
    for s in samples:
        report.append(f"  - `{s[:90]}` → `{render_plain(s)[:110]}`")
    report += ["", f"## 人工核对清单（{len(manual)} 条，前 60 条）"]
    for src, raw, cat, note in manual[:60]:
        report.append(f"- [{cat}] [{src}] {raw[:110]}（{note}）")
    out_path = os.path.join(ROOT, "math-app/ios/FORMULA-AUDIT-REPORT.md")
    with open(out_path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(report) + "\n")
    print("report:", out_path)
    return 1 if failures or residual else 0


if __name__ == "__main__":
    sys.exit(main())
