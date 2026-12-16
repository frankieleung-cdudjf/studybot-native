#!/usr/bin/env python3
"""化境 ChemX iOS 用户可见文字扫描（四道闸门第 2 关，可复跑）。

与安卓版 scripts/check_chemx_garble.py 同口径，iOS 适配：
- 扫描 chem-app/ios/ChemLab/Resources/*.json 的用户可见字符串字段
  （chem-data / industrial / calc-topics / exam-analysis / diy-lab，
   iOS 均实际读取；calc-topics 在 iOS 上屏，不按内部文件计）。
- 扫描 chem-app/ios/ChemLab/*.swift 中含汉字 / \\frac / .json 的字符串字面量
  （注释先剥离；字符串插值 \\(...) 折叠为占位符，不扫插值表达式本身）。
- 附带元素数据完整性计数（118 元素 massText/排布/电负性/电离能/半径等
  缺失数），只报告、不计硬指标：null 本身合法，界面须显示「无可靠数据」
  而非空白/0，该项靠截图关核对。

口径：
- \\frac{分子}{分母} 是既定分数标记，由 Theme.swift 横杠分数组件渲染，
  单列软计数、不算硬指标失败；其余 LaTeX 命令算残留。
- 内部字段（id/搜索别名/3D 映射/生成元信息/配色等）不进用户界面，单列计数。
  注意 symbol/english/category/block 等在 iOS 周期表详情上屏，按可见计
  （与安卓版 internal 名单不同，勿直接照抄）。
- Swift 字面量中的输入格式示例（H2SO4 键入提示、SO4^2- 输入语法、
  1.8e-5 示例）是教用户怎么打字，不是展示排版，相关类别对 Swift
  字面量单列软保留；JSON 数据无此豁免。
- shellConfig 电子层记法（K2 L8 M14 N2）本就是平写，不算下标丢失。
- 退出码：硬指标任一 occ > 0 时为 1，便于 CI 闸门。

用法:
  python3 check_chemx_ios_visible_text.py [--root <repo根>] [--samples N]
                                          [--json out.json]
  --root 缺省为脚本上两级（放入仓库 scripts/ 后即仓库根）；
  在仓库外运行时用 --root 指向 studybot-native checkout。
"""
import argparse
import json
import re
import sys
from pathlib import Path

# 不进用户界面的字段名（标识/搜索别名/3D 映射/生成元信息/配色等）
INTERNAL_KEYS = {
    "id", "ids", "searchAliases", "aliases", "model3d", "model3dId", "sceneId",
    "priority", "priorityReason", "schema", "schemaVersion",
    "generatedFrom", "formulaNotation", "renderingNotes", "audit18",
    "logicSpec", "counts", "color", "colorZone", "source", "sources",
    "script", "themeId", "checkpointTags", "tags", "colorHex", "icon",
    "sourceBase", "substanceId", "substanceIds", "sourceRef",
    "sourceType", "figureSVG", "generatedBy", "action", "secondary",
    "phenomenon", "grip", "equationIndex", "template", "scenePhenomenon",
    "image", "images", "figure", "figures", "asset", "assets",
}

RESOURCE_JSONS = ["chem-data.json", "industrial.json", "calc-topics.json",
                  "exam-analysis.json", "diy-lab.json",
                  "substance-examples.json", "step-choreography.json"]

ELEMENTS = (
    "H|He|Li|Be|B|C|N|O|F|Ne|Na|Mg|Al|Si|P|S|Cl|Ar|K|Ca|Sc|Ti|V|Cr|Mn|"
    "Fe|Co|Ni|Cu|Zn|Ga|Ge|As|Se|Br|Kr|Rb|Sr|Y|Zr|Nb|Mo|Tc|Ru|Rh|Pd|Ag|"
    "Cd|In|Sn|Sb|Te|I|Xe|Cs|Ba|La|Ce|Pr|Nd|Pm|Sm|Eu|Gd|Tb|Dy|Ho|Er|Tm|"
    "Yb|Lu|Hf|Ta|W|Re|Os|Ir|Pt|Au|Hg|Tl|Pb|Bi|Po|At|Rn"
)

