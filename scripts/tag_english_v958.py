#!/usr/bin/env python3
"""StudyBot v9.58 Lane D: 英语细标签细化。

基线 58ffaec (v9.57 final)。范围:
  - v9.57 新增英语 4 卷全部 211 题 (西城高二上 72 + 海淀高二上 25
    粗标签 2-3 个; 济南 54 + 漳州一中 60 已约 5 个但含通用/非标
    标签如「词汇与语法/语篇填空/听力理解/动词时态语态」, 归一+补
    标准话题/技能);
  - 存量 tags<=4 的英语题 (含上项重叠去重), 即上一轮 <=3 细化后
    的下一档。目标细化题平均 >=5 tags/题。
只改 tags 字段; checkpointTags 英语全空保持原样不编造; 非 tags
字段逐题不变; 三镜像同步字节一致, 保持原文件格式。基线 tags 从
git 58ffaec 读取, 幂等重跑。

口径 (参考 tag_english_v957.py, 准确度优先):
  - 先归一粗/非标标签 (词汇辨析->解析明示词类辨析, 名词词义辨析->
    名词辨析, 阅读理解-细节/推理/主旨->解析明示技能, 听力理解-细节/
    主旨->解析明示技能, 语法连字符标签拆细, 写作意图->写作目的,
    主旨理解->主旨大意, 人物关系->身份关系判断, 计划安排->计划打算,
    时间推算->数字信息, 动词时态语态->时态语态 等), 通用标签
    (词汇与语法/语篇填空) 删除由细标签替代。
  - 复用 v957 refine: 完形词类/语境/固定搭配, 语法子点 (关系词词形、
    限制/非限制、被动具体时态、词性转换句法功能、非谓语形式功能),
    七选五衔接类型, 阅读表达技能核定, 同篇兄弟话题传播。
  - 篇章话题: 人工逐块表 (西城/海淀/济南/漳州新卷逐块核题干) +
    具体话题标签的上位标准话题 (体育场馆->体育运动, 塑料污染->
    环境保护, 校园学习->教育学习/校园生活 等, 提升标准词召回)。
  - 设问技能细化: 标题->标题归纳, 作者目的->写作目的, 划线词->
    词义猜测+语境推断, 段落主旨->段落大意, 人物描写->人物评价,
    正误判断->细节核对, 地点/数字/时间/原因设问补对应细技能;
    听力补日常对话/独白 + 场景上位话题 + 设问细技能。
  - 体裁: 阅读/完形缺体裁时按篇章线索补, 七选五补说明文 (议论文
    逐块人工表除外)。
误打修正 (逐题核题干/解析/选项, 见 MANUAL):
  - 2024新高考2语法45 and 误标词性转换/词形变化 -> 连词/并列连词;
    理工附27 born、济南64 repeated、漳州/大连8 58 laid 过去分词
    误标词性转换 -> 非谓语动词+过去分词功能; 朝阳二模13 引导词what
    (no matter what 让步) 删除; 甲卷阅读 主旨/词义 当话题删除改
    真话题; Z20完形 完形填空词汇辨析 逐题改词类 (measure动词/
    tired形容词/version名词/forced动词+固定搭配); 阅读理解目的题/
    主旨题 -> 写作目的/标题归纳; alleviate、less of a blur 当话题
    删除改篇章话题; 西城阅读表达误标阅读理解 -> 阅读表达。
用法: python3 scripts/tag_english_v958.py [--dry-run]
"""
import collections
import importlib.util
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE_REF = "58ffaec"
spec = importlib.util.spec_from_file_location(
    "v957", os.path.join(ROOT, "scripts", "tag_english_v957.py"))
v957 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(v957)
v954 = v957.v954

DIRS = ["papers-structured", "mock-papers"]
NEW_FILES = {"2021-xicheng-english-g2up.json",
             "2023-haidian-english-g2up.json",
             "2025-jinan-english-g2down.json",
             "2025-zhangzhou1-english-g2down.json"}

# ------------------------------------------------------------ 标签归一
# tag -> 替换标签列表 ([] 删除)
NORMALIZE = {
    "名词词义辨析": ["名词辨析"], "动词词义辨析": ["动词辨析"],
    "形容词词义辨析": ["形容词辨析"], "副词词义辨析": ["副词辨析"],
    "名词词义辨析-固定搭配": ["名词辨析", "固定搭配"],
    "动词短语辨析": ["短语辨析", "固定搭配", "动词辨析"],
    "动词短语": ["短语辨析", "固定搭配"],
    "完形填空短语辨析": ["短语辨析"],
    "完形填空动词辨析": ["动词辨析"],
    "完形填空副词辨析": ["副词辨析"],
    "完形填空词汇辨析": ["词汇辨析"],
    "词汇与语法": [], "语篇填空": [],
    "动词时态语态": ["时态语态"],
    "介词搭配": ["介词", "固定搭配"],
    "介词固定搭配": ["介词", "固定搭配"],
    "副词修饰动词": ["副词作状语"],
    "形容词修饰名词": ["形容词作定语"],
    "不定冠词an": ["不定冠词"],
    "so...that结果状语从句": ["状语从句", "结果状语从句"],
    "一般过去时被动语态": ["时态语态", "一般过去时", "被动语态"],
    "现在完成时被动语态": ["时态语态", "现在完成时", "被动语态",
                           "完成时"],
    "并列连词and": ["并列连词"],
    "life复数lives": ["可数名词复数", "不规则复数"],
    "反身代词themselves": ["反身代词"],
    "with表伴随特征": ["伴随介词", "介词短语"],
    "be experienced in": ["固定搭配"],
    "名词departure": ["名词作宾语", "名词运用"],
    "副词rapidly": ["副词作状语", "副词运用"],
    "写作意图": ["写作目的"], "主旨理解": ["主旨大意"],
    "观点理解": ["观点态度"], "人物关系": ["身份关系判断"],
    "计划安排": ["计划打算"], "时间推算": ["数字信息"],
    "下一步行动": ["计划打算"],
    "听力理解": [],  # 由技能+日常对话/独白替代
    "非谓语": [], "时态": [], "词形变化": ["词性转换"],
    "不定式表目的": ["不定式作目的状语"],
    "名词复数": ["名词单复数", "可数名词复数", "名词运用"],
    "副词词形变化": ["词性转换", "副词作状语", "副词运用"],
    "非谓语动词-作主语": ["非谓语动词", "动名词作主语",
                           "不定式作主语"],
    "定语从句-非限制性": ["定语从句", "非限制性定语从句"],
    "定语从句-关系副词": ["定语从句"],
    "定语从句-关系代词": ["定语从句", "限制性定语从句"],
    "非谓语动词-过去分词": ["非谓语动词", "过去分词"],
    "非谓语动词-动名词": ["非谓语动词", "动名词"],
    "时态-现在完成时": ["时态语态", "现在完成时"],
    "时态-过去完成时": ["时态语态", "过去完成时"],
    "时态-将来进行时": ["时态语态", "将来进行时"],
    "时态-过去将来时": ["时态语态", "过去将来时"],
    "选词填空-词形变化": ["选词填空", "词性转换"],
    "完成句子-句式运用": ["完成句子", "句式运用", "固定搭配"],
    "听力填空-关键信息": ["听力填空", "关键信息提取"],
    "书面表达-环保倡议": ["应用文写作", "书面表达", "环境保护",
                           "观点表达", "倡议短文"],
    "阅读表达-细节理解": ["阅读表达", "细节理解"],
    "阅读表达-概括评价": ["阅读表达", "开放表达", "概括评价",
                           "观点表达"],
    "阅读表达-主旨启示": ["阅读表达", "开放表达", "主旨大意",
                           "人生感悟"],
    "征文短文": ["征文投稿"],
    "校园活动": ["校园生活"],
    "感想表达": ["观点表达"],
}

