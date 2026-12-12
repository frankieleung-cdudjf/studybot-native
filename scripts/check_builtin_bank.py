#!/usr/bin/env python3
"""内置向量题库闸门：三镜像一致、119道、字段形态与双端模型兼容（figure/solutionFigure 字符串或数组）。"""
import json, hashlib, sys
paths=["shared-data/questions/vector-bank.json","ios/StudyBot/Resources/vector-bank.json","android/app/src/main/assets/questions/vector-bank.json"]
hashes=[]
for p in paths:
    data=open(p,'rb').read(); hashes.append(hashlib.md5(data).hexdigest())
    d=json.loads(data); assert isinstance(d,list) and len(d)==119,(p,len(d))
    for q in d:
        for k in ("id","stem"): assert isinstance(q.get(k),str) and q[k],(p,q.get("id"),k)
        for k in ("figure","solutionFigure"):
            v=q.get(k); assert v is None or isinstance(v,str) or (isinstance(v,list) and all(isinstance(x,str) for x in v)),(p,q["id"],k)
assert len(set(hashes))==1,hashes
print("builtin bank OK: 119 questions, mirrors identical",hashes[0])
