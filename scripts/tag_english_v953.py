#!/usr/bin/env python3
"""StudyBot v9.53 Lane B: 英语标签收尾 (基线内 tags 为空的 252 题全量打标)。

基线 origin/main=3e759c6。全库 tags 非空 6944/7196, 剩余 252 题全为英语,
集中在 5 份卷: 2021 全国乙 / 2022 全国乙 / 2023 全国甲 / 2024 全国甲
(各 52 题真题) + 2026 海淀模拟 (44 题)。本脚本只打这 252 题, 不动其余题。

英语无 2503 考点 catalog 模块 (review-catalog 无英语), 故 checkpointTags
保持空数组 (与现有英语 1610 题口径一致: checkpointTags 非空 0, 小红书
67 题已补空数组字段), 不编造二级考点。tags 口径与现有英语已打标签
(题型为主: 阅读理解/完形填空/语法填空/七选五/应用文写作 + 细节理解/
推理判断/主旨大意/词义猜测/定语从句/非谓语动词 等细标签) 一致并细化:
  阅读理解 = 题型 + 设问技能 (细节理解/推理判断/主旨大意/词义猜测/
             观点态度/写作目的/段落大意/体裁判断) + 体裁 + 话题
  七选五   = 七选五 + 语篇衔接 + 逻辑衔接/小标题选择 + 话题
  完形填空 = 完形填空 + 语境推断/固定搭配 + 词类辨析 (动词/名词/形容词/
             副词/短语辨析, 逐题按选项词类策展) + 体裁/话题
  语法填空 = 语法填空 + 语法点 (定语从句/非谓语动词/时态语态/词性转换/
             冠词/介词/代词/名词性从句/主谓一致/形容词最高级等, 逐空
             按答案与解析策展) + 细化子点 + 语篇话题
  短文改错 = 短文改错 + 语法纠错 + 本卷涉及的主要语法点 + 话题
  写作     = 应用文写作 + 书面表达 + 体裁 (演讲稿/图表作文/征文投稿) + 话题
  阅读表达 = 阅读表达 + 设问技能 + 体裁 + 话题
目标平均 >=3 tags/题。只改这 252 题的 tags/checkpointTags, 三镜像同步
(shared-data + iOS Resources + Android assets), 写文件保持原格式风格。
原始 tags 从 git origin/main 读取校验 (幂等: 重跑仍只打基线内空标签题)。
用法: python3 scripts/tag_english_v953.py [--dry-run]
"""
import collections
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = [("shared-data/papers-structured", "ios/StudyBot/Resources/papers-structured",
            "android/app/src/main/assets/papers-structured"),
           ("shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
            "android/app/src/main/assets/mock-papers")]
FILES = ["shared-data/papers-structured/2021-yi-english.json",
         "shared-data/papers-structured/2022-yi-english.json",
         "shared-data/papers-structured/2023-jia-english.json",
         "shared-data/papers-structured/2024-quanguojiajuan-english.json",
         "shared-data/mock-papers/2026-haidian-english.json"]

# 篇章体裁/话题: paperId -> [(题号起, 题号止, [体裁, 话题...]), ...]
PASSAGES = {
    "2021-yi-english": [
        (1, 3, ["应用文", "体育场馆"]), (4, 7, ["说明文", "手机与座机"]),
        (8, 11, ["说明文", "塑料污染与环保艺术"]),
        (12, 15, ["说明文", "办公噪音与创造力"]),
        (16, 20, ["说明文", "社交沟通"]), (21, 40, ["记叙文", "医护感恩"]),
        (41, 50, ["说明文", "生态旅游"])],
    "2022-yi-english": [
        (1, 3, ["应用文", "艺术讲座"]), (4, 7, ["书评", "女性拓荒"]),
        (8, 11, ["说明文", "无人机与铁路"]), (12, 15, ["说明文", "糖税与健康"]),
        (16, 20, ["说明文", "异地友谊"]), (21, 40, ["说明文", "儿童心理研究"]),
        (41, 50, ["说明文", "国际茶日", "传统文化"])],
    "2023-jia-english": [
        (1, 3, ["应用文", "餐厅美食"]), (4, 7, ["说明文", "女性DIY"]),
        (8, 11, ["书评", "哲学阅读"]), (12, 15, ["说明文", "灰熊保护", "野生动物"]),
        (16, 20, ["说明文", "耐心与感恩"]), (21, 40, ["记叙文", "邻里温情"]),
        (41, 50, ["说明文", "寓言与环境"])],
    "2024-quanguojiajuan-english": [
        (1, 3, ["应用文", "艺术节活动"]), (4, 7, ["说明文", "猫的行为"]),
        (8, 11, ["说明文", "医疗列车"]), (12, 15, ["议论文", "小说结局与写作"]),
        (16, 20, ["说明文", "健康饮食"]), (21, 40, ["记叙文", "祖母的童年"]),
        (41, 50, ["说明文", "国家公园", "自然保护"])],
    "mock-2026-haidian-english": [
        (1, 10, ["记叙文", "陌生人善意"]), (11, 20, ["说明文", "语篇填空"]),
        (21, 23, ["应用文", "留学项目"]), (24, 27, ["记叙文", "父爱与人生感悟"]),
        (28, 30, ["说明文", "声音与印象"]), (31, 34, ["议论文", "网络身份"]),
        (35, 39, ["说明文", "信息焦虑与心理健康"]),
        (40, 43, ["记叙文", "感恩与人生感悟"])],
}

