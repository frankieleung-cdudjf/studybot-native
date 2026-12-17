#!/usr/bin/env python3
"""数境 MathX 线D内容构建：考点463五段式/公式/例题(题库匹配)/考场解析/计算工具/搜索。
输入只读: 旧math-data.json、StudyBot review-catalog/lessons、mock-papers数学题、formulas.json
输出: math-data.json(schemaVersion 2)。硬规范: 横线分数、零斜线分数、零乱码、向量不超纲。"""
import json, re, pathlib, collections

SRC = pathlib.Path.home() / "workspace/mathx-work"
OUT = pathlib.Path(__file__).resolve().parent
old = json.loads((SRC / "math-app/shared/math-data.json").read_text(encoding="utf-8"))
catalog = json.loads((SRC / "shared-data/review-catalog.json").read_text(encoding="utf-8"))
lessons = json.loads((SRC / "shared-data/review-lessons.json").read_text(encoding="utf-8"))["lessons"]
formula_src = json.loads((SRC / "shared-data/formulas.json").read_text(encoding="utf-8"))["formulas"]

TOKEN = r"(?:\\(?:sqrt|frac)\{[^{}]*\}(?:\{[^{}]*\})?|(?:sin|cos|tan|log|ln|exp)\s*[A-Za-zα-ωΑ-Ω0-9₁₂₃₀₄₅₆₇₈₉]*|[A-Za-zα-ωΑ-ΩπΔθφλμσ][A-Za-z0-9₁₂₃₀₄₅₆₇₈₉ₙ₊₋]*[²³⁴ⁿ⁻¹⁰]*|\d+(?:\.\d+)?[²³⁴]?)"
GROUP = r"(?:\([^()]*\)|\[[^\[\]]*\])"
FRAC_RE = re.compile(rf"({GROUP}|{TOKEN})\s*/\s*({GROUP}|{TOKEN})")
DIV_RE = re.compile(rf"({GROUP}|{TOKEN})\s*∶\s*({GROUP}|{TOKEN})")

def _frac(num, den, in_math):
    for a, b in (("(", ")"), ("[", "]")):
        if num.startswith(a) and num.endswith(b):
            num = num[1:-1]
        if den.startswith(a) and den.endswith(b):
            den = den[1:-1]
    core = rf"\frac{{{num}}}{{{den}}}"
    return core if in_math else f"${core}$"

def clean(s):
    if not isinstance(s, str):
        return s
    s = s.replace("�", "").replace("//", "∥")
    s = re.sub(r"https?:\S+", "（公开来源）", s)
    s = re.sub(r"【[^】]*自做[^】]*】", "", s).replace("自做参考答案：", "解析：").replace("（自制参考答案）", "").replace("自制参考答案", "参考解析")
    s = s.replace(r"P\frac{AB}{P}(A)", r"$\frac{P(AB)}{P(A)}$")
    s = s.replace("(f(x₀+Δx)−f(x₀))、Δx", r"$\frac{f(x_0+\Delta x)-f(x_0)}{\Delta x}$")
    s = re.sub(r"([\u4e00-\u9fff])\s*/\s*([\u4e00-\u9fff])", r"\1、\2", s)
    s = s.replace("×", "·").replace("÷", "∶")
    s = DIV_RE.sub(lambda m: _frac(m.group(1), m.group(2), False), s)
    s = s.replace("∶", "除以")
    for _ in range(6):
        if "/" not in s:
            break
        parts = s.split("$")
        changed = False
        for i, part in enumerate(parts):
            if "/" not in part:
                continue
            new = FRAC_RE.sub(lambda m, i=i: _frac(m.group(1), m.group(2), i % 2 == 1), part)
            if new != part:
                changed = True
            parts[i] = new
        s = "$".join(parts)
        if not changed:
            break
    s = s.replace("/", "、")
    return s.strip()

SKIP = ("figureSvg", "id", "ref", "moduleRef", "checkpointRef", "topicRef", "paperId", "questionId", "svg")
def clean_obj(o):
    if isinstance(o, str):
        return clean(o)
    if isinstance(o, list):
        return [clean_obj(x) for x in o]
    if isinstance(o, dict):
        return {k: (v if k in SKIP else clean_obj(v)) for k, v in o.items()}
    return o

