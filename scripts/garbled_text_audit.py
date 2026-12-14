#!/usr/bin/env python3
"""StudyBot 字母乱码闸门（2026-12-13 线A 大修）。

背景：Victoria 截图实证三类乱码——
  1. 合成套题 PDF 图顶点 B&#x27;（SVG 文本 HTML 实体未解码，PDF 矢量绘制器原样 drawText）；
  2. 题干「3 l3√(3)」（LaTeX \\le/\\dfrac 等命令不在双端解析器符号表内，被静默丢弃；
     \\sqrt{3} 纯文本渲染成 √(3)；独立变量 l 与 I/1 混淆）；
  3. A1B1C1 上下标丢失（数学题干/图标签字母+数字未转 Unicode 下标）。

用法：
  python3 scripts/garbled_text_audit.py audit   # 全库扫描计数 + 不确定清单（只读）
  python3 scripts/garbled_text_audit.py check   # 闸门：硬乱码 >0 时退出码 1（入库前必跑）
  python3 scripts/garbled_text_audit.py fix     # 确定性修复 shared-data 并同步三镜像
  python3 scripts/garbled_text_audit.py selftest# 截图用例回归（渲染模拟）

硬乱码（check 拦截，fix 可确定性修复）：
  - HTML 实体：纯文本字段任何实体；SVG 内除 &lt;/&amp;（XML 必需转义，渲染层解码）外任何实体
  - 替换字符 �（answerNote 中引用原文乱码的说明除外，白名单）、控制字符
  - 字面 \\n（题干/选项/答案/解析，$...$ 外）
  - √(简单被开方数) / √（x）式
  - 未知 LaTeX 命令（双端解析器符号表外，会被静默丢弃成乱码）
  - 数学题字母+单数字下标丢失（A1B1C1、x1、F1…；纸张型号 A0-A6 等白名单除外）
  - 题图 SVG 精确标签 >A1</text>、>O'</text>；非英语题干 ASCII 撇号 f'(x)/A'
软提示（audit 计数，不拦截、不自动改——属可读纯文本惯例或无法确定，逐条明示）：
  - 化学/生物/物理纯文本式 H2O、R1、F1 等（全库近万处惯例写法，改动牵涉电荷/同位素/蛋白名）
  - an/Sn/Tn 类（an-3 可能为 a_{n-3} 残缺，无法确定）
  - √(复合式) 仅 answer 字段保留保判分（题干/选项/解析已由
    formula_norm_audit 改规范根式 $\\sqrt{…}$ 并入其硬项闸门）
  - $...$ LaTeX 本身（设计格式，双端原生解析器渲染）
"""
import collections
import glob
import html
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, "shared-data")
MIRRORS = [
    os.path.join(ROOT, "ios/StudyBot/Resources"),
    os.path.join(ROOT, "android/app/src/main/assets"),
]
SUB = str.maketrans("0123456789", "₀₁₂₃₄₅₆₇₈₉")

# 双端解析器（ios MathFormula.swift / android Latex.kt）已支持的命令全表。
# 新增 LaTeX 命令入库前：先双端解析器加表，再同步本表，否则 check 拦截。
KNOWN_LATEX = set(
    """alpha beta gamma delta epsilon varepsilon zeta eta theta vartheta iota kappa
    lambda mu nu xi pi rho sigma tau upsilon phi varphi chi psi omega Gamma Delta
    Theta Lambda Xi Pi Sigma Phi Psi Omega in notin cdot times div pm mp leq geq neq
    approx sim simeq iff implies perp parallel cdots ldots infty partial nabla cup cap
    subset supset subseteq emptyset forall exists rightarrow leftarrow Rightarrow
    Leftarrow to angle triangle degree prime circ le ge ne leqslant geqslant mid odot
    complement propto langle rangle neg dots cong int gg ll bmod quad qquad varnothing
    nmid nparallel because therefore sin cos tan cot sec csc log ln lg lim max min exp
    arcsin arccos arctan frac dfrac tfrac cfrac sqrt sum vec overrightarrow text mathrm
    mathbf mathit boldsymbol mathcal operatorname textbf textit mathbb left right
    displaystyle textstyle limits nolimits bar overline hat widehat binom begin end
    ell equiv uparrow downarrow rightleftharpoons colon frown cdotp gets mapsto ast
    star oplus otimes wedge vee land lor ni setminus smallsetminus xrightarrow
    xrightleftharpoons xlongequal overset ddot pmod underline tilde widetilde"""
    .split()
)

