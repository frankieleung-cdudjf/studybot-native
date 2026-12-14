#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
化境 ChemX 方程式规范校验器（只报告，不改数据）。

扫描 chem-data.json 中全部方程式字段：
  * reactions[].equation            （condition 为独立字段）
  * compounds[].relatedReactions[]  （历史写法：条件常嵌在方程式中间代替等号）

报告内容：
  1. 尾随汉字条件标注（加热/高温/点燃…出现在方程式末尾）；
  2. 条件嵌在方程式中间（无 =/→/⇌，靠空格+条件词分隔两边）；
  3. 尾随括号汉字注释（如 (主要产物)）；
  4. 原子守恒 / 电荷守恒（未配平清单，含左右差值）；
  5. 无法解析条目（中文命名物种、散文式描述等，单独计数，不冒充未配平）；
  6. △(U+25B3) 与 Δ(U+0394) 使用情况（方程式内 + 全文件）；
  7. formulas[112] 公式横杠规范复查：斜杠 '/' 残留与 \\frac 使用计数。

用法：
  python3 validate_equations.py                 # 默认校验同目录 chem-data.json
  python3 validate_equations.py path/to.json    # 指定数据文件
  python3 validate_equations.py --json          # 机器可读 JSON 输出
  python3 validate_equations.py --strict        # 存在未配平/尾随条件/斜杠时退出码 1

