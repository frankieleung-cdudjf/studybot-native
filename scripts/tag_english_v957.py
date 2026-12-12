#!/usr/bin/env python3
"""StudyBot v9.57 Lane B: 英语细标签细化。

基线 origin/main=0b7c706。范围: main 现有英语题中细标签不足者
(tags<=3, 共 472 题) + v9.56 新增丰台两卷 86 题 (含 >3 但只有
板块/通用标签者, 如完形「词汇辨析」、阅读表达「写作」), 去重 502 题。
其余英语题不动。只改 tags 字段; checkpointTags 保持原样 (英语全空,
不编造二级考点); 三镜像同步, 保持原文件格式。

口径 (参考 v9.54/v9.55/v9.56, 准确度优先, 不确定宁缺毋滥):
  - 篇章话题/体裁: 人工逐块核定表 (BLOCK_TAGS, 依据题干标题/原文/
    设问) 优先; 其次同篇兄弟题话题标签传播 (同块 >=3 题且 >=35%
    带该话题); 语法填空多为多短文拼卷, 不整块传播话题, 只补语法子点。
  - 完形: 词类辨析以解析明示为准 (丰台「词汇辨析」逐题替换为
    动词/名词/形容词/副词/连词/短语辨析), 选项全为短语加短语辨析
    +固定搭配; 语境推断缺失时补。
  - 语法: 语法点以现有标签+解析为准, 补细化子点 (关系词具体词形、
    限制/非限制性、被动语态具体时态、词性转换句法功能、非谓语形式
    与功能、连词逻辑类型、物主/反身代词等); 派生 (v954 grammar_tags)
    仅在与现有语法点一致时取其子点, 冲突时以解析/答案形式人工判定。
  - 阅读: 补篇章话题; 设问技能以设问句核定 (purpose->写作目的,
    attitude->观点态度, best title->主旨大意+标题归纳, type of
    article->体裁判断, mentioned to->举例说明等)。
  - 七选五: 补语篇衔接 (缺失时) + 篇章话题; 答案句连接词明确时
    补转折/因果/递进/举例衔接, 短选项组补小标题选择。
  - 阅读表达: 技能以设问核定 (false->判断纠错, 开放问->开放表达),
    补话题/体裁, 细节加信息整合, 开放加观点表达。
  - 听力/写作/单词填空/语音辨析: 逐题人工表 (量小)。
已知误打修正 (均在范围内, 逐题核过): 东城完形 2/3/10 与通州完形 1
词类标签与选项词类不符; 朝阳二模语法 13 no matter what 为让步状语
从句而非名词性从句; 丰台阅读表达 42/43 技能误标细节理解等。
用法: python3 scripts/tag_english_v957.py [--dry-run]
"""
import collections
import importlib.util
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
spec = importlib.util.spec_from_file_location(
    "v954", os.path.join(ROOT, "scripts", "tag_english_v954.py"))
v954 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(v954)

MIRRORS = ["shared-data", "ios/StudyBot/Resources",
           "android/app/src/main/assets"]
DIRS = ["papers-structured", "mock-papers"]

