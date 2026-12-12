#!/usr/bin/env python3
"""v9.80 a/b/c 工作包合入: 查重剔除、checkpointTags映射2503、三镜像、index并集重算。
Victoria 2026-12-12 22:45 明确同意合入。用法: python3 scripts/intake_v980.py
"""
import json, glob, os, re, hashlib, collections, shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOAL = os.path.dirname(ROOT)
MIRRORS = ['shared-data', 'android/app/src/main/assets', 'ios/StudyBot/Resources']

SETS = [
 # file, out_id, province, year, grade, duration
 ('v980-lane-a/01-liuzhou2025-reading-writing.json','mock-v980-eng-liuzhou2025','广西柳州',2025,'高三',80),
 ('v980-lane-a/02-yanbian2025-reading-writing.json','mock-v980-eng-yanbian2025','吉林延边',2025,'高三',80),
 ('v980-lane-a/03-sichuan2025-reading-writing.json','mock-v980-eng-sichuan2025','四川',2025,'高三',80),
 ('v980-lane-a/04-guangzhou2026-reading-writing.json','mock-v980-eng-guangzhou2026','广东广州',2026,'高三',80),
 ('v980-lane-a/05-hunan2026-reading-writing.json','mock-v980-eng-hunan2026','湖南',2026,'高三',80),
 ('v980-lane-a/06-writing-special-applied-summary.json','mock-v980-eng-writing-special','全国',2025,'高三',80),
 ('v980-lane-b/v980b-chem-xb3-oxy-derivatives-21cnjy.json','mock-v980-chem-xb3-oxy','全国',2025,'高二',75),
 ('v980-lane-b/v980b-chem-xb3-ch4-biomacromolecule.json','mock-v980-chem-xb3-ch4','全国',2025,'高二',75),
 ('v980-lane-b/v980b-chem-xb3-ch2-hydrocarbon.json','mock-v980-chem-xb3-ch2','全国',2025,'高二',75),
 ('v980-lane-b/v980b-chem-xb3-lk-final3.json','mock-v980-chem-xb3-final','全国',2025,'高二',75),
 ('v980-lane-b/v980b-bio-bx1-ch6-final.json','mock-v980-bio-bx1-ch6-final','全国',2025,'高一',75),
 ('v980-lane-b/v980b-bio-bx1-ch6-a.json','mock-v980-bio-bx1-ch6-a','全国',2025,'高一',75),
 ('v980-lane-c/v980-lane-c-math-trig-rc61.json','mock-v980-math-trig-unit','全国',2025,'高一',75),
 ('v980-lane-c/v980-lane-c-math-trig-topic41-a.json','mock-v980-math-trig-topic-a','全国',2025,'高一',75),
 ('v980-lane-c/v980-lane-c-math-trig-topic41-b.json','mock-v980-math-trig-topic-b','全国',2025,'高一',75),
 ('v980-lane-c/v980-lane-c-physics-newton-csdn.json','mock-v980-phys-newton','全国',2025,'高一',75),
 ('v980-lane-c/v980-lane-c-physics-projectile-jiaoke.json','mock-v980-phys-projectile-a','全国',2025,'高一',75),
 ('v980-lane-c/v980-lane-c-physics-projectile-luke.json','mock-v980-phys-projectile-b','全国',2025,'高一',75),
]
SUBJ_CODE = {'数学':'math','物理':'physics','化学':'chem','生物':'bio'}

def load(p):
    with open(p, encoding='utf-8') as f: return json.load(f)
