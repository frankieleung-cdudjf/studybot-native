import json, os, collections, glob, re
import xml.etree.ElementTree as ET
ROOT=os.path.expanduser('~/workspace/xhs15b-repo')
STAGE=os.path.expanduser('~/workspace/xhs15b-staging')
MIRRORS=['shared-data','android/app/src/main/assets','ios/StudyBot/Resources']
SETS=[
 ('lane-a/mock-xhs15-phys-qixiao-dec.json','2027届高三年级七校12月联合学业质量评价物理','高三',12,'小红书第15批剩余（12图有答案）；入库13题，第7/10题复算与原答案矛盾无正确选项跳过明示'),
 ('lane-a/mock-xhs15-phys-c-dec.json','2026年12月高三年级过程性作业评价物理C卷','高三',10,'小红书第15批剩余（10图有答案）；入库15题复算一致'),
 ('lane-a/mock-xhs15-phys-diaoyan-dec.json','2026~2027学年第一学期12月调研考试高三物理','高三',9,'小红书第15批剩余（9图有答案）；入库15题，第7题复算与原答案矛盾跳过明示'),
 ('lane-b/mock-xhs15b-phys-g3-a-202612.json','高三年级过程性作业评价物理A卷','高三',10,'小红书第15批剩余（10图有答案）；入库15题复算一致'),
 ('lane-b/mock-xhs15b-chem-g3-dec.json','高三12月化学试卷','高三',12,'小红书第15批剩余（12图有答案）；入库19题复算一致'),
 ('lane-b/mock-xhs15b-chem-guangdong-g3-dec.json','高三化学2027届12月（广东素材）','高三',16,'小红书第15批剩余（16图有答案）；入库20题复算一致'),
 ('lane-c/mock-xhs15-chem-2027-g3-diaoyan2.json','2027届高三第二次调研测试化学','高三',8,'小红书第15批剩余（8图有答案）；入库17题复算一致'),
 ('lane-c/mock-xhs15-bio-2027-g3-bio4.json','高三生物学四（27H）','高三',13,'小红书第15批剩余（13图有答案）；入库21题复算一致'),
 ('lane-c/mock-xhs15-bio-2027-g3-qixiao12.json','2027届高三年级七校12月联合学业质量评价生物学','高三',12,'小红书第15批剩余（12图有答案）；入库23题复算一致，评分参考印刷误记已注明修正'),
]
def dump(path,obj,indent=1):
    with open(path,'w',encoding='utf-8') as f:
        json.dump(obj,f,ensure_ascii=False,indent=indent); f.write('\n')
cat=json.load(open(os.path.join(ROOT,'shared-data/review-catalog.json')))
subjmap={'物理':'physics','数学':'math','化学':'chem','生物':'bio'}
points=collections.defaultdict(set)
for m in cat['modules']:
    for p in m.get('points',[]): points[m['subject']].add(p['name'])
assert sum(len(m.get('points',[])) for m in cat['modules'])==2503
exist_ids=set(); exist_keys=set()
for pat in ['shared-data/mock-papers/*.json','shared-data/papers-structured/*.json']:
    for f in glob.glob(os.path.join(ROOT,pat)):
        if f.endswith('index.json'): continue
        try: d=json.load(open(f))
        except: continue
        for q in d.get('questions',[]):
            exist_ids.add(q['id'])
            exist_keys.add(re.sub(r'\s+','',q['stem']+str(q.get('options'))))
