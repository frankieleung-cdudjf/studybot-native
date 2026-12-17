#!/usr/bin/env python3
"""数境 MathX 符号规范数据清洗（线B，2026-12-18）。

把 math-app/shared/*.json 用户可见文本清成教材规范：
$ 定界符清零、除法误转「、」还原横杠分数、A/C 组合数乱码还原、
^$\\frac 乱码还原、全角不等号/导数撇号/数学减号规范、
向量箭头、S_{表} 下标、√() 根式、SVG 图注斜线分数叠排与根号全覆盖。
只改文本记号，不改题意与数值；逐类计数打印留痕。
"""
import collections
import json
import re
import sys

COUNTS = collections.Counter()
SKIP_KEYS = {"id", "kind", "ref", "moduleId", "moduleRef", "topicRef",
             "checkpointRef", "type", "source", "icon", "paperId",
             "questionId", "checkpointTags", "aliases"}


def bump(name, n=1):
    COUNTS[name] += n


def sub_count(name, pat, repl, s, flags=0):
    s2, n = re.subn(pat, repl, s, flags=flags)
    if n:
        bump(name, n)
    return s2


# ---------------------------------------------------------------- SVG
def _w(text, fs):
    """估算 SVG 文本宽度（中文全宽，ASCII 约 0.55 倍字号）"""
    w = 0.0
    for ch in text:
        if "\u4e00" <= ch <= "\u9fff" or ch in "，。；：、（）":
            w += fs
        elif ch == " ":
            w += fs * 0.3
        elif ch in "πθφωαβγλμσΔ√∠△⊥∥∈∉≤≥≠≈∞·±−":
            w += fs * 0.62
        elif ch in "₁₂₃₄₅₆₇₈₉₀²³′":
            w += fs * 0.45
        else:
            w += fs * 0.55
    return w


def _frac_group(cx, y, fs, fill, num, den):
    """以 cx 为中心、y 为原基线，叠排横杠分数（横线只覆盖分子分母）"""
    ffs = fs * 0.8
    w = max(_w(num, ffs), _w(den, ffs)) + 4
    bar_y = y - fs * 0.34
    return (
        f'<g fill="{fill}">'
        f'<text x="{cx:.1f}" y="{bar_y - 2.5:.1f}" text-anchor="middle" '
        f'font-size="{ffs:.1f}">{num}</text>'
        f'<line x1="{cx - w / 2:.1f}" y1="{bar_y:.1f}" x2="{cx + w / 2:.1f}" '
        f'y2="{bar_y:.1f}" stroke="{fill}" stroke-width="1"/>'
        f'<text x="{cx:.1f}" y="{bar_y + ffs + 2:.1f}" text-anchor="middle" '
        f'font-size="{ffs:.1f}">{den}</text></g>'
    ), w


def _segments_svg(attrs, segments, max_y=None):
    """segments: str 或 ('frac', num, den) 或 ('sub', base, sub)"""
    mx = re.search(r'x="([\d.]+)"', attrs)
    my = re.search(r'y="([\d.]+)"', attrs)
    mfs = re.search(r'font-size="([\d.]+)"', attrs)
    mfill = re.search(r'fill="([^"]+)"', attrs)
    manchor = re.search(r'text-anchor="(\w+)"', attrs)
    if not (mx and my):
        return None
    x, y = float(mx.group(1)), float(my.group(1))
    fs = float(mfs.group(1)) if mfs else 11.0
    fill = mfill.group(1) if mfill else "#1a2333"
    anchor = manchor.group(1) if manchor else "start"
    # 叠排分数上下不出画布：分子顶 >=1，分母基线 <= 画布高-2
    if any(not isinstance(seg, str) and seg[0] == "frac"
           for seg in segments):
        ffs = fs * 0.8
        num_top = y - fs * 0.34 - 2.5 - ffs
        if num_top < 1:
            y += 1 - num_top
        den_base = y - fs * 0.34 + ffs + 2
        if max_y and den_base > max_y - 2:
            y -= den_base - (max_y - 2)
    widths = []
    for seg in segments:
        if isinstance(seg, str):
            widths.append(_w(seg, fs))
        elif seg[0] == "frac":
            widths.append(max(_w(seg[1], fs * 0.8), _w(seg[2], fs * 0.8)) + 6)
        else:  # sub
            widths.append(_w(seg[1], fs) + _w(seg[2], fs * 0.72))
    total = sum(widths)
    start = x - total / 2 if anchor == "middle" else (
        x - total if anchor == "end" else x)
    out, cx = [], start
    for seg, w in zip(segments, widths):
        if isinstance(seg, str):
            if seg:
                out.append(
                    f'<text x="{cx:.1f}" y="{y:.1f}" font-size="{fs}" '
                    f'fill="{fill}">{seg}</text>')
        elif seg[0] == "frac":
            g, _ = _frac_group(cx + w / 2, y, fs, fill, seg[1], seg[2])
            out.append(g)
        else:
            out.append(
                f'<text x="{cx:.1f}" y="{y:.1f}" font-size="{fs}" '
                f'fill="{fill}">{seg[1]}'
                f'<tspan dy="{fs * 0.28:.1f}" font-size="{fs * 0.72:.1f}">'
                f'{seg[2]}</tspan></text>')
        cx += w
    return "".join(out)