本脚本只读数据文件，绝不写回。修复由数据维护方（lane1）负责。
"""
import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from fractions import Fraction
from pathlib import Path

TRAILING_COND_RE = re.compile(
    r"(加热|高温|点燃|催化剂|光照|通电|放电|常温|微热)[。；;）)]?\s*$")
TRAILING_NOTE_RE = re.compile(r"\(([^()]*[\u4e00-\u9fff][^()]*)\)\s*$")
STATE_SUFFIX_RE = re.compile(r"\((?:g|s|l|aq|浓|稀|熔融|水溶液|醇溶液)\)")
SUB_DIGITS = {"₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
              "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9"}
SUP_DIGITS = {"⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4",
              "⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9"}
SEPARATORS = ["⇌", "→", "="]  # →/⇌ 优先，避免有机双键 '=' 被误作分隔符


class ParseError(Exception):
    pass


def _read_number(s, i):
    """读取下标/系数：unicode 下标数字、ascii 数字、小数，或符号 n（返回 None）。"""
    if i < len(s) and s[i] == "n":
        return None, i + 1
    buf = ""
    while i < len(s) and (s[i] in SUB_DIGITS or s[i].isdigit() or s[i] == "."):
        buf += SUB_DIGITS.get(s[i], s[i])
        i += 1
    if not buf:
        return Fraction(1), i
    try:
        return Fraction(buf), i
    except (ValueError, ZeroDivisionError):
        raise ParseError(f"数字无法解析: {buf!r}")


def parse_formula(s, elements, i=0, closing=None):
    """递归解析化学式，返回 (原子dict, 符号n项dict, 下一位置)。

    聚合度 n 以符号项记录，使 nC₂H₄ 与 (C₂H₄)n 可比对。
    """
    counts = defaultdict(Fraction)
    symbolic = defaultdict(Fraction)
    n = len(s)
    while i < n:
        ch = s[i]
        if closing and ch == closing:
            return counts, symbolic, i + 1
        if ch in "([":
            close = ")" if ch == "(" else "]"
            sub_c, sub_s, i = parse_formula(s, elements, i + 1, close)
            mult, i = _read_number(s, i)
            if mult is None:  # (C₂H₄)n
                if sub_s:
                    raise ParseError("嵌套符号 n 不支持")
                for el, v in sub_c.items():
                    symbolic[el] += v
            else:
                for el, v in sub_c.items():
                    counts[el] += v * mult
                for el, v in sub_s.items():
                    symbolic[el] += v * mult
        elif ch == "·":  # 结晶水等：·5H₂O / ·H₂O / ·1.5H₂O₂
            i += 1
            coef, i = _read_number(s, i)
            if coef is None:
                raise ParseError("· 后符号系数不支持")
            sub_c, sub_s, i = parse_formula(s, elements, i, closing)
            for el, v in sub_c.items():
                counts[el] += v * coef
            for el, v in sub_s.items():
                symbolic[el] += v * coef
            return counts, symbolic, i
        elif ch.isupper():
            el = ch
            if i + 1 < n and s[i + 1].islower():
                el += s[i + 1]
                i += 1
            i += 1
            if el not in elements:
                raise ParseError(f"未知元素符号: {el}")
            num, i = _read_number(s, i)
            if num is None:
                symbolic[el] += 1
            else:
                counts[el] += num
        elif ch in "=≡-":  # 有机结构式键符号，不影响原子计数
            i += 1
        elif ch in "↑↓":
            i += 1
        else:
            raise ParseError(f"无法解析字符: {ch!r}（位置 {i}，式 {s!r}）")
    if closing:
        raise ParseError(f"括号未闭合: {s!r}")
    return counts, symbolic, i


def parse_species(token, elements):
    """解析单个物种：[系数]化学式[电荷]，返回 (原子dict, 符号dict, 电荷)。"""
    token = token.strip().strip("↑↓")
    if not token:
        raise ParseError("空物种")
    token = STATE_SUFFIX_RE.sub("", token)
    charge = Fraction(0)
    m = re.search(r"([⁰¹²³⁴⁵⁶⁷⁸⁹]*)([⁺⁻])$", token)
    if m:
        mag = int("".join(SUP_DIGITS[c] for c in m.group(1)) or "1")
        charge = Fraction(mag if m.group(2) == "⁺" else -mag)
        token = token[:m.start()]
    m = re.match(r"^(\d*)e$", token)  # 电子，如 e⁻ / 2e⁻
    if m:
        return {}, {}, charge * int(m.group(1) or "1")
    coef = Fraction(1)
    coef_symbolic = False
    m = re.match(r"^(\d+(?:\.\d+)?)(?=[A-Z(\[])", token)
    if m:
        coef = Fraction(m.group(1))
        token = token[m.end():]
    elif re.match(r"^n(?=[A-Z(\[])", token):
        coef_symbolic = True
        token = token[1:]
    counts, symbolic, pos = parse_formula(token, elements)
    if pos != len(token):
        raise ParseError(f"物种尾部残留: {token[pos:]!r}")
    if coef_symbolic:
        if symbolic:
            raise ParseError("系数 n 与下标 n 并存，不支持")
        return {}, dict(counts), charge
    return ({el: v * coef for el, v in counts.items()},
            {el: v * coef for el, v in symbolic.items()},
            charge * coef)


def split_candidates(eq):
    """生成候选拆分 [(left, right, separator, embedded_condition), ...]。

    有机双键 '=' 与等号同形、嵌入条件式产物也可能含双键，故不预设唯一
    分隔符：枚举 ⇌/→/每个 '=' 及「左边 条件 右边」空格式拆分，
    由 check_balance 择优（能配平者优先，其次能解析者）。
    """
    cands = []
    for sep in ("⇌", "→"):
        if sep in eq:
            left, right = eq.split(sep, 1)
            cands.append((left, right, sep, None))
    parts = eq.split()
    if len(parts) >= 3 and not any(s in parts[1:-1] for s in ("=", "→", "⇌")):
        cands.append((parts[0], parts[-1], None, " ".join(parts[1:-1])))
    for i, ch in enumerate(eq):
        if ch == "=":
            cands.append((eq[:i], eq[i + 1:], "=", None))
    return cands


def _try_balance(left, right, elements):
    sides = []
    for side in (left, right):
        atoms = defaultdict(Fraction)
        symbolic = defaultdict(Fraction)
        charge = Fraction(0)
        for token in side.split("+"):
            a, s, q = parse_species(token, elements)
            for el, v in a.items():
                atoms[el] += v
            for el, v in s.items():
                symbolic[el] += v
            charge += q
        sides.append((dict(atoms), dict(symbolic), charge))
    (la, ls, lq), (ra, rs, rq) = sides
    diffs = {}
    for el in sorted(set(la) | set(ra)):
        if la.get(el, 0) != ra.get(el, 0):
            diffs[el] = [str(la.get(el, 0)), str(ra.get(el, 0))]
    for el in sorted(set(ls) | set(rs)):
        if ls.get(el, 0) != rs.get(el, 0):
            diffs[el + "·n"] = [str(ls.get(el, 0)), str(rs.get(el, 0))]
    if lq != rq:
        diffs["电荷"] = [str(lq), str(rq)]
    return diffs


def check_balance(eq, elements):
    cleaned = TRAILING_NOTE_RE.sub("", eq.strip())
    cands = split_candidates(cleaned)
    if not cands:
        return {"status": "unparseable", "detail": "无等号/箭头/条件分隔，疑散文描述",
                "separator": None, "embedded_condition": None}
    first_parseable = None
    first_error = None
    for left, right, sep, embedded in cands:
        try:
            diffs = _try_balance(left, right, elements)
        except ParseError as e:
            if first_error is None:
                first_error = {"status": "unparseable", "detail": str(e),
                               "separator": sep, "embedded_condition": embedded}
            continue
        result = {"status": "unbalanced" if diffs else "balanced",
                  "detail": diffs, "separator": sep,
                  "embedded_condition": embedded}
        if not diffs:
            return result
        if first_parseable is None:
            first_parseable = result
    return first_parseable or first_error


def collect_equations(data):
    entries = []
    for r in data.get("reactions", []):
        entries.append({"source": "reactions", "id": r.get("id", "?"),
                        "equation": r.get("equation", ""),
                        "condition_field": r.get("condition", "")})
    for c in data.get("compounds", []):
        for idx, eq in enumerate(c.get("relatedReactions", [])):
            entries.append({"source": "relatedReactions",
                            "id": f"{c.get('id', '?')}#{idx}",
                            "equation": eq, "condition_field": None})
    return entries


def iter_strings(obj, path=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from iter_strings(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from iter_strings(v, f"{path}[{i}]")
    elif isinstance(obj, str):
        yield path, obj


def validate(data):
    elements = {e["symbol"] for e in data.get("elements", [])}
    entries = collect_equations(data)
    report = {
        "total_equations": len(entries),
        "by_source": dict(Counter(e["source"] for e in entries)),
        "trailing_condition": [],
        "trailing_note": [],
        "embedded_condition": [],
        "embedded_condition_counts": {},
        "separator_counts": {},
        "balanced": 0,
        "unbalanced": [],
        "unparseable": [],
        "delta": {},
        "reactions_condition_field": {},
        "formulas": {},
    }
    sep_counter, emb_counter = Counter(), Counter()
    for e in entries:
        eq = e["equation"]
        if TRAILING_COND_RE.search(eq):
            report["trailing_condition"].append(e)
        m = TRAILING_NOTE_RE.search(eq)
        if m:
            report["trailing_note"].append({**e, "note": m.group(1)})
        res = check_balance(eq, elements)
        sep_counter[res["separator"] or "(无分隔符)"] += 1
        if res["embedded_condition"]:
            emb_counter[res["embedded_condition"]] += 1
            report["embedded_condition"].append(
                {**e, "embedded_condition": res["embedded_condition"]})
        if res["status"] == "balanced":
            report["balanced"] += 1
        elif res["status"] == "unbalanced":
            report["unbalanced"].append({**e, "diff_left_right": res["detail"]})
        else:
            report["unparseable"].append({**e, "reason": res["detail"]})
    report["separator_counts"] = dict(sep_counter)
    report["embedded_condition_counts"] = dict(emb_counter.most_common())

    eq_text = "\n".join(e["equation"] for e in entries)
    all_strings = list(iter_strings(data))
    report["delta"] = {
        "△_in_equations": eq_text.count("△"),
        "Δ_in_equations": eq_text.count("Δ"),
        "△_in_whole_file_strings": sum(s.count("△") for _, s in all_strings),
        "Δ_in_whole_file_strings": sum(s.count("Δ") for _, s in all_strings),
        "note": "△(U+25B3) 为加热符号；Δ(U+0394) 为变化量符号(ΔH 等)，二者不可混用",
    }
    conds = [r.get("condition", "") for r in data.get("reactions", [])]
    report["reactions_condition_field"] = {
        "total": len(conds),
        "nonempty": sum(1 for c in conds if c),
        "contains_加热": sum(1 for c in conds if "加热" in c),
        "contains_高温": sum(1 for c in conds if "高温" in c),
        "contains_点燃": sum(1 for c in conds if "点燃" in c),
        "top": dict(Counter(c for c in conds if c).most_common(8)),
    }
    formulas = data.get("formulas", [])
    slash_hits, frac_count = [], 0
    for f in formulas:
        for path, s in iter_strings(f):
            frac_count += s.count("\\frac")
            if "/" in s:
                slash_hits.append({"id": f.get("id", "?"), "field": path, "text": s})
    report["formulas"] = {
        "total": len(formulas),
        "slash_residue_count": len(slash_hits),
        "slash_hits": slash_hits,
        "frac_count": frac_count,
        "note": "除法须用 \\frac{分子}{分母} 横杠排版，单位用 mol·L⁻¹ 等负指数写法，不用 '/'",
    }
    return report


def print_human(r):
    p = print
    p("=" * 64)
    p("化境 ChemX 方程式规范校验报告（只报告，不改数据）")
    p("=" * 64)
    p(f"方程式总数: {r['total_equations']}  分源: {r['by_source']}")
    p(f"分隔符分布: {r['separator_counts']}")
    p(f"配平通过: {r['balanced']}  未配平: {len(r['unbalanced'])}  "
      f"无法解析(中文命名物种/散文): {len(r['unparseable'])}")
    p()
    p(f"【1】尾随汉字条件标注（加热/高温等在方程式后）: {len(r['trailing_condition'])} 条")
    for e in r["trailing_condition"]:
        p(f"  {e['source']} {e['id']}: {e['equation']}")
    p(f"【2】条件嵌在方程式中间（无等号，靠条件词分隔）: {len(r['embedded_condition'])} 条")
    p(f"     条件词分布: {r['embedded_condition_counts']}")
    for e in r["embedded_condition"][:10]:
        p(f"  {e['id']}: {e['equation']}   [条件: {e['embedded_condition']}]")
    if len(r["embedded_condition"]) > 10:
        p(f"  … 其余 {len(r['embedded_condition']) - 10} 条见 --json 输出")
    p(f"【3】尾随括号汉字注释: {len(r['trailing_note'])} 条")
    for e in r["trailing_note"]:
        p(f"  {e['id']}: {e['equation']}   [注释: {e['note']}]")
    p(f"【4】未配平（原子/电荷不守恒）: {len(r['unbalanced'])} 条")
    for e in r["unbalanced"]:
        p(f"  {e['source']} {e['id']}: {e['equation']}  左右差(左,右)={e['diff_left_right']}")
    p(f"【5】无法解析（不计入未配平）: {len(r['unparseable'])} 条")
    for e in r["unparseable"]:
        p(f"  {e['source']} {e['id']}: {e['equation']}  原因: {e['reason']}")
    p(f"【6】△/Δ 使用: {r['delta']}")
    p(f"     reactions.condition 独立字段: {r['reactions_condition_field']}")
    p(f"【7】formulas 横杠规范: 共 {r['formulas']['total']} 条, "
      f"斜杠残留 {r['formulas']['slash_residue_count']} 处, "
      f"\\frac 使用 {r['formulas']['frac_count']} 处")
    for h in r["formulas"]["slash_hits"]:
        p(f"  {h['id']} {h['field']}: {h['text']}")


def main(argv=None):
    ap = argparse.ArgumentParser(description="化境 ChemX 方程式规范校验（只读）")
    ap.add_argument("path", nargs="?",
                    default=str(Path(__file__).with_name("chem-data.json")),
                    help="chem-data.json 路径（默认同目录）")
    ap.add_argument("--json", action="store_true", help="输出 JSON 报告")
    ap.add_argument("--strict", action="store_true",
                    help="有未配平/尾随条件/公式斜杠时退出码为 1")
    args = ap.parse_args(argv)
    data = json.loads(Path(args.path).read_text(encoding="utf-8"))
    report = validate(data)
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print_human(report)
    if args.strict and (report["unbalanced"] or report["trailing_condition"]
                        or report["formulas"]["slash_residue_count"]):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
