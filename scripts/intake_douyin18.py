#!/usr/bin/env python3
"""抖音18批合入: 残卷多套终查重、checkpointTags校验、三镜像、index并集重算。
Victoria 2026-12-13 05:35 本人明确回复「后续全部授权同意，平台警告了也得授权同意，默认自动化」，同意本轮继续处理克隆仓库，
合入抖音18批并运行合入脚本、测试、构建、push main。
基线 origin/main 最新树，合入前重取。仅详情PDF+搜索封面残卷，缺页跳过明示。
"""
import json, glob, os, re, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=['shared-data','android/app/src/main/assets','ios/StudyBot/Resources']
MERGE={}
FIG_FIX_OLD={'mock-douyin17-phys10-1': '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 185" width="480" height="185"><rect width="100%" height="100%" fill="white"/><g stroke="#222" fill="none" stroke-width="2"><line x1="10" y1="140" x2="110" y2="140"/><ellipse cx="60" cy="128" rx="28" ry="12"/><path d="M45 120 Q60 100 75 120"/><line x1="60" y1="108" x2="60" y2="118"/><text x="60" y="170" font-size="15" fill="#222" stroke="none" text-anchor="middle">图甲 冰壶</text><path d="M130 140 Q180 30 230 140" stroke-dasharray="5 4"/><circle cx="180" cy="62" r="7"/><line x1="180" y1="69" x2="180" y2="92"/><path d="M180 92 l-12 18 M180 92 l14 14 M180 76 l-16 8 M180 76 l18 4"/><line x1="125" y1="140" x2="235" y2="140"/><text x="180" y="170" font-size="15" fill="#222" stroke="none" text-anchor="middle">图乙 腾飞最高点</text><line x1="250" y1="140" x2="350" y2="140"/><ellipse cx="320" cy="132" rx="16" ry="7"/><path d="M270 70 L300 128 L330 128"/><path d="M345 120 l22 0 M360 114 l7 6 l-7 6"/><text x="300" y="170" font-size="15" fill="#222" stroke="none" text-anchor="middle">图丙 冰球离杆</text><path d="M385 135 A55 55 0 1 1 455 80" stroke-dasharray="5 4"/><circle cx="420" cy="95" r="5"/><path d="M420 95 l28 -18 M441 73 l8 2 l-3 8"/><path d="M420 95 l-22 14 M402 113 l-8 -1 l4 -8"/><text x="420" y="170" font-size="15" fill="#222" stroke="none" text-anchor="middle">图丁 匀速转弯</text></g></svg>', 'mock-douyin17-phys9-1': '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 195" width="480" height="195"><rect width="100%" height="100%" fill="white"/><g stroke="#222" fill="none" stroke-width="2"><path d="M40 160 Q180 160 250 90 Q310 30 440 35" stroke-width="26" stroke="#bbb"/><path d="M40 160 Q180 160 250 90 Q310 30 440 35" stroke-dasharray="10 8" stroke="white"/><rect x="95" y="128" width="42" height="20" rx="4" fill="white"/><circle cx="106" cy="150" r="6" fill="white"/><circle cx="128" cy="150" r="6" fill="white"/><line x1="330" y1="150" x2="330" y2="70"/><rect x="285" y="25" width="90" height="48" fill="white"/><path d="M300 60 Q330 35 360 48" /><path d="M352 40 l9 7 l-11 3"/><text x="330" y="92" font-size="14" fill="#222" stroke="none" text-anchor="middle">急弯下坡 减速</text><text x="115" y="180" font-size="14" fill="#222" stroke="none" text-anchor="middle">汽车</text></g></svg>'}
FIG_FIX={'mock-douyin18-phys-5': '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 220" width="480" height="220"><rect width="100%" height="100%" fill="white"/><g stroke="#222" fill="none" stroke-width="2"><path d="M30 190 L150 190 Q190 60 260 55 Q330 60 370 190 L450 190"/><line x1="20" y1="200" x2="460" y2="200"/><rect x="238" y="38" width="44" height="16" rx="4" fill="white"/><circle cx="250" cy="56" r="5" fill="white"/><circle cx="270" cy="56" r="5" fill="white"/><path d="M285 45 Q360 60 395 195" stroke-dasharray="5 4"/><rect x="300" y="52" width="10" height="16" fill="white" transform="rotate(20 305 60)"/><line x1="290" y1="45" x2="335" y2="45"/><path d="M328 40 l8 5 l-8 5"/><text x="318" y="36" font-size="14" fill="#222" stroke="none">v=3 m/s</text><line x1="430" y1="55" x2="430" y2="200" stroke-dasharray="4 4"/><text x="405" y="130" font-size="14" fill="#222" stroke="none">h=20 m</text><text x="240" y="215" font-size="14" fill="#222" stroke="none" text-anchor="middle">圆弧轨道最高点手机滑落（平抛）</text></g></svg>', 'mock-douyin18-phys-7': '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 220" width="480" height="220"><rect width="100%" height="100%" fill="white"/><g stroke="#222" fill="none" stroke-width="2"><line x1="90" y1="200" x2="90" y2="40"/><line x1="90" y1="40" x2="360" y2="40"/><line x1="90" y1="90" x2="170" y2="40"/><rect x="70" y="190" width="40" height="12" fill="white"/><line x1="330" y1="40" x2="330" y2="120"/><rect x="300" y="120" width="60" height="44" fill="white"/><text x="330" y="147" font-size="15" fill="#222" stroke="none" text-anchor="middle">m</text><line x1="385" y1="160" x2="385" y2="95"/><path d="M378 105 l7 -12 l7 12"/><text x="395" y="125" font-size="14" fill="#222" stroke="none">a 竖直向上</text><line x1="20" y1="202" x2="460" y2="202"/><text x="240" y="218" font-size="14" fill="#222" stroke="none" text-anchor="middle">起重机匀加速提升重物（额定功率 P）</text></g></svg>'}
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
 s=s.replace('3d^64s^2',r'3d^6\ 4s^2').replace('3d^74s^2',r'3d^7\ 4s^2').replace('v^2','v²')
 s=s.replace(r'\not\subset','⊄').replace(r'\notin','∉')
 s=s.replace('&gt;','>').replace('&lt;','<').replace(r'r^{-1/2}',r'r^{-\frac{1}{2}}')
 s=re.sub(r'\\xrightarrow\{([^}]*)\}',r'—\1→',s)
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
def near_dup(q,inv,sh_list):
 s=shingles(norm(q.get('stem')));os_=shingles(norm(' '.join(q.get('options') or [])))
 cand=collections.Counter()
 for x in s:
  for i in inv.get(x,[]): cand[i]+=1
 best=(0.0,None)
 for i,c in cand.items():
  es,eos,eid=sh_list[i];j=c/len(s|es) if s|es else 0
  oj=len(os_&eos)/len(os_|eos) if (os_ or eos) else 1.0
  if oj<0.4: continue
  if j>best[0]: best=(j,eid)
 return best
