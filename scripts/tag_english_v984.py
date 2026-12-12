#!/usr/bin/env python3
"""StudyBot v9.84 Lane D: English fine-tag increment (out-of-repo package).

Evidence-based, tags-only, idempotent, max +4 tags/question.
Default: dry-run (writes english-tags-dryrun-v984.json next to this script).
--apply: apply the identical change to the three mirrors
  shared-data / android assets / iOS Resources
and verify that nothing except `tags` changed (field-level hash check).

Evidence sources, in priority order:
 1. The question segment of the stem (last lines / interrogative sentences),
    never the whole passage: wh- words must open a question segment so that
    grammar items containing when/where inside a sentence are not mistagged.
 2. Explicit wording in the analysis (e.g. 被动语态, 例证, 构词).
 3. Existing specific tags that imply a searchable parent alias
    (e.g. 被动语态 -> 语态, 一般过去时/时态语态 -> 时态).
No tag is derived from a generic coarse tag alone.
"""
import argparse, collections, hashlib, json, os, re, sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = [os.path.join(REPO, "shared-data"),
           os.path.join(REPO, "android/app/src/main/assets"),
           os.path.join(REPO, "ios/StudyBot/Resources")]
KINDS = ("papers-structured", "mock-papers")
MAX_ADD = 4

def question_segment(stem: str) -> str:
    """Last up-to-3 non-empty lines plus interrogative sentences in the tail."""
    tail = (stem or "")[-700:]
    lines = [ln.strip() for ln in tail.splitlines() if ln.strip()]
    segs = lines[-3:]
    segs += re.findall(r"[^.!?\n]*\?", tail)
    return "\n".join(segs)

# (tag, question-segment regex or None, analysis substrings, implying tags)
RULES = [
    ("目的关系", r"(?im)^\s*(?:\d+[.、)]\s*)?Why (?:does|did) the (?:author|writer|speaker) (?:mention|give|use)\b|purpose of (?:mentioning|giving|using)",
     ["目的关系"], []),
    ("因果关系", r"(?im)^\s*(?:\d+[.、)]\s*)?Why\b|\breason (?:for|why)\b|\bcause of\b|what (?:caused|led to)",
     ["因果关系", "因果逻辑"], []),
    ("时间信息", r"(?im)^\s*(?:\d+[.、)]\s*)?When (?:did|does|do|will|was|were|is)\b|what (?:time|date|year|day)\b",
     [], []),
    ("地点信息", r"(?im)^\s*(?:\d+[.、)]\s*)?Where (?:did|does|do|is|was|were|can|will)\b",
     [], []),
    ("人物信息", r"(?im)^\s*(?:\d+[.、)]\s*)?Who (?:is|was|did|does|will|can)\b",
     [], []),
    ("数字信息", r"(?i)\bHow (?:many|much|old|long|often|far|tall|heavy)\b",
     [], []),
    ("顺序信息", r"(?i)correct order|right order|in what order|order of (?:events|the)|sequence of events",
     ["顺序信息", "事件顺序"], []),
    ("段落大意", r"(?i)main idea of (?:the )?(?:first|second|third|fourth|last|\d\w*) paragraph|paragraph \d+ mainly|mainly (?:discussed|talked about) in paragraph",
     ["段落大意", "段落主旨"], []),
    ("同义替换", r"(?i)closest in meaning|can be replaced by|similar meaning to",
     ["同义替换", "同义复现"], []),
    ("例证关系", r"(?i)example (?:is )?(?:used|given) to (?:show|illustrate|prove)|mentions? .{0,40}as an example",
     ["例证", "举例说明", "举例论证"], []),
    ("文章结构", r"(?i)structure of (?:the )?(?:passage|text|article)|how is (?:the )?(?:passage|text) (?:organized|developed)|organization of the passage",
     ["文章结构", "篇章结构", "行文结构"], []),
    ("图表信息", r"(?i)according to the (?:chart|table|graph|poster|notice|advertisement)|from the (?:chart|table|graph|poster)",
     ["图表信息", "图表数据", "图表作文", "图表写作"], []),
    ("语态", None, ["被动语态"], ["被动语态"]),
    ("时态", None, ["一般过去时", "一般现在时", "现在完成时", "过去完成时", "过去进行时",
                     "现在进行时", "一般将来时", "过去将来时"],
     ["时态语态", "一般过去时", "一般现在时", "现在完成时", "过去完成时", "过去进行时",
      "现在进行时", "一般将来时", "动词时态"]),
    ("短语动词", None, ["短语动词", "动词短语"], ["短语动词"]),
    ("构词法", None, ["构词法", "派生词", "词形变化", "词性转换"], ["构词法"]),
    ("信息匹配", r"(?i)match (?:each|the) .{0,30}with|matching (?:task|exercise)",
     ["信息匹配"], []),
]