# ---------------------------------------------------------- 人工篇章表
# (文件名, 板块, 块首题号) -> [话题/体裁标签]; 逐块依据题干核定。
BLOCK_TAGS = {
    # 丰台下
    ("2022-fengtai-english-g2down.json", "完形填空", 1):
        ["社会生活", "人物故事"],
    ("2022-fengtai-english-g2down.json", "阅读理解", 21):
        ["饮食美食", "社会生活"],
    ("2022-fengtai-english-g2down.json", "阅读理解", 25):
        ["社会生活", "志愿者活动"],
    ("2022-fengtai-english-g2down.json", "阅读理解", 29):
        ["科技与创新", "健康医疗"],
    ("2022-fengtai-english-g2down.json", "阅读理解", 32):
        ["科技与创新", "心理情感"],
    ("2022-fengtai-english-g2down.json", "七选五", 35):
        ["职业工作", "社会生活"],
    ("2022-fengtai-english-g2down.json", "阅读表达", 40):
        ["社会生活"],
    # 丰台上
    ("2022-fengtai-english-g2up.json", "完形填空", 1):
        ["心理情感", "人物故事"],
    ("2022-fengtai-english-g2up.json", "阅读理解", 21):
        ["旅行探索", "体育运动"],
    ("2022-fengtai-english-g2up.json", "阅读理解", 24):
        ["人物故事", "心理情感"],
    ("2022-fengtai-english-g2up.json", "阅读理解", 28):
        ["科技与创新", "语言学习"],
    ("2022-fengtai-english-g2up.json", "阅读理解", 31):
        ["自然保护", "健康生活"],
    ("2022-fengtai-english-g2up.json", "七选五", 35):
        ["教育学习", "科技与创新"],
    ("2022-fengtai-english-g2up.json", "阅读表达", 40):
        ["教育学习", "人物故事"],
    # 北京各区
    ("2022-tongzhou-english.json", "完形填空", 1):
        ["家庭亲情", "记叙文"],
    ("2022-tongzhou-english.json", "阅读理解", 21):
        ["科技与创新", "健康生活"],
    ("2022-tongzhou-english.json", "阅读理解", 28):
        ["环境保护", "科技与创新"],
    ("2022-tongzhou-english.json", "阅读理解", 31):
        ["健康生活", "科学研究"],
    ("2022-tongzhou-english.json", "阅读表达", 40):
        ["教育学习", "文化艺术"],
    ("2022-mentougou-english.json", "七选五", 35):
        ["科技与创新", "说明文"],
    ("2022-mentougou-english.json", "阅读表达", 40):
        ["健康生活", "心理情感"],
    ("2022-shijingshan-english.json", "阅读表达", 40):
        ["健康生活", "心理情感"],
    ("2023-shijingshan-english-g2down.json", "阅读表达", 40):
        ["健康生活", "社会生活"],
    ("2023-xicheng-english2.json", "阅读表达", 40):
        ["心理情感", "健康生活"],
    ("2024-chaoyang-english2.json", "完形填空", 1):
        ["人物故事", "记叙文", "社会生活"],
    ("2024-chaoyang-english2.json", "阅读理解", 24):
        ["健康医疗", "社会生活"],
    ("2024-chaoyang-english2.json", "阅读理解", 31):
        ["科技与创新", "科学研究"],
    ("2024-chaoyang-english2.json", "阅读表达", 40):
        ["心理情感", "社会生活"],
    ("2024-ligongfu-english-g2.json", "阅读表达", 45):
        ["教育学习", "记叙文"],
    ("2024-xicheng-english2.json", "完形填空", 1):
        ["科技与创新", "职业工作"],
    ("2024-xicheng-english2.json", "七选五", 35):
        ["语言学习", "说明文"],
    ("2024-xicheng-english2.json", "阅读表达", 40):
        ["人物故事", "家庭亲情"],
    ("2026-fangshan-english-g2.json", "阅读表达", 40):
        ["心理情感", "社会生活"],
    ("2023-hd2-english.json", "完形填空", 1):
        ["家庭亲情", "记叙文"],
    # 广州/浙江
    ("2025-guangzhou-english.json", "七选五", 36):
        ["健康生活", "教育学习"],
    ("2025-guangzhou-english.json", "完形填空", 41):
        ["社会生活", "记叙文", "心理情感"],
    ("2026-guangzhou-english.json", "七选五", 36):
        ["语言学习", "教育学习"],
    ("2026-guangzhou-english.json", "完形填空", 41):
        ["健康生活", "心理情感"],
    ("2024-zhejiang1-english.json", "阅读理解", 8):
        ["科学研究", "环境保护"],
    ("2024-zhejiang1-english.json", "完形填空", 21):
        ["旅行探索", "记叙文", "语言学习"],
    # 全国卷完形/七选五/阅读
    ("2022-jia-english.json", "完形填空", 21):
        ["动物自然", "家庭亲情", "记叙文"],
    ("2022-newgaokao1-english.json", "完形填空", 21):
        ["旅行探索", "家庭亲情", "记叙文"],
    ("2022-newgaokao2-english.json", "完形填空", 41):
        ["旅行探索", "动物自然", "记叙文"],
    ("2023-newgaokao1-english.json", "七选五", 36):
        ["心理情感", "说明文"],
    ("2023-newgaokao1-english.json", "完形填空", 41):
        ["体育运动", "记叙文", "社会生活"],
    ("2023-newgaokao2-english.json", "完形填空", 41):
        ["动物自然", "记叙文", "社会生活"],
    ("2024-newgaokao1-english.json", "七选五", 36):
        ["语言学习", "说明文"],
    ("2024-newgaokao1-english.json", "完形填空", 41):
        ["体育运动", "记叙文"],
    ("2024-newgaokao2-english.json", "七选五", 16):
        ["旅行探索", "说明文"],
    ("2024-newgaokao2-english.json", "完形填空", 21):
        ["旅行探索", "语言学习", "记叙文"],
    ("2025-newgaokao1-english.json", "七选五", 36):
        ["社会生活", "人物故事"],
    ("2025-newgaokao1-english.json", "完形填空", 41):
        ["环境保护", "家庭亲情", "记叙文"],
    ("2025-newgaokao2-english.json", "完形填空", 21):
        ["健康生活", "体育运动", "记叙文"],
    ("2026-newgaokao1-english.json", "完形填空", 41):
        ["校园生活", "心理情感", "记叙文"],
    ("2026-newgaokao2-english.json", "阅读理解", 24):
        ["文化艺术", "社会生活"],
    ("2026-newgaokao2-english.json", "七选五", 36):
        ["家庭亲情", "教育学习"],
    ("2026-newgaokao2-english.json", "完形填空", 41):
        ["教育学习", "人物故事", "记叙文"],
}