# Symbol 字体私用区编码残留（PDF 抽取，2026-12-14 全局整改实测 26 种）：
# 0xF0xx 中 xx 为 Symbol 字形位，逐字核对上下文映射；\\uf06c 在英语卷
# 为列表项目符号、物理卷为 λ，按文件区分（见 fix_global_string）。
PRIVATE_USE_MAP = {
    "\uf03c": "<", "\uf044": "Δ", "\uf046": "Φ", "\uf057": "Ω",
    "\uf065": "ε", "\uf06a": "φ", "\uf06d": "μ", "\uf06e": "ν",
    "\uf070": "π", "\uf071": "θ", "\uf072": "ρ", "\uf077": "ω",
    "\uf083": "⇌", "\uf0a2": "′", "\uf0b4": "×", "\uf0b9": "×",
    "\uf0bb": "≈", "\uf0d7": "×", "\uf0de": "",
    "\uf0e6": "(", "\uf0e7": "(", "\uf0e8": "(",
    "\uf0f6": ")", "\uf0f7": ")", "\uf0f8": ")",
}
PRIVATE_USE_RE = re.compile("[\ue000-\uf8ff]")
# 控制字符残留：\\frac/\\beta/\\varphi 的首字母被 JSON 转义吃成
# \\x0c/\\x08/\\x0b（反斜杠+控制符+余字），还原命令首字母
CONTROL_CMD_MAP = {"\x0c": "f", "\x08": "b", "\x0b": "v"}

ENTITY_RE = re.compile(r"&(?:#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z][a-zA-Z0-9]+);")
SVG_OK_ENTITIES = {"&lt;", "&amp;"}  # XML 文本必需转义，PDF/界面渲染层已解码
REPL_ALLOW_FILES = {"papers-structured/2024-fujian-physics.json",
                    "papers-structured/index.json"}  # answerNote 引用原文乱码的说明
SUBSCRIPT_EXEMPT_QIDS = {"mock-2022-chaoyang-math2-8"}  # A0-A6/B1-B6 纸张型号，非下标
TEXT_FIELDS = ("stem", "options", "answer", "analysis")


def is_svg(s):
    return isinstance(s, str) and "<svg" in s[:64]


def outside_dollar(s):
    """返回 $...$ 外的片段列表（偶数段）；英文金额 $ 使段数异常时仍按此切。"""
    return s.split("$")[::2]


def fix_plain_text(s, subject, qid, stats):
    """题干/选项/答案/解析的确定性修复（$...$ LaTeX 段不动）。"""
    if not isinstance(s, str) or not s:
        return s
    parts = s.split("$")
    for i in range(0, len(parts), 2):
        seg = parts[i]
        orig = seg
        # HTML 实体解码（撇号实体统一数学撇）
        def _ent(m):
            stats["entity_plain"] += 1
            return "′" if m.group() in ("&#x27;", "&#39;", "&apos;") else html.unescape(m.group())
        seg = ENTITY_RE.sub(_ent, seg)
        # 字面 \n -> 换行（\nu 等命令不在此列：后随小写字母不匹配）
        seg, n = re.subn(r"\\n(?![a-z])", "\n", seg)
        stats["literal_bs_n"] += n
        # √(简单) -> √简单
        seg, n = re.subn(r"√\s*[（(]\s*([0-9]+(?:\.[0-9]+)?|[A-Za-zα-ωΑ-Ω])\s*[）)]",
                         r"√\1", seg)
        stats["sqrt_simple_paren"] += n
        if subject != "英语":
            # ASCII 撇号 -> 数学撇（f'(x)->f′(x)、A'->A′；don't 类后随小写不碰）
            seg, n = re.subn(r"(?<=[A-Za-z])'(?![a-z])", "′", seg)
            stats["prime_ascii"] += n
        if subject == "数学" and qid not in SUBSCRIPT_EXEMPT_QIDS:
            seg = fix_math_subscripts(seg, stats)
        elif subject in ("数学", "物理"):
            seg = fix_greek_subscripts(seg, stats)
        if seg != orig:
            parts[i] = seg
    return "$".join(parts)


