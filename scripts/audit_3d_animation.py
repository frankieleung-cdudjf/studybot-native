#!/usr/bin/env python3
"""StudyBot 3D 图形演示动画全量审计（205 模型 = 真3D 185 + 地理2D 16 + 内置 4）。

逐模型判定三件事（双端 iOS/Android 分别判定）：
1. 播放驱动：详情页定时器是否对该模型推进 progress（而非仅 groove3d）；
2. 场景随进程变化：场景构建函数是否引用 progress，或有进程动态层 overlay 覆盖；
3. 滑杆联动：progress 与 params["prog"] 是否双向同步（单数据源）。
输出每科/每场景计数与未通过模型清单。退出码 0 = 全量通过。
"""
import json, glob, re, collections, sys, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def funcs(path, pat):
    src = open(os.path.join(ROOT, path)).read(); out = {}
    for m in re.finditer(pat, src):
        start = src.index('{', m.start()); depth = 0; i = start
        while i < len(src):
            if src[i] == '{': depth += 1
            elif src[i] == '}':
                depth -= 1
                if depth == 0: break
            i += 1
        out[m.group(1)] = src[start:i]
    return out, src

SCENE2FN = {'field3d':'buildField','sphere3d':'buildSphere','reaction3d':'buildReaction',
 'mitosis3d':'buildMitosis','groove3d':'buildGroove','circuit3d':'buildCircuit',
 'magnet3d':'buildMagnet','lens3d':'buildLens','drop3d':'buildDrop','efield3d':'buildEfield',
 'track3d':'buildTrack','piston3d':'buildPiston','wave3d':'buildWave','orbit3d':'buildOrbit',
 'vessel3d':'buildVessel','decay3d':'buildDecay','pendulum3d':'buildPendulum',
 'doubleslit3d':'buildDoubleslit','collision3d':'buildCollision','solid3d':'buildSolid',
 'mol3d':'buildMol','lattice3d':'buildLattice','beaker3d':'buildBeaker',
 'electro3d':'buildElectro','plant3d':'buildPlant','curve3d':'buildCurve','bio3d':'buildBio',
 'chembench3d':'buildChemBench','biobench3d':'buildChemBench','physbench3d':'buildChemBench',
 'mathbench3d':'buildChemBench','mol-explorer3d':'buildChemBench'}

def overlay_scenes(src, marker):
    """动态层函数里 switch/case 覆盖的场景集合。"""
    m = re.search(marker, src)
    if not m: return set()
    body = src[m.start():m.start()+12000]
    return set(re.findall(r'"(\w+3d)"', body))

def main():
    models = []
    for f in sorted(glob.glob(os.path.join(ROOT, 'ios/StudyBot/Resources/demo-packs/*.json'))):
        models += json.load(open(f))
    builtin = 1  # Stores.builtinDemos: 只留平抛（B8 其余并入宿主页签）
    true3d = [m for m in models if m.get('engine') == 'scenekit']
    geo = [m for m in models if m.get('engine') != 'scenekit']
    ios_f, ios_src = funcs('ios/StudyBot/True3DViews.swift', r'private func (build\w+)\(\)')
    and_f, and_src = funcs('android/app/src/main/java/com/tifen/review/ui/screens/True3DView.kt',
                           r'private fun (build\w+)\(')
    demo_ios = open(os.path.join(ROOT, 'ios/StudyBot/DemoViews.swift')).read()
    demo_and = open(os.path.join(ROOT, 'android/app/src/main/java/com/tifen/review/ui/screens/DemoScreen.kt')).read()

    # 播放驱动：定时器是否被 scene == groove3d 限定
    ios_driver_all = 'guard playing' in demo_ios and 'guard playing, model.data.scene == "groove3d"' not in demo_ios
    and_driver_all = 'LaunchedEffect(playing, model.id)' in demo_and and 'scene != "groove3d" || !playing' not in demo_and
    # 滑杆联动：progress -> params["prog"] 回写
    ios_sync = 'params["prog"] = progress * 100' in demo_ios
    and_sync = 'params["prog"] = (progress * 100f).toDouble()' in demo_and
    ios_overlay = overlay_scenes(ios_src, r'func buildProgressOverlay')
    and_overlay = overlay_scenes(and_src, r'fun buildProgressOverlay')

    def scene_dynamic(m, fns, overlay, pat):
        scene = m['data'].get('scene')
        if scene in overlay: return True
        body = fns.get(SCENE2FN.get(scene, ''), '')
        # 构建函数引用 progress（或 prog 参数且已同步）即随进程变化
        return bool(re.search(pat, body))

    rows = []
    for m in true3d:
        rows.append((m, scene_dynamic(m, ios_f, ios_overlay, r'\bprogress\b|\bprog\b'),
                        scene_dynamic(m, and_f, and_overlay, r'effProgress|\bprog\b')))
    ios_dyn = sum(1 for _, a, _ in rows if a); and_dyn = sum(1 for _, _, b in rows if b)
    print(f"模型总数 {len(models)+builtin} = 真3D {len(true3d)} + 地理2D {len(geo)} + 内置 {builtin}")
    print(f"科目分布 {dict(collections.Counter(m['subject'] for m in models))} + 内置 physics1")
    print(f"iOS  播放驱动全量: {ios_driver_all} | 场景随进程变化: {ios_dyn}/{len(true3d)} | 滑杆prog同步: {ios_sync} | overlay场景: {sorted(ios_overlay)}")
    print(f"安卓 播放驱动全量: {and_driver_all} | 场景随进程变化: {and_dyn}/{len(true3d)} | 滑杆prog同步: {and_sync} | overlay场景: {sorted(and_overlay)}")
    by_scene = collections.Counter(m['data']['scene'] for m in true3d)
    print("场景计数:", dict(by_scene.most_common()))
    bad = [(m['id'], m['data']['scene'], a, b) for m, a, b in rows if not (a and b)]
    print(f"场景静态（任一端不随进程）: {len(bad)}")
    for b in bad: print("  STATIC", *b)
    ok = ios_driver_all and and_driver_all and ios_sync and and_sync and not bad
    print("AUDIT", "PASS 全量播放驱动+场景动态+滑杆联动" if ok else "FAIL")
    return 0 if ok else 1

if __name__ == '__main__':
    sys.exit(main())