# 逐题人工修正/补打: id -> (删除标签, 新增标签)
MANUAL = {
    # 东城/通州完形词类误打 (选项词类逐题核过)
    "mock-2022-dongcheng-english-2": (["动词辨析"], ["名词辨析"]),
    "mock-2022-dongcheng-english-3": (["动词辨析"], ["名词辨析"]),
    "mock-2022-dongcheng-english-10": (["名词辨析"], ["动词辨析"]),
    "mock-2022-tongzhou-english-1": (["动词辨析"], ["名词辨析"]),
    # 朝阳二模语法13: no matter what age 让步状语从句
    "mock-2024-chaoyang-english2-13":
        (["名词性从句", "主语从句"], ["状语从句", "让步状语从句"]),
    # 丰台阅读技能核定
    "mock-2022-fengtai-english-g2down-28":
        (["主旨大意"], ["写作目的"]),
    "mock-2022-fengtai-english-g2up-29": ([], ["举例说明"]),
    "mock-2022-fengtai-english-g2up-30":
        (["态度判断"], ["观点态度"]),
    "mock-2022-fengtai-english-g2up-34": ([], ["主旨大意"]),
    "mock-2022-tongzhou-english-23":
        (["细节理解"], ["体裁判断"]),
    # 现有功能标签与解析不符 (逐题核过)
    "2023-newgaokao2-english-60":
        (["动名词作宾语"], ["现在分词作定语"]),
    "2024-newgaokao1-english-57":
        (["名词作宾语"], ["形容词作定语"]),
    "2024-newgaokao1-english-56":
        (["非谓语动词", "现在分词作状语"], ["词性转换", "名词作定语"]),
    "mock-2026-guangzhou-english-42":
        (["形容词辨析"], ["名词辨析"]),
    "2023-newgaokao1-english-53":
        (["名词辨析"], ["动词辨析"]),
    "2022-jia-english-q29":
        (["形容词辨析"], ["副词辨析"]),
    # 完形词类全量审计修正 (178 题逐题核选项词类)
    "mock-2024-chaoyang-english2-9": (["动词辨析"], ["形容词辨析"]),
    "mock-2026-guangzhou-english-55": (["动词辨析"], ["名词辨析"]),
    "2022-jia-english-q35": (["动词辨析"], ["副词辨析"]),
    "2022-newgaokao2-english-51": (["形容词辨析"], ["名词辨析"]),
    "2022-newgaokao2-english-52": (["动词辨析"], ["名词辨析"]),
    "2023-newgaokao1-english-42": (["形容词辨析"], ["名词辨析"]),
    "2023-newgaokao1-english-51": (["动词辨析"], ["形容词辨析"]),
    "2023-newgaokao1-english-52": (["形容词辨析"], ["名词辨析"]),
    "2023-newgaokao2-english-47": (["动词辨析"], ["形容词辨析"]),
    "2024-ZJ1-ENG-23": (["名词辨析"], ["形容词辨析"]),
    "2024-ZJ1-ENG-28": (["形容词辨析"], ["动词辨析"]),
    "2024-ZJ1-ENG-29": (["动词辨析"], ["名词辨析"]),
    "2024-ZJ1-ENG-32": (["动词辨析"], ["形容词辨析"]),
    "2025-newgaokao1-english-46": (["动词辨析"], ["名词辨析"]),
    "2025-newgaokao1-english-49": (["动词辨析"], ["形容词辨析"]),
    "2025-newgaokao1-english-50": (["形容词辨析"], ["名词辨析"]),
    "2025-newgaokao1-english-54": (["动词辨析"], ["名词辨析"]),
    "2026-newgaokao2-english-48": (["动词辨析"], ["形容词辨析"]),
    "mock-2025-guangzhou-english-44": (["动词辨析"], ["形容词辨析"]),
    # 语法功能误打修正 (抽查逐题核)
    "2026-newgaokao1-english-59":
        (["非谓语动词", "过去分词作定语", "过去分词"],
         ["时态语态", "一般过去时", "主谓一致", "主动语态"]),
    "2025-newgaokao2-english-45":
        (["时态语态", "一般过去时", "主动语态"],
         ["非谓语动词", "过去分词作定语", "过去分词"]),
    "mock-2022-dongcheng-english-20":
        (["不定式作目的状语"], ["不定式作主语", "形式主语"]),
    "2024-newgaokao2-english-46": (["记叙文"], []),
    # 介词/代词等逐题核定 (搭配/功能有题干证据者)
    "mock-2022-dongcheng-english-13": ([], ["固定搭配"]),
    "mock-2022-mentougou-english-15": ([], ["伴随介词"]),
    "mock-2022-tongzhou-english-20": ([], ["时间介词"]),
    "2023-HD2-MOCK-ENG-14": ([], ["介词短语"]),
    "2023-HD2-MOCK-ENG-17": ([], ["固定搭配"]),
    "mock-2023-xicheng-english2-11": ([], ["方向介词"]),
    "mock-2024-chaoyang-english2-20": ([], ["限制性定语从句"]),
    "mock-2024-xicheng-english2-15": ([], ["时间介词"]),
    "mock-2025-guangzhou-english-63": ([], ["固定搭配"]),
    "mock-2026-fangshan-english-g2-14": ([], ["反身代词作宾语"]),
    "2022-jia-english-49": ([], ["方向介词"]),
    "2022-newgaokao1-english-38":
        (["定语从句", "关系词选择", "限制性定语从句"],
         ["时态语态", "一般过去时", "主谓一致", "主动语态"]),
    "2022-newgaokao1-english-41": ([], ["并列结构"]),
    "2022-newgaokao2-english-64": ([], ["名词运用", "所有格形式"]),
    "2023-newgaokao2-english-58": ([], ["介词宾语"]),
    "2024-newgaokao2-english-39": ([], ["固定搭配"]),
    "2024-zhejiang1-english-45": ([], ["不定代词"]),
    "2025-newgaokao1-english-62": ([], ["差额介词"]),
    "2025-newgaokao2-english-38": ([], ["固定搭配"]),
    "2025-newgaokao2-english-40": ([], ["宾语补足语"]),
    "2026-newgaokao1-english-61": ([], ["固定搭配"]),
    "2026-newgaokao2-english-63": ([], ["固定搭配"]),
    # 听力逐题 (场景/技能)
    "2026-DL8-MOCK-ENG-01":
        ([], ["日常对话", "体育运动", "心理情感"]),
    "2026-Z20-MOCK-ENG-07":
        ([], ["日常对话", "计划打算", "社会交往"]),
    "2023-newgaokao1-english-15":
        ([], ["日常对话", "体育运动", "校园生活"]),
    "2023-newgaokao1-english-16":
        ([], ["日常对话", "体育运动", "身份关系判断"]),
    "2023-newgaokao2-english-15":
        ([], ["日常对话", "体育运动", "校园生活"]),
    "2023-newgaokao2-english-16":
        ([], ["日常对话", "体育运动", "身份关系判断"]),
    "2024-newgaokao2-english-48":
        ([], ["日常对话", "休闲娱乐", "购物消费"]),
    # 写作逐题
    "mock-2026-guangzhou-english-66":
        ([], ["回信", "环境保护", "传统文化"]),
    "mock-2026-guangzhou-mingxiao-english-46":
        ([], ["观点表达", "语言学习", "议论文"]),
    "2022-newgaokao1-english-46":
        ([], ["邀请信", "校园生活", "语言学习"]),
    "2022-newgaokao2-english-66":
        ([], ["邀请信", "校园生活", "语言学习"]),
    "2024-newgaokao1-english-66":
        ([], ["文化艺术", "校园生活", "记叙文"]),
    "2024-newgaokao2-english-46":
        ([], ["文化艺术", "校园生活", "记叙文"]),
    "mock-2022-fengtai-english-g2down-44":
        (["写作", "应用文"],
         ["应用文写作", "书面表达", "邮件", "校园生活"]),
    "mock-2022-fengtai-english-g2up-44":
        (["写作", "应用文"],
         ["应用文写作", "书面表达", "邮件", "科技与创新", "观点表达"]),
    # 语音辨析逐题
    "mock-2024-niulanshan-english-g2-1":
        (["词汇与语法"], ["元音发音", "语言学习"]),
    "mock-2024-niulanshan-english-g2-2":
        (["词汇与语法"], ["辅音发音", "语言学习"]),
    "mock-2024-niulanshan-english-g2-3":
        (["词汇与语法"], ["元音发音", "语言学习"]),
    "mock-2024-niulanshan-english-g2-4":
        (["词汇与语法"], ["字母组合发音", "语言学习"]),
    "mock-2024-niulanshan-english-g2-5":
        (["词汇与语法"], ["重音辨析", "语言学习"]),
}

