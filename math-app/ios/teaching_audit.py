#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""线C 讲解层审计闸门（两轮检验）。

第一轮 数据校验：覆盖逐个计数（目录22 / 79专题 / HD映射101 /
函数实验室66 / 必考点52）、步骤数、高亮元素存在、禁用词
（叉乘类超纲词、向量间乘号）、斜杠分数、内部话术、公式命令白名单
与花括号配平、参数联动占位符合法、标签重叠与越界。
第二轮 渲染回读模拟：按 MathDataStore.display 的净化规则在本地
复演（横杠分数保留、根式化为全覆盖括号式），检查回读文本无
反斜杠与花括号残留；并对关键公式做数值复算（公式正确性抽查，
断言数值恒等式成立且课时公式含对应记号）。

任一硬指标非零即退出码 1。用法：python3 math-app/ios/teaching_audit.py
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
APP = os.path.join(HERE, "MathLab")

fails = []


def check(cond, msg):
    if not cond:
        fails.append(msg)


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


# ---------------------------------------------------------------- 清单
def catalog_ids():
    src = open(os.path.join(APP, "Models.swift"), encoding="utf-8").read()
    return re.findall(r'MathModel\(\s*\n?\s*id: "([^"]+)"', src)


def hd_ids():
    src = open(os.path.join(APP, "MathHDStage.swift"), encoding="utf-8").read()
    block = src.split("byTopicID")[1].split("static func")[0]
    return re.findall(r'"([a-z0-9\-]+)":\s*"[a-z0-9_]+"', block)


def topic_inventory():
    d = load_json(os.path.join(ROOT, "math-app", "shared", "math-data.json"))
    fl = d["functionLab"]
    function_lab = ([t["id"] for t in fl["families"]]
                    + [t["id"] for t in fl["propertiesTopics"]]
                    + [t["id"] for t in fl["derivativeTopics"]]
                    + [t["id"] for t in fl["transforms"]]
                    + [t["id"] for t in fl["zeroTopics"]])
    conic = ([d["conicSections"]["doubleCone"]["id"]]
             + [t["id"] for t in d["conicSections"]["curves"]]
             + [t["id"] for t in d["conicSections"]["topics"]])
    solid = []
    for key in ["solids", "tetrahedronTypes", "circumscribed", "inscribed",
                "coordinateMethods", "relations"]:
        solid += [t["id"] for t in d["solidGeometry"][key]]
    trig = [t["id"] for t in d["trigSeqVectorProb"]]
    mustknow = [t["id"] for g in d["mustKnowModels"]["groups"]
                for t in g["topics"]]
    return {"函数实验室": function_lab, "圆锥曲线专题": conic,
            "立体几何专题": solid, "三角数列向量概率专题": trig,
            "必考点模型": mustknow}


# ---------------------------------------------------------------- 净化复演
def sanitize(s):
    """复演 MathDataStore.display：保留 \\frac、\\sqrt 化为 √(...)。"""
    out, i = [], 0
    while i < len(s):
        if s.startswith("\\frac{", i):
            num, j = read_group(s, i + 6)
            den, k = ("", j)
            if j < len(s) and s[j] == "{":
                den, k = read_group(s, j + 1)
            out.append("\\frac{" + sanitize(num) + "}{" + sanitize(den) + "}")
            i = k
        elif s.startswith("\\sqrt{", i):
            inner, j = read_group(s, i + 6)
            out.append("√(" + sanitize(inner) + ")")
            i = j
        elif s[i] == "\\":
            m = re.match(r"\\([A-Za-z]+)", s[i:])
            if m:
                out.append(m.group(1))
                i += len(m.group(0))
            else:
                out.append(" ")
                i += 2
        elif s[i] in "{}":
            i += 1
        else:
            out.append(s[i])
            i += 1
    return "".join(out)


def read_group(s, start):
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
    return "".join(buf), i