OL = "\u0305"  # combining overline


def _overline(s):
    return "".join(ch + OL for ch in s)


# SVG 图注：斜线分数 -> 叠排分段（逐条核对题意）
SVG_SEGMENTS = {
    "π/2": [("frac", "π", "2")],
    "3π/2": [("frac", "3π", "2")],
    "7π/6": [("frac", "7π", "6")],
    "−π/2": ["−", ("frac", "π", "2")],
    "y=1/x": ["y=", ("frac", "1", "x")],
    "f(x)=1/x": ["f(x)=", ("frac", "1", "x")],
    "f′(x)=1/(2√x)": ["f′(x)=", ("frac", "1", "2√" + _overline("x"))],
    "f′(x)=−1/x²": ["f′(x)=−", ("frac", "1", "x²")],
    "y=2sin(2x+π/6)": ["y=2sin(2x+", ("frac", "π", "6"), ")"],
    "y=2sin(x+π/6)": ["y=2sin(x+", ("frac", "π", "6"), ")"],
    "y=√2sin(2x+π/4)": ["y=√" + _overline("2") + "sin(2x+",
                          ("frac", "π", "4"), ")"],
    "y=3sin(2x+π/3)": ["y=3sin(2x+", ("frac", "π", "3"), ")"],
    "y=sin(2x+π/3)": ["y=sin(2x+", ("frac", "π", "3"), ")"],
    "双曲线：渐近线 y = ±(b/a)x；||PF₁| − |PF₂|| = 2a":
        ["双曲线：渐近线 y = ±", ("frac", "b", "a"),
         "x；||PF₁| − |PF₂|| = 2a"],
    "取等点 x=3√2−3>0，y=3−(3√2)/2>0":
        ["取等点 x=3√" + _overline("2") + "−3>0，y=3−",
         ("frac", "3√" + _overline("2"), "2"), ">0"],
    "M 为 BC 中点：AM = (AB + AC)/2":
        ["M 为 BC 中点：AM = ", ("frac", "AB + AC", "2")],
    "a/sinA = b/sinB = c/sinC = 2R":
        [("frac", "a", "sinA"), " = ", ("frac", "b", "sinB"), " = ",
         ("frac", "c", "sinC"), " = 2R"],
    "b + c = 4cos((B−C)/2) ≤ 4":
        ["b + c = 4cos(", ("frac", "B−C", "2"), ") ≤ 4"],
    "线面角：传统法作射影，向量法用 sinθ=|u·n|/(|u||n|)":
        ["线面角：传统法作射影，向量法用 sinθ=",
         ("frac", "|u·n|", "|u||n|")],
    "椭圆 x²/a²＋y²/b²＝1：|x|≤a，|y|≤b，e＝c/a∈(0,1)":
        ["椭圆 ", ("frac", "x²", "a²"), "+", ("frac", "y²", "b²"),
         "=1：|x|≤a，|y|≤b，e=", ("frac", "c", "a"), "∈(0,1)"],
    "超几何分布：不放回抽取，P(X=k)=C(M,k)C(N−M,n−k)/C(N,n)":
        ["P(X=k)=", ("frac", "C(M,k)C(N−M,n−k)", "C(N,n)")],
    "S原 = 2√2 · S直观":
        [("sub", "S", "原"), " = 2√" + _overline("2") + " · ",
         ("sub", "S", "直观")],
}

SVG_TEXT_REPLACE = {
    "看图像定解集：在 x 轴上方/下方对应的 x 范围":
        "看图像定解集：在 x 轴上方或下方对应的 x 范围",
    "树状图/列表法保证样本点列全": "树状图、列表法保证样本点列全",
    "数轴/数字区间按概率比例划分对应区域":
        "数轴、数字区间按概率比例划分对应区域",
    "东塔/西塔示意": "东塔、西塔示意",
    "展开: E D C / F A B": "展开图：E、D、C 与 F、A、B",
    "横轴销售额/万元 纵轴人数": "横轴销售额（万元） 纵轴人数",
    "广告费/万元": "广告费（万元）",
    "销售额/万元": "销售额（万元）",
    "旅游收入/亿元": "旅游收入（亿元）",
    "成绩/分": "成绩（分）",
    "频率/组距": "频率/组距",  # 纵轴量/单位，教材惯例保留
    "t/h": "t/h",              # 轴单位保留
    "抽签法 / 随机数法，红圈为入样个体": "抽签法、随机数法，红圈为入样个体",
    "直线与椭圆：联立消元，Δ 判相交/相切/相离":
        "直线与椭圆：联立消元，Δ 判相交、相切、相离",
    "定点问题：含参直线/曲线恒过定点": "定点问题：含参直线与曲线恒过定点",
}


def _svg_height(svg):
    m = re.search(r'viewBox="[\d.\s-]+\s([\d.]+)"', svg)
    return float(m.group(1)) if m else None


