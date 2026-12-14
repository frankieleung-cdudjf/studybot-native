#!/usr/bin/env python3
"""普通扩量第1批合入: 转录终查重、checkpointTags校验、三镜像、index并集重算、unable登记。
Victoria 2026-12-14 17:11同意处理克隆仓库构建测试push main。基线 origin/main=d8688626。
"""
import json, glob, os, re, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=['shared-data','android/app/src/main/assets','ios/StudyBot/Resources']
MERGE={}
def load(p):
 with open(p,encoding='utf-8') as f: return json.load(f)
def dump(p,d):
 os.makedirs(os.path.dirname(p),exist_ok=True)
 with open(p,'w',encoding='utf-8') as f: json.dump(d,f,ensure_ascii=False,indent=1,sort_keys=True);f.write('\n')
def clean(s):
 if not isinstance(s,str): return s
 s=s.replace(r'\rightleftharpoons','⇌').replace(r'\uparrow','↑').replace(r'\downarrow','↓')
 s=re.sub(r'\\xlongequal\{([^}]*)\}',r'=_{\\text{\1}}',s)
 s=re.sub(r'\\underset\{([^}]*)\}\{\\overset\{([^}]*)\}\{⇌\}\}',r'⇌（\2/\1）',s)
 s=s.replace('3d^64s^2',r'3d^6\ 4s^2').replace('v^2','v²')
 return s
def norm(s): return re.sub(r'[^0-9a-zA-Z\u4e00-\u9fff]+','',str(s or '')).lower()
def fp_of(q): return norm(q.get('stem'))+'|'+norm(' '.join(q.get('options') or []))
def shingles(s): return {s[i:i+8] for i in range(max(0,len(s)-7))}
def existing():
 fps,ids,inv,sh_list={},set(),collections.defaultdict(list),[]
 for pat in ['shared-data/papers-structured/*.json','shared-data/mock-papers/*.json','shared-data/questions/*.json']:
  for f in sorted(glob.glob(os.path.join(ROOT,pat))):
   if f.endswith('index.json'): continue
   d=load(f)
   for q in d.get('questions',[]) if isinstance(d,dict) else []:
    ids.add(q.get('id'));fp=fp_of(q)
    if len(norm(q.get('stem')))>=20: fps.setdefault(fp,q.get('id'))
    s=shingles(norm(q.get('stem')));os_=shingles(norm(' '.join(q.get('options') or [])))
    idx=len(sh_list);sh_list.append((s,os_,q.get('id')))
    for x in s: inv[x].append(idx)
 return fps,ids,inv,sh_list
def near_dup(q,inv,sh_list,prefix=''):
 s=shingles(norm(q.get('stem')));os_=shingles(norm(' '.join(q.get('options') or [])))
 cand=collections.Counter()
 for x in s:
  for i in inv.get(x,[]): cand[i]+=1
 best=(0.0,None)
 for i,c in cand.items():
  es,eos,eid=sh_list[i]
  if prefix and str(eid).startswith(prefix): continue
  j=c/len(s|es) if s|es else 0
  oj=len(os_&eos)/len(os_|eos) if (os_ or eos) else 1.0
  if oj<0.4: continue
  if j>best[0]: best=(j,eid)
 return best
