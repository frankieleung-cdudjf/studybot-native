#!/usr/bin/env python3
"""考点匹配召回实测：按双端 App 实际匹配逻辑复刻计分。

iOS (Stores.swift matchQuestions): hay=stem+chapter+tags+checkpointTags+subject;
  terms=关键词+同义词表扩展+2字滑窗; score=sum(len(t)*2 for t in terms if t in hay)
  + (10 if 关键词 in hay); score>0 入选, 按分降序取前100。
  (v9.50 前 hay 不含 checkpointTags; 基线模式 --baseline-code 时亦不含)
Android (Repository.kt matchQuestions): tokens=整词+同义词(整词精确命中表)+
  非重叠2字切分; hay=stem+source+type (+tags+checkpointTags, v9.50 修复后;
  --baseline-code 时不含标签, 复刻旧行为); token 长>=3 计3分否则2分;
  strong=score>=3 全返回; 无 strong 时 score>0 前10兜底。
池: 真题 papers-structured + 模拟 mock-papers + 向量库 questions/vector-bank
  (与 App allPracticeQuestions / matchQuestions 池一致)。
另报纯标签口径: tags/checkpointTags 中含关键词整词(子串)的题数, 隔离打标效果。
用法: tagging_recall.py [--ref origin/main] [--baseline-code] [关键词...]
  --ref 从 git 指定版本读数据(回填前基线); 缺省读工作区文件。
"""
import json, subprocess, sys, collections, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEYWORDS = ["导数隐零点", "异面直线夹角", "椭圆动点", "弦长",
            "导数切线问题", "数列求和", "圆锥曲线离心率"]

IOS_SYN = {
    "异面直线": ["异面直线夹角", "异面直线", "异面"],
    "椭圆": ["椭圆", "椭圆动点", "椭圆方程", "焦点"],
    "弦长": ["弦长", "弦长公式", "弦长问题", "相交弦", "中点弦", "弦心距", "椭圆弦长", "双曲线弦长", "抛物线弦长", "焦点弦", "圆的弦长"],
    "基因": ["基因", "遗传", "DNA", "染色体"],
    "大气环流": ["大气环流", "三圈环流", "气压带", "风带"],
    "动量": ["动量", "动量守恒", "冲量"],
    "电磁感应": ["电磁感应", "感应电流", "法拉第"],
    "函数": ["函数", "定义域", "值域", "单调性"],
    "数列": ["数列", "等差", "等比", "求和"],
    "立体几何": ["立体几何", "空间距离", "二面角", "线面角"],
    "化学平衡": ["化学平衡", "平衡移动", "勒夏特列"],
    "原电池": ["原电池", "电化学", "电极"],
}
AND_SYN = {
    "异面直线": ["异面", "直线", "夹角"], "椭圆": ["椭圆", "圆锥曲线", "焦点"],
    "弦长": ["弦长", "弦长公式", "弦长问题", "相交弦", "中点弦", "弦心距", "椭圆弦长", "双曲线弦长", "抛物线弦长", "焦点弦", "圆的弦长"], "电流": ["电流", "恒定电流", "欧姆定律"],
    "电阻": ["电阻", "电阻定律", "串并联"], "函数": ["函数", "单调性", "值域"],
    "导数": ["导数", "切线", "极值"], "向量": ["向量", "空间向量", "数量积"],
    "基因": ["基因", "遗传", "DNA"], "大气环流": ["大气", "环流", "气压带", "风带"],
    "原电池": ["原电池", "电化学", "电极"], "平抛": ["平抛", "抛体", "运动"],
    "碰撞": ["碰撞", "动量", "弹性碰撞"],
}


