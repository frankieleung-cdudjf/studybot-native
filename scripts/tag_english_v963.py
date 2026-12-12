#!/usr/bin/env python3
"""StudyBot v9.63 Lane D: 英语细标签细化 + 薄弱考点补打。

基线 origin/main=0c4593f (v9.62)。
1. v9.62 新增英语 = 上海青浦/徐汇/浦东一模 3 卷 76 题
   (commit 3acc2ac, 入库时 tags 均值 6.55)。逐题核查后细化
   30 题: 12 道汉译英 5->7 标签并归一带词形后缀的非标标签
   (动词arise/encourage sb to do/adjust to/be flooded with/
   convenient用法/How感叹句 等拆为标准结构词), 3 道概要写作
   6->7, 6 标签语法填空补细化标签, 非标标签归一
   (替代stories->代词替代, be eager to do->固定搭配,
   while省略结构->状语从句省略)。
2. 薄弱考点补打核查: 全库英语真题+模拟 3319 题
   (papers-structured 937 + mock-papers 2382, subject=英语),
   按题干空位所在句/选项/答案/解析证据核查虚拟语气/倒装/
   强调句/情态动词/状语从句/名词性从句漏打。口径: 结构须为
   考查点、答案依赖、解析明示, 或 (虚拟/倒装/强调这类稀有
   结构) 空位所在句确凿呈现该结构; 纯篇章出现、情态/状语/
   名词性结构仅作语境出现的不打 (宁缺毋滥)。每条补打证据
   见 OPS 注释。
误打修正 3 处: 荥阳65 message that 为同位语从句误打宾语
从句; 青浦54 after attending 为介词短语作状语误打时间状语
(从句); 徐汇4 while 对比为状语从句误打并列句。
只改 tags 字段, checkpointTags 保持空, 非 tags 字段 0 差异;
三镜像同步 (shared-data / ios Resources / android assets)。
用法: python3 scripts/tag_english_v963.py [--dry-run]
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
WEAK = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句", "名词性从句"]
QP = "mock-papers/2026-shanghai-qingpu-english.json"
XH = "mock-papers/2026-shanghai-xuhui-english.json"
PD = "mock-papers/2027-shanghai-pudong-english.json"
NEW_FILES = [QP, XH, PD]

# (file, no): (add, remove) —— 证据见行尾注释
OPS = {
    # ---- 任务1: 上海三卷细化 ----
    (QP, 1): (["宾语从句", "名词性从句"], []),  # 解析: assume后宾语从句内将来被动
    (QP, 3): (["非限制性定语从句"], []),  # , where that bottle will be washed
    (QP, 5): (["语境推断"], []),  # may/might 可能性推测
    (QP, 9): (["代词替代"], ["替代stories"]),  # 非标归一
    (QP, 10): (["主谓一致"], []),  # ship and goods were denied
    (QP, 18): (["强调句"], []),  # It is precisely such...their ___ style that...
    (QP, 51): (["语篇结构"], []),  # 概要写作
    (QP, 52): (["状语从句", "一般现在时", "祈使句"], ["动词arise"]),
    (QP, 53): (["介词", "现在完成时"], ["介词by表幅度"]),
    (QP, 54): (["名词性从句", "after介词短语作状语", "非谓语动词"],
               ["after引导时间状语"]),  # 误打修正: after+doing 非从句
    (QP, 55): (["情态动词", "非谓语动词"], []),  # 必须铭记 should; learning作主语
    (XH, 2): (["不定式作目的状语"], []),  # designed to differentiate
    (XH, 4): (["对比连词", "状语从句", "对比状语从句"],
              ["转折连词", "并列句"]),  # 误打修正: while对比从句
    (XH, 5): (["语境推断"], []),  # could 过去能力
    (XH, 6): (["语境推断"], []),  # learned 一般过去时
    (XH, 51): (["语篇结构"], []),
    (XH, 52): (["非谓语动词", "不定式作宾语补足语", "动词搭配"],
               ["encourage sb to do"]),
    (XH, 53): (["介词", "介词短语作状语", "时态语态"], ["with介词短语"]),
    (XH, 54): (["介词短语作状语", "非谓语动词", "动词搭配"], ["adjust to"]),
    (XH, 55): (["非谓语动词", "介词短语作状语", "插入语"], ["including插入语"]),
    (PD, 3): (["状语从句"], []),  # 时间状语从句子类补通用标签
    (PD, 4): (["固定搭配"], ["be eager to do"]),
    (PD, 6): (["限制性定语从句"], []),  # events where cubers compete
    (PD, 7): (["状语从句省略", "状语从句"], ["while省略结构"]),
    (PD, 10): (["被动语态"], []),  # had been sold
    (PD, 51): (["语篇结构"], []),
    (PD, 52): (["定语从句", "祈使句", "形容词作表语"], ["convenient用法"]),
    (PD, 53): (["感叹句", "主语从句", "名词性从句"], ["How感叹句"]),
    # How wonderful it is that... that引导主语从句
    (PD, 54): (["非谓语动词", "被动语态", "情态动词"], ["be flooded with"]),
    # tourists could be seen 情态+被动
    (PD, 55): (["非谓语动词", "现在完成时"], []),
    # ---- 任务2: 薄弱考点补打 (存量) ----
    # 虚拟语气: 空位所在句确凿呈现虚拟结构
    ("mock-papers/2025-mudanjiang2-english-g1down.json", 69):
        (["虚拟语气"], []),  # We would be delighted if you could join us
    ("mock-papers/mock-xhs4-eng-g1-final02.json", 69):
        (["虚拟语气"], []),  # I would appreciate it if you could reply
    ("mock-papers/mock-xhs4-eng-g1-final02.json", 75):
        (["虚拟语气"], []),  # as if I had heard it in a dream
    ("mock-papers/mock-xhs4-eng-g1-final02.json", 43):
        (["虚拟语气"], []),  # as if nothing mattered
    ("mock-papers/2022-fengtai-english-g2up.json", 8):
        (["虚拟语气", "强调句"], []),
    # it was at that time I realized it was about time I started
    ("mock-papers/mock-xhs4-eng-g1-final02.json", 73):
        (["虚拟语气", "主语从句", "名词性从句"], []),
    # It is strongly recommended that we practice... 解析明示主语从句,
    # recommend that+(should)do 为虚拟语气典型结构
    # 倒装
    ("mock-papers/2026-liaoxi-english-g3.json", 65):
        (["倒装"], []),  # Much as/though 让步倒装, 原有倒装结构补通用
    ("mock-papers/2025-mudanjiang2-english-g1down.json", 71):
        (["倒装"], []),  # Not only can this event open...
    ("mock-papers/2025-zhangzhou1-english-g2down.json", 54):
        (["倒装"], []),  # Never before had I thought...
    ("papers-structured/2024-newgaokao2-english.json", 37):
        (["倒装"], []),  # 解析明示 there be 倒装句, are判复数 themes
    # 强调句
    ("mock-papers/2022-chaoyang-english-g2down.json", 10):
        (["强调句"], []),  # It is my passion that pushes me on
    ("mock-papers/2025-mudanjiang2-english-g1down.json", 66):
        (["强调句"], []),  # It was your devotion that made...
    # 情态动词
    ("mock-papers/mock-xhs4-eng-g1-final02.json", 71):
        (["情态动词"], []),  # 解析: 位于情态动词must后用原形
    # 状语从句
    ("mock-papers/2026-liaoxi-english-g3.json", 58):
        (["状语从句"], []),  # 状语从句省略子类补通用 (when introduced)
    ("mock-papers/mock-xhs3-english-hunan-g3.json", 62):
        (["状语从句", "时间状语从句"], []),  # 解析: Since引导时间状语从句时态
    ("mock-papers/2021-xicheng-english-g2up.json", 56):
        (["状语从句", "时间状语从句"], []),  # since she was four, 完成时依赖
    ("mock-papers/2024-niulanshan-english-g2.json", 16):
        (["状语从句", "时间状语从句"], []),  # Before Mr Jenkins taught me...
    ("papers-structured/2021-yi-english.json", 51):
        (["状语从句"], []),  # 短文改错 whatever->whenever (whenever necessary)
    ("papers-structured/2022-jia-english.json", 51):
        (["状语从句", "结果状语从句"], []),  # 短文改错 too->so, so...that
    # 误打修正: message that 为同位语从句
    ("mock-papers/2026-xingyang-english-g2up.json", 65):
        (["同位语从句"], ["宾语从句-that", "宾语从句"]),
}


def load(rel):
    path = os.path.join(ROOT, MIRRORS[0], rel)
    raw = open(path, encoding="utf-8").read()
    lines = raw.split("\n")
    if len(lines) <= 2:  # 单行 JSON, 保持单行格式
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


def recall():
    """整词命中: tags 中存在与关键词完全相同的标签的英语题数。"""
    counts = {k: 0 for k in WEAK}
    total = 0
    for sub in ("papers-structured", "mock-papers"):
        for path in glob.glob(os.path.join(ROOT, MIRRORS[0], sub, "*.json")):
            try:
                data = json.load(open(path, encoding="utf-8"))
            except Exception:
                continue
            for q in data.get("questions", []) if isinstance(data, dict) else []:
                if q.get("subject") != "英语":
                    continue
                total += 1
                for k in WEAK:
                    if k in q.get("tags", []):
                        counts[k] += 1
    return total, counts


def main():
    dry = "--dry-run" in sys.argv
    total, before = recall()
    print(f"英语全库 {total} 题, 补打前整词命中 {before}")
    by_file = {}
    for (rel, no), op in OPS.items():
        by_file.setdefault(rel, {})[no] = op
    new_old = new_new = new_n = refined = 0
    for rel, table in sorted(by_file.items()):
        data, fmt = load(rel)
        orig = copy.deepcopy(data)
        hit = 0
        for q in data["questions"]:
            if q["no"] not in table:
                continue
            assert q.get("checkpointTags", []) == [], q["id"]
            add, remove = table[q["no"]]
            tags = [t for t in q["tags"] if t not in remove]
            for t in add:
                if t not in tags:
                    tags.append(t)
            assert len(tags) == len(set(tags)), (q["id"], tags)
            if tags != q["tags"] or all(t in q["tags"] for t in add):
                hit += 1  # 幂等: 已应用过亦计命中
            q["tags"] = tags
        assert hit == len(table), (rel, hit, len(table))
        # 非 tags 字段 0 差异校验
        for a, b in zip(orig["questions"], data["questions"]):
            aa = {k: v for k, v in a.items() if k != "tags"}
            bb = {k: v for k, v in b.items() if k != "tags"}
            assert aa == bb, (rel, a["id"])
        assert {k: v for k, v in orig.items() if k != "questions"} == \
               {k: v for k, v in data.items() if k != "questions"}, rel
        if rel in NEW_FILES:
            old = sum(len(q["tags"]) for q in orig["questions"])
            new = sum(len(q["tags"]) for q in data["questions"])
            n = len(data["questions"])
            assert all(len(q["tags"]) >= 6 for q in data["questions"]), rel
            print(f"{rel}: {n}题细化{hit}题 tags均值 {old/n:.2f} -> {new/n:.2f}")
            new_old += old
            new_new += new
            new_n += n
            refined += hit
        else:
            print(f"{rel}: 补打/修正 {hit} 题")
        save(rel, data, fmt, dry)
    print(f"上海三卷合计 {new_n}题细化{refined}题 tags均值 "
          f"{new_old/new_n:.2f} -> {new_new/new_n:.2f}")
    if not dry:
        total2, after = recall()
        print(f"英语全库 {total2} 题, 补打后整词命中 {after}")
        for k in WEAK:
            print(f"  {k}: {before[k]} -> {after[k]} (+{after[k]-before[k]})")
    else:
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