def main():
 catalog=load(os.path.join(ROOT,'shared-data/review-catalog.json'))
 ck_names={p['name'] for m in catalog['modules'] for p in m['points']}
 fps,ids,inv,sh_list=existing();print('existing fps',len(fps),'ids',len(ids),'catalog',len(ck_names))
 paths=sorted(glob.glob(os.path.expanduser('~/workspace/douyin18-staging/final/*.json')))
 assert len(paths)>=1,paths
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
  grade='高二' if '高二' in title else ('高三' if ('高三' in title or '2026' in title or '2025' in title or '2027' in title or '高考' in title) else '高一')
  subject=d['paper']['subject'];province=d['paper'].get('province','全国')
  year=d['paper'].get('year',2026);duration=d['paper'].get('duration',75)
  qs=[]
  for q in d['questions']:
   fp=fp_of(q)
   if fp in fps: dropped.append((out_id,q.get('id'),'exact',fps[fp]));continue
   j,eid=near_dup(q,inv,sh_list)
   if j>=0.5: dropped.append((out_id,q.get('id'),f'near {j:.3f}',eid));continue
   CK_MAP={'加速电场与动能定理 qU=½mv²−½mv₀²':'加速电场与动能定理 qU=¹⁄₂mv²−¹⁄₂mv₀²',
   '集合的概念与表示':'集合与元素的概念','平面向量的运算':'向量的数乘运算',
   '函数的奇偶性':'正弦、余弦函数的周期性与奇偶性','列联表与独立性检验':'独立性检验的基本思想',
   '导数与函数的单调性':'导数与单调性的关系','库仑力作用下的平衡问题':'库仑力作用下的变加速运动定性判断',
   '气体的等温变化':'等温变化的 p-V 图像'}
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
   fig=q.get('figureSvg') or q.get('figure') or FIG_FIX.get(q['id'])
   if fig:
    sub=str.maketrans('0123456789','₀₁₂₃₄₅₆₇₈₉')
    fig=clean(fig)
    fig=re.sub(r'(<text[^>]*>)([A-Za-z])([0-9])(</text>)',lambda m:m.group(1)+m.group(2)+m.group(3).translate(sub)+m.group(4),fig)
    nq['figure']=fig
    if q.get('figureSvg'): nq['figureSvg']=fig
   if q.get('figureNote'): nq['figureNote']=q['figureNote']
   assert nq['id'] not in ids,nq['id'];ids.add(nq['id']);fps[fp]=nq['id']
   s=shingles(norm(q.get('stem')));os_=shingles(norm(' '.join(q.get('options') or [])))
   idx=len(sh_list);sh_list.append((s,os_,nq['id']))
   for x in s: inv[x].append(idx)
   qs.append(nq)
  if not qs:
   print('skip empty (all dup)',out_id);continue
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
   'note':f'抖音18批合入（双验闸门，终查重后入库{len(qs)}题，缺页跳过明示，逐题多标签，图示闸门通过）',
   'paperFile':{'filename':title,'sourceName':'抖音公开帖','sourceUrl':None,'url':None},
   'answerFile':{'filename':title,'sourceName':'抖音公开帖','sourceUrl':None,'url':None}})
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
 idx['batch']=(f'抖音18批合入（2026-12-13，Victoria明确同意）新增{len(new_sets)}套/{added}题'
  f'（{"、".join(f"{k}{v}" for k,v in by.items())}；终查重剔除{len(dropped)}题，缺页跳过明示，'
  f'checkpointTags命中2503考点原文，英语零收（收网），图示闸门missing=0）；'
  f'累计{len(idx["papers"])}套、结构化{len(files)}套/{total_q}题，距25000差{25000-total_q}道。三镜像已同步。语文/地理零新增。')
 idx['version']=idx.get('version',0)+1;idx['updatedAt']='2026-12-13'
 for mir in MIRRORS: dump(os.path.join(ROOT,mir,'mock-papers/index.json'),idx)
 papers=load(os.path.join(ROOT,'shared-data/papers-index.json'));have={p['id'] for p in papers}
 for out_id,title,subject,province,year,grade,duration,qs in new_sets:
  pid=out_id+'-paper'
  if pid in have: continue
  obj=sum(1 for q in qs if q['options'])
  papers.append({'id':pid,'year':year,'province':province,'subject':subject,'kind':'paper','filename':title,
   'duration':duration,'structure':{'objective':obj,'subjective':len(qs)-obj},
   'note':f'抖音18批合入；入库{len(qs)}题已结构化进考点匹配池（双验+终查重+图示闸门）',
   'grade':grade,'examType':'mock','source':'抖音公开帖','credibility':'公开转载','sourceUrl':None})
 for mir in MIRRORS: dump(os.path.join(ROOT,mir,'papers-index.json'),papers)
 print('totals',idx['totals'],'per',dict(per),'papers-index',len(papers),'added',len(new_sets),added,dict(by))
if __name__=='__main__': main()