# 完形逐题词类 (按题号顺序, 逐题核选项词类): 动/名/形/副/短语
CLOZE_POS = {
    "2021-yi-english": "名名短动动副动副形名动名动动动动名名动名",
    "2022-yi-english": "动形形动形动名名动名副动名动副名名短名形",
    "2023-jia-english": "动动名动名形形形短动形名名动形动形短动动",
    "2024-quanguojiajuan-english": "名短动名动名动名副形名名动名形形短名动短",
    "mock-2026-haidian-english": "形动副短名动副名动名",
}
POS_TAG = {"动": "动词辨析", "名": "名词辨析", "形": "形容词辨析",
           "副": "副词辨析", "短": "短语辨析"}
# 完形固定搭配题 (语境推断 -> 固定搭配): paperId -> 题号集
CLOZE_FIXED = {
    "2021-yi-english": {23, 32},          # put to the test / say goodbye to
    "2022-yi-english": {38},              # insist on
    "2023-jia-english": {22, 29, 38},     # make one's way / be thankful for / in season
    "2024-quanguojiajuan-english": {22, 32, 37, 39, 40},  # as always / hold breath / go through / talk to / come alive
    "mock-2026-haidian-english": {4},     # kick in
}

# 语法填空逐空策展: paperId -> {题号: [语法点, 细化子点]}
GRAMMAR = {
    "2021-yi-english": {
        41: ["非谓语动词", "过去分词作表语"], 42: ["词性转换", "名词作宾语"],
        43: ["代词", "形容词性物主代词"], 44: ["连词", "时间状语从句"],
        45: ["冠词", "定冠词"], 46: ["介词", "固定搭配"],
        47: ["非谓语动词", "动名词作宾语"], 48: ["词性转换", "形容词作定语"],
        49: ["名词单复数", "主谓一致"], 50: ["非谓语动词", "不定式作宾语"]},
    "2022-yi-english": {
        41: ["介词", "被动语态"], 42: ["冠词", "定冠词"],
        43: ["时态语态", "一般过去时"], 44: ["形容词最高级", "比较等级"],
        45: ["词性转换", "名词作宾语"], 46: ["非谓语动词", "过去分词作定语"],
        47: ["连词", "并列连词"], 48: ["非谓语动词", "不定式作目的状语"],
        49: ["非谓语动词", "现在分词作状语"], 50: ["代词", "形容词性物主代词"]},
    "2023-jia-english": {
        41: ["非谓语动词", "不定式作目的状语"], 42: ["数词", "序数词"],
        43: ["定语从句", "as引导非限制性定语从句"],
        44: ["定语从句", "关系副词where"],
        45: ["非谓语动词", "现在分词作状语"], 46: ["非谓语动词", "过去分词作定语"],
        47: ["词性转换", "形容词作状语"], 48: ["介词", "固定搭配"],
        49: ["词性转换", "名词作表语"], 50: ["时态语态", "被动语态"]},
    "2024-quanguojiajuan-english": {
        41: ["非谓语动词", "不定式作宾语"], 42: ["名词单复数", "可数名词复数"],
        43: ["名词性从句", "宾语从句"], 44: ["时态语态", "一般过去时"],
        45: ["时态语态", "被动语态"], 46: ["代词", "形容词性物主代词"],
        47: ["介词", "不定式复合结构"], 48: ["词性转换", "名词作宾语"],
        49: ["形容词最高级", "比较等级"], 50: ["定语从句", "关系代词which"]},
    "mock-2026-haidian-english": {
        11: ["介词", "介词辨析"], 12: ["时态语态", "过去完成时"],
        13: ["词性转换", "形容词作状语"], 14: ["时态语态", "被动语态"],
        15: ["非谓语动词", "不定式作目的状语"],
        16: ["定语从句", "关系代词which"], 17: ["词性转换", "副词作状语"],
        18: ["名词性从句", "宾语从句"], 19: ["主谓一致", "动名词作主语"],
        20: ["非谓语动词", "过去分词作状语"]},
}

