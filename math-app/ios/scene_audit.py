#!/usr/bin/env python3
"""线B 场景专属化审计闸门。

- 数据专题 197 个 id 必须在 MathScenesB* 注册表中逐个有专属场景
  （缺一个即失败，禁止近似映射/通用曲线冒充）。
- 目录经典模型 22 个 kind 场景仍在 MathScene3D.swift。
- 向量不超纲：全文不得出现叉乘/叉积/混合积/行列式字样。
- 四开关/纯模型/双视图接线存在。
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))          # math-app/ios
APP = os.path.join(ROOT, "MathLab")
SHARED = os.path.join(ROOT, "..", "shared", "math-data.json")


def topic_ids():
    with open(SHARED, encoding="utf-8") as fh:
        data = json.load(fh)
    ids = []
    lab = data["functionLab"]
    for key in ["families", "transforms", "derivativeTopics",
                "zeroTopics", "propertiesTopics"]:
        ids += [t["id"] for t in lab[key]]
    ids.append(data["conicSections"]["doubleCone"]["id"])
    ids += [t["id"] for t in data["conicSections"]["curves"]]
    ids += [t["id"] for t in data["conicSections"]["topics"]]
    solid = data["solidGeometry"]
    for key, value in solid.items():
        if isinstance(value, list):
            ids += [t["id"] for t in value]
    ids += [t["id"] for t in data["trigSeqVectorProb"]]
    for group in data["mustKnowModels"]["groups"]:
        ids += [t["id"] for t in group["topics"]]
    return ids


def main():
    scene_files = ["MathScenesB.swift", "MathScenesB2.swift", "MathScenesB3.swift"]
    registered = []
    all_swift = ""
    for name in os.listdir(APP):
        if name.endswith(".swift"):
            with open(os.path.join(APP, name), encoding="utf-8") as fh:
                all_swift += fh.read() + "\n"
    for name in scene_files:
        with open(os.path.join(APP, name), encoding="utf-8") as fh:
            registered += re.findall(r'^\s+d\["([a-z0-9\-]+)"\] = SceneSpec\(',
                                     fh.read(), re.M)
    want = topic_ids()
    missing = sorted(set(want) - set(registered))
    extra = sorted(set(registered) - set(want))
    dupes = sorted({x for x in registered if registered.count(x) > 1})
    print(f"data topics: {len(want)}, registered scenes: {len(registered)}, "
          f"unique: {len(set(registered))}")
    print(f"missing: {missing}")
    print(f"extra: {extra}")
    print(f"duplicates: {dupes}")
    failures = []
    if missing or dupes:
        failures.append("scene registry not 1:1 with data topics")
    if len(want) < 120:
        failures.append("model count below 120")

    forbidden = ["叉乘", "叉积", "混合积", "行列式"]
    hits = [word for word in forbidden if word in all_swift]
    print(f"forbidden vector terms: {hits}")
    if hits:
        failures.append(f"forbidden terms {hits}")

    checks = {
        "four toggles": all(token in all_swift for token in
                            ["showLabels", "showAxes", "showValues", "showGrid"]),
        "pure model": "纯模型" in all_swift,
        "360 camera": "minimumVerticalAngle = -89" in all_swift
                      and "maximumVerticalAngle = 89" in all_swift,
        "dual view 2d": "MathPlot2DView" in all_swift,
        "double cone e": "cos(theta) / cos(alpha)" in all_swift,
        "no generic fallback": "genericCurve(model" not in all_swift
                               and "通用曲线预览" not in all_swift,
        "hidden dashed": "dashed: hidden" in all_swift,
    }
    for name, ok in checks.items():
        print(f"check {name}: {'OK' if ok else 'FAIL'}")
        if not ok:
            failures.append(name)

    # 目录经典模型计数
    with open(os.path.join(APP, "Models.swift"), encoding="utf-8") as fh:
        catalog = re.findall(r'id: "([a-z0-9\-]+)", title:', fh.read())
    print(f"catalog models: {len(catalog)} {catalog}")
    if len(catalog) < 22:
        failures.append("catalog models shrunk")

    if failures:
        print("AUDIT FAIL:", failures)
        return 1
    print(f"AUDIT PASS: {len(set(registered))}/{len(want)} dedicated scenes "
          f"+ {len(catalog)} catalog models")
    return 0


if __name__ == "__main__":
    sys.exit(main())
