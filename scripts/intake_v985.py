#!/usr/bin/env python3
"""v9.85 a/b/c 工作包合入: 终查重、checkpointTags校验/映射、三镜像、index并集重算。
Victoria 2026-12-13 00:15 看到说明后明确回复「同意」，同意本轮处理 StudyBot 仓库与
v9.85 工作包，运行合入脚本、查重校验、测试、构建并 push main。
"""
import json, glob, os, re, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOME = os.path.expanduser('~')
MIRRORS = ['shared-data', 'android/app/src/main/assets', 'ios/StudyBot/Resources']

TITLES = {
 'mock-v985-eng-congrats4': ('英语写作专题套：祝贺信','高三'),
 'mock-v985-eng-consolation4': ('英语写作专题套：慰问信','高三'),
 'mock-v985-eng-card-postcard4': ('英语写作专题套：贺卡与明信片','高三'),
 'mock-v985-eng-broadcast4': ('英语写作专题套：广播稿','高三'),
 'mock-v985-eng-reading-market-book': ('英语阅读与读后感专题套','高三'),
 'mock-v985-eng-reading-mountains-camp': ('英语阅读专题套：山脉与夏令营','高三'),
 'mock-v985-chem-bx1-na-21cnjy': ('化学必修一第二章 钠的性质学案摘录','高一'),
 'mock-v985-chem-bx1-cl-doc985': ('化学必修一第二章 氯气的性质课后习题摘录','高一'),
 'mock-v985-chem-bx1-carbonate-21cnjy': ('化学必修一第二章 碳酸钠与碳酸氢钠微考点摘录','高一'),
 'mock-v985-bio-xb3-ch3-basic-doc985': ('生物选必三第三章 基因工程基础突破卷摘录','高二'),
 'mock-v985-bio-xb3-ch3-peiyou-doc985': ('生物选必三第三章 基因工程满分培优卷摘录','高二'),
 'mock-v985-bio-xb3-ch4-beijing': ('生物选必三第四章 生物技术安全与伦理北京汇编摘录','高二'),
 'mock-v985-math-ineq-prop': ('数学必修一第二章 等式性质与不等式性质摘录','高一'),
 'mock-v985-math-quad-ineq': ('数学必修一第二章 二次函数与一元二次方程不等式摘录','高一'),
 'mock-v985-math-basic-ineq': ('数学必修一第二章 基本不等式专题摘录','高一'),
 'mock-v985-phys-multimeter': ('物理第十二章 练习使用多用电表摘录','高二'),
 'mock-v985-phys-ohmmeter': ('物理第十二章 欧姆表与测电阻摘录','高二'),
 'mock-v985-phys-bohr': ('物理选必三第四章 玻尔的原子模型摘录','高二'),
}
# 模块名 -> 2503 二级考点原文（lane-c 部分 checkpointTags 写成模块名，合入映射）
CK_MAP = {
 '基本不等式': '基本不等式求最值的综合应用',
 '不等关系与不等式的性质': '不等式的性质体系',
 '分式不等式与高次不等式（穿针引线）': '分式不等式与高次不等式（穿针引线）*',
 '二次函数与一元二次方程、不等式': '三个“二次”之间的关系',
 '氢原子光谱和玻尔的原子模型': '玻尔模型的基本假设',
 '实验：练习使用多用电表': '多用电表的结构',
 '测电阻的其他方法': '电阻测量方法的选择与比较类问题',
}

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
    paths = []
    for lane in 'abc':
        paths += sorted(glob.glob(os.path.join(HOME, f'workspace/v985-lane-{lane}/files/mock-*.json')))
    new_sets, dropped = [], []
    for path in paths:
        d = load(path)
        out_id = os.path.basename(path)[:-5]
        title, grade = TITLES[out_id]
        subject = d['paper']['subject']; province = '全国'
        year = d['paper'].get('year', 2026); duration = d['paper'].get('duration', 60)
        m = re.search(r'https?://[^\s；]+', (d.get('answerNote') or '') + ' ' + (d['questions'][0].get('source') or ''))
        url = m.group(0) if m else None
        qs = []
        for q in d['questions']:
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
            else:
                raw = [CK_MAP.get(t, t) for t in (q.get('checkpointTags') or [])]
                ck = list(dict.fromkeys(t for t in raw if t in ck_names))
                bad = [t for t in raw if t not in ck_names]
                assert not bad, (out_id, q.get('id'), bad)
                assert ck, (out_id, q.get('id'), 'no checkpointTags')
            nq = {'id': q.get('id'), 'no': str(q.get('no') or len(qs)+1), 'paperId': out_id,
                  'province': q.get('province') or province, 'subject': subject,
                  'year': q.get('year') or year,
                  'type': q.get('type') or ('单选' if q.get('options') else '解答'),
                  'score': q.get('score') or 3, 'stem': q.get('stem') or '',
                  'options': q.get('options') or [], 'answer': q.get('answer') or '',
                  'analysis': q.get('analysis') or q.get('explanation') or '',
                  'tags': tags, 'checkpointTags': ck, 'source': q.get('source') or title}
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
            'note': f'v9.85工作包合入（双验闸门，终查重后入库{len(qs)}题，逐题多标签，图示闸门通过）',
            'paperFile': {'filename': title, 'sourceName': '公开免费源', 'sourceUrl': url, 'url': None},
            'answerFile': {'filename': title, 'sourceName': '公开免费源', 'sourceUrl': url, 'url': None}})
    files = [f for f in glob.glob(os.path.join(ROOT,'shared-data/mock-papers/*.json')) if not f.endswith('index.json')]
    per = collections.defaultdict(lambda: {'papers':0,'structured':0}); total_q = 0
    for f in files:
        d = load(f); qs = d.get('questions', [])
        if not qs: continue
        per[d['paper']['subject']]['structured'] += len(qs); total_q += len(qs)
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
    idx['batch'] = (f'v9.85工作包合入（2026-12-13，Victoria明确同意）新增{len(new_sets)}套/{added_q}题'
                    f'（{"、".join(f"{k}{v}" for k,v in by_subj.items())}；终查重剔除{len(dropped)}题，'
                    f'checkpointTags命中2503考点原文（模块名已映射），英语细标签补齐，图示闸门missing=0）；'
                    f'累计{len(idx["papers"])}套、结构化{len(files)}套/{total_q}题，距25000差{25000-total_q}道。'
                    f'三镜像已同步。语文/地理零新增。')
    idx['version'] = idx.get('version', 0) + 1; idx['updatedAt'] = '2026-12-13'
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
            'note': f'v9.85工作包合入；入库{len(qs)}题已结构化进考点匹配池（双验+终查重+图示闸门）',
            'grade': grade, 'examType': 'mock', 'source': '公开免费源',
            'credibility': '公开转载', 'sourceUrl': url})
    for mir in MIRRORS: dump(os.path.join(ROOT, mir, 'papers-index.json'), papers)
    print('mock totals', idx['totals'], 'perSubject', dict(per), 'papers-index', len(papers))
    print('added', len(new_sets), added_q, dict(by_subj))

if __name__ == '__main__':
    main()
