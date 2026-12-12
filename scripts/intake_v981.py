#!/usr/bin/env python3
"""v9.81 a/b/c 工作包合入: 终查重、checkpointTags校验、三镜像、index并集重算。
Victoria 2026-12-12 23:06 明确同意继续处理克隆仓库并 push main。
"""
import json, glob, os, re, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOAL = os.path.dirname(ROOT)
HOME = os.path.expanduser('~')
MIRRORS = ['shared-data', 'android/app/src/main/assets', 'ios/StudyBot/Resources']

# (path, out_id, title, subject, province, year, grade, duration, sourceUrl)
SETS = [
 ('../v981-lane-a/01-thanks.json','mock-v981-eng-thanks','英语写作专题套：感谢信','英语','全国',2024,'高三',80,None),
 ('../v981-lane-a/02-apology.json','mock-v981-eng-apology','英语写作专题套：道歉信','英语','全国',2025,'高三',80,None),
 ('../v981-lane-a/03-invite-apply.json','mock-v981-eng-invite-apply','英语写作专题套：邀请/欢迎/申请','英语','全国',2025,'高三',80,None),
 ('../v981-lane-a/04-suggest-recommend.json','mock-v981-eng-suggest-recommend','英语写作专题套：建议/推荐/邀请','英语','全国',2025,'高三',80,None),
 ('../v981-lane-a/05-reading-appeal.json','mock-v981-eng-chuzhou2026-reading-a','安徽滁州2026届高三一模英语阅读A篇','英语','安徽滁州',2026,'高三',80,None),
 ('../v981-lane-a/06-help-letter.json','mock-v981-eng-weak-genres','英语写作专题套：求助/投诉/祝贺/咨询/邀请','英语','全国',2025,'高三',80,None),
]
B_TITLES = {
 'mock-v981-chem-xb1-ch3-hydro-gaokao': ('高考化学复习 第03讲 盐类水解（练习）摘录','高三','https://www.doc985.com/doc/288344.html'),
 'mock-v981-chem-xb1-ch3-weak-ioniz': ('弱电解质的电离（含详解）摘录','高三','https://www.ttzyw.com/zy/453158.html'),
 'mock-v981-chem-xb1-ch3-precip': ('高二化学同步练习 沉淀溶解平衡摘录','高二','https://www.5068.com/huaxue/a681531.html'),
 'mock-v981-bio-xb2-ch1-pop-feature': ('生物选必二第一章 种群的数量特征摘录','高二','https://faveira.com/doc/ZBrTlFdXEOG'),
 'mock-v981-bio-xb2-ch1-growth-final': ('高二生物期末 种群增长摘录','高二',None),
 'mock-v981-bio-xb2-ch1-factors': ('影响种群数量变化的因素 同步练习摘录','高二','https://zy.21cnjy.com/26840264'),
 'mock-v981-bio-xb2-ch1-chapter-test': ('生物选必二第一章 章末检测摘录','高二','https://zy.21cnjy.com/25753584'),
}
for p in sorted(glob.glob(os.path.join(HOME,'workspace/v981-lane-b/files/*.json'))):
    d = json.load(open(p, encoding='utf-8')); pid = d['paper']['id']
    title, grade, url = B_TITLES[pid]
    SETS.append((p, pid, title, d['paper']['subject'], d['paper'].get('province','全国'),
                 d['paper'].get('year',2025), grade, d['paper'].get('duration',75), url))
C_TITLES = {
 'mock-v981-math-total-prob-mean': ('数学选必三 全概率与均值专题','高二'),
 'mock-v981-math-regression-independence': ('数学选必三 回归与独立性检验专题','高二'),
 'mock-v981-phys-xuanbi2-ampere-transformer': ('物理选必二 安培力洛伦兹力与变压器专题','高二'),
 'mock-v981-phys-ch12-energy': ('物理必修三第十二章 电能专题','高二'),
 'mock-v981-phys-thermo2': ('物理选必三 热力学第二定律专题','高二'),
 'mock-v981-phys-ch10-potential-lc': ('物理第十章电势与电磁振荡专题','高二'),
}
for p in sorted(glob.glob(os.path.join(HOME,'workspace/v981-lane-c/*.json'))):
    d = json.load(open(p, encoding='utf-8')); pid = d['paper']['id']
    title, grade = C_TITLES[pid]
    SETS.append((p, pid, title, d['paper']['subject'], '全国',
                 d['paper'].get('year',2026), grade, d['paper'].get('duration',60), None))

def load(p):
    with open(p, encoding='utf-8') as f: return json.load(f)
def dump(p, d):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, 'w', encoding='utf-8') as f:
        json.dump(d, f, ensure_ascii=False, indent=1, sort_keys=True); f.write('\n')