TOPIC_LIKE = set(v954.TOPICS) | {
    "传统文化", "校园生活", "成长叙事", "人生感悟", "自然保护",
    "科学研究", "社区互助", "友谊与成长", "数字化生活", "健康医疗",
    "志愿者活动", "独立与合作", "语言学习", "工作职业"}
GENRES = {"记叙文", "说明文", "议论文", "应用文", "书评", "人物访谈",
          "人物传记", "科普说明文"}
NORMALIZE = {"词形转换": "词性转换", "时态": "时态语态",
             "态度判断": "观点态度", "词形变化": "词性转换"}


def section_of(q):
    return v954.section_of(q)


def runs(questions):
    out = []
    for q in questions:
        sec = section_of(q)
        if out and out[-1][0] == sec:
            out[-1][1].append(q)
        else:
            out.append((sec, [q]))
    return out


def reading_blocks(qs):
    def letter(q):
        m = re.search(r"短文\s*([A-D])", q.get("stem") or "")
        return m.group(1) if m else None
    letters = [letter(q) for q in qs]
    if sum(1 for x in letters if x) >= len(qs) * 0.6:
        blocks = []
        for q, lt in zip(qs, letters):
            if blocks and blocks[-1][0] == lt:
                blocks[-1][1].append(q)
            else:
                blocks.append((lt, [q]))
        return [b for _, b in blocks]
    if sum(1 for q in qs if len(q.get("stem") or "") > 220) \
            >= len(qs) * 0.6:
        blocks = []
        for q in qs:
            k = v954.stem_key(q.get("stem"))
            if blocks and v954.stem_key(blocks[-1][0].get("stem")) == k:
                blocks[-1].append(q)
            else:
                blocks.append([q])
        return blocks
    if len(qs) in v954.BLOCKS:
        blocks, i = [], 0
        for n in v954.BLOCKS[len(qs)]:
            blocks.append(qs[i:i + n])
            i += n
        return blocks
    return [qs]


