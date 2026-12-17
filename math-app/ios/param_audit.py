#!/usr/bin/env python3
"""参数实时/DIY数值输入/弧度 闸门（整改线D）。

校验不变量（任一失败 exit 1，CI 拦截）：
1) Slider 只允许出现在 ParamControls.swift（统一数值输入层）；
2) FunctionLabView 不得再有弧度->度数误换算（44.98 rad 根因）；
3) 角度读数不得再出现 fmt(...) rad 裸小数（须 AngleFormat 特殊角）；
4) 详情页舞台+Dock 固定、全屏浮层 Dock、DIY 数值实验台均接线；
5) 覆盖计数：JSON 参数按单位分类，角度参数特殊角档位非空。
"""
import json
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(ROOT, "MathLab")
failures = []


def read(name):
    with open(os.path.join(APP, name), encoding="utf-8") as f:
        return f.read()


def classify(name, meaning, lo, hi):
    """与 ParamControls.swift ParamDescriptor.classify 同逻辑。"""
    text = name + meaning
    if "指数" in meaning or "角频率" in meaning:
        return "plain"
    if "弧度" in meaning or "初相" in meaning:
        return "radian"
    if "（度）" in text or "度数" in text:
        return "degree"
    if (name[:1] in "θαβφ" or "倾角" in text or "夹角" in text
            or "转角" in text):
        return "radian" if hi <= 6.5 else "degree"
    if name in ("A", "B", "C") and "角" in meaning and hi >= 90:
        return "degree"
    if name == "x" and lo <= -3.14 and 3.14 <= hi <= 3.2:
        return "radian"
    if name == "t" and abs(hi - 6.283) < 0.01 and "动点" in meaning:
        return "radian"
    return "plain"


def special_count(unit, lo, hi):
    if unit == "radian":
        step = math.pi / 12
        return int(math.floor((hi + 0.001) / step)) \
            - int(math.ceil((lo - 0.001) / step)) + 1
    if unit == "degree":
        return int(math.floor((hi + 0.001) / 15)) \
            - int(math.ceil((lo - 0.001) / 15)) + 1
    return 0


# 1) Slider 唯一出处
for fname in sorted(os.listdir(APP)):
    if fname.endswith(".swift") and fname != "ParamControls.swift":
        if "Slider(" in read(fname):
            failures.append(f"裸 Slider 出现在 {fname}（须走 ParamValueEditor）")

# 2) 44.98 rad 根因不得复活
lab = read("FunctionLabView.swift")
if "180 / Double.pi" in lab or "180/Double.pi" in lab:
    failures.append("FunctionLabView 仍有弧度->度数换算（44.98 rad 根因）")

# 3) 裸 rad 小数读数
for fname in ("MathScene3D.swift", "MathScenesB.swift",
              "MathScenesB2.swift", "MathScenesB3.swift"):
    if re.search(r"fmt\(p\.[abc]\)\) rad", read(fname)):
        failures.append(f"{fname} 仍有裸 rad 小数读数")

# 4) 接线检查
checks = [
    ("MathPlot2D.swift", "floating: true", "全屏参数浮层"),
    ("MathPlot2D.swift", "ParamDock(descriptors:", "舞台下方 Dock"),
    ("ModelsView.swift", "descriptors: descriptors", "目录模型详情 Dock"),
    ("FunctionLabView.swift", "descriptors: descriptors",
     "专题详情 Dock"),
    ("FunctionLabView.swift", "ProgressSceneSection", "变换/零点 Dock"),
    ("DIYBench.swift", "DIYNumericBench", "DIY 数值实验台"),
    ("StepPerformance.swift", "ParamValueEditor(", "步骤演出数值输入"),
    ("MathHDStage.swift", "ParamValueEditor(", "高清缩放数值输入"),
    ("ParamControls.swift", "特殊角", "特殊角档位"),
    ("ParamControls.swift", "自由", "自由模式"),
]
for fname, needle, label in checks:
    if needle not in read(fname):
        failures.append(f"接线缺失：{label}（{fname} 无 {needle}）")

# 5) 覆盖计数
data_path = os.path.join(ROOT, "..", "shared", "math-data.json")
with open(data_path, encoding="utf-8") as f:
    data = json.load(f)

topics = {}


def walk(obj):
    if isinstance(obj, dict):
        if "id" in obj and isinstance(obj.get("model"), dict):
            topics.setdefault(obj["id"], obj)
        for v in obj.values():
            walk(v)
    elif isinstance(obj, list):
        for v in obj:
            walk(v)