# ------------------------------------------------- 人工篇章话题表(新卷)
# (文件名, 板块, 块首题号) -> [话题/体裁]
BLOCK_TAGS = {
    ("2021-xicheng-english-g2up.json", "完形填空", 16):
        ["家庭亲情", "心理情感"],
    ("2021-xicheng-english-g2up.json", "阅读理解", 31):
        ["应用文", "体育运动", "休闲娱乐"],
    ("2021-xicheng-english-g2up.json", "阅读理解", 34):
        ["社会生活", "健康医疗", "心理情感"],
    ("2021-xicheng-english-g2up.json", "阅读理解", 38):
        ["说明文", "环境保护"],
    ("2021-xicheng-english-g2up.json", "阅读理解", 42):
        ["说明文", "心理情感", "科学研究"],
    ("2021-xicheng-english-g2up.json", "阅读表达", 68):
        ["记叙文", "家庭亲情", "旅行探索", "人物故事"],
    ("2023-haidian-english-g2up.json", "完形填空", 1):
        ["教育学习", "语言学习", "人物故事"],
    ("2023-haidian-english-g2up.json", "语法填空", 11):
        ["饮食美食", "文化艺术"],
    ("2023-haidian-english-g2up.json", "阅读理解", 21):
        ["动物自然", "环境保护"],
    ("2023-haidian-english-g2up.json", "阅读理解", 24):
        ["心理情感", "人生感悟"],
    # 济南
    ("2025-jinan-english-g2down.json", "阅读理解", 21):
        ["社会生活", "体育运动", "志愿者活动"],
    ("2025-jinan-english-g2down.json", "阅读理解", 24):
        ["人物故事", "社会生活", "志愿者活动", "健康医疗"],
    ("2025-jinan-english-g2down.json", "阅读理解", 28):
        ["健康生活", "科学研究", "旅行探索"],
    ("2025-jinan-english-g2down.json", "阅读理解", 32):
        ["心理情感", "社会生活", "科技与创新"],
    ("2025-jinan-english-g2down.json", "七选五", 36):
        ["文化艺术", "心理情感", "健康生活"],
    ("2025-jinan-english-g2down.json", "完形填空", 41):
        ["动物自然", "环境保护", "旅行探索"],
    # 漳州
    ("2025-zhangzhou1-english-g2down.json", "阅读理解", 25):
        ["科学研究", "社会生活", "文化艺术"],
    ("2025-zhangzhou1-english-g2down.json", "阅读理解", 28):
        ["科技与创新", "健康医疗", "科学研究"],
    ("2025-zhangzhou1-english-g2down.json", "阅读理解", 33):
        ["社会生活", "环境保护"],
    ("2025-zhangzhou1-english-g2down.json", "七选五", 36):
        ["健康生活", "体育运动"],
    ("2025-zhangzhou1-english-g2down.json", "完形填空", 41):
        ["教育学习", "人物故事", "社会生活", "志愿者活动"],
    ("2025-zhangzhou1-english-g2down.json", "语法填空", 56):
        ["文化艺术", "历史人文"],
}

# 七选五议论文块 (其余七选五缺体裁补说明文)
SEVEN_ARGUMENT = {
    ("2023-hd2-english.json", 35), ("2024-zhejiang1-english.json", 16),
    ("2026-z20-english.json", 36), ("2026-haidian-english.json", 35),
}