# 短文改错 / 写作 / 阅读表达 / 七选五小标题: 逐题策展
SPECIAL = {
    "2021-yi-english-q51": ["短文改错", "语法纠错", "时态语态", "固定搭配", "词性转换"],
    "2022-yi-english-q51": ["短文改错", "语法纠错", "定语从句", "主谓一致", "非谓语动词"],
    "2023-jia-english-q51": ["短文改错", "语法纠错", "定语从句", "时态语态", "冠词"],
    "2024-quanguojiajuan-english-51": ["短文改错", "语法纠错", "冠词", "代词", "非谓语动词"],
    "2021-yi-english-q52": ["应用文写作", "书面表达", "演讲稿", "在线学习"],
    "2022-yi-english-q52": ["应用文写作", "书面表达", "图表作文", "课外英语学习"],
    "2023-jia-english-q52": ["应用文写作", "书面表达", "征文投稿", "中国故事", "传统文化"],
    "2024-quanguojiajuan-english-52": ["应用文写作", "书面表达", "演讲稿", "中国交通发展"],
    "2026-HD-MOCK-ENGLISH-44": ["应用文写作", "书面表达", "征文投稿", "校园生活"],
    "2026-HD-MOCK-ENGLISH-40": ["阅读表达", "细节理解", "记叙文", "感恩与人生感悟"],
    "2026-HD-MOCK-ENGLISH-41": ["阅读表达", "推理判断", "记叙文", "感恩与人生感悟"],
    "2026-HD-MOCK-ENGLISH-42": ["阅读表达", "判断正误", "推理判断", "感恩与人生感悟"],
    "2026-HD-MOCK-ENGLISH-43": ["阅读表达", "开放表达", "观点表达", "人生感悟"],
}
HEADING_75 = {"2022-yi-english-q19", "2023-jia-english-q19",
              "2024-quanguojiajuan-english-20"}  # 七选五小标题空

# 阅读设问技能规则 (题干判定, 顺序优先)
READING_RULES = [
    ("词义猜测", r"underlined (word|phrase).*mean|closest in meaning|"
                 r"best explains the phrase|what does .* refer to|"
                 r"most probably mean"),
    ("主旨大意", r"best title|suitable title|main idea"),
    ("段落大意", r"paragraph \d+ mainly|mainly tell us"),
    ("观点态度", r"attitude|think of .*book|look at grizzlies|"
                 r"author is _|author's attitude"),
    ("写作目的", r"why does the author (mention|discuss|list)|"
                 r"intended for|purpose of"),
    ("体裁判断", r"what is the text\?"),
    ("推理判断", r"inferred|implied|can we (learn|say|infer)|"
                 r"reveal about|was .* like in|life lesson|"
                 r"what can be learned|realize after|expected of|"
                 r"agree\?|in common\?"),
]


SKILL_OVERRIDE = {  # 规则判定与设问不符者逐题核定
    "2026-HD-MOCK-ENGLISH-29": "细节理解",   # 研究细节
    "2026-HD-MOCK-ENGLISH-30": "观点态度",   # which would ... agree
    "2024-quanguojiajuan-english-14": "细节理解",
    "2021-yi-english-q08": "细节理解",       # 作品意图为原文细节, 非写作目的
}


def passage_tags(pid, no):
    for a, b, tags in PASSAGES[pid]:
        if a <= no <= b:
            return tags
    return []