def _clamp_text_x(attrs, text, svg):
    """替换后变长的图注（如 成绩/分→成绩（分））左移防越界。"""
    vm = re.search(r'viewBox="[\d.]+ [\d.]+ ([\d.]+) [\d.]+"', svg)
    mx = re.search(r'x="([\d.]+)"', attrs)
    if not (vm and mx) or 'text-anchor="middle"' in attrs \
            or 'text-anchor="end"' in attrs:
        return attrs
    vw, x = float(vm.group(1)), float(mx.group(1))
    mfs = re.search(r'font-size="([\d.]+)"', attrs)
    if not mfs:
        mfs = re.search(r'<svg[^>]*font-size="([\d.]+)"', svg)
    fs = float(mfs.group(1)) if mfs else 11.0
    w = _w(text, fs)
    if x + w > vw - 2:
        attrs = attrs.replace(f'x="{mx.group(1)}"',
                              f'x="{max(2.0, vw - 2 - w):.1f}"', 1)
    return attrs


def fix_svg_text(svg):
    # 超几何图注叠排分数需额外高度：画布加高 14，图注下移，
    # 避免与横轴刻度标签相撞（集成线E图 + 线B叠排）。
    expand = 0.0
    if "超几何分布：不放回抽取" in svg:
        vm = re.search(r'viewBox="([\d.]+ [\d.]+ [\d.]+) ([\d.]+)"', svg)
        if vm:
            expand = 14.0
            svg = svg.replace(
                vm.group(0),
                f'viewBox="{vm.group(1)} {float(vm.group(2)) + expand:.0f}"',
                1)

    def repl(m):
        attrs, text = m.group(1), m.group(2)
        if text in SVG_SEGMENTS:
            if expand and text.startswith("超几何分布"):
                attrs = re.sub(
                    r'y="([\d.]+)"',
                    lambda mm: f'y="{float(mm.group(1)) + expand:.1f}"',
                    attrs, count=1)
            g = _segments_svg(attrs, SVG_SEGMENTS[text],
                              max_y=_svg_height(svg))
            if g:
                bump("svg-frac-stacked")
                return g
        if text in SVG_TEXT_REPLACE:
            bump("svg-text-rewrite")
            new_text = SVG_TEXT_REPLACE[text]
            attrs = _clamp_text_x(attrs, new_text, svg)
            return f"<text{attrs}>{new_text}</text>"
        # 根号全覆盖：√(...) / √ab / √2 -> √ + 被开方数逐字上横线
        if "√" in text:
            def root_repl(rm):
                inner = rm.group(1) or rm.group(2)
                bump("svg-root-overline")
                return "√" + _overline(inner)
            text2 = re.sub(r"√\(([^()]*(?:\([^()]*\)[^()]*)*)\)"
                           r"|√([0-9A-Za-z]+)", root_repl, text)
            if text2 != text:
                return f"<text{attrs}>{text2}</text>"
        return m.group(0)
    return re.sub(r"<text([^>]*)>([^<]*)</text>", repl, svg)