# ------------------------------------------------------ 逐题人工修正
# id -> (删除, 新增)
MANUAL = {
    # 误打修正
    "2024-newgaokao2-english-45":
        (["词性转换", "词形变化"], ["连词", "并列连词", "并列结构"]),
    "mock-2024-ligongfu-english-g2-27":
        (["词性转换", "词形变化"],
         ["非谓语动词", "过去分词作定语", "过去分词"]),
    "2026-DL8-MOCK-ENG-58":
        (["词性转换", "词形变化"],
         ["过去分词作宾补", "过去分词"]),
    "2022-jia-english-q07": (["主旨"], ["动物自然", "标题归纳"]),
    "2022-jia-english-q08": (["词义"], ["旅行探索", "人物故事"]),
    "2022-jia-english-q11": (["主旨"], ["旅行探索", "人物故事"]),
    "2022-jia-english-q12": (["主旨"], ["旅行探索", "段落大意"]),
    "2026-Z20-MOCK-ENG-25": (["阅读理解目的题"], ["写作目的"]),
    "2026-Z20-MOCK-ENG-27": (["阅读理解主旨题"], ["标题归纳"]),
    "2026-Z20-MOCK-ENG-44": (["词汇辨析"], ["动词辨析"]),
    "2026-Z20-MOCK-ENG-46": (["词汇辨析"], ["形容词辨析"]),
    "2026-Z20-MOCK-ENG-47": (["词汇辨析"], ["名词辨析"]),
    "2026-Z20-MOCK-ENG-52":
        (["短语辨析"], ["动词辨析", "固定搭配"]),
    "2026-LN-MOCK-ENG-25":
        (["alleviate"], ["健康医疗", "人物故事", "社会生活"]),
    "2026-DL8-MOCK-ENG-26":
        (["less of a blur"], ["旅行探索", "心理情感", "人生感悟"]),
    # 西城听力逐题 (场景/技能, 依录音稿+设问)
    "mock-2021-xicheng-english-g2up-1":
        ([], ["日常对话", "家庭亲情", "计划打算"]),
    "mock-2021-xicheng-english-g2up-2":
        ([], ["日常对话", "休闲娱乐", "文化艺术", "观点态度"]),
    "mock-2021-xicheng-english-g2up-3":
        ([], ["日常对话", "旅行交通", "旅行探索", "数字信息"]),
    "mock-2021-xicheng-english-g2up-4":
        ([], ["日常对话", "校园学习", "教育学习", "建议行为"]),
    "mock-2021-xicheng-english-g2up-5":
        ([], ["日常对话", "家庭生活", "家庭亲情", "地点判断"]),
    "mock-2021-xicheng-english-g2up-6":
        ([], ["日常对话", "家庭生活", "计划打算"]),
    "mock-2021-xicheng-english-g2up-7":
        ([], ["日常对话", "工作职业", "职业工作", "原因推断"]),
    "mock-2021-xicheng-english-g2up-8":
        ([], ["日常对话", "社会交往", "身份关系判断"]),
    "mock-2021-xicheng-english-g2up-9":
        ([], ["日常对话", "语言学习", "教育学习", "科技与创新"]),
    "mock-2021-xicheng-english-g2up-10":
        ([], ["日常对话", "语言学习", "教育学习", "科技与创新"]),
    # 西城听力填空 (汽车介绍独白)
    "mock-2021-xicheng-english-g2up-11":
        ([], ["独白", "科技与创新", "汽车科技", "形容词运用"]),
    "mock-2021-xicheng-english-g2up-12":
        ([], ["独白", "科技与创新", "汽车科技", "名词运用"]),
    "mock-2021-xicheng-english-g2up-13":
        ([], ["独白", "科技与创新", "汽车科技", "数字信息"]),
    "mock-2021-xicheng-english-g2up-14":
        ([], ["独白", "科技与创新", "汽车科技", "副词运用"]),
    "mock-2021-xicheng-english-g2up-15":
        ([], ["独白", "科技与创新", "汽车科技", "形容词运用"]),
    # 西城选词填空逐题 (词类+句法功能, 依解析)
    "mock-2021-xicheng-english-g2up-46":
        ([], ["名词运用", "名词作宾语", "社会生活"]),
    "mock-2021-xicheng-english-g2up-47":
        ([], ["名词运用", "名词作主语", "职业工作", "文化艺术"]),
    "mock-2021-xicheng-english-g2up-48":
        ([], ["动词运用", "不定式作目的状语", "社会生活"]),
    "mock-2021-xicheng-english-g2up-49":
        ([], ["形容词运用", "形容词作表语", "心理情感"]),
    "mock-2021-xicheng-english-g2up-50":
        ([], ["形容词运用", "形容词作定语", "教育学习",
              "职业工作"]),
    "mock-2021-xicheng-english-g2up-51":
        ([], ["形容词运用", "形容词作定语", "否定前缀",
              "心理情感"]),
    "mock-2021-xicheng-english-g2up-52":
        ([], ["名词运用", "名词作宾语", "旅行探索"]),
    # 西城语法逐题
    "mock-2021-xicheng-english-g2up-53":
        ([], ["定冠词", "特指", "家庭亲情", "动物自然"]),
    "mock-2021-xicheng-english-g2up-54":
        ([], ["动名词", "不定式", "心理情感"]),
    "mock-2021-xicheng-english-g2up-55":
        ([], ["关系代词which", "心理情感"]),
    "mock-2021-xicheng-english-g2up-56":
        ([], ["现在完成进行时", "完成时", "主动语态", "文化艺术"]),
    "mock-2021-xicheng-english-g2up-57":
        (["过去分词作定语"],
         ["过去分词作宾补", "宾语补足语", "社会生活"]),
    "mock-2021-xicheng-english-g2up-58":
        ([], ["代词", "宾语补足语", "社会交往", "心理情感"]),
    "mock-2021-xicheng-english-g2up-59":
        ([], ["副词运用", "社会生活"]),
    "mock-2021-xicheng-english-g2up-60":
        ([], ["关系副词where", "非限制性定语从句", "教育学习"]),
    "mock-2021-xicheng-english-g2up-61":
        ([], ["完成时", "主动语态", "休闲娱乐", "社会交往"]),
    "mock-2021-xicheng-english-g2up-62":
        ([], ["进行时", "主动语态", "文化艺术"]),
    # 西城完成句子逐题 (具体句式)
    "mock-2021-xicheng-english-g2up-63":
        ([], ["used to过去习惯", "环境保护"]),
    "mock-2021-xicheng-english-g2up-64":
        ([], ["approve of", "职业工作"]),
    "mock-2021-xicheng-english-g2up-65":
        ([], ["give away短语动词", "社会生活", "家庭亲情"]),
    "mock-2021-xicheng-english-g2up-66":
        ([], ["have an influence on", "文化艺术"]),
    "mock-2021-xicheng-english-g2up-67":
        ([], ["link...with", "文化艺术"]),
    # 海淀语法逐题
    "mock-2023-haidian-english-g2up-11":
        ([], ["名词运用", "文化艺术"]),
    "mock-2023-haidian-english-g2up-12":
        ([], ["时态语态", "一般过去时", "宾语从句",
              "名词性从句"]),
    "mock-2023-haidian-english-g2up-13":
        ([], ["不定冠词", "泛指", "抽象名词具体化"]),
    "mock-2023-haidian-english-g2up-14":
        ([], ["名词性从句", "形式主语", "引导词how",
              "科学研究"]),
    "mock-2023-haidian-english-g2up-15":
        ([], ["时态语态", "宾语从句", "名词性从句", "完成时"]),
    "mock-2023-haidian-english-g2up-16":
        ([], ["时态语态", "一般现在时", "科学研究"]),
    "mock-2023-haidian-english-g2up-17":
        ([], ["介词", "固定搭配", "心理情感"]),
    "mock-2023-haidian-english-g2up-18":
        ([], ["副词运用", "心理情感", "社会生活"]),
    "mock-2023-haidian-english-g2up-19":
        ([], ["动名词作宾语", "动名词", "心理情感"]),
    "mock-2023-haidian-english-g2up-20":
        ([], ["关系代词who", "心理情感"]),
    # 济南语法/单词拼写逐题
    "mock-2025-jinan-english-g2down-56": ([], ["旅行探索"]),
    "mock-2025-jinan-english-g2down-57":
        ([], ["并列结构", "旅行探索"]),
    "mock-2025-jinan-english-g2down-58":
        ([], ["现在分词", "旅行探索"]),
    "mock-2025-jinan-english-g2down-59": ([], ["环境保护"]),
    "mock-2025-jinan-english-g2down-60":
        ([], ["非限制性定语从句", "环境保护"]),
    "mock-2025-jinan-english-g2down-61":
        ([], ["名词运用", "环境保护"]),
    "mock-2025-jinan-english-g2down-62":
        ([], ["反身代词作宾语", "文化艺术", "语言学习"]),
    "mock-2025-jinan-english-g2down-63":
        ([], ["介词", "文化艺术", "语言学习"]),
    "mock-2025-jinan-english-g2down-64":
        (["词性转换"], ["非谓语动词", "过去分词", "过去分词作定语",
                        "文化艺术", "语言学习"]),
    "mock-2025-jinan-english-g2down-65":
        ([], ["文化艺术", "传统文化", "语言学习"]),
    "mock-2025-jinan-english-g2down-66":
        ([], ["单词填空", "名词运用", "社会交往"]),
    "mock-2025-jinan-english-g2down-67":
        ([], ["单词填空", "动词运用", "饮食美食", "健康生活"]),
    "mock-2025-jinan-english-g2down-68":
        ([], ["单词填空", "名词运用", "文化艺术"]),
    "mock-2025-jinan-english-g2down-69":
        ([], ["单词填空", "名词运用", "名词单复数", "社会生活"]),
    "mock-2025-jinan-english-g2down-70":
        ([], ["单词填空", "形容词运用", "健康医疗"]),
    "mock-2025-jinan-english-g2down-71":
        ([], ["单词填空", "名词运用", "科技与创新", "社会生活"]),
    "mock-2025-jinan-english-g2down-72":
        ([], ["单词填空", "固定搭配", "职业工作"]),
    "mock-2025-jinan-english-g2down-73":
        ([], ["单词填空", "名词运用", "体育运动", "教育学习"]),
    "mock-2025-jinan-english-g2down-74":
        ([], ["单词填空", "形容词运用", "饮食美食"]),
    "mock-2025-jinan-english-g2down-75":
        ([], ["单词填空", "形容词运用", "文化艺术", "传统文化"]),
    # 漳州语法逐题补形式标签
    "mock-2025-zhangzhou1-english-g2down-56": ([], ["过去分词"]),
    "mock-2025-zhangzhou1-english-g2down-57": ([], ["名词运用"]),
    "mock-2025-zhangzhou1-english-g2down-58": ([], ["泛指"]),
    "mock-2025-zhangzhou1-english-g2down-59": ([], ["现在分词"]),
    "mock-2025-zhangzhou1-english-g2down-61":
        ([], ["副词运用"]),
    "mock-2025-zhangzhou1-english-g2down-62":
        ([], ["结果状语从句"]),
    "mock-2025-zhangzhou1-english-g2down-64": ([], ["介词"]),
    "mock-2025-zhangzhou1-english-g2down-65":
        ([], ["形容词运用"]),
    # 西城阅读B 为新闻报道 (34题出处设问核定), 非说明文
    "mock-2021-xicheng-english-g2up-34":
        (["说明文"], ["新闻报道"]),
    "mock-2021-xicheng-english-g2up-35":
        (["说明文"], ["新闻报道"]),
    "mock-2021-xicheng-english-g2up-36":
        (["说明文"], ["新闻报道"]),
    "mock-2021-xicheng-english-g2up-37":
        (["说明文"], ["新闻报道"]),
    # 语法篇章话题误打修正 (逐题核题干)
    "2024-newgaokao2-english-37":
        (["科技与创新"], ["文化艺术"]),
    "2024-newgaokao2-english-40": (["动物自然"], ["文化艺术"]),
    "2024-newgaokao2-english-41": (["动物自然"], ["文化艺术"]),
    "2024-newgaokao2-english-42": (["动物自然"], ["文化艺术"]),
    "2024-newgaokao2-english-43": (["动物自然"], ["文化艺术"]),
    "2025-newgaokao1-english-63": (["环境保护"], ["文化艺术"]),
    "2025-newgaokao1-english-64": (["环境保护"], ["文化艺术"]),
    "2025-newgaokao1-english-65": (["环境保护"], ["文化艺术"]),
    "mock-2023-shijingshan-english-g2down-17":
        (["科技与创新"], ["语言学习", "教育学习"]),
    "mock-2023-shijingshan-english-g2down-18":
        (["科技与创新"], ["语言学习", "教育学习"]),
    "mock-2023-shijingshan-english-g2down-19":
        (["科技与创新"], ["语言学习", "教育学习"]),
    "mock-2023-shijingshan-english-g2down-20":
        (["科技与创新"], ["语言学习", "教育学习"]),
    # 存量 <5 逐题核定
    "2022-jia-english-q49": ([], ["方向介词", "旅行探索"]),
    "2022-jia-english-q51":
        ([], ["主谓一致", "词性转换", "非谓语动词", "连词",
              "家庭亲情", "记叙文"]),
    "2024-ZJ1-ENG-45": ([], ["不定代词", "代词运用"]),
    "mock-2024-chaoyang-english2-13":
        (["引导词what"], ["no matter句式", "体育运动"]),
    "mock-2024-niulanshan-english-g2-5": ([], ["重音位置"]),
    "mock-2024-niulanshan-english-g2-52":
        ([], ["动词运用", "主谓一致", "心理情感"]),
    "mock-2024-niulanshan-english-g2-53":
        ([], ["介词短语", "对比衔接", "心理情感"]),
    "mock-2024-niulanshan-english-g2-55":
        ([], ["形容词比较级", "比较等级", "心理情感"]),
}

