#!/usr/bin/env python3
"""StudyBot v9.65 Lane D: 英语细标签细化。

基线 origin/main=d876b91 (v9.64)。
1. v9.64 新增英语 5 卷 29 题逐题细化: 强调句专项 10 题、情态动词
   专项 14 题、日记/招聘启事/海报写作专项 5 题。补被强调成分、
   联合从句 (定语/名词性/状语)、情态 have done/推测/义务细标签与
   应用文父标签。强调6 解析"that 后不倒装"不打倒装 (防误打);
   情态6 otherwise 虚拟补虚拟语气。
2. 低标签两卷细化: mock-xhs4-eng-yali27-4 47 题 (4.06 tags/题) 与
   mock-xhs4-eng-g1-final02 57 题 (4.16 tags/题, 全库最低两卷),
   按问法/选项/解析逐题补阅读问法子类、七选五衔接、完形词性辨析、
   语法结构、写作子类细标签。斜杠复合标签误打修正 22 处:
   雅礼"推理判断/主旨大意"7 处、g1"细节理解/推理判断"15 处,
   按原解析实际题型改为精确标签 (细节/推理/主旨/词句猜测)。
3. 稀缺考点漏打补打 3 处 (题干确凿): 深圳实验79 情态+have done
   虚拟推测补虚拟语气; 2022乙卷52 用图表调查结果写短文补调查
   报告/数据分析; 西城44 问卷调查邮件补问卷调查 (非调查报告,
   不误打)。便条/影评全库题干与解析 0 证据, 真稀缺不编造;
   海报阅读竞赛题 (g1 21-23) 不打海报写作标签。
4. 父标签补齐: 应用文写作->应用文、时间/原因/条件/方式状语从句
   ->状语从句、宾语从句->名词性从句 (子类确凿时才补)。
只改 tags 字段, checkpointTags 保持原样 (英语题为空), 非 tags
字段 0 差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
用法: python3 scripts/tag_english_v965.py [--dry-run]
"""
import copy
import glob
import hashlib
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data",
           "ios/StudyBot/Resources",
           "android/app/src/main/assets"]
KEYWORDS = ["便条", "调查报告", "影评", "书评", "读后续写", "概要写作",
            "虚拟语气", "倒装", "强调句", "情态动词", "日记", "海报",
            "启事", "通知", "应用文", "状语从句", "名词性从句", "定语从句"]
EM = "mock-papers/2026-emphasis-english.json"
MO = "mock-papers/2026-modal-english.json"
DI = "mock-papers/2026-writing-diary-english.json"
WN = "mock-papers/2026-writing-notice-wanted-english.json"
PO = "mock-papers/2026-writing-poster-english.json"
YA = "mock-papers/mock-xhs4-eng-yali27-4.json"
G1 = "mock-papers/mock-xhs4-eng-g1-final02.json"
NEW_FILES = [EM, MO, DI, WN, PO]
LOW_FILES = [YA, G1]

