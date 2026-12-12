#!/usr/bin/env python3
"""StudyBot v9.64 Lane D: 英语细标签细化。

基线 origin/main=4906d7c (v9.63)。
1. v9.63 新增英语 5 卷 43 题逐题细化: 上海金山一模 29 题
   (语法/选词/议论文阅读/概要)、虚拟语气专项 8 题、道歉/投诉/
   通知写作专项 6 题。补语法/技能/写作子类细标签, 非标标签归一
   (目的状语->不定式作目的状语, pretend to do->动名词/动词搭配)。
   虚拟专项 if 条件句补状语从句/条件状语从句与主句情态动词
   (would/could), 省略 if 倒装补通用倒装。
2. 低标签卷细化: mock-xhs4-eng-g2-final03 全卷 47 题 tags 均值
   4.0 (全库最低档), 按题型/问法/选项/解析逐题补技能与语法细
   标签 (阅读问法子类、七选五衔接方式、完形词性辨析、语法填空
   结构、应用文回信/读后续写子类); 完形45 couldn't 补情态动词,
   语法63 was concerned that 补宾语从句/名词性从句, 语法58
   some of whom 补定语从句/非限制性定语从句。
3. 全库父标签补齐 (子类标签已确凿存在时补通用标签, 不编造):
   应用文写作->应用文、倒装句/省略if倒装->倒装、定语从句子类
   变体->定语从句、情态动词变体->情态动词、虚拟条件句->虚拟
   语气、状语/名词性从句子类变体->通用标签。
4. 薄弱考点漏打补打 3 处 (空位句/范文确凿呈现稀有结构):
   hd2 完形1 It was only after...that 强调句; 理工附单词3
   wish she could 虚拟语气; 2022甲卷52 范文 Not only does 倒装
   + it is high time that 虚拟语气。湖南57/yali63 定语从句
   非标标签归一。
只改 tags 字段, checkpointTags 保持原样 (英语题为空), 非 tags
字段 0 差异; 三镜像同步 (shared-data / ios / android)。
用法: python3 scripts/tag_english_v964.py [--dry-run]
"""
import copy
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data",
           "ios/StudyBot/Resources",
           "android/app/src/main/assets"]
KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
            "名词性从句", "定语从句", "应用文", "道歉信", "投诉信",
            "通知", "建议信", "邀请信"]
JS = "mock-papers/2026-shanghai-jinshan-english.json"
SJ = "mock-papers/2026-subjunctive-english.json"
AP = "mock-papers/2026-writing-apology-english.json"
CP = "mock-papers/2026-writing-complaint-english.json"
NT = "mock-papers/2026-writing-notice-english.json"
G2 = "mock-papers/mock-xhs4-eng-g2-final03.json"
NEW_FILES = [JS, SJ, AP, CP, NT]

