#!/usr/bin/env python3
"""把 shared-data/figure-packs/*.json 的 {id: svg} 注入三镜像题库 figure 字段。
镜像: shared-data / ios Resources / android assets。幂等, 可重复跑。"""
import json, glob, os, sys
import xml.etree.ElementTree as ET

ROOT = os.path.join(os.path.dirname(__file__), '..')
MIRRORS = ['shared-data', 'ios/StudyBot/Resources', 'android/app/src/main/assets']
SUBDIRS = ['papers-structured', 'mock-papers', 'questions']

def main():
    figures = {}
    for f in glob.glob(os.path.join(ROOT, 'shared-data/figure-packs/*.json')):
        if f.endswith('-unable.json'):
            continue
        pack = json.load(open(f))
        for qid, svg in pack.items():
            ET.fromstring(svg)  # 合法性校验, 坏图直接报错停
            figures[qid] = svg
    print(f'figure packs: {len(figures)} figures')
    injected = 0
    seen = set()
    for mirror in MIRRORS:
        for sub in SUBDIRS:
            for f in glob.glob(os.path.join(ROOT, mirror, sub, '*.json')):
                d = json.load(open(f))
                qs = d.get('questions', []) if isinstance(d, dict) else d
                if isinstance(qs, dict):
                    qs = list(qs.values())
                changed = False
                for q in qs if isinstance(qs, list) else []:
                    if isinstance(q, dict) and q.get('id') in figures:
                        if q.get('figure') != figures[q['id']]:
                            q['figure'] = figures[q['id']]
                            changed = True
                        if mirror == 'shared-data':
                            seen.add(q['id'])
                if changed:
                    json.dump(d, open(f, 'w'), ensure_ascii=False, indent=1)
                    injected += 1
    missing = set(figures) - seen
    print(f'files updated: {injected}; figures matched in shared-data: {len(seen)}')
    if missing:
        print(f'WARNING unmatched ids: {sorted(missing)[:20]} ({len(missing)})')
        return 1
    return 0

if __name__ == '__main__':
    sys.exit(main())