def dump(p, d):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, 'w', encoding='utf-8') as f:
        json.dump(d, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write('\n')

def norm(s):
    return re.sub(r'[^0-9a-zA-Z\u4e00-\u9fff]+', '', str(s or '')).lower()

def existing():
    fps, ids = {}, set()
    for pat in ['shared-data/papers-structured/*.json','shared-data/mock-papers/*.json','shared-data/questions/*.json']:
        for f in sorted(glob.glob(os.path.join(ROOT, pat))):
            if f.endswith('index.json'): continue
            d = load(f)
            for q in d.get('questions', []) if isinstance(d, dict) else []:
                ids.add(q.get('id'))
                fp = norm(q.get('stem'))
                if len(fp) >= 20: fps.setdefault(fp, q.get('id'))
    return fps, ids

# ---- checkpoint mapping: score catalog points by descriptor/tags/stem overlap ----
catalog = load(os.path.join(ROOT,'shared-data/review-catalog.json'))
POINTS = collections.defaultdict(list)
for m in catalog['modules']:
    if m['subject'] in SUBJ_CODE.values():
        for p in m['points']:
            POINTS[m['subject']].append((p['name'], m['name'], m['chapter'], m.get('keywords') or ''))

# descriptor -> preferred module names (chapter-level anchoring)
ANCHOR = [
 ('细胞的增殖',['细胞的增殖与有丝分裂']), ('细胞的分化',['细胞的分化与全能性']),
 ('细胞的衰老',['细胞的衰老和死亡']),
 ('烃的衍生物·醇',['醇与酚']), ('醇·醛',['醇与酚','醛与酮']), ('羧酸·酯',['羧酸与羧酸衍生物']),
 ('醇·酯',['醇与酚','羧酸与羧酸衍生物']), ('醇·羧酸',['醇与酚','羧酸与羧酸衍生物']),
 ('烃的衍生物综合',['有机合成与推断','醇与酚','醛与酮','羧酸与羧酸衍生物']),
 ('糖类',['糖类']), ('蛋白质',['蛋白质']), ('核酸',['核酸']),
 ('合成高分子',['合成高分子','高分子材料']),
 ('烷烃',['烷烃、烯烃与炔烃']), ('烯烃',['烷烃、烯烃与炔烃']), ('芳香烃',['芳香烃']),
 ('第二章 烃',['烷烃、烯烃与炔烃','芳香烃']),
 ('有机化合物的结构特点',['有机化合物的分类与命名','同分异构现象','有机化合物结构的研究方法']),
 ('任意角',['任意角与弧度制']), ('三角函数的概念',['三角函数的概念与同角关系']),
 ('诱导公式',['诱导公式']), ('三角恒等变换',['三角恒等变换']),
 ('三角函数的图象与性质',['三角函数的图像与性质']), ('三角函数的图像与性质',['三角函数的图像与性质']),
 ('Asin',['函数 y=Asin(ωx+φ) 与三角函数的应用']),
 ('力学单位制',['牛顿第二定律']), ('牛顿第二定律',['牛顿第二定律']),
 ('牛顿运动定律的应用',['牛顿运动定律的应用（一）','牛顿运动定律的应用（二）','牛顿第三定律与受力分析']),
 ('第四章 牛顿运动定律',['牛顿第二定律','牛顿运动定律的应用（一）']),
 ('机械能守恒',['动能定理','机械能守恒定律']),
 ('曲线运动',['曲线运动与运动的合成与分解']), ('运动的合成与分解',['曲线运动与运动的合成与分解']),
 ('抛体运动',['平抛运动','斜抛与类抛体运动']), ('平抛运动',['平抛运动']),
]

def map_checkpoints(subject, descriptor_tags, tags, stem):
    code = SUBJ_CODE.get(subject)
    if not code: return []
    desc = ' '.join(descriptor_tags or [])
    anchor_mods = []
    for key, mods in ANCHOR:
        if key in desc:
            for m in mods:
                if m not in anchor_mods: anchor_mods.append(m)
    hay_tags = ' '.join(tags or [])
    scored = []
    for name, mod, ch, kw in POINTS[code]:
        s = 0
        if mod in anchor_mods: s += 50 - anchor_mods.index(mod)*5
        for t in (tags or []):
            if len(t) >= 2 and (t in name or t in mod or t in kw): s += 12
            if len(t) >= 3 and t[:3] in name: s += 3
        # stem keyword hits (module keywords)
        for k in re.split(r'[·\s]+', kw):
            if len(k) >= 3 and k in stem: s += 4
        if s: scored.append((s, name))
    scored.sort(key=lambda x: -x[0])
    out = []
    for s, name in scored:
        if name not in out: out.append(name)
        if len(out) >= 3: break
    return out

def qtype(q, subject):
    t = q.get('type') or ''
    if t: return t
    tags = q.get('tags') or []
    if '七选五' in tags: return '七选五'
    if '读后续写' in tags: return '读后续写'
    if '概要写作' in tags: return '概要写作'
    if '应用文写作' in tags or '英语写作' in tags: return '应用文'
    if subject == '英语': return '阅读理解'
    return '单选' if (q.get('options') or []) else '解答'

def qscore(q, subject, typ):
    if subject == '英语':
        return {'阅读理解':2.5,'七选五':2.5,'应用文':15,'读后续写':25,'概要写作':25}.get(typ, 2.5)
    return 3 if typ in ('单选','多选','不定项') else 10

def main():
    fps, ids = existing()
    print('existing fingerprints', len(fps), 'ids', len(ids))
    new_sets, dropped = [], []
    for rel, out_id, province, year, grade, duration in SETS:
        d = load(os.path.join(GOAL, rel))
        subject = d['subject']
        qs = []
        for i, q in enumerate(d['questions'], 1):
            fp = norm(q.get('stem'))
            if fp in fps:
                dropped.append((out_id, q.get('id') or q.get('no'), fps[fp])); continue
            fps[fp] = f'{out_id}-{i:02d}'
            typ = qtype(q, subject)
            tags = list(dict.fromkeys(q.get('tags') or []))
            # 英语细标签: 父标签补齐
            if subject == '英语':
                for src, parent in [('细节理解题','细节理解'),('推理判断题','推理判断'),
                                    ('主旨大意题','主旨大意'),('标题归纳题','标题归纳'),
                                    ('词义猜测题','词义猜测'),('七选五','逻辑衔接'),
                                    ('应用文写作','写作'),('读后续写','写作'),('概要写作','写作')]:
                    if src in tags and parent not in tags: tags.append(parent)
            ck = [] if subject == '英语' else map_checkpoints(
                subject, q.get('checkpointTags'), tags, q.get('stem') or '')
            nq = {
                'id': f'{out_id.upper()}-{i:02d}', 'no': str(q.get('no') or i),
                'paperId': out_id, 'province': province, 'subject': subject,
                'year': year, 'type': typ, 'score': qscore(q, subject, typ),
                'stem': q.get('stem') or '', 'options': q.get('options') or [],
                'answer': q.get('answer') or '',
                'analysis': q.get('explanation') or q.get('analysis') or '',
                'tags': tags, 'checkpointTags': ck,
                'source': d.get('source') or d.get('title') or rel,
            }
            if q.get('figureSvg'): nq['figure'] = q['figureSvg']
            if q.get('figure'): nq['figure'] = q['figure']
            assert nq['id'] not in ids, nq['id']
            ids.add(nq['id']); qs.append(nq)
        paper = {'id': out_id, 'province': province, 'subject': subject, 'year': year,
                 'duration': duration, 'totalScore': round(sum(q['score'] for q in qs))}
        out = {'paper': paper, 'questions': qs}
        if d.get('answerNote'): out['answerNote'] = d['answerNote']
        if d.get('skipped'): out['skippedNote'] = str(d['skipped'])[:2000]
        fn = out_id + '.json'
        for mir in MIRRORS:
            dump(os.path.join(ROOT, mir, 'mock-papers', fn), out)
        new_sets.append((out_id, d['title'], subject, province, year, grade, duration,
                         d.get('sourceUrl'), qs))
        print(out_id, subject, len(qs), 'ck avg',
              round(sum(len(q['checkpointTags']) for q in qs)/max(len(qs),1),2),
              'tags avg', round(sum(len(q['tags']) for q in qs)/max(len(qs),1),2))
    print('dropped duplicates', len(dropped), dropped)

    # ---- mock index union recount ----
    idxp = os.path.join(ROOT,'shared-data/mock-papers/index.json')
    idx = load(idxp)
    have = {p['id'] for p in idx['papers']}
    for out_id, title, subject, province, year, grade, duration, url, qs in new_sets:
        if out_id in have: continue
        obj = sum(1 for q in qs if q['options']); subj = len(qs)-obj
        idx['papers'].append({
            'id': out_id, 'title': title, 'year': year, 'province': province,
            'subject': subject, 'grade': grade, 'examType': 'mock',
            'duration': duration, 'totalScore': round(sum(q['score'] for q in qs)),
            'questionCount': len(qs), 'structure': {'objective': obj, 'subjective': subj},
            'structuredFile': out_id + '.json', 'credibility': '公开转载',
            'note': f'v9.80工作包合入（双验闸门，查重剔除后入库{len(qs)}题，逐题多标签，图示闸门通过）',
            'paperFile': {'filename': title, 'sourceName': '公开免费源', 'sourceUrl': url, 'url': None},
            'answerFile': {'filename': title, 'sourceName': '公开免费源', 'sourceUrl': url, 'url': None},
        })
    # recount totals from disk
    files = [f for f in glob.glob(os.path.join(ROOT,'shared-data/mock-papers/*.json'))
             if not f.endswith('index.json')]
    per = collections.defaultdict(lambda: {'papers':0,'structured':0})
    total_q = 0
    for f in files:
        d = load(f); qs = d.get('questions', [])
        if not qs: continue
        s = d['paper']['subject']; per[s]['papers'] += 1
        per[s]['structured'] += len(qs); total_q += len(qs)
    # papers total = index entries (含仅索引套)
    idx['perSubject'] = dict(per)
    # perSubject papers口径: 以index条目计
    cnt = collections.Counter(p['subject'] for p in idx['papers'])
    for s in per: per[s]['papers'] = cnt[s]
    idx['totals'] = {'papers': len(idx['papers']), 'structuredPapers': len(files),
                     'structuredQuestions': total_q,
                     'directPdfUrls': idx['totals'].get('directPdfUrls', 0),
                     'searchIndexEntries': idx['totals'].get('searchIndexEntries', 0)}
    added_q = sum(len(s[-1]) for s in new_sets)
    by_subj = collections.Counter()
    for s in new_sets: by_subj[s[2]] += len(s[-1])
    idx['batch'] = (f'v9.80工作包合入（2026-12-12，Victoria明确同意）新增{len(new_sets)}套/{added_q}题'
                    f'（{"、".join(f"{k}{v}" for k,v in by_subj.items())}；全库查重剔除{len(dropped)}题，'
                    f'checkpointTags映射2503考点原文，英语细标签父标签补齐，图示闸门missing=0）；'
                    f'累计{len(idx["papers"])}套、结构化{len(files)}套/{total_q}题，距25000差{25000-total_q}道。'
                    f'三镜像已同步。语文/地理零新增。')
    idx['version'] = idx.get('version', 0) + 1
    idx['updatedAt'] = '2026-12-12'
    for mir in MIRRORS:
        dump(os.path.join(ROOT, mir, 'mock-papers/index.json'), idx)

    # ---- papers-index union ----
    pp = os.path.join(ROOT,'shared-data/papers-index.json')
    papers = load(pp); have = {p['id'] for p in papers}
    for out_id, title, subject, province, year, grade, duration, url, qs in new_sets:
        pid = out_id + '-paper'
        if pid in have: continue
        obj = sum(1 for q in qs if q['options'])
        papers.append({'id': pid, 'year': year, 'province': province, 'subject': subject,
            'kind': 'paper', 'filename': title, 'duration': duration,
            'structure': {'objective': obj, 'subjective': len(qs)-obj},
            'note': f'v9.80工作包合入；入库{len(qs)}题已结构化进考点匹配池（双验+查重+图示闸门）',
            'grade': grade, 'examType': 'mock', 'source': '公开免费源',
            'credibility': '公开转载', 'sourceUrl': url})
    for mir in MIRRORS:
        dump(os.path.join(ROOT, mir, 'papers-index.json'), papers)
    print('mock totals', idx['totals'], 'perSubject', dict(per), 'papers-index', len(papers))
    print('added', len(new_sets), added_q, dict(by_subj))

if __name__ == '__main__':
    main()