PATTERNS = {
    # 硬指标类
    "garble_char": re.compile(r"[�\x00-\x08\x0b\x0c\x0e-\x1f​‌‍﻿-]"),
    "html_entity": re.compile(r"&(?:amp|lt|gt|quot|apos|nbsp|#\d+|#x[0-9a-fA-F]+);"),
    "latex_other": re.compile(r"\\(?!frac\{)[a-zA-Z]+|mathrm\{|\d+\^ C(?![A-Za-z])"),
    "subsup_brace": re.compile(r"[_^]\{(?![一-鿿]+\})[^}]*\}"),
    "subsup_bare": re.compile(r"(?<![A-Za-z0-9_])[_^][A-Za-z0-9]|[A-Za-z0-9\)\]][_^][A-Za-z0-9]"),
    # Unicode 无下标字母（b/c/i/y/z/ad/F）保留 _x 标记，基线偏移渲染
    "subsup_markup": re.compile(r"_(?:ad|[bciyzfF])(?![A-Za-z0-9])|_\{[一-鿿]+\}"),
    "slash_fraction": re.compile(r"(?<![\w/.])\d+(?:\.\d+)?\s*/\s*\d+(?:\.\d+)?(?![\w/])"),
    "placeholder": re.compile(
        r"待补充|待完善|待带入|TODO|FIXME|占位符|敬请期待|图示见原卷|见原卷|"
        r"Lorem|未实现|暂缺|数据缺失|内容缺失"),
    "internal_phrase": re.compile(
        r"未刊|未入库|见answer|本小问未|数据表未|lane[A-Z]转录|按常规\d+分估算|"
        r"内部备注|内部话术|提示词|子任务|兜底生成|内置兜底|自动合并|带入后"),
    # 用户界面里出现数据文件名 = 内部实现外露（如 industrial.json 带入后…）
    "json_filename": re.compile(r"[A-Za-z][\w\-]*\.json\b"),
    "dollar_math": re.compile(r"\$"),
    "ascii_arrow": re.compile(r"-->"),
    "double_eq": re.compile(r"=="),
    "fullwidth_stop": re.compile(r"．"),
    "json_marker": re.compile(r'\{\s*"[A-Za-z_]+"\s*:|\[\s*\{\s*"'),
    "fullwidth_math": re.compile(r"[＋＝＜＞－＿［］═]"),
    "box_placeholder": re.compile(r"□"),
    # 分值小数尾巴（100.000 分 / 3.00000 / 浮点转储式超长小数）。
    # 滴定有效数字（0.1000、5.000 g、0.02000 mol·L⁻¹）与相对原子质量
    # （55.845）合法，不命中——只抓分值语境与 ≥6 位小数。
    "score_decimal": re.compile(
        r"\d+\.0{3,}\s*分|(?:分值|满分|得分|总分)[^\d]{0,4}\d+\.\d{3,}"
        r"|\d+\.\d{8,}|%\.\d{3,}f"),
    # 上下标丢失嫌疑（须人工复核样本后定性）
    "formula_plain": re.compile(
        r"(?<![A-Za-z0-9])(?:(?:" + ELEMENTS + r")\d+)(?:(?:" + ELEMENTS + r")\d*)+(?![A-Za-z0-9])"
        r"|(?<![A-Za-z0-9])(?:O2|N2|H2|Cl2|Br2|I2|F2|S8|P4)(?![A-Za-z0-9])"
    ),
    "charge_plain": re.compile(
        r"(?<![\w+\-])(?:[A-Z][a-z]?\d+|OH|NH4|SO4|CO3|NO3|HCO3|HSO4|PO4|MnO4|Cr2O7)[+-](?![\w+\-=\[])"
        r"|(?<![\w+\-])(?:[A-Z][a-z]?|OH|H)[+-](?![\w+\-=\[])"
        r"|\]\d[+-](?![\w+\-])"),
    # 电子排布平写（3d6 4s2 应为 3d⁶4s²）；限定主量子数+spdf+电子数整词
    "config_plain": re.compile(r"(?<![A-Za-z0-9])[1-7][spdf]\d{1,2}(?![A-Za-z0-9⁰¹²³⁴⁵⁶⁷⁸⁹])"),
    # 半角标点与汉字混杂
    "half_punct_cn": re.compile(r"[一-鿿][,;:?!]|[一-鿿]\([^)]*[一-鿿][^)]*\)|[,;:][一-鿿]"),
    # 数字格式
    "sci_e_notation": re.compile(r"(?<![\w#])\d+(?:\.\d+)?[eE][+-]?\d+"),
    # 软保留类（单列）
    "frac_markup": re.compile(r"\\frac\{"),
    "unit_slash": re.compile(r"(?:kJ|J|mol|g|kg|L|mL|cm|mm|Pa|kPa|s|min)/"
                             r"(?:mol|L|mL|cm³|cm3|g|kg|s|min|h)\b"),
}

HARD = ["garble_char", "html_entity", "latex_other", "subsup_brace",
        "subsup_bare", "slash_fraction", "placeholder", "internal_phrase",
        "json_filename", "dollar_math", "ascii_arrow", "double_eq",
        "fullwidth_stop", "json_marker", "fullwidth_math",
        "score_decimal", "formula_plain", "charge_plain", "config_plain",
        "half_punct_cn", "sci_e_notation"]