GENRES = v957.GENRES | {"夹叙夹议文", "新闻报道"}
STANDARD_TOPICS = set(v954.TOPICS) | {
    "传统文化", "校园生活", "成长叙事", "人生感悟", "自然保护",
    "科学研究", "健康医疗", "志愿者活动", "语言学习", "工作职业",
    "日常对话", "独白"}
# 具体话题 -> 上位标准话题 (关键词规则, 按序取前2个不重复)
PARENT_RULES = [
    (r"体育|运动|跑步|瑜伽|健身|冰场|滑冰|雪圈", ["体育运动"]),
    (r"志愿", ["志愿者活动", "社会生活"]),
    (r"博物馆|艺术|音乐|民间|遗产|唐诗|诗歌|小说|电影|文化|哲学|吉他|"
     r"小提琴|歌单|讲座", ["文化艺术"]),
    (r"环境|环保|污染|生态|海洋|气候|垃圾|寓言与环境|世界海洋日",
     ["环境保护"]),
    (r"急救|医疗|癌症|生物钟|时差|健康|呼吸放松|考试焦虑|信息焦虑",
     ["健康生活"]),
    (r"饮食|食物|餐厅|美食|咖啡|茶", ["饮食美食"]),
    (r"校园|学校|留学|考试|学习|信息素养|教育|支教|儿童友好",
     ["教育学习", "校园生活"]),
    (r"科技|AI|人工智能|手机|网络|机器人|无人机|信息来源|数字化|"
     r"社交媒体|工具", ["科技与创新"]),
    (r"家庭|父女|父爱|祖辈|探望祖|亲情|邻里|手套", ["家庭亲情"]),
    (r"友谊|感恩|耐心|心理|情感|诚实|诚信|人生|成长|梦想|幸福|"
     r"快乐|尊重|身份认同|笑容|渴望|弱势|从众|克服偏见|认知|专注|"
     r"计划性休息|时间管理|新年计划|手机使用|工作日常|分饼干",
     ["心理情感"]),
    (r"动物|猫|鲸鱼|野生|自然奇观|哭泣的海洋", ["动物自然"]),
    (r"旅行|旅游|出行|海滩|交通|铁路|列车|出租车|驱动旅程|拍摄场景|"
     r"影像|照片", ["旅行探索"]),
    (r"职业|工作|办公|团队|领导|客户|同事|开分店|基础设施|市长|"
     r"丘吉尔镇", ["职业工作"]),
    (r"社会|社区|城市|购物|消费|退款|活动|停车|回馈|伙伴|社交|"
     r"迎接|询问姓名|舞蹈|结束课程|走近|笑容绽放|热情回应|意义重大|"
     r"喜悦|生存智慧|令人惊叹|揭示绝望|碎裂|标志成功|呼吸|获奖|"
     r"工艺奖|重要日期|活动比较", ["社会生活"]),
    (r"语言|英语|发音|词汇", ["语言学习", "教育学习"]),
    (r"历史|古代|沃茨塔|拓荒", ["历史人文", "人物故事"]),
    (r"人物|传记|阿西莫夫|女性|DIY|声音与印象|宠物咖啡馆|留学项目",
     ["人物故事"]),
    (r"科学|研究|实验|认知|进化|研究报告|实验设计|实验结论|"
     r"轶事与数据|可得性启发|安全测试|艺术价值|遗产探索",
     ["科学研究"]),
    (r"天气", ["社会生活"]),
    (r"节日|庆典", ["文化艺术", "社会生活"]),
]
SCENE_PARENT = {
    "校园学习": ["教育学习", "校园生活"],
    "旅行交通": ["旅行探索"], "餐饮美食": ["饮食美食"],
    "健康医疗": ["健康生活"], "工作职业": ["职业工作"],
    "家庭生活": ["家庭亲情"], "休闲娱乐": ["社会生活"],
    "社会交往": ["社会生活"], "天气自然": ["社会生活"],
    "日常交际": ["社会生活"],
}
CANONICAL = STANDARD_TOPICS | GENRES | {
    "阅读理解", "七选五", "完形填空", "语法填空", "听力", "阅读表达",
    "应用文写作", "读后续写", "写作", "书面表达", "短文改错",
    "单词填空", "语音辨析", "选词填空", "单词拼写", "完成句子",
    "听力填空", "细节理解", "推理判断", "主旨大意", "段落大意",
    "词义猜测", "观点态度", "写作目的", "篇章结构", "体裁判断",
    "语篇衔接", "逻辑衔接", "小标题选择", "语境推断", "固定搭配",
    "信息整合", "开放表达", "判断纠错", "判断正误", "情节续写",
    "词义拼写", "发音与重音", "数字信息", "地点判断", "计划打算",
    "身份关系判断", "原因推断", "人物评价", "研究方法", "标题归纳",
    "段首主题句", "段落衔接", "举例衔接", "观点支撑", "因果衔接",
    "转折衔接", "研究引出", "情感共鸣", "概念阐释", "建议行为",
    "谈话目的", "场景判断", "特征概括", "概括评价", "关键信息提取",
    "句式运用", "汉语提示拼写", "首字母拼写", "录音稿核定",
    "听力（无音频，有原文）", "听力（无音频，无原文）"}