# ---------------------------------------------------------------- 文本
def fix_text(s, key):
    if key in SKIP_KEYS:
        return s
    orig = s

    # 逐条核对的整句修复（题意由解答反推确认）
    s = s.replace(
        "计算：8^{($\\frac{2}{3}$)}·√$\\frac{4}{2}$^{(-1)}。",
        "计算：8^{\\frac{2}{3}}·\\frac{\\sqrt{4}}{2^{-1}}。")
    s = s.replace("原式=4·$\\frac{2}{$\\frac{1}{2}$}$=4·2·2=16。",
                  "原式=4·\\frac{2}{\\frac{1}{2}}=4·2·2=16。")
    s = s.replace("把反函数写成 $\\frac{1}{3}$^x 或 ($\\frac{1}{3}$)^x",
                  "把反函数写成以 \\frac{1}{3} 为底的指数式")
    s = s.replace("浓度=糖、糖水", "浓度=\\frac{糖}{糖水}")
    s = s.replace("(Nᵢ、N)", "(\\frac{Nᵢ}{N})")
    s = s.replace("(nᵢ、N)", "(\\frac{nᵢ}{N})")
    s = s.replace("=13、(1+$\\frac{1}{13}$)¹⁴",
                  "=\\frac{13}{(1+\\frac{1}{13})^{14}}")
    s = s.replace("=14、($\\frac{15}{14}$)¹³=14、(1+$\\frac{1}{14}$)¹³",
                  "=\\frac{14}{(\\frac{15}{14})^{13}}"
                  "=\\frac{14}{(1+\\frac{1}{14})^{13}}")
    s = s.replace("P(X=k)=C$\\frac{m,k}{2}$ᵐ",
                  "P(X=k)=\\frac{C(m,k)}{2^{m}}")
    if s != orig:
        bump("manual-sentence")

    # A/C 组合数乱码：A$\frac{n,m}{m}$! -> \frac{A(n,m)}{m!}
    s = sub_count("ac-mangled",
                  r"([AC])\$\\d?frac\{([^,{}]+),([^{}]+)\}\{([^{}]+)\}\$!",
                  r"\\frac{\1(\2,\3)}{\4!}", s)
    # C$\frac{a,b}{C}$(c,d) -> \frac{C(a,b)}{C(c,d)}
    s = sub_count("ac-mangled",
                  r"C\$\\d?frac\{([^,{}]+),([^{}]+)\}\{C\}\$\(([^)]+)\)",
                  r"\\frac{C(\1,\2)}{C(\3)}", s)
    # C$\frac{a,b}{Y}$ -> \frac{C(a,b)}{Y}
    s = sub_count("ac-mangled",
                  r"C\$\\d?frac\{([^,{}]+),([^{}]+)\}\{([^{}]+)\}\$",
                  r"\\frac{C(\1,\2)}{\3}", s)

    # X^$\frac{a}{Y}$^b -> \frac{X^a}{Y^b}；X^$\frac{a}{Y}$ -> \frac{X^a}{Y}
    s = sub_count("caret-frac-mangled",
                  r"([A-Za-z0-9\)\|])\^\$\\d?frac\{([^{}]+)\}\{([^{}]+)\}\$\^([0-9A-Za-z])",
                  r"\\frac{\1^{\2}}{\3^{\4}}", s)
    s = sub_count("caret-frac-mangled",
                  r"([A-Za-z0-9\)\|])\^\$\\d?frac\{([^{}]+)\}\{([^{}]+)\}\$",
                  r"\\frac{\1^{\2}}{\3}", s)
    # $\frac{X}{Y}$^p -> (\frac{X}{Y})^p
    s = sub_count("frac-caret-paren",
                  r"\$(\\d?frac\{[^{}]*\}\{[^{}]*\})\$\^([0-9A-Za-z])",
                  r"(\1)^{\2}", s)
    # a^{($\frac{m}{n}$)} -> a^{\frac{m}{n}}；2^{(-1)} -> 2^{-1}
    s = sub_count("script-paren",
                  r"\^\{\(\$(\\d?frac\{[^{}]*\}\{[^{}]*\})\$\)\}",
                  r"^{\1}", s)
    s = sub_count("script-paren", r"\^\{\((-?[0-9]+)\)\}", r"^{\1}", s)
    s = sub_count("script-paren", r"\^\{\((\\d?frac\{[^{}]*\}\{[^{}]*\})\)\}",
                  r"^{\1}", s)

    # 数字系数并入分子：5$\frac{π}{6}$ -> \frac{5π}{6}（平衡括号解析）
    s = _merge_digit_frac(s)

    # 斜线分数转换残余乱码还原（集成线E数据逐类核对）：
    # P(A)P\\frac{B|A}{P}(B) 型贝叶斯、X\\frac{..}{Y}(..) 函数比、
    # \\frac{..}{}2 空分母、1{..} 数字花括号、log(c) b 底数括号、
    # s(y) 方差下标、(12,..) 坐标二分之一。
    s = s.replace("P(Aᵢ)P\\frac{B|Aᵢ}{P}(B)",
                  "\\frac{P(Aᵢ)P(B|Aᵢ)}{P(B)}")
    s = s.replace("P(A)P\\frac{B|A}{P}(B)",
                  "\\frac{P(A)P(B|A)}{P(B)}")
    s = s.replace("数列212，414，618，81{16}",
                  "数列2\\frac{1}{2}，4\\frac{1}{4}，"
                  "6\\frac{1}{8}，8\\frac{1}{16}")
    s = s.replace("1{Sₙ}=2(1{n−1}-1n)",
                  "\\frac{1}{Sₙ}=2(\\frac{1}{n−1}-\\frac{1}{n})")
    s = s.replace("2(1−1n)", "2(1−\\frac{1}{n})")
    s = s.replace("t+1t≥2", "t+\\frac{1}{t}≥2")
    s = s.replace("1q", "\\frac{1}{q}")
    s = s.replace("q=12，A 正确", "q=\\frac{1}{2}，A 正确")
    s = s.replace("(12)ⁿ⁻¹", "(\\frac{1}{2})ⁿ⁻¹")
    s = s.replace("(12)ⁿ⁻³", "(\\frac{1}{2})ⁿ⁻³")
    s = s.replace("a₅=14", "a₅=\\frac{1}{4}")
    s = s.replace("S₅=8−14", "S₅=8−\\frac{1}{4}")
    s = s.replace("(12,1)", "(\\frac{1}{2},1)")
    s = s.replace("(12,0)、(1,1)、(2,2)",
                  "(\\frac{1}{2},0)、(1,1)、(2,2)")
    s = s.replace("A(12,\\frac{√3}{2},0)",
                  "A(\\frac{1}{2},\\frac{√3}{2},0)")
    s = s.replace("F(12,\\frac{√3}{2},1)",
                  "F(\\frac{1}{2},\\frac{√3}{2},1)")
    s = s.replace("(12,23)", "(\\frac{1}{2},\\frac{2}{3})")
    s = sub_count("frac-empty-den",
                  r"\\frac\{([^{}]+)\}\{\}(\d+)",
                  r"\\frac{\1}{\2}", s)
    s = sub_count("fn-ratio-mangled",
                  r"([A-Za-z])\\frac\{([^{}]+)\}"
                  r"\{([A-Za-z])\}\(([^()]*)\)",
                  r"\\frac{\1(\2)}{\3(\4)}", s)
    s = sub_count("digit-brace-frac",
                  r"(?<![A-Za-z0-9\\])(\d)\{([^{}]+)\}",
                  r"\\frac{\1}{\2}", s)
    s = sub_count("log-base-paren",
                  r"log\(([abc])\)\s*([A-Za-z])",
                  r"log_{\1} \2", s)
    s = s.replace("log(aᵐ) bⁿ", "log_{aᵐ} bⁿ")
    s = s.replace("log(c) \\frac{b}{log}(c) a",
                  "\\frac{log_{c} b}{log_{c} a}")
    s = s.replace("s(y)²", "s_{y}²").replace("s(y)", "s_{y}")
    s = s.replace("s(x)²", "s_{x}²").replace("s(x)", "s_{x}")

    # 除法误转「、」还原横杠分数
    s = _fix_division_dunhao(s)

    # $ 定界符清零（硬指标）
    if "$" in s:
        bump("dollar-strip", s.count("$"))
        s = s.replace("$", "")

    # 根式：√(...) / ∛(...) / ⁿ√a
    s = _fix_roots(s)

    # 向量箭头：向量AB -> \overrightarrow{AB}
    s = sub_count("vector-arrow", r"向量([A-Z]{2})(?![A-Za-z])",
                  r"\\overrightarrow{\1}", s)
    # S_{表} 等中文下标
    s = sub_count("cn-subscript", r"S(直观|表|底|侧|截|原)",
                  lambda m: "S_{" + m.group(1) + "}", s)
    s = sub_count("cn-subscript", r"S_([A-Z]{2,})", r"S_{\1}", s)
    # χ² 临界值：x0.01 -> χ²₀.₀₁
    sub_digits = str.maketrans("0123456789.", "₀₁₂₃₄₅₆₇₈₉.")
    s = sub_count("chi-critical", r"(?<![A-Za-z])x(0\.\d+)",
                  lambda m: "χ²" + m.group(1).translate(sub_digits), s)
    if key == "name" and s == "x0":
        s = "χ²"
        bump("chi-critical")
    if key == "title":
        s = s.replace("S_n", "Sₙ")
    # N* 正整数集上标
    s = sub_count("n-star", r"(?<![A-Za-z])N\*(?![A-Za-z])", r"N^{*}", s)
    # 全角不等号、导数撇号、分布符号
    s = sub_count("fullwidth-ltgt", "＜", "<", s)
    s = sub_count("fullwidth-ltgt", "＞", ">", s)
    s = sub_count("prime", r"(?<=[fyx\)])'", "′", s)
    s = sub_count("tilde", "~", "∼", s)
    # 数学减号（可见文本；不动 id/关键词）
    if key not in ("keywords", "name", "title", "subtitle"):
        s2 = re.sub(r"(?<=[0-9A-Za-z²³₁₂₀\)])-(?=[0-9A-Za-z\(])", "−", s)
        s2 = re.sub(r"(?<=[0-9A-Za-z²³₁₂₀\)]) - (?=[0-9A-Za-z\(])",
                    " − ", s2)
        s2 = re.sub(r"(?<=[=（(：:，,])-(?=\d)", "−", s2)
        s2 = re.sub(r"(?<=[=（({])-(?=[A-Za-z0-9])", "−", s2)
        s2 = s2.replace("a^{(−r)}", "a^{−r}").replace("a^{(−x)}", "a^{−x}")
        if s2 != s:
            bump("math-minus")
            s = s2
    # 计算工具模板话术改用户语言
    if key == "validation" and "输入先验" in s:
        s = "代入前先检查定义域，并确认分母不为零。"
        bump("validation-rewrite")
    return s