# (file, no): (add, remove) —— 证据见行尾注释
OPS = {
    # ---- 任务1a: 强调句专项 10 题 ----
    (EM, 1): (["一般过去时", "对话语境"], []),  # It was only two who...
    (EM, 2): (["被强调方式状语", "疑问词how"], []),  # How was it that
    (EM, 3): (["名词性从句", "what引导名词性从句", "被强调主语"], []),
    # understand what it is that prevents...
    (EM, 4): (["疑问词作被强调部分", "一般过去时"], []),
    (EM, 5): (["动名词作主语", "原因理解"], []),  # Jack's being careless
    (EM, 6): (["被强调时间状语", "否定词强调"], []),
    # It was not until...that; that 后不倒装, 不打倒装
    (EM, 7): (["被强调地点状语", "限制性定语从句", "关系代词作主语"], []),
    # in the small house which was destroyed...that
    (EM, 8): (["并列结构", "对比结构"], []),  # not just...but what...
    (EM, 9): (["状语从句", "被强调时间状语"], []),
    # Was it when...that (时间状语从句已有)
    (EM, 10): (["限制性定语从句", "被强调地点状语", "关系代词作主语"], []),
    # at the school which was named...that
    # ---- 任务1b: 情态动词专项 14 题 ----
    (MO, 1): (["have done结构", "不确定推测"], []),
    # could/might have left yesterday
    (MO, 2): (["过去行为评价", "have done结构", "语境推断"], []),
    # needn't have worried
    (MO, 3): (["过去行为评价", "have done结构", "遗憾语气"], []),
    # should have made preparations
    (MO, 4): (["have done结构", "疑问句式"], []),  # Who could have taken
    (MO, 5): (["have done结构", "逻辑推断"], []),  # must have done
    (MO, 6): (["虚拟语气", "have done结构"], []),
    # must have got lost; otherwise, would have been
    (MO, 7): (["have done结构", "比较级结构"], []),
    # couldn't have enjoyed myself more
    (MO, 8): (["不确定语气", "对话语境"], []),  # I might go
    (MO, 9): (["义务要求", "规则说明"], []),  # shall wear uniform 规定
    (MO, 10): (["状语从句", "原因状语从句"], []),
    # needn't...because the train comes by
    (MO, 11): (["规则说明", "状语从句", "时间状语从句"], []),
    # must bring ID when you open an account
    (MO, 12): (["一般疑问句式", "对话语境"], []),  # Must you interrupt?
    (MO, 13): (["状语从句", "条件状语从句"], []),  # if I can find money
    (MO, 14): (["状语从句", "方式状语从句"], []),
    # just as I might do in China
    # ---- 任务1c: 写作专项 5 题 ----
    (DI, 1): (["应用文", "情感描写", "学习建议"], []),
    # 日记: 不知所措/介绍城市/英语建议
    (DI, 2): (["记叙文续写", "情节续写", "心理描写"], []),
    # Joyce 展示项目续写
    (WN, 1): (["应用文", "岗位职责", "校园生活"], []),
    # 招聘启事: 工作内容/应聘要求/联系方式
    (PO, 1): (["应用文", "活动宣传", "问题与建议"], []),
    # 海报: 交通拥堵原因与建议/投稿/截稿
    (PO, 2): (["应用文", "活动宣传", "环境保护"], []),
    # 海报: 环保创意大赛时间地点/规则/呼吁
    # ---- 任务2a: 低标签卷雅礼 47 题 (4.06) ----
    (YA, 21): (["主题理解", "信息定位"], []),
    (YA, 22): (["奖励信息", "信息定位"], []),
    (YA, 23): (["细节判断", "规则理解"], []),
    (YA, 24): (["原因推断", "人物事迹"], []),
    (YA, 25): (["语境推断", "同义替换"], []),  # decommissioned
    (YA, 26): (["推理判断", "段落大意"], ["推理判断/主旨大意"]),
    (YA, 27): (["推理判断", "人物性格"], ["推理判断/主旨大意"]),
    (YA, 28): (["信息定位", "同义替换"], []),  # imperfections
    (YA, 29): (["推理判断", "原因理解"], ["推理判断/主旨大意"]),
    (YA, 30): (["推理判断", "例证作用", "段落功能"], ["推理判断/主旨大意"]),
    (YA, 31): (["主旨大意", "标题归纳"], ["推理判断/主旨大意"]),
    (YA, 32): (["信息定位", "原理理解"], []),
    (YA, 33): (["推理判断", "说明方法", "对比说明"], ["推理判断/主旨大意"]),
    (YA, 34): (["信息定位", "实验结果"], []),
    (YA, 35): (["主旨大意", "全文概括"], ["推理判断/主旨大意"]),
    (YA, 36): (["转折衔接", "逻辑衔接"], []),  # But refusing...
    (YA, 37): (["因果衔接", "逻辑衔接"], []),  # may therefore feel
    (YA, 38): (["因果衔接", "逻辑衔接"], []),  # We should therefore...
    (YA, 39): (["疑问句衔接", "语篇结构"], []),  # How, then, can we...
    (YA, 40): (["逻辑衔接", "观点总结"], []),  # This may mean...
    (YA, 41): (["名词辨析", "固定搭配"], []),  # New Year's resolution
    (YA, 42): (["动词辨析", "语境推断"], []),  # delayed
    (YA, 43): (["名词辨析", "一词多义"], []),  # missed my window
    (YA, 44): (["副词辨析", "语境推断"], []),  # strangely embarrassing
    (YA, 45): (["动词辨析", "语境推断"], []),  # judging
    (YA, 46): (["动词辨析", "固定搭配"], []),  # convinced herself
    (YA, 47): (["动词辨析", "固定搭配"], []),  # comparing...with
    (YA, 48): (["形容词辨析", "语境推断"], []),  # behind 落后
    (YA, 49): (["动词辨析", "语境推断"], []),  # expanded
    (YA, 50): (["形容词辨析", "语境推断"], []),  # quiet insecurities
    (YA, 51): (["形容词辨析", "语境推断"], []),  # practical reasons
    (YA, 52): (["名词辨析", "固定搭配"], []),  # financial burden
    (YA, 53): (["形容词辨析", "固定搭配"], []),  # careful planning
    (YA, 54): (["名词辨析", "语境推断"], []),  # pressure
    (YA, 55): (["名词辨析", "语境推断"], []),  # directions
    (YA, 56): (["副词运用", "时间副词"], []),  # Lately (late)
    (YA, 57): (["冠词运用", "语境推断"], []),  # a seemingly unlikely catch
    (YA, 58): (["名词运用", "可数名词复数"], []),  # ponds
    (YA, 59): (["非谓语动词", "过去分词", "被动关系"], []),  # linked
    (YA, 60): (["时态语态", "一般现在时"], []),  # are fed
    (YA, 61): (["介词运用", "固定搭配"], []),  # shelter...from
    (YA, 62): (["非谓语动词", "现在分词作状语"], []),  # referring to
    (YA, 63): (["限制性定语从句", "先行词指地点"], []),
    # waters...where temperature does not exceed
    (YA, 64): (["形容词比较级", "比较结构"], []),  # better returns
    (YA, 65): (["非谓语动词", "不定式作宾语补足语"], []),
    # attracted farmers to employ
    (YA, 66): (["书面表达", "观点表达"], []),  # 演讲稿名言阐释
    (YA, 67): (["记叙文续写", "情节续写", "心理描写", "主题升华"], []),
    # ---- 任务2b: 低标签卷 g1-final02 57 题 (4.16) ----
    (G1, 21): (["细节理解", "目的理解", "信息定位"], ["细节理解/推理判断"]),
    (G1, 22): (["细节理解", "奖励信息", "信息定位"], ["细节理解/推理判断"]),
    (G1, 23): (["细节理解", "规则理解", "信息定位"], ["细节理解/推理判断"]),
    (G1, 24): (["细节理解", "原因理解", "人物事迹"], ["细节理解/推理判断"]),
    (G1, 25): (["细节理解", "研究方法", "信息定位"], ["细节理解/推理判断"]),
    (G1, 26): (["推理判断", "目的理解"], ["细节理解/推理判断"]),
    (G1, 27): (["主旨大意", "标题归纳"], ["细节理解/推理判断"]),
    (G1, 28): (["细节理解", "研究对象", "信息定位"], ["细节理解/推理判断"]),
    (G1, 29): (["词句猜测", "指代理解"], ["细节理解/推理判断"]),
    # this refer to
    (G1, 30): (["细节理解", "情感态度"], ["细节理解/推理判断"]),
    (G1, 31): (["细节理解", "专家建议", "信息定位"], ["细节理解/推理判断"]),
    (G1, 32): (["细节理解", "原因理解", "信息定位"], ["细节理解/推理判断"]),
    (G1, 33): (["推理判断", "观点理解"], ["细节理解/推理判断"]),
    (G1, 34): (["细节理解", "信息定位"], ["细节理解/推理判断"]),
    (G1, 35): (["主旨大意", "标题归纳"], ["细节理解/推理判断"]),
    (G1, 36): (["过渡句", "逻辑衔接"], []),  # So, how do you learn...?
    (G1, 37): (["词汇复现", "逻辑衔接"], []),  # sound out each word
    (G1, 38): (["指代衔接", "逻辑衔接"], []),  # This way...
    (G1, 39): (["段首主题句", "语篇结构"], []),  # Time your reading speed
    (G1, 40): (["数据递进", "逻辑衔接", "数字信息"], []),
    # 200-250 -> 300 -> 450 wpm
    (G1, 41): (["动词辨析", "语境推断"], []),  # froze
    (G1, 42): (["名词辨析", "情感描写"], []),  # tears
    (G1, 43): (["动词辨析", "语境推断", "状语从句", "方式状语从句"], []),
    # as if nothing mattered (虚拟语气已有)
    (G1, 44): (["动词短语", "固定搭配"], []),  # made the team
    (G1, 45): (["动词短语辨析", "短语辨析"], []),  # making sense
    (G1, 46): (["名词辨析", "一词多义"], []),  # spot 名额
    (G1, 47): (["动词辨析", "语境推断"], []),  # earn
    (G1, 48): (["副词辨析", "逻辑衔接"], []),  # Conveniently
    (G1, 49): (["动词辨析", "语境推断"], []),  # trained
    (G1, 50): (["连词辨析", "状语从句", "时间状语从句"], []),  # until
    (G1, 51): (["动词短语", "固定搭配"], []),  # powered through
    (G1, 52): (["动词辨析", "语境推断"], []),  # beats
    (G1, 53): (["名词辨析", "语境推断"], []),  # confidence
    (G1, 54): (["形容词辨析", "语境推断"], []),  # mental toughness
    (G1, 55): (["名词辨析", "一词多义"], []),  # breakthrough
    (G1, 56): (["名词运用", "同位语"], []),  # driver Yuan Youming
    (G1, 57): (["非谓语动词", "介词后动名词"], []),
    # get used to finding
    (G1, 58): (["名词运用", "可数名词复数", "主谓一致"], []),
    # interactions lead
    (G1, 59): (["动词运用", "并列谓语"], []),  # be...and discourage
    (G1, 60): (["介词运用", "固定搭配"], []),  # result in
    (G1, 61): (["关系代词", "指代上文"], []),  # which 指代整句
    (G1, 62): (["副词运用", "词性转换"], []),  # potentially (potential)
    (G1, 63): (["动名词作宾语", "词性转换"], []),
    # make stopping dangerous (danger)
    (G1, 64): (["时态语态", "主谓一致"], []),  # are focusing
    (G1, 65): (["冠词运用", "特指"], []),  # the fish
    (G1, 66): (["名词复数", "文化习俗"], []),  # red envelopes
    (G1, 67): (["介词运用", "让步关系", "同位语从句", "名词性从句"], []),
    # Despite the fact that she had little experience
    (G1, 68): (["非谓语动词", "现在分词作宾补", "with复合结构"], []),
    # With the final exam approaching
    (G1, 69): (["词性转换", "固定搭配"], []),
    # at your earliest convenience (虚拟语气已有)
    (G1, 70): (["词性转换", "名词作表语"], []),  # an adaptation
    (G1, 71): (["动词原形", "情态动词后动词原形"], []),
    # must observe/obey (情态动词已有)
    (G1, 72): (["形容词运用", "形容词作定语"], []),  # precious memories
    (G1, 73): (["被动语态", "it形式主语"], []),
    # It is strongly recommended that... (主语/名词性/虚拟已有)
    (G1, 74): (["名词运用", "固定搭配"], []),  # on every important occasion
    (G1, 75): (["形容词作表语", "系动词"], []),
    # sounded familiar, as if... (虚拟语气已有)
    (G1, 76): (["回信", "书面表达", "理解共情"], []),  # 建议信回信
    (G1, 77): (["记叙文续写", "情节续写", "主题升华"], []),
    # ---- 任务3: 稀缺漏打补打 ----
    ("mock-papers/2025-shenzhen-shiyan-english-g1up.json", 79):
        (["虚拟语气"], []),
    # could not have solved it without extra help
    ("papers-structured/2022-yi-english.json", 52):
        (["调查报告", "数据分析", "现象描述"], []),
    # 使用图表调查结果: 状况描述+评论+建议
    ("mock-papers/2023-xicheng-english2.json", 44):
        (["问卷调查"], []),  # 请 Jim 答问卷并转发, 非调查报告
}