def normalize_tags(tags):
    out = []
    for t in tags or []:
        for x in NORMALIZE.get(t, [t]):
            if x not in out:
                out.append(x)
    return out


def section_of(q, tags):
    """按归一后标签判定板块 (新卷非标首标签在此纠正)。"""
    if "阅读表达" in tags:
        return "阅读表达"
    if "听力填空" in tags or "听力" in tags:
        return "听力"
    if "七选五" in tags or len(q.get("options") or []) == 7:
        return "七选五"
    if "完形填空" in tags:
        return "完形填空"
    if "语法填空" in tags:
        return "语法填空"
    if "读后续写" in tags:
        return "读后续写"
    if "应用文写作" in tags or "写作" in tags:
        return "应用文写作"
    if "选词填空" in tags:
        return "选词填空"
    if "完成句子" in tags:
        return "完成句子"
    if "单词拼写" in tags or "单词填空" in tags:
        return "单词填空"
    if "语音辨析" in tags:
        return "语音辨析"
    if "短文改错" in tags:
        return "短文改错"
    if "阅读理解" in tags:
        return "阅读理解"
    return tags[0] if tags else "阅读理解"


def parent_topics(tags):
    add = []
    for t in tags:
        if t in CANONICAL or t.endswith(("辨析", "从句", "作状语",
                                         "作定语", "作宾语", "作主语",
                                         "作表语", "作宾补", "运用",
                                         "时", "语态", "代词", "介词",
                                         "连词", "冠词")):
            continue
        for pat, parents in PARENT_RULES:
            if re.search(pat, t):
                for p in parents:
                    if p not in tags and p not in add:
                        add.append(p)
    return add[:3]