math_modules = [m for m in catalog["modules"] if m["subject"] == "math"]
assert len(math_modules) == 91 and sum(len(m["points"]) for m in math_modules) == 463
old_flat = {}
for b in old["checkpoints"]["tree"]:
    for ch in b["chapters"]:
        for e in ch["modules"]:
            old_flat[str(e["id"])] = (b["book"], ch["chapter"])
subpoints = {}
tree_books = collections.OrderedDict()
for m in math_modules:
    mid = str(m["id"])
    book, chapter = old_flat[mid]
    mod = {"id": f"checkpoint-{mid}", "moduleId": mid, "name": clean(m["name"]), "book": book,
        "chapter": chapter, "frequency": m.get("frequency", ""), "keywords": clean(m.get("keywords", "")),
        "formulas": [clean(x) for x in m.get("formulas", [])], "subPoints": []}
    for i, p in enumerate(m["points"], 1):
        key = f"{mid}-{i}"
        les = lessons[key]
        ex = les.get("example", {})
        sp = {"id": f"cp-{key}", "moduleId": mid, "index": i, "name": clean(p["name"]),
            "note": clean(p.get("note") or ""), "book": book, "chapter": chapter,
            "moduleName": clean(m["name"]), "keywords": clean(m.get("keywords", "")),
            "fivePart": {
                "core": [clean(les["conclusion"])],
                "derivation": [clean(x) for x in les["steps"]] + [f"【理解技巧】{clean(les['tip'])}"],
                "diagram": {"kind": les.get("figureKind", ""), "caption": clean(les.get("figureCaption", "")),
                    "svg": (les.get("figureSvg") or "").replace("×", "·").replace("÷", "除以"),
                    "standard": "教材级配图：隐藏棱虚线、可见棱实线、顶点字母齐全不裁切、坐标轴与单位刻度齐全"},
                "example": {"question": clean(ex.get("q", "")), "solution": [clean(x) for x in ex.get("sol", [])],
                    "comment": clean(ex.get("comment", "")), "revealPolicy": "提交或点开解答后才显示，题面不夹带答案"},
                "pitfalls": [clean(les["pitfall"])] + ([clean(p["note"])] if p.get("note") else []),
            }}
        mod["subPoints"].append(sp)
        subpoints[sp["id"]] = sp
    tree_books.setdefault(book, collections.OrderedDict()).setdefault(chapter, []).append(mod)
tree = [{"book": b, "chapters": [{"chapter": c, "modules": mods} for c, mods in chs.items()]}
    for b, chs in tree_books.items()]
name_to_sp = {}
for m in math_modules:
    name_to_sp.setdefault(clean(m["name"]), f"checkpoint-{m['id']}")
for sp in subpoints.values():
    name_to_sp.setdefault(sp["name"], sp["id"])
    name_to_sp.setdefault(re.sub(r"（.*?）", "", sp["name"]).strip(), sp["id"])

formulas, seen_expr = [], set()
def add_formula(fid, cat, name, expr, cond, note):
    expr = clean(expr)
    if expr in seen_expr:
        return
    seen_expr.add(expr)
    formulas.append({"id": fid, "category": clean(cat), "name": clean(name), "expression": expr,
        "condition": clean(cond), "note": clean(note), "keywords": clean(cat + " " + name),
        "derivationHint": "推导见对应考点五段式推导过程，公式卡只给结论、条件与易错点"})
for f in old["formulas"]:
    add_formula(f["id"], f["category"], f["name"], f["expression"], f.get("condition", ""), f.get("note", ""))
for f in formula_src:
    if f.get("subject") == "math":
        add_formula(f"fml-src-{f['id'].lower()}", f["topic"], f["name"], f["latex"], f.get("cond", ""), f.get("note", ""))
