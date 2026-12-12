#!/usr/bin/env python3
"""StudyBot v9.83 Lane D: English fine-tag augmentation (dry-run by default).

Only ever modifies the `tags` field of English questions. Rules are evidence
based: a fine tag is added only when the stem (English question wording),
the analysis (Chinese explanation) or the existing tags explicitly support it.
Cap: at most 4 new tags per question, fine tags first.

Usage:
  python3 english_fine_tags_v983.py --repo repo            # dry-run report
  python3 english_fine_tags_v983.py --repo repo --apply    # write 3 mirrors
Mirrors: shared-data/, android/app/src/main/assets/, ios/StudyBot/Resources/
(each containing papers-structured/ and mock-papers/).
Idempotent: re-running after --apply adds nothing.
"""
import argparse, collections, hashlib, json, os, re, statistics, sys

POOLS = ["papers-structured", "mock-papers"]
MIRRORS = ["shared-data", "android/app/src/main/assets", "ios/StudyBot/Resources"]
MAX_ADD = 4

# --- reading/listening question-wording rules (stem, case-insensitive) ---
STEM_RULES = [
    (r"best title|title for (the|this)", ["标题选择", "主旨大意"]),
    (r"mainly about|main idea|main purpose of the (text|passage)", ["主旨大意"]),
    (r"paragraph \d+ (mainly|is mainly)", ["段落大意"]),
    (r"paragraph \d+", ["段落信息定位"]),
    (r"purpose of (the|this)|author('s)? purpose|aims? to|intends? to", ["写作意图"]),
    (r"attitude|feel about|opinion (of|about|on)", ["作者态度"]),
    (r"underlined (word|phrase)|closest in meaning|mean by|meaning of the (word|phrase)", ["词义猜测"]),
    (r"refer(s|red)? to|pronoun", ["指代关系"]),
    (r"can (we|you) (infer|learn|conclude)|infer|imply|conclude|probably (true|be)|learn from", ["推理判断"]),
    (r"where is this text|taken from|probably from a", ["文章出处", "体裁判断"]),
    (r"(?:^|\n)\s*(how many|how much|how old|how long|how far|how often)", ["数字信息"]),
    (r"(?:^|\n)\s*(when|what time|at what time|how soon)\b", ["时间信息"]),
    (r"(?:^|\n)\s*where\b", ["地点信息"]),
    (r"(?:^|\n)\s*why\b", ["原因理解"]),
    (r"(?:^|\n)\s*who (is|are|was|were|does|did)", ["人物信息"]),
    (r"relationship between", ["人物关系"]),
    (r"what (does|did) the (man|woman|speaker) (mean|imply)", ["言外之意", "推理判断"]),
    (r"what are the (two )?speakers (mainly )?talking about", ["听力主旨"]),
    (r"what will the (man|woman) (probably )?do", ["行动预测", "推理判断"]),
    (r"where (does|did) the conversation (probably )?take place", ["地点判断"]),
    (r"what is the (man|woman)('s)? (job|occupation)", ["职业判断"]),
]

