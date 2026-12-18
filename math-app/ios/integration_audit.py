#!/usr/bin/env python3
"""数境 MathX 四线集成闸门审计（Gate2 文字 / Gate3 题图 / 计数）。

硬指标必须为 0：禁用向量词、斜线分数（数字/数字）、内部占位话术、
分值小数尾巴。计数：79 专题接线、29 滑杆、HD 映射、129 资产、
考点/公式/例题/考场/工具/搜索、步骤/DIY。
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(ROOT, "MathLab")
SHARED = os.path.join(ROOT, "..", "shared", "math-data.json")


def main():
    failures = []
    swift = ""
    for name in sorted(os.listdir(APP)):
        if name.endswith(".swift"):
            with open(os.path.join(APP, name), encoding="utf-8") as fh:
                swift += fh.read() + "\n"
    with open(SHARED, encoding="utf-8") as fh:
        data = json.load(fh)
    raw = json.dumps(data, ensure_ascii=False)

    # Gate2 文字硬指标
    forbidden = ["叉乘", "叉积", "混合积", "行列式"]
    hits = {w: swift.count(w) + raw.count(w) for w in forbidden}
    print("forbidden vector terms:", hits)
    if any(hits.values()):
        failures.append("forbidden vector terms")
    # 斜线分数：数字/数字（排除日期与路径类由数据净化保证；此处全量扫）
    slash = re.findall(r"(?<![\w/])\d+\s*/\s*\d+(?![\w/])", raw)
    print("slash fractions in data:", len(slash), slash[:10])
    if slash:
        failures.append("slash fractions in data")
    placeholders = ["图示见原卷", "暂无专属场景（未注册", "TODO", "占位句",
                    "内部备注", "自做题", "批次"]
    ph = {w: raw.count(w) for w in placeholders}
    print("placeholders in data:", ph)
    if any(ph.values()):
        failures.append("placeholders in data")
    visible = re.sub(r"<svg.*?</svg>", "", raw)
    score_tail = re.findall(r"(?<![\d.])\d+\.000(?![\d])", visible)
    print("score decimal tails:", len(score_tail))
    if score_tail:
        failures.append("score decimal tails")

    # 计数
    counts = data.get("counts", {})
    print("counts:", counts)
    expect = {"checkpointSubPoints": 463, "formulas": 127,
              "examAnalysis": 386, "calculators": 28}
    for key, want in expect.items():
        if counts.get(key) != want:
            failures.append(f"count {key}={counts.get(key)} want {want}")
    # 线E题库扩充后例题/搜索为下限指标（940 例题、2185 索引量级）
    if counts.get("examples", 0) < 900:
        failures.append(f"count examples={counts.get('examples')} want >=900")
    if counts.get("searchIndex", 0) < 2000:
        failures.append(
            f"count searchIndex={counts.get('searchIndex')} want >=2000")
    if counts.get("exampleCheckpointCoverage") != 463:
        failures.append("example checkpoint coverage != 463")
    if "$" in raw:
        failures.append("dollar residue in data")

    conic = 1 + len(data["conicSections"]["curves"]) \
        + len(data["conicSections"]["topics"])
    solid = sum(len(v) for v in data["solidGeometry"].values()
                if isinstance(v, list))
    trig = len(data["trigSeqVectorProb"])
    print(f"extra topics: conic={conic} solid={solid} trig={trig} "
          f"total={conic + solid + trig}")
    if conic + solid + trig != 79:
        failures.append("extra topics != 79")
    no_params = []
    for key in ("circumscribed", "inscribed", "coordinateMethods",
                "relations"):
        for topic in data["solidGeometry"][key]:
            if not (topic.get("model") or {}).get("params"):
                no_params.append(topic["id"])
    print(f"no-params topics (slider synthesized in decode): "
          f"{len(no_params)}")
    if len(no_params) != 29:
        failures.append("no-params != 29")
    if "几何体缩放" not in swift or "topicGroups" not in swift:
        failures.append("79-topic wiring missing in Swift")

    # Gate3 例题题图对应
    examples = data.get("examples", [])
    with_fig = [e for e in examples if e.get("figureSvg")]
    mentions_fig = [e for e in examples
                    if any(w in (e.get("stem") or "")
                           for w in ("如图", "图示", "下图", "图中"))
                    and not e.get("figureSvg")]
    print(f"examples={len(examples)} withFigure={len(with_fig)} "
          f"mentionsFigureButMissing={len(mentions_fig)}")
    if mentions_fig:
        failures.append("examples mention figure but missing svg")

    # HD 资产与映射
    assets = os.path.join(APP, "Resources", "MathXAssets")
    objs = []
    pngs = []
    for dirpath, _dirs, files in os.walk(assets):
        for f in files:
            if f.endswith(".obj"):
                objs.append(f)
            if f.endswith(".png"):
                pngs.append(f)
    print(f"HD assets: obj={len(objs)} png={len(pngs)}")
    if len(objs) != 129 or len(pngs) != 537:
        failures.append("HD asset count mismatch")
    if os.path.isdir(os.path.join(APP, "Resources", "Models3D")) or \
            os.path.isdir(os.path.join(APP, "Resources", "Textures3D")):
        failures.append("old Models3D/Textures3D still present")
    mapping = re.findall(r'"([a-z0-9\-]+)":\s*"([a-z0-9_]+)"',
                         open(os.path.join(APP, "MathHDStage.swift"),
                              encoding="utf-8").read())
    model_names = set(re.findall(r'"([a-z0-9_]+)"',
                                 swift.split("modelNames")[1][:2000])) \
        if "modelNames" in swift else set()
    bad = [(k, v) for k, v in mapping if v + ".obj" not in objs]
    print(f"HD mapping entries={len(mapping)} badTargets={bad}")
    if bad:
        failures.append("HD mapping bad targets")
    if "MathHD.modelNode" not in swift or "MathHDHallView" not in swift:
        failures.append("HD modelNode not wired to stage")

    # 步骤/DIY/外观/帧率
    checks = {
        "step entry": "StepDIYCompactEntry" in swift,
        "appearance 3-way": all(w in swift for w in
                                ("跟随系统", "浅色", "深色",
                                 "preferredColorScheme")),
        "fps cap 60": "min(fpsCap, 60)" in swift and "120 fps" not in swift,
        "content store": "MathContentStore" in swift,
    }
    for name, ok in checks.items():
        print(f"check {name}: {'OK' if ok else 'FAIL'}")
        if not ok:
            failures.append(name)

    if failures:
        print("INTEGRATION AUDIT FAIL:", failures)
        return 1
    print("INTEGRATION AUDIT PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