new_q=0; per=collections.Counter(); entries=[]; pidx_entries=[]; cp_hit=0; cp_tot=0; tag_sum=0; skipped_dup=[]; fig_synced=0
for file,title,grade,imgs,note in SETS:
    d=json.load(open(os.path.join(STAGE,file)))
    p=d['paper']; qs=[]
    for q in d['questions']:
        key=re.sub(r'\s+','',q['stem']+str(q.get('options')))
        if q['id'] in exist_ids or key in exist_keys:
            skipped_dup.append(q['id']); continue
        exist_ids.add(q['id']); exist_keys.add(key); qs.append(q)
    d['questions']=qs
    obj=sum(1 for q in qs if q.get('options')); subj=len(qs)-obj
    for q in qs:
        assert q['answer'] and q['analysis'] and len(q['tags'])>=3, q['id']
        blob=json.dumps(q,ensure_ascii=False)
        assert '图示见原卷' not in blob and '&#' not in blob, q['id']
        tag_sum+=len(q['tags']); cp_tot+=1; cp_hit+=bool(q.get('checkpointTags'))
        for n in q.get('checkpointTags',[]):
            assert n in points[subjmap[p['subject']]], ('cp not in catalog',q['id'],n)
        if q.get('figureSvg'):
            ET.fromstring(q['figureSvg'])
            if not q.get('figure'):
                q['figure']=q['figureSvg']; fig_synced+=1
    new_q+=len(qs); per[p['subject']]+=len(qs)
    fname=os.path.basename(file)
    for m in MIRRORS: dump(os.path.join(ROOT,m,'mock-papers',fname),d)
    pf={"filename":f"{title}（小红书图片套卷{imgs}张）","sourceName":"小红书公开帖","sourceUrl":None,"url":None}
    entries.append({"answerFile":pf,"credibility":"公开转载","duration":p['duration'],"examType":"mock","grade":grade,"id":p['id'],"note":note+f"；{len(qs)}题已结构化进考点匹配池","paperFile":pf,"province":p['province'],"questionCount":len(qs),"structure":{"objective":obj,"subjective":subj},"structuredFile":fname,"subject":p['subject'],"title":title,"totalScore":p['totalScore'],"year":p['year']})
    pidx_entries.append({"id":p['id']+"-paper","year":p['year'],"province":p['province'],"subject":p['subject'],"kind":"paper","filename":pf['filename'],"duration":p['duration'],"structure":{"objective":obj,"subjective":subj},"note":note+f"；{len(qs)}题已结构化进考点匹配池","grade":grade,"examType":"mock","source":"小红书公开帖","credibility":"公开转载","sourceUrl":None})
for m in MIRRORS:
    ip=os.path.join(ROOT,m,'mock-papers','index.json'); idx=json.load(open(ip))
    ids={x['id'] for x in idx['papers']}; assert not any(e['id'] in ids for e in entries)
    idx['papers'].extend(entries); t=idx['totals']
    t['papers']+=len(entries); t['structuredPapers']+=len(entries); t['structuredQuestions']+=new_q
    for subj,n in per.items():
        idx['perSubject'][subj]['papers']+=sum(1 for e in entries if e['subject']==subj)
        idx['perSubject'][subj]['structured']+=n
    idx['batch']=(f"小红书第15批剩余OCR入库（2026-12-13，英语收网）新增9套/{new_q}题（物理{per['物理']}、化学{per['化学']}、生物{per['生物']}；"
      f"终查重剔除{len(skipped_dup)}题，独立复算+原答案对照，3题复算矛盾跳过明示，图依赖题重绘figureSvg）；逐张OCR+逐题多标签。"
      f"累计{t['papers']}套、结构化{t['structuredPapers']}套/{t['structuredQuestions']}题，距25000差{25000-t['structuredQuestions']}道。三镜像已同步。语文/地理零新增。")
    idx['updatedAt']='2026-12-13'; dump(ip,idx,indent=2)
    pp=os.path.join(ROOT,m,'papers-index.json'); pidx=json.load(open(pp))
    pids={x['id'] for x in pidx}; assert not any(e['id'] in pids for e in pidx_entries)
    pidx.extend(pidx_entries); dump(pp,pidx,indent=2)
print('new_q',new_q,'per',dict(per),'avg tags',round(tag_sum/new_q,2),'checkpointTags hit',cp_hit,'/',cp_tot,'dup skipped',skipped_dup,'figure synced',fig_synced)