def answer_word(q):
    return str(q.get("answer") or "").strip().lower().split("/")[0].strip()


def grammar_extra(q, tags):
    """按答案形式+解析补语法细化子点 (只加有证据者)。"""
    add = []
    ans = answer_word(q)
    words = ans.split()
    analysis = q.get("analysis") or ""
    stem = q.get("stem") or ""
    der = v954.grammar_tags(q)
    # 派生子点: 仅当派生语法点与现有标签一致
    if der and der[0] in tags:
        for t in der[1:]:
            if t == "被动语态" and not (
                    len(words) >= 2 and words[-1] != "been"
                    and v954.is_participle(words[-1])
                    and (words[0] in v954.BE_FORMS
                         or (words[0] in ("have", "has", "had")
                             and "been" in words and len(words) >= 3))):
                continue  # has/had been 是完成时 be, 非被动
            if t not in ("词形变化", "关系词选择", "引导词选择",
                         "动词时态", "情态动词用法"):
                add.append(t)
    if "定语从句" in tags:
        rel = {"which": "关系代词which", "who": "关系代词who",
               "whom": "关系代词whom", "whose": "关系代词whose",
               "that": "关系代词that", "where": "关系副词where",
               "when": "关系副词when", "why": "关系副词why"}
        if ans in rel:
            add.append(rel[ans])
        if "非限制性" in analysis:
            add.append("非限制性定语从句")
        elif "限制性" in analysis:
            add.append("限制性定语从句")
    if "名词性从句" in tags:
        for sub in ("宾语从句", "表语从句", "主语从句", "同位语从句"):
            if sub in analysis:
                add.append(sub)
    if "状语从句" in tags or "状语从句省略" in tags:
        add.append("状语从句")
        kind = {"because": "原因状语从句", "since": "原因状语从句",
                "although": "让步状语从句", "though": "让步状语从句",
                "if": "条件状语从句", "unless": "条件状语从句",
                "when": "时间状语从句", "while": "时间状语从句",
                "before": "时间状语从句", "after": "时间状语从句",
                "until": "时间状语从句"}
        if ans in kind:
            add.append(kind[ans])
        if "时间状语从句" in analysis:
            add.append("时间状语从句")
        if "省略" in analysis:
            add.append("状语从句省略")
            add.append("非谓语动词")
    if "时态语态" in tags or "被动语态" in tags:
        if len(words) >= 2 and words[0] in v954.BE_FORMS \
                and v954.is_participle(words[-1]) \
                and words[-1] != "been":
            add.append("被动语态")
            add.append({"am": "一般现在时", "is": "一般现在时",
                        "are": "一般现在时", "was": "一般过去时",
                        "were": "一般过去时"}.get(words[0], ""))
        if words and words[0] in ("have", "has") and "been" in words \
                and len(words) >= 3 and words[-1] != "been":
            add += ["被动语态", "现在完成时"]
        if words and words[0] == "had" and "been" in words \
                and len(words) >= 3 and words[-1] != "been":
            add += ["被动语态", "过去完成时"]
        form_ok = {
            "现在完成时": bool(words) and words[0] in ("have", "has"),
            "过去完成时": bool(words) and words[0] == "had",
            "现在进行时": bool(words) and words[0] in
                ("am", "is", "are") and words[-1].endswith("ing"),
            "过去进行时": bool(words) and words[0] in
                ("was", "were") and words[-1].endswith("ing"),
            "被动语态": "被动语态" in add or "被动" in analysis
                and bool(words) and words[0] in v954.BE_FORMS
                and v954.is_participle(words[-1]),
        }
        for tense in ("一般过去时", "一般现在时", "现在完成时",
                      "过去完成时", "现在进行时", "过去进行时",
                      "一般将来时", "过去将来时", "被动语态",
                      "主谓一致"):
            if tense in analysis and form_ok.get(tense, True):
                add.append(tense)
    if "非谓语动词" in tags or "不定式" in tags or "动名词" in tags:
        add.append("非谓语动词")
        for sub in ("不定式作目的状语", "不定式作宾语", "不定式作定语",
                    "不定式作主语", "不定式作表语", "不定式被动式",
                    "动名词作宾语", "动名词作主语", "现在分词作状语",
                    "现在分词作定语", "过去分词作定语", "过去分词作状语",
                    "过去分词作表语"):
            if sub in analysis:
                add.append(sub)
        if ans.startswith("to "):
            if not any(t.startswith("不定式作") for t in tags + add):
                add.append("不定式作目的状语"
                           if der and "不定式作目的状语" in der
                           else "不定式")
        if ans.endswith("ing") and "动名词" in analysis:
            add.append("动名词作宾语" if "宾语" in analysis
                       or "介词" in analysis else "动名词")
    if "词性转换" in tags:
        for sub in ("形容词作定语", "形容词作表语", "形容词作宾补",
                    "形容词作状语", "副词作状语", "名词作宾语",
                    "名词作主语", "名词作定语", "否定前缀"):
            if sub in analysis:
                add.append(sub)
        if "修饰" in analysis and ans.endswith("ing"):
            add.append("形容词作定语")
        if ans.endswith("ly") and "副词" in analysis:
            add.append("副词作状语")
    if "形容词最高级" in tags or "形容词比较级" in tags:
        add.append("比较等级")
    if "名词单复数" in tags:
        add.append("可数名词复数")
    if "冠词" in tags:
        if ans in ("a", "an"):
            add.append("不定冠词")
        elif ans == "the":
            add.append("定冠词")
    if "代词" in tags:
        if ans in ("its", "their", "his", "her", "my", "our", "your"):
            add.append("形容词性物主代词")
        if ans.endswith("self") or ans.endswith("selves"):
            add.append("反身代词")
        if ans in ("mine", "yours", "hers", "ours", "theirs"):
            add.append("名词性物主代词")
    if "连词" in tags:
        kind = {"but": "转折连词", "yet": "转折连词", "and": "并列连词",
                "or": "选择连词", "so": "因果连词", "nor": "并列连词"}
        if ans in kind:
            add += ["并列连词", kind[ans]]
        if "转折" in analysis:
            add.append("转折连词")
    if "介词" in tags and "搭配" in analysis:
        add.append("固定搭配")
    if "主谓一致" in tags:
        add.append("时态语态")
    joined = tags + add
    if "名词性从句" in tags and ans in ("what", "how", "whether",
                                         "that", "why", "when", "where"):
        add.append("引导词" + ans)
    if "状语从句" in tags and ans in ("when", "because", "although",
                                       "if", "while", "since", "until"):
        add.append("引导词" + ans)
    if "定语从句" in tags and not any(
            "限制性定语从句" in t for t in joined):
        # 空格前紧邻逗号 -> 非限制性; 先行词紧邻空格 -> 限制性
        if re.search(r",\s*_{2,}\s*\d*\s*_{0,}", stem) or \
                re.search(r",\s*" + str(q.get("no")) + r"\b", stem):
            add.append("非限制性定语从句")
        elif re.search(r"[A-Za-z]+\s+_{2,}\s*\d*\s*_{0,}\s+"
                       r"[A-Za-z]+", stem):
            add.append("限制性定语从句")
    if "时态语态" in tags:
        if any("完成时" in t for t in joined):
            add.append("完成时")
        if any("进行时" in t for t in joined):
            add.append("进行时")
        if "被动语态" not in joined:
            add.append("主动语态")
    if "冠词" in tags:
        if ans in ("a", "an"):
            add.append("泛指")
        elif ans == "the":
            add.append("特指")
    if "名词单复数" in tags:
        add.append("名词运用")
        if ans in ("feet", "teeth", "children", "men", "women",
                   "lives", "leaves", "knives", "people"):
            add.append("不规则复数")
        elif ans.endswith("ies"):
            add.append("规则复数")
    if ("形容词比较级" in tags or "形容词最高级" in tags):
        add.append("形容词运用")
        if " than " in stem.lower():
            add.append("than结构")
    return [t for t in add if t]