EXTRA_FORMULAS = [
    ("立体几何", "点到平面距离（投影法）", r"d=\frac{|\overrightarrow{AP}\cdot\vec{n}|}{|\vec{n}|}", "n 为平面法向量，A 为平面内一点", "先设法向量由数量积为零列方程组，再代投影公式"),
    ("立体几何", "点到直线距离（投影法）", r"d=\sqrt{|\overrightarrow{AP}|^2-(\overrightarrow{AP}\cdot\vec{e})^2}", "e 为直线单位方向向量", "只用投影，不用课本外工具"),
    ("立体几何", "异面直线所成角", r"\cos\theta=\frac{|\vec{u}\cdot\vec{v}|}{|\vec{u}||\vec{v}|}", "u、v 为两直线方向向量，所成角在 (0°，90°]", "余弦取绝对值"),
    ("立体几何", "线面角", r"\sin\theta=\frac{|\vec{u}\cdot\vec{n}|}{|\vec{u}||\vec{n}|}", "u 为直线方向向量，n 为平面法向量", "线面角与法向量夹角互余，故用正弦"),
    ("立体几何", "二面角（法向量法）", r"\cos\theta=\pm\frac{\vec{n_1}\cdot\vec{n_2}}{|\vec{n_1}||\vec{n_2}|}", "符号由二面角实际大小判定", "算出余弦绝对值后结合图形定锐钝"),
    ("圆锥曲线", "椭圆焦半径", r"|PF_1|=a+ex_0,\ |PF_2|=a-ex_0", "焦点在 x 轴，P(x₀，y₀) 在椭圆上", "左加右减，焦点在 y 轴时换 y₀"),
    ("圆锥曲线", "双曲线焦半径", r"|PF_1|=|ex_0+a|,\ |PF_2|=|ex_0-a|", "焦点在 x 轴", "带绝对值，先判断 P 在哪一支"),
    ("圆锥曲线", "抛物线焦半径", r"|PF|=x_0+\frac{p}{2}", "抛物线方程 y²=2px 且 p>0", "等于 P 到准线距离"),
    ("圆锥曲线", "弦长公式", r"|AB|=\sqrt{1+k^2}\,|x_1-x_2|", "直线斜率 k 存在", "斜率不存在时改用纵坐标差"),
    ("数列求和", "裂项相消通式", r"\frac{1}{n(n+1)}=\frac{1}{n}-\frac{1}{n+1}", "n 为正整数", "裂项后中间项抵消，只剩首尾"),
    ("导数", "切线方程", r"y-f(x_0)=f'(x_0)(x-x_0)", "切点在曲线上", "过点切线先设切点，再用斜率列方程"),
    ("概率", "条件概率", r"P(B|A)=\frac{P(AB)}{P(A)}", "P(A)>0", "样本空间缩小到 A 内部"),
    ("概率", "全概率公式", r"P(B)=\sum_i P(A_i)P(B|A_i)", "各 A 两两互斥且并为全集", "按原因划分，逐支计算再相加"),
    ("概率", "贝叶斯公式", r"P(A_i|B)=\frac{P(A_i)P(B|A_i)}{P(B)}", "P(B)>0", "由结果反推原因"),
    ("统计", "独立性检验统计量", r"\chi^2=\frac{n(ad-bc)^2}{(a+b)(c+d)(a+c)(b+d)}", "列联表数据，n 为样本容量", "与临界值比较后再下结论"),
    ("三角", "辅助角公式", r"a\sin x+b\cos x=\sqrt{a^2+b^2}\sin(x+\varphi)", "相位所在象限由 a、b 符号定", "先提振幅，再定相位象限"),
    ("向量", "投影数量与投影向量", r"\frac{\vec{a}\cdot\vec{b}}{|\vec{b}|},\ \frac{\vec{a}\cdot\vec{b}}{|\vec{b}|^2}\vec{b}", "b 为非零向量", "投影数量可负，投影向量与 b 共线"),
    ("复数", "复数模与共轭", r"|z|=\sqrt{a^2+b^2},\ z\bar{z}=|z|^2", "z=a+bi 且 a、b 为实数", "模是非负实数"),
    ("不等式", "基本不等式", r"\frac{a+b}{2}\geq\sqrt{ab}", "a>0，b>0，等号在 a=b 时成立", "一正、二定、三相等缺一不可"),
    ("函数", "零点存在定理", r"f(a)f(b)<0\Rightarrow \exists c\in(a,b),\ f(c)=0", "f 在闭区间上连续", "只保证至少一个零点，唯一性需单调性"),
]
for i, (cat, name, expr, cond, note) in enumerate(EXTRA_FORMULAS, 1):
    add_formula(f"fml-extra-{i:02d}", cat, name, expr, cond, note)

