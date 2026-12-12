#!/usr/bin/env python3
"""v9.51 Lane B 补充: 小红书试点 163 题 checkpointTags 回填。

163 题 tags 全非空但 checkpointTags 字段缺失。物理 20 题由
tag_physics_v951.py 全量回填覆盖; 本脚本处理其余 143 题:
数学 38 / 化学 18 / 生物 20 按 review-catalog 对应学科二级考点 points
原文名匹配挂靠 (标签册/章前缀定模块范围 + point 名/模块 keywords 与
标签+题干重叠计分, 取 top 点); 英语 67 题 review-catalog 无英语模块
(2503 考点体系为物化生数地), 不编造挂靠, 补空数组字段保持双字段格式,
待英语考点体系建立后回填。只加 checkpointTags, 不改 tags/题干/答案。
三镜像同步。用法: python3 scripts/tag_xhs_checkpoint_v951.py [--dry-run]
"""
import json, os, re, sys, collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = {  # 文件名 -> catalog subject (None=无对应考点体系)
    "2025-baishi-math-g2.json": "math",
    "2025-dec-math-g2.json": "math",
    "2025-jiangnan-bio-g2.json": "bio",
    "2025-xinan-chem.json": "chem",
    "2026-z20-english.json": None,
}
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]


def bigrams(text):
    text = re.sub(r"[^0-9A-Za-z\u4e00-\u9fff]", "", text)
    return {text[i:i + 2] for i in range(len(text) - 1)}


def checkpoint_for(q, modules):
    tags = q.get("tags") or []
    stem = (q.get("stem") or "")[:600]
    ana = (q.get("analysis") or "")[:300]
    tag_text = " ".join(tags)
    # 标签册/章前缀 (如 选择性必修一·神经调节) 给模块加权
    chapter_hints = [t.split("·")[-1] for t in tags if "·" in t]
    scored = []
    for m in modules:
        mod_bonus = 0
        for h in chapter_hints:
            if h and (h in m["name"] or h in m["chapter"] or
                      any(h in k or k in h for k in
                          re.split(r"\s*·\s*", m.get("keywords") or "") if len(k) >= 2)):
                mod_bonus = max(mod_bonus, 6)
        kw_hits = sum(1 for k in re.split(r"\s*·\s*", m.get("keywords") or "")
                      if len(k) >= 2 and (k in tag_text or k in stem)) * 0.5
        for p in m["points"]:
            name = p["name"]
            score = mod_bonus * 0.3 + kw_hits
            # point 名与标签整词互含
            for t in tags:
                core = t.split("·")[-1]
                if len(core) >= 3 and (core in name or name in core):
                    score += 8
                elif len(core) >= 2 and core in name:
                    score += 4
            # point 名二元组与标签+题干重叠
            nb = bigrams(name)
            overlap = nb & bigrams(tag_text + stem + ana)
            score += len(overlap) / max(1.0, len(nb) ** 0.5) * 2
            if any(g in name for g in ("比较", "协调", "统一性质", "对照表", "综合", "汇总")) \
                    and not any(g in tag_text for g in ("比较", "协调", "综合")):
                score *= 0.35
            if score > 0:
                scored.append((score, name))
    scored.sort(key=lambda x: -x[0])
    out = []
    for score, name in scored:
        if name not in out and (len(out) < 3 or score >= scored[0][0] * 0.6):
            out.append(name)
        if len(out) >= 4:
            break
    return out


def main():
    dry = "--dry-run" in sys.argv
    catalog = json.load(open(os.path.join(ROOT, "shared-data/review-catalog.json"),
                             encoding="utf-8"))
    by_subject = collections.defaultdict(list)
    for m in catalog["modules"]:
        by_subject[m["subject"]].append(m)
    stats = collections.Counter()
    for fn, subj in FILES.items():
        path = os.path.join(ROOT, MIRRORS[0], fn)
        data = json.load(open(path, encoding="utf-8"))
        for q in data["questions"]:
            if subj is None:
                q["checkpointTags"] = []
                stats["英语空数组"] += 1
            else:
                pts = checkpoint_for(q, by_subject[subj])
                q["checkpointTags"] = pts
                stats[q["subject"]] += 1
                stats[q["subject"] + "pts"] += len(pts)
                if pts:
                    stats[q["subject"] + "覆盖"] += 1
                print(q["id"], q["subject"], q.get("tags"), "=>", pts)
        if not dry:
            raw = open(path, encoding="utf-8").read()
            if raw.startswith("{\n"):
                indent = len(raw.split("\n")[1]) - len(raw.split("\n")[1].lstrip())
                text = json.dumps(data, ensure_ascii=False, indent=indent or 2)
            else:
                text = json.dumps(data, ensure_ascii=False)
            if raw.endswith("\n"):
                text += "\n"
            for mdir in MIRRORS:
                with open(os.path.join(ROOT, mdir, fn), "w", encoding="utf-8") as fh:
                    fh.write(text)
    print(stats)
    if dry:
        print("(dry-run)")


if __name__ == "__main__":
    main()