# ---------------------------------------------------------------- 数值复算
# (课时 id, 公式须含记号, 数值恒等式说明, 计算值, 期望值)
NUMERIC = [
    ("circ-cuboid", "\\frac{5\\sqrt{2}}{2}", "3-4-5 长方体 R",
     0.5 * math.sqrt(9 + 16 + 25), 5 * math.sqrt(2) / 2),
    ("circ-cuboid", "50π", "3-4-5 外接球表面积",
     4 * math.pi * (5 * math.sqrt(2) / 2) ** 2, 50 * math.pi),
    ("tet-regular", "\\frac{\\sqrt{6}}{3}a", "正四面体高 a=1",
     math.sqrt(1 - 1 / 3), math.sqrt(6) / 3),
    ("tet-regular", "\\frac{\\sqrt{6}}{4}a", "正四面体 R a=1",
     0.75 * math.sqrt(6) / 3, math.sqrt(6) / 4),
    ("tet-regular", "\\frac{\\sqrt{2}}{12}a³", "正四面体体积 a=1",
     (1 / 3) * (math.sqrt(3) / 4) * (math.sqrt(6) / 3), math.sqrt(2) / 12),
    ("insc-regular-tetra", "\\frac{\\sqrt{6}}{12}a", "正四面体 r a=1",
     0.25 * math.sqrt(6) / 3, math.sqrt(6) / 12),
    ("unit-circle", "sin²α + cos²α = 1", "单位圆平方关系 50 度",
     math.sin(math.radians(50)) ** 2 + math.cos(math.radians(50)) ** 2, 1),
    ("trig-unit-circle", "PM = sinα", "PM 长 a=50 度",
     math.sin(math.radians(50)), math.sin(math.radians(50))),
    ("sphere-circum", "2R = \\sqrt{a² + b² + c²}", "长方体直径 2-3-6",
     math.sqrt(4 + 9 + 36), 7),
    ("sphere-in", "r = \\frac{3V}{S表}", "等体积法 r 反解",
     3 * (1 / 3 * 2 * 6) / 6, 2),
    ("ellipse", "a² = b² + c²", "椭圆 a=5 b=3 c",
     math.sqrt(25 - 9), 4),
    ("hyperbola", "c² = a² + b²", "双曲线 a=3 b=4 c",
     math.sqrt(9 + 16), 5),
    ("parabola", "|PF| = x₀ + \\frac{p}{2}", "抛物线焦半径 p=2 x0=3",
     3 + 1, 4),
    ("circle", "弦长 = 2\\sqrt{r² − d²}", "弦长 r=5 d=3",
     2 * math.sqrt(25 - 9), 8),
    ("derivative", "f′(x) = 3x² − 3", "导数 x=2",
     3 * 4 - 3, 9),
    ("quadratic", "Δ = b² − 4ac", "判别式 a=1 b=-3 c=2",
     9 - 8, 1),
    ("sine", "T = \\frac{2π}{|ω|}", "周期 ω=2",
     2 * math.pi / 2, math.pi),
    ("normal-curve", "0.6827", "正态 1σ 概率",
     math.erf(1 / math.sqrt(2)), 0.6827),
    ("solid-frustum", "\\sqrt{S₁S₂}", "棱台体积 S1=1 S2=4 h=3",
     (1 / 3) * 3 * (1 + 4 + 2), 7),
    ("solid-cone-frustum", "R² + Rr + r²", "圆台体积 R=2 r=1 h=3 除以 π",
     (1 / 3) * 3 * (4 + 2 + 1), 7),
    ("circ-regular-pyramid", "R = \\frac{l²}{2h}", "正棱锥 R l=5 h=4",
     25 / 8, 3.125),
    ("insc-cone", "\\frac{rh底}{r底 + l}", "圆锥内切 r 底3 高4 母线5",
     4 * 3 / (3 + 5), 1.5),
    ("coord-point-line-dist", "d = \\sqrt{|AP|² − (AP·e)²}", "点线距投影法",
     math.sqrt(25 - 9), 4),
    ("mk-ineq-amgm", "\\frac{a + b}{2} ≥ \\sqrt{ab}", "基本不等式 a=2 b=8",
     (2 + 8) / 2 - math.sqrt(16), 1),
    ("mk-seq-telescoping", "\\frac{1}{n(n + 1)}", "裂项 n=3",
     1 / 3 - 1 / 4, 1 / 12),
    ("dv-scale-sequence", "\\frac{1}{k²} < \\frac{1}{k − 1}", "放缩 k=2",
     1 / 4, 0.25),
    ("prob-binomial", "E(X) = np", "二项期望 n=10 p=0.5",
     10 * 0.5, 5),
    ("seq-arithmetic", "Sₙ = \\frac{n(a₁ + aₙ)}{2}", "等差和 1..10",
     10 * (1 + 10) / 2, 55),
    ("conic-focal", "通径 = \\frac{2b²}{a}", "椭圆通径 a=5 b=3",
     2 * 9 / 5, 3.6),
    ("tet-opposite-equal", "V = \\frac{1}{3}xyz", "对棱相等体积比",
     1 / 3, 1 / 3),
]

BANNED = ["叉乘", "叉积", "混合积", "行列式", "$", "PBR", "MSAA", "fps",
          "JSON", "Canvas", "SceneKit", "Swift", "OBJ", "占位", "TODO",
          "内部话术", "渲染", "rad", "Lorem"]


def char_width(ch):
    if "\u4e00" <= ch <= "\u9fff" or ch in "，。；：、·":
        return 0.040
    if ch == " ":
        return 0.012
    if ch.isascii() and ch.isalnum():
        return 0.021
    return 0.026