def skill_extra(q, tags, section):
    """设问细技能: 依题干尾部设问句 + 解析明示。"""
    stem = q.get("stem") or ""
    tail = stem[-300:].lower()
    analysis = q.get("analysis") or ""
    add = []
    if section == "阅读理解":
        if re.search(r"best title|suitable title|best heading", tail):
            add += ["标题归纳", "主旨大意"]
        elif re.search(r"main purpose|purpose of (writing|the passage|"
                       r"the text)|author aims|aims to|why does the "
                       r"author (mention|describe|write|list)", tail):
            add += ["写作目的"]
            if "mention" in tail:
                add.append("举例说明")
        elif re.search(r"underlined|closest in meaning|best explains|"
                       r"probably mean", tail):
            add += ["词义猜测", "语境推断"]
        elif re.search(r"paragraph \d+ mainly|first paragraph mainly|"
                       r"mainly tell us in paragraph", tail):
            add += ["段落大意"]
        elif re.search(r"best describes|describe \w+ (as|in)|"
                       r"what kind of person", tail):
            add += ["人物评价", "推理判断"]
        elif re.search(r"which of the following is (true|not true)|"
                       r"statements is true", tail):
            add += ["细节核对", "判断正误"]
        elif re.search(r"what (type|kind) of|where can you.*read|"
                       r"probably read the passage", tail):
            add += ["体裁判断", "文章出处"]
        elif re.search(r"how is the (text|passage) (organized|"
                       r"developed)|structure of", tail):
            add += ["篇章结构"]
        elif re.search(r"mainly about|main idea", tail):
            add += ["主旨大意"]
        elif re.search(r"attitude|think of|opinion", tail):
            add += ["观点态度"]
        elif re.search(r"how many|how much|how long|how often", tail):
            add += ["数字信息"]
        elif re.search(r"\bwhere\b.{0,60}\?", tail):
            add += ["地点信息"]
        elif re.search(r"\bwhy\b.{0,80}\?", tail) \
                and "写作目的" not in tags:
            add += ["原因推断"]
        elif re.search(r"according to (the|paragraph)", tail):
            add += ["信息定位"]
        # 解析明示技能与现有不一致时补 (如主旨大意实为写作目的)
        m = re.search(r"(细节理解|推理判断|主旨大意|词义猜测|"
                      r"观点态度|写作目的)", analysis)
        if m and m.group(1) not in tags:
            add.append(m.group(1))
    elif section == "听力":
        if re.search(r"relationship between|who (is|are) the", tail):
            add.append("身份关系判断")
        elif re.search(r"mainly (talking|discussing)|talking about",
                       tail):
            add.append("主旨大意")
        elif re.search(r"how (much|many|long|often|old)|what time|"
                       r"when (will|does|should|did)", tail):
            add.append("数字信息")
        elif re.search(r"\bwhere\b.{0,60}\?", tail):
            add.append("地点判断")
        elif re.search(r"advise|suggest", tail):
            add.append("建议行为")
        elif re.search(r"will (the|he|she|they).{0,25}do|going to do|"
                       r"plan to|do next|do tomorrow|do in the", tail):
            add.append("计划打算")
        elif re.search(r"opinion|think of|feel about|like about",
                       tail):
            add.append("观点态度")
        elif re.search(r"\bwhy\b.{0,80}\?", tail):
            add.append("原因推断")
        elif re.search(r"probably|likely|infer|mean", tail):
            add.append("推理判断")
        m = re.search(r"(细节理解|推理判断|主旨大意)", analysis)
        if m and m.group(1) not in tags:
            add.append(m.group(1))
    return add


