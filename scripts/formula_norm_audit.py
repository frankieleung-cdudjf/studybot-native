#!/usr/bin/env python3
"""StudyBot 公式规范化闸门（2026-12-13 数据线）。

背景：Victoria 截图——½ 类 Unicode 分数、log_(1/2) 类下标括号、
x^(1/2)/10^-5/v_max 类指数错位在双端渲染器里不能真排版：
  - ½ 是单个字形，RichMathText/LatexText 只能原样显示，不能上下结构；
  - 解析器 scriptArg 只吃单个字符，log_(1/2) 的下标只吃到 "("，
    x^(1/2) 的上标只吃到 "("，10^-5 只吃到 "-"，v_max 只吃到 "m"，
    其余部分落回基线（指数/下标错位）；
  - 斜杠分数 1/2、(a+b)/(c+d)、√3/2 虽有渲染层自动转上下结构兜底，
    数据层仍应写成渲染器可真排版的 LaTeX（与 PhotoSolve prompt 契约一致：
    $...$ 包裹、分数 \\frac{分子}{分母}、单位 m/s 等保留斜杠）。

渲染器约定（ios MathFormula.swift / android Latex.kt 实查）：
  - 散文混排字段（题干/选项/解析/五段式/模块公式）：$\\frac{1}{2}$；
    $...$ 内与纯 LaTeX 字段（formulas.json latex、demo formula 走
    MathFormulaView）写裸 \\frac{1}{2}，不加 $（$ 会成字面字符）；
  - 纯文本字段（考点名/标签/图注/answerNote/demo 描述与读数/SVG 文本）
    走 Text/画布/SVG，无公式解析：写渲染器 plain 兜底同款上标⁄下标式
    ¹⁄₂（半衰期 T½ 写 T₁⁄₂），绝不塞 $...$ 免得露 LaTeX 源码；
  - expr 等表达式字段是 BenchExpr 求值代码，id/url 等标识字段不动。

用法：
  python3 scripts/formula_norm_audit.py audit   # 全库扫描计数（只读）
  python3 scripts/formula_norm_audit.py check   # 闸门：硬项 >0 退出码 1
  python3 scripts/formula_norm_audit.py fix     # 规范化 shared-data 并同步三镜像
  python3 scripts/formula_norm_audit.py selftest# 变换用例回归

硬项（check 拦截，fix 确定性修复）：
  - Unicode 分数字形 ½⅓⅔¼¾⅕…⅞（全部 shared-data JSON，含纯文本/SVG 字段）
  - 富文本/纯 LaTeX 字段的 log_(a/b)、^(…)、_(…) 脚本括号错位
  - 富文本/纯 LaTeX 字段的多字符上下标裸写（10^-5、2^10、x^0.5、
    a_2024、v_max/v_min/U_MN 等白名单词下标）
  - 富文本字段的无歧义斜杠分数：简单数值分数 1/2、(A)/(B)、√3/2
  - 富文本/纯 LaTeX 字段的复合根号 √(…)/√[…]/√（…）/√$\\frac{…}{…}$：
    改规范根式 $\\sqrt{…}$（$ 内/纯 LaTeX 字段裸 \\sqrt{…}），横线覆盖
    全部被开方数；³√/⁴√/ⁿ√ 改 \\sqrt[3]{…} 等。简单式 √3/√x 渲染层
    已转真根号节点，保留。answer/纯文本/SVG 字段的 √(…) 保留（见下）
软保留（audit 计数明示，不拦截）：
  - 单位斜杠 m/s、km/h、mol/L、N/m 等（渲染器 unitPairs 同表保留）
  - 英语题斜杠（and/or、日期、阅读材料分数）不误伤；英语仅修 ½ 类字形
  - 小数/长数除法 0.10/0.40、220/1694 与字母除法 U/I、x/y：
    渲染层 convertingSlashFractions 已自动转上下结构，数据层保留原式
    避免把计算过程除法与比值定义式批量改写成嵌套分数
  - answer 字段斜杠分数与复合根号保留：填空自动判分按原文比对（1/2），
    改成 $\\frac{1}{2}$/$\\sqrt{…}$ 会使判分规范化串变化；显示层
    RichMathText 本就自动转上下结构/真根号。answer 中 ½ 类字形仍规范化
  - 纯文本/SVG 字段复合根号 √(…) 保留：无公式解析，塞 $\\sqrt{…}$ 会
    露 LaTeX 源码；√(…) 括号标明被开方范围，属可读纯文本惯例
  - 日期链 2026/12/13、第11/12题、11/12题等非分数斜杠保留
  - 18 道三电荷题内容不动：含三电荷/三点电荷表述的题与考点 22 讲义整段跳过
"""
import collections
import glob
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, "shared-data")
IOS = os.path.join(ROOT, "ios/StudyBot/Resources")
ANDROID = os.path.join(ROOT, "android/app/src/main/assets")