def fix_greek_subscripts(seg, stats):
    def rep(m):
        stats["greek_subscript"] += 1
        return m.group(1) + m.group(2).translate(SUB)
    return re.sub(r"(?<![A-Za-z0-9_\\])([α-ωΑ-Ω])([0-9])(?![0-9])", rep, seg)


def fix_math_subscripts(seg, stats):
    seg = fix_greek_subscripts(seg, stats)

    def token_rep(m):
        tok = m.group()
        # 全大写字母+单数字交替（A1B1C1 / ABB1A1 / AA1 / CC1 / F1 / S3…）
        if re.fullmatch(r"[A-Z]+(?:[0-9][A-Z]*)+", tok) and not re.search(r"[0-9]{2}", tok):
            stats["math_subscript"] += len(re.findall(r"[0-9]", tok))
            return re.sub(r"[0-9]", lambda d: d.group().translate(SUB), tok)
        # 单小写字母+单数字（x1 / a5 / l1…），可带系数前缀（2x1）
        mm = re.fullmatch(r"([0-9]*)([a-z])([0-9])", tok)
        if mm:
            stats["math_subscript"] += 1
            return mm.group(1) + mm.group(2) + mm.group(3).translate(SUB)
        return tok

    # token 前不得是字母/数字/下划线/反斜杠（防 SVG 属性、标识符、LaTeX 残段误伤；
    # 此函数只作用于 $ 外纯文本段）。A2n（数表）含小写不匹配，自动保留。
    def guarded(m):
        tok = m.group()
        before = seg[max(0, m.start() - 4):m.start()]
        # 来源标注「…检测T1/浙江A9协作体」是题号/联盟名非下标，
        # 特征为单大写字母+数字且紧贴中文
        if re.fullmatch(r"[A-Z][0-9]", tok) and re.search(r"[一-鿿]$", before):
            return tok
        # 纸张型号 A0-A6/B1-B6（上下文含纸/型号）非下标
        if re.fullmatch(r"[AB][0-6]", tok) and ("纸" in seg or "型号" in seg):
            return tok
        return token_rep(m)
    return re.sub(r"(?<![A-Za-z0-9_\\])[A-Za-z0-9]+(?![A-Za-z0-9])", guarded, seg)


def fix_svg(s, stats, fix_labels=True):
    """SVG 字符串修复：实体（&lt;/&amp; 保留）、精确标签下标/撇号。"""
    if not isinstance(s, str) or "<svg" not in s:
        return s
    def _ent(m):
        if m.group() in SVG_OK_ENTITIES:
            return m.group()
        stats["entity_svg"] += 1
        return "′" if m.group() in ("&#x27;", "&#39;", "&apos;") else html.unescape(m.group())
    s = ENTITY_RE.sub(_ent, s)
    if fix_labels:
        def lab(m):
            stats["figure_label_subscript"] += 1
            return ">" + m.group(1) + m.group(2).translate(SUB) + "</text>"
        s = re.sub(r">([A-Za-z])([0-9])</text>", lab, s)
        s, n = re.subn(r">([A-Za-z])'</text>", r">\1′</text>", s)
        stats["figure_label_prime"] += n
        s, n = re.subn(r">([A-Za-z])'(\([^<]*\))</text>", r">\1′\2</text>", s)
        stats["figure_label_prime"] += n
    return s