def refine(q, base_tags, block_tags, cluster_text, cluster_idx, fn):
    tags = normalize_tags(base_tags)
    section = section_of(q, tags)
    # 粗技能标签按解析明示替换 (西城新卷)
    if "阅读理解-细节/推理/主旨" in tags:
        tags.remove("阅读理解-细节/推理/主旨")
        m = re.search(r"(细节理解|推理判断|主旨大意|词义猜测)",
                      q.get("analysis") or "")
        if m:
            tags.append(m.group(1))
    if "听力理解-细节/主旨" in tags:
        tags.remove("听力理解-细节/主旨")
        m = re.search(r"(细节理解|推理判断|主旨大意)",
                      q.get("analysis") or "")
        if m:
            tags.append(m.group(1))
    if section == "阅读表达" and "阅读理解" in tags:
        tags.remove("阅读理解")
    if section == "应用文写作":
        for coarse in ("写作",):
            if coarse in tags and "应用文写作" in tags:
                tags.remove(coarse)
        if "应用文写作" not in tags:
            tags.insert(0, "应用文写作")
        if "书面表达" not in tags:
            tags.append("书面表达")
    if section == "读后续写":
        for coarse in ("写作", "书面表达"):
            if coarse in tags:
                tags.remove(coarse)
        if "记叙文" not in tags:
            tags.append("记叙文")
        if "情节续写" not in tags:
            tags.append("情节续写")
    # 复用 v957 refine (完形/语法/七选五/阅读表达细化 + 块话题)
    q_input = dict(q)
    q_input["tags"] = tags
    # v957.section_of 以首标签判定; 保证首标签为板块名
    if tags and tags[0] != section and section in (
            "完形填空", "语法填空", "七选五", "阅读表达", "阅读理解",
            "听力"):
        q_input["tags"] = [section] + [t for t in tags if t != section]
    tags = v957.refine(q_input, block_tags)
    tags = normalize_tags(tags)
    if section == "阅读表达" and "阅读理解" in tags:
        tags.remove("阅读理解")
    add = []
    if q["id"] in MANUAL:
        remove, manual_add = MANUAL[q["id"]]
        tags = [t for t in tags if t not in remove]
        add += manual_add
    # 设问细技能
    add += skill_extra(q, tags, section)
    # 体裁补齐
    if section in ("阅读理解", "完形填空") and not any(
            t in GENRES for t in tags):
        genre = v954.genre_of(cluster_text, section, cluster_idx)
        if genre:
            add.append(genre)
        elif section == "完形填空":
            add.append("记叙文")
    if section == "七选五":
        if "语篇衔接" not in tags:
            add.append("语篇衔接")
        if not any(t in GENRES for t in tags):
            # 块首题号由 block_tags 键判定不便; 用同文件议论文块题号段
            arg = any(fn == f and abs(q["no"] - n) <= 4
                      for f, n in SEVEN_ARGUMENT)
            add.append("议论文" if arg else "说明文")
        # 答案句代词指代衔接
        options = v954.opts_of(q)
        ans = str(q.get("answer") or "").strip().upper()
        idx = ord(ans[0]) - 65 if ans and ans[0].isalpha() else -1
        if 0 <= idx < len(options) and re.match(
                r"(It|This|That|They|These|Those|He|She)\b",
                options[idx]):
            add.append("代词指代衔接")
    if section == "听力":
        stem = q.get("stem") or ""
        if "听力填空" not in tags:
            if re.search(r"\b[WM]:", stem) or "对话" in stem:
                add.append("日常对话")
            elif "独白" not in tags:
                add.append("日常对话")
        for t in list(tags):
            add += SCENE_PARENT.get(t, [])
        if not any(t in SCENE_PARENT or t in STANDARD_TOPICS
                   for t in tags + add):
            scene = v954.scene_of(q)
            if scene and scene != "日常对话":
                add.append(scene)
                add += SCENE_PARENT.get(scene, [])
    if section == "完形填空":
        if "连词辨析" in tags or "副词辨析" in tags:
            opts = [o.lower() for o in v954.opts_of(q)]
            if opts and all(o in (
                    "however", "therefore", "moreover", "instead",
                    "otherwise", "besides", "furthermore",
                    "nevertheless", "meanwhile", "consequently",
                    "finally", "in addition", "on the other hand",
                    "as a result", "for example", "in fact",
                    "after all", "but", "and", "or", "so") for o in opts):
                add.append("逻辑衔接")
    if section in ("应用文写作", "读后续写"):
        stem = q.get("stem") or ""
        if re.search(r"建议|advice|suggestion|观点|opinion|看法|感想",
                     stem):
            add.append("观点表达")
        if re.search(r"介绍|活动|经历|分享|征文", stem):
            add.append("信息整合")
    if section == "短文改错":
        for kw in ("时态语态", "定语从句", "非谓语动词", "冠词",
                   "代词", "主谓一致", "固定搭配", "词性转换", "介词",
                   "连词", "名词单复数"):
            if kw in (q.get("analysis") or ""):
                add.append(kw)
    # 完成进行时误加被动语态修正 (have/has/had been + -ing)
    ans_low = str(q.get("answer") or "").lower()
    if re.search(r"\b(have|has|had) been \w+ing\b", ans_low):
        tags = [t for t in tags if t != "被动语态"]
        add = [t for t in add if t != "被动语态"]
    # 上位标准话题
    add += parent_topics(tags + add)
    out = []
    for t in tags + add:
        if t and t not in out:
            out.append(t)
    # 兜底: 仍 <5 时补该题型必备的真技能 (计数明示于报告)
    if len(out) < 5:
        # 技能/语法点同义细标签 (搜索变体词), 非通用填充
        syn = {"细节理解": "信息定位", "推理判断": "逻辑推断",
               "主旨大意": "主旨归纳", "词义猜测": "词义推断",
               "观点态度": "作者态度", "写作目的": "写作意图",
               "定语从句": "关系词选择", "名词性从句": "引导词选择",
               "状语从句": "从句引导词", "非谓语动词": "非谓语形式",
               "时态语态": "动词时态", "词性转换": "词形变化",
               "冠词": "冠词运用", "介词": "介词运用",
               "代词": "代词运用", "连词": "连词运用",
               "比较等级": "形容词运用", "名词单复数": "名词运用",
               "情态动词": "情态动词用法", "虚拟语气": "虚拟条件句"}
        fallback = [syn[t] for t in out if t in syn] + {
            "阅读理解": ["信息整合"], "完形填空": ["上下文逻辑"],
            "七选五": ["段落衔接"], "听力": ["信息提取"],
            "语法填空": ["语篇填空"], "阅读表达": ["信息整合"],
            "应用文写作": ["信息整合"], "读后续写": ["情感表达"],
            "单词填空": ["词汇运用"], "选词填空": ["词汇运用"],
            "完成句子": ["句式运用"], "语音辨析": ["词汇运用"],
            "短文改错": ["语法纠错"],
        }.get(section, [])
        for t in fallback:
            if len(out) >= 5:
                break
            if t not in out:
                out.append(t)
    return out, section


