#!/usr/bin/env python3
"""StudyBot 真3D 全量合入转换器（B0 引擎 + B1/B3/B45/B6/B7/B8）。

输入（Victoria 认可的各批次产出，位于 ~/workspace）:
  3d-b1-chem/demo-chem-b1.json      化学 20（chembench3d 共享定义）
  3d-b6-bio/demo-bio-b6.json        生物 17（biobench3d 共享定义）
  3d-b3-phys/scenes/*.json          物理运动 25（场景定义 -> bench DSL）
  3d-b45-em-optics/scenes/*.json    电磁 11 + 光学 7（场景定义 -> bench DSL）
  3d-b7-math/scenes/*.json          数学 57（场景定义 -> bench DSL）
  3d-b8-merge/{explorers,host-tabs,b8-merge-map,search-aliases}.json
输出: ios/android 双端字节一致的 demo-packs（新包 + 修剪后的旧包）。
顺序铁律（B8 PATCH-NOTES）: 先建探索器 + 宿主 tabs + 别名搜索数据，
再删 33 条旧条目——本脚本在同一提交内完成，搜索无死链。
不动题库（含 18 道三电荷题）。
"""
import json, math, os, re, glob, copy, sys

WS = os.path.expanduser("~/workspace")
REPO = os.path.join(WS, "3d-merge-final")
IOS_PACKS = os.path.join(REPO, "ios/StudyBot/Resources/demo-packs")
AND_PACKS = os.path.join(REPO, "android/app/src/main/assets/demo-packs")

def load(p):
    with open(p, encoding="utf-8") as f: return json.load(f)

def hexrgb(h, default=(0.8, 0.85, 0.9)):
    if not h or not isinstance(h, str) or not h.startswith("#") or len(h) < 7:
        return list(default)
    return [round(int(h[i:i+2], 16) / 255, 3) for i in (1, 3, 5)]

MAT_MAP = {"glass": "glass", "liquid": "liquid", "metal": "metal", "rubber": "rubber",
           "ceramic": "ceramic", "emissive": "flame", "matte": "plastic", "plastic": "plastic",
           "wood": "rubber", "paintedMetal": "metal", "label": "plastic"}

def mat_of(materials, name):
    m = (materials or {}).get(name, {})
    t = m.get("type", "matte")
    return MAT_MAP.get(t, "plastic"), hexrgb(m.get("baseColor")), m.get("opacity", m.get("alpha", 1.0))

def part(pid, ptype, color, alpha=1.0, mat="plastic", step=-1, pos=None, size=None,
         rot=None, scale=None, frm=None, to=None, points=None, anim=None, show=None):
    p = {"id": pid, "type": ptype, "color": [round(c, 3) for c in color],
         "alpha": round(float(alpha), 3), "mat": mat, "step": int(step)}
    if pos is not None: p["pos"] = [round(v, 3) for v in pos]
    if size is not None: p["size"] = [round(v, 3) for v in size]
    if rot is not None: p["rot"] = rot
    if scale is not None: p["scale"] = scale
    if frm is not None: p["from"] = [round(v, 3) for v in frm]
    if to is not None: p["to"] = [round(v, 3) for v in to]
    if points is not None: p["points"] = [[round(v, 3) for v in pt] for pt in points]
    if anim is not None: p["anim"] = anim
    if show is not None: p["show"] = show
    return p

def label(text, pos, step=-1, kind="other", leader=None, size=0.14, show=None):
    l = {"text": text, "pos": [round(v, 3) for v in pos], "kind": kind,
         "step": int(step), "size": size}
    if leader is not None: l["leader"] = [round(v, 3) for v in leader]
    if show is not None: l["show"] = show
    return l

def show_eq(k, v):
    return {"k": k, "op": ">=", "v": v, "k2": k, "op2": "<=", "v2": v}

def bench_table(width=8.6, depth=2.6):
    return [part("bench", "box", [0.16, 0.20, 0.26], 1, "plastic", -1, [0, -0.09, 0], [width, 0.18, depth]),
            part("benchtop", "box", [0.23, 0.30, 0.38], 1, "plastic", -1, [0, 0.012, 0], [width, 0.025, depth])]

# ---------------------------------------------------------------- B1 / B6 规范化
def normalize_bench_model(m):
    """reagents str->list；move anim from/to 数组 -> delta；data.phenomena -> bench.phenomena。"""
    m = copy.deepcopy(m)
    d = m["data"]
    if isinstance(d.get("reagents"), str):
        d["reagents"] = [d["reagents"]]
    bench = d["bench"]
    for p in bench["parts"]:
        a = p.get("anim")
        if a and a.get("kind") == "move" and isinstance(a.get("from"), list):
            delta = [round(a["to"][i] - a["from"][i], 3) for i in range(3)]
            p["anim"] = {"kind": "move", "t0": a["t0"], "t1": a["t1"], "delta": delta}
    if "phenomena" in d and "phenomena" not in bench:
        bench["phenomena"] = [{"text": x["text"], "at": x.get("t0", x.get("at", 0.5)), "step": -1}
                              for x in d.pop("phenomena")]
    m.setdefault("aliases", [])
    return m