def _merge_digit_frac(s):
    """5$\\frac{π}{6}$ -> \\frac{5π}{6}（分子可含嵌套 \\sqrt{3}）"""
    pat = re.compile(r"(?<![0-9A-Za-z])(\d+)\$\\d?frac\{")
    out, i = [], 0
    while True:
        m = pat.search(s, i)
        if not m:
            out.append(s[i:])
            break
        # 解析分子、分母平衡括号
        j = m.end()
        num, j = _read_group(s, j)
        if num is None or j >= len(s) or s[j] != "{":
            out.append(s[i:m.end()])
            i = m.end()
            continue
        den, j = _read_group(s, j + 1)
        if den is None or j >= len(s) or s[j] != "$":
            out.append(s[i:m.end()])
            i = m.end()
            continue
        out.append(s[i:m.start()])
        out.append(f"\\frac{{{m.group(1)}{num}}}{{{den}}}")
        bump("digit-frac-merge")
        i = j + 1
    return "".join(out)


def _read_group(s, start):
    depth, i, buf = 1, start, []
    while i < len(s):
        ch = s[i]
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return "".join(buf), i + 1
        buf.append(ch)
        i += 1
    return None, i


def _fix_roots(s):
    def repl(m):
        bump("root-paren")
        idx = "3" if m.group(1) == "∛" else None
        inner = m.group(2)
        return f"\\sqrt[{idx}]{{{inner}}}" if idx else f"\\sqrt{{{inner}}}"
    s = re.sub(r"(√|∛)\(([^()]*(?:\([^()]*\)[^()]*)*)\)", repl, s)
    s = sub_count("root-paren", r"ⁿ√([A-Za-z])", r"\\sqrt[n]{\1}", s)
    return s


