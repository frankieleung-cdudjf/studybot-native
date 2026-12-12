#!/usr/bin/env python3
"""缺图攻坚合入(2026-12-13): 783补图入figure-packs, 298无法恢复剔除匹配池,
缺图说明占位清零。幂等。"""
import json, glob, os, xml.etree.ElementTree as ET
ROOT=os.path.join(os.path.dirname(__file__),'..')
BATCHES=['figbatch-physA','figbatch-physB','figbatch-physC','figbatch-cbm']
figures={}; excluded={}
for b in BATCHES:
    figures.update(json.load(open(os.path.expanduser(f'~/workspace/{b}/figures.json'))))
    for e in json.load(open(os.path.expanduser(f'~/workspace/{b}/excluded.json'))):
        excluded[e['id']]=e['reason']
print('figures',len(figures),'excluded',len(excluded))
assert not set(figures)&set(excluded)
for svg in figures.values(): ET.fromstring(svg)
# subject packs by unable membership
pack_of={}
for f in glob.glob(os.path.join(ROOT,'shared-data/figure-packs/*-unable.json')):
    subj=os.path.basename(f).replace('-unable.json','')
    for item in json.load(open(f)): pack_of[item['id']]=subj
for qid,svg in figures.items():
    subj=pack_of.get(qid)
    assert subj,qid
    pf=os.path.join(ROOT,f'shared-data/figure-packs/{subj}.json')
    pack=json.load(open(pf)); pack[qid]=svg
    json.dump(pack,open(pf,'w'),ensure_ascii=False,indent=1)
# unable lists keep only excluded
for f in glob.glob(os.path.join(ROOT,'shared-data/figure-packs/*-unable.json')):
    items=[i for i in json.load(open(f)) if i['id'] in excluded]
    json.dump(items,open(f,'w'),ensure_ascii=False,indent=1)
    print(os.path.basename(f),'remaining unable(excluded)',len(items))
# question data 3 mirrors: inject figure, drop figureNote placeholder, mark excluded
MIRRORS=['shared-data','ios/StudyBot/Resources','android/app/src/main/assets']
for mirror in MIRRORS:
    for sub in ['papers-structured','mock-papers','questions']:
        for f in glob.glob(os.path.join(ROOT,mirror,sub,'*.json')):
            d=json.load(open(f)); qs=d.get('questions',[]) if isinstance(d,dict) else d
            if isinstance(qs,dict): qs=list(qs.values())
            changed=False
            for q in qs if isinstance(qs,list) else []:
                if not isinstance(q,dict): continue
                if q.get('id') in figures and q.get('figure')!=figures[q['id']]:
                    q['figure']=figures[q['id']]; changed=True
                if q.get('id') in excluded and not q.get('matchExcluded'):
                    q['matchExcluded']=True; changed=True
                if '缺图说明' in str(q.get('figureNote','')):
                    del q['figureNote']; changed=True
            if changed: json.dump(d,open(f,'w'),ensure_ascii=False,indent=1)
print('done')