VULGAR = {
    "½": (1, 2), "⅓": (1, 3), "⅔": (2, 3), "¼": (1, 4), "¾": (3, 4),
    "⅕": (1, 5), "⅖": (2, 5), "⅗": (3, 5), "⅘": (4, 5), "⅙": (1, 6),
    "⅚": (5, 6), "⅛": (1, 8), "⅜": (3, 8), "⅝": (5, 8), "⅞": (7, 8),
    "⅐": (1, 7), "⅑": (1, 9), "⅒": (1, 10), "↉": (0, 3),
}
VULGAR_RE = re.compile("[" + "".join(VULGAR) + "]")
SUP = str.maketrans("0123456789+-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻")
SUB = str.maketrans("0123456789+-", "₀₁₂₃₄₅₆₇₈₉₊₋")
SUB_WORD_PLAIN = {"max": "ₘₐₓ", "min": "ₘᵢₙ"}

SKIP_FIELDS = {"id", "url", "sourceUrl", "expr", "k", "href", "path",
               "file", "key", "scene", "shape", "engine", "kind", "type",
               "subject", "grade", "chapterGroup", "tabId", "color"}
RICH_LESSON = {"conclusion", "steps", "tip", "q", "sol", "comment",
               "pitfall", "eq", "stepsTitle", "figureCaption"}
# stepsTitle 是纯文本标题，实际按 plain 处理（见 classify）
RICH_LESSON.discard("stepsTitle")
RICH_QUESTION = {"stem", "options", "analysis"}
THREE_CHARGE = ("三电荷", "三个点电荷", "三点电荷", "三点电荷平衡")


def classify(rel, field, value):
    """字段渲染类别：rich / rich_noslash / pure / plain / svg / skip。"""
    if isinstance(value, str) and "<svg" in value[:256]:
        return "svg"
    if field in SKIP_FIELDS:
        return "skip"
    if rel == "demo-packs/benchmark-3d-spec.json":
        return "skip"  # 标杆规格代码式公式串，不进安装包，不动
    if rel.startswith("demo-packs/"):
        return "pure" if field == "formula" else "plain"
    if rel == "formulas.json":
        if field == "latex":
            return "pure"
        return "rich" if field in ("cond", "note") else "plain"
    if rel == "review-catalog.json":
        return "rich" if field == "formulas" else "plain"
    if rel == "review-lessons.json":
        return "rich" if field in RICH_LESSON else "plain"
    if rel.startswith(("mock-papers/", "papers-structured/", "questions/")):
        if field in RICH_QUESTION:
            return "rich"
        if field == "answer":
            return "rich_noslash"
        return "plain"
    return "plain"


def _frac(n, d):
    return "\\frac{%s}{%s}" % (n, d)


def _inner_latex(inner, stats, key):
    """脚本括号/分数分子分母内部：½ 与简单 a/b 转 \\frac，√a 转 \\sqrt。"""
    def vulg(m):
        stats[key + "_vulgar"] += 1
        n, d = VULGAR[m.group()]
        return _frac(n, d)
    inner = VULGAR_RE.sub(vulg, inner)
    inner = re.sub(r"√(\d+|[A-Za-zα-ωπ])", r"\\sqrt{\1}", inner)
    # 简单 token/token（t/T、1/2、-1/2 的后段、a^m/b^n 不动指数部分）
    def slash(m):
        stats[key + "_slash"] += 1
        return _frac(m.group(1), m.group(2))
    inner = re.sub(r"(?<![\w/])([0-9]+|[A-Za-zα-ωπ]+)/([0-9]+|[A-Za-zα-ωπ]+)(?![\w/])",
                   slash, inner)
    return inner