# (file, no): (add, remove) —— 证据见行尾注释
OPS = {
    # ---- 任务1a: 金山一模 29 题 ----
    (JS, 1): (["what引导宾语从句"], []),  # driven what is known as...
    (JS, 2): (["逻辑主语一致", "被动关系"], []),  # Supported by...
    (JS, 3): (["伴随状语", "逻辑主语一致"], []),  # Shanghai leads, hosting...
    (JS, 4): (["动词时态"], []),  # projects are adapting
    (JS, 5): (["不定式作目的状语", "非谓语形式"], ["目的状语"]),
    (JS, 6): (["现在完成时", "连词运用"], []),  # has seen...since it upgraded
    (JS, 7): (["先行词指人", "关系代词作主语"], []),  # members who made
    (JS, 8): (["现在完成时", "被动语态"], []),  # has been booked since...
    (JS, 9): (["介词短语作状语", "让步状语"], []),  # In spite of rapid growth
    (JS, 10): (["比较结构", "as well as并列"], []),  # higher costs as well as
    (JS, 11): (["副词作状语", "语境推断"], []),  # massively overlooked
    (JS, 12): (["形容词作定语", "语境推断"], []),  # abstract thought
    (JS, 13): (["动词搭配", "语境推断"], []),  # deepen understanding
    (JS, 14): (["动词搭配", "时态语态"], []),  # are bonding with
    (JS, 15): (["非谓语动词", "动名词", "动词搭配"], ["pretend to do"]),
    # instead of pretending to be patient
    (JS, 16): (["形容词作表语", "一词多义"], []),  # become mean 刻薄
    (JS, 17): (["动词用法", "语境推断"], []),  # shame people 动词
    (JS, 18): (["副词作状语", "对比衔接"], []),  # constructively rather than
    (JS, 19): (["情态动词", "语境推断"], []),  # must redefine it
    (JS, 20): (["名词作定语", "语境推断"], []),  # conflict resolution
    (JS, 36): (["信息提取"], []),  # law basis 细节定位
    (JS, 37): (["细节推断"], []),  # 遗孀质问推人物观点
    (JS, 38): (["原因推断", "逻辑推断"], []),
    (JS, 39): (["主旨归纳", "观点态度"], []),
    (JS, 43): (["数据例证", "段落功能"], []),  # 多地区数据证明全球性
    (JS, 44): (["信息提取"], []),
    (JS, 45): (["同义替换", "词汇辨析"], []),  # lax 词义猜测
    (JS, 46): (["主旨归纳", "语篇结构"], []),
    (JS, 51): (["语篇结构", "观点概括", "逻辑衔接"], []),  # 概要两面概括
    # ---- 任务1b: 虚拟语气专项 8 题 ----
    (SJ, 1): (["状语从句", "条件状语从句", "情态动词"], []),
    # wouldn't have called if...had offered
    (SJ, 2): (["状语从句", "条件状语从句", "情态动词"], []),
    (SJ, 3): (["状语从句", "条件状语从句", "情态动词"], []),
    # If it rained/were to/should rain, would stay
    (SJ, 4): (["情态动词"], []),  # couldn't have gone but for...
    (SJ, 5): (["情态动词"], []),  # without which would have lost
    (SJ, 6): (["倒装", "情态动词"], []),  # Had you listened, would be
    (SJ, 7): (["状语从句", "条件状语从句", "情态动词"], []),
    (SJ, 8): (["一般过去时"], []),  # would rather 后从句 stayed
    # ---- 任务1c: 写作专项 6 题 ----
    (AP, 1): (["应用文", "道歉表达", "原因说明"], []),
    (AP, 2): (["心理描写", "细节描写"], []),
    (CP, 1): (["应用文", "倒装", "问题描述"], []),  # Were I in it 范文倒装
    (CP, 2): (["情感转变", "细节描写"], []),
    (NT, 1): (["应用文", "活动介绍", "祈使句"], []),  # Don't hesitate 范文
    (NT, 2): (["心理描写", "动作描写"], []),
    # ---- 任务2: 低标签卷 g2-final03 47 题 (4.0 tags/题) ----
    (G2, 21): (["信息定位", "职业身份"], []),
    (G2, 22): (["信息定位", "成就贡献"], []),
    (G2, 23): (["推理判断", "共同点归纳"], []),
    (G2, 24): (["信息定位", "创作理念"], []),
    (G2, 25): (["信息定位", "作品内涵"], []),
    (G2, 26): (["信息定位", "地点信息"], []),
    (G2, 27): (["主旨大意", "标题归纳"], []),  # best suits the topic
    (G2, 28): (["推理判断", "功能推断"], []),  # might suggest
    (G2, 29): (["信息定位", "原因理解"], []),
    (G2, 30): (["推理判断", "特征归纳"], []),  # describe the system
    (G2, 31): (["写作目的", "主旨大意"], []),
    (G2, 32): (["语境推断", "同义替换"], []),  # craving=desiring
    (G2, 33): (["信息定位", "目的理解"], []),
    (G2, 34): (["推理判断", "结论推断"], []),
    (G2, 35): (["推理判断", "段落推断"], []),  # last paragraph imply
    (G2, 36): (["转折衔接", "逻辑衔接"], []),  # However 承上启下
    (G2, 37): (["顺序衔接", "逻辑衔接"], []),  # Then look for tools
    (G2, 38): (["段首主题句", "语篇结构"], []),  # Ask for guidance
    (G2, 39): (["词汇复现", "逻辑衔接"], []),  # path less traveled/Experiment
    (G2, 40): (["词汇复现", "逻辑衔接"], []),  # mistakes/failure 呼应
    (G2, 41): (["名词辨析", "语境推断"], []),  # misfortune
    (G2, 42): (["动词辨析", "语境推断"], []),  # noticed
    (G2, 43): (["动词辨析", "语境推断"], []),  # cover
    (G2, 44): (["名词辨析", "固定搭配"], []),  # put weight on
    (G2, 45): (["动词辨析", "情态动词"], []),  # couldn't stop
    (G2, 46): (["形容词辨析", "语境推断"], []),  # available
    (G2, 47): (["动词短语", "短语辨析"], []),  # take on the case
    (G2, 48): (["名词辨析", "语境推断"], []),  # attempts
    (G2, 49): (["名词辨析", "语境推断"], []),  # solution
    (G2, 50): (["动词辨析", "语境推断"], []),  # volunteered
    (G2, 51): (["副词辨析", "逻辑衔接"], []),  # Naturally
    (G2, 52): (["名词辨析", "语境推断"], []),  # model
    (G2, 53): (["名词辨析", "固定搭配"], []),  # freedom of movement
    (G2, 54): (["形容词辨析", "语境推断"], []),  # ordinary
    (G2, 55): (["动词辨析", "被动语态"], []),  # boot was attached
    (G2, 56): (["非谓语动词", "介词后动名词"], []),  # by volunteering
    (G2, 57): (["非谓语动词", "过去分词"], []),  # located 后置定语
    (G2, 58): (["定语从句", "非限制性定语从句", "关系代词"], []),
    # some of whom are over 90
    (G2, 59): (["时态语态", "it is the first time句型"], []),  # had taken
    (G2, 60): (["介词", "介词运用"], []),  # share topics with
    (G2, 61): (["名词运用", "可数名词复数"], []),  # activities
    (G2, 62): (["副词运用", "词性转换"], []),  # regularly
    (G2, 63): (["宾语从句", "名词性从句", "词性转换"], []),
    # was concerned that... 形容词后 that 宾语从句
    (G2, 64): (["非谓语动词", "固定搭配"], []),  # turn out to be
    (G2, 65): (["固定搭配", "不定冠词"], []),  # make a big difference
    (G2, 66): (["应用文", "回信", "书面表达", "环境保护"], []),
    # 回信分享黄山生态研学
    (G2, 67): (["记叙文", "情节续写", "心理描写"], []),
    # ---- 任务4: 薄弱漏打/归一 ----
    ("mock-papers/2023-hd2-english.json", 1): (["强调句"], []),
    # It was only after he passed away that I realized...
    ("mock-papers/2024-ligongfu-english-g2.json", 3):
        (["虚拟语气", "wish虚拟"], []),  # I really wish she could be...
    ("papers-structured/2022-jia-english.json", 52):
        (["虚拟语气", "倒装"], []),
    # 范文 Not only does ocean offer...; it is high time that we devoted...
    ("mock-papers/mock-xhs3-english-hunan-g3.json", 57):
        (["定语从句", "非限制性定语从句", "关系代词"],
         ["语法填空·定语从句", "关系代词which"]),
    ("mock-papers/mock-xhs4-eng-yali27-4.json", 63):
        (["定语从句", "关系副词"], []),  # where 指水域
}

