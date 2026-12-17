#!/usr/bin/env python3
"""数境 MathX 内容层校验（线D）：463五段式逐个计数、公式横线分数、例题真相关、
考场解析、计算工具、搜索直达、向量不超纲、零斜线分数零乱码。errors 非空即失败。"""
import json, os, re, sys, collections
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "math-data.json")
raw = open(P, encoding="utf-8").read()
d = json.loads(raw)
errors = []

def strings(o, path=""):
    if isinstance(o, str):
        yield path, o
    elif isinstance(o, dict):
        for k, v in o.items():
            yield from strings(v, path + "/" + k)
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from strings(v, f"{path}[{i}]")

# 硬规范：禁用词/乘除号/乱码（SVG 内部坐标斜杠除外，文字仍查禁用词）
for tok in ["叉乘", "叉积", "混合积", "行列式", "×", "÷", "�", "图示见原卷", "见原卷", "TODO"]:
    if tok in raw:
        errors.append(f"禁用/乱码 {tok} x{raw.count(tok)}")
slash = [(p, s[:100]) for p, s in strings(d)
         if "/" in s and not p.endswith(("/svg", "/figureSvg", "/id", "/ref", "/moduleRef",
                                         "/checkpointRef", "/topicRef", "/paperId", "/questionId"))]
if slash:
    errors.append(f"斜线残留 {len(slash)} 处: {slash[:6]}")
# 线E×B集成硬指标：用户可见 $ = 0，只许 MathText 能渲染的
# \\frac / \\sqrt / \\overrightarrow 三种标记；上下标转 Unicode。
for p, s in strings(d):
    if p.endswith(("/svg", "/figureSvg")):
        continue
    if "$" in s:
        errors.append(f"$ 残留 {p}: {s[:80]}")
        break
    bad_cmd = [c for c in re.findall(r"\\([a-zA-Z]+)", s)
               if c not in ("frac", "sqrt", "overrightarrow")]
    if bad_cmd:
        errors.append(f"LaTeX 命令残留 {bad_cmd[:3]} {p}: {s[:80]}")
        break
    # ^{..} / _{..} 由 MathText 小字升降排版（N^{*}、S_{直观}、
    # log_c 等），裸 ^x / _x 才是残留
    residue = re.sub(r"[\^_]\{[^{}]*\}", "", s)
    if "^" in residue or "_" in residue:
        errors.append(f"上下标残留 {p}: {s[:80]}")
        break

# 考点 463 五段式逐个
flat = [e for b in d["checkpoints"]["tree"] for ch in b["chapters"] for e in ch["modules"]]
subs = [sp for e in flat for sp in e["subPoints"]]
if len(flat) != 91:
    errors.append(f"考点模块 {len(flat)} != 91")
if len(subs) != 463:
    errors.append(f"二级考点 {len(subs)} != 463")
for sp in subs:
    fp = sp["fivePart"]
    if not fp["core"] or not any(fp["core"]):
        errors.append(f"五段式核心缺失 {sp['id']}")
    if len(fp["derivation"]) < 2 or not any("理解技巧" in x for x in fp["derivation"]):
        errors.append(f"五段式推导缺失 {sp['id']}")
    if not fp["diagram"]["svg"] or "<svg" not in fp["diagram"]["svg"] or not fp["diagram"]["caption"]:
        errors.append(f"五段式图示缺失 {sp['id']}")
    if not fp["example"]["question"] or not fp["example"]["solution"]:
        errors.append(f"五段式例题缺失 {sp['id']}")
    if not fp["pitfalls"]:
        errors.append(f"五段式易错缺失 {sp['id']}")

# 公式 120+
if len(d["formulas"]) < 120:
    errors.append(f"公式 {len(d['formulas'])} < 120")
for f in d["formulas"]:
    if f["expression"].count("{") != f["expression"].count("}"):
        errors.append(f"公式花括号不配平 {f['id']}")
    if not f["condition"] or not f["note"]:
        errors.append(f"公式缺条件/注记 {f['id']}")

# 例题 300+ 真相关
sp_ids = {sp["id"] for sp in subs}
if len(d["examples"]) < 900:
    errors.append(f"例题 {len(d['examples'])} < 900")