# --- grammar / logic / writing rules (analysis + stem + existing tags) ---
TEXT_RULES = [
    ("不定式", ["不定式"]), ("动名词", ["动名词"]),
    ("现在分词", ["现在分词"]), ("过去分词", ["过去分词"]),
    ("非谓语", ["非谓语动词"]),
    ("定语从句", ["定语从句"]), ("名词性从句", ["名词性从句"]),
    ("宾语从句", ["名词性从句", "宾语从句"]), ("主语从句", ["名词性从句", "主语从句"]),
    ("表语从句", ["名词性从句", "表语从句"]), ("同位语从句", ["同位语从句"]),
    ("状语从句", ["状语从句"]), ("时间状语", ["状语从句", "时间状语从句"]),
    ("条件状语", ["状语从句", "条件状语从句"]), ("让步状语", ["状语从句", "让步状语从句"]),
    ("原因状语", ["状语从句", "原因状语从句"]), ("目的状语", ["状语从句", "目的状语从句"]),
    ("结果状语", ["状语从句", "结果状语从句"]),
    ("倒装", ["倒装句"]), ("强调句", ["强调句"]), ("虚拟语气", ["虚拟语气"]),
    ("被动语态", ["被动语态"]), ("主动语态", ["主动语态"]),
    ("现在完成时", ["现在完成时"]), ("过去完成时", ["过去完成时"]),
    ("将来完成时", ["将来完成时"]), ("现在进行时", ["现在进行时"]),
    ("过去进行时", ["过去进行时"]), ("一般现在时", ["一般现在时"]),
    ("一般过去时", ["一般过去时"]), ("一般将来时", ["一般将来时"]),
    ("过去将来时", ["过去将来时"]),
    ("情态动词", ["情态动词"]), ("主谓一致", ["主谓一致"]),
    ("冠词", ["冠词"]), ("介词", ["介词"]), ("代词", ["代词"]),
    ("比较级", ["比较级"]), ("最高级", ["最高级"]),
    ("词性转换", ["词性转换"]), ("固定搭配", ["固定搭配"]),
    ("短语动词", ["短语动词"]), ("动词短语", ["短语动词"]),
    ("并列连词", ["并列连词"]), ("从属连词", ["从属连词"]),
    ("转折", ["转折关系", "逻辑关系"]), ("因果", ["因果关系", "逻辑关系"]),
    ("递进", ["递进关系", "逻辑关系"]), ("让步", ["让步关系", "逻辑关系"]),
    ("并列关系", ["并列关系", "逻辑关系"]), ("对比", ["对比关系", "逻辑关系"]),
    ("举例", ["举例说明", "逻辑关系"]), ("总结", ["总结归纳", "逻辑关系"]),
    ("建议信", ["建议信"]), ("邀请信", ["邀请信"]), ("申请信", ["申请信"]),
    ("道歉信", ["道歉信"]), ("感谢信", ["感谢信"]), ("祝贺信", ["祝贺信"]),
    ("慰问信", ["慰问信"]), ("求助信", ["求助信"]), ("推荐信", ["推荐信"]),
    ("演讲稿", ["演讲稿"]), ("通知", ["通知"]), ("广播稿", ["广播稿"]),
    ("影评", ["影评"]), ("书评", ["书评"]), ("贺卡", ["贺卡"]), ("明信片", ["明信片"]),
    ("情感描写", ["情感描写"]), ("心理描写", ["心理描写"]),
    ("动作描写", ["动作描写"]), ("环境描写", ["环境描写"]),
    ("情节续写", ["情节续写"]), ("概要", ["概要写作"]),
    ("同义替换", ["同义替换"]), ("原词复现", ["原词复现"]),
    ("指代", ["指代关系"]), ("衔接", ["语篇衔接"]),
]

def fine_tags(q):
    stem = (q.get("stem") or "")
    # Evidence = stem + analysis only; existing coarse tags must not spawn
    # generic derivative tags (e.g. 逻辑衔接 -> 语篇衔接 for every 七选五).
    text = stem + "\n" + (q.get("analysis") or "")
    typ = q.get("type") or ""
    out = []
    def add(t):
        if t not in out and t not in (q.get("tags") or []):
            out.append(t)
    # Stem wording rules only for reading/listening questions (NOT generic
    # grammar 单选, where when/where/why are clause words, not question types).
    tags0 = q.get("tags") or []
    if any(k in typ for k in ("阅读", "听力")) or "阅读理解" in tags0 or \
       any("听力" in t for t in tags0) or \
       (typ == "单选" and any(k in tags0 for k in ("细节理解", "推理判断", "主旨大意", "信息定位"))):
        # Question wording sits at the end when the passage is embedded.
        low = stem[-400:].lower()
        for pat, tags in STEM_RULES:
            if re.search(pat, low):
                for t in tags: add(t)
    for kw, tags in TEXT_RULES:
        if kw in text:
            for t in tags: add(t)
    # Seven-choice / cloze structural fine tags when evidence present.
    if "七选五" in typ or "七选五" in (q.get("tags") or []):
        if any(k in text for k in ("段落衔接", "段首", "段尾", "承上启下", "上下文衔接")):
            add("段落衔接")
    return out[:MAX_ADD]