def cloze_extra(q, tags):
    add = []
    analysis = q.get("analysis") or ""
    options = v954.opts_of(q)
    # 解析明示词类 (丰台通用「词汇辨析」逐题替换)
    m = re.search(r"(动词短语|动词|名词|形容词|副词|连词|介词|代词)辨析",
                  analysis)
    if m:
        cls = "短语" if m.group(1) == "动词短语" else m.group(1)
        add.append(cls + "辨析")
        if cls == "短语":
            add.append("固定搭配")
    if options and all(" " in o for o in options):
        add += ["短语辨析", "固定搭配"]
    if "固定搭配" in analysis or "短语" in analysis:
        if any(" " in o for o in options):
            add.append("固定搭配")
    if "语境推断" not in tags and "固定搭配" not in tags:
        add.append("语境推断")
    return add


def seven_extra(q, tags):
    add = ["语篇衔接"]
    options = v954.opts_of(q)
    if options and sum(1 for o in options
                       if len(o.split()) <= 6) >= 5:
        add.append("小标题选择")
    ans = str(q.get("answer") or "").strip().upper()
    idx = ord(ans[0]) - 65 if ans and ans[0].isalpha() else -1
    if 0 <= idx < len(options):
        sent = options[idx]
        if re.match(r"(However|But|Yet|Nevertheless|On the other hand)\b",
                    sent):
            add.append("转折衔接")
        elif re.match(r"(Therefore|Thus|So|As a result|Consequently)\b",
                      sent):
            add.append("因果衔接")
        elif re.match(r"(Besides|Moreover|Furthermore|In addition|Also)\b",
                      sent):
            add.append("递进衔接")
        elif re.match(r"For example\b", sent):
            add.append("举例说明")
    return add


