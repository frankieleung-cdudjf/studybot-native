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
for p, s in strings(d):
    if p.endswith(("/svg", "/figureSvg")):
        continue
    if s.count("$") % 2:
        errors.append(f"$ 不配平 {p}: {s[:80]}")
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
if len(d["examples"]) < 300:
    errors.append(f"例题 {len(d['examples'])} < 300")
stems = set()
for ex in d["examples"]:
    if len(ex["options"]) != 4 or len(set(ex["options"])) != 4 or not (0 <= ex["answerIndex"] < 4):
        errors.append(f"例题选项/答案异常 {ex['id']}")
    if not ex["explanation"] or not ex["checkpointTags"]:
        errors.append(f"例题缺解析/标签 {ex['id']}")
    if ex["source"]["kind"] not in ("题库匹配", "原创"):
        errors.append(f"例题来源未标注 {ex['id']}")
    if ex["source"]["kind"] == "题库匹配" and not ex["source"]["questionId"]:
        errors.append(f"例题题库匹配无题号 {ex['id']}")
    if re.search(r"如图|下图|图中|图示", ex["stem"]) and not ex["figureSvg"]:
        errors.append(f"例题题图缺失 {ex['id']}")
    if "提交" not in ex["revealPolicy"]:
        errors.append(f"例题揭晓策略缺失 {ex['id']}")
    key = re.sub(r"\s+", "", ex["stem"])[:80]
    if key in stems:
        errors.append(f"例题题干重复 {ex['id']}")
    stems.add(key)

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
for q in ["外接球", "离心率", "隐零点", "二面角", "正弦型", "裂项", "e", "ω", "Δ", "sin"]:
    if not search(q):
        errors.append(f"搜索无结果 {q}")

# 计数一致
c = d["counts"]
actual = {"formulas": len(d["formulas"]), "examples": len(d["examples"]),
          "examAnalysis": len(d["examAnalysis"]), "calculators": len(d["calculators"]),
          "searchIndex": len(d["searchIndex"]), "checkpointModules": len(flat),
          "checkpointSubPoints": len(subs),
          "examplesWithFigure": sum(1 for e in d["examples"] if e["figureSvg"]),
          "examplesBankMatched": sum(1 for e in d["examples"] if e["source"]["kind"] == "题库匹配")}
for k, v in actual.items():
    if c.get(k) != v:
        errors.append(f"计数不符 {k}: counts={c.get(k)} actual={v}")
ids = re.findall(r'"id":\s*"([^"]+)"', raw)
dup = [i for i, n in collections.Counter(ids).items() if n > 1]
if dup:
    errors.append(f"id 重复 {dup[:10]}")

print("counts:", json.dumps(actual, ensure_ascii=False))
print("search hits:", {q: len(search(q)) for q in ["外接球", "离心率", "隐零点", "二面角", "正弦型", "裂项", "e", "ω", "Δ", "sin"]})
print("example checkpointRef hit:", sum(1 for e in d["examples"] if e["checkpointRef"] in sp_ids), "/", len(d["examples"]))
print("file bytes:", len(raw.encode("utf-8")))
if errors:
    print("FAIL", len(errors))
    for e in errors[:40]:
        print(" -", e)
    sys.exit(1)
print("PASS 全部校验通过 errors=0")