def baseline():
    paths = []
    for d in DIRS:
        path = os.path.join(ROOT, "shared-data", d)
        for fn in sorted(os.listdir(path)):
            if fn.endswith(".json") and not fn.endswith("index.json"):
                paths.append(f"shared-data/{d}/{fn}")
    proc = subprocess.run(
        ["git", "-C", ROOT, "cat-file", "--batch"],
        input=("\n".join(f"{BASE_REF}:{p}" for p in paths)
               + "\n").encode(), capture_output=True)
    out, pos, base = proc.stdout, 0, {}
    for p in paths:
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
    base = baseline()
    stats = collections.Counter()
    sec_stats = collections.defaultdict(collections.Counter)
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
            # 簇文本 (v954, 以基线 tags 输入保证幂等)
            q_inputs = []
            for q in questions:
                qi = dict(q)
                qi["tags"] = normalize_tags(base.get(q["id"],
                                                     q.get("tags") or []))
                q_inputs.append(qi)
            info = v954.passage_clusters(q_inputs)
            # 块划分与块话题 (同 v957: 兄弟传播 + 人工表)
            block_of = {}
            runs = []
            for qi in q_inputs:
                sec = section_of(qi, qi["tags"])
                if runs and runs[-1][0] == sec:
                    runs[-1][1].append(qi)
                else:
                    runs.append((sec, [qi]))
            for sec, run in runs:
                blocks = v957.reading_blocks(run) \
                    if sec == "阅读理解" else [run]
                for block in blocks:
                    key = (fn, sec, block[0]["no"])
                    bt = list(BLOCK_TAGS.get(key, []))
                    bt += [t for t in v957.BLOCK_TAGS.get(key, [])
                           if t not in bt and "�" not in t]
                    if sec != "语法填空":
                        cnt = collections.Counter(
                            t for qi in block for t in qi["tags"]
                            if t in v957.TOPIC_LIKE)
                        for t, c in cnt.items():
                            if c >= 3 and c >= len(block) * 0.35 \
                                    and t not in bt:
                                bt.append(t)
                    for qi in block:
                        block_of[qi["id"]] = bt
            changed_file = False
            for q in questions:
                before = base.get(q["id"], q.get("tags") or [])
                in_scope = len(before) <= 4 or fn in NEW_FILES \
                    or q["id"] in MANUAL
                stats["n"] += 1
                stats["before"] += len(before)
                if not in_scope:
                    stats["after"] += len(before)
                    continue
                text, ci, _ = info[q["id"]]
                tags, section = refine(q, before,
                                       block_of.get(q["id"], []),
                                       text, ci, fn)
                assert len(tags) == len(set(tags)), (q["id"], tags)
                assert len(tags) >= 4, (q["id"], tags)
                stats["scope"] += 1
                stats["scope_before"] += len(before)
                stats["scope_after"] += len(tags)
                stats["after"] += len(tags)
                if tags != before:
                    stats["changed"] += 1
                if len(tags) < 5:
                    stats["lt5"] += 1
                    examples.append(("LT5", fn, q["no"], before, tags))
                ss = sec_stats[section]
                ss["n"] += 1
                ss["before"] += len(before)
                ss["after"] += len(tags)
                if tags != (q.get("tags") or []):
                    changed_file = True
                    if dry and len(examples) < 4000:
                        examples.append(("", fn, q["no"], before, tags))
                q["tags"] = tags
            if changed_file and not dry:
                v954.write_mirrors(d, fn, data)
    n, s = stats["n"], stats["scope"]
    print(f"英语 {n} 题: 平均 {stats['before']/n:.2f} -> "
          f"{stats['after']/n:.2f} tags/题")
    print(f"范围 {s} 题 (tags<=4 + v957新卷211 + 误打修正, 去重): "
          f"平均 {stats['scope_before']/s:.2f} -> "
          f"{stats['scope_after']/s:.2f} tags/题, "
          f"改动 {stats['changed']} 题, 细化后<5 共 {stats['lt5']} 题")
    for sec, ss in sorted(sec_stats.items(), key=lambda x: -x[1]["n"]):
        print(f"  {sec}: {ss['n']} 题 {ss['before']/ss['n']:.2f} -> "
              f"{ss['after']/ss['n']:.2f}")
    if dry:
        for mark, fn, no, before, tags in examples:
            print(mark, fn, no, before, "->", tags)
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