def propose(q):
    tags = list(q.get("tags") or [])
    have = set(tags)
    seg = question_segment(q.get("stem") or "")
    qtype = q.get("type") or ""
    seg_ok = bool(re.search(r"阅读|听力|单选|单项|简答", qtype)) or bool(
        have.intersection({"阅读理解", "听力", "听力理解"}))
    analysis = q.get("analysis") or ""
    adds = []
    for tag, pat, an_subs, implying in RULES:
        if tag in have or len(adds) >= MAX_ADD:
            continue
        if pat and seg_ok and re.search(pat, seg) and not (tag == "因果关系" and ("目的关系" in adds or "目的关系" in have)
                 and re.search(r"(?i)why (?:does|did) the (?:author|writer|speaker) (?:mention|give|use)", seg)):
            adds.append(tag)
        elif any(s in analysis for s in an_subs):
            adds.append(tag)
        elif implying and have.intersection(implying):
            adds.append(tag)
    return adds

def load_questions(base):
    """relpath -> parsed json, for english-bearing files only (all files scanned)."""
    out = {}
    for kind in KINDS:
        d = os.path.join(base, kind)
        for fn in sorted(os.listdir(d)):
            if fn.endswith(".json"):
                with open(os.path.join(d, fn), encoding="utf-8") as f:
                    out[f"{kind}/{fn}"] = json.load(f)
    return out

def strip_tags(data):
    """Hash of everything except question tags, to prove tags-only change."""
    import copy
    d = copy.deepcopy(data)
    for q in d.get("questions", []) if isinstance(d, dict) else []:
        q.pop("tags", None)
    return hashlib.md5(json.dumps(d, ensure_ascii=False, sort_keys=True).encode()).hexdigest()

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true", help="write three mirrors (default dry-run)")
    ap.add_argument("--repo", default=REPO)
    args = ap.parse_args()
    mirrors = [os.path.join(args.repo, "shared-data"),
               os.path.join(args.repo, "android/app/src/main/assets"),
               os.path.join(args.repo, "ios/StudyBot/Resources")]
    data = load_questions(mirrors[0])
    eng, changed, added = [], 0, collections.Counter()
    before_recall, after_recall = collections.Counter(), collections.Counter()
    examples = []
    plan = {}  # (rel, qid) -> adds
    for rel, doc in data.items():
        for q in doc.get("questions", []) if isinstance(doc, dict) else []:
            if q.get("subject") != "英语":
                continue
            eng.append(q)
            for t in q.get("tags") or []:
                before_recall[t] += 1
            adds = propose(q)
            if adds:
                changed += 1
                plan[(rel, q.get("id"))] = adds
                for t in adds:
                    added[t] += 1
                if len(examples) < 12:
                    examples.append({"id": q.get("id"), "adds": adds,
                                     "segment": question_segment(q.get("stem") or "")[-220:]})
            for t in (q.get("tags") or []) + adds:
                after_recall[t] += 1
    lens_b = [len(q.get("tags") or []) for q in eng]
    total_add = sum(added.values())
    report = {
        "english_questions": len(eng), "changed_questions": changed,
        "added_tag_instances": total_add,
        "mean_before": round(sum(lens_b) / len(lens_b), 4),
        "mean_after": round((sum(lens_b) + total_add) / len(lens_b), 4),
        "min_before": min(lens_b),
        "added_by_tag": dict(added.most_common()),
        "recall_before_after": {t: [before_recall.get(t, 0), after_recall.get(t, 0)]
                                for t, _, _, _ in RULES},
        "examples": examples, "applied": bool(args.apply),
    }
    if args.apply:
        for base in mirrors:
            docs = load_questions(base)
            for rel, doc in docs.items():
                h0 = strip_tags(doc)
                touched = False
                for q in doc.get("questions", []) if isinstance(doc, dict) else []:
                    adds = plan.get((rel, q.get("id")))
                    if adds:
                        cur = list(q.get("tags") or [])
                        q["tags"] = cur + [t for t in adds if t not in cur]
                        touched = True
                if touched:
                    assert strip_tags(doc) == h0, f"non-tags change in {base}/{rel}"
                    with open(os.path.join(base, rel), "w", encoding="utf-8") as f:
                        json.dump(doc, f, ensure_ascii=False, indent=1)
        report["mirrors_written"] = mirrors
    out = os.path.join(REPO, "english-tags-dryrun-v984.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=1)
    print(json.dumps({k: v for k, v in report.items() if k != "examples"},
                     ensure_ascii=False, indent=1))
    print("report:", out)

if __name__ == "__main__":
    main()