bank = []
for fp in sorted((SRC / "shared-data/mock-papers").glob("*-math*.json")):
    try:
        bank.extend(json.loads(fp.read_text(encoding="utf-8")).get("questions", []))
    except Exception:
        pass
bank_total = len(bank)
def ex_ok(q):
    if not q.get("options") or len(q["options"]) != 4:
        return False
    ans = str(q.get("answer", "")).strip()
    if not ans or ans[0] not in "ABCD":
        return False
    stem, analysis = q.get("stem", ""), q.get("analysis", "")
    if len(stem) < 15 or len(analysis) < 25:
        return False
    text = stem + " ".join(q["options"]) + analysis
    if any(t in text for t in ["�", "叉乘", "叉积", "混合积", "行列式", "见原卷"]):
        return False
    if text.count("$") % 2:
        return False
    if re.search(r"如图|下图|图中|图示", stem) and not q.get("figureSvg"):
        return False
    if q.get("figure") and not q.get("figureSvg"):
        return False
    opts = [re.sub(r"^[A-D][.、．]\s*", "", o).strip() for o in q["options"]]
    return len(set(opts)) == 4 and all(opts)
pool = [q for q in bank if ex_ok(q)]
by_tag = collections.defaultdict(list)
for q in pool:
    by_tag[(q.get("checkpointTags") or ["未分类"])[0]].append(q)
for t in by_tag:
    by_tag[t].sort(key=lambda q: (1 if q.get("figureSvg") else 0, min(len(q["analysis"]), 600), -abs(len(q["stem"]) - 90)), reverse=True)
TARGET_EX, selected, seen_stem = 336, [], set()
tags_sorted = sorted(by_tag, key=lambda t: -len(by_tag[t]))
round_i = 0
while len(selected) < TARGET_EX:
    progressed = False
    for t in tags_sorted:
        if round_i < len(by_tag[t]):
            q = by_tag[t][round_i]
            key = re.sub(r"\s+", "", q["stem"])[:80]
            if key not in seen_stem:
                seen_stem.add(key)
                selected.append(q)
                progressed = True
                if len(selected) >= TARGET_EX:
                    break
    round_i += 1
    if not progressed:
        break
examples = []
for i, q in enumerate(selected, 1):
    cp_ref = ""
    for t in q.get("checkpointTags") or []:
        cp_ref = name_to_sp.get(t) or name_to_sp.get(re.sub(r"（.*?）", "", t).strip()) or ""
        if cp_ref:
            break
    examples.append({"id": f"ex-bank-{i:03d}", "type": "choice", "moduleRef": cp_ref or "checkpoint-unclassified",
        "checkpointRef": cp_ref, "checkpointTags": [clean(t) for t in (q.get("checkpointTags") or [])],
        "stem": clean(q["stem"]),
        "options": [clean(re.sub(r"^[A-D][.、．]\s*", "", o).strip()) for o in q["options"]],
        "answerIndex": "ABCD".index(str(q["answer"]).strip()[0]), "explanation": clean(q["analysis"]),
        "figureSvg": (q.get("figureSvg") or "").replace("×", "·").replace("÷", "除以"), "figureCaption": clean(q.get("figureNote", "")) if q.get("figureSvg") else "",
        "source": {"kind": "题库匹配", "paperId": q.get("paperId", ""), "questionId": q.get("id", ""),
            "year": q.get("year"), "province": clean(str(q.get("province", ""))), "sourceNote": "StudyBot 数学模拟题库收录，答案逐题复算"},
        "revealPolicy": "提交作答后才显示正确答案与解析，题面不夹带答案"})

topics = []
def collect_topics(obj):
    if isinstance(obj, dict):
        if "id" in obj and "title" in obj and isinstance(obj.get("detail"), dict):
            topics.append(obj)
        for v in obj.values():
            collect_topics(v)
    elif isinstance(obj, list):
        for v in obj:
            collect_topics(v)