def _rich_segment(seg, inside_dollar, stats, do_slash):
    """富文本一段（$ 内或 $ 外）。$ 外分数加 $...$ 包裹，$ 内裸 \\frac。"""
    wrap = (lambda s: s) if inside_dollar else (lambda s: "$" + s + "$")

    def wrap_at(s, m):
        # 已在 \frac{…} 花括号或 e^[…] 方括号内时不加 $（$ 塞进括号
        # 会断公式）；裸 \frac 由渲染器 segHasLatex 解析
        if inside_dollar:
            return s
        before = seg[:m.start()]
        depth = (before.count("{") - before.count("}")
                 + before.count("[") - before.count("]"))
        return s if depth > 0 else "$" + s + "$"

    # log_(1/2) / log_½ / log_10：下标整体进 {}，底数分数真排版
    def log_paren(m):
        stats["log_sub_paren"] += 1
        return wrap("\\%s_{%s}" % (m.group(1),
                                    _inner_latex(m.group(2), stats, "log")))
    seg = re.sub(r"\b(log|ln|lg)_\(([^()]{1,30})\)", log_paren, seg)

    def log_vulgar(m):
        stats["log_sub_vulgar"] += 1
        n, d = VULGAR[m.group(2)]
        return wrap("\\%s_{%s}" % (m.group(1), _frac(n, d)))
    seg = re.sub(r"\b(log|ln|lg)_([" + "".join(VULGAR) + "])", log_vulgar, seg)

    def log_multi(m):
        stats["log_sub_multi"] += 1
        return wrap("\\%s_{%s}" % (m.group(1), m.group(2)))
    seg = re.sub(r"\b(log|lg)_(\d{2,})(?!\d)", log_multi, seg)

    # 半衰期 T½：下标分数，不是 T 乘 ½
    def t_half(m):
        stats["t_half"] += 1
        return wrap("T_{%s}" % _frac(1, 2))
    seg = re.sub(r"(?<![A-Za-z])T½", t_half, seg)

    # ^(…) / _(…) 脚本括号：解析器只吃 "("，必须改 ^{…} / _{…}
    def caret_paren(m):
        if re.search(r"[一-鿿]", m.group(1)):
            return m.group()
        stats["caret_paren"] += 1
        return "^{%s}" % _inner_latex(m.group(1).replace("−", "-"), stats, "caret")
    seg = re.sub(r"\^\(([^()]{1,40})\)", caret_paren, seg)

    def sub_paren(m):
        if re.search(r"[一-鿿，。；：、]", m.group(1)):
            return m.group()
        stats["sub_paren"] += 1
        return "_{%s}" % _inner_latex(m.group(1).replace("−", "-"), stats, "sub")
    seg = re.sub(r"(?<!_)_\(([^()]{1,30})\)", sub_paren, seg)

    if do_slash:
        # (A)/(B)：分子分母无嵌套括号/等号/逗号/斜杠时整体转分数
        def paren_paren(m):
            a, b = m.group(1), m.group(2)
            if any(c in a + b for c in "/=<>≤≥,，;；$\\"):
                return m.group()
            if not re.search(r"[0-9A-Za-zα-ωΑ-Ωπ]", a + b):
                return m.group()
            stats["slash_paren_paren"] += 1
            return wrap_at(_frac(_inner_latex(a, stats, "paren"),
                                 _inner_latex(b, stats, "paren")), m)
        seg = re.sub(r"\(([^()]{1,40})\)/\(([^()]{1,40})\)", paren_paren, seg)

        # √3/2、√x/2：根号整体作分子（裸写会被读成 √(3/2) 或 √3 再除 2 的歧义）
        def sqrt_slash(m):
            stats["slash_sqrt"] += 1
            return wrap_at(_frac("\\sqrt{%s}" % m.group(1), m.group(2)), m)
        seg = re.sub(r"√(\d{1,3}|[A-Za-zα-ωπ])/(\d{1,3})(?![0-9/π])",
                     sqrt_slash, seg)

        # 简单数值分数 1/2、3/4 处、1/2mv²（系数）：排除日期链/题号/
        # 年月日/指数位（x^2/2 是 (x²)/2 不是 x^(2/2)）/分母带幂（1/2²、1/2^n）
        def num_slash(m):
            stats["slash_num_simple"] += 1
            return wrap_at(_frac(m.group(1), m.group(2)), m)
        seg = re.sub(
            r"(?<![0-9A-Za-z√/._^第])(\d{1,2})/(\d{1,2})"
            r"(?![0-9/²³⁴^π题月日年班组卷节章课]|\.\d)",
            num_slash, seg)

    # 剩余 Unicode 分数字形
    def vulg(m):
        stats["vulgar_rich"] += 1
        n, d = VULGAR[m.group()]
        return wrap(_frac(n, d))
    seg = VULGAR_RE.sub(vulg, seg)

    # 多字符上下标裸写：10^-5、2^10、x^0.5、a_2024、v_max、U_MN
    def caret_multi(m):
        stats["caret_multi"] += 1
        return "^{%s}" % m.group(1).replace("−", "-")
    # 不含 \d{2,}：\cos^240 是 cos²40°、3d^84s² 是 3d⁸4s²，
    # 多位指数渲染器 scriptArg 已整段吃，数据层改 ^{240} 反而错位
    seg = re.sub(r"\^([−-]\d+(?:\.\d+)?|\d+\.\d+|[−-][A-Za-zα-ωπ])"
                 r"(?![\d.])", caret_multi, seg)

    def sub_multi(m):
        if re.search(r"\\[A-Za-z]+$", seg[:m.start() + 1]):
            return m.group()  # \complement_UA：下标只有 U，A 是基线字母
        stats["sub_multi"] += 1
        return "%s_{%s}" % (m.group(1), m.group(2))
    seg = re.sub(r"([A-Za-z])_(\d{2,})(?!\d)", sub_multi, seg)
    # 双大写下标只认电势差类 AB/BC/AC/BA/CB/CA：[A-Z]{2} 通吃会把
    # p_AV_A（p_A·V_A）、N_AV_0、K_HB、m_AS_2 误并成一个下标
    seg = re.sub(r"([A-Za-z])_(max|min|kmax|sp|out|ab|bc|cd|"
                 r"AB|BC|AC|BA|CB|CA|PQ)(?![A-Za-z])", sub_multi, seg)
    return seg