def _fix_division_dunhao(s):
    """除法 '/' 被误转成 '、' 的还原（枚举的、保留，逐类带上下文守卫）"""
    F = r"\$?\\d?frac\{[^{}]*\}\{[^{}]*\}\$?"
    # 整式特例
    specials = [
        (r"=\(f\(2\)−f\(1\)\)、\(2−1\)", r"=\\frac{f(2)−f(1)}{2−1}"),
        (r"\(\\sqrt\{x\+Δx\}−√x\)、Δx",
         r"\\frac{\\sqrt{x+Δx}−√x}{Δx}"),
        (r"1、\(\$\\sqrt\{x\+Δx\}\$\+√x\)",
         r"\\frac{1}{\\sqrt{x+Δx}+√x}"),
        (r"k=\(−2−2\)、\(3−\(−1\)\)", r"k=\\frac{−2−2}{3−(−1)}"),
        (r"=\(x−\(−1\)\)、\(3−\(−1\)\)",
         r"=\\frac{x−(−1)}{3−(−1)}"),
        (r"\(C\(2,1\)C\(1,1\)\+C\(2,2\)\)、C\(5,2\)",
         r"\\frac{C(2,1)C(1,1)+C(2,2)}{C(5,2)}"),
        (r"\(3 \+ 4i\)\(1 − i\)、\(\(1 \+ i\)\(1 − i\)\)",
         r"\\frac{(3+4i)(1−i)}{(1+i)(1−i)}"),
        (r"\(3 \+ ai\)\(1 − i\)、\(\(1 \+ i\)\(1 − i\)\)",
         r"\\frac{(3+ai)(1−i)}{(1+i)(1−i)}"),
        (r"n\(ad − bc\)² 、 \(\(a\+b\)\(c\+d\)\(a\+c\)\(b\+d\)\)",
         r"\\frac{n(ad−bc)²}{(a+b)(c+d)(a+c)(b+d)}"),
        (r"\(\$\\frac\{1\}\{2\}\$·ac·sinB\)、b\^2",
         r"\\frac{\\frac{1}{2}·ac·sinB}{b^2}"),
        (r"\(180°\)、\(π\)", r"\\frac{180°}{π}"),
        (r"180°、π", r"\\frac{180°}{π}"),
        (r"S原、\(2√2\)", r"\\frac{S原}{2√2}"),
        (r"4S直观、√2", r"\\frac{4S直观}{√2}"),
        (r"\(([a-z])-\1\)、√2", r"\\frac{\1−\1}{√2}"),  # 占位，下方修正
    ]
    s = sub_count("division-dunhao",
                  r"2、\(\\frac\{\\sqrt\{3\}\}\{2\}\)",
                  r"\\frac{2}{\\frac{\\sqrt{3}}{2}}", s)
    s = sub_count("division-dunhao", r"Σ1、\(k\(k\+2\)\)",
                  r"Σ\\frac{1}{k(k+2)}", s)
    s = sub_count("division-dunhao", r"1、\(2n\(2n\+2\)\)",
                  r"\\frac{1}{2n(2n+2)}", s)
    s = sub_count("division-dunhao", r"1、\(k\(k−1\)\)",
                  r"\\frac{1}{k(k−1)}", s)
    for pat, repl in specials[:-1]:
        s = sub_count("division-dunhao", pat, repl, s)
    # (x-y)、√2 / (x+y)、√2
    s = sub_count("division-dunhao", r"\(([a-z])([+\-])([a-z])\)、√2",
                  r"\\frac{\1\2\3}{√2}", s)
    # ($frac$)、($frac$) 分数除分数
    s = sub_count("division-dunhao",
                  rf"\(\$?(\\d?frac\{{[^{{}}]*\}}\{{[^{{}}]*\}})\$?\)、"
                  rf"\(\$?(\\d?frac\{{[^{{}}]*\}}\{{[^{{}}]*\}})\$?\)",
                  r"\\frac{\1}{\2}", s)
    # |X|、(Y) / |X|、$frac$ / |X|、√Z / |X|、|Y| / |X|、数字或字母
    s = sub_count("division-dunhao",
                  r"(\|[^|、]{1,40}\|)、(\([^、]{1,40}\))",
                  r"\\frac{\1}{\2}", s)
    s = sub_count("division-dunhao",
                  rf"(\|[^|、]{{1,40}}\|)、\$?({F})\$?",
                  r"\\frac{\1}{\2}", s)
    s = sub_count("division-dunhao",
                  r"(\|[^|、]{1,40}\|)、(√[0-9A-Za-z]+)",
                  r"\\frac{\1}{\2}", s)

    def abs_abs(m):
        before = s[max(0, m.start() - 8):m.start()]
        after = s[m.end():m.end() + 4]
        if "算" in before or "求" in before or after.startswith("等"):
            return m.group(0)  # 枚举：再算 |a|、|b|
        bump("division-dunhao")
        return f"\\frac{{{m.group(1)}}}{{{m.group(2)}}}"
    s = re.sub(r"(\|[^|、]{1,40}\|)、(\|[^|、]{1,40}\|)", abs_abs, s)
    s = sub_count("division-dunhao",
                  r"(\|[^|、]{1,40}\|)、([0-9]+|[a-zA-Zωφθ])(?=[=，；：）\)、]|$)",
                  r"\\frac{\1}{\2}", s)
    # n!、(n−m)! / n!、[k!(n-k)!]
    s = sub_count("division-dunhao",
                  r"([0-9A-Za-z]+!)、\(([^、]{1,40})\)",
                  r"\\frac{\1}{\2}", s)
    s = sub_count("division-dunhao",
                  r"([0-9A-Za-z]+!)、\[([^\]、]{1,40})\]",
                  r"\\frac{\1}{\2}", s)
    # 数字、($frac$) / 数字、(式)
    s = sub_count("division-dunhao",
                  rf"(?<![0-9、])(\d+)、\(\$?({F})\$?\)",
                  r"\\frac{\1}{\2}", s)
    s = sub_count("division-dunhao",
                  r"(?<![0-9、])(\d+)、(\([^、]{1,40}\))(?=[=，；：）]|$)",
                  r"\\frac{\1}{\2}", s)
    # 数字、√Z（枚举 1、√3、√2 等保留：后跟 、或等 时跳过）
    def digit_root(m):
        after = s[m.end():m.end() + 3]
        before = s[max(0, m.start() - 3):m.start()]
        if after.startswith("、") or after.startswith("等"):
            return m.group(0)
        if before.endswith("：") or before.endswith(":"):
            return m.group(0)
        bump("division-dunhao")
        return f"\\frac{{{m.group(1)}}}{{{m.group(2)}}}"
    s = re.sub(r"(?<![0-9、])(\d+)、(√[0-9A-Za-z]+)", digit_root, s)
    # √A、√B：括号内或等号后为除法；枚举（特殊值优先：…等）保留
    def root_root(m):
        before = s[max(0, m.start() - 4):m.start()]
        after = s[m.end():m.end() + 3]
        if after.startswith("等") or "优先" in before:
            return m.group(0)
        bump("division-dunhao")
        return f"\\frac{{{m.group(1)}}}{{{m.group(2)}}}"
    s = re.sub(r"(√[0-9A-Za-z]+)、(√[0-9A-Za-z]+)", root_root, s)
    return s