def expression_extra(q, tags):
    """阅读表达技能核定: 返回 (删除, 新增)。"""
    stem_tail = (q.get("stem") or "")[-320:]
    remove, add = [], []
    if re.search(r"which part is false|decide which part", stem_tail, re.I):
        if "细节理解" in tags:
            remove.append("细节理解")
        add += ["判断纠错", "推理判断"]
    elif re.search(r"in your (daily )?life|would you|what will you|"
                   r"what lesson can you|what major will you|"
                   r"what else could you|describe one of your|"
                   r"which season can cheer you", stem_tail, re.I):
        if "细节理解" in tags:
            remove.append("细节理解")
        add += ["开放表达", "观点表达"]
    elif "开放表达" in tags:
        add.append("观点表达")
    elif "判断纠错" in tags:
        add.append("推理判断")
    elif "细节理解" in tags:
        add.append("信息整合")
    if "写作" in tags:
        remove.append("写作")
    return remove, add


def refine(q, block_tags):
    tags = [NORMALIZE.get(t, t) for t in (q.get("tags") or [])]
    sec = section_of(q)
    remove, add = [], []
    if q["id"] in MANUAL:
        r, a = MANUAL[q["id"]]
        remove += r
        add += a
    if sec == "完形填空":
        add += cloze_extra(q, tags)
        if "词汇辨析" in tags and any(t.endswith("辨析") and t != "词汇辨析"
                                      for t in add):
            remove.append("词汇辨析")
    elif sec == "语法填空":
        add += grammar_extra(q, tags)
        # 通用子标签归一删除 (已有更细者时)
        for generic, fine in (("形容词", "形容词作"), ("副词", "副词作"),
                              ("关系代词", "关系代词"), ("关系副词", "关系副词"),
                              ("物主代词", "物主代词")):
            if generic in tags and any(
                    t.startswith(fine) and t != generic
                    for t in tags + add):
                remove.append(generic)
    elif sec == "七选五":
        add += seven_extra(q, tags)
    elif sec == "阅读表达":
        r, a = expression_extra(q, tags)
        remove += r
        add += a
    elif sec == "单词填空":
        analysis = q.get("analysis") or ""
        ans = answer_word(q)
        if "搭配" in analysis or re.search(
                r"(have access to|be desperate to|be responsible for)",
                analysis):
            add.append("固定搭配")
        add += {"access": ["教育学习"], "demanding": ["教育学习"],
                "improve": ["教育学习"],
                "distracted": ["心理情感", "科技与创新"],
                "desperate": ["心理情感", "科技与创新"],
                "responsible": ["校园生活"],
                "engagement": ["校园生活"]}.get(ans, [])
        if ans in ("access", "engagement"):
            add.append("名词运用")
        elif ans in ("demanding", "distracted", "desperate",
                     "responsible"):
            add.append("形容词运用")
        elif ans == "improve":
            add.append("动词运用")
    add += block_tags
    if sec == "语法填空":
        # 同一形式的功能标签只保留一个: 解析明示 > 现有 > 派生
        analysis = q.get("analysis") or ""
        for form in ("不定式", "动名词", "现在分词", "过去分词",
                     "形容词", "副词", "名词"):
            funcs = [t for t in tags + add
                     if t.startswith(form + "作")]
            if len(set(funcs)) > 1:
                keep = next((t for t in funcs if t in analysis),
                            next((t for t in funcs if t in tags),
                                 funcs[0]))
                remove += [t for t in set(funcs) if t != keep]
    if sec == "语法填空":
        final = [t for t in tags + add if t not in remove]
        for form in ("过去分词", "现在分词", "不定式", "动名词"):
            if any(t.startswith(form + "作") for t in final):
                add.append(form)
        for form in ("形容词", "副词", "名词"):
            if any(t.startswith(form + "作") for t in final):
                add.append(form + "运用")
    out = []
    for t in tags + add:
        if t and t not in remove and t not in out:
            out.append(t)
    return out