def fix_global_string(s, rel, stats):
    """全字段确定性修复：控制字符命令残留、私用区 Symbol 编码、NBSP、
    双重转义命令（\\\\frac->\\frac；cases 行分隔 \\\\ 后跟命令名是
    三反斜杠，不在此列）。题目/选项/图示/答案/解析/公式库/讲义全覆盖。"""
    if not isinstance(s, str) or not s:
        return s
    orig = s
    for ctrl, letter in CONTROL_CMD_MAP.items():
        # 值中是控制符本身（JSON \b/\f/\v 转义），前面没有反斜杠
        s, n = re.subn(re.escape(ctrl), "\\\\" + letter, s)
        stats["control_cmd"] += n
    s, n = re.subn(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]", "", s)
    stats["control_char_removed"] += n
    if PRIVATE_USE_RE.search(s):
        def _pu(m):
            stats["private_use"] += 1
            if m.group() == "\uf06c":
                # 英语卷列表项目符号 vs 物理卷波长 λ
                return "•" if "eng" in rel or "english" in rel else "λ"
            return PRIVATE_USE_MAP.get(m.group(), "")
        s = PRIVATE_USE_RE.sub(_pu, s)
    s, n = re.subn("\u00a0", " ", s)
    stats["nbsp"] += n
    s, n = re.subn(
        r"(?<!\\)\\\\(frac|dfrac|tfrac|cfrac|sqrt|alpha|beta|gamma|delta|"
        r"epsilon|theta|lambda|mu|nu|pi|rho|sigma|phi|varphi|omega|Delta|"
        r"cdot|times|div|pm|leq|geq|leqslant|geqslant|neq|approx|infty|"
        r"sin|cos|tan|log|ln|lg|lim|text|mathrm|mathbf|mathit|mathbb|"
        r"begin|end|left|right|vec|sum|bar|hat|binom|in|notin|cup|cap|"
        r"perp|parallel|rightarrow|leftarrow|to|angle|triangle|ell|equiv|"
        r"xrightarrow|rightleftharpoons|uparrow|downarrow)(?![a-zA-Z])",
        r"\\\1", s)
    stats["double_escaped_cmd"] += n
    return s


def question_files():
    out = []
    for pat in ("mock-papers/*.json", "papers-structured/*.json"):
        for f in sorted(glob.glob(os.path.join(SHARED, pat))):
            if not f.endswith("index.json"):
                out.append(f)
    return out


def load_questions():
    qs = []
    for f in question_files():
        d = json.load(open(f, encoding="utf-8"))
        for q in d.get("questions", []) if isinstance(d, dict) else []:
            if isinstance(q, dict) and "stem" in q:
                qs.append((f, q))
    return qs