_SQRT_OPEN = {"(": ")", "[": "]", "（": "）"}
_SQRT_CLOSE = {")", "]", "）"}
_SQRT_INDEX = {"³": "3", "⁴": "4", "ⁿ": "n"}


def _sqrt_balanced_end(s, i):
    """s[i] 为 √( 的开括号，返回配对闭括号下标；) 与 ）互认（混排实测
    1 处 √(2U₂²−U₁²）），[ 只认 ]。找不到返回 -1。"""
    stack = [_SQRT_OPEN[s[i]]]
    j = i + 1
    while j < len(s):
        c = s[j]
        if c in _SQRT_OPEN:
            stack.append(_SQRT_OPEN[c])
        elif c in _SQRT_CLOSE:
            top = stack[-1]
            if c == top or (top in (")", "）") and c in (")", "）")):
                stack.pop()
                if not stack:
                    return j
        j += 1
    return -1


def _convert_compound_sqrt(s, stats, pure=False):
    """复合根号 √(…)/√[…]/√（…）/√$\\frac{…}{…}$ -> 规范根式。

    $ 外加 $...$ 包裹，$ 内/纯 LaTeX 字段/\\frac{…} 花括号内写裸
    \\sqrt{…}（塞 $ 会断公式）；³√/⁴√/ⁿ√ 改 \\sqrt[3]{…} 等（指数
    前置字形须紧贴 √ 且其前非字母数字，Q²√ 的 ² 是 Q 的指数不误认）。
    内层 $ 去掉（√(1−$\\frac{1}{2}$) -> $\\sqrt{1−\\frac{1}{2}}$），
    内层复合根号递归。勾选标记 √（原答案册作×，见解析）含中文句读，
    不是根号，不动。简单式 √3/√x 不在此列（渲染层已转真根号）。
    """
    out = []
    i = 0
    while i < len(s):
        if s[i] != "√":
            out.append(s[i])
            i += 1
            continue
        j = i + 1
        while j < len(s) and s[j] == " ":
            j += 1
        inner = None
        end = -1
        if j < len(s) and s[j] in _SQRT_OPEN:
            end = _sqrt_balanced_end(s, j)
            if end > j + 1:
                inner = s[j + 1:end]
        elif j < len(s) and s[j] == "$":
            k = s.find("$", j + 1)
            if k > j + 1 and "\\" in s[j + 1:k]:
                inner = s[j + 1:k]
                end = k
        if inner is None or re.search(r"[，。；：、\n]", inner):
            out.append(s[i])
            i += 1
            continue
        # 三次根等指数前置字形：从已输出尾部摘下（³√ -> \sqrt[3]）
        index = ""
        if out and out[-1] in _SQRT_INDEX:
            before = "".join(out[:-1])
            if not before or not (before[-1].isalnum() or before[-1] == "_"):
                index = _SQRT_INDEX[out.pop()]
                stats["sqrt_nth_index"] += 1
        inner = _convert_compound_sqrt(inner.replace("$", ""), stats,
                                       pure=True)
        latex = ("\\sqrt[%s]{%s}" % (index, inner) if index
                 else "\\sqrt{%s}" % inner)
        stats["sqrt_compound"] += 1
        if pure:
            out.append(latex)
            i = end + 1
        else:
            prefix = s[:i]
            inside_dollar = prefix.count("$") % 2 == 1
            depth = (prefix.count("{") - prefix.count("}")
                     + prefix.count("[") - prefix.count("]"))
            # 花括号/方括号内（\frac{√(…)}）裸写，$ 塞进去会断公式
            if inside_dollar or depth > 0:
                out.append(latex)
                i = end + 1
            elif out and out[-1].endswith("$"):
                # 与前一公式相邻（$\frac{3}{2}$√(…)）：合并为一个公式，
                # 不留 $$ 空段
                out[-1] = out[-1][:-1]
                out.append(latex + "$")
                i = end + 1
            elif end + 1 < len(s) and s[end + 1] == "$":
                # 与后一公式相邻（√(…)$\frac{1}{2}$）：合并，吞掉其开 $
                out.append("$" + latex)
                i = end + 2
            else:
                out.append("$" + latex + "$")
                i = end + 1
    return "".join(out)