def fix_params(o):
    """角度参数默认值/上限取更精确的 π 近似（读数化 π 倍数）"""
    if isinstance(o, dict):
        if "name" in o and "default" in o and isinstance(o.get("default"),
                                                          (int, float)):
            for k in ("default", "min", "max"):
                v = o.get(k)
                if v == 0.785:
                    o[k] = 0.7854; bump("angle-param-precision")
                elif v == 0.524:
                    o[k] = 0.5236; bump("angle-param-precision")
                elif v == 6.283:
                    o[k] = 6.2832; bump("angle-param-precision")
                elif v == 3.142:
                    o[k] = 3.1416; bump("angle-param-precision")
                elif v in (3.14, -3.14) and o.get("name") in (
                        "α", "β", "θ", "φ"):
                    o[k] = 3.1416 if v > 0 else -3.1416
                    bump("angle-param-precision")
                elif v == 1.05 and o.get("name") == "φ":
                    o[k] = 1.0472; bump("angle-param-precision")
        for v in o.values():
            fix_params(v)
    elif isinstance(o, list):
        for v in o:
            fix_params(v)


def _est_width(text, size):
    w = 0.0
    for ch in text:
        if ord(ch) >= 0x1100:
            w += size
        elif ch in "ilj.,:;'|":
            w += size * 0.3
        elif ch in "mwMW":
            w += size * 0.85
        else:
            w += size * 0.55
    return w


