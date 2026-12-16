#!/usr/bin/env python3
"""化境 ChemX 安卓方程式 JSON 外露回归校验。

根因：Data.kt 旧 reactionList 先用 optString 读字符串，org.json 把方程式
结构化数组强转成 JSON 原文后非空短路，界面直接渲染 [{"equation":…}]。

本脚本全量扫描 chem-data.json / industrial.json，按修复后的安卓解析规则
（先数组后单字符串、逐字段 cond/ionic/ionicApplicable/ionicNote/phenomenon）
模拟用户可见文本，硬指标：JSON 特征（[{"equation"、"cond"、"ionicApplicable"
等字段名/引号大括号）出现次数必须为 0；同时静态检查安卓源码关键防线。
用法：python3 scripts/check_chemx_equation_json.py [--json]
退出码 0=全过，1=有外露/防线缺失。
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHEM = ROOT / "chem-app"
ASSETS = CHEM / "android/app/src/main/assets"
SRC = CHEM / "android/app/src/main/java/com/tifen/chem"

JSON_MARKERS = [
    '[{"equation"', '"equation"', '"cond"', '"ionic"', '"ionicApplicable"',
    '"ionicNote"', '"phenomenon"', '"reactionDetails"', '{"', '"}', '":',
]


def visible_equation(item):
    """镜像安卓 CompoundReaction 渲染：方程式 + 条件(等号上下) + 离子式/不适用说明 + 现象。"""
    parts = [item.get("equation", "")]
    cond = item.get("cond") or item.get("condition") or ""
    if cond:
        parts.append(f"[条件:{cond}]")
    if item.get("ionicApplicable") is False:
        parts.append("无离子方程式（" + (item.get("ionicNote") or "非水溶液离子反应") + "）")
    elif item.get("ionic") or item.get("ionicEquation"):
        parts.append("离子：" + (item.get("ionic") or item.get("ionicEquation")))
    note = item.get("phenomenon") or item.get("note") or ""
    if note:
        parts.append(note)
    return " ".join(p for p in parts if p)


def main():
    data = json.loads((ASSETS / "chem-data.json").read_text(encoding="utf-8"))
    industrial = json.loads((ASSETS / "industrial.json").read_text(encoding="utf-8"))

    counts = {}
    visible = []

    exps = data["experiments"]
    exp_eqs = [x for e in exps for x in e.get("equations") or []]
    counts["experiments"] = len(exps)
    counts["experiments_with_equations"] = sum(1 for e in exps if e.get("equations"))
    counts["experiment_equation_items"] = len(exp_eqs)
    visible += [visible_equation(x) for x in exp_eqs]

    cmps = data["compounds"]
    cmp_eqs = [x for c in cmps for x in c.get("reactionDetails") or []]
    counts["compounds"] = len(cmps)
    counts["compounds_with_reaction_details"] = sum(
        1 for c in cmps if c.get("reactionDetails"))
    counts["compound_equation_items"] = len(cmp_eqs)
    visible += [visible_equation(x) for x in cmp_eqs]

    rxns = data["reactions"]
    counts["reactions"] = len(rxns)
    counts["reactions_ionic_applicable"] = sum(1 for r in rxns if r.get("ionicApplicable"))
    counts["reactions_ionic_not_applicable"] = sum(
        1 for r in rxns if r.get("ionicApplicable") is False)
    for r in rxns:
        visible.append(visible_equation({
            "equation": r["equation"], "cond": r.get("cond") or r.get("condition"),
            "ionic": r.get("ionic"), "ionicApplicable": r.get("ionicApplicable"),
            "ionicNote": r.get("ionicNote"), "phenomenon": r.get("phenomenon"),
        }))

    topic_eqs = [x for t in data.get("topics", []) for s in t.get("sections", [])
                 for card in s.get("cards", []) for x in card.get("equations") or []]
    counts["topics"] = len(data.get("topics", []))
    counts["topic_equation_items"] = len(topic_eqs)
    visible += [visible_equation(x) for x in topic_eqs]

    themes = industrial["themes"]
    steps = [s for t in themes for s in t.get("steps", [])]
    counts["industrial_themes"] = len(themes)
    counts["industrial_steps"] = len(steps)
    counts["industrial_steps_with_equation"] = sum(1 for s in steps if s.get("equation"))
    counts["industrial_steps_with_ionic"] = sum(1 for s in steps if s.get("ionicEquation"))
    for s in steps:
        if s.get("equation"):
            visible.append(s["equation"])
        if s.get("ionicEquation"):
            visible.append("离子：" + s["ionicEquation"])
        app = s.get("apparatus")
        if isinstance(app, dict):  # 修复后只取 label/role
            visible.append((app.get("label") or "") + " " + (app.get("role") or ""))

    structured = exp_eqs + cmp_eqs + topic_eqs
    counts["structured_equation_items_total"] = len(structured) + len(rxns)
    counts["structured_with_cond"] = sum(
        1 for x in structured if x.get("cond")) + sum(1 for r in rxns if r.get("cond"))
    counts["structured_ionic_applicable"] = sum(
        1 for x in structured if x.get("ionicApplicable")) + counts["reactions_ionic_applicable"]
    counts["structured_ionic_not_applicable"] = sum(
        1 for x in structured if x.get("ionicApplicable") is False) \
        + counts["reactions_ionic_not_applicable"]

    # 数据自洽：applicable 与 ionic 必须一致（防伪离子式/漏离子式）
    # 仅当数据明确标注 ionicApplicable 时才要求与 ionic 一致；
    # 专题条目未标注（null）但自带 ionic 时安卓按 provided 展示，属正常
    inconsistent = [x for x in structured + rxns
                    if x.get("ionicApplicable") is not None
                    and bool(x.get("ionicApplicable")) != bool(x.get("ionic"))]
    counts["ionic_applicable_inconsistent"] = len(inconsistent)

    leaks = []
    for text in visible:
        for marker in JSON_MARKERS:
            if marker in text:
                leaks.append((marker, text[:120]))
    counts["user_visible_texts_checked"] = len(visible)
    counts["json_marker_leaks"] = len(leaks)

    # 静态防线：源码关键修复点必须存在（防回归到 optString 强转）
    data_kt = (SRC / "Data.kt").read_text(encoding="utf-8")
    industrial_kt = (SRC / "Industrial.kt").read_text(encoding="utf-8")
    equation_kt = (SRC / "Equation.kt").read_text(encoding="utf-8")
    ionic_kt = (SRC / "Ionic.kt").read_text(encoding="utf-8")
    code_only = lambda s: "\n".join(
        ln for ln in s.splitlines()
        if not ln.strip().startswith(("//", "*", "/*")))
    checks = {
        "reactionList先数组后字符串": (
            data_kt.index("val arr = optJSONArray(key)")
            < data_kt.index("val single = s(key)")),
        "s()类型守卫": "is String -> v.trim()" in data_kt,
        "Data.kt无optString强转": "optString" not in code_only(data_kt),
        "Industrial.kt无optString强转": "optString" not in code_only(industrial_kt),
        "解析cond字段": 'optText("cond", "condition"' in data_kt,
        "解析ionic字段": 'optText(\n                                "ionic"' in data_kt
            or '"ionic", "ionicEquation"' in data_kt,
        "解析ionicApplicable": "optBooleanOrNull(\"ionicApplicable\")" in data_kt,
        "化合物reactionDetails": '"reactionDetails", "commonReactions"' in data_kt,
        "专题cards解析": 'optJSONArray("cards")' in data_kt,
        "JSON兜底提取": "extractEquationFromJson" in equation_kt,
        "箭头内条件提取": "—([^—→]" in equation_kt,
        "离子不适用不推导": "applicable == false" in ionic_kt,
        "工业装置对象解析": 'optJSONObject("apparatus")' in industrial_kt,
        "工业离子式字段": "ionicEquation = o.indS" in industrial_kt,
    }
    # 全部 IonicEquationBlock 调用点（除定义/专题互动内置式）须传 applicable
    call_sites = []
    for kt in SRC.glob("*.kt"):
        text = kt.read_text(encoding="utf-8")
        for m in re.finditer(r"IonicEquationBlock\(([^)]*)\)", text, re.S):
            if "fun IonicEquationBlock" in text[max(0, m.start() - 20):m.start() + 20]:
                continue
            call_sites.append((kt.name, "applicable" in m.group(1)))
    counts["ionic_block_call_sites"] = len(call_sites)
    counts["ionic_block_call_sites_with_applicable"] = sum(1 for _, ok in call_sites if ok)

    failed = [k for k, ok in checks.items() if not ok]
    ok = not leaks and not failed and not inconsistent
    result = {"ok": ok, "counts": counts, "source_checks": checks,
              "failed_checks": failed, "leaks_sample": leaks[:10]}
    if "--json" in sys.argv:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        for k, v in counts.items():
            print(f"{k}: {v}")
        for k, v in checks.items():
            print(f"[{'PASS' if v else 'FAIL'}] {k}")
        print("JSON外露硬指标:", counts["json_marker_leaks"], "(必须为0)")
        print("结论:", "PASS" if ok else "FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