def fix_rich(s, stats, do_slash=True, do_sqrt=True):
    if do_sqrt:
        s = _convert_compound_sqrt(s, stats)
    parts = s.split("$")
    # $ 个数奇数（英文金额等）时最后一段按 $ 外处理，避免整段误判
    for i, seg in enumerate(parts):
        inside = (i % 2 == 1) and i < len(parts) - 1
        parts[i] = _rich_segment(seg, inside, stats, do_slash)
    return "$".join(parts)


def fix_pure(s, stats):
    """纯 LaTeX 字段（MathFormulaView 直解）：裸 \\frac，不加 $。"""
    s = _convert_compound_sqrt(s, stats, pure=True)
    return _rich_segment(s, True, stats, do_slash=True)


def fix_plain(s, stats):
    """纯文本/SVG 字段：上标⁄下标式 ¹⁄₂，与渲染器 plain 兜底同款。"""
    def t_half(m):
        stats["t_half_plain"] += 1
        return "T₁⁄₂"
    s = re.sub(r"(?<![A-Za-z])T½", t_half, s)

    def log_paren(m):
        stats["log_sub_paren_plain"] += 1
        inner = m.group(2)
        mm = re.fullmatch(r"(\d+)/(\d+)", inner)
        if mm:
            inner = mm.group(1).translate(SUB) + "⁄" + mm.group(2).translate(SUB)
        return "%s%s" % (m.group(1), inner)
    s = re.sub(r"\b(log|ln|lg)_\(([^()]{1,30})\)", log_paren, s)
    s = re.sub(r"\b(log|lg)_(\d{2,})(?!\d)",
               lambda m: m.group(1) + m.group(2).translate(SUB), s)

    def vulg(m):
        stats["vulgar_plain"] += 1
        n, d = VULGAR[m.group()]
        return str(n).translate(SUP) + "⁄" + str(d).translate(SUB)
    s = VULGAR_RE.sub(vulg, s)

    def sub_word(m):
        stats["sub_word_plain"] += 1
        return m.group(1) + SUB_WORD_PLAIN[m.group(2)]
    s = re.sub(r"([A-Za-z])_(max|min)(?![A-Za-z])", sub_word, s)

    def caret_num(m):
        stats["caret_num_plain"] += 1
        return m.group(1).replace("−", "-").translate(SUP)
    s = re.sub(r"\^([−-]?\d{1,3})(?![\d.])", caret_num, s)
    return s


def fix_string(s, cls, subject, stats):
    if cls == "skip":
        # 标识/表达式字段不动；若混入 ½ 字形仍须清零（当前实测为 0）
        if VULGAR_RE.search(s):
            return fix_plain(s, stats)
        return s
    if cls in ("plain", "svg"):
        return fix_plain(s, stats)
    if cls == "pure":
        return fix_pure(s, stats)
    # rich / rich_noslash；英语不碰斜杠分数（and/or、日期、阅读材料）；
    # answer（rich_noslash）复合根号保留保判分，与斜杠分数同口径
    do_slash = cls == "rich" and subject not in ("英语", "english")
    return fix_rich(s, stats, do_slash=do_slash, do_sqrt=cls == "rich")