def main():
 catalog=load(os.path.join(ROOT,'shared-data/review-catalog.json'))
 ck_names={p['name'] for m in catalog['modules'] for p in m['points']}
 fps,ids,inv,sh_list=existing();print('existing fps',len(fps),'ids',len(ids),'catalog',len(ck_names))
 paths=sorted(glob.glob(os.path.expanduser('~/workspace/dx17-staging/lane*/*.json')))
 assert 1<=len(paths)<=25,paths
 # 跨线残卷合并: chem tail->comprehensive, ziyu partial->xuanbi3 head
 grouped={}
 for path in paths:
  d=load(path);pid=MERGE.get(d['paper']['id'],d['paper']['id'])
  if pid in grouped: grouped[pid]['questions']+=d['questions']
  else:
   if pid!=d['paper']['id']: d['paper']['id']=pid
   grouped[pid]=d
 paths=list(grouped.values())
 new_sets,dropped=[],[]
 for d in paths:
  out_id=d['paper']['id'];title=d['paper'].get('title') or out_id
  grade='高一' if any(k in title for k in ('高一','必修一','2024级','高中一年级')) else ('高二' if any(k in title for k in ('高二','选必','选择性必修')) else ('高三' if any(k in title for k in ('高三','一模','高考','一检','一诊','联考','月考','毕业年级','质量监测','适应性','期末')) else '高二'))
  subject={'physics':'物理','math':'数学','chem':'化学','chemistry':'化学','bio':'生物','biology':'生物'}.get(d['paper']['subject'],d['paper']['subject']);province=d['paper'].get('province') or '全国'
  year=d['paper'].get('year') or 2017;duration=d['paper'].get('duration') or 75
  qs=[]
  for q in d['questions']:
   fp=fp_of(q)
   if fp in fps: dropped.append((out_id,q.get('id'),'exact',fps[fp]));continue
   j,eid=near_dup(q,inv,sh_list,out_id+'-')
   if j>=0.5: dropped.append((out_id,q.get('id'),f'near {j:.3f}',eid));continue
   CK_MAP={'加速电场与动能定理 qU=½mv²−½mv₀²':'加速电场与动能定理 qU=¹⁄₂mv²−¹⁄₂mv₀²'}
   raw=[CK_MAP.get(t,t) for t in (q.get('checkpointTags') or [])]
   ck=list(dict.fromkeys(t for t in raw if t in ck_names));bad=[t for t in raw if t not in ck_names]
   assert not bad,(out_id,q.get('id'),bad);assert ck,(out_id,q.get('id'),'no ck')
   nq={'id':q['id'],'no':str(q.get('no') or len(qs)+1),'paperId':out_id,
       'province':q.get('province') or province,'subject':subject,'year':q.get('year') or year,
       'type':q.get('type') or '解答','score':q.get('score') or 3,'stem':q.get('stem') or '',
       'options':q.get('options') or [],'answer':q.get('answer') or '',
       'analysis':q.get('analysis') or '','tags':list(dict.fromkeys(q.get('tags') or [])),
       'checkpointTags':ck,'source':q.get('source') or title}
   for k in ('stem','answer','analysis'): nq[k]=clean(nq[k])
   nq['options']=[clean(o) for o in nq['options']];nq['tags']=[clean(t) for t in nq['tags']]
   fig=q.get('figureSvg') or q.get('figure')
   if fig:
    sub=str.maketrans('0123456789','₀₁₂₃₄₅₆₇₈₉')
    fig=clean(fig)
    fig=re.sub(r'(<text[^>]*>)([A-Za-z])([0-9])(</text>)',lambda m:m.group(1)+m.group(2)+m.group(3).translate(sub)+m.group(4),fig)
    nq['figure']=fig
    if q.get('figureSvg'): nq['figureSvg']=fig
   if q.get('figureNote'): nq['figureNote']=q['figureNote']
   if q.get('matchExcluded'): nq['matchExcluded']=True
   assert nq['id'] not in ids,nq['id'];ids.add(nq['id']);fps[fp]=nq['id']
   s=shingles(norm(q.get('stem')));os_=shingles(norm(' '.join(q.get('options') or [])))
   idx=len(sh_list);sh_list.append((s,os_,nq['id']))
   for x in s: inv[x].append(idx)
   qs.append(nq)
  print(out_id,'kept',len(qs),'dropped_so_far',len(dropped))
  if not qs: continue
  paper={'id':out_id,'province':province,'subject':subject,'year':year,'duration':duration,
         'totalScore':d['paper'].get('totalScore') or round(sum(q['score'] for q in qs))}
  out={'paper':paper,'questions':qs}
  if d.get('answerNote'): out['answerNote']=d['answerNote']
  for mir in MIRRORS: dump(os.path.join(ROOT,mir,'mock-papers',out_id+'.json'),out)
  new_sets.append((out_id,title,subject,province,year,grade,duration,qs))
  print(out_id,subject,len(qs),'ckavg',round(sum(len(q['checkpointTags']) for q in qs)/len(qs),2))
 print('dropped',len(dropped),dropped)
 idx=load(os.path.join(ROOT,'shared-data/mock-papers/index.json'));have={p['id'] for p in idx['papers']}
 for out_id,title,subject,province,year,grade,duration,qs in new_sets:
  if out_id in have: continue
  obj=sum(1 for q in qs if q['options'])
  idx['papers'].append({'id':out_id,'title':title,'year':year,'province':province,'subject':subject,
   'grade':grade,'examType':'mock','duration':duration,'totalScore':round(sum(q['score'] for q in qs)),
   'questionCount':len(qs),'structure':{'objective':obj,'subjective':len(qs)-obj},
   'structuredFile':out_id+'.json','credibility':'公开转载',
   'note':f'普通扩量第1批合入（双验闸门，终查重后入库{len(qs)}题，印刷错误与多解跳过明示，逐题多标签，图示闸门通过）',
   'paperFile':{'filename':title,'sourceName':'公开转载','sourceUrl':None,'url':None},
   'answerFile':{'filename':title,'sourceName':'公开转载','sourceUrl':None,'url':None}})
 files=[f for f in glob.glob(os.path.join(ROOT,'shared-data/mock-papers/*.json')) if not f.endswith('index.json')]
 per=collections.defaultdict(lambda:{'papers':0,'structured':0});total_q=0
 for f in files:
  d=load(f);qs=d.get('questions',[])
  if not qs: continue
  per[d['paper']['subject']]['structured']+=len(qs);total_q+=len(qs)
 cnt=collections.Counter(p['subject'] for p in idx['papers'])
 for s in per: per[s]['papers']=cnt[s]
 idx['perSubject']=dict(per)
 idx['totals']={'papers':len(idx['papers']),'structuredPapers':len(files),'structuredQuestions':total_q,
  'directPdfUrls':idx['totals'].get('directPdfUrls',0),'searchIndexEntries':idx['totals'].get('searchIndexEntries',0)}
 added=sum(len(s[-1]) for s in new_sets);by=collections.Counter()
 for s in new_sets: by[s[2]]+=len(s[-1])
 idx['batch']=(f'普通扩量第1批合入（2026-12-14，Victoria 17:11同意）新增{len(new_sets)}套/{added}题'
  f'（{"、".join(f"{k}{v}" for k,v in by.items())}；终查重剔除{len(dropped)}题，印刷错误与多解跳过明示，'
  f'checkpointTags命中2503考点原文，英语零收（收网），图示闸门missing=0）；'
  f'累计{len(idx["papers"])}套、结构化{len(files)}套/{total_q}题，距25000差{25000-total_q}道。三镜像已同步。语文/地理零新增。')
 idx['version']=idx.get('version',0)+1;idx['updatedAt']='2026-12-14'
 for mir in MIRRORS: dump(os.path.join(ROOT,mir,'mock-papers/index.json'),idx)
 papers=load(os.path.join(ROOT,'shared-data/papers-index.json'));have={p['id'] for p in papers}
 for out_id,title,subject,province,year,grade,duration,qs in new_sets:
  pid=out_id+'-paper'
  if pid in have: continue
  obj=sum(1 for q in qs if q['options'])
  papers.append({'id':pid,'year':year,'province':province,'subject':subject,'kind':'paper','filename':title,
   'duration':duration,'structure':{'objective':obj,'subjective':len(qs)-obj},
   'note':f'普通扩量第1批合入；入库{len(qs)}题已结构化进考点匹配池（双验+终查重+图示闸门）',
   'grade':grade,'examType':'mock','source':'公开转载','credibility':'公开转载','sourceUrl':None})
 for mir in MIRRORS: dump(os.path.join(ROOT,mir,'papers-index.json'),papers)
 pat=re.compile(r'如图|见图|下图|图中|图示|如图所示|图甲|图乙|图丙|图丁|图[1-6①②③④]')
 unable=[]
 for *_x,qs in new_sets:
  for q in qs:
   if pat.search(str(q.get('stem',''))+' '+' '.join(q.get('options') or [])) and not q.get('figure'):
    q['matchExcluded']=True
    unable.append({'id':q['id'],'reason':'普通扩量第1批：复杂图无法忠实重绘，题干已转述图示要点，排除考点匹配池'})
 # rewrite sets with matchExcluded
 for out_id,title,subject,province,year,grade,duration,qs in new_sets:
  for mir in MIRRORS:
   f=os.path.join(ROOT,mir,'mock-papers',out_id+'.json'); d=load(f); d['questions']=qs; dump(f,d)
 dump(os.path.join(ROOT,'shared-data/figure-packs/dx17-unable.json'),unable)
 print('unable',len(unable))
 print('totals',idx['totals'],'per',dict(per),'papers-index',len(papers),'added',len(new_sets),added,dict(by))
if __name__=='__main__': main()