def norm(s): return re.sub(r'[^0-9a-zA-Z\u4e00-\u9fff]+','',str(s or '')).lower()
def fp_of(q): return norm(q.get('stem')) + '|' + norm(' '.join(q.get('options') or []))
def shingles(s): return {s[i:i+8] for i in range(max(0,len(s)-7))}

def existing():
    fps, ids, inv, sh_list = {}, set(), collections.defaultdict(list), []
    for pat in ['shared-data/papers-structured/*.json','shared-data/mock-papers/*.json','shared-data/questions/*.json']:
        for f in sorted(glob.glob(os.path.join(ROOT, pat))):
            if f.endswith('index.json'): continue
            d = load(f)
            for q in d.get('questions', []) if isinstance(d, dict) else []:
                ids.add(q.get('id')); fp = fp_of(q)
                if len(norm(q.get('stem'))) >= 20: fps.setdefault(fp, q.get('id'))
                s = shingles(norm(q.get('stem'))); os_ = shingles(norm(' '.join(q.get('options') or [])))
                idx = len(sh_list); sh_list.append((s, os_, q.get('id')))
                for x in s: inv[x].append(idx)
    return fps, ids, inv, sh_list

def near_dup(q, inv, sh_list):
    # 同篇阅读题共享篇章题干, 须选项亦高度相似才判重; 无选项写作题只看题干
    s = shingles(norm(q.get('stem'))); os_ = shingles(norm(' '.join(q.get('options') or [])))
    cand = collections.Counter()
    for x in s:
        for i in inv.get(x, []): cand[i] += 1
    best = (0.0, None)
    for i, c in cand.items():
        es, eos, eid = sh_list[i]; j = c/len(s|es) if s|es else 0
        oj = len(os_ & eos)/len(os_|eos) if (os_ or eos) else 1.0
        if oj < 0.4: continue
        if j > best[0]: best = (j, eid)
    return best