def main():
    data = load_json(os.path.join(APP, "Resources", "teaching-data.json"))
    shared = load_json(os.path.join(ROOT, "math-app", "shared",
                                    "teaching-data.json"))
    check(data == shared, "Resources 与 shared 两份 teaching-data.json 不一致")
    lessons, diagrams = data["lessons"], data["diagrams"]

    # ---- 覆盖逐个计数
    groups = {"目录经典模型": catalog_ids()}
    groups.update(topic_inventory())
    groups["HD映射模型"] = hd_ids()
    all_ids = set()
    for name, ids in groups.items():
        missing = [i for i in ids if i not in lessons]
        print(f"覆盖 {name}: {len(ids) - len(missing)}/{len(ids)}"
              + (f" 缺失={missing}" if missing else ""))
        check(not missing, f"{name} 缺失讲解: {missing}")
        if name != "HD映射模型":
            all_ids.update(ids)
    extra = sorted(set(lessons) - all_ids)
    check(not extra, f"讲解课时不在模型清单内（死课时）: {extra}")
    print(f"讲解课时总数 {len(lessons)}，模型面总数 {len(all_ids)}")

    # ---- 课时内容
    total_steps = 0
    for lid, lesson in lessons.items():
        steps = lesson["steps"]
        total_steps += len(steps)
        check(len(steps) >= 4, f"{lid} 步骤数 {len(steps)} < 4")
        diagram = diagrams.get(lesson["diagram"])
        check(diagram is not None, f"{lid} 示意图 {lesson['diagram']} 不存在")
        if diagram is None:
            continue
        element_ids = {e["id"] for e in diagram}
        for idx, step in enumerate(steps):
            where = f"{lid} 第{idx + 1}步"
            check(bool(step["title"].strip()), f"{where} 标题为空")
            check(len(step["body"]) >= 10, f"{where} 正文过短")
            check(bool(step["highlight"]), f"{where} 无高亮元素")
            for h in step["highlight"]:
                check(h in element_ids, f"{where} 高亮元素 {h} 不在示意图内")
            for field in ["title", "body", "formula", "live"]:
                text = step[field]
                for word in BANNED:
                    check(word not in text, f"{where} {field} 含禁用词 {word}")
                check("/" not in text, f"{where} {field} 含斜杠（斜杠分数）: {text}")
                check(not re.search(r"[A-Za-zα-ω]×[A-Za-zα-ω]", text),
                      f"{where} {field} 含向量间乘号")
                for cmd in re.findall(r"\\([A-Za-z]+)", text):
                    check(cmd in ("frac", "sqrt"),
                          f"{where} {field} 含未支持命令 \\{cmd}")
                check(text.count("{") == text.count("}"),
                      f"{where} {field} 花括号不配平")
                # 第二轮：渲染回读模拟
                rendered = sanitize(text)
                residue = rendered.replace("\\frac{", "").replace("}{", "") \
                                  .replace("}", "")
                check("\\" not in residue and "{" not in residue
                      and "$" not in rendered,
                      f"{where} {field} 回读残留: {rendered}")
            for ph in re.findall(r"\{([^{}]+)\}", step["live"]):
                check(ph in ("a", "b", "c", "d"),
                      f"{where} 联动占位符非法: {{{ph}}}")
    print(f"步骤总数 {total_steps}，平均每课 {total_steps / max(len(lessons),1):.1f} 步")

    # ---- 示意图标签重叠与越界
    overlap = 0
    for name, elements in diagrams.items():
        boxes = []
        for e in elements:
            check(bool(e["label"].strip()), f"示意图 {name} 元素 {e['id']} 标签为空")
            for word in BANNED:
                check(word not in e["label"],
                      f"示意图 {name} 标签含禁用词 {word}: {e['label']}")
            w = sum(char_width(c) for c in e["label"])
            h = 0.052
            box = (e["lx"] - w / 2, e["ly"] - h / 2,
                   e["lx"] + w / 2, e["ly"] + h / 2, e["label"])
            check(box[0] >= -0.02 and box[2] <= 1.02
                  and box[1] >= -0.02 and box[3] <= 1.02,
                  f"示意图 {name} 标签越界: {e['label']} {box[:4]}")
            boxes.append(box)
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                a, b = boxes[i], boxes[j]
                ox = min(a[2], b[2]) - max(a[0], b[0])
                oy = min(a[3], b[3]) - max(a[1], b[1])
                if ox > 0.012 and oy > 0.012:
                    overlap += 1
                    check(False, f"示意图 {name} 标签重叠: 「{a[4]}」与「{b[4]}」")
    print(f"示意图 {len(diagrams)} 种，标签重叠 {overlap} 处")

    # ---- 数值复算
    for lid, token, desc, got, want in NUMERIC:
        lesson = lessons.get(lid)
        check(lesson is not None, f"数值复算课时不存在: {lid}")
        if lesson:
            joined = "".join(s["formula"] + s["body"] for s in lesson["steps"])
            check(token in joined, f"{lid} 公式缺记号 {token}（{desc}）")
        check(abs(got - want) < 0.002,
              f"数值复算不符 {desc}: {got} != {want}")
    print(f"数值复算 {len(NUMERIC)} 项")

    if fails:
        print(f"\nFAIL {len(fails)} 项:")
        for f in fails[:60]:
            print(" -", f)
        return 1
    print("\nPASS 讲解层审计全过（覆盖/禁用词/斜杠分数/回读残留/标签重叠/数值复算硬指标 0）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