def load_pool(ref):
    pool = []  # dict kind, stem, chapter, tags, checkpointTags, subject, source, type
    _cache = {}
    def read(path):
        if ref:
            if not _cache:  # cat-file --batch 一次读全部 (逐文件 git show 太慢)
                paths = []
                for d in ("shared-data/papers-structured", "shared-data/mock-papers"):
                    paths += [x for x in listdir(d) if not x.endswith("index.json")]
                paths.append("shared-data/questions/vector-bank.json")
                proc = subprocess.run(
                    ["git", "-C", ROOT, "cat-file", "--batch"],
                    input=("\n".join(f"{ref}:{x}" for x in paths) + "\n").encode(),
                    capture_output=True)
                out, pos = proc.stdout, 0
                for x in paths:
                    nl = out.index(b"\n", pos)
                    header = out[pos:nl].decode(); pos = nl + 1
                    parts = header.split(" ")
                    if len(parts) < 3 or parts[1] == "missing":
                        _cache[x] = None; continue
                    size = int(parts[2])
                    _cache[x] = out[pos:pos + size].decode("utf-8", "replace")
                    pos += size + 1
            return _cache.get(path)
        p = os.path.join(ROOT, path)
        return open(p, encoding="utf-8").read() if os.path.exists(p) else None
    def listdir(path):
        if ref:
            out = subprocess.run(["git", "-C", ROOT, "ls-tree", "--name-only", ref, path + "/"],
                                 capture_output=True, text=True)
            return [l.strip() for l in out.stdout.splitlines() if l.strip().endswith(".json")]
        d = os.path.join(ROOT, path)
        return [f"{path}/{f}" for f in sorted(os.listdir(d)) if f.endswith(".json")]
    for kind, d in [("真题", "shared-data/papers-structured"), ("模拟", "shared-data/mock-papers")]:
        for path in listdir(d):
            if path.endswith("index.json"):
                continue
            raw = read(path)
            if not raw:
                continue
            data = json.loads(raw)
            paper = data.get("paper", {})
            for q in data.get("questions", []):
                pool.append(dict(kind=kind, id=q.get("id", ""), stem=q.get("stem") or "",
                                 chapter=(paper.get("province", "") + paper.get("subject", "")
                                          + ("模拟" if kind == "模拟" else "")),
                                 tags=q.get("tags") or [],
                                 checkpointTags=q.get("checkpointTags") or [],
                                 subject=q.get("subject") or paper.get("subject", ""),
                                 source=q.get("source") or "", type=q.get("type") or ""))
    raw = read("shared-data/questions/vector-bank.json")
    if raw:
        for q in json.loads(raw):
            pool.append(dict(kind="向量库", id=q.get("id", ""), stem=q.get("stem") or "",
                             chapter=q.get("chapter") or "", tags=q.get("tags") or [],
                             checkpointTags=q.get("checkpointTags") or [],
                             subject=q.get("subject") or "", source=q.get("source") or "",
                             type=q.get("type") or ""))
    return pool


OLD_IOS_SYN = dict(IOS_SYN, **{"弦长": ["弦长", "弦", "相交弦"]})
OLD_AND_SYN = dict(AND_SYN, **{"弦长": ["弦长", "弦", "直线与圆"]})


def ios_match(kw, pool, baseline_code):
    terms = {kw}
    for key, syns in (OLD_IOS_SYN if baseline_code else IOS_SYN).items():
        if key in kw or any(s in kw for s in syns):
            terms.update(syns); terms.add(key)
    for i in range(len(kw) - 1):
        terms.add(kw[i:i + 2])
    scored = []
    for q in pool:
        hay = q["stem"] + " " + q["chapter"] + " " + " ".join(q["tags"]) + " " + q["subject"]
        if not baseline_code:
            hay += " " + " ".join(q["checkpointTags"])
        score = sum(len(t) * 2 for t in terms if len(t) >= 2 and t in hay)
        if kw in hay:
            score += 10
        if score > 0:
            scored.append((q, score))
    scored.sort(key=lambda x: -x[1])
    return scored, scored[:100]


def android_match(kw, pool, baseline_code):
    toks = [kw] + (OLD_AND_SYN if baseline_code else AND_SYN).get(kw, [])
    if len(kw) >= 4:
        i = 0
        while i + 2 <= len(kw):
            toks.append(kw[i:i + 2]); i += 2
    toks = list(dict.fromkeys(toks))
    scored = []
    for q in pool:
        hay = q["stem"] + " " + q["source"] + " " + q["type"]
        if not baseline_code:
            hay += " " + " ".join(q["tags"]) + " " + " ".join(q["checkpointTags"])
        s = sum(3 if len(t) >= 3 else 2 for t in toks if t in hay)
        scored.append((q, s))
    strong = [(q, s) for q, s in scored if s >= 3]
    strong.sort(key=lambda x: -x[1])
    if strong:
        return strong
    rest = [(q, s) for q, s in scored if s > 0]
    rest.sort(key=lambda x: -x[1])
    return rest[:10]


def split(hits):
    c = collections.Counter(q["kind"] for q, *_ in hits)
    return f"真题{c['真题']}/模拟{c['模拟']}/向量{c['向量库']}=共{sum(c.values())}"


def main():
    args = sys.argv[1:]
    ref = None; baseline_code = False; kws = []
    i = 0
    while i < len(args):
        if args[i] == "--ref":
            ref = args[i + 1]; i += 2
        elif args[i] == "--baseline-code":
            baseline_code = True; i += 1
        else:
            kws.append(args[i]); i += 1
    pool = load_pool(ref)
    print(f"池: {collections.Counter(q['kind'] for q in pool)} ref={ref or '工作区'} "
          f"code={'回填前(安卓hay不含tags)' if baseline_code else 'v9.50后(双端hay含tags+checkpointTags)'}")
    for kw in kws or KEYWORDS:
        tag_hits = [(q,) for q in pool
                    if any(kw in t for t in q["tags"] + q["checkpointTags"])]
        ios_all, ios_top = ios_match(kw, pool, baseline_code)
        and_hits = android_match(kw, pool, baseline_code)
        print(f"{kw}: 纯标签整词 {split(tag_hits)} | iOS score>0 {split(ios_all)}"
              f" 前100 {split(ios_top)} | 安卓返回 {split(and_hits)}")


if __name__ == "__main__":
    main()