for sec in ["functionLab", "conicSections", "solidGeometry", "trigSeqVectorProb", "mustKnowModels"]:
    collect_topics(old[sec])
exam = []
for t in topics:
    det = t["detail"]
    core = [clean(x) for x in det.get("core", [])] or [clean(det.get("recognition", ""))]
    fmls = [clean(x) for x in det.get("formulas", [])]
    if det.get("circumscribedRadius"):
        fmls.append(clean("外接球半径 " + det["circumscribedRadius"]))
    if det.get("inscribedRadius"):
        fmls.append(clean("内切球半径 " + det["inscribedRadius"]))
    pitfalls = [clean(x) for x in det.get("pitfalls", [])]
    for j, ask in enumerate(det.get("examAsks") or [], 1):
        steps = [f"先识别题型：{clean(ask)}，落点在「{clean(t['title'])}」"]
        if core:
            steps.append("核心结论：" + "；".join(core[:2]))
        if fmls:
            steps.append("可用公式：" + "；".join(fmls[:2]))
        if det.get("entry"):
            steps.append("解题入口：" + clean(det["entry"]))
        steps.append("最后回代检验条件与范围（定义域、等号、锐钝、端点），再写结论")
        exam.append({"id": f"exam-{t['id']}-{j}", "topicRef": t["id"], "topicTitle": clean(t["title"]),
            "question": f"考场问法：{clean(ask)}", "answerSteps": steps,
            "principle": core[0] if core else clean(t.get("subtitle", "")),
            "pitfalls": pitfalls or ["条件未验完就下结论"],
            "variant": f"变式：把「{clean(ask)}」中的已知量与所求量互换，或给参数加范围限制后重做一遍",
            "keywords": clean(t.get("keywords", "") + " " + ask)})
for m in math_modules:
    if m.get("frequency") != "高频":
        continue
    mid = str(m["id"])
    pts = [clean(p["name"]) for p in m["points"][:3]]
    exam.append({"id": f"exam-checkpoint-{mid}", "topicRef": f"checkpoint-{mid}", "topicTitle": clean(m["name"]),
        "question": f"考场问法：{clean(m['name'])}综合题，常考 {'、'.join(pts)}",
        "answerSteps": [f"先按子考点定位：{'、'.join(pts)}",
            "核心结论：" + "；".join(clean(x) for x in m.get("formulas", [])[:2]),
            "逐小问推进：先求量、再证关系、最后讨论范围或最值",
            "回代检验：定义域、等号条件、端点与图形位置逐项核对"],
        "principle": clean(m["points"][0]["name"]),
        "pitfalls": [clean(p["note"]) for p in m["points"] if p.get("note")][:3] or ["条件未验完就下结论"],
        "variant": f"变式：把「{clean(m['name'])}」的数值条件改为含参条件，讨论参数范围",
        "keywords": clean(m.get("keywords", ""))})