def _is_three_charge_obj(obj):
    if not isinstance(obj, dict):
        return False
    for k in ("stem", "q", "conclusion", "name"):
        v = obj.get(k)
        if isinstance(v, str) and any(t in v for t in THREE_CHARGE):
            return True
    return False


def transform(obj, rel, field, subject, stats):
    if isinstance(obj, dict):
        subj = obj.get("subject") if isinstance(obj.get("subject"), str) else subject
        if _is_three_charge_obj(obj):
            stats["three_charge_skipped_obj"] += 1
            return obj
        return {k: transform(v, rel, k, subj, stats) for k, v in obj.items()}
    if isinstance(obj, list):
        return [transform(v, rel, field, subject, stats) for v in obj]
    if isinstance(obj, str):
        return fix_string(obj, classify(rel, field, obj), subject, stats)
    return obj


def iter_files():
    for f in sorted(glob.glob(os.path.join(SHARED, "**/*.json"), recursive=True)):
        yield f, os.path.relpath(f, SHARED)


def load_with_format(raw):
    d = json.loads(raw)
    formats = [
        lambda x: json.dumps(x, ensure_ascii=False, indent=1),
        lambda x: json.dumps(x, ensure_ascii=False, indent=2),
        lambda x: json.dumps(x, ensure_ascii=False, separators=(", ", ": ")),
        lambda x: json.dumps(x, ensure_ascii=False, separators=(",", ":")),
    ]
    dump = next((fn for fn in formats if fn(d) == raw.rstrip("\n")), formats[0])
    return d, dump


def audit():
    """只读扫描：硬项计数（与 fix 同口径变换试算）+ 软保留计数。"""
    hard = collections.Counter()
    soft = collections.Counter()
    samples = collections.defaultdict(list)
    total_files = total_strings = 0

    def note(cat, where, ctx):
        if len(samples[cat]) < 5:
            samples[cat].append((where, ctx.replace("\n", " ")[:110]))

    for f, rel in iter_files():
        total_files += 1
        d = json.load(open(f, encoding="utf-8"))
        # 考点 22 讲义（三电荷所在模块）整段跳过，与 fix 同口径
        if rel == "review-lessons.json" and isinstance(d, dict):
            lessons = d.get("lessons", {})
            for k in [k for k in lessons if k.startswith("22-")]:
                soft["three_charge_lesson22_skipped"] += 1
                lessons = dict(lessons)
                lessons.pop(k)
            d = dict(d, lessons=lessons)

        def walk(o, field, subject=None):
            nonlocal total_strings
            if isinstance(o, dict):
                subj = o.get("subject") if isinstance(o.get("subject"), str) else subject
                if _is_three_charge_obj(o):
                    soft["three_charge_skipped_obj"] += 1
                    return
                for k, v in o.items():
                    walk(v, k, subj)
            elif isinstance(o, list):
                for v in o:
                    walk(v, field, subject)
            elif isinstance(o, str):
                total_strings += 1
                cls = classify(rel, field, o)
                stats = collections.Counter()
                new = fix_string(o, cls, subject, stats)
                for k, v in stats.items():
                    hard[k] += v
                    if v:
                        note(k, rel + ":" + field, o)
                if new != o:
                    hard["strings_changed"] += 1
                # 软保留：变换后仍在的斜杠分类
                soft["unit_slash_kept"] += len(re.findall(
                    r"\b(?:m/s|km/h|km/s|cm/s|mm/s|rad/s|r/min|mol/L|mol/kg|"
                    r"g/mol|kg/mol|J/mol|kJ/mol|N/m|N/kg|J/kg|g/L|mg/L|"
                    r"W/m|A/m|V/m|N/C|Pa/s)\b", new))
                if subject in ("英语", "english"):
                    soft["english_slash_kept"] += new.count("/")
                soft["slash_rich_after"] += new.count("/") if cls in ("rich", "rich_noslash", "pure") else 0
                # 软保留：answer/纯文本/SVG 复合根号 √(…)（保判分/防露源码）
                if cls in ("rich_noslash", "plain", "svg"):
                    soft["sqrt_compound_kept_" + cls] += len(
                        re.findall(r"√\s*[(\[（]", new))
        walk(d, "")
    return total_files, total_strings, hard, soft, samples


