#!/usr/bin/env python3
"""StudyBot v9.67 Lane D: 英语细标签细化。

基线 origin/main=f329647 (xhs batch5, 英语新增223题)。英语全库3694题,
tags均值6.165。薄弱整词: 倒装仅6 (复合标签部分倒装/倒装句/省略if倒装等
71处无整词, 整词召回漏检为主因), 投诉信1/日记1/影评1/启事1/海报2/
通知2/便条3/演讲稿6/道歉信5/调查报告2 为真稀缺 (逐一核, 无新证据不编造;
环保海报竞赛3题为阅读题未打海报写作标签, 正确; 书评12题为阅读题不补应用文)。
1. 低标签三卷细化 (全库最低): 2026广州46题(5.09)、xhs3湖南47题(5.11)、
   2022石景山44题(5.11), 共137题逐题+2~3细标签 (问法子类/选项词性/
   答案词语义场/语法结构/主题)。
2. 复合/子类父标签补齐 (子类确凿才补, 强调与倒装为章节名不双补):
   部分倒装/完全倒装/倒装句/倒装结构/only状语倒装/否定词倒装/
   not until倒装/as倒装/so that倒装/省略if倒装/虚拟语气倒装/
   让步状语从句倒装/倒装改错类 -> 倒装; 强调句与名词性从句/
   强调句疑问式 -> 强调句 (+名词性从句); 虚拟语气倒装 -> 虚拟语气;
   让步状语从句倒装 -> 让步状语从句; 状语从句省略/各类状语从句 ->
   状语从句; 宾语/主语/表语/同位语从句 -> 名词性从句;
   应用文写作 -> 应用文; 演讲稿 -> 演讲; 发言稿->演讲稿等旧规则保留。
3. 误打修正: 广州32-35 动物自然->科技与创新/智能花灯 (4处)、24-27
   说明文->记叙文 (怀旧之旅, 4处)、57 现在分词作状语->介词后动名词、
   58 形容词作定语->名词作宾语 (uncertainty)、61 形容词作表语->
   形容词最高级; 石景山2 动词辨析->形容词辨析 (annoying)、3 形容词
   辨析->名词辨析 (shadow)、24-26 说明文->记叙文 (暴风雪善意, 3处)、
   27-30 环境保护删除改自我形象 (4处)、31 议论文->说明文 (电动车)、
   42-43 科技与创新删除改睡眠拖延 (2处)。
4. 薄弱考点证据补打: xhs5虚拟语气卷19 解析明示情态动词+have done,
   补情态动词; 题干/解析提及而未打标复查: 2024新高考II37 (Although
   无倒装, 上轮已删不回补)、2026强调句卷6 (that后不倒装, 不打) 均
   为正确未打。斜杠复合3处 (which/that等) 为真实可搜索备选形式保留。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags 字段
0 差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
用法: python3 scripts/tag_english_v967.py [--dry-run]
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
KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
            "名词性从句", "定语从句", "应用文", "投诉信", "通知",
            "日记", "调查报告", "影评", "海报", "启事", "演讲稿",
            "演讲", "便条", "道歉信", "概要写作", "读后续写"]
GZ = "mock-papers/2026-guangzhou-english.json"
HN = "mock-papers/mock-xhs3-english-hunan-g3.json"
SJS = "mock-papers/2022-shijingshan-english.json"
LOW_FILES = [GZ, HN, SJS]
NEW_FILES = []

OPS = {

    # ---- 广州 46题 ----
    (GZ, 21): (["交叉训练", "方法理解"], []),
    (GZ, 22): (["减脂运动", "类型辨析"], []),
    (GZ, 23): (["作者建议", "末段理解"], []),
    (GZ, 24): (["习语理解", "记叙文", "怀旧之旅"], ["说明文"]),
    (GZ, 25): (["原因理解", "记叙文", "门牌变化"], ["说明文"]),
    (GZ, 26): (["写作意图", "记叙文", "对比手法"], ["说明文"]),
    (GZ, 27): (["情感变化", "记叙文", "旅行经历"], ["说明文"]),
    (GZ, 28): (["研究方法", "手机禁令"], []),
    (GZ, 29): (["专家观点", "手机禁令"], []),
    (GZ, 31): (["末段推断", "电子设备"], []),
    (GZ, 32): (["段落目的", "科技与创新", "智能花灯"], ["动物自然"]),
    (GZ, 33): (["原因理解", "科技与创新", "磁性薄膜"], ["动物自然"]),
    (GZ, 34): (["应用推断", "科技与创新", "太阳能板"], ["动物自然"]),
    (GZ, 35): (["全文概括", "科技与创新", "软体机器人"], ["动物自然"]),
    (GZ, 36): (["设问衔接", "初稿定义"], []),
    (GZ, 37): (["总分衔接", "写作方式"], []),
    (GZ, 38): (["转折衔接", "过度完美"], []),
    (GZ, 39): (["让步衔接", "反馈价值"], []),
    (GZ, 40): (["建议衔接", "提交初稿"], []),
    (GZ, 41): (["名词词义", "个人版本"], []),  # version
    (GZ, 42): (["名词词义", "能量理论"], []),  # theory
    (GZ, 43): (["动词词义", "努力挣扎"], []),  # struggle
    (GZ, 44): (["形容词词义", "相似经历"], []),  # similar
    (GZ, 45): (["动词词义", "疲惫感受"], []),  # tires
    (GZ, 46): (["名词词义", "促销消息"], []),  # news
    (GZ, 47): (["名词词义", "动力主题"], []),  # motivation
    (GZ, 48): (["形容词词义", "判断正确"], []),  # right
    (GZ, 49): (["副词词义", "山路描写"], []),  # sharply
    (GZ, 50): (["形容词词义", "筋疲力尽"], []),  # exhausted
    (GZ, 51): (["动词词义", "想象画面"], []),  # pictured
    (GZ, 52): (["动词短语", "耗尽能量"], []),  # ran out of
    (GZ, 53): (["动词词义", "寻找目标"], []),  # seeking
    (GZ, 54): (["名词词义", "小奖励"], []),  # rewards
    (GZ, 55): (["名词词义", "美好时刻"], []),  # moments
    (GZ, 56): (["元音音素", "电子显微镜"], []),  # an electron
    (GZ, 57): (["介词后动名词", "职业教育"], ["现在分词作状语"]),
    (GZ, 58): (["名词作宾语", "行业不确定性"], ["形容词作定语"]),
    (GZ, 59): (["趋势变化", "实用技能"], []),  # are turning
    (GZ, 60): (["目的介词", "再培训"], []),  # for retraining
    (GZ, 61): (["形容词最高级", "项目竞争"], ["形容词作表语"]),
    (GZ, 62): (["被动关系", "技术准备"], []),  # prepared
    (GZ, 63): (["副词修饰形容词", "学习动机"], []),  # highly motivated
    (GZ, 64): (["转折关系", "技能学习"], []),  # but
    (GZ, 65): (["what引导", "自我认知"], []),  # What matters most
    (GZ, 66): (["含义解释", "举例说明", "生态文明"], []),
    (GZ, 67): (["职场故事", "回家团聚", "段首衔接"], []),

    # ---- 湖南 47题 ----
    (HN, 21): (["细节理解", "导览预订"], []),
    (HN, 22): (["细节理解", "观星活动"], []),
    (HN, 23): (["地点辨析", "瀑布景点"], []),
    (HN, 24): (["目的理解", "户外学习"], []),
    (HN, 25): (["价值理解", "实践学习"], []),
    (HN, 26): (["态度判断", "自信语气"], []),
    (HN, 27): (["标题归纳", "多功能花园"], []),
    (HN, 28): (["原因理解", "拟人行为"], []),
    (HN, 29): (["实验任务", "意识评估"], []),
    (HN, 30): (["对比推断", "身份偏见"], []),
    (HN, 31): (["词义猜测", "形容词词义"], []),  # nuanced
    (HN, 32): (["推理判断", "童年活动"], []),
    (HN, 33): (["实验目的", "负重影响"], []),
    (HN, 34): (["结论推断", "早期负重"], []),
    (HN, 35): (["态度判断", "活动量下降"], []),
    (HN, 36): (["七选五", "主题引入"], []),
    (HN, 37): (["七选五", "转折衔接"], []),
    (HN, 38): (["七选五", "递进衔接"], []),
    (HN, 39): (["七选五", "并列衔接"], []),
    (HN, 40): (["七选五", "结尾总结"], []),
    (HN, 41): (["动词词义", "承载信念"], []),  # carried
    (HN, 42): (["动词词义", "拥有品质"], []),  # possessed
    (HN, 43): (["动词短语", "带走收获"], []),  # take away
    (HN, 44): (["形容词词义", "简单生活"], []),  # simple
    (HN, 45): (["比较级", "更加努力"], []),  # harder
    (HN, 46): (["名词词义", "家乡主题"], []),  # village
    (HN, 47): (["情感名词", "孤独感受"], []),  # loneliness
    (HN, 48): (["名词词义", "父母牺牲"], []),  # sacrifices
    (HN, 49): (["动词词义", "继续前行"], []),  # continue
    (HN, 50): (["动词词义", "成功主题"], []),  # succeed
    (HN, 51): (["名词词义", "职业发展"], []),  # career
    (HN, 52): (["动词词义", "贡献社会"], []),  # contributing
    (HN, 53): (["名词词义", "教育主题"], []),  # education
    (HN, 54): (["动词词义", "定义自我"], []),  # define
    (HN, 55): (["名词词义", "根源主题"], []),  # roots
    (HN, 56): (["非谓语动词", "结果状语"], []),  # marking
    (HN, 57): (["which引导", "指代整句"], []),
    (HN, 58): (["介词搭配", "独特之处"], []),  # unique to
    (HN, 59): (["副词作状语", "稳步增长"], []),  # steadily
    (HN, 60): (["不定式", "保护目的"], []),  # to protect
    (HN, 61): (["名词复数", "动物园"], []),  # zoos
    (HN, 62): (["一般过去时", "时间状语从句"], []),  # since...began
    (HN, 63): (["并列连词", "并列谓语"], []),  # and
    (HN, 64): (["被动关系", "保护成果"], []),  # achieved
    (HN, 65): (["名词作宾语", "国际认可"], []),  # recognition
    (HN, 66): (["呼吁参与", "具体建议"], []),
    (HN, 67): (["老人故事", "意外善意", "段首衔接"], []),

    # ---- 石景山 44题 ----
    (SJS, 1): (["动词词义", "兄弟关系"], []),  # developed
    (SJS, 2): (["形容词辨析", "情感形容词"], ["动词辨析"]),  # annoying
    (SJS, 3): (["名词辨析", "影子比喻"], ["形容词辨析"]),  # shadow
    (SJS, 4): (["让步介词", "介词词义"], []),  # despite
    (SJS, 5): (["形容词词义", "体贴品质"], []),  # considerate
    (SJS, 6): (["动词词义", "停止行为"], []),  # stopped
    (SJS, 7): (["动词词义", "主动帮忙"], []),  # volunteered
    (SJS, 8): (["形容词词义", "耐心品质"], []),  # patient
    (SJS, 9): (["名词词义", "组合主题"], []),  # combination
    (SJS, 10): (["名词词义", "亲情主题"], []),  # love
    (SJS, 11): (["吉祥物", "走红全球"], []),  # has become
    (SJS, 12): (["被动关系", "冰壳外形"], []),  # made of ice
    (SJS, 13): (["介词as", "大使身份"], []),  # served as
    (SJS, 14): (["先行词指人", "冬奥参与"], []),  # those who
    (SJS, 15): (["被动结构", "快乐理解"], []),  # are understood
    (SJS, 16): (["抽象名词", "自由主题"], []),  # freedom
    (SJS, 17): (["比较级结构", "信仰主题"], []),  # larger than
    (SJS, 18): (["历史事件", "唐代医学"], []),  # took the lead
    (SJS, 19): (["第三人称单数", "药典内容"], []),  # contains
    (SJS, 20): (["伴随状语", "中医药发展"], []),  # improving
    (SJS, 21): (["段落标题", "滑翔伞"], []),
    (SJS, 22): (["特征理解", "滑翔伞运动"], []),
    (SJS, 23): (["细节辨析", "运动条件"], []),
    (SJS, 24): (["情感原因", "记叙文", "思乡之情"], ["说明文"]),
    (SJS, 25): (["事件理解", "记叙文", "车辆险情"], ["说明文"]),
    (SJS, 26): (["人物品质", "记叙文", "互助善意"], ["说明文"]),
    (SJS, 27): (["情境辨析", "自我形象", "心理健康"], ["环境保护"]),
    (SJS, 28): (["段落目的", "自我形象"], ["环境保护"]),
    (SJS, 29): (["观点理解", "对待错误", "自我形象"], ["环境保护"]),
    (SJS, 30): (["标题归纳", "自我形象"], ["环境保护"]),
    (SJS, 31): (["目的理解", "说明文", "电动车排放"], ["议论文"]),
    (SJS, 32): (["论证方法", "对比论证"], []),
    (SJS, 33): (["原因理解", "电池回收"], []),
    (SJS, 34): (["观点判断", "电动车前景"], []),
    (SJS, 35): (["原因引入", "音乐与运动"], []),
    (SJS, 36): (["节奏衔接", "音乐节拍"], []),
    (SJS, 37): (["逻辑衔接", "运动表现"], []),
    (SJS, 38): (["逻辑衔接", "音乐作用"], []),
    (SJS, 39): (["指代衔接", "音乐主题"], []),
    (SJS, 40): (["概念解释", "睡眠拖延"], []),
    (SJS, 41): (["影响理解", "睡眠拖延"], []),
    (SJS, 42): (["判断说明", "睡眠拖延"], ["科技与创新"]),
    (SJS, 43): (["建议表达", "睡眠拖延"], ["科技与创新"]),
    (SJS, 44): (["航天主题", "视频征集", "询问意向"], []),
    # ---- 薄弱考点证据补打 ----
    ("mock-papers/mock-xhs5-eng-subjunctive.json", 19):
        (["情态动词", "情态动词加完成式"], []),
    # 解析明示: 省略if过去虚拟主句情态动词+have done
}

PARENT_RULES = [
    ("应用文写作", "应用文"),
    ("时间状语从句", "状语从句"), ("条件状语从句", "状语从句"),
    ("原因状语从句", "状语从句"), ("方式状语从句", "状语从句"),
    ("目的状语从句", "状语从句"), ("地点状语从句", "状语从句"),
    ("让步状语从句", "状语从句"), ("结果状语从句", "状语从句"),
    ("比较状语从句", "状语从句"), ("状语从句省略", "状语从句"),
    ("宾语从句", "名词性从句"), ("同位语从句", "名词性从句"),
    ("主语从句", "名词性从句"), ("表语从句", "名词性从句"),
    ("强调句与名词性从句", "名词性从句"),
    ("感叹句与名词性从句", "名词性从句"),
    ("强调句与名词性从句", "强调句"), ("强调句疑问式", "强调句"),
    ("部分倒装", "倒装"), ("完全倒装", "倒装"), ("倒装句", "倒装"),
    ("倒装结构", "倒装"), ("only状语倒装", "倒装"),
    ("否定词倒装", "倒装"), ("not until倒装", "倒装"),
    ("as倒装", "倒装"), ("so that倒装", "倒装"),
    ("省略if倒装", "倒装"), ("虚拟语气倒装", "倒装"),
    ("让步状语从句倒装", "倒装"),
    ("虚拟语气倒装", "虚拟语气"),
    ("让步状语从句倒装", "让步状语从句"),
    ("发言稿", "演讲稿"), ("演讲稿", "演讲"),
    ("倡议信", "倡议书"), ("倡议短文", "倡议书"),
    ("活动报道", "新闻报道"),
    ("回信", "书信"),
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
    for label, group in [("低标签三卷", LOW_FILES)]:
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
            print(f"  {k}: {before[k]} -> {after[k]} ({after[k]-before[k]:+d})")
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
