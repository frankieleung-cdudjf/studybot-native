#!/usr/bin/env python3
"""每科5000道按册/章配额 + 现有分布统计（v9.50 Lane G，用户14:05分配原则）。

原则：不为凑5000凑数；重点章权重高但单章上限500道（10%）、冷门章保底60道，
尽量均衡。权重=章内模块考频（高频3/中频2/低频1）求和，归一化到5000。
分布归类：checkpointTags原文名→章；否则tags/题干匹配模块名与keywords；
归不了计未归类。英语无catalog模块，按题型板块配额。
用法：python3 scripts/quota_stats.py  # 生成 shared-data/QUOTA-5000.md 并打印摘要
"""
import json, glob, collections, os

ROOT = os.path.join(os.path.dirname(__file__), '..')
SUBJ = {'math': '数学', 'physics': '物理', 'chem': '化学', 'bio': '生物'}
FREQ = {'高频': 3, '中频': 2, '低频': 1}
CAP, FLOOR, TOTAL = 500, 60, 5000
ENG_QUOTA = {'听力': 600, '阅读理解': 1400, '七选五': 400, '完形填空': 800,
             '语法填空': 700, '写作': 800, '词汇与语法': 300}

def load(p):
    with open(os.path.join(ROOT, p), encoding='utf-8') as f:
        return json.load(f)

def questions():
    qs = []
    for pat, kind in [('shared-data/papers-structured/*.json', '真题'),
                      ('shared-data/mock-papers/*.json', '模拟')]:
        for f in sorted(glob.glob(os.path.join(ROOT, pat))):
            if f.endswith('index.json'):
                continue
            for q in load(os.path.relpath(f, ROOT)).get('questions', []):
                q['_kind'] = kind
                qs.append(q)
    return qs

def allocate(weights):
    """归一化到TOTAL，单章上限CAP、保底FLOOR，迭代修正后最大余数取整。"""
    quota = {k: TOTAL * w / sum(weights.values()) for k, w in weights.items()}
    for _ in range(50):
        quota = {k: min(CAP, max(FLOOR, v)) for k, v in quota.items()}
        diff = TOTAL - sum(quota.values())
        if abs(diff) < 0.5:
            break
        free = [k for k, v in quota.items() if (diff > 0 and v < CAP) or (diff < 0 and v > FLOOR)]
        if not free:
            break
        for k in free:
            quota[k] += diff * weights[k] / sum(weights[k] for k in free)
    ints = {k: int(v) for k, v in quota.items()}
    rem = TOTAL - sum(ints.values())
    for k in sorted(quota, key=lambda k: quota[k] - ints[k], reverse=True):
        if rem <= 0:
            break
        if ints[k] < CAP:
            ints[k] += 1
            rem -= 1
    return ints

