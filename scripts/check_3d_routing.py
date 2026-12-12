#!/usr/bin/env python3
"""3D 路由/答案截断闸门：标杆真3D、错配叠加清零、答案展开不截断。"""
import json,glob,pathlib,sys
root=pathlib.Path(__file__).resolve().parent.parent
ms=[]
for f in sorted(glob.glob(str(root/'shared-data/demo-packs/demo-*.json'))):
    ms+=json.load(open(f))
bench=['chem-galvanic-ext','chem-rxn-ethylene-3d','chem-esterification','chem-na-water','chem-cl2-prep',
'phys-centripetal','phys-em-induction','bio-dna','bio-photosynthesis','math-conic-section','math-solid-cube-section']
by={m['id']:m for m in ms}; bad=[]
for b in bench:
    m=by.get(b)
    if not m or m.get('engine')!='scenekit': bad.append(f'benchmark not scenekit: {b}')
scenekit=sum(1 for m in ms if m.get('engine')=='scenekit')
geo=[m for m in ms if m.get('engine')!='scenekit']
if len(geo)!=16 or any(m.get('subject')!='geo' for m in geo): bad.append(f'non-scenekit not only geo16: {len(geo)}')
for p in ['ios/StudyBot/Stores.swift','android/app/src/main/java/com/tifen/review/ui/screens/DemoScreen.kt']:
    t=(root/p).read_text()
    for dup in ['builtin-galvanic','builtin-collision']:
        if dup in t: bad.append(f'{p} still has duplicate {dup}')
for p in ['ios/StudyBot/DemoViews.swift','android/app/src/main/java/com/tifen/review/ui/screens/DemoScreen.kt']:
    t=(root/p).read_text()
    if 'model.data.scene' not in t: bad.append(f'{p} lab scene not gated by explicit scene')
for p in ['ios/StudyBot/SearchViews.swift','ios/StudyBot/ExerciseViews.swift']:
    t=(root/p).read_text()
    if 'DisclosureGroup("' in t: bad.append(f'{p} still DisclosureGroup answer')
print(f'models data={len(ms)} scenekit={scenekit} geo2d={len(geo)} benchmarks={len(bench)}+builtin-projectile')
print('BAD',bad) if bad else print('OK routing gate')
sys.exit(1 if bad else 0)