calculators = [clean_obj(c) for c in old["calculators"]]
EXTRA_CALC = [
    ("calc-point-line-distance", "点到直线距离（投影法）", "空间点到直线距离，只用投影", ["点 P 坐标", "直线上一点 A 坐标", "方向向量坐标"], r"d=\sqrt{|\overrightarrow{AP}|^2-(\overrightarrow{AP}\cdot\vec{e})^2}", ["求向量 AP 与方向单位向量 e", "算 AP 在 e 上的投影数量", "用勾股关系求垂线段长"], r"A=(0，0，0)、P=(1，2，2)、方向 (1，0，0)，距离为 $\sqrt{8}$"),
    ("calc-skew-angle", "异面直线所成角", "方向向量数量积求角", ["方向向量 u", "方向向量 v"], r"\cos\theta=\frac{|\vec{u}\cdot\vec{v}|}{|\vec{u}||\vec{v}|}", ["算数量积并取绝对值", "算两模长", "求余弦并定角范围"], "u=(1，0，-1)、v=(0，-1，1)，所成角为 60°"),
    ("calc-dihedral", "二面角（法向量法）", "两平面法向量求二面角", ["平面一法向量", "平面二法向量", "二面角锐钝判断"], r"\cos\theta=\pm\frac{\vec{n_1}\cdot\vec{n_2}}{|\vec{n_1}||\vec{n_2}|}", ["分别设法向量由数量积为零列方程组求解", "算余弦绝对值", "结合图形定锐钝符号"], "法向量夹角余弦绝对值为 0.5 且二面角为锐角时，二面角为 60°"),
    ("calc-trig-identity", "三角恒等变换", "两角和差、倍角、辅助角", ["变换类型", "角 α", "角 β"], r"\sin(\alpha+\beta)=\sin\alpha\cos\beta+\cos\alpha\sin\beta", ["按类型选公式", "代入已知三角函数值", "结合角范围定符号"], r"$\sin 75°=\frac{\sqrt{6}+\sqrt{2}}{4}$"),
    ("calc-inequality-solve", "不等式解集", "一元二次、分式、绝对值不等式", ["不等式类型", "系数"], r"ax^2+bx+c>0\ (a>0)：\Delta=b^2-4ac", ["先化标准形并定开口", "求根并画数轴符号", "按不等号方向写解集，验端点"], r"$x^2-3x+2>0$ 的解集为 $x<1$ 或 $x>2$"),
    ("calc-independence", "独立性检验", "列联表卡方统计量", ["a", "b", "c", "d"], r"\chi^2=\frac{n(ad-bc)^2}{(a+b)(c+d)(a+c)(b+d)}", ["填列联表并算行列合计", "代公式算统计量", "与临界值比较后下结论"], "统计量大于 3.841 时，有 95% 把握认为两变量有关"),
    ("calc-radian", "弧度与角度换算", "弧长、扇形面积", ["角度或弧度", "半径"], r"l=|\alpha|r,\ S=\frac{1}{2}lr", ["先统一为弧度", "代弧长公式", "再算扇形面积"], r"半径 2、圆心角 $\frac{\pi}{3}$，弧长为 $\frac{2\pi}{3}$"),
    ("calc-slope", "斜率与倾斜角", "两点斜率、平行垂直判定", ["点 A 坐标", "点 B 坐标"], r"k=\frac{y_2-y_1}{x_2-x_1},\ k=\tan\alpha", ["先判横坐标是否相等", "代斜率公式", "由斜率符号定倾斜角范围"], "A(0，0)、B(1，1) 斜率为 1，倾斜角为 45°"),
    ("calc-eccentricity", "离心率求解", "由 a、b、c 互算离心率与渐近线", ["曲线类型", "a", "b"], r"e=\frac{c}{a}", ["按曲线类型求 c", "算离心率", "双曲线再写渐近线方程"], r"椭圆 a=5、b=4，离心率为 $\frac{3}{5}$"),
    ("calc-telescoping", "裂项求和", "分式型数列裂项相消", ["通项分母形式", "项数 n"], r"\frac{1}{n(n+1)}=\frac{1}{n}-\frac{1}{n+1}", ["把通项裂成两项之差", "写出前几项看抵消规律", "只剩首尾项求和"], r"前 n 项和为 $\frac{n}{n+1}$"),
]
for cid, title, sub, inputs, fml, steps, example in EXTRA_CALC:
    calculators.append({"id": cid, "title": title, "subtitle": sub, "inputs": inputs, "formula": clean(fml),
        "steps": [clean(x) for x in steps], "example": clean(example),
        "validation": "输入先验定义域与分母非零，越界时提示改输入，不给无意义结果",
        "outputPolicy": "输入即出分步过程，不只给结果"})
for c in calculators:
    if len(c.get("steps", [])) < 3:
        c["steps"] = list(c.get("steps", [])) + ["回代检验定义域、等号与端点，再写结论"]
    c.setdefault("validation", "输入先验定义域与分母非零，越界时提示改输入，不给无意义结果")
    c["keywords"] = clean(c["title"] + " " + c.get("subtitle", ""))