stems = set()
for ex in d["examples"]:
    if len(ex["options"]) != 4 or len(set(ex["options"])) != 4 or not (0 <= ex["answerIndex"] < 4):
        errors.append(f"例题选项/答案异常 {ex['id']}")
    idx = ex.get("answerIndices") or []
    if not idx or any(not (0 <= i < 4) for i in idx) \
            or len(set(idx)) != len(idx) or idx[0] != ex["answerIndex"]:
        errors.append(f"例题多选答案下标异常 {ex['id']}")
    if not ex["explanation"] or not ex["checkpointTags"]:
        errors.append(f"例题缺解析/标签 {ex['id']}")
    if ex["source"]["kind"] not in ("高考真题", "原创", "模拟题"):
        errors.append(f"例题来源未标注 {ex['id']}: {ex['source']['kind']}")
    if ex["source"]["kind"] in ("高考真题", "模拟题") \
            and not ex["source"]["questionId"]:
        errors.append(f"例题题库匹配无题号 {ex['id']}")
    if re.search(r"如图|下图|图中|图示", ex["stem"]) and not ex["figureSvg"]:
        errors.append(f"例题题图缺失 {ex['id']}")
    if "提交" not in ex["revealPolicy"]:
        errors.append(f"例题揭晓策略缺失 {ex['id']}")
    key = re.sub(r"[\s，。；：、,.!?？()（）]+", "", ex["stem"]) \
        + "|" + "|".join(sorted(ex["options"]))
    if key in stems:
        errors.append(f"例题真重复 {ex['id']}")
    stems.add(key)
# 考点覆盖：463 二级考点每考点至少一题（标签或主考点）
covered = set()
for ex in d["examples"]:
    if ex["checkpointRef"] in sp_ids:
        covered.add(ex["checkpointRef"])
    for t in ex["checkpointTags"]:
        for sp in subs:
            if sp["name"] == t:
                covered.add(sp["id"])
if len(covered) != 463:
    errors.append(f"例题考点覆盖 {len(covered)} != 463")

# 考场解析 240+ / 计算工具 18+
if len(d["examAnalysis"]) < 240:
    errors.append(f"考场解析 {len(d['examAnalysis'])} < 240")
for e in d["examAnalysis"]:
    if len(e["answerSteps"]) < 3 or not e["principle"] or not e["pitfalls"] or not e["variant"]:
        errors.append(f"考场解析不完整 {e['id']}")
        break
if len(d["calculators"]) < 18:
    errors.append(f"计算工具 {len(d['calculators'])} < 18")
for c in d["calculators"]:
    if not c["inputs"] or not c["formula"] or len(c["steps"]) < 3 or not c["example"]:
        errors.append(f"计算工具不完整 {c['id']}")

# 搜索：引用存在 + 关键词直达实测
all_ids = set(re.findall(r'"id":\s*"([^"]+)"', raw))
for s in d["searchIndex"]:
    if s["ref"] not in all_ids:
        errors.append(f"搜索引用不存在 {s['ref']}")
        break
def search(q):
    return [s for s in d["searchIndex"] if q in s["title"] or q in s["keywords"] or q in s["aliases"].split()]
for q in ["导数", "导函数", "切线", "单调性", "极值", "隐零点", "函数",
          "圆锥", "外接球", "内切球", "二面角", "数列", "概率", "向量",
          "三角", "不等式", "复数", "集合", "统计", "立体几何",
          "离心率", "正弦型", "裂项", "e", "ω", "Δ", "sin"]:
    if not search(q):
        errors.append(f"搜索无结果 {q}")
# 导数同义词必须能搜到考点、模型专题与例题三类
for q in ["导数", "导函数", "切线", "极值", "隐零点"]:
    types = {s["type"] for s in search(q)}
    for need in ["考点", "模型专题", "例题"]:
        if need not in types:
            errors.append(f"搜索 {q} 缺 {need} 类结果")

# 计数一致
c = d["counts"]
actual = {"formulas": len(d["formulas"]), "examples": len(d["examples"]),
          "examAnalysis": len(d["examAnalysis"]), "calculators": len(d["calculators"]),
          "searchIndex": len(d["searchIndex"]), "checkpointModules": len(flat),
          "checkpointSubPoints": len(subs),
          "examplesWithFigure": sum(1 for e in d["examples"] if e["figureSvg"]),
          "examplesBankMatched": sum(1 for e in d["examples"]
                                     if e["source"]["kind"] in ("高考真题", "模拟题"))}
for k, v in actual.items():
    if c.get(k) != v:
        errors.append(f"计数不符 {k}: counts={c.get(k)} actual={v}")
ids = re.findall(r'"id":\s*"([^"]+)"', raw)
dup = [i for i, n in collections.Counter(ids).items() if n > 1]
if dup:
    errors.append(f"id 重复 {dup[:10]}")