# Swift 字面量中的输入格式示例（键入提示/输入语法/数值示例）软保留，
# 与安卓版 KT_SOFT 同口径；json_filename/internal_phrase 不豁免——
# 文件名与内部话术出现在字面量里就是会上屏。
SWIFT_SOFT = {"dollar_math", "double_eq", "subsup_brace", "sci_e_notation",
              "formula_plain", "charge_plain", "subsup_bare", "latex_other",
              "config_plain"}


def walk(obj, path=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from walk(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from walk(v, f"{path}[{i}]")
    elif isinstance(obj, str):
        yield path, obj


def is_internal(path: str, value: str = "") -> bool:
    if path.endswith(".type") and value in ("choice", "non_choice"):
        return True
    keys = re.findall(r"\.([A-Za-z_][A-Za-z0-9_]*)", path)
    return any(k in INTERNAL_KEYS for k in keys)


def scan_strings(items):
    """items: [(path, text)] -> {cat: {occ, strings, samples}}"""
    out = {}
    for cat, pat in PATTERNS.items():
        occ, nstr, samples = 0, 0, []
        for path, s in items:
            if cat == "formula_plain" and path.endswith(".shellConfig"):
                continue  # 电子层记法 K2 L8 M14 本就是平写
            hits = pat.findall(s)
            if cat == "subsup_bare":
                hits = [h for h in hits
                        if not re.search(r"_(?:b|c|i|y|z|f|F|a)$", h)]
            if hits:
                occ += len(hits)
                nstr += 1
                if len(samples) < 6:
                    m = pat.search(s)
                    a = max(0, m.start() - 30)
                    samples.append(f"{path} :: …{s[a:m.end()+30]}…")
        out[cat] = {"occ": occ, "strings": nstr, "samples": samples}
    return out


def strip_swift_comments(text: str) -> str:
    """剥离 // 与 /* */ 注释（尊重字符串字面量，避免误删 URL 等）。"""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c == '"':  # 字符串原样保留（含多行 """）
            if text.startswith('"""', i):
                j = text.find('"""', i + 3)
                j = n if j < 0 else j + 3
            else:
                j = i + 1
                while j < n:
                    if text[j] == "\\":
                        j += 2
                        continue
                    if text[j] == '"' or text[j] == "\n":
                        break
                    j += 1
                j = min(j + 1, n)
            out.append(text[i:j])
            i = j
        elif text.startswith("//", i):
            j = text.find("\n", i)
            i = n if j < 0 else j
        elif text.startswith("/*", i):
            depth, j = 1, i + 2
            while j < n and depth:
                if text.startswith("/*", j):
                    depth += 1
                    j += 2
                elif text.startswith("*/", j):
                    depth -= 1
                    j += 2
                else:
                    j += 1
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)


def _fold_interpolations(lit: str) -> str:
    """把 \\(...) 插值（含嵌套括号/嵌套字符串）折叠为 ·，
    并把 \\n \\t \\" 等转义还原，避免误报 LaTeX 残留。"""
    out, i, n = [], 0, len(lit)
    while i < n:
        if lit.startswith("\\(", i):
            depth, j = 1, i + 2
            while j < n and depth:
                if lit[j] == '"':
                    j += 1
                    while j < n and lit[j] != '"':
                        j += 2 if lit[j] == "\\" else 1
                elif lit[j] == "(":
                    depth += 1
                elif lit[j] == ")":
                    depth -= 1
                j += 1
            out.append("·")
            i = j
        elif lit[i] == "\\" and i + 1 < n and lit[i + 1] in 'nt"\\0r':
            out.append({"n": "\n", "t": "\t", '"': '"',
                        "\\": "\\", "0": "", "r": ""}[lit[i + 1]])
            i += 2
        else:
            out.append(lit[i])
            i += 1
    return "".join(out)


def swift_literals(swift_dir: Path):
    """含汉字 / \\frac / .json 的字符串字面量；插值折叠为 ·。"""
    items = []
    for f in sorted(swift_dir.glob("*.swift")):
        body = strip_swift_comments(f.read_text(encoding="utf-8"))
        for m in re.finditer(r'"""(?:.|\n)*?"""|"(?:\\.|[^"\\\n])*"', body):
            lit = m.group(0)
            lit = lit[3:-3] if lit.startswith('"""') else lit[1:-1]
            lit = _fold_interpolations(lit)
            if (any("一" <= c <= "鿿" for c in lit)
                    or "\\frac" in lit or ".json" in lit):
                line = body.count("\n", 0, m.start()) + 1
                items.append((f"{f.name}:{line}", lit))
    return items


def element_completeness(root: Path):
    """118 元素字段完整性（报告项，不计硬指标）。"""
    p = root / "chem-app/shared/chem-data.json"
    if not p.exists():
        p = root / "chem-app/ios/ChemLab/Resources/chem-data.json"
    els = json.loads(p.read_text(encoding="utf-8"))["elements"]
    fields = ["massText", "electronConfig", "valenceConfig", "shellConfig",
              "electronegativity", "firstIonizationEnergyKJ", "atomicRadiusPm",
              "oxidationStates", "properties"]
    out = {"elements": len(els),
           "z_unique": len({e["z"] for e in els})}
    for fld in fields:
        missing = [e["z"] for e in els
                   if e.get(fld) is None or e.get(fld) == ""]
        out[fld] = {"present": len(els) - len(missing), "missing_z": missing}
    bad_shell = [e["z"] for e in els
                 if sum(int(x) for x in re.findall(r"[KLMNOPQ](\d+)",
                                                   e.get("shellConfig", "")))
                 != e["z"]]
    out["shellConfig_sum_ne_z"] = bad_shell
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="",
                    help="studybot-native 仓库根；缺省为脚本上两级")
    ap.add_argument("--samples", type=int, default=3)
    ap.add_argument("--json", default="")
    args = ap.parse_args()
    root = (Path(args.root).resolve() if args.root
            else Path(__file__).resolve().parent.parent)
    res_dir = root / "chem-app/ios/ChemLab/Resources"
    swift_dir = root / "chem-app/ios/ChemLab"
    if not res_dir.is_dir():
        print(f"找不到 {res_dir}，请用 --root 指向仓库根", file=sys.stderr)
        return 2

    report, hard_total = {}, 0
    for fname in RESOURCE_JSONS:
        fpath = res_dir / fname
        if not fpath.exists():
            print(f"\n== {fname}: 缺失（跳过，须在出包报告中说明）==")
            report[fname] = {"missing_file": True}
            continue
        data = json.loads(fpath.read_text(encoding="utf-8"))
        all_strs = list(walk(data))
        visible = [(p, s) for p, s in all_strs if not is_internal(p, s)]
        internal = [(p, s) for p, s in all_strs if is_internal(p, s)]
        report[fname] = {
            "visible_strings": len(visible),
            "internal_strings": len(internal),
            "visible": scan_strings(visible),
            "internal": scan_strings(internal),
        }
        print(f"\n== {fname}: 可见字符串 {len(visible)} / 内部字符串 {len(internal)} ==")
        for cat in PATTERNS:
            v = report[fname]["visible"][cat]
            i = report[fname]["internal"][cat]
            tag = "硬" if cat in HARD else "软"
            print(f"  [{tag}] {cat:18s} 可见 occ={v['occ']:6d} strings={v['strings']:5d}"
                  f" | 内部 occ={i['occ']:6d}")
            if cat in HARD:
                hard_total += v["occ"]
            for s in v["samples"][: args.samples]:
                print(f"        {s[:170]}")

    sw = swift_literals(swift_dir)
    report["swift_literals"] = {"visible_strings": len(sw),
                                "visible": scan_strings(sw)}
    print(f"\n== Swift 字符串字面量（含汉字/frac/.json）: {len(sw)} ==")
    for cat in PATTERNS:
        v = report["swift_literals"]["visible"][cat]
        soft = cat not in HARD or cat in SWIFT_SOFT
        print(f"  [{'软' if soft else '硬'}] {cat:18s} occ={v['occ']:6d} strings={v['strings']:5d}")
        if cat in HARD and cat not in SWIFT_SOFT:
            hard_total += v["occ"]
        for s in v["samples"][: args.samples]:
            print(f"        {s[:170]}")

    comp = element_completeness(root)
    report["element_completeness"] = comp
    print(f"\n== 元素数据完整性: {comp['elements']} 元素 / Z 唯一 {comp['z_unique']} ==")
    for fld, v in comp.items():
        if isinstance(v, dict):
            print(f"  {fld:26s} present={v['present']:3d} missing={len(v['missing_z'])}"
                  f" {v['missing_z'][:20]}")
    print(f"  shellConfig 层和≠Z: {comp['shellConfig_sum_ne_z']}")

    print(f"\n硬指标合计 occ = {hard_total}（目标 0）")
    if args.json:
        Path(args.json).write_text(
            json.dumps(report, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"报告写入 {args.json}")
    return 1 if hard_total else 0


if __name__ == "__main__":
    sys.exit(main())
