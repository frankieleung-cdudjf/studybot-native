#!/usr/bin/env python3
"""StudyBot v9.61 Lane C: 英语细标签细化 + 黄冈听力 transcript 核修。

基线 origin/main=3ea635e。范围:
  1. v9.60 新增英语 3 卷 134 题逐题细标签细化:
     昌平高二上 44 + 延庆高二上 43 + 韩城高一上 47。
     口径: 题型 + 设问技能/语法点/词类辨析 + 体裁 + 话题;
     归一粗/非标标签 (词汇与语法/语篇理解/词汇辨析/语法形式 删除由
     细标签替代; 非谓语动词·X/词性转换·X 拆细; 韩城带词形后缀标签
     归一为标准词; 阅读A-环保夏令营 类篇目定位标签改标准话题)。
     只改 tags; checkpointTags 英语全空保持原样不编造。
     误打修正: 韩城34 推理判断->段落功能、韩城35 推理判断->
     文章出处+文体判断、韩城23 主旨大意补写作目的。
  2. 黄冈高二上听力 transcript 错位核修: 入库时录音稿按连续文本
     滑窗切分, 每组题 stem 装上一组对话 (11-13 装 8-10 Yolanda/Evan、
     14-17 装 11-13 Emma 开店、18-20 装 14-17 Anna 跑步+18-20 独白;
     1-10 亦滑窗碎片)。全部片段均已在卷内, 仅按题号标记逐字重排
     到对应题组, 不增删改写录音稿文字, 设问句原文保留。复核:
     14 tired / 15 enjoy pleasure / 16 198-165=33 / 17 phone call
     from dad; 11 open own store / 12 pink / 13 beach; 18 2019末+
     一年半=2021 / 19 president / 20 better performance。
非 tags 字段除黄冈听力 stem transcript 重排外 0 改动; 三镜像同步。
用法: python3 scripts/tag_english_v961.py [--dry-run]
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers",
           "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]


def block(base, spec):
    return {no: base + extra for no, extra in spec.items()}


CP = {}
CP.update(block(["完形填空", "语境推断", "记叙文", "家庭教育", "亲子沟通"], {
    1: ["名词辨析", "情感名词"], 2: ["动词辨析"], 3: ["副词辨析"],
    4: ["动词辨析", "固定搭配"], 5: ["动词辨析", "动名词作宾语"],
    6: ["表语从句", "名词性从句", "连接副词"],
    7: ["名词辨析", "固定搭配"], 8: ["形容词辨析", "情感形容词"],
    9: ["形容词辨析", "固定搭配"], 10: ["名词辨析", "固定搭配"]}))
CP.update(block(["语法填空", "记叙文", "教育学习", "师生关系"], {
    11: ["时态语态", "过去完成时"], 12: ["连词", "转折连词", "并列句"],
    13: ["名词复数", "可数名词复数"]}))
CP.update(block(["语法填空", "说明文", "自然风光", "地理环境"], {
    14: ["非谓语动词", "过去分词", "过去分词作状语"],
    15: ["词性转换", "形容词作定语"],
    16: ["时态语态", "被动语态", "一般现在时"]}))
CP.update(block(["语法填空", "说明文", "环境保护", "生物多样性"], {
    17: ["形容词比较级", "比较级"],
    18: ["非谓语动词", "不定式", "不定式作目的状语"],
    19: ["介词", "介词短语", "固定搭配"],
    20: ["定语从句", "关系代词", "which引导定语从句"]}))
CP.update(block(["阅读理解", "应用文", "职业招聘", "在线教育"], {
    21: ["细节理解", "信息定位"], 22: ["细节理解", "任职要求"],
    23: ["文章出处", "文体判断"]}))
CP.update(block(["阅读理解", "记叙文", "体育运动", "自我成长"], {
    24: ["细节理解", "事件顺序"], 25: ["细节理解", "原因理解"],
    26: ["人物品质", "人物评价"], 27: ["主旨大意", "主题升华"]}))
CP.update(block(["阅读理解", "说明文", "健康生活", "睡眠健康", "科学研究"], {
    28: ["主旨大意"], 29: ["细节理解", "段落细节"],
    30: ["推理判断", "观点态度"]}))
CP.update(block(["阅读理解", "议论文", "人工智能", "科技发展"], {
    31: ["词义猜测", "语境推断"], 32: ["写作手法", "举例论证", "段落功能"],
    33: ["推理判断", "细节归纳"], 34: ["作者态度", "观点态度"]}))
CP.update(block(["七选五", "语篇衔接", "议论文", "社交媒体", "社会生活"], {
    35: ["承上启下", "逻辑推理"], 36: ["指代衔接", "逻辑推理"],
    37: ["承上启下", "对比衔接"], 38: ["举例衔接", "逻辑推理"],
    39: ["总结句", "逻辑推理"]}))
CP.update(block(["阅读表达", "说明文", "环境保护", "光污染", "书面表达"], {
    40: ["细节理解", "原因理解"], 41: ["细节归纳", "影响归纳"],
    42: ["判断正误", "细节核对"], 43: ["开放表达", "观点表达"]}))
CP[44] = ["应用文写作", "书面表达", "推荐信", "电子邮件",
          "校园生活", "体育运动", "活动推荐"]

YQ = {}
YQ.update(block(["完形填空", "语境推断", "记叙文", "人与动物", "动物救助"], {
    1: ["短语辨析", "固定搭配", "动词短语"], 2: ["名词辨析"],
    3: ["形容词辨析", "情感形容词"], 4: ["动词辨析"], 5: ["动词辨析"],
    6: ["形容词辨析", "情感形容词"], 7: ["形容词辨析"],
    8: ["副词辨析"], 9: ["动词辨析"], 10: ["动词辨析"]}))
YQ.update(block(["语法填空", "记叙文", "校园生活", "文学阅读"], {
    11: ["非谓语动词", "动名词", "介词后动名词"],
    12: ["非谓语动词", "不定式", "不定式作真正主语"],
    13: ["时态语态", "过去完成时"]}))
YQ.update(block(["语法填空", "说明文", "人体健康", "科普知识"], {
    14: ["连词", "转折连词", "并列句"], 15: ["名词复数", "可数名词复数"],
    16: ["定语从句", "非限制性定语从句", "关系代词"]}))
YQ.update(block(["语法填空", "说明文", "旅游景点", "滑雪运动"], {
    17: ["介词", "地点介词"], 18: ["词性转换", "形容词作定语"],
    19: ["非谓语动词", "过去分词", "过去分词作状语"],
    20: ["时态语态", "被动语态", "一般过去时"]}))
YQ.update(block(["阅读理解", "应用文", "志愿服务", "国际组织"], {
    21: ["细节理解", "信息定位"], 22: ["细节理解", "申请要求"],
    23: ["细节理解", "信息定位"]}))
YQ.update(block(["阅读理解", "记叙文", "阅读推广", "公益慈善"], {
    24: ["细节理解", "原因理解"], 25: ["细节理解", "目的理解"],
    27: ["人物品质", "人物评价"]}))
YQ.update(block(["阅读理解", "说明文", "动物行为", "科学研究"], {
    28: ["细节理解", "原因理解"], 29: ["推理判断", "细节归纳"],
    30: ["写作目的", "主旨大意"]}))
YQ.update(block(["阅读理解", "说明文", "健康饮食", "科学研究"], {
    31: ["段落大意", "段落功能"], 32: ["词义猜测", "语境推断"],
    33: ["推理判断", "细节归纳"], 34: ["作者态度", "观点态度"]}))
YQ.update(block(["七选五", "语篇衔接", "议论文", "职场生活", "人际边界"], {
    35: ["定义阐释", "承上启下"], 36: ["转折衔接", "逻辑推理"],
    37: ["举例衔接", "承上启下"], 38: ["因果衔接", "逻辑推理"],
    39: ["段首主题句", "设问衔接"]}))
YQ.update(block(["阅读表达", "说明文", "家庭生活", "情感表达", "书面表达"], {
    40: ["细节理解", "情感理解"], 41: ["细节理解", "原因理解"],
    42: ["判断正误", "细节核对"], 43: ["开放表达", "观点表达"]}))
YQ[44] = ["应用文写作", "书面表达", "感谢信", "电子邮件",
          "校园生活", "英语戏剧"]

HC = {}
HC.update(block(["阅读理解", "应用文", "环境保护", "夏令营活动"], {
    21: ["细节理解", "活动内容"], 22: ["细节理解", "时间信息"],
    23: ["主旨大意", "写作目的"]}))
HC.update(block(["阅读理解", "记叙文", "环境保护", "植树活动"], {
    24: ["细节理解", "情感态度"], 25: ["词义猜测", "语境推断"],
    26: ["细节理解", "收获归纳"], 27: ["主旨大意", "主题升华"]}))
HC.update(block(["阅读理解", "说明文", "音乐心理", "科学研究"], {
    28: ["细节理解", "研究目的"], 29: ["细节理解", "原因理解"],
    30: ["细节理解", "信息定位"], 31: ["主旨大意", "细节归纳"]}))
HC.update(block(["阅读理解", "说明文", "海洋生态", "气候变化", "科学研究"], {
    32: ["细节理解", "因果关系"], 33: ["推理判断"],
    34: ["段落功能"], 35: ["文章出处", "文体判断"]}))
HC.update(block(["七选五", "语篇衔接", "说明文", "心理健康", "建立自信"], {
    36: ["承上启下", "逻辑推理"], 37: ["指代衔接", "逻辑推理"],
    38: ["段首主题句", "逻辑推理"], 39: ["上下文衔接", "因果衔接"],
    40: ["总结句", "逻辑推理"]}))
HC.update(block(["完形填空", "语境推断", "记叙文", "分享与慈善", "社会关爱"], {
    41: ["副词辨析"], 42: ["形容词辨析"],
    43: ["形容词辨析", "情感形容词"], 44: ["动词辨析"],
    45: ["名词辨析", "情感名词"], 46: ["动词辨析"],
    47: ["形容词辨析"], 48: ["动词辨析"], 49: ["名词辨析", "固定搭配"],
    50: ["形容词辨析", "情感形容词"], 51: ["动词辨析"],
    52: ["动词辨析"], 53: ["动词辨析"], 54: ["名词辨析"],
    55: ["名词辨析"]}))
HC.update(block(["语法填空", "说明文", "传统文化", "节气文化"], {
    56: ["词性转换", "副词作状语"], 57: ["时态语态", "一般过去时"],
    58: ["介词", "固定搭配"], 59: ["连词", "并列连词"],
    60: ["形容词最高级", "最高级"],
    61: ["定语从句", "非限制性定语从句", "关系代词"],
    62: ["非谓语动词", "不定式", "不定式作真正主语"],
    63: ["词性转换", "形容词作定语"], 64: ["词性转换", "名词作宾语"],
    65: ["非谓语动词", "现在分词", "现在分词作伴随状语"]}))
HC[66] = ["应用文写作", "书面表达", "感谢信", "电子邮件",
          "校园生活", "英语演讲比赛"]
HC[67] = ["读后续写", "书面表达", "记叙文续写", "跨文化友谊",
          "校园生活", "情节衔接", "主题升华"]

FILES = {"2024-changping-english-g2up.json": CP,
         "2024-yanqing-english-g2up.json": YQ,
         "2026-hancheng-english-g1up.json": HC}
HG = "2026-huanggang-english-g2up.json"


def load(name):
    path = os.path.join(ROOT, MIRRORS[0], name)
    raw = open(path, encoding="utf-8").read()
    return json.loads(raw), raw.endswith("\n")


def save(name, data, trailing_nl, dry):
    text = json.dumps(data, ensure_ascii=False, indent=1)
    if trailing_nl:
        text += "\n"
    if dry:
        return
    for mirror in MIRRORS:
        with open(os.path.join(ROOT, mirror, name), "w",
                  encoding="utf-8") as fh:
            fh.write(text)


def fix_huanggang(data):
    """听力 1-20 stem transcript 按题组重排 (逐字片段, 不改写)。"""
    qs = {q["no"]: q for q in data["questions"]}
    transcript, question = {}, {}
    for no in range(1, 21):
        stem = qs[no]["stem"]
        assert stem.startswith("【听力原文】"), no
        body = stem[len("【听力原文】"):]
        m = re.search(r"\n%d\.\s" % no, body)
        assert m, (no, body[-120:])
        transcript[no] = body[:m.start()]
        question[no] = body[m.start() + 1:]

    def before(no, marker):
        head, sep, _ = transcript[no].partition(marker)
        assert sep, (no, marker)
        return head

    def after(no, marker):
        _, sep, tail = transcript[no].partition(marker)
        assert sep, (no, marker)
        return tail

    def between(no, start, end):
        return after(no, start).partition(end)[0]

    def join(*parts):
        out = ""
        for part in parts:
            if out and part and out[-1].isalnum() and part[0].isalnum():
                out += " "
            out += part
        return out

    dialogues = {
        (1,): join(transcript[1], transcript[2]),
        (2,): join(transcript[3], before(4, "3.")),
        (3,): join(after(4, "3."), before(5, "4.")),
        (4,): join(after(5, "4."), before(6, "5.")),
        (5,): between(6, "5.", "6-7"),
        (6, 7): join(after(6, "6-7"), before(8, "8-10")),
        (8, 9, 10): join(after(8, "8-10"), before(11, "11-13")),
        (11, 12, 13): join(after(11, "11-13"), transcript[14]),
        (14, 15, 16, 17): before(18, "18-20"),
        (18, 19, 20): after(18, "18-20"),
    }
    checks = {2: "Joe", 3: "physical examination",
              4: "school librarian", 5: "Miracle Restaurant",
              6: "bus station", 8: "biology exam",
              10: "told others my secrets", 11: "open my own store",
              12: "like pink best", 13: "go to the beach",
              14: "run anymore", 15: "enjoy the pleasure",
              16: "198 pounds", 17: "phone call from my dad",
              18: "end of 2019", 19: "president of car culture",
              20: "for better performance"}
    changed = []
    for nos, text in dialogues.items():
        text = text.strip()
        for no in nos:
            if no in checks:
                assert checks[no] in text, (no, checks[no])
            new_stem = "【听力原文】" + text + "\n" + question[no]
            if qs[no]["stem"] != new_stem:
                qs[no]["stem"] = new_stem
                changed.append(no)
    return changed


def main():
    dry = "--dry-run" in sys.argv
    total_old = total_new = total_n = 0
    for name, table in FILES.items():
        data, trailing = load(name)
        nos = [q["no"] for q in data["questions"]]
        assert sorted(table) == sorted(nos), (name, sorted(set(nos) ^ set(table)))
        old = sum(len(q["tags"]) for q in data["questions"])
        for q in data["questions"]:
            assert q["checkpointTags"] == [], q["id"]
            tags = table[q["no"]]
            assert len(tags) == len(set(tags)) and len(tags) >= 6, (q["id"], tags)
            q["tags"] = tags
        new = sum(len(q["tags"]) for q in data["questions"])
        print(f"{name}: {len(nos)}题 tags {old/len(nos):.2f} -> {new/len(nos):.2f}")
        total_old += old
        total_new += new
        total_n += len(nos)
        save(name, data, trailing, dry)
    print(f"合计 {total_n}题 tags均值 {total_old/total_n:.2f} -> "
          f"{total_new/total_n:.2f}")
    data, trailing = load(HG)
    changed = fix_huanggang(data)
    print(f"{HG}: 听力transcript重排题号 {changed}")
    save(HG, data, trailing, dry)
    if dry:
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