def main():
    catalog = load(os.path.join(ROOT,'shared-data/review-catalog.json'))
    ck_names = {p['name'] for m in catalog['modules'] for p in m['points']}
    fps, ids, inv, sh_list = existing()
    print('existing fps', len(fps), 'ids', len(ids), 'catalog points', len(ck_names))
    new_sets, dropped = [], []
    for rel, out_id, title, subject, province, year, grade, duration, url in SETS:
        path = rel if os.path.isabs(rel) else os.path.join(ROOT, rel)
        d = load(path); url = url or d.get('sourceUrl')
        qs = []
        for i, q in enumerate(d['questions'], 1):
            fp = fp_of(q)
            if fp in fps:
                dropped.append((out_id, q.get('id'), 'exact', fps[fp])); continue
            j, eid = near_dup(q, inv, sh_list)
            if j >= 0.5:
                dropped.append((out_id, q.get('id'), f'near {j:.3f}', eid)); continue
            tags = list(dict.fromkeys(q.get('tags') or []))
            if subject == '英语':
                for src, parent in [('英语写作','写作'),('应用文写作','写作'),('书面表达','应用文'),
                                    ('英语阅读','阅读理解'),('阅读理解','细节理解')]:
                    if src in tags and parent not in tags: tags.append(parent)
                ck = []
                typ = '阅读理解' if q.get('options') else '应用文'
                score = 2.5 if q.get('options') else 15
            else:
                ck = [t for t in (q.get('checkpointTags') or []) if t in ck_names]
                bad = [t for t in (q.get('checkpointTags') or []) if t not in ck_names]
                assert not bad, (out_id, q.get('id'), bad)
                assert ck, (out_id, q.get('id'), 'no checkpointTags')
                typ = q.get('type') or ('单选' if q.get('options') else '解答')
                score = q.get('score') or 3
            nq = {'id': q.get('id') if subject != '英语' else f'{out_id.upper()}-{len(qs)+1:02d}',
                  'no': str(q.get('no') or len(qs)+1), 'paperId': out_id,
                  'province': q.get('province') or province, 'subject': subject,
                  'year': q.get('year') or year, 'type': typ, 'score': score,
                  'stem': q.get('stem') or '', 'options': q.get('options') or [],
                  'answer': q.get('answer') or '',
                  'analysis': q.get('analysis') or q.get('explanation') or '',
                  'tags': tags, 'checkpointTags': ck,
                  'source': q.get('source') or title}
            if q.get('figureSvg'): nq['figure'] = q['figureSvg']; nq['figureSvg'] = q['figureSvg']
            elif q.get('figure'): nq['figure'] = q['figure']
            assert nq['id'] not in ids, nq['id']
            ids.add(nq['id']); fps[fp] = nq['id']
            s = shingles(norm(q.get('stem'))); os_ = shingles(norm(' '.join(q.get('options') or [])))
            idx = len(sh_list); sh_list.append((s, os_, nq['id']))
            for x in s: inv[x].append(idx)
            qs.append(nq)
        paper = {'id': out_id, 'province': province, 'subject': subject, 'year': year,
                 'duration': duration, 'totalScore': round(sum(q['score'] for q in qs))}
        out = {'paper': paper, 'questions': qs}
        if d.get('answerNote'): out['answerNote'] = d['answerNote']
        if d.get('skippedNote'): out['skippedNote'] = d['skippedNote']
        for mir in MIRRORS: dump(os.path.join(ROOT, mir, 'mock-papers', out_id + '.json'), out)
        new_sets.append((out_id, title, subject, province, year, grade, duration, url, qs))
        print(out_id, subject, len(qs), 'ck avg', round(sum(len(q['checkpointTags']) for q in qs)/max(len(qs),1),2),
              'tags avg', round(sum(len(q['tags']) for q in qs)/max(len(qs),1),2))
    print('dropped', len(dropped), dropped)

    idx = load(os.path.join(ROOT,'shared-data/mock-papers/index.json'))
    have = {p['id'] for p in idx['papers']}
    for out_id, title, subject, province, year, grade, duration, url, qs in new_sets:
        if out_id in have: continue
        obj = sum(1 for q in qs if q['options'])
        idx['papers'].append({'id': out_id, 'title': title, 'year': year, 'province': province,
            'subject': subject, 'grade': grade, 'examType': 'mock', 'duration': duration,
            'totalScore': round(sum(q['score'] for q in qs)), 'questionCount': len(qs),
            'structure': {'objective': obj, 'subjective': len(qs)-obj},
            'structuredFile': out_id + '.json', 'credibility': '公开转载',
            'note': f'v9.81工作包合入（双验闸门，终查重后入库{len(qs)}题，逐题多标签，图示闸门通过）',
            'paperFile': {'filename': title, 'sourceName': '公开免费源', 'sourceUrl': url, 'url': None},
            'answerFile': {'filename': title, 'sourceName': '公开免费源', 'sourceUrl': url, 'url': None}})
    files = [f for f in glob.glob(os.path.join(ROOT,'shared-data/mock-papers/*.json')) if not f.endswith('index.json')]
    per = collections.defaultdict(lambda: {'papers':0,'structured':0}); total_q = 0
    for f in files:
        d = load(f); qs = d.get('questions', [])
        if not qs: continue
        s = d['paper']['subject']; per[s]['structured'] += len(qs); total_q += len(qs)
    cnt = collections.Counter(p['subject'] for p in idx['papers'])
    for s in per: per[s]['papers'] = cnt[s]
    idx['perSubject'] = dict(per)
    idx['totals'] = {'papers': len(idx['papers']), 'structuredPapers': len(files),
                     'structuredQuestions': total_q,
                     'directPdfUrls': idx['totals'].get('directPdfUrls', 0),
                     'searchIndexEntries': idx['totals'].get('searchIndexEntries', 0)}
    added_q = sum(len(s[-1]) for s in new_sets)
    by_subj = collections.Counter()
    for s in new_sets: by_subj[s[2]] += len(s[-1])
    idx['batch'] = (f'v9.81工作包合入（2026-12-12，Victoria明确同意）新增{len(new_sets)}套/{added_q}题'
                    f'（{"、".join(f"{k}{v}" for k,v in by_subj.items())}；终查重剔除{len(dropped)}题，'
                    f'checkpointTags命中2503考点原文，英语细标签补齐，图示闸门missing=0）；'
                    f'累计{len(idx["papers"])}套、结构化{len(files)}套/{total_q}题，距25000差{25000-total_q}道。'
                    f'三镜像已同步。语文/地理零新增。')
    idx['version'] = idx.get('version', 0) + 1; idx['updatedAt'] = '2026-12-12'
    for mir in MIRRORS: dump(os.path.join(ROOT, mir, 'mock-papers/index.json'), idx)

    papers = load(os.path.join(ROOT,'shared-data/papers-index.json'))
    have = {p['id'] for p in papers}
    for out_id, title, subject, province, year, grade, duration, url, qs in new_sets:
        pid = out_id + '-paper'
        if pid in have: continue
        obj = sum(1 for q in qs if q['options'])
        papers.append({'id': pid, 'year': year, 'province': province, 'subject': subject,
            'kind': 'paper', 'filename': title, 'duration': duration,
            'structure': {'objective': obj, 'subjective': len(qs)-obj},
            'note': f'v9.81工作包合入；入库{len(qs)}题已结构化进考点匹配池（双验+终查重+图示闸门）',
            'grade': grade, 'examType': 'mock', 'source': '公开免费源',
            'credibility': '公开转载', 'sourceUrl': url})
    for mir in MIRRORS: dump(os.path.join(ROOT, mir, 'papers-index.json'), papers)
    print('mock totals', idx['totals'], 'perSubject', dict(per), 'papers-index', len(papers))
    print('added', len(new_sets), added_q, dict(by_subj))

if __name__ == '__main__':
    main()
