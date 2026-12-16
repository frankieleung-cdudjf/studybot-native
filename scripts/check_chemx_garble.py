#!/usr/bin/env python3
"""化境 ChemX 安卓乱码全量扫描（线 E）。

扫描安卓 assets 三份 JSON 的用户可见字符串 + Kotlin 字符串字面量，分类计数：
乱码字符 / LaTeX 残留 / 斜杠分数 / 上下标丢失 / 半角标点混杂 / 内部元字段 /
数字格式异常 / 全角数学符号 / 占位词。

口径：
- \\frac{分子}{分母} 是既定分数标记，由 ChemText 渲染为真横条（横线只覆盖
  分子分母宽度），单列计数、不算硬指标失败；其余 LaTeX 命令算残留。
- 内部字段（id/searchAliases/model3d/schema/生成元信息等）不进用户界面，
  单列计数；calc-topics.json 安卓代码未读取，整文件按内部文件计。
- 退出码：硬指标任一 >0 时为 1（软保留类不计入），便于 CI 闸门。

用法: python3 scripts/check_chemx_garble.py [--samples N] [--json out.json]
"""
import argparse
import collections
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "chem-app/android/app/src/main/assets"
KT_DIR = ROOT / "chem-app/android/app/src/main/java/com/tifen/chem"

# 不进用户界面的字段名（搜索别名/标识/3D 映射/生成元信息/配色等）
INTERNAL_KEYS = {
    "id", "ids", "searchAliases", "aliases", "model3d", "model3dId", "sceneId",
    "priority", "priorityReason", "schema", "schemaVersion", "kind",
    "generatedFrom", "formulaNotation", "renderingNotes", "audit18",
    "logicSpec", "counts", "color", "colorZone", "sourceBase", "source",
    "sources", "script", "themeId", "checkpointTags", "tags", "category",
    "block", "groupCategory", "metallicity", "english", "symbol", "colorHex", "icon",
}
# calc-topics.json 安卓未读取：整文件内部（定性见报告）
INTERNAL_FILES = {"calc-topics.json"}

ELEMENTS = (
    "H|He|Li|Be|B|C|N|O|F|Ne|Na|Mg|Al|Si|P|S|Cl|Ar|K|Ca|Sc|Ti|V|Cr|Mn|"
    "Fe|Co|Ni|Cu|Zn|Ga|Ge|As|Se|Br|Kr|Rb|Sr|Y|Zr|Nb|Mo|Tc|Ru|Rh|Pd|Ag|"
    "Cd|In|Sn|Sb|Te|I|Xe|Cs|Ba|La|Ce|Pr|Nd|Pm|Sm|Eu|Gd|Tb|Dy|Ho|Er|Tm|"
    "Yb|Lu|Hf|Ta|W|Re|Os|Ir|Pt|Au|Hg|Tl|Pb|Bi|Po|At|Rn"
)

PATTERNS = {
    # 硬指标类
    "garble_char": re.compile(r"[�\x00-\x08\x0b\x0c\x0e-\x1f​‌‍﻿-]"),
    "latex_other": re.compile(r"\\(?!frac\{)[a-zA-Z]+|mathrm\{|\d+\^ C(?![A-Za-z])"),
    "subsup_brace": re.compile(r"[_^]\{(?![一-鿿]+\})[^}]*\}"),
    "subsup_bare": re.compile(r"(?<![A-Za-z0-9_])[_^][A-Za-z0-9]|[A-Za-z0-9\)\]][_^][A-Za-z0-9]"),
    # Unicode 无下标字母（b/c/i/y/z/ad/F）保留 _x 标记，ChemText 基线偏移渲染
    "subsup_markup": re.compile(r"_(?:ad|[bciyzfF])(?![A-Za-z0-9])|_\{[一-鿿]+\}"),
    "slash_fraction": re.compile(r"(?<![\w/.])\d+(?:\.\d+)?\s*/\s*\d+(?:\.\d+)?(?![\w/])"),
    "placeholder": re.compile(r"待补充|待完善|TODO|占位符|敬请期待|图示见原卷|Lorem"),
    "internal_phrase": re.compile(r"未刊|未入库|见answer|本小问未|数据表未|lane[A-Z]转录|按常规\d+分估算"),
    "dollar_math": re.compile(r"\$"),
    "ascii_arrow": re.compile(r"-->"),
    "double_eq": re.compile(r"=="),
    "fullwidth_stop": re.compile(r"．"),
    "json_marker": re.compile(r'\{\s*"[A-Za-z_]+"\s*:|\[\s*\{\s*"'),
    "fullwidth_math": re.compile(r"[＋＝＜＞－＿［］═]"),
    "box_placeholder": re.compile(r"□"),
    # 上下标丢失嫌疑（须人工复核样本后定性）
    "formula_plain": re.compile(
        r"(?<![A-Za-z0-9])(?:(?:" + ELEMENTS + r")\d+)(?:(?:" + ELEMENTS + r")\d*)+(?![A-Za-z0-9])"
        r"|(?<![A-Za-z0-9])(?:O2|N2|H2|Cl2|Br2|I2|F2|S8|P4)(?![A-Za-z0-9])"
    ),
    "charge_plain": re.compile(r"(?<![\w+\-])(?:[A-Z][a-z]?\d+|OH|NH4|SO4|CO3|NO3|HCO3|HSO4|PO4|MnO4|Cr2O7)[+-](?![\w+\-=\[])"
                               r"|(?<![\w+\-])(?:[A-Z][a-z]?|OH|H)[+-](?![\w+\-=\[])"
                               r"|\]\d[+-](?![\w+\-=])"),
    # 半角标点与汉字混杂
    "half_punct_cn": re.compile(r"[一-鿿][,;:?!]|[一-鿿]\([^)]*[一-鿿][^)]*\)|[,;:][一-鿿]"),
    # 数字格式
    "sci_e_notation": re.compile(r"(?<![\w#])\d+(?:\.\d+)?[eE][+-]?\d+"),
    "long_decimal": re.compile(r"\d+\.\d{5,}"),
    # 软保留类（单列）
    "frac_markup": re.compile(r"\\frac\{"),
    "unit_slash": re.compile(r"(?:kJ|J|mol|g|kg|L|mL|cm|mm|Pa|kPa|s|min)/"
                             r"(?:mol|L|mL|cm³|cm3|g|kg|s|min|h)\b"),
}

