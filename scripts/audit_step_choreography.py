#!/usr/bin/env python3
"""覆盖审计(自动化演出线): 编排表 ↔ chem-data ↔ Swift 枚举 ↔ 工程注册 四方对账。"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHEM = ROOT / "chem-app/ios/ChemLab"
doc = json.loads((CHEM / "Resources/step-choreography.json")
                 .read_text(encoding="utf-8"))
data = json.loads((CHEM / "Resources/chem-data.json")
                  .read_text(encoding="utf-8"))
engine = (CHEM / "StepAnimationEngine.swift").read_text(encoding="utf-8")
pbx = (ROOT / "chem-app/ios/ChemLab.xcodeproj/project.pbxproj") \
    .read_text(encoding="utf-8")

errors = []
exps, src = doc["experiments"], data["experiments"]
if len(exps) != 111 or len(src) != 111:
    errors.append(f"实验数 {len(exps)}/{len(src)} != 111")
src_by_id = {e["id"]: e for e in src}
total = mapped_eq = observe = phen_none = 0
cat = Counter()
for e in exps:
    s = src_by_id.get(e["id"])
    if s is None:
        errors.append(f"{e['id']} 不在 chem-data")
        continue
    if len(e["steps"]) != len(s["steps"]):
        errors.append(f"{e['id']} 步数 {len(e['steps'])} != {len(s['steps'])}")
    cat[e["category"]] += 1
    for i, st in enumerate(e["steps"]):
        total += 1
        if st["text"] != s["steps"][i]:
            errors.append(f"{e['id']}#{i} 步骤原文不一致")
        if not st["action"] or st["duration"] <= 0 or not st["caption"]:
            errors.append(f"{e['id']}#{i} 编排字段缺失")
        if st["equationIndex"] >= 0:
            mapped_eq += 1
            if st["equationIndex"] >= len(s.get("equations", [])):
                errors.append(f"{e['id']}#{i} 方程式下标越界")
        if st["action"] == "observeCompare":
            observe += 1
        if st["phenomenon"] == "none":
            phen_none += 1

def enum_cases(name):
    out, inside = [], False
    for line in engine.splitlines():
        if line.startswith("enum " + name):
            inside = True
            continue
        if inside:
            stripped = line.split("//")[0].strip()
            if stripped.startswith("case "):
                out += [c.strip().split()[0]
                        for c in stripped[5:].split(",") if c.strip()]
            elif stripped:
                break
    return set(out)

for name, key in [("StepActionKind", "action"),
                  ("StepPhenomenonKind", "phenomenon"),
                  ("StepAutomationKind", "automation")]:
    cases = enum_cases(name)
    used = {st[key] for e in exps for st in e["steps"]}
    if used - cases:
        errors.append(f"{name} 缺枚举: {sorted(used - cases)}")
    print(f"{name}: 枚举 {len(cases)} / 编排表使用 {len(used)}")

for f in ["StepAnimationEngine.swift", "StepAnimationAutomation.swift",
          "StepAnimationActions.swift", "StepAnimationPlayer.swift",
          "step-choreography.json"]:
    if pbx.count(f) < 1:
        errors.append(f"{f} 未注册进 pbxproj")
    if not (CHEM / f).exists() and not (CHEM / "Resources" / f).exists():
        errors.append(f"{f} 文件缺失")

print(f"实验 {len(exps)}/111 · 步骤 {total} · 已编排 {total} · "
      f"方程式对应 {mapped_eq} · 观察步 {observe} · 无现象步 {phen_none}")
print("分类:", dict(cat))

# 大手清零: 步骤动画代码/编排表/生成器禁残留手部演出词(用户拖拽手势不在此列)
forbidden = ["StepAnimationHand", "HandGripKind", "handSegments", "gripTube",
             "gripBeaker", "pinchDropper", "gripRod", "matchGrip",
             "switchGrip", "手套", "形象手", "手持", "手扶", "一手", "手指",
             "五指", "fingerCurl"]
scan = {f: (CHEM / f).read_text(encoding="utf-8") for f in
        ["StepAnimationEngine.swift", "StepAnimationAutomation.swift",
         "StepAnimationActions.swift", "StepAnimationPlayer.swift"]}
scan["step-choreography.json"] = (CHEM / "Resources/step-choreography.json") \
    .read_text(encoding="utf-8")
scan["gen_step_choreography.py"] = (ROOT / "scripts/gen_step_choreography.py") \
    .read_text(encoding="utf-8")
for f, text in scan.items():
    for w in forbidden:
        if w in text:
            errors.append(f"大手残留 {f}: {w}")
print("自动化分布:", dict(Counter(
    st["automation"] for e in exps for st in e["steps"])))
print("次动作总数:", sum(len(st["secondary"]) for e in exps for st in e["steps"]))
print("动作使用:", dict(Counter(
    st["action"] for e in exps for st in e["steps"]).most_common()))
if errors:
    print("FAIL"); [print(" -", e) for e in errors]; sys.exit(1)
print("AUDIT PASS")