def baseline_tags():
    """origin/main 基线 tags (范围判定与派生输入, 保证幂等重跑)。"""
    paths = []
    for d in DIRS:
        path = os.path.join(ROOT, "shared-data", d)
        for fn in sorted(os.listdir(path)):
            if fn.endswith(".json") and not fn.endswith("index.json"):
                paths.append(f"shared-data/{d}/{fn}")
    proc = subprocess.run(
        ["git", "-C", ROOT, "cat-file", "--batch"],
        input=("\n".join(f"origin/main:{p}" for p in paths)
               + "\n").encode(), capture_output=True)
    out, pos, base = proc.stdout, 0, {}
    for pth in paths:
        nl = out.index(b"\n", pos)
        header = out[pos:nl].decode()
        pos = nl + 1
        parts = header.split(" ")
        if len(parts) < 3 or parts[1] == "missing":
            continue
        size = int(parts[2])
        data = json.loads(out[pos:pos + size])
        pos += size + 1
        if data.get("paper", {}).get("subject") != "英语":
            continue
        for q in data.get("questions", []):
            base[q["id"]] = q.get("tags") or []
    return base


def main():
    dry = "--dry-run" in sys.argv
    base = baseline_tags()
    stats = collections.Counter()
    examples = []
    for d in DIRS:
        path = os.path.join(ROOT, "shared-data", d)
        for fn in sorted(os.listdir(path)):
            if not fn.endswith(".json") or fn.endswith("index.json"):
                continue
            data = json.load(open(os.path.join(path, fn),
                                  encoding="utf-8"))
            if data.get("paper", {}).get("subject") != "英语":
                continue
            questions = data["questions"]
            # 块划分与块标签
            block_of = {}
            for sec, run in runs(questions):
                blocks = reading_blocks(run) if sec == "阅读理解" \
                    else [run]
                for block in blocks:
                    key = (fn, sec, block[0]["no"])
                    bt = list(BLOCK_TAGS.get(key, []))
                    if sec != "语法填空":
                        # 兄弟题话题传播: >=3 题且 >=35%
                        cnt = collections.Counter(
                            t for q in block
                            for t in base.get(q["id"], [])
                            if t in TOPIC_LIKE)
                        for t, c in cnt.items():
                            if c >= 3 and c >= len(block) * 0.35 \
                                    and t not in bt:
                                bt.append(t)
                    elif d == "papers-structured":
                        # 语法单篇卷 (全国卷) 兄弟话题 >=5 且 >=50% 才传播;
                        # 北京模拟语法为多短文拼卷, 不整块传播话题
                        cnt = collections.Counter(
                            t for q in block
                            for t in base.get(q["id"], [])
                            if t in TOPIC_LIKE)
                        for t, c in cnt.items():
                            if c >= 5 and c >= len(block) * 0.5 \
                                    and t not in bt:
                                bt.append(t)
                    for q in block:
                        block_of[q["id"]] = bt
            changed_file = False
            for q in questions:
                before = base.get(q["id"], q.get("tags") or [])
                in_scope = len(before) <= 3 or "fengtai" in fn
                stats["n"] += 1
                stats["before"] += len(before)
                if not in_scope:
                    stats["after"] += len(before)
                    continue
                stats["scope"] += 1
                stats["scope_before"] += len(before)
                q_input = dict(q)
                q_input["tags"] = before
                tags = refine(q_input, block_of.get(q["id"], []))
                assert len(tags) == len(set(tags)), (q["id"], tags)
                assert len(tags) >= 3, (q["id"], tags)
                stats["after"] += len(tags)
                stats["scope_after"] += len(tags)
                if tags != before:
                    stats["changed"] += 1
                if tags != (q.get("tags") or []):
                    changed_file = True
                    if True:
                        examples.append((fn, q["no"], before, tags))
                q["tags"] = tags
            if changed_file and not dry:
                v954.write_mirrors(d, fn, data)
    n, s = stats["n"], stats["scope"]
    print(f"英语 {n} 题: 平均 {stats['before']/n:.2f} -> "
          f"{stats['after']/n:.2f} tags/题")
    print(f"范围 {s} 题 (tags<=3 + 丰台86): 平均 "
          f"{stats['scope_before']/s:.2f} -> "
          f"{stats['scope_after']/s:.2f} tags/题, "
          f"改动 {stats['changed']} 题")
    if dry:
        for fn, no, before, tags in examples:
            print(fn, no, before, "->", tags)
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