def section(pid, no):
    if pid == "mock-2026-haidian-english":
        if no <= 10: return "完形填空"
        if no <= 20: return "语法填空"
        if no <= 34: return "阅读理解"
        if no <= 39: return "七选五"
        if no <= 43: return "阅读表达"
        return "写作"
    if no <= 15: return "阅读理解"
    if no <= 20: return "七选五"
    if no <= 40: return "完形填空"
    if no <= 50: return "语法填空"
    if no == 51: return "短文改错"
    return "写作"


def tag_question(q):
    pid, no = q["paperId"], int(q["no"])
    if q["id"] in SPECIAL:
        return list(SPECIAL[q["id"]])
    sec = section(pid, no)
    pt = passage_tags(pid, no)
    stem = (q.get("stem") or "").lower()
    if sec == "阅读理解":
        skill = SKILL_OVERRIDE.get(q["id"], "细节理解")
        for name, pat in ([] if q["id"] in SKILL_OVERRIDE else READING_RULES):
            if re.search(pat, stem):
                skill = name
                break
        return ["阅读理解", skill] + pt
    if sec == "七选五":
        sub = "小标题选择" if q["id"] in HEADING_75 else "逻辑衔接"
        return ["七选五", "语篇衔接", sub] + pt[-1:]
    if sec == "完形填空":
        start = 1 if pid == "mock-2026-haidian-english" else 21
        pos = CLOZE_POS[pid][no - start]
        mid = "固定搭配" if no in CLOZE_FIXED.get(pid, set()) else "语境推断"
        return ["完形填空", mid, POS_TAG[pos]] + pt
    if sec == "语法填空":
        return ["语法填空"] + GRAMMAR[pid][no] + pt[-1:]
    raise AssertionError(f"未覆盖题型 {q['id']} sec={sec}")


def orig_empty_ids():
    """基线 origin/main 中 tags 为空的英语题 id 集 (幂等校验)。"""
    proc = subprocess.run(
        ["git", "-C", ROOT, "cat-file", "--batch"],
        input=("\n".join(f"origin/main:{p}" for p in FILES) + "\n").encode(),
        capture_output=True)
    out, pos, ids = proc.stdout, 0, set()
    for _ in FILES:
        nl = out.index(b"\n", pos)
        size = int(out[pos:nl].decode().split(" ")[2])
        pos = nl + 1
        data = json.loads(out[pos:pos + size])
        pos += size + 1
        ids.update(q["id"] for q in data["questions"] if not q.get("tags"))
    return ids


def write_mirrors(paths, data, raw):
    if raw.startswith("{\n") or raw.startswith("[\n"):
        indent = len(raw.split("\n")[1]) - len(raw.split("\n")[1].lstrip())
        text = json.dumps(data, ensure_ascii=False, indent=indent or 2)
    else:
        text = json.dumps(data, ensure_ascii=False)
    if raw.endswith("\n"):
        text += "\n"
    for p in paths:
        with open(os.path.join(ROOT, p), "w", encoding="utf-8") as fh:
            fh.write(text)


def main():
    dry = "--dry-run" in sys.argv
    empty = orig_empty_ids()
    print(f"基线 origin/main 空标签题 (5 卷内): {len(empty)}")
    stats = collections.Counter()
    counter = collections.Counter()
    for path in FILES:
        raw = open(os.path.join(ROOT, path), encoding="utf-8").read()
        data = json.loads(raw)
        for q in data["questions"]:
            if q["id"] not in empty:
                continue
            tags = tag_question(q)
            assert len(tags) >= 3 and len(tags) == len(set(tags)), (q["id"], tags)
            q["tags"] = tags
            q["checkpointTags"] = []
            stats["n"] += 1
            stats["tags"] += len(tags)
            stats[section(q["paperId"], int(q["no"]))] += 1
            counter.update(tags)
        if not dry:
            d, fn = os.path.split(path)
            write_mirrors([f"{m}/{fn}" for mirror in MIRRORS if mirror[0] == d
                           for m in mirror], data, raw)
    n = stats["n"]
    print(f"打标 {n} 题, 平均 tags/题 {stats['tags']/n:.2f}, "
          f"不同标签 {len(counter)} 个")
    print("按题型:", {k: v for k, v in stats.items() if k not in ("n", "tags")})
    print("标签频次:", counter.most_common())
    if dry:
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
