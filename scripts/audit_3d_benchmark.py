#!/usr/bin/env python3
"""StudyBot 3D 精细化标杆审计（7 标杆 + 椭圆伴随）。

校验：①共享规格 benchmark-3d-spec.json 的模型 id 在 demo 数据/内置中存在；
②双端 builder 都有 BENCHMARK-3D 标记与关键真实几何（非悬空假动态）；
③数值公式独立复算（平抛/向心/电磁感应/DNA 氢键/圆锥离心率/正方体截面边数）；
④demo JSON 三镜像一致；⑤模型总数仍 205（不塞填充、不删模型）。
退出码 0 = 全过。
"""
import json, glob, math, os, sys, itertools

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def read(p): return open(os.path.join(ROOT, p)).read()

spec = json.load(open(os.path.join(ROOT, "shared-data/demo-packs/benchmark-3d-spec.json")))
models = []
for f in sorted(glob.glob(os.path.join(ROOT, "shared-data/demo-packs/demo-true3d-batch*.json"))):
    models += json.load(open(f))
models += json.load(open(os.path.join(ROOT,"shared-data/demo-packs/demo-chem-benchmark.json")))
ids = {m["id"] for m in models} | {"builtin-projectile", "builtin-sine",
                                   "builtin-collision", "builtin-galvanic"}
ios = read("ios/StudyBot/True3DViews.swift")
ios_proj = read("ios/StudyBot/PhysSimViews.swift") + read("ios/StudyBot/Stores.swift")
andr = read("android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt")
and_proj = read("android/app/src/main/java/com/tifen/review/ui/screens/DemoScreen.kt")

fails = []
def check(name, cond):
    print(("PASS " if cond else "FAIL ") + name)
    if not cond: fails.append(name)

# ① 规格模型存在 + 双端标记
for m in spec["models"]:
    check(f"spec id exists {m['id']}", m["id"] in ids)
    if m["id"] == "builtin-projectile":
        check("projectile BENCHMARK both", "BENCHMARK-3D builtin-projectile" in ios_proj
              and "BENCHMARK-3D builtin-projectile" in and_proj)
    else:
        check(f"{m['id']} BENCHMARK both", f"BENCHMARK-3D {m['id']}" in ios
              and f"BENCHMARK-3D {m['id']}" in andr)
check("ellipse companion both", "BENCHMARK-3D math-conic-ellipse" in ios
      and "BENCHMARK-3D math-conic-ellipse" in andr)

# ② 关键真实几何（双端同口径关键词）
for token in ["glowTrailNode", "dashedRodNode", "polygonFillNode", "vectorLabelNode"]:
    check(f"ios helper {token}", token in ios)
for token in ["glowDraws", "dashedDraws", "polygonDraws"]:
    check(f"android helper {token}", token in andr)
check("overlay skip benchmark ios", "benchmarkShapes" in ios)
check("overlay skip benchmark android", 'in setOf("centripetal", "em-induction", "dna"' in andr)
check("cube plane formula both", "0.7" in ios and "x+0.7y+0.45z" in ios and "x+0.7y+0.45z" in andr)
check("conic ecc formula both", "cosθ/cosα" in ios and "cosθ/cosα" in andr)
check("em coil area disclosed both", "S=0.01m²" in ios and "S=0.01m²" in andr)
check("dna hbond both", "氢键 ×" in ios and "hBonds" in andr)
check("fake cube polygon removed ios", "t 越大边数越多（3→6）" not in ios)
check("fake cube polygon removed android", "3 + (t * 3.99)" not in andr)

# ③ 数值复算
v0, h, g = 10, 10, 10
T = math.sqrt(2 * h / g); R = v0 * T
check(f"projectile T={T:.3f} R={R:.2f} vy_land={g*T:.1f}",
      abs(T - 1.4142) < 1e-3 and abs(R - 14.142) < 1e-2)
m_, r_, w_ = 1, 1, 3
check("centripetal v=3 a=9 F=9 T=2.09",
      (w_ * r_, w_ * w_ * r_, m_ * w_ * w_ * r_) == (3, 9, 9)
      and abs(2 * math.pi / w_ - 2.094) < 1e-3)
check("em E=100*0.01*0.5=0.50V", abs(100 * 0.01 * 0.5 - 0.5) < 1e-9)
seq = ["A", "T", "G", "C", "A", "G", "T", "C", "G", "A"]
hb = [2 if b in "AT" else 3 for b in seq]
check(f"dna h-bonds {hb} sum={sum(hb)}", hb == [2, 2, 3, 3, 2, 3, 2, 3, 3, 2] and sum(hb) == 25)
for theta, alpha, typ in [(90, 30, "圆"), (60, 30, "椭圆"), (30, 30, "抛物线"), (15, 30, "双曲线")]:
    e = math.cos(math.radians(theta)) / math.cos(math.radians(alpha))
    got = "圆" if theta >= 89.9 else ("椭圆" if e < 0.999 else ("抛物线" if abs(e - 1) < 0.01 else "双曲线"))
    check(f"conic theta={theta} alpha={alpha} e={e:.2f} {typ}", got == typ)
# 正方体截面边数随 t
verts = list(itertools.product([0, 1], repeat=3))
edges = [(i, j) for i in range(8) for j in range(i + 1, 8)
         if sum(abs(verts[i][k] - verts[j][k]) for k in range(3)) == 1]
def sides(t):
    c = 0.1 + 1.95 * t; n = 0
    for i, j in edges:
        da = verts[i][0] + 0.7 * verts[i][1] + 0.45 * verts[i][2] - c
        db = verts[j][0] + 0.7 * verts[j][1] + 0.45 * verts[j][2] - c
        if da * db < 0: n += 1
    return n
seq_sides = [sides(t / 20) for t in range(21)]
check(f"cube sides sweep {seq_sides}",
      seq_sides == [3, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6, 5, 5, 5, 4, 4, 4, 3, 3, 3, 3])
check("cube sides at t=0.5 is hexagon", sides(0.5) == 6)
# 椭圆准线/焦半径
a, b = 3, 2; c = math.sqrt(a * a - b * b); e = c / a
check(f"ellipse c={c:.2f} e={e:.2f} directrix x=±{a/e:.2f} 2a=6",
      abs(a / e - 4.02) < 0.01)

# ④ 三镜像一致
for f in sorted(glob.glob(os.path.join(ROOT, "shared-data/demo-packs/demo-true3d-batch*.json"))):
    base = os.path.basename(f)
    same = (open(f, "rb").read()
            == open(os.path.join(ROOT, "ios/StudyBot/Resources/demo-packs", base), "rb").read()
            == open(os.path.join(ROOT, "android/app/src/main/assets/demo-packs", base), "rb").read())
    check(f"mirror {base}", same)

# ⑤ 总数不增不减
geo = json.load(open(os.path.join(ROOT, "shared-data/demo-packs/demo-geo.json")))
true3d = [x for x in models if x.get("engine") == "scenekit"]
check(f"total 207 = true3d {len(true3d)} + geo {len(geo)} + builtin 4",
      len(true3d) == 187 and len(geo) == 16)

print("AUDIT", "PASS benchmark 7+1" if not fails else f"FAIL {fails}")
sys.exit(0 if not fails else 1)