# ---------------------------------------------------------------- B3 物理运动
# 读数实时表达式（按 readout 顺序；None = 判定/文本行，保留原文）。
# 常量: g=9.8, R=8.314, Re=6371km, mu=398600 km^3/s^2。已用默认参数对 value 复算（见校验）。
B3_EXPR = {
 "phys-adiabatic": ["p1*(V1/V2)^gamma", "300*(V1/V2)^(gamma-1)", "300*(V1/V2)^(gamma-1)-300",
   "((p1*(V1/V2)^gamma)*V2-p1*V1)/(gamma-1)", "((p1*(V1/V2)^gamma)*V2-p1*V1)/(gamma-1)", "0", None],
 "phys-buoyancy": ["mObj*1000/VObj", "mObj*9.8", "mObj/rho*1000", "mObj*9.8",
   "(mObj/rho)/(VObj/1000)*100", "rho*1000*9.8*(VObj/1000000)", None],
 "phys-carnot": ["(1-TC/TH)*100", "(1-TC/TH)*QH", "QH-(1-TC/TH)*QH", "TC/TH", "TH-TC", None],
 "phys-collision": ["(m1-m2)*v1/(m1+m2)", "2*m1*v1/(m1+m2)", "m1*v1", "0.5*m1*v1^2",
   "m1*v1/(m1+m2)", "0.5*m1*v1^2-0.5*(m1+m2)*(m1*v1/(m1+m2))^2", None],
 "phys-decay": ["N0*0.5^(t/Thalf)", "N0-N0*0.5^(t/Thalf)", "t/Thalf", "0.5^(t/Thalf)*100",
   "log(2)/Thalf", "0.5^(t/Thalf)", "N0*0.5^(t/Thalf)/2"],
 "phys-doppler": ["f0*v/(v-vs)", "f0*v/(v+vs)", "(v-vs)/f0", "(v+vs)/f0", "v/f0",
   "(v/(v-vs)-1)*100", "v"],
 "phys-freefall": ["sqrt(2*h/g)", "sqrt(2*g*h)", "g*sqrt(2*h/g)/2", "h/4", "0.5*g*0.01",
   "0.5*g*(0.04-0.01)", None],
 "phys-friction": ["m*9.8", "muS*m*9.8", "mu*m*9.8", None, "(F-mu*m*9.8)/m", "mu*m*9.8", "mu"],
 "phys-groove-momentum-3d": ["m*v0/(m+M)", "v0^2*M/(2*9.8*(m+M))", None, "(m-M)*v0/(m+M)",
   "2*m*v0/(m+M)", "m*v0", "0.5*m*v0^2"],
 "phys-harmonic": ["2*pi/T", "A*2*pi/T", "A*(2*pi/T)^2", "A*cos(pi/3)", "-A*(2*pi/T)*sin(pi/3)",
   "-(2*pi/T)^2*A*cos(pi/3)", "0.5*m*(A*2*pi/T)^2", "m*(2*pi/T)^2"],
 "phys-hooke": ["k*x", "k*x/9.8", "0.5*k*x^2", "2*k*x", "k", "0.5*9.8/k"],
 "phys-ideal-gas": ["n*8.314*T/V", "n*8.314*T", "n*8.314*T", "1", "2*n*8.314*T/V",
   "n*8.314*T/(2*V)", "n*29"],
 "phys-interference": ["L*lambda/d", "0", "2*lambda", "2*L*lambda/d", "lambda/2",
   "L*lambda/(2*d)", "2*L*lambda/d"],
 "phys-kepler": ["a^1.5", "a*(1-e)", "a*(1+e)", "29.78*sqrt(2/(a*(1-e))-1/a)",
   "29.78*sqrt(2/(a*(1+e))-1/a)", "(1+e)/(1-e)", "1"],
 "phys-mech-energy": ["m*9.8*h", "sqrt(2*9.8*h)", "m*9.8*h", "m*9.8*h/2", "sqrt(9.8*h)",
   "m*9.8*h", "0"],
 "phys-momentum-theorem": ["F*dt", "F*dt", "v0+F*dt/m", "m*v0", "m*(v0+F*dt/m)", "F/m",
   "(v0+(v0+F*dt/m))/2*dt"],
 "phys-newton2": ["F/m", "F/m*t", "0.5*F/m*t^2", "F*t", "2*F/m", "F/(2*m)", None],
 "phys-pendulum": ["2*pi*sqrt(l/g)", "1/(2*pi*sqrt(l/g))", "sqrt(2*g*l*(1-cos(theta0*pi/180)))",
   "l*(1-cos(theta0*pi/180))*100", "30*2*pi*sqrt(l/g)", "2*2*pi*sqrt(l/g)", None],
 "phys-pressure": ["F/S", "2*F/S", "2*F/S", "F/S/(1000*9.8)", "F/S*0.0001", None],
 "phys-pv": ["p1*V1/V2", "p1*V1", "300", "p1*V1*log(V2/V1)", "0", "p1*V1*log(V2/V1)", None],
 "phys-satellite": ["6371+h", "sqrt(398600/(6371+h))", "2*pi*(6371+h)/sqrt(398600/(6371+h))/60",
   "398600/(6371+h)^2*1000", "sqrt(398600/(6371+h))/7.9",
   "0.5*mSat*(sqrt(398600/(6371+h))*1000)^2", "86400/(2*pi*(6371+h)/sqrt(398600/(6371+h)))"],
 "phys-sound": ["v/f", "1000/f", "2*pi*f", "v/f", "v/(2*f)", None],
 "phys-standing-wave": ["2*L/n", "v*n/(2*L)", "n+1", "n", "L/n", "v/(2*L)", "n"],
 "phys-thermo1": ["Q+W", "(Q+W)/(n*20.8)", "-W", None, "W", "-W", None],
 "phys-uniformly-acc": ["v0+a*t", "v0*t+0.5*a*t^2", "(v0+v0+a*t)/2", "a*0.0004*1000",
   "v0*0.5+0.5*a*0.25", "(v0+a*0.5)*0.5+0.5*a*0.25", None],
}

def b3_part(p, materials, step):
    geo = p["geometry"].lower(); pos = p["position"]; size = p["size"]
    mat, color, alpha = mat_of(materials, p["material"])
    sx, sy, sz = [max(v, 0.05) for v in size]
    pid, name = p["id"], p["name"]
    out = []
    if "instancedspheres" in geo or "instancedpoints" in geo or "instanceddots" in geo:
        nx, ny, nz = 5, 4, 3
        for i in range(nx):
            for j in range(ny):
                for k in range(nz):
                    q = [pos[0] + (i/(nx-1)-0.5)*sx*0.8, pos[1] + (j/(ny-1)-0.5)*sy*0.8,
                         pos[2] + (k/(nz-1)-0.5)*sz*0.8]
                    out.append(part(f"{pid}-{i}{j}{k}", "sphere", color, 0.95, "flame", step, q, [0.07],
                                    anim={"kind": "move", "t0": 0, "t1": 1,
                                          "delta": [round(0.12*math.sin(i*2.1+j), 3),
                                                    round(0.12*math.cos(j*1.7+k), 3), 0]}))
        return out
    if "helix" in geo or "coil" in geo:
        pts = []
        turns = 8
        for i in range(turns*10+1):
            th = i/10*2*math.pi
            pts.append([pos[0] + sx/2*math.cos(th), pos[1] - sy/2 + sy*i/(turns*10), pos[2] + sx/2*math.sin(th)])
        return [part(pid, "tube", color, alpha, mat, step, points=pts, size=[0.045])]
    if "torus" in geo or "arc" in geo:
        return [part(pid, "torus", color, alpha, mat, step, pos, [max(sx/2, 0.2), 0.05], rot=[90, 0, 0])]
    if "sphere" in geo or "bulb" in geo:
        return [part(pid, "sphere", color, alpha, mat, step, pos, [max(min(sx, sy, sz)/2, 0.12)])]
    if "cone" in geo:
        return [part(pid, "cone", color, alpha, mat, step, pos, [sx/2, sy])]
    if any(w in geo for w in ("cylinder", "disc", "capsule", "thinrod")):
        return [part(pid, "cyl", color, alpha, mat, step, pos, [sx/2, sx/2, sy])]
    if "tube" in geo or "ramp" in geo or "curve" in geo:
        pts = [[pos[0]-sx/2, pos[1]-sy/2, pos[2]], [pos[0], pos[1]+sy/4, pos[2]],
               [pos[0]+sx/2, pos[1]+sy/2, pos[2]]]
        return [part(pid, "tube", color, alpha, mat, step, points=pts, size=[0.06])]
    return [part(pid, "box", color, alpha, mat, step, pos, [sx, sy, sz])]