# 子类变体 -> 通用父标签 (子串命中即补, 父标签已在则跳过)
PARENT_RULES = [
    ("应用文写作", "应用文"),
    ("倒装", "倒装"),
    ("定语从句", "定语从句"),
    ("情态动词", "情态动词"),
    ("虚拟条件句", "虚拟语气"),
    ("时间状语从句", "状语从句"), ("条件状语从句", "状语从句"),
    ("让步状语从句", "状语从句"), ("结果状语从句", "状语从句"),
    ("原因状语从句", "状语从句"), ("地点状语从句", "状语从句"),
    ("对比状语从句", "状语从句"), ("状语从句省略", "状语从句"),
    ("宾语从句", "宾语从句"), ("宾语从句", "名词性从句"),
    ("主语从句", "名词性从句"), ("表语从句", "名词性从句"),
    ("同位语从句", "名词性从句"),
]


def load(rel):
    path = os.path.join(ROOT, MIRRORS[0], rel)
    raw = open(path, encoding="utf-8").read()
    lines = raw.split("\n")
    if len(lines) <= 2:
        return json.loads(raw), (raw.endswith("\n"), None)
    indent = len(lines[1]) - len(lines[1].lstrip())
    return json.loads(raw), (raw.endswith("\n"), indent or 1)


def save(rel, data, fmt, dry):
    trailing_nl, indent = fmt
    text = json.dumps(data, ensure_ascii=False, indent=indent)
    if trailing_nl:
        text += "\n"
    if dry:
        return
    for mirror in MIRRORS:
        with open(os.path.join(ROOT, mirror, rel), "w",
                  encoding="utf-8") as fh:
            fh.write(text)