PARENT_RULES = [
    ("应用文写作", "应用文"),
    ("时间状语从句", "状语从句"), ("条件状语从句", "状语从句"),
    ("原因状语从句", "状语从句"), ("方式状语从句", "状语从句"),
    ("宾语从句", "名词性从句"), ("同位语从句", "名词性从句"),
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
    removed = 0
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
                removed += sum(1 for t in remove if t in tags)
                tags = [t for t in tags if t not in remove]
                for t in add:
                    if t not in tags:
                        tags.append(t)
                hit += 1
            for child, parent in PARENT_RULES:
                if parent not in tags and any(child in t for t in tags):
                    tags.append(parent)
            assert len(tags) == len(set(tags)), (q["id"], tags)
            if tags != old_tags:
                refined_ids.add(q["id"])
            q["tags"] = tags
        assert hit == len(table), (rel, hit, len(table))
        for a, b in zip(orig["questions"], data["questions"]):
            aa = {k: v for k, v in a.items() if k != "tags"}
            bb = {k: v for k, v in b.items() if k != "tags"}
            assert aa == bb, (rel, a["id"])
            assert a.get("checkpointTags", []) == \
                b.get("checkpointTags", []), (rel, a["id"])
        assert {k: v for k, v in orig.items() if k != "questions"} == \
            {k: v for k, v in data.items() if k != "questions"}, rel
        eng_old = [q for q in orig["questions"] if q.get("subject") == "英语"]
        eng_new = [q for q in data["questions"] if q.get("subject") == "英语"]
        if eng_old:
            stats[rel] = (len(eng_old),
                          sum(len(q["tags"]) for q in eng_old),
                          sum(len(q["tags"]) for q in eng_new))
        save(rel, data, fmt, dry)
    for label, group in [("v964新增5卷", NEW_FILES), ("低标签两卷", LOW_FILES)]:
        n = sum(stats[r][0] for r in group)
        old = sum(stats[r][1] for r in group)
        new = sum(stats[r][2] for r in group)
        print(f"{label}: {n}题 tags均值 {old/n:.2f} -> {new/n:.2f}")
        for r in group:
            rn, ro, rnew = stats[r]
            print(f"  {r}: {rn}题 {ro/rn:.2f} -> {rnew/rn:.2f}")
    print(f"本轮实际改动英语题 {len(refined_ids)} 题 "
          f"(手工OPS {len(OPS)} 题 + 父标签补齐, 去重后), "
          f"误打/非标标签移除 {removed} 处")
    print("非 tags 字段差异验证: 全部处理文件逐题断言通过 (0 差异), "
          "checkpointTags 未改")
    if not dry:
        total2, tag_sum2, after = recall()
        print(f"英语全库 {total2} 题 tags均值 {tag_sum2/total2:.3f}, "
              f"细化后整词命中 {after}")
        for k in KEYWORDS:
            print(f"  {k}: {before[k]} -> {after[k]} (+{after[k]-before[k]})")
        bad = []
        for rel in sorted(files):
            digests = set()
            for mirror in MIRRORS:
                p = os.path.join(ROOT, mirror, rel)
                digests.add(hashlib.md5(open(p, "rb").read()).hexdigest())
            if len(digests) != 1:
                bad.append(rel)
        print(f"三镜像 md5 一致: {len(files)-len(bad)}/{len(files)} 文件"
              + (f", 不一致 {bad}" if bad else ""))
        assert not bad
    else:
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