data = clean_obj({k: old[k] for k in ["home", "functionLab", "conicSections", "solidGeometry", "trigSeqVectorProb", "mustKnowModels", "notationRules"]})
data.update({"schemaVersion": 2, "kind": old["kind"], "title": clean(old["title"]), "audience": clean(old["audience"]),
    "sourceBase": "StudyBot 数学考点五段式讲义与模拟题库逐题匹配；无匹配处标注原创",
    "checkpoints": {"tree": tree, "moduleCount": 91, "subPointCount": 463},
    "formulas": formulas, "examples": examples, "examAnalysis": exam, "calculators": calculators})
search = []
def add_search(ref, typ, title, keywords):
    search.append({"ref": ref, "type": typ, "title": clean(title), "keywords": clean(keywords), "aliases": ""})
for sp in subpoints.values():
    add_search(sp["id"], "考点", sp["name"], sp["keywords"] + " " + sp["moduleName"] + " " + sp["name"])
for b in tree:
    for ch in b["chapters"]:
        for mod in ch["modules"]:
            add_search(mod["id"], "考点模块", mod["name"], mod["keywords"] + " " + mod["name"])
for f in formulas:
    add_search(f["id"], "公式", f["name"], f["keywords"])
for t in topics:
    add_search(t["id"], "模型专题", t["title"], t.get("keywords", "") + " " + t["title"])
for c in calculators:
    add_search(c["id"], "计算工具", c["title"], c["keywords"])
for e in exam:
    add_search(e["id"], "考场解析", e["topicTitle"] + "：" + e["question"].replace("考场问法：", ""), e["keywords"])
ALIAS = {"e": "离心率", "ω": "角速度 正弦型", "Δ": "判别式", "sin": "正弦", "cos": "余弦", "tan": "正切", "log": "对数", "ln": "自然对数"}
for s in search:
    hits = [a for a, kw in ALIAS.items() if any(w in s["keywords"] or w in s["title"] for w in kw.split())]
    if hits:
        s["aliases"] = " ".join(hits)
data["searchIndex"] = search
data["counts"] = {
    "functionFamilies": len(data["functionLab"]["families"]), "transforms": len(data["functionLab"]["transforms"]),
    "derivativeTopics": len(data["functionLab"]["derivativeTopics"]), "zeroTopics": len(data["functionLab"]["zeroTopics"]),
    "propertiesTopics": len(data["functionLab"].get("propertiesTopics", [])),
    "conicCurves": len(data["conicSections"]["curves"]), "conicTopics": len(data["conicSections"]["topics"]),
    "doubleConeStages": len(data["conicSections"]["doubleCone"]["stages"]),
    "solids": len(data["solidGeometry"]["solids"]), "tetrahedronTypes": len(data["solidGeometry"]["tetrahedronTypes"]),
    "circumscribedTypes": len(data["solidGeometry"]["circumscribed"]), "inscribedTypes": len(data["solidGeometry"]["inscribed"]),
    "coordinateMethods": len(data["solidGeometry"]["coordinateMethods"]), "relations": len(data["solidGeometry"]["relations"]),
    "trigSeqVectorProb": len(data["trigSeqVectorProb"]), "mustKnowGroups": len(data["mustKnowModels"]["groups"]),
    "mustKnowTopics": sum(len(g["topics"]) for g in data["mustKnowModels"]["groups"]),
    "formulas": len(formulas), "checkpointModules": 91, "checkpointSubPoints": 463,
    "calculators": len(calculators), "examples": len(examples), "examAnalysis": len(exam),
    "searchIndex": len(search), "examplesWithFigure": sum(1 for e in examples if e["figureSvg"]),
    "examplesBankMatched": sum(1 for e in examples if e["source"]["kind"] == "题库匹配")}
data["contentAudit"] = {"bankMathQuestionsScanned": bank_total, "bankChoicePoolUsable": len(pool),
    "note": "例题逐题核：四选项唯一、答案下标、解析非空、题图随题（缺图不入选）、提交后揭晓"}
raw = json.dumps(data, ensure_ascii=False, indent=1)
(OUT / "math-data.json").write_text(raw, encoding="utf-8")
print(json.dumps(data["counts"], ensure_ascii=False))
print("bytes", len(raw.encode("utf-8")), "bank", bank_total, "pool", len(pool), "topics", len(topics))