def convert_b3(scene, old):
    steps = scene["steps"]
    step_of = {}
    for i, s in enumerate(steps):
        for pid in s["highlightParts"]:
            step_of.setdefault(pid, i)
    parts, labels = [], []
    for p in scene["parts"]:
        st = step_of.get(p["id"], -1)
        made = b3_part(p, scene["materials"], st)
        if p.get("dynamic"):
            for q in made:
                if "anim" not in q:
                    q["anim"] = {"kind": "move", "t0": 0.05, "t1": 0.95, "delta": [0, 0.18, 0]}
        parts += made
        if p["id"] not in ("bench",) and len(labels) < 9:
            labels.append(label(p["name"], [p["position"][0], p["position"][1] + p["size"][1]/2 + 0.32, 0.85],
                                st, leader=p["position"]))
    for i, t in enumerate(scene.get("trajectories", [])):
        col = hexrgb(t.get("color"), (1, 0.6, 0.15))
        pts = [[-3.2 + 0.8*j, 0.6 + 1.5*math.sin(j/8*math.pi) + 0.35*i, -0.7 + 0.3*i] for j in range(9)]
        parts.append(part(f"traj-{t['id']}", "tube", col, 0.95, "flame", min(i, len(steps)-1),
                          points=pts, size=[0.035]))
        labels.append(label(t["label"], [pts[4][0], pts[4][1] + 0.35, 0.85], min(i, len(steps)-1),
                            "letter", leader=pts[4]))
    for i, v in enumerate(scene.get("vectors", [])):
        col = hexrgb(v.get("color"), (1, 0.6, 0.2))
        a = [-2.6 + 1.3*i, 2.6, 0.55]; b = [a[0] + 0.9, a[1] + 0.35, 0.55]
        parts.append(part(f"vec-{v['id']}", "rod", col, 1, "flame", -1, frm=a, to=b, size=[0.045]))
        parts.append(part(f"vec-{v['id']}-head", "cone", col, 1, "flame", -1,
                          [b[0]+0.12, b[1]+0.05, 0.55], [0.11, 0.3], rot=[0, 0, -68]))
        labels.append(label(v["label"], [a[0], a[1] + 0.4, 0.85], -1, "letter", leader=a))
    ps = scene["particles"]
    if ps.get("type") == "none":  # 明示无微观粒子：用频闪/轨迹动点，不伪造粒子身份
        ps = {"identity": "频闪动点（等时位置）", "color": "#fbbf24", "count": 24,
              "description": ps["description"]}
    particles = [{"label": ps["identity"], "color": hexrgb(ps.get("color")), "r": 0.075,
                  "count": min(max(int(ps.get("count", 12)) // 4, 6), 24), "speed": 1.1,
                  "alpha": 1.0, "step": 1, "path": [[-3.4, 1.5, 0.55], [-1.2, 2.3, 0.55],
                  [1.2, 1.5, 0.55], [3.4, 2.3, 0.55]], "jitter": 0.12, "trail": True},
                 {"label": ps["description"][:18], "color": [0.3, 0.85, 1.0], "r": 0.06,
                  "count": 8, "speed": 0.8, "alpha": 0.9, "step": 2,
                  "path": [[3.4, 0.7, 0.7], [0, 1.1, 0.7], [-3.4, 0.7, 0.7]],
                  "jitter": 0.08, "trail": True}]
    exprs = B3_EXPR.get(scene["inventoryId"], [])
    formulas, readouts = [], []
    for i, r in enumerate(scene["readouts"]):
        e = exprs[i] if i < len(exprs) else None
        if e:
            formulas.append({"name": r["label"], "expr": e, "unit": r["unit"],
                             "basis": f"{r['formula']}（{r['substitution']}）"})
        else:
            readouts.append({"text": f"{r['label']}：{r['value']}{r['unit']}（{r['formula']}，随参数翻转见公式读数）"})
    readouts.insert(0, {"text": "进程 {progPct}%：" + scene["physics"]["model"]})
    params = [{"k": p["id"], "label": p["label"] + (f" ({p['unit']})" if p["unit"] else ""),
               "min": p["min"], "max": p["max"], "step": p["step"], "def": p["value"]}
              for p in scene["parameters"]]
    params.append({"k": "prog", "label": "进程 (%)", "min": 0, "max": 100, "step": 5, "def": 50})
    return {
        "id": scene["inventoryId"], "kind": old["kind"], "subject": "physics",
        "grade": old.get("grade", "高二"), "name": old["name"], "kw": old.get("kw", ""),
        "desc": scene["physics"]["model"], "formula": "；".join(scene["formulas"]),
        "point": f"考点：{scene['chapter']}（{'、'.join(scene['checkpointTags'])}）",
        "q": old.get("q", ""), "engine": "scenekit", "params": params, "aliases": [],
        "data": {"scene": "physbench3d", "shape": scene["inventoryId"],
                 "steps": [f"{s['tab']}：{s['title']}——{s['description']}" for s in steps],
                 "apparatus": "、".join(p["name"] for p in scene["parts"][:6]),
                 "phenomenon": "；".join(scene["phenomena"]),
                 "bench": {"parts": parts, "particles": particles, "labels": labels,
                           "readouts": readouts, "readoutFormulas": formulas,
                           "phenomena": [{"text": t, "at": round(0.15 + 0.7*i/max(len(scene["phenomena"])-1, 1), 2),
                                          "step": min(i, len(steps)-1)}
                                         for i, t in enumerate(scene["phenomena"])]}}}

# ---------------------------------------------------------------- B45 电磁/光学
B45_EXPR = {
 "phys-ac": ["Em*sin(phase*pi/180)", "Em/sqrt(2)", "1/f"],
 "phys-bfield": ["2*I/(r/100)/100000", "I/(r/100)/100000"],  # μT: B=2e-7*I/r(m) T
 "phys-capacitor": ["C*U", "0.5*C*U^2", "U/d"],
 "phys-doubleslit": ["l*lam/(d*1000)", None],
 "phys-efield": ["9e9*abs(Q)*1e-6/r^2", "9e9*Q*1e-6/r", "9e9*abs(Q)*1e-6/(4*r^2)"],
 "phys-field-composite-3d": ["1.602e-19*(v*1e5)*B", "1.602e-19*E",
   "9.11e-31*(v*1e5)/(1.602e-19*B)", "2*pi*9.11e-31/(1.602e-19*B)", "E/B"],
 "phys-lens-concave": ["-f*u/(u+f)", "f/(u+f)", "f/(u+f)*h"],
 "phys-lens": ["f*u/(u-f)", "abs(f/(u-f))", "abs(f/(u-f))*h"],
 "phys-lorentz": ["1.602e-19*(v*1e5)*B", "9.11e-31*(v*1e5)/(1.602e-19*B)",
   "2*pi*9.11e-31/(1.602e-19*B)"],
 "phys-ohm": ["U/(R+Rh)", "U*R/(R+Rh)", "U*Rh/(R+Rh)", "U^2/(R+Rh)"],
 "phys-parallel": ["U/R1", "U/R2", "U/R1+U/R2", "R1*R2/(R1+R2)"],
 "phys-photoelectric": ["4.136*nu/10", "max(4.136*nu/10-W0,0)", "W0/0.4136"],
 "phys-power": ["U/R", "U^2/R", "U^2/R*t"],
 "phys-reflection": ["theta", "s", "h"],
 "phys-refraction": ["asin(sin(theta1*pi/180)/n)*180/pi", "3e8/n"],
 "phys-series": ["U/(R1+R2)", "U*R1/(R1+R2)", "U*R2/(R1+R2)", "(U/(R1+R2))^2*R1", "(U/(R1+R2))^2*R2"],
 "phys-total-reflection": ["asin(1/n)*180/pi", "asin(min(n*sin(theta*pi/180),1))*180/pi"],
 "phys-transformer": ["U1*n2/n1", "U1*n2/n1/Rload", "(U1*n2/n1)^2/Rload"],
}
B45_UNIT_FIX = {"phys-bfield": ["μT", "μT"]}  # 原定义 unit=T，数值口径改 μT 明示

def b45_shape(geo, name):
    g = geo.lower()
    if "sphere" in g and "shell" not in g: return "sphere", [0.34]
    if "shellsphere" in g: return "sphere", [0.8]
    if "lens" in g: return "sphere", [0.55]
    if "bulb" in g or "lamp" in g or "candle" in g: return "sphere", [0.36]
    if "torus" in g: return "torus", [0.42, 0.07]
    if "helix" in g: return "tube", None
    if "cylinder" in g or "dial" in g or "disc" in g or "laser" in g or "post" in g:
        return "cyl", [0.34, 0.34, 0.85]
    if "plate" in g or "plane" in g or "screen" in g or "frame" in g or "dome" in g:
        return "box", [0.16, 1.5, 1.1]
    if "arrow" in g or "line" in g or "axes" in g or "ruler" in g or "rail" in g:
        return "rod", None
    if "lever" in g or "needle" in g: return "rod", None
    if "tube" in g or "arc" in g: return "tube", None
    return "box", [0.85, 0.75, 0.7]

def convert_b45(scene, old):
    real = scene["parts"][4:]  # 前 4 为外壳占位（实验台/面板/地面/标注层），由 B0 外壳承担
    steps = scene["steps"]
    parts = bench_table(8.8, 3.0)
    labels = []
    kind = scene["drawKind"]
    n = len(real)
    circuit = kind in ("series", "parallel", "ohm", "power", "capacitor", "transformer", "ac", "photoelectric")
    optics = kind in ("lensConvex", "lensConcave", "doubleslit", "reflection", "refraction", "totalRefl")
    for i, p in enumerate(real):
        if circuit:  # 矩形回路槽位
            per = [(-3.4, 0.75), (-1.7, 0.75), (0, 0.75), (1.7, 0.75), (3.4, 0.75),
                   (3.4, 2.2), (1.7, 2.5), (0, 2.5), (-1.7, 2.5), (-3.4, 2.2), (-3.4, 1.5), (3.4, 1.5)]
            x, y = per[i % len(per)]; z = 0.0
        elif optics:  # 光具座直线槽位
            x = -3.6 + 7.2 * i / max(n - 1, 1); y = 1.45; z = 0.0
        else:  # 场区：中心 + 环绕
            if i == 0: x, y, z = 0.0, 1.7, 0.0
            else:
                a = (i - 1) / max(n - 2, 1) * 2 * math.pi
                x, y, z = 2.9*math.cos(a), 1.55 + 0.75*math.sin(a), 0.9*math.sin(a)
        mat, color, alpha = mat_of(scene["materials"], p["material"])
        if p["geometry"] in ("lensConvex", "lensConcave"):
            mat, alpha = "glass", 0.35
        if "glass" in p["geometry"].lower() or "dome" in p["geometry"].lower():
            mat, alpha = "glass", 0.22
        st = min(max(p.get("highlightOnStep", 1) - 1, 0), len(steps) - 1)
        ptype, size = b45_shape(p["geometry"], p["name"])
        pid = f"p{i}"
        if ptype == "rod":
            parts.append(part(pid, "rod", color, 1, "flame" if mat == "flame" else mat, st,
                              frm=[x-0.55, y-0.3, z], to=[x+0.55, y+0.3, z], size=[0.045]))
            parts.append(part(pid+"-head", "cone", color, 1, "flame", st, [x+0.68, y+0.36, z],
                              [0.11, 0.3], rot=[0, 0, -60]))
        elif ptype == "tube":
            if "helix" in p["geometry"].lower():
                pts = [[x + 0.34*math.cos(j/8*2*math.pi), y - 0.55 + 1.1*j/48,
                        z + 0.34*math.sin(j/8*2*math.pi)] for j in range(49)]
            else:
                pts = [[x-0.7, y-0.45, z], [x, y+0.45, z+0.25], [x+0.7, y-0.45, z]]
            parts.append(part(pid, "tube", color, alpha, mat, st, points=pts, size=[0.05]))
        elif ptype == "sphere" and p["geometry"] in ("lensConvex", "lensConcave"):
            parts.append(part(pid, "sphere", color, alpha, mat, st, [x, y, z], size,
                              scale=[0.28, 1.35, 1.35]))
        elif ptype == "torus":
            parts.append(part(pid, "torus", color, alpha, mat, st, [x, y, z], size, rot=[0, 90, 0]))
        else:
            rot = [90, 0, 0] if ("dial" in p["geometry"] or "disc" in p["geometry"]) else None
            parts.append(part(pid, ptype, color, alpha, mat, st, [x, y, z], size, rot=rot))
        if p.get("dynamic"):
            parts[-1]["anim"] = {"kind": "move", "t0": 0.05, "t1": 0.95, "delta": [0, 0.16, 0]}
        labels.append(label(p["name"], [x, y + 0.95, 0.95], st, leader=[x, y, z], size=0.125))
    # 回路导线 / 光线 / 场线辉光
    if circuit:
        parts.append(part("wire-loop", "tube", [0.85, 0.5, 0.25], 1, "metal", -1,
                          points=[[-3.4, 0.75, -0.45], [3.4, 0.75, -0.45], [3.4, 2.5, -0.45],
                                  [-3.4, 2.5, -0.45], [-3.4, 0.75, -0.45]], size=[0.035]))
    if optics:
        for j, dy in enumerate((-0.55, 0.0, 0.55)):
            parts.append(part(f"ray{j}", "tube", [1, 0.85, 0.3], 0.95, "flame", 2,
                              points=[[-3.6, 1.45+dy, 0.3], [0, 1.45+dy*0.4, 0.3], [3.6, 1.45-dy, 0.3]],
                              size=[0.03]))
    if not circuit and not optics:
        for j, r in enumerate((1.1, 1.8, 2.5)):
            pts = [[r*math.cos(a/24*2*math.pi), 1.7 + r*0.62*math.sin(a/24*2*math.pi), 0.35]
                   for a in range(25)]
            parts.append(part(f"field{j}", "tube", [0.65, 0.55, 1], 0.85, "flame", 1,
                              points=pts, size=[0.028]))
    particles = []
    for ps in scene["particles"]:
        particles.append({"label": ps["identity"], "color": hexrgb(ps.get("color")), "r": 0.07,
                          "count": min(int(ps.get("count", 12)), 20), "speed": 1.2, "alpha": 1.0,
                          "step": 1, "path": [[-3.4, 0.75, 0.35], [3.4, 0.75, 0.35], [3.4, 2.5, 0.35],
                          [-3.4, 2.5, 0.35], [-3.4, 0.75, 0.35]] if circuit else
                          [[-3.6, 1.45, 0.45], [0, 1.9, 0.45], [3.6, 1.45, 0.45]],
                          "jitter": 0.05, "trail": True})
    exprs = B45_EXPR.get(scene["id"], [])
    formulas = []
    for i, r in enumerate(scene["readouts"]):
        e = exprs[i] if i < len(exprs) else None
        if e:
            unit = B45_UNIT_FIX.get(scene["id"], [None]*9)[i] or r["unit"]
            formulas.append({"name": r["label"], "expr": e, "unit": unit, "basis": r["formula"]})
    verdict = scene["verdict"]
    readouts = [{"text": "进程 {progPct}%：判定规则——" + verdict["rule"]},
                {"text": f"默认判定：{verdict['flipExample']['defaultResult'].get('verdict','')}；"
                         f"翻转判定：{verdict['flipExample']['flippedResult'].get('verdict','')}（拖参数实时看公式读数）"},
                {"text": "假设：" + str(scene["assumptions"])}]
    for fl in scene["fieldLinesAndRays"]:
        readouts.append({"text": "场线/光线：" + fl["desc"]})
    params = [{"k": p["id"], "label": p["label"] + (f" ({p['unit']})" if p["unit"] else ""),
               "min": p["min"], "max": p["max"], "step": p["step"], "def": p["value"]}
              for p in scene["parameters"]]
    params.append({"k": "prog", "label": "进程 (%)", "min": 0, "max": 100, "step": 5, "def": 50})
    return {
        "id": scene["id"], "kind": old["kind"], "subject": "physics",
        "grade": old.get("grade", "高二"), "name": old["name"], "kw": old.get("kw", ""),
        "desc": old.get("desc", ""), "formula": old.get("formula", ""),
        "point": f"考点：{scene['checkpoint']}", "q": old.get("q", ""),
        "engine": "scenekit", "params": params, "aliases": [],
        "data": {"scene": "physbench3d", "shape": scene["id"],
                 "steps": [s["title"] for s in steps],
                 "apparatus": "、".join(p["name"] for p in real[:6]),
                 "phenomenon": "；".join(scene["phenomenaChecklist"]),
                 "bench": {"parts": parts, "particles": particles, "labels": labels,
                           "readouts": readouts, "readoutFormulas": formulas,
                           "phenomena": [{"text": t, "at": round(0.12 + 0.76*i/max(len(scene["phenomenaChecklist"])-1, 1), 2),
                                          "step": min(i, len(steps)-1)}
                                         for i, t in enumerate(scene["phenomenaChecklist"])]}}}

# ---------------------------------------------------------------- B7 数学
def b7_pt(p, scale, cx, cz):
    return [(p[0]-cx)*scale, (p[2]-cz)*scale + 1.55, p[1]*scale]

def convert_b7(scene, old):
    pts_all = []
    for p in scene["parts"]:
        for k in ("from", "to", "pos", "center"):
            if k in p: pts_all.append(p[k])
        pts_all += p.get("points", [])
    xs = [p[0] for p in pts_all]; zs = [p[2] for p in pts_all]
    cx, cz = (min(xs)+max(xs))/2, (min(zs)+max(zs))/2
    span = max(max(xs)-min(xs), max(zs)-min(zs), 1)
    scale = min(7.6/span, 0.85)
    hl = {}
    for s in scene["steps"]:
        for pid in s["highlight"]:
            hl.setdefault(pid, s["index"]-1)
    parts, labels = bench_table(8.8, 3.2), []
    curve_path = None
    for p in scene["parts"]:
        st = hl.get(p["id"], min(max(p.get("step", 1)-1, 0), len(scene["steps"])-1))
        mat, color, alpha = mat_of(scene["materials"], p.get("material", ""))
        if p.get("color"): color = hexrgb(p["color"])
        if p.get("alpha") is not None: alpha = p["alpha"]
        kind = p["kind"]
        if kind == "label":
            if p["label"]:
                labels.append(label(p["label"], b7_pt(p["pos"], scale, cx, cz), st, "letter",
                                    leader=b7_pt(p["anchor"], scale, cx, cz) if "anchor" in p else None,
                                    size=0.15))
            continue
        if kind == "edge":
            a, b = b7_pt(p["from"], scale, cx, cz), b7_pt(p["to"], scale, cx, cz)
            if p.get("style") == "grid":
                parts.append(part(p["id"], "rod", [0.25, 0.32, 0.42], 0.55, "plastic", -1,
                                  frm=a, to=b, size=[0.012]))
            elif p.get("style") == "dashed":  # 隐藏棱虚线：分段
                for j in range(7):
                    t0, t1 = j/7, j/7 + 0.55/7
                    parts.append(part(f"{p['id']}-d{j}", "rod", color, 0.95, "plastic", st,
                                      frm=[a[i]+(b[i]-a[i])*t0 for i in range(3)],
                                      to=[a[i]+(b[i]-a[i])*t1 for i in range(3)], size=[0.03]))
            else:
                parts.append(part(p["id"], "rod", color, 1, "plastic", st, frm=a, to=b, size=[0.035]))
        elif kind == "arrow":
            a, b = b7_pt(p["from"], scale, cx, cz), b7_pt(p["to"], scale, cx, cz)
            parts.append(part(p["id"], "rod", color, 1, "flame", st, frm=a, to=b, size=[0.04]))
            d = [b[i]-a[i] for i in range(3)]; ln = math.sqrt(sum(v*v for v in d)) or 1
            tip = [b[i] + d[i]/ln*0.14 for i in range(3)]
            parts.append(part(p["id"]+"-head", "cone", color, 1, "flame", st, tip, [0.1, 0.28],
                              rot=[0, 0, -90] if abs(d[0]) > abs(d[1]) else [0, 0, 0]))
            if p["label"]:
                labels.append(label(p["label"], [b[0]+0.15, b[1]+0.2, b[2]+0.3], st, "letter", leader=b))
        elif kind == "point":
            parts.append(part(p["id"], "sphere", [1, 0.79, 0.24], 1, "metal", st,
                              b7_pt(p["pos"], scale, cx, cz), [max(p.get("radius", 0.09)*scale, 0.07)]))
        elif kind == "face":
            parts.append(part(p["id"], "face", color, alpha, "plastic", st,
                              points=[b7_pt(q, scale, cx, cz) for q in p["points"]], size=[0.02]))
        elif kind == "curveTube":
            pts = [b7_pt(q, scale, cx, cz) for q in p["points"]]
            if len(pts) > 48:
                pts = pts[::len(pts)//48 + 1]
            parts.append(part(p["id"], "tube", color, 1, "flame", st, points=pts,
                              size=[max(p.get("tubeRadius", 0.04)*scale, 0.03)]))
            if curve_path is None and len(pts) >= 4:
                curve_path = pts
        elif kind == "bar":
            c = b7_pt(p["center"], scale, cx, cz); s = p["size"]
            parts.append(part(p["id"], "box", color, 0.92, "plastic", st, c,
                              [s[0]*scale, s[2]*scale, s[1]*scale]))
        elif kind == "sphere":
            parts.append(part(p["id"], "sphere", color, min(alpha, 0.4), "glass", st,
                              b7_pt(p["center"], scale, cx, cz), [p["radius"]*scale]))
        elif kind == "cylinder":
            parts.append(part(p["id"], "cyl", color, min(alpha, 0.55), "glass", st,
                              b7_pt(p["center"], scale, cx, cz),
                              [p["radius"]*scale, p["radius"]*scale, p["height"]*scale]))
        elif kind == "cone":
            parts.append(part(p["id"], "cone", color, min(alpha, 0.55), "glass", st,
                              b7_pt(p["center"], scale, cx, cz),
                              [p["radius"]*scale, p["height"]*scale]))
        elif kind == "frustum":
            parts.append(part(p["id"], "cyl", color, min(alpha, 0.55), "glass", st,
                              b7_pt(p["center"], scale, cx, cz),
                              [p["radiusTop"]*scale, p["radiusBottom"]*scale, p["height"]*scale]))
        if p.get("label") and kind in ("sphere", "cylinder", "cone", "frustum", "bar", "curveTube"):
            c = b7_pt(p.get("center", p.get("points", [[0, 0, 0]])[0]), scale, cx, cz)
            labels.append(label(p["label"], [c[0], c[1]+0.75, 0.9], st, leader=c, size=0.13))
    if curve_path is None:
        curve_path = [[-3.2, 1.0, 0.5], [0, 2.4, 0.5], [3.2, 1.0, 0.5]]
    particles = [{"label": "动点 P 描迹", "color": [1, 0.36, 0.36], "r": 0.11, "count": 1,
                  "speed": 1.0, "alpha": 1.0, "step": 0, "path": curve_path[::max(len(curve_path)//16, 1)],
                  "jitter": 0.0, "trail": True}]
    formulas, readouts = [], []
    param_ids = {p["id"] for p in scene["params"]}
    for r in scene["readouts"]:
        if "expr" in r:
            vars_ = set(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", r["expr"])) - \
                    {"sqrt", "abs", "sin", "cos", "tan", "asin", "acos", "atan", "log", "exp",
                     "pi", "min", "max", "if", "else"}
            if vars_ <= param_ids:
                formulas.append({"name": r["label"], "expr": r["expr"].replace("**", "^"),
                                 "unit": r.get("unit", ""), "basis": r["formula"]})
            else:
                readouts.append({"text": f"{r['label']}：{r['formula']} = {r.get('value','')}{r.get('unit','')}（样本实测值）"})
        else:
            readouts.append({"text": f"{r['label']}：{r.get('textValue','')}（{r['formula']}；{r.get('condition','')}）"})
    readouts.insert(0, {"text": "进程 {progPct}%：" + (scene.get("note") or scene["equation"])})
    params = [{"k": p["id"], "label": p["label"] + (f" ({p['unit']})" if p["unit"] else ""),
               "min": p["min"], "max": p["max"], "step": p["step"], "def": p["default"]}
              for p in scene["params"]]
    params.append({"k": "prog", "label": "进程 (%)", "min": 0, "max": 100, "step": 5, "def": 50})
    return {
        "id": scene["id"], "kind": old["kind"], "subject": "math",
        "grade": old.get("grade", "高二"), "name": old["name"], "kw": old.get("kw", ""),
        "desc": old.get("desc", ""), "formula": scene["equation"],
        "point": old.get("point", f"考点：{scene['category']}"), "q": old.get("q", ""),
        "engine": "scenekit", "params": params, "aliases": scene.get("aliases", []),
        "data": {"scene": "mathbench3d", "shape": scene["id"],
                 "steps": [f"{s['title']}：{s['detail']}" for s in scene["steps"]],
                 "phenomenon": "；".join(scene["phenomena"]),
                 "bench": {"parts": parts, "particles": particles, "labels": labels,
                           "readouts": readouts, "readoutFormulas": formulas,
                           "phenomena": [{"text": t, "at": round(0.2 + 0.6*i/max(len(scene["phenomena"])-1, 1), 2),
                                          "step": min(i, len(scene["steps"])-1)}
                                         for i, t in enumerate(scene["phenomena"])]}}}

# ---------------------------------------------------------------- B8 探索器
CPK = {"H": ([0.95, 0.95, 0.95], 0.24), "C": ([0.25, 0.25, 0.25], 0.36),
       "O": ([1, 0.2, 0.2], 0.34), "N": ([0.2, 0.35, 1], 0.34),
       "Cl": ([0.2, 0.85, 0.2], 0.44), "S": ([1, 0.85, 0.2], 0.44),
       "P": ([1, 0.55, 0.1], 0.44)}
def convert_explorer(page):
    parts, labels, readouts = bench_table(8.6, 3.0), [], []
    tabs = []
    for vi, v in enumerate(page["data"]["variants"]):
        tabs.append({"tabId": v["variantId"], "label": v["label"],
                     "presetParams": {"variant": vi},
                     "readouts": [f"构型：{v['geometry']}，键角 {v['bondAngle']}",
                                  f"极性：{v['polarity']}，杂化：{v['hybridization']}",
                                  v["teachingNote"]],
                     "steps": v["steps"], "sourceOldIds": [v["oldId"]],
                     "aliases": v.get("aliases", [])})
        vs = show_eq("variant", vi)
        atoms = []
        for ai, a in enumerate(v["atoms"]):
            el, x, y, z = a[0], a[1], a[2], a[3]
            pos = [x*1.55, 1.85 + z*1.55, y*1.55]
            atoms.append(pos)
            col, r = CPK.get(el, ([0.8, 0.8, 0.8], 0.34))
            # 球棍（mode=0）/ 空间填充（mode=1，大球）/ 电子云（mode=2，半透明大球）
            parts.append(part(f"v{vi}-a{ai}", "sphere", col, 1, "plastic", 0, pos, [r],
                              show={**vs, "k2": "mode", "op2": "<=", "v2": 0} if False else
                              {"k": "variant", "op": ">=", "v": vi, "k2": "variant", "op2": "<=", "v2": vi}))
            # mode 由第二条件无法与 variant 三条件同存 -> 用 show3 扩展字段
            parts[-1]["show"]["k3"] = "mode"; parts[-1]["show"]["op3"] = "<="; parts[-1]["show"]["v3"] = 0
            big = copy.deepcopy(parts[-1]); big["id"] += "-fill"; big["size"] = [r*2.1]
            big["show"] = {"k": "variant", "op": ">=", "v": vi, "k2": "variant", "op2": "<=", "v2": vi,
                           "k3": "mode", "op3": ">=", "v3": 1}
            parts.append(big)
            labels.append(label(el, [pos[0]+0.3, pos[1]+0.3, pos[2]+0.4], 0, "letter",
                                leader=pos, show=vs))
        for bi, b in enumerate(v["bonds"]):
            a, c, order = atoms[b[0]], atoms[b[1]], b[2]
            if page["id"].endswith("organic-bond-explorer") and v["variantId"] == "benzene":
                order = 1  # 苯环键等同化，另加离域 π 环
            if order == 0:  # 氢键虚线
                for j in range(5):
                    t0, t1 = j/5, j/5 + 0.1
                    parts.append(part(f"v{vi}-hb{j}", "rod", [0.3, 0.85, 1], 1, "flame", 3,
                                      frm=[a[i]+(c[i]-a[i])*t0 for i in range(3)],
                                      to=[a[i]+(c[i]-a[i])*t1 for i in range(3)],
                                      size=[0.03], show=vs))
                continue
            offs = [0] if order == 1 else ([-0.09, 0.09] if order == 2 else [-0.13, 0, 0.13])
            for oi, off in enumerate(offs):
                parts.append(part(f"v{vi}-b{bi}-{oi}", "rod", [0.9, 0.9, 0.9], 1, "plastic", 1,
                                  frm=[a[0], a[1]+off, a[2]], to=[c[0], c[1]+off, c[2]],
                                  size=[0.055], show=vs))
        if v["variantId"] == "benzene":
            parts.append(part(f"v{vi}-pi", "torus", [0.3, 0.85, 1], 0.9, "flame", 2,
                              [0, 1.85, 0], [1.05, 0.045], rot=[90, 0, 0], show=vs))
            labels.append(label("离域大 π 键（六键等同）", [0, 3.3, 0.9], 2, "letter",
                                leader=[0, 2.2, 0], show=vs))
        # 孤电子对（中心原子上方小球对）
        for li in range(v.get("lonePairsOnCentralAtom", 0)):
            pos = [atoms[0][0] + (li-0.5)*0.55, atoms[0][1] + 0.62, atoms[0][2]]
            parts.append(part(f"v{vi}-lp{li}", "sphere", [1, 0.85, 0.25], 0.95, "flame", 1,
                              pos, [0.17],
                              show={"k": "variant", "op": ">=", "v": vi, "k2": "variant",
                                    "op2": "<=", "v2": vi, "k3": "lonePair", "op3": ">=", "v3": 1}))
        labels.append(label("孤电子对", [atoms[0][0], atoms[0][1]+1.05, 0.9], 1, "letter",
                            leader=atoms[0],
                            show={"k": "variant", "op": ">=", "v": vi, "k2": "variant",
                                  "op2": "<=", "v2": vi, "k3": "lonePair", "op3": ">=", "v3": 1}
                            if v.get("lonePairsOnCentralAtom") else vs))
        # 极性箭头（合成方向示意：中心 -> 配体质心）
        if len(atoms) > 1:
            cen = [sum(a[i] for a in atoms[1:])/len(atoms[1:]) for i in range(3)]
            parts.append(part(f"v{vi}-pol", "rod", [1, 0.45, 0.2], 1, "flame", 2,
                              frm=[atoms[0][0], atoms[0][1]-0.75, atoms[0][2]+0.5],
                              to=[cen[0], cen[1]-0.75, cen[2]+0.5], size=[0.05],
                              show={"k": "variant", "op": ">=", "v": vi, "k2": "variant",
                                    "op2": "<=", "v2": vi, "k3": "polarity", "op3": ">=", "v3": 1}))
            labels.append(label(f"极性：{v['polarity']}", [0, 0.55, 0.95], 2, "letter", show=vs))
        labels.append(label(f"{v['label']} · {v['geometry']} · 键角 {v['bondAngle']}",
                            [0, 3.85, 0.9], 0, "other", show=vs))
        readouts.append({"text": f"{v['label']}：{v['geometry']}，键角 {v['bondAngle']}，"
                                 f"{v['polarity']}，{v['hybridization']}。{v['teachingNote']}",
                         "show": vs})
    particles = [{"label": "e⁻ 电子云", "color": [0.3, 0.85, 1], "r": 0.07, "count": 10,
                  "speed": 1.4, "alpha": 0.95, "step": 3,
                  "path": [[1.7*math.cos(a/16*2*math.pi), 1.85+0.8*math.sin(a/16*2*math.pi),
                            0.8*math.sin(a/16*2*math.pi)] for a in range(17)],
                  "jitter": 0.0, "trail": True}]
    m = copy.deepcopy(page)
    m["aliases"] = page["data"].pop("aliases", [])
    m["data"] = {"scene": "mol-explorer3d", "shape": page["id"],
                 "steps": page["data"]["steps"], "phenomenon": page["desc"],
                 "tabs": tabs,
                 "bench": {"parts": parts, "particles": particles, "labels": labels,
                           "readouts": readouts,
                           "phenomena": [{"text": t, "at": round(0.2+0.6*i/3, 2), "step": min(i, 3)}
                                         for i, t in enumerate(
                                             ["数价层电子对定构型", "孤电子对压缩键角",
                                              "极性箭头合成判定", "球棍/填充/电子云对照"])]}}
    return m

# ---------------------------------------------------------------- 主流程
def main():
    old_packs = {}
    old_by_id = {}
    for f in sorted(glob.glob(os.path.join(IOS_PACKS, "*.json"))):
        name = os.path.basename(f)
        old_packs[name] = load(f)
        for m in old_packs[name]:
            old_by_id[m["id"]] = m
    print("old models", len(old_by_id))

    new_packs = {}
    upgraded = set()
    b1 = [normalize_bench_model(m) for m in load(os.path.join(WS, "3d-b1-chem/demo-chem-b1.json"))]
    new_packs["demo-chem-b1.json"] = b1
    b6 = [normalize_bench_model(m) for m in load(os.path.join(WS, "3d-b6-bio/demo-bio-b6.json"))]
    new_packs["demo-bio-b6.json"] = b6
    b3 = [convert_b3(load(f), old_by_id[load(f)["inventoryId"]])
          for f in sorted(glob.glob(os.path.join(WS, "3d-b3-phys/scenes/*.json")))]
    new_packs["demo-phys-b3.json"] = b3
    b45 = [convert_b45(load(f), old_by_id[load(f)["id"]])
           for f in sorted(glob.glob(os.path.join(WS, "3d-b45-em-optics/scenes/*.json")))]
    new_packs["demo-phys-b45.json"] = b45
    b7 = [convert_b7(load(f), old_by_id[load(f)["id"]])
          for f in sorted(glob.glob(os.path.join(WS, "3d-b7-math/scenes/*.json")))]
    # 抛物线四方向：复制部件旋转 90°×dir，show dir==k；焦点/准线演示件 showDef
    for m in b7:
        if m["id"] == "math-conic-parabola-up":
            bench = m["data"]["bench"]
            orig_parts = copy.deepcopy(bench["parts"]); orig_labels = copy.deepcopy(bench["labels"])
            for q in bench["parts"]:
                if q["id"] not in ("bench", "benchtop"):
                    q["show"] = {"k": "dir", "op": "<=", "v": 0}
            for q in bench["labels"]:
                q["show"] = {"k": "dir", "op": "<=", "v": 0}
            def rot_pt(pt, d):
                x, y, z = pt; cy = 1.55
                for _ in range(d):
                    x, y = -(y-cy), x+cy
                return [round(x, 3), round(y, 3), z]
            for d in (1, 2, 3):
                for q in copy.deepcopy(orig_parts):
                    if q["id"] in ("bench", "benchtop"): continue
                    q["id"] = f"{q['id']}-dir{d}"
                    q["show"] = show_eq("dir", d)
                    if "pos" in q: q["pos"] = rot_pt(q["pos"], d)
                    if "from" in q: q["from"] = rot_pt(q["from"], d)
                    if "to" in q: q["to"] = rot_pt(q["to"], d)
                    if "points" in q: q["points"] = [rot_pt(p, d) for p in q["points"]]
                    if q["type"] == "box" and "size" in q and d % 2 == 1:
                        q["size"] = [q["size"][1], q["size"][0], q["size"][2]]
                    bench["parts"].append(q)
                for q in copy.deepcopy(orig_labels):
                    q["show"] = show_eq("dir", d)
                    q["pos"] = rot_pt(q["pos"], d)
                    if "leader" in q: q["leader"] = rot_pt(q["leader"], d)
                    bench["labels"].append(q)
            bench["labels"].append(label("|PF| = d（定义演示）", [1.8, 3.6, 0.9], 0, "letter",
                                         show={"k": "showDef", "op": ">=", "v": 1}))
        if m["id"] == "math-chart-freq":
            tops = [[q["pos"][0], q["pos"][1] + q["size"][1]/2, 0.45]
                    for q in m["data"]["bench"]["parts"] if q["type"] == "box" and q["id"] not in ("bench", "benchtop")]
            if len(tops) >= 2:
                m["data"]["bench"]["parts"].append(
                    part("freq-polyline", "tube", [1, 0.6, 0.15], 1, "flame", 1,
                         points=sorted(tops), size=[0.04],
                         show={"k": "overlay", "op": ">=", "v": 1}))
                m["data"]["bench"]["labels"].append(
                    label("频率折线（组中值连线）", [0, 3.7, 0.9], 1, "letter",
                          show={"k": "overlay", "op": ">=", "v": 1}))
    new_packs["demo-math-b7.json"] = b7
    explorers = [convert_explorer(p) for p in load(os.path.join(WS, "3d-b8-merge/explorers.json"))["pages"]]
    new_packs["demo-b8-explorers.json"] = explorers
    for pack in new_packs.values():
        for m in pack: upgraded.add(m["id"])
    print("new/upgraded", {k: len(v) for k, v in new_packs.items()})

    # B8：先注入 tabs/别名（探索器已建），再删旧条目
    b8map = load(os.path.join(WS, "3d-b8-merge/b8-merge-map.json"))["entries"]
    delete_ids = {e["oldId"] for e in b8map if e.get("removeStandaloneEntry")
                  and not e["oldId"].startswith("builtin-")}
    print("delete standalone", len(delete_ids), sorted(delete_ids))
    host_tabs = load(os.path.join(WS, "3d-b8-merge/host-tabs.json"))["hosts"]
    aliases_map = load(os.path.join(WS, "3d-b8-merge/search-aliases.json"))["entries"]

    # 组装最终模型表（旧包修剪 + 新包）
    final = {}   # id -> model
    pack_of = {}
    for name, models in old_packs.items():
        for m in models:
            if m["id"] in upgraded or m["id"] in delete_ids:
                continue
            mm = copy.deepcopy(m); mm.setdefault("aliases", [])
            final[m["id"]] = mm; pack_of[m["id"]] = name
    for name, models in new_packs.items():
        for m in models:
            final[m["id"]] = m; pack_of[m["id"]] = name
    print("final data models", len(final))

    # 宿主 tabs + extraParams + 改名 + 预置修正到真实参数键
    preset_fix = {
        "math-func-comp-cos": {"sine": {"a": 1, "b": 1, "c": -1.57, "d": 0}},
        "phys-collision": {"elastic": {"collisionType": 0}},
        "bio-respiration": {"chem-equation": {"glu": 1, "o2": 1}},
        "math-func-quadratic": {"general-form": {"a": 1, "b": 0, "c": 0}},
    }
    for h in host_tabs:
        host = final.get(h["hostId"])
        if host is None:
            print("WARN host missing", h["hostId"]); continue
        if h.get("suggestedTitle"):
            host.setdefault("aliases", []).append(host["name"])
            host["name"] = h["suggestedTitle"]
        extra = []
        if h.get("extraParam"): extra.append(h["extraParam"])
        extra += h.get("extraParams", [])
        for t in h["tabs"]:
            if t.get("extraParam"): extra.append(t["extraParam"])
        for e in extra:
            if not any(p["k"] == e["k"] for p in host["params"]):
                host["params"].append(e)
        if h.get("removeParam"):
            rk = h["removeParam"].split("（")[0]
            host["params"] = [p for p in host["params"] if p["k"] != rk]
        tabs = []
        for t in h["tabs"]:
            preset = dict(t.get("presetParams", {}))
            preset.update(preset_fix.get(h["hostId"], {}).get(t["tabId"], {}))
            preset = {k: v for k, v in preset.items()
                      if any(p["k"] == k for p in host["params"])}
            tabs.append({"tabId": t["tabId"], "label": t["label"], "presetParams": preset,
                         "readouts": t.get("readouts", []), "steps": t.get("steps", []),
                         "sourceOldIds": t.get("sourceOldIds", []), "aliases": []})
        host["data"]["tabs"] = tabs
    # tab 别名：b8 map 条目 aliases 挂到对应 tab + 宿主 aliases
    for e in b8map:
        host = final.get(e["targetId"])
        if host is None: continue
        for a in e["aliases"]:
            if a not in host.setdefault("aliases", []):
                host["aliases"].append(a)
        for t in host["data"].get("tabs", []):
            if t["tabId"] == e.get("tabId"):
                for a in e["aliases"]:
                    if a not in t["aliases"]: t["aliases"].append(a)
    # 全量搜索别名（207 旧名）：tokens 挂 target
    for e in aliases_map:
        host = final.get(e["targetId"])
        if host is None: continue
        for tok in e["searchTokens"]:
            if tok not in host.setdefault("aliases", []):
                host["aliases"].append(tok)
        for t in host["data"].get("tabs", []):
            if t["tabId"] == e.get("tabId"):
                for tok in e["searchTokens"]:
                    if tok not in t["aliases"]: t["aliases"].append(tok)

    # 写出：旧包（修剪后）+ 新包，双端字节一致
    out_packs = {}
    for name in old_packs:
        out_packs[name] = [final[m["id"]] for m in old_packs[name]
                           if m["id"] in final and pack_of[m["id"]] == name]
    for name, models in new_packs.items():
        out_packs[name] = [final[m["id"]] for m in models]
    for name, models in out_packs.items():
        text = json.dumps(models, ensure_ascii=False, separators=(",", ":"))
        for d in (IOS_PACKS, AND_PACKS):
            with open(os.path.join(d, name), "w", encoding="utf-8") as f:
                f.write(text)
        print(name, len(models), len(text))
    total = sum(len(v) for v in out_packs.values())
    print("TOTAL", total)
    assert total == 172, total

if __name__ == "__main__":
    main()