walk(data)
counts = {"plain": 0, "radian": 0, "degree": 0}
angle_params = []
for topic in topics.values():
    for param in (topic.get("model") or {}).get("params") or []:
        unit = classify(param["name"], param.get("meaning", ""),
                        param["min"], param["max"])
        counts[unit] += 1
        if unit != "plain":
            angle_params.append((topic["id"], param["name"], unit,
                                 param["min"], param["max"]))
            if special_count(unit, param["min"], param["max"]) < 2:
                failures.append(
                    f"角度参数特殊角档位不足：{topic['id']} {param['name']}")

lab_data = data.get("functionLab") or {}
progress_topics = len(lab_data.get("transforms") or []) \
    + len(lab_data.get("zeroTopics") or [])
# 与 MathDataRoot 解码分组同口径统计专题总数与无 params 专题
# （后者在解码时合成缩放参数 a，同样进 ParamDock）
def _list(x):
    return x if isinstance(x, list) else []


_group_topics = []
_fl = data.get("functionLab") or {}
for _k in ("families", "propertiesTopics", "derivativeTopics"):
    _group_topics += _list(_fl.get(_k))
for _g in (data.get("mustKnowModels") or {}).get("groups") or []:
    _group_topics += _list(_g.get("topics"))
_conic = data.get("conicSections") or {}
if isinstance(_conic.get("doubleCone"), dict):
    _group_topics.append(_conic["doubleCone"])
_group_topics += _list(_conic.get("curves")) + _list(_conic.get("topics"))
_solid = data.get("solidGeometry") or {}
for _k in ("solids", "tetrahedronTypes", "circumscribed", "inscribed",
           "coordinateMethods", "relations"):
    _group_topics += _list(_solid.get(_k))
_group_topics += _list(data.get("trigSeqVectorProb"))
no_param_topics = sum(
    1 for t in _group_topics
    if not (t.get("model") or {}).get("params"))
print(f"group topics={len(_group_topics)}")

models_src = read("Models.swift")
catalog_specs = re.findall(
    r'spec\("(\w+)", "([^"]+)", (-?[\d.]+), (-?[\d.]+)', models_src)
catalog_counts = {"plain": 0, "radian": 0, "degree": 0}
for _key, label, lo, hi in catalog_specs:
    catalog_counts[classify(label, label, float(lo), float(hi))] += 1

diy_tasks = len(re.findall(r'task\("diy-', read("DIYBench.swift")))

print(f"JSON topics={len(topics)} params={sum(counts.values())} "
      f"plain={counts['plain']} radian={counts['radian']} "
      f"degree={counts['degree']}")
print(f"angle params ({len(angle_params)}):")
for tid, name, unit, lo, hi in angle_params:
    print(f"  {tid} {name} {unit} [{lo}, {hi}] "
          f"specials={special_count(unit, lo, hi)}")
print(f"no-param topics (synthesized scale slider)={no_param_topics}")
print(f"transform+zero progress topics={progress_topics}")
print(f"catalog models paramSpecs={len(catalog_specs)} "
      f"plain={catalog_counts['plain']} radian={catalog_counts['radian']} "
      f"degree={catalog_counts['degree']}")
print(f"DIY tasks with numeric bench={diy_tasks}")

# 特殊角标签抽查（与 AngleFormat.piFraction 同算法）
def pi_fraction(k):
    if k == 0:
        return "0"
    sign = "-" if k < 0 else ""
    g = math.gcd(abs(k), 12)
    num, den = abs(k) // g, 12 // g
    if den == 1:
        return f"{sign}π" if num == 1 else f"{sign}{num}π"
    return (f"{sign}\\frac{{π}}{{{den}}}" if num == 1
            else f"{sign}\\frac{{{num}π}}{{{den}}}")

expected = {0: "0", 1: "\\frac{π}{12}", 2: "\\frac{π}{6}",
            3: "\\frac{π}{4}", 4: "\\frac{π}{3}",
            5: "\\frac{5π}{12}", 6: "\\frac{π}{2}",
            9: "\\frac{3π}{4}", 12: "π", 24: "2π",
            -6: "-\\frac{π}{2}"}
for k, want in expected.items():
    got = pi_fraction(k)
    if got != want:
        failures.append(f"piFraction({k})={got} != {want}")
print("special angle labels ok:", ", ".join(
    f"{k * 15}°={pi_fraction(k)}" for k in (1, 3, 5, 9, 12)))

if failures:
    print("PARAM AUDIT FAILURES:")
    for failure in failures:
        print(" -", failure)
    sys.exit(1)
print("param audit passed")