def load_pool(repo, mirror):
    files = {}
    for pool in POOLS:
        d = os.path.join(repo, mirror, pool)
        for fn in sorted(os.listdir(d)):
            if fn.endswith(".json") and fn != "index.json":
                with open(os.path.join(d, fn), encoding="utf-8") as f:
                    files[f"{pool}/{fn}"] = json.load(f)
    return files

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="repo")
    ap.add_argument("--apply", action="store_true")
    ap.add_argument("--out", default="english-tags-dryrun.json")
    a = ap.parse_args()

    mirrors = {m: load_pool(a.repo, m) for m in MIRRORS}
    # Mirror consistency before: same file set + identical English tags.
    base = mirrors[MIRRORS[0]]
    mirror_ok = True
    for m in MIRRORS[1:]:
        if set(mirrors[m]) != set(base):
            mirror_ok = False; print(f"MIRROR FILESET DIFF {m}")
            continue
        for rel, data in base.items():
            if json.dumps(data, sort_keys=True, ensure_ascii=False) != \
               json.dumps(mirrors[m][rel], sort_keys=True, ensure_ascii=False):
                mirror_ok = False; print(f"MIRROR CONTENT DIFF {m} {rel}")
    print("mirrors identical before:", mirror_ok)

    eng, changes = [], []
    for rel, data in base.items():
        for q in data.get("questions", []):
            if q.get("subject") != "英语":
                continue
            eng.append(q)
            add = fine_tags(q)
            if add:
                changes.append({"file": rel, "id": q.get("id"), "type": q.get("type"),
                                "old": list(q.get("tags") or []), "add": add})
    before = [len(q.get("tags") or []) for q in eng]
    addmap = {c["id"]: c["add"] for c in changes}
    after = [len(q.get("tags") or []) + len(addmap.get(q.get("id"), [])) for q in eng]
    added_counter = collections.Counter(t for c in changes for t in c["add"])

    recall_keys = ["主旨大意", "标题选择", "作者态度", "写作意图", "词义猜测",
                   "推理判断", "段落大意", "数字信息", "时间信息", "地点信息",
                   "不定式", "动名词", "定语从句", "名词性从句", "状语从句",
                   "倒装句", "虚拟语气", "被动语态", "现在完成时", "转折关系",
                   "因果关系", "建议信", "读后续写", "七选五", "段落衔接", "指代关系"]
    recall = {}
    for k in recall_keys:
        b = sum(1 for q in eng if k in (q.get("tags") or []))
        af = sum(1 for q in eng if k in (q.get("tags") or []) or k in addmap.get(q.get("id"), []))
        recall[k] = [b, af]

    report = {
        "english_questions": len(eng),
        "changed_questions": len(changes),
        "added_tag_instances": sum(added_counter.values()),
        "avg_tags_before": round(statistics.mean(before), 4),
        "avg_tags_after": round(statistics.mean(after), 4),
        "min_before": min(before), "min_after": min(after),
        "dist_before": dict(sorted(collections.Counter(before).items())),
        "dist_after": dict(sorted(collections.Counter(after).items())),
        "top_added": added_counter.most_common(40),
        "recall_exact_tag": recall,
        "mirrors_identical_before": mirror_ok,
        "changes_sample": changes[:20],
    }
    with open(a.out, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=1)
    print(json.dumps({k: report[k] for k in
          ("english_questions", "changed_questions", "added_tag_instances",
           "avg_tags_before", "avg_tags_after", "min_before", "min_after")},
          ensure_ascii=False))
    print("top added:", added_counter.most_common(25))
    print("recall:", recall)

    if not a.apply:
        print("DRY-RUN only; no files written. Re-run with --apply to write 3 mirrors.")
        return
    # Apply identical change to all three mirrors; only `tags` touched.
    for m in MIRRORS:
        for rel, data in mirrors[m].items():
            touched = False
            for q in data.get("questions", []):
                if q.get("subject") == "英语" and q.get("id") in addmap:
                    q["tags"] = list(q.get("tags") or []) + \
                        [t for t in addmap[q["id"]] if t not in (q.get("tags") or [])]
                    touched = True
            if touched:
                p = os.path.join(a.repo, m, rel)
                with open(p, "w", encoding="utf-8") as f:
                    json.dump(data, f, ensure_ascii=False, indent=1)
    print("APPLIED to 3 mirrors (tags only).")

if __name__ == "__main__":
    main()
