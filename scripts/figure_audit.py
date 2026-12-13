#!/usr/bin/env python3
"""图依赖无图审计 + 入库闸门（2026-12-12 用户实证致命缺陷后建立）。

用法:
  python3 scripts/figure_audit.py            # 全库审计, 写 shared-data/FIGURE-AUDIT.md
  python3 scripts/figure_audit.py --gate f1.json [f2.json...]
      # 入库闸门: 新题文件图依赖无 figure 且不在 unable 清单 -> 退出码 1 拦截
口径: stem/options 含图依赖标记且 figure 为空 = 缺陷; figure-packs/*-unable.json
      明示无法重绘的题单独计数, 不算已修复。
"""
import json, glob, re, sys, collections, os

ROOT = os.path.join(os.path.dirname(__file__), '..')
PAT = re.compile(r'如图|见图|下图|图中|图示|如图所示|图甲|图乙|图丙|图丁|图[1-6①②③④]')
PHRASE = re.compile(r'见原卷|原卷图(?![片面])|见原图')  # 2026-12-13 清零, 入库再现即拦截

def load_questions(paths):
    for f in paths:
        d = json.load(open(f))
        qs = d.get('questions', []) if isinstance(d, dict) else d
        if isinstance(qs, dict):
            qs = list(qs.values())
        for q in qs:
            if isinstance(q, dict) and 'stem' in q:
                yield f, q

def is_fig_dependent(q):
    text = str(q.get('stem', '')) + ' ' + ' '.join(q.get('options') or [])
    return bool(PAT.search(text))

def unable_ids():
    ids = {}
    for f in glob.glob(os.path.join(ROOT, 'shared-data/figure-packs/*-unable.json')):
        for item in json.load(open(f)):
            ids[item['id']] = item.get('reason', '')
    return ids

def audit():
    files = (glob.glob(os.path.join(ROOT, 'shared-data/papers-structured/*.json'))
             + glob.glob(os.path.join(ROOT, 'shared-data/mock-papers/*.json'))
             + glob.glob(os.path.join(ROOT, 'shared-data/questions/*.json')))
    unable = unable_ids()
    total = figdep = withfig = 0
    missing = []
    by_subject = collections.Counter()
    for f, q in load_questions(files):
        total += 1
        if is_fig_dependent(q):
            figdep += 1
            if q.get('figure'):
                withfig += 1
            elif q['id'] in unable:
                by_subject[(q.get('subject'), 'unable')] += 1
            else:
                missing.append((q['id'], q.get('subject'), os.path.basename(f)))
                by_subject[(q.get('subject'), 'missing')] += 1
    lines = ['# 图依赖无图审计（scripts/figure_audit.py 生成）', '',
             f'- 全库题数: {total}', f'- 图依赖题: {figdep}',
             f'- 已有图示: {withfig}',
             f'- 明示无法重绘(unable): {sum(v for (s,k),v in by_subject.items() if k=="unable")}',
             f'- 图依赖无图(缺陷): {len(missing)}', '', '## 分科缺陷/无法重绘']
    for (s, k), v in sorted(by_subject.items(),key=lambda kv:str(kv[0])):
        lines.append(f'- {s} {k}: {v}')
    lines += ['', '## 缺陷清单（id / 科目 / 文件）']
    lines += [f'- {i} / {s} / {f}' for i, s, f in missing]
    lines += ['', '## 无法重绘清单（id / 原因）']
    lines += [f'- {i} / {r}' for i, r in sorted(unable.items())]
    out = os.path.join(ROOT, 'shared-data/FIGURE-AUDIT.md')
    open(out, 'w').write('\n'.join(lines) + '\n')
    print(f'total={total} figdep={figdep} withfig={withfig} unable={len(unable)} missing={len(missing)}')
    print('wrote', out)
    return len(missing)

def gate(paths):
    unable = unable_ids()
    bad = []
    for f in paths:
        if PHRASE.search(open(f, encoding='utf-8', errors='ignore').read()):
            print(f'入库闸门拦截: {f} 含「见原卷」类文案（图必须随题走: 补 figure 或登记 unable+figureNote）')
            return 1
    for f, q in load_questions(paths):
        if is_fig_dependent(q) and not q.get('figure') and q['id'] not in unable:
            bad.append((q['id'], f))
    if bad:
        print(f'入库闸门拦截: {len(bad)} 道图依赖无图题（补 figure 或登记 unable 后再入库）')
        for i, f in bad:
            print(' -', i, f)
        return 1
    print('入库闸门通过: 无图依赖无图题')
    return 0

if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[1] == '--gate':
        sys.exit(gate(sys.argv[2:]))
    audit()