def all_english_files():
    out = []
    for sub in ("papers-structured", "mock-papers"):
        for path in sorted(glob.glob(os.path.join(ROOT, MIRRORS[0],
                                                  sub, "*.json"))):
            if os.path.basename(path) == "index.json":
                continue
            out.append(f"{sub}/{os.path.basename(path)}")
    return out


def recall():
    counts = {k: 0 for k in KEYWORDS}
    total = tag_sum = 0
    for rel in all_english_files():
        try:
            data, _ = load(rel)
        except Exception:
            continue
        for q in data.get("questions", []) if isinstance(data, dict) else []:
            if q.get("subject") != "英语":
                continue
            total += 1
            tag_sum += len(q.get("tags", []))
            for k in KEYWORDS:
                if k in q.get("tags", []):
                    counts[k] += 1
    return total, tag_sum, counts


def main():
    dry = "--dry-run" in sys.argv
    total, tag_sum, before = recall()
    print(f"英语全库 {total} 题 tags均值 {tag_sum/total:.3f}, "
          f"细化前整词命中 {before}")
    by_file = {}
    for (rel, no), op in OPS.items():
        by_file.setdefault(rel, {})[no] = op
    # 父标签补齐涉及的文件并入处理集
    files = set(by_file)
    for rel in all_english_files():
        try:
            data, _ = load(rel)
        except Exception:
            continue
        for q in data.get("questions", []):
            if q.get("subject") != "英语":
                continue
            tags = q.get("tags", [])
            if any(parent not in tags and any(child in t for t in tags)
                   for child, parent in PARENT_RULES):
                files.add(rel)
                break
    stats = {}
    refined_ids = set()
    for rel in sorted(files):
        data, fmt = load(rel)
        orig = copy.deepcopy(data)
        table = by_file.get(rel, {})
        hit = 0
        for q in data["questions"]:
            if q.get("subject") != "英语":
                continue
            old_tags = list(q["tags"])
            tags = list(old_tags)
            if q["no"] in table:
                add, remove = table[q["no"]]
                tags = [t for t in tags if t not in remove]
                for t in add:
                    if t not in tags:
                        tags.append(t)
                hit += 1
            for child, parent in PARENT_RULES:
                if parent not in tags and any(child in t for t in tags):
                    tags.append(parent)
            assert len(tags) == len(set(tags)), (q["id"], tags)
            assert q.get("checkpointTags", []) == \
                [o for o in orig["questions"]
                 if o["id"] == q["id"]][0].get("checkpointTags", []), q["id"]
            if tags != old_tags:
                refined_ids.add(q["id"])
            q["tags"] = tags
        assert hit == len(table), (rel, hit, len(table))
        for a, b in zip(orig["questions"], data["questions"]):
            aa = {k: v for k, v in a.items() if k != "tags"}
            bb = {k: v for k, v in b.items() if k != "tags"}
            assert aa == bb, (rel, a["id"])
        assert {k: v for k, v in orig.items() if k != "questions"} == \
            {k: v for k, v in data.items() if k != "questions"}, rel
        eng_old = [q for q in orig["questions"] if q.get("subject") == "英语"]
        eng_new = [q for q in data["questions"] if q.get("subject") == "英语"]
        if eng_old:
            stats[rel] = (len(eng_old),
                          sum(len(q["tags"]) for q in eng_old),
                          sum(len(q["tags"]) for q in eng_new))
        save(rel, data, fmt, dry)
    for label, group in [("v963新增5卷", NEW_FILES), ("低标签卷g2", [G2])]:
        n = sum(stats[r][0] for r in group)
        old = sum(stats[r][1] for r in group)
        new = sum(stats[r][2] for r in group)
        print(f"{label}: {n}题 tags均值 {old/n:.2f} -> {new/n:.2f}")
    print(f"本轮实际改动英语题 {len(refined_ids)} 题 "
          f"(手工OPS {len(OPS)} 题 + 父标签补齐, 去重后)")
    if not dry:
        total2, tag_sum2, after = recall()
        print(f"英语全库 {total2} 题 tags均值 {tag_sum2/total2:.3f}, "
              f"细化后整词命中 {after}")
        for k in KEYWORDS:
            print(f"  {k}: {before[k]} -> {after[k]} (+{after[k]-before[k]})")
    else:
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
