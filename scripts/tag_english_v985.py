#!/usr/bin/env python3
"""v9.85 英语细标签补齐: 父标签/同义检索标签增补（只增 tags，幂等）。
Victoria 2026-12-13 00:15 明确同意本轮合入处理。
"""
import json, glob, os, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ['shared-data', 'android/app/src/main/assets', 'ios/StudyBot/Resources']
RULES = [
    ('应用文', '写作'), ('书面表达', '写作'), ('书面表达', '应用文'),
    ('应用文写作', '写作'), ('应用文写作', '应用文'),
    ('阅读理解', '英语阅读'), ('细节理解', '信息定位'),
    ('听力', '听力理解'), ('听力理解', '听力'),
    ('完形填空', '语言运用'), ('语法填空', '语言运用'),
    ('七选五', '阅读理解'), ('读后续写', '写作'), ('概要写作', '写作'),
]
def main():
    changed_q = 0; added = 0
    for mir in MIRRORS:
        for sub in ['mock-papers']:
            for f in sorted(glob.glob(os.path.join(ROOT, mir, sub, '*.json'))):
                if f.endswith('index.json'): continue
                with open(f, encoding='utf-8') as fh: d = json.load(fh)
                dirty = False
                for q in d.get('questions', []) if isinstance(d, dict) else []:
                    if q.get('subject') != '英语': continue
                    tags = list(dict.fromkeys(q.get('tags') or []))
                    before = len(tags)
                    for src, parent in RULES:
                        if src in tags and parent not in tags: tags.append(parent)
                    if len(tags) != before:
                        q['tags'] = tags; dirty = True
                        if mir == 'shared-data':
                            changed_q += 1; added += len(tags) - before
                if dirty:
                    with open(f, 'w', encoding='utf-8') as fh:
                        json.dump(d, fh, ensure_ascii=False, indent=1, sort_keys=True); fh.write('\n')
    print('english fine tags: changed questions', changed_q, 'added tag instances', added)
if __name__ == '__main__':
    main()