def main():
    catalog = load('shared-data/review-catalog.json')
    qs = questions()
    lines = ['# 每科 5000 道按册/章配额与现有分布（v9.50，用户 14:05 分配原则）', '',
             '原则：不为凑 5000 凑数；重点章权重高但单章上限 500 道（10%）、单册不堆积，'
             '冷门章保底 60 道，尽量均衡。权重 = 章内模块考频（高频3/中频2/低频1）求和后归一化。'
             '后续入库优先补缺口大的章节，接近/超过配额的章节降优先级（高质量新卷除外）。',
             '分布归类：化学题 tags 含「化学工具」者优先归「化学工具」章（v9.73 修正：历轮按化学工具'
             '入库的实验仪器/基本操作与周期表工具题 checkpointTags 挂的是关联考点、首命中落在其他章，'
             '致化学工具长期只计 10 题；按入库主标签归类后总数不变、仅章间迁移）；'
             '其余 checkpointTags 原文名→章；否则 tags/题干匹配模块名与 keywords；归不了计未归类。'
             '英语无 catalog 模块，按题型板块配额。重跑：`python3 scripts/quota_stats.py`。', '']
    summary = {}
    for code, name in SUBJ.items():
        mods = [m for m in catalog['modules'] if m['subject'] == code]
        chapters = collections.OrderedDict()
        for m in mods:
            chapters.setdefault(m['chapter'], []).append(m)
        weights = {ch: sum(FREQ.get(m.get('frequency'), 2) for m in ms)
                   for ch, ms in chapters.items()}
        quota = allocate(weights)
        point2ch = {p['name']: m['chapter'] for m in mods for p in m['points']}
        matchers = []
        for m in mods:
            keys = [m['name']] + [k.strip() for k in (m.get('keywords') or '').split('·') if len(k.strip()) >= 2]
            matchers.append((m['chapter'], keys))
        dist, unclass = collections.Counter(), 0
        sub_qs = [q for q in qs if q['subject'] == name]
        for q in sub_qs:
            # v9.73 化学工具归类修正：入库主标签含「化学工具」优先归化学工具章，
            # 不再被 checkpointTags 首命中的关联考点章截走（总数不变）。
            if code == 'chem' and any('化学工具' in t for t in (q.get('tags') or [])):
                dist['化学工具'] += 1
                continue
            ch = next((point2ch[t] for t in (q.get('checkpointTags') or []) if t in point2ch), None)
            if not ch:
                hay = ' '.join(q.get('tags') or []) + ' ' + (q.get('stem') or '')
                best, blen = None, 0
                for c, keys in matchers:
                    for k in keys:
                        if k in hay and len(k) > blen:
                            best, blen = c, len(k)
                ch = best
            if ch:
                dist[ch] += 1
            else:
                unclass += 1
        rows = sorted(chapters, key=lambda ch: dist[ch] / quota[ch])
        summary[name] = (len(sub_qs), unclass, rows, quota, dist)
        lines += [f'## {name}（现有 {len(sub_qs)} 题，未归类 {unclass}，配额完成度 {len(sub_qs)/TOTAL:.1%}）', '',
                  '| 册/章 | 主要模块 | 配额 | 现有 | 完成度 | 缺口 |', '|---|---|---|---|---|---|']
        for ch in chapters:
            names = '、'.join(m['name'] for m in chapters[ch][:3])
            lines.append(f'| {ch} | {names}… | {quota[ch]} | {dist[ch]} | {dist[ch]/quota[ch]:.0%} | {quota[ch]-dist[ch]} |')
        lines += ['', f'最缺 3 章：' + '；'.join(f'{ch}（{dist[ch]}/{quota[ch]}）' for ch in rows[:3]),
                  f'最满 3 章：' + '；'.join(f'{ch}（{dist[ch]}/{quota[ch]}）' for ch in rows[-3:][::-1]), '']
    # 英语
    eng = [q for q in qs if q['subject'] == '英语']
    dist, unclass = collections.Counter(), 0
    for q in eng:
        hay = ' '.join(q.get('tags') or []) + ' ' + (q.get('type') or '') + ' ' + (q.get('stem') or '')[:60]
        # 具体板块优先：七选五/写作题常同时带「阅读理解」标签，先匹配具体板块再落阅读
        hit = next((k for k in ['七选五','完形填空','语法填空','听力','写作','词汇与语法','阅读理解'] if k in hay), None)
        if hit:
            dist[hit] += 1
        else:
            unclass += 1
    rows = sorted(ENG_QUOTA, key=lambda k: dist[k] / ENG_QUOTA[k])
    summary['英语'] = (len(eng), unclass, rows, ENG_QUOTA, dist)
    lines += [f'## 英语（现有 {len(eng)} 题，未归类 {unclass}，配额完成度 {len(eng)/TOTAL:.1%}）', '',
              '| 板块 | 配额 | 现有 | 完成度 | 缺口 |', '|---|---|---|---|---|']
    for k, v in ENG_QUOTA.items():
        lines.append(f'| {k} | {v} | {dist[k]} | {dist[k]/v:.0%} | {v-dist[k]} |')
    lines += ['', '最缺 3 板块：' + '；'.join(f'{k}（{dist[k]}/{ENG_QUOTA[k]}）' for k in rows[:3]),
              '最满 3 板块：' + '；'.join(f'{k}（{dist[k]}/{ENG_QUOTA[k]}）' for k in rows[-3:][::-1]), '',
              '## 后续入库优先级', '',
              '按各科「最缺」章节/板块优先补；完成度 ≥80% 的章节降优先级；'
              '新入库题逐题多标签（tags+checkpointTags）以便本统计逐轮精确化。']
    out = os.path.join(ROOT, 'shared-data/QUOTA-5000.md')
    with open(out, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines) + '\n')
    for name, (n, u, rows, quota, dist) in summary.items():
        print(f"{name}: 现有{n} 未归类{u} 完成度{n/TOTAL:.1%} "
              f"最缺{[f'{c} {dist[c]}/{quota[c]}' for c in rows[:3]]} "
              f"最满{[f'{c} {dist[c]}/{quota[c]}' for c in rows[-3:][::-1]]}")
    print('wrote', out)

if __name__ == '__main__':
    main()