HARD = ["garble_char", "latex_other", "subsup_brace", "subsup_bare",
        "slash_fraction", "placeholder", "internal_phrase", "dollar_math",
        "ascii_arrow", "double_eq", "fullwidth_stop",
        "json_marker", "fullwidth_math",
        "formula_plain", "charge_plain", "half_punct_cn", "sci_e_notation"]
# Kotlin 字面量中的输入格式示例（1.8e-5 / H2SO4 键入提示 / SO4^2- 输入语法）
# 是教用户怎么打字，不是展示排版，软保留，单列不计硬指标。
KT_SOFT = {"dollar_math", "double_eq", "subsup_brace", "sci_e_notation", "formula_plain", "charge_plain", "subsup_bare", "latex_other"}


def walk(obj, path=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from walk(v, f"{path}.{k}")
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from walk(v, f"{path}[{i}]")
    elif isinstance(obj, str):
        yield path, obj


def is_internal(path: str, fname: str, value: str = "") -> bool:
    if fname in INTERNAL_FILES:
        return True
    # questions.type 为 choice/non_choice 枚举，不上屏
    if path.endswith(".type") and value in ("choice", "non_choice"):
        return True
    keys = re.findall(r"\.([A-Za-z_][A-Za-z0-9_]*)", path)
    return any(k in INTERNAL_KEYS for k in keys)


def scan_strings(items, label):
    """items: [(path, text)] -> {cat: (occ, strings, samples)}"""
    out = {}
    for cat, pat in PATTERNS.items():
        occ, nstr, samples = 0, 0, []
        for path, s in items:
            if cat == "formula_plain" and path.endswith(".shellConfig"):
                continue  # 电子层记法 K2 L8 M8 本就是平写，非化学式下标丢失
            hits = pat.findall(s)
            if cat == "subsup_bare":
                hits = [h for h in hits if not re.search(r"_(?:ad|[bciyzF])$", h)
                        and not re.fullmatch(r".?_(?:ad|[bciyzF])", h)]
                # 上面 findall 只返回匹配串本身；_b/_c 等标记不计硬指标
                hits = [h for h in pat.findall(s)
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


def kt_literals():
    items = []
    for f in sorted(KT_DIR.glob("*.kt")):
        text = f.read_text(encoding="utf-8")
        # 去掉注释行，避免把注释里的说明算成可见文案
        lines = [ln for ln in text.splitlines() if not ln.strip().startswith(("//", "*", "/*"))]
        # userFacingText 映射的键是待替换的旧文案（不上屏），只扫值
        lines = [re.sub(r'^\s*"(?:\\.|[^"\\])*"\s+to\s+', ' ', ln) for ln in lines]
        body = "\n".join(lines)
        for m in re.finditer(r'"(?:\\.|[^"\\])*"', body):
            lit = m.group(0)[1:-1]
            if any('一' <= c <= '鿿' for c in lit) or "\\frac" in lit:
                items.append((f.name, lit))
    return items


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--samples", type=int, default=3)
    ap.add_argument("--json", default="")
    args = ap.parse_args()

    report = {}
    hard_total = 0
    for fname in ["chem-data.json", "industrial.json", "calc-topics.json",
                  "chem-questions.json", "exam-analysis.json", "diy-lab.json"]:
        data = json.loads((ASSETS / fname).read_text(encoding="utf-8"))
        all_strs = list(walk(data))
        visible = [(p, s) for p, s in all_strs if not is_internal(p, fname, s)]
        internal = [(p, s) for p, s in all_strs if is_internal(p, fname, s)]
        report[fname] = {
            "visible_strings": len(visible),
            "internal_strings": len(internal),
            "visible": scan_strings(visible, fname),
            "internal": scan_strings(internal, fname),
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

    kt = kt_literals()
    report["kotlin_literals"] = {"visible_strings": len(kt), "visible": scan_strings(kt, "kt")}
    print(f"\n== Kotlin 字符串字面量（含汉字/frac）: {len(kt)} ==")
    for cat in PATTERNS:
        v = report["kotlin_literals"]["visible"][cat]
        tag = "硬" if cat in HARD else "软"
        print(f"  [{tag}] {cat:18s} occ={v['occ']:6d} strings={v['strings']:5d}")
        if cat in HARD and cat not in KT_SOFT:
            hard_total += v["occ"]
        for s in v["samples"][: args.samples]:
            print(f"        {s[:170]}")

    print(f"\n硬指标合计 occ = {hard_total}")
    if args.json:
        Path(args.json).write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"报告写入 {args.json}")
    return 1 if hard_total else 0


if __name__ == "__main__":
    sys.exit(main())