def fix_svg_layout(svg):
    """作图回读修复：重复标签去重、长图注缩字号防越界、定点挪位防重叠。"""
    # 重复的叠排分数标签组（如正切图 π/2 画了两遍）只保留一份
    seen_groups = set()

    def dedupe_group(m):
        if m.group(0) in seen_groups:
            COUNTS["svg-dup-label"] += 1
            return ""
        seen_groups.add(m.group(0))
        return m.group(0)
    svg = re.sub(r'<g fill="#66707f"><text[^>]*>[^<]*</text>'
                 r'<line[^/]*/><text[^>]*>[^<]*</text></g>',
                 dedupe_group, svg)
    # 定点挪位（角度/字母标签重叠）
    nudges = [
        # 零点图：顶点标签与零点标签同行重叠，下移顶点标签
        ('y="139.16666666666669" text-anchor="middle" font-size="10.5" '
         'fill="#1a2333">顶点',
         'y="158" text-anchor="middle" font-size="10.5" '
         'fill="#1a2333">顶点'),
        # 复数图：90° 与 z 重叠，右移角度标签
        ('x="202" y="86"', 'x="218" y="80"'),
        # 切线图：切线标签与 f(x)=x² 同处右上，下移切线标签
        ('x="302" y="22"', 'x="302" y="52"'),
    ]
    for old, new in nudges:
        if old in svg:
            svg = svg.replace(old, new)
            COUNTS["svg-label-nudge"] += 1
    if "斜二测：横不变" in svg:
        svg = svg.replace('y="168" text-anchor="middle" font-size="11" '
                          'fill="#66707f">原图',
                          'y="154" text-anchor="middle" font-size="11" '
                          'fill="#66707f">原图')
        svg = svg.replace('y="168" text-anchor="middle" font-size="11" '
                          'fill="#66707f">直观图',
                          'y="154" text-anchor="middle" font-size="11" '
                          'fill="#66707f">直观图')
        COUNTS["svg-label-nudge"] += 2
    if "裂项后中间项" in svg:
        svg = svg.replace('x="64" y="56" text-anchor="middle"',
                          'x="68" y="56" text-anchor="start"')
        svg = svg.replace('x="101" y="96" text-anchor="middle"',
                          'x="68" y="96" text-anchor="start"')
        COUNTS["svg-label-nudge"] += 2
    if "错位相减：两式对齐" in svg:
        svg = svg.replace('x="193.5"', 'x="188"') \
                 .replace('x="230.5"', 'x="226"')
        COUNTS["svg-label-nudge"] += 2
    # 公式行左端 Sₙ/bₙ 与等号重叠：左端标签左移
    svg, n = re.subn(r'x="56" (y="\d+" text-anchor="end" font-size="12")',
                     r'x="46" \1', svg)
    COUNTS["svg-label-nudge"] += n
    # 图注防越出画布：过宽缩字号，贴边标签内移
    vb = re.search(r'viewBox="[\d.\-]+ [\d.\-]+ ([\d.]+) ([\d.]+)"',
                   svg)
    if vb:
        vbw, vbh = float(vb.group(1)), float(vb.group(2))

        def fit(m):
            attrs, inner = m.group(1), m.group(2)
            plain = re.sub(r"<[^>]+>", "", inner)
            sm = re.search(r'font-size="([\d.]+)"', attrs)
            xm = re.search(r'\bx="(-?[\d.]+)"', attrs)
            if not sm or not xm or not plain.strip():
                return m.group(0)
            size = float(sm.group(1))
            x = float(xm.group(1))
            anchor_m = re.search(r'text-anchor="(\w+)"', attrs)
            anchor = anchor_m.group(1) if anchor_m else "start"
            w = _est_width(plain, size)
            if w > vbw - 10 and len(plain) >= 12:
                new_size = max(8.0, size * (vbw - 10) / w)
                if new_size < size:
                    COUNTS["svg-caption-shrink"] += 1
                    attrs = attrs.replace(
                        sm.group(0), f'font-size="{new_size:.1f}"')
                    w = _est_width(plain, new_size)
            x0 = x - w / 2 if anchor == "middle" else \
                x - w if anchor == "end" else x
            dx = 0.0
            if x0 + w > vbw - 2:
                dx = (vbw - 2) - (x0 + w)
            elif x0 < 2:
                dx = 2 - x0
            if dx:
                COUNTS["svg-label-shift-in"] += 1
                attrs = attrs.replace(xm.group(0), f'x="{x + dx:.1f}"')
            ym = re.search(r'\by="(-?[\d.]+)"', attrs)
            if ym:
                y = float(ym.group(1))
                dys = [float(v) for v in
                       re.findall(r'dy="(-?[\d.]+)"', inner)]
                dy_shift = 0.0
                bottom = y + size * 0.25 + max([0] + dys)
                top = y - size * 0.85 + min([0] + dys)
                if bottom > vbh - 1:
                    dy_shift = (vbh - 1) - bottom
                elif top < 1:
                    dy_shift = 1 - top
                if dy_shift:
                    COUNTS["svg-label-shift-in"] += 1
                    attrs = attrs.replace(
                        ym.group(0), f'y="{y + dy_shift:.1f}"')
            return f"<text{attrs}>{inner}</text>"
        svg = re.sub(r"<text\b([^>]*)>(.*?)</text>", fit, svg,
                     flags=re.S)
    return svg


def dedupe_stacked_labels(svg):
    """同一 x、相距 <14px 的重复叠排分数标签只保留一份
    （正切图 π/2、3π/2 两行重复，叠排后上下相撞）。"""
    seen = []

    def repl(m):
        g = m.group(0)
        texts = re.findall(r"<text[^>]*>([^<]*)</text>", g)
        xs = re.findall(r'x="([\d.]+)"', g)
        ys = re.findall(r'y="([\d.]+)"', g)
        if texts and xs and ys:
            key = (tuple(texts), xs[0])
            y = float(ys[0])
            for k, yy in seen:
                if k == key and abs(yy - y) < 14:
                    bump("svg-dup-stacked-label")
                    return ""
            seen.append((key, y))
        return g

    return re.sub(
        r'<g fill="[^"]*"><text[^>]*>[^<]*</text>'
        r'<line[^/]*/><text[^>]*>[^<]*</text></g>', repl, svg)


def walk(o, key=""):
    if isinstance(o, dict):
        return {k: walk(v, k) for k, v in o.items()}
    if isinstance(o, list):
        return [walk(v, key) for v in o]
    if isinstance(o, str):
        if key in ("svg", "figureSvg"):
            return dedupe_stacked_labels(fix_svg_text(o))
        return fix_text(o, key)
    return o


def main():
    files = sys.argv[1:] or [
        "math-app/shared/math-data.json",
        "math-app/shared/function-expand.json",
        "math-app/shared/mustknow-a.json",
        "math-app/shared/mustknow-b.json",
    ]
    for f in files:
        with open(f, encoding="utf-8") as fh:
            raw = fh.read()
        indent = len(raw.split("\n")[1]) - len(raw.split("\n")[1].lstrip())
        data = json.loads(raw)
        fix_params(data)
        data = walk(data)
        with open(f, "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, indent=indent or 1)
            fh.write("\n")
        print(f"fixed {f}")
    print("counts:", dict(COUNTS))


if __name__ == "__main__":
    main()