def audit():
    """全库扫描：返回 (hard, soft, samples)。hard 为闸门拦截项计数。"""
    hard = collections.Counter()
    soft = collections.Counter()
    samples = collections.defaultdict(list)

    def note(cat, where, ctx):
        if len(samples[cat]) < 8:
            samples[cat].append((where, ctx.replace("\n", " ")[:110]))

    # 1) 全部 shared-data JSON 字符串：实体 / � / 控制字符 / 未知 LaTeX 命令
    total_files = total_strings = 0
    for f in sorted(glob.glob(os.path.join(SHARED, "**/*.json"), recursive=True)):
        rel = os.path.relpath(f, SHARED)
        total_files += 1
        d = json.load(open(f, encoding="utf-8"))

        def walk(o, field):
            nonlocal total_strings
            if isinstance(o, str):
                total_strings += 1
                svg = is_svg(o)
                for m in ENTITY_RE.finditer(o):
                    if svg and m.group() in SVG_OK_ENTITIES:
                        soft["entity_svg_xml_ok(&lt;/&amp;)"] += 1
                    else:
                        hard["entity"] += 1
                        note("entity", rel + ":" + field, o[max(0, m.start()-30):m.end()+30])
                if "�" in o:
                    if rel in REPL_ALLOW_FILES and field == "answerNote":
                        soft["replacement_quoted_in_answerNote"] += o.count("�")
                    else:
                        hard["replacement_char"] += o.count("�")
                        note("replacement_char", rel + ":" + field, o[:110])
                ctrl = len(re.findall(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]", o))
                if ctrl:
                    hard["control_char"] += ctrl
                    note("control_char", rel + ":" + field, repr(o[:80]))
                pu = len(PRIVATE_USE_RE.findall(o))
                if pu:
                    hard["private_use"] += pu
                    note("private_use", rel + ":" + field, repr(o[:80]))
                if "\u00a0" in o:
                    hard["nbsp"] += o.count("\u00a0")
                    note("nbsp", rel + ":" + field, o[:80])
                de = len(re.findall(
                    r"(?<!\\)\\\\(?:frac|dfrac|sqrt|alpha|beta|theta|pi|cdot|"
                    r"times|leq|geq|leqslant|Delta|mathrm|text|begin|end|"
                    r"left|right|sin|cos|tan|log|ln)(?![a-zA-Z])", o))
                if de:
                    hard["double_escaped_cmd"] += de
                    note("double_escaped_cmd", rel + ":" + field, o[:80])
                for m in re.finditer(r"\\([a-zA-Z]+)", o):
                    if m.group(1) not in KNOWN_LATEX:
                        # \\x / \\y / \\n 为 cases 换行或字面 \n，另行计数
                        if m.group(1) in ("x", "y") and "begin{cases}" in o:
                            continue
                        # cases 行分隔 \\ 后跟单字母变量（\\a<b）非命令
                        if (len(m.group(1)) == 1 and m.start() > 0
                                and o[m.start() - 1] == "\\"
                                and "begin{cases}" in o):
                            continue
                        if m.group(1) == "n" and not o[m.end():m.end()+1].islower():
                            continue  # 字面 \n，literal_bs_n 单独计数
                        hard["unknown_latex_cmd"] += 1
                        note("unknown_latex_cmd", rel + ":" + field,
                             "\\" + m.group(1) + " … " + o[max(0, m.start()-30):m.end()+30])
            elif isinstance(o, dict):
                for k, v in o.items():
                    walk(v, k)
            elif isinstance(o, list):
                for v in o:
                    walk(v, field)
        walk(d, "")

    # 2) 题目级：字面 \n / √(简单) / 数学下标 / 撇号 / 图标签 / 软提示
    qs = load_questions()
    for f, q in qs:
        subj, qid = q.get("subject"), q.get("id", "?")
        for fld in TEXT_FIELDS:
            v = q.get(fld)
            for t in (v if isinstance(v, list) else [v]):
                if not isinstance(t, str):
                    continue
                for seg in outside_dollar(t):
                    n = len(re.findall(r"\\n(?![a-z])", seg))
                    if n:
                        hard["literal_bs_n"] += n
                        note("literal_bs_n", qid, seg[:110])
                    n = len(re.findall(
                        r"√\s*[（(]\s*(?:[0-9]+(?:\.[0-9]+)?|[A-Za-zα-ωΑ-Ω])\s*[）)]", seg))
                    if n:
                        hard["sqrt_simple_paren"] += n
                        note("sqrt_simple_paren", qid, seg[:110])
                    soft["sqrt_compound_paren_kept"] += len(re.findall(r"√\s*[（(]", seg)) - n
                    if subj != "英语":
                        n = len(re.findall(r"(?<=[A-Za-z])'(?![a-z])", seg))
                        if n:
                            hard["prime_ascii"] += n
                            note("prime_ascii", qid, seg[:110])
                    if subj == "数学" and qid not in SUBSCRIPT_EXEMPT_QIDS:
                        stats = collections.Counter()
                        fix_math_subscripts(seg, stats)
                        if stats["math_subscript"] or stats["greek_subscript"]:
                            hard["math_subscript_loss"] += (
                                stats["math_subscript"] + stats["greek_subscript"])
                            note("math_subscript_loss", qid, seg[:110])
                    elif subj == "物理":
                        stats = collections.Counter()
                        fix_greek_subscripts(seg, stats)
                        if stats["greek_subscript"]:
                            hard["greek_subscript_loss"] += stats["greek_subscript"]
                            note("greek_subscript_loss", qid, seg[:110])
                    # 软提示：化/生/物纯文本式、an/Sn 类
                    if subj in ("化学", "生物", "物理"):
                        soft["plain_formula_chem_bio_phys_kept"] += len(re.findall(
                            r"(?<![A-Za-z0-9])(?:[A-Z][a-z]?[0-9]+)+(?![A-Za-z0-9])", seg))
                    if subj == "数学":
                        soft["an_Sn_class_kept"] += len(re.findall(
                            r"(?<![A-Za-z0-9_\\])(?:an|bn|cn|xn|yn|Sn|Tn|pn)(?![A-Za-z0-9])", seg))
        fig = (q.get("figure") or "") + (q.get("figureSvg") or "")
        if fig:
            n = len(re.findall(r">[A-Za-z][0-9]</text>", fig))
            if n:
                hard["figure_label_subscript"] += n
                note("figure_label_subscript", qid, "figure exact label")
            n = len(re.findall(r">[A-Za-z]'(?:\([^<]*\))?</text>", fig))
            if n:
                hard["figure_label_prime"] += n
                note("figure_label_prime", qid, "figure prime label")
    # figure-packs 图标签（与题目 figure 重复存储，同样拦截）
    for f in sorted(glob.glob(os.path.join(SHARED, "figure-packs/*.json"))):
        if f.endswith("-unable.json"):
            continue
        d = json.load(open(f, encoding="utf-8"))
        for k, v in (d.items() if isinstance(d, dict) else []):
            if isinstance(v, str) and "<svg" in v:
                n = len(re.findall(r">[A-Za-z][0-9]</text>", v))
                if n:
                    hard["figure_label_subscript"] += n
                    note("figure_label_subscript", os.path.basename(f) + ":" + k, "")
    return total_files, total_strings, len(qs), hard, soft, samples


def fix():
    stats = collections.Counter()
    changed = []

    def write_if_changed(path, raw_old, raw_new):
        if raw_new != raw_old:
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(raw_new)
            changed.append(os.path.relpath(path, SHARED))

    # 题目文件：JSON 级修复，按原文件格式回写（indent1/2/紧凑自动探测，
    # 往返一致才写，避免整文件重排与并行线冲突）
    # 全局 pass：全部 shared-data JSON 每个字符串（控制字符/私用区/NBSP/
    # 双重转义），含公式库、讲义、demo、图包、索引
    for f in sorted(glob.glob(os.path.join(SHARED, "**/*.json"), recursive=True)):
        rel = os.path.relpath(f, SHARED)
        raw = open(f, encoding="utf-8").read()
        d = json.loads(raw)
        formats = [
            lambda x: json.dumps(x, ensure_ascii=False, indent=1),
            lambda x: json.dumps(x, ensure_ascii=False, indent=2),
            lambda x: json.dumps(x, ensure_ascii=False, separators=(", ", ": ")),
            lambda x: json.dumps(x, ensure_ascii=False, separators=(",", ":")),
        ]
        dump = next((fn for fn in formats if fn(d) == raw.rstrip("\n")), None)
        if dump is None:
            continue  # 格式不可往返的文件不整写，避免重排；当前实测为 0
        def _walk(o):
            if isinstance(o, str):
                return fix_global_string(o, rel, stats)
            if isinstance(o, dict):
                return {k: _walk(v) for k, v in o.items()}
            if isinstance(o, list):
                return [_walk(v) for v in o]
            return o
        d2 = _walk(d)
        if d2 != d:
            write_if_changed(f, raw, dump(d2) + ("\n" if raw.endswith("\n") else ""))

    reformat = 0
    for f in question_files():
        raw = open(f, encoding="utf-8").read()
        d = json.loads(raw)
        formats = [
            lambda x: json.dumps(x, ensure_ascii=False, indent=1),
            lambda x: json.dumps(x, ensure_ascii=False, indent=2),
            lambda x: json.dumps(x, ensure_ascii=False, separators=(", ", ": ")),
            lambda x: json.dumps(x, ensure_ascii=False, separators=(",", ":")),
        ]
        dump = next((fn for fn in formats if fn(d) == raw.rstrip("\n")), formats[0])
        if dump(d) != raw.rstrip("\n"):
            reformat += 1
        for q in d.get("questions", []) if isinstance(d, dict) else []:
            if not isinstance(q, dict) or "stem" not in q:
                continue
            subj, qid = q.get("subject"), q.get("id", "")
            for fld in TEXT_FIELDS:
                v = q.get(fld)
                if isinstance(v, list):
                    q[fld] = [fix_plain_text(t, subj, qid, stats) for t in v]
                elif isinstance(v, str):
                    q[fld] = fix_plain_text(v, subj, qid, stats)
            for figfld in ("figure", "figureSvg"):
                if isinstance(q.get(figfld), str):
                    q[figfld] = fix_svg(q[figfld], stats)
        out = dump(d)
        write_if_changed(f, raw, out + ("\n" if raw.endswith("\n") else ""))
    stats["files_reformatted"] = reformat

    # figure-packs / review-lessons：紧凑格式，原文级替换（实体 + 图标签 + √(x)）
    for f in sorted(glob.glob(os.path.join(SHARED, "figure-packs/*.json"))):
        if f.endswith("-unable.json"):
            continue
        raw = open(f, encoding="utf-8").read()
        new = fix_svg(raw, stats)  # 原文含转义引号，标签/实体字面仍可匹配
        write_if_changed(f, raw, new)
    f = os.path.join(SHARED, "review-lessons.json")
    raw = open(f, encoding="utf-8").read()
    new = fix_svg(raw, stats, fix_labels=False)  # C5/b1 等标签含义未定，不动
    new, n = re.subn(r"√\s*[（(]\s*([A-Za-z])\s*[）)]", r"√\1", new)
    stats["sqrt_simple_paren"] += n
    write_if_changed(f, raw, new)
    # 其余 shared-data JSON：仅实体原文级修复（demo-packs/formulas 等当前为 0，防再入）
    for f in sorted(glob.glob(os.path.join(SHARED, "**/*.json"), recursive=True)):
        rel = os.path.relpath(f, SHARED)
        if rel in changed or rel.startswith(("mock-papers/", "papers-structured/",
                                             "figure-packs/")) or rel == "review-lessons.json":
            continue
        raw = open(f, encoding="utf-8").read()
        if ENTITY_RE.search(raw):
            new = fix_svg(raw, stats, fix_labels=False) if "<svg" in raw else \
                ENTITY_RE.sub(lambda m: "′" if m.group() in ("&#x27;", "&#39;", "&apos;")
                              else html.unescape(m.group()), raw)
            write_if_changed(f, raw, new)

    # 三镜像同步：shared-data 改动文件复制到 ios Resources / android assets
    # （.md 不进镜像；ios 根 vector-bank.json 为历史布局，不动）
    synced = 0
    for rel in changed:
        if rel.endswith(".md"):
            continue
        for mirror in MIRRORS:
            dst = os.path.join(mirror, rel)
            if os.path.isdir(os.path.dirname(dst)):
                shutil.copyfile(os.path.join(SHARED, rel), dst)
                synced += 1
    stats["files_changed"] = len(changed)
    stats["mirror_files_synced"] = synced
    return stats, changed


def selftest():
    """截图用例的渲染模拟（与双端解析器同规则的最小复刻，仅验关键串）。"""
    cases = [
        # (输入, 期望包含, 说明)
        ("已知正四棱锥的侧棱长为 $l$，且 $3\\le l\\le3\\sqrt{3}$",
         "3≤ℓ≤3√3", "截图题：le 不丢、√3 无括号、l 显示 ℓ"),
        ("$\\dfrac{mg}{4\\cos\\theta}$", "(mg)/(4cosθ)", "dfrac 不丢分子分母"),
        ("$A=\\{x\\mid 0\\le x\\le a\\}$", "A={x|0≤x≤a}", "mid/le"),
        ("$\\sqrt[3]{8}$", "³√8", "三次根指数不丢"),
        ("$f(x)=\\begin{cases}x+1, & x>0,\\\\ x-1, & x\\le0\\end{cases}$",
         "{x+1,，x>0,；x-1,，x≤0}", "cases 环境"),
    ]
    # 最小模拟：符号表替换 + sqrt 简单式 + 独立 l（完整解析在双端原生代码）
    sym = {"le": "≤", "ge": "≥", "mid": "|", "cos": "cos", "theta": "θ"}
    ok = True
    for src, want, desc in cases:
        s = src
        s = re.sub(r"\\dfrac\{([^{}]+)\}\{([^{}]+)\}", r"(\1)/(\2)", s)
        s = re.sub(r"\\sqrt\[3\]\{([^{}]+)\}", r"³√\1", s)
        s = re.sub(r"\\sqrt\{([0-9]+)\}", r"√\1", s)
        s = s.replace("\\begin{cases}", "{").replace("\\end{cases}", "}")
        s = s.replace("\\\\", "；").replace("&", "，")
        s = re.sub(r"\\([a-zA-Z]+)", lambda m: sym.get(m.group(1), ""), s)
        s = s.replace("\\{", "{").replace("\\}", "}").replace("$", "")
        s = re.sub(r"(?<![A-Za-z])l(?![A-Za-z])", "ℓ", s)
        s = re.sub(r"\s+", "", s)
        passed = want.replace(" ", "") in s
        ok &= passed
        print(("PASS" if passed else "FAIL"), desc, "->", s)
    # 数据修复函数用例
    stats = collections.Counter()
    assert fix_plain_text("正三棱柱ABC-A1B1C1中，AA1=AB，x1<x2，F1、F2为焦点",
                          "数学", "t", stats) == "正三棱柱ABC-A₁B₁C₁中，AA₁=AB，x₁<x₂，F₁、F₂为焦点"
    assert fix_plain_text("型号为 A0，A1，A4 的纸张", "数学",
                          "mock-2022-chaoyang-math2-8", stats) == "型号为 A0，A1，A4 的纸张"
    assert fix_plain_text("数表A2n中的项", "数学", "t", stats) == "数表A2n中的项"
    assert fix_svg('<svg><text>B&#x27;</text><text>pH&lt;4.6</text>'
                   '<text>A1</text></svg>', stats) == \
        '<svg><text>B′</text><text>pH&lt;4.6</text><text>A₁</text></svg>'
    print("PASS 数据修复函数用例（下标/白名单/SVG实体）")
    return 0 if ok else 1


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "audit"
    if cmd == "selftest":
        return selftest()
    if cmd == "fix":
        stats, changed = fix()
        print("修复计数:", dict(stats))
        print("改动文件数:", len(changed))
        for c in changed[:20]:
            print(" ", c)
        if len(changed) > 20:
            print("  …共", len(changed), "个")
        return 0
    files, strings, nq, hard, soft, samples = audit()
    print(f"扫描: shared-data {files} 个 JSON / {strings} 个字符串 / 题目 {nq} 道"
          f"（mock+真题结构化）")
    print("硬乱码（闸门拦截）:", dict(hard) if hard else "无")
    for cat, ss in samples.items():
        for where, ctx in ss[:4]:
            print(f"  [{cat}] {where}: {ctx}")
    print("软提示（保留明示）:", dict(soft))
    if cmd == "check":
        if hard:
            print("闸门拦截: 硬乱码", sum(hard.values()), "处，先 fix 或逐条核实后再入库")
            return 1
        print("闸门通过: 硬乱码 0")
    return 0


if __name__ == "__main__":
    sys.exit(main())