def fix():
    stats = collections.Counter()
    changed = []
    for f, rel in iter_files():
        raw = open(f, encoding="utf-8").read()
        d, dump = load_with_format(raw)
        if rel == "review-lessons.json" and isinstance(d, dict) \
                and isinstance(d.get("lessons"), dict):
            lessons = {}
            for k, v in d["lessons"].items():
                if k.startswith("22-"):
                    stats["three_charge_lesson22_skipped"] += 1
                    lessons[k] = v  # 三电荷所在模块讲义内容不动
                else:
                    lessons[k] = transform(v, rel, "", None, stats)
            d = dict(d, lessons=lessons)
        else:
            d = transform(d, rel, "", None, stats)
        out = dump(d) + ("\n" if raw.endswith("\n") else "")
        if out != raw:
            with open(f, "w", encoding="utf-8") as fh:
                fh.write(out)
            changed.append(rel)
    # 三镜像同步：只复制镜像中已存在的对应文件（shared 独有
    # figure-packs/benchmark 不进镜像）；ios 向量库在 Resources 根目录
    synced = 0
    for rel in changed:
        for mirror in (IOS, ANDROID):
            dst = os.path.join(mirror, rel)
            if rel == "questions/vector-bank.json" and mirror == IOS:
                dst = os.path.join(IOS, "vector-bank.json")
            if os.path.isfile(dst):
                shutil.copyfile(os.path.join(SHARED, rel), dst)
                synced += 1
    stats["files_changed"] = len(changed)
    stats["mirror_files_synced"] = synced
    return stats, changed