print("counts:", json.dumps(actual, ensure_ascii=False))
print("search hits:", {q: len(search(q)) for q in
      ["导数", "导函数", "切线", "单调性", "极值", "隐零点", "函数", "圆锥",
       "外接球", "内切球", "二面角", "数列", "概率"]})
for sp in subs:
    ids = sp.get("practiceExampleIds") or []
    cnt = sp.get("practiceSourceCounts") or {}
    if not ids:
        errors.append(f"考点无练习题 {sp['id']}")
        break
    if cnt.get("total") != len(ids) or \
            cnt.get("高考真题", 0) + cnt.get("原创", 0) \
            + cnt.get("模拟题", 0) != len(ids):
        errors.append(f"考点练习来源计数不自洽 {sp['id']}")
        break
# 作图闸门：无占位图、463 图互不重复、标签不重叠不越界
import hashlib as _hl
_svgs = [sp["fivePart"]["diagram"]["svg"] for sp in subs]
if any("统计图</text>" in x and len(x) < 200 for x in _svgs):
    errors.append("统计占位图残留")
if len({_hl.md5(x.encode()).hexdigest() for x in _svgs}) != 463:
    errors.append("考点图示有重复图")
def _boxes(svg):
    out = []
    for m in re.finditer(r"<text([^>]*)>(.*?)</text>", svg, re.S):
        xm = re.search(r'x="([\d.-]+)"', m.group(1))
        ym = re.search(r'y="([\d.-]+)"', m.group(1))
        if not xm or not ym:
            continue
        fsm = re.search(r'font-size="([\d.]+)"', m.group(1))
        fs = float(fsm.group(1)) if fsm else 12.0
        # 宽度模型：组合上横线零宽；tspan 上下标按其字号计宽
        w = 0.0
        cur = fs
        for part in re.split(r"(<tspan[^>]*>|</tspan>)", m.group(2)):
            if part.startswith("<tspan"):
                tm = re.search(r'font-size="([\d.]+)(%?)"', part)
                cur = (fs * float(tm.group(1)) / 100
                       if tm and tm.group(2) == "%"
                       else float(tm.group(1)) if tm else fs)
                continue
            if part == "</tspan>":
                cur = fs
                continue
            txt = re.sub(r"<[^>]+>", "", part)
            w += sum(0 if ord(c) == 0x0305 else
                     cur if ord(c) >= 0x2E80 else cur * 0.55
                     if c in "₁₂₃₄₅₆₇₈₉₀" else cur * 0.32 if c == " "
                     else cur * 0.58 for c in txt)
        x, y = float(xm.group(1)), float(ym.group(1))
        anchor = ("middle" if 'text-anchor="middle"' in m.group(1)
                  else "end" if 'text-anchor="end"' in m.group(1) else "start")
        x0 = x - w / 2 if anchor == "middle" else x - w if anchor == "end" else x
        out.append((x0, y - fs, x0 + w, y))
    return out
_fig_bad = 0
for _svg in _svgs + [e["figureSvg"] for e in d["examples"] if e["figureSvg"]]:
    _vm = re.search(r'viewBox="([\d.\s-]+)"', _svg)
    _vx, _vy, _vw, _vh = [float(v) for v in _vm.group(1).split()]
    _bs = _boxes(_svg)
    for _i, _b in enumerate(_bs):
        if _b[0] < _vx or _b[1] < _vy or _b[2] > _vx + _vw or _b[3] > _vy + _vh:
            _fig_bad += 1
        for _a in _bs[:_i]:
            if min(_a[2], _b[2]) - max(_a[0], _b[0]) > 1 and \
                    min(_a[3], _b[3]) - max(_a[1], _b[1]) > 1:
                _fig_bad += 1
if _fig_bad:
    errors.append(f"图示标签重叠/越界 {_fig_bad} 处")
print("figure gate: distinct 463, label bad", _fig_bad)
print("source kinds:", {k: sum(1 for e in d["examples"]
                               if e["source"]["kind"] == k)
                        for k in ["高考真题", "原创", "模拟题"]})
print("example coverage:", len(covered), "/ 463",
      "multi:", sum(1 for e in d["examples"]
                    if len(e.get("answerIndices") or []) > 1))
print("example checkpointRef hit:", sum(1 for e in d["examples"] if e["checkpointRef"] in sp_ids), "/", len(d["examples"]))
print("file bytes:", len(raw.encode("utf-8")))
if errors:
    print("FAIL", len(errors))
    for e in errors[:40]:
        print(" -", e)
    sys.exit(1)
print("PASS 全部校验通过 errors=0")