def selftest():
    cases = []

    def rich(s, do_slash=True):
        return fix_rich(s, collections.Counter(), do_slash=do_slash)

    cases.append((rich("qU=½mv²−½mv₀²"),
                  "qU=$\\frac{1}{2}$mv²−$\\frac{1}{2}$mv₀²", "½ 系数真排版"))
    cases.append((rich("y=log_(1/2)x"), "y=$\\log_{\\frac{1}{2}}$x",
                  "log_(½) 类下标分数"))
    cases.append((rich("y=x^(1/2)，a^(−1)，10^-5，2^10，x^0.5"),
                  "y=x^{\\frac{1}{2}}，a^{-1}，10^{-5}，2^10，x^{0.5}",
                  "指数括号/多字符错位"))
    cases.append((rich("S_(n-1)，v_max，U_AB，a_2024，log_10 N"),
                  "S_{n-1}，v_{max}，U_{AB}，a_{2024}，$\\log_{10}$ N",
                  "下标括号/词下标/多位下标"))
    cases.append((rich("v=(m₁v₁+m₂v₂)/(m₁+m₂)，cosθ=√3/2，p=1/2"),
                  "v=$\\frac{m₁v₁+m₂v₂}{m₁+m₂}$，cosθ=$\\frac{\\sqrt{3}}{2}$，"
                  "p=$\\frac{1}{2}$", "斜杠分数三类"))
    cases.append((rich("速度 5 m/s，加速度 2 m/s²，浓度 1 mol/L"),
                  "速度 5 m/s，加速度 2 m/s²，浓度 1 mol/L", "单位不误改"))
    cases.append((rich("2026/12/13 第11/12题，11/12题，x^2/2，1/2²"),
                  "2026/12/13 第11/12题，11/12题，x^2/2，1/2²",
                  "日期/题号/指数位不误改"))
    cases.append((fix_rich("and/or, on 1/2 of the days",
                            collections.Counter(), do_slash=False),
                  "and/or, on 1/2 of the days", "英语斜杠不误伤"))
    cases.append((fix_string("√3/3", "rich_noslash", "数学",
                              collections.Counter()),
                  "√3/3", "answer 斜杠保留保判分"))
    cases.append((rich("v=√(2gh)，T=2π√(L/g)，c=√[1−(v/c)²]"),
                  "v=$\\sqrt{2gh}$，T=2π$\\sqrt{L/g}$，"
                  "c=$\\sqrt{1−(v/c)²}$", "复合根号规范根式"))
    cases.append((rich("IB=√($\\frac{5}{8}$)I0，x=√(1−$\\frac{1}{2}$)"),
                  "IB=$\\sqrt{\\frac{5}{8}}$I0，"
                  "x=$\\sqrt{1−\\frac{1}{2}}$", "根号内层 $ 分数"))
    cases.append((rich("y=√$\\frac{m²+1}{m²+3}$，r=³√(GMT²/4π²)"),
                  "y=$\\sqrt{\\frac{m²+1}{m²+3}}$，"
                  "r=$\\sqrt[3]{GMT²/4π²}$", "√$分数$ 与三次根"))
    cases.append((rich("$\\frac{√(2gh)}{2}$ 与 √(a+√(b+c))"),
                  "$\\frac{\\sqrt{2gh}}{2}$ 与 $\\sqrt{a+\\sqrt{b+c}}$",
                  "花括号内裸写与嵌套根号"))
    cases.append((rich("判断√（原答案册作×，见解析），√3 与 √x 不动"),
                  "判断√（原答案册作×，见解析），√3 与 √x 不动",
                  "勾选标记与简单根号不误改"))
    cases.append((fix_string("v=√(2gh)", "rich_noslash", "物理",
                              collections.Counter()),
                  "v=√(2gh)", "answer 复合根号保留保判分"))
    cases.append((fix_pure("弦长=2√(r²−d²)", collections.Counter()),
                  "弦长=2\\sqrt{r²−d²}", "纯 LaTeX 字段裸 sqrt 无 $"))
    cases.append((rich("≤$\\frac{3}{2}$√(2μgd)，√(1+k²)√((x₁+x₂)²−4x₁x₂)"),
                  "≤$\\frac{3}{2}\\sqrt{2μgd}$，"
                  "$\\sqrt{1+k²}\\sqrt{(x₁+x₂)²−4x₁x₂}$",
                  "相邻公式合并无 $$"))
    cases.append((fix_plain("半衰期 T½，E=½mv²，v_max",
                             collections.Counter()),
                  "半衰期 T₁⁄₂，E=¹⁄₂mv²，vₘₐₓ", "纯文本上标⁄下标式"))
    cases.append((fix_pure("V=⅓πr²h", collections.Counter()),
                  "V=\\frac{1}{3}πr²h", "纯 LaTeX 字段裸 frac 无 $"))
    cases.append((rich("半衰期 T½，N=N₀(1/2)^(t/T)"),
                  "半衰期 $T_{\\frac{1}{2}}$，N=N₀($\\frac{1}{2}$)^{\\frac{t}{T}}",
                  "T½ 与半衰期公式"))
    cases.append((rich("填空____(填“偏大”)，S_(n-1)"),
                  "填空____(填“偏大”)，S_{n-1}", "填空下划线不误改"))
    ok = True
    for got, want, desc in cases:
        passed = got == want
        ok &= passed
        print(("PASS" if passed else "FAIL"), desc, "->", got)
        if not passed:
            print("   want:", want)
    # 三电荷题整段不动
    stats = collections.Counter()
    q = {"stem": "三电荷平衡时 ½mv² 与 log_(1/2)x", "analysis": "1/2"}
    assert transform(q, "mock-papers/x.json", "", "物理", stats) == q
    print("PASS 三电荷题内容不动")
    # expr 表达式字段不动
    assert fix_string("(p1*(V1/V2)^gamma)", "skip", "physics",
                      collections.Counter()) == "(p1*(V1/V2)^gamma)"
    print("PASS expr 字段不动")
    return 0 if ok else 1


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "audit"
    if cmd == "selftest":
        return selftest()
    if cmd == "fix":
        stats, changed = fix()
        print("规范化计数:", dict(stats))
        print("改动文件数:", len(changed))
        for c in changed[:20]:
            print(" ", c)
        if len(changed) > 20:
            print("  …共", len(changed), "个")
        return 0
    files, strings, hard, soft, samples = audit()
    print("扫描: shared-data %d 个 JSON / %d 个字符串" % (files, strings))
    print("硬项（闸门拦截）:", dict(hard) if hard else "无")
    for cat, ss in samples.items():
        for where, ctx in ss[:3]:
            print("  [%s] %s: %s" % (cat, where, ctx))
    print("软保留（明示）:", dict(soft))
    if cmd == "check":
        # strings_changed 是汇总行，不重复计入拦截总数
        total = sum(v for k, v in hard.items() if k != "strings_changed")
        if total:
            print("闸门拦截: 硬项 %d 处，先 fix 或逐条核实后再入库" % total)
            return 1
        print("闸门通过: ½ 类字形与公式错位硬项 0")
    return 0


if __name__ == "__main__":
    sys.exit(main())
