#!/usr/bin/env python3
"""StudyBot v9.54 Lane B: 英语存量细标签细化 (全量 1710 题).

基线 origin/main=b830f3d (含小红书第2批新增英语 114 题)。
英语存量 1710 题平均 1.86 tags/题 (1165 题仅 1 个题型标签), 新增
114 题入库标签平均约 3.8, 本批全量 1824 题逐题细化。
定语从句纯标签召回 11、非谓语动词 19、虚拟语气 0、名词性从句 2、
时态语态 9、主旨大意 10。本脚本对全部英语存量题逐题派生细标签并与
现有细标签并集归一, 目标平均 >=4 tags/题:
  阅读理解 = 题型 + 设问技能 (细节理解/推理判断/主旨大意/段落大意/
             词义猜测/观点态度/写作目的/篇章结构/体裁判断) + 体裁 + 话题
  七选五   = 题型 + 语篇衔接 + 逻辑衔接/小标题选择 + 话题
  完形填空 = 题型 + 语境推断/固定搭配 + 词类辨析 (逐题按选项词类与
             空格句法位置判定) + 体裁/话题
  语法填空 = 题型 + 语法点 (定语从句/名词性从句/状语从句/非谓语动词/
             时态语态/虚拟语气/倒装/强调句/情态动词/词性转换/冠词/
             介词/代词/连词/比较等级/名词单复数/数词/主谓一致, 逐空
             按答案形式+提示词+空格上下文+解析判定) + 细化子点 + 话题
  听力     = 题型 + 设问技能 + 场景话题 (保留无音频元数据标签)
  阅读表达 = 题型 + 设问技能 (细节/推理/判断纠错/开放表达) + 话题
  写作     = 应用文写作/读后续写 + 书面表达/记叙文 + 体裁 + 话题
  单词填空/语音辨析/短文改错 = 题型 + 技能 + 词类/语法点
话题按篇章簇 (同篇题目合并题干+选项+解析) 关键词计分判定; 体裁按
篇章线索判定。现有策展细标签 (话题/体裁/技能) 保留, 粗标签与前缀
标签归一 (语法填空定语从句->定语从句 等)。只改 tags 字段;
checkpointTags 英语无 catalog, 保持原样 (非空 0, 不编造二级考点)。
三镜像同步 (shared-data + iOS Resources + Android assets), 保持原
文件格式风格 (缩进/紧凑/尾换行)。原始 tags 从 git origin/main 读取
校验, 幂等重跑 (派生只依赖题干/选项/答案/解析与基线 tags)。
用法: python3 scripts/tag_english_v954.py [--dry-run] [--sample N]
"""
import collections
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIRS = ["papers-structured", "mock-papers"]
MIRRORS = ["shared-data", "ios/StudyBot/Resources",
           "android/app/src/main/assets"]

# ---------------------------------------------------------------- 话题词典
# 话题 -> (英文关键词, 中文关键词); 篇章簇文本计分, 取最高分话题
TOPICS = {
    "科技与创新": ("technology digital internet online app software computer robot artificial intelligence data device smartphone invention engineer science research experiment laboratory satellite space rocket",
                   "科技 人工智能 互联网 数字 发明 机器人 航天 卫星 科学 研究 实验"),
    "环境保护": ("environment climate pollution recycle plastic carbon emission wildlife conservation nature forest ocean river species endangered ecosystem green energy waste",
                 "环境 环保 污染 气候 生态 野生动物 自然保护 海洋 湿地 垃圾"),
    "健康生活": ("health healthy exercise diet sleep disease doctor hospital medicine mental stress anxiety disorder depression seasonal food nutrition weight fitness yoga running marathon",
                 "健康 饮食 睡眠 疾病 医生 医院 心理 压力 运动 健身 食物 营养"),
    "教育学习": ("school student teacher education learning study classroom university college course homework exam grade library",
                 "学校 学生 教师 教育 学习 课堂 大学 课程 考试 支教"),
    "文化艺术": ("culture art music painting museum history tradition festival literature novel poem film theatre dance heritage custom zodiac tea calligraphy",
                 "文化 艺术 音乐 绘画 博物馆 历史 传统 节日 文学 小说 诗歌 电影 茶 生肖 书法 遗产"),
    "动物自然": ("animal dog cat bird bear panda wildlife species zoo pet horse fish elephant lion nature plant flower tree garden",
                 "动物 狗 猫 鸟 熊猫 野生 宠物 马 植物 花 树"),
    "旅行探索": ("travel trip journey tour visitor tourist hotel flight train mountain city country abroad adventure camp hike map ticket",
                 "旅行 旅游 游客 酒店 航班 火车 城市 出国 探险 露营"),
    "体育运动": ("sport game player team football basketball running race competition athlete olympic medal coach championship exercise ball",
                 "体育 运动 比赛 运动员 奥运 奖牌 教练 足球 篮球 跑步"),
    "人物故事": ("born childhood career life story family mother father grandmother grandfather teacher artist writer scientist grew remember childhood dream",
                 "人物 童年 生涯 家庭 母亲 父亲 祖母 梦想 成长 故事"),
    "社会生活": ("community society people volunteer charity neighbour neighbor public city life work job career company business money market customer service",
                 "社会 社区 志愿 公益 邻里 城市 生活 工作 职业 公司 商业"),
    "心理情感": ("feel feeling happy happiness emotion patience gratitude grateful kindness love fear anxiety confidence attitude mind heart lonely friendship",
                 "情感 幸福 耐心 感恩 善意 爱 信心 态度 心理 友谊 孤独"),
    "校园生活": ("school campus classmate club activity student teacher classroom homework exam speech contest newspaper column programme program",
                 "校园 同学 社团 活动 课堂 演讲 比赛 校报 栏目"),
    "饮食美食": ("food restaurant dish taste delicious cooking chef meal dumpling tea coffee recipe kitchen flavour flavor eat dinner breakfast",
                 "食物 餐厅 菜肴 美味 烹饪 厨师 饺子 茶 咖啡 食谱 饮食"),
    "语言学习": ("pronunciation accent speaking listening vocabulary grammar translation communicate language",
                 "语言学习 发音 口音 口语 词汇 语法 翻译 汉语学习"),
    "家庭亲情": ("family mother father parents children son daughter husband wife grandmother grandfather home childhood brother sister",
                 "家庭 母亲 父亲 父母 儿子 女儿 丈夫 妻子 祖母 兄弟 姐妹"),
    "职业工作": ("job work career company office boss colleague interview salary business customer manager profession employee workplace",
                 "工作 职业 公司 办公室 老板 同事 面试 工资 商业 经理"),
    "历史人文": ("history historical ancient century war king queen dynasty museum heritage monument castle empire civilisation civilization",
                 "历史 古代 世纪 战争 国王 王朝 博物馆 遗产 城堡 文明"),
    "购物消费": ("shop shopping price buy sell store market customer discount pay cost money product brand advertisement",
                 "购物 价格 买 商店 市场 顾客 折扣 消费 产品 广告"),
}
TOPIC_KW = {t: (en.split(), zh.split()) for t, (en, zh) in TOPICS.items()}


def topic_of(text, min_score=2):
    """按关键词命中计分选话题; 英文词边界匹配, 中文子串匹配。"""
    text = re.sub(r"阅读理解|完形填空|语法填空|七选五|听力|短文改错|"
                  r"参考答案|见原卷|选项|原文|考查|语篇|填空|英语",
                  "", text)
    low = " " + re.sub(r"[^a-z0-9 ]", " ", text.lower()) + " "
    best, best_score = None, 0
    for topic, (en, zh) in TOPIC_KW.items():
        score = 0
        for w in en:
            score += min(low.count(" " + w + " ") + low.count(" " + w + "s "), 3)
        for w in zh:
            score += min(text.count(w), 3) * 2
        if score > best_score:
            best, best_score = topic, score
    return best if best_score >= min_score else None


# ---------------------------------------------------------------- 通用工具
def opts_of(q):
    return [re.sub(r"^[A-G][.、]\s*", "", o).strip()
            for o in (q.get("options") or [])]


def clean_answer(q):
    a = str(q.get("answer") or "").strip()
    a = a.split("/")[0].strip().strip(".")
    return a


def section_of(q):
    tags = q.get("tags") or []
    stem = q.get("stem") or ""
    if "阅读表达" in tags:
        return "阅读表达"
    if "七选五" in tags or len(q.get("options") or []) == 7:
        return "七选五"
    if "短文改错" in tags:
        return "短文改错"
    if "语音辨析" in tags:
        return "语音辨析"
    if "单词填空" in tags or "选词填空" in tags:
        return "单词填空"
    if "读后续写" in tags or "写作·读后续写" in tags \
            or "记叙文续写" in tags or "续写两段" in stem \
            or "续写" in stem[:60]:
        return "读后续写"
    if "写作·应用文" in tags:
        return "应用文写作"
    if tags and tags[0].startswith("听力"):
        return "听力"
    if tags and tags[0] in ("写作", "应用文写作", "书面表达"):
        return "应用文写作"
    if tags:
        return tags[0]
    return q.get("type") or "阅读理解"


# 现有标签归一: 前缀/粗标签 -> 规范词形; None 表示丢弃
NORMALIZE = {
    "词汇与语法": None, "语篇理解": None, "语篇填空": None,
    "语境运用": None, "细节": "细节理解", "语境词义辨析": "语境推断",
    "完形填空语境推断": "语境推断", "七选五逻辑衔接": "逻辑衔接",
    "阅读理解细节题": "细节理解", "阅读理解态度题": "观点态度",
    "听力细节题": "细节理解", "文章出处": "体裁判断",
    "词形变化": "词性转换", "应用文邮件": "邮件",
    "信息提取与开放作答": None, "短语运用": "固定搭配",
    "语法填空词形变化": "词性转换", "语法填空冠词": "冠词",
    "语法填空定语从句": "定语从句", "语法填空介词": "介词",
    "语法填空连词": "连词", "语法填空代词": "代词",
    "语法填空时态": "时态语态", "语法填空非谓语": "非谓语动词",
    "不定式": "非谓语动词", "现在分词": "非谓语动词",
    "篇章衔接": "语篇衔接", "语法填空固定句式": "固定句式",
    "推理": "推理判断", "细节题": "细节理解",
    "最高级": "形容词最高级", "比较级": "形容词比较级",
    "阅读细节题": "细节理解", "推理判断题": "推理判断",
    "主旨大意题": "主旨大意", "词义猜测题": "词义猜测",
    "听力推理题": "推理判断", "听力主旨题": "主旨大意",
    "标题选择": "主旨大意", "段落逻辑衔接": "逻辑衔接",
    "段落主旨句": "逻辑衔接", "结尾总结句": "逻辑衔接",
    "代词指代衔接": "逻辑衔接", "因果衔接": "逻辑衔接",
    "动词短语": "短语辨析", "动词搭配": "固定搭配",
    "动词时态": "时态语态", "名词复数": "名词单复数",
    "记叙文续写": "读后续写", "邮件写作": "邮件",
    "阅读理解七选五": "七选五", "词形转换": "词性转换",
    "过去分词": "非谓语动词", "动名词": "非谓语动词",
}
SECTION_TAGS = {"阅读理解", "七选五", "完形填空", "语法填空", "听力",
                "阅读表达", "应用文写作", "读后续写", "写作", "书面表达",
                "短文改错", "单词填空", "语音辨析", "选词填空"}


def preserved_tags(q, section):
    """保留现有策展细标签 (归一后), 丢弃与本节冲突的题型标签。"""
    out = []
    for t in q.get("tags") or []:
        if t == "听力细节题·数字计算":
            t = "数字信息"
        elif t == "听力推理题·人物关系":
            t = "身份关系判断"
        elif "·" in t:
            t = t.split("·")[0]
        t = NORMALIZE.get(t, t)
        if t is None:
            continue
        if t in SECTION_TAGS and t != section:
            # 应用文写作可保留书面表达; 读后续写保留记叙文类体裁不在此列
            if not (section == "应用文写作" and t == "书面表达"):
                continue
        if t == "应用文" and section == "应用文写作":
            continue
        if t not in out:
            out.append(t)
    return out


# ---------------------------------------------------------------- 篇章簇
BLOCKS = {15: [3, 4, 4, 4], 14: [3, 4, 4, 3], 10: [3, 3, 4],
          6: [3, 3], 20: [3, 4, 4, 4, 5], 5: [5]}


def stem_key(stem):
    s = re.sub(r"[^a-zA-Z0-9]", "", stem or "")
    return s[:60].lower()


def passage_clusters(questions):
    """同节连续题目分篇: 长题干共享前缀者同篇; 纯设问题干按卷面结构分块。
    返回 {id: (簇文本, 簇序号, 簇内位置)}。"""
    runs = []
    for q in questions:
        sec = section_of(q)
        if runs and runs[-1][0] == sec:
            runs[-1][1].append(q)
        else:
            runs.append((sec, [q]))
    info = {}
    for sec, qs in runs:
        # 先按题干前缀聚类 (题干含完整短文时同篇共享)
        clusters, cur, cur_key = [], [], None
        for q in qs:
            key = stem_key(q.get("stem"))
            long_stem = len(q.get("stem") or "") > 220
            if cur and long_stem and key == cur_key:
                cur.append(q)
            else:
                if cur:
                    clusters.append(cur)
                cur, cur_key = [q], key if long_stem else None
        if cur:
            clusters.append(cur)
        # 聚类退化为逐题单簇且为阅读节时, 按标准分块 (A3 B4 C4 D4 等)
        if sec == "阅读理解" and len(clusters) == len(qs) \
                and len(qs) in BLOCKS:
            clusters, i = [], 0
            for n in BLOCKS[len(qs)]:
                clusters.append(qs[i:i + n])
                i += n
        for ci, cluster in enumerate(clusters):
            text = "\n".join(
                (q.get("stem") or "") + "\n" + " ".join(opts_of(q)) + "\n"
                + (q.get("analysis") or "") for q in cluster)
            for q in cluster:
                info[q["id"]] = (text, ci, len(cluster))
    return info


def genre_of(text, section, cluster_idx):
    low = text.lower()
    if section == "阅读理解" and cluster_idx == 0 and re.search(
            r"ticket|opening hours|admission|programme|program|"
            r"advertisement|notice|booking|price|discount|"
            r"应用文|广告|通知|活动介绍", low):
        return "应用文"
    if re.search(r"\bbook\b.{0,80}\b(author|novel|memoir|chapter)\b|"
                 r"书评|新书|小说《", low):
        return "书评"
    if re.search(r"interview with|访谈|采访", low) \
            and section == "阅读理解":
        return "人物访谈"
    if section in ("完形填空", "读后续写"):
        if re.search(r"\bi (was|had|remember|grew|felt|decided)\b|"
                     r"记叙文|亲身经历", low):
            return "记叙文"
    if re.search(r"in my opinion|i believe that|should we|debate|"
                 r"议论文|观点", low) and section == "阅读理解":
        return "议论文"
    if section == "阅读理解":
        if re.search(r"\b(i was|when i|my (mother|father|grandmother|"
                     r"grandfather|childhood)|remembered|grew up)\b",
                     low):
            return "记叙文"
        return "说明文"
    if section == "完形填空":
        if re.search(r"research|study (shows|found)|scientists|"
                     r"according to", low):
            return "说明文"
        return None
    return None


# ---------------------------------------------------------------- 设问技能
READING_RULES = [
    ("词义猜测", r"underlined (word|phrase|sentence)|closest in meaning|"
                 r"best explains|what does .{0,40} (mean|refer to)|"
                 r"probably mean|mean by saying|划线词|词义"),
    ("主旨大意", r"best title|suitable title|main idea|mainly about|"
                 r"want to convey|convey to (us|readers)|"
                 r"mainly (tells|discusses|introduces)|best heading|"
                 r"passage mainly|text mainly|主旨|标题"),
    ("段落大意", r"paragraph \d+ mainly|mainly tell us|"
                 r"paragraph \d+ (is|mainly)|段落大意"),
    ("篇章结构", r"how is the (text|passage) (organized|developed)|"
                 r"structure of|developed (by|in)|in what order|"
                 r"how does the (passage|text) (start|begin)|"
                 r"writing (technique|style)|篇章结构|行文"),
    ("观点态度", r"attitude|opinion|think of|agree with|disagree|"
                 r"author (thinks|believes|feels|suggests)|tone of|"
                 r"作者.{0,6}(态度|观点)|观点态度"),
    ("写作目的", r"purpose|why does the author (mention|write|list|"
                 r"discuss)|intended (for|readers)|写作目的"),
    ("体裁判断", r"what (type|kind) of (text|passage)|where (can|is|"
                 r"does) .{0,30}(read|find|taken from|come from)|"
                 r"which section|体裁|出处"),
    ("推理判断", r"infer|implied|probably|can we (learn|conclude|say)|"
                 r"can be (learned|concluded|inferred)|suggests that|"
                 r"learn about|conclude|推理|推断"),
]


def reading_skill(q):
    stem = (q.get("stem") or "")
    # 设问句通常在题干尾部; 只在尾部 260 字内判定, 避免短文正文干扰
    tail = stem[-260:].lower()
    for name, pat in READING_RULES:
        if re.search(pat, tail):
            return name
    return "细节理解"


def listening_skill(q):
    stem = (q.get("stem") or "").lower()
    tail = stem[-200:]
    if re.search(r"relationship between|who (is|are) the (man|woman|"
                 r"speakers)|身份|关系", tail):
        return "身份关系判断"
    if re.search(r"where (are|is|does)|地点", tail):
        return "地点判断"
    if re.search(r"how (much|many|long|often|old)|what time|when will|"
                 r"数字|价格|时间", tail):
        return "数字信息"
    if re.search(r"mainly (talking|discussing)|what are they talking "
                 r"about|主旨", tail):
        return "主旨大意"
    if re.search(r"opinion|think of|attitude|feel about|观点|态度", tail):
        return "观点态度"
    if re.search(r"probably|likely|infer|mean|推断", tail):
        return "推理判断"
    if re.search(r"will (the|he|she|they|jack|man|woman).{0,20}do|"
                 r"plan to|going to do|打算|计划", tail):
        return "计划打算"
    return "细节理解"


SCENES = {
    "校园学习": "school student teacher class course exam homework library lecture campus study university college",
    "购物消费": "shop store price buy bought discount pay shopping market cheap expensive size colour color",
    "旅行交通": "travel trip flight train hotel ticket tour journey airport bus taxi map holiday vacation luggage",
    "餐饮美食": "restaurant food dinner lunch coffee menu dish delicious eat breakfast hungry thirsty tea",
    "健康医疗": "doctor hospital health sick ill medicine appointment dentist pain cold fever",
    "工作职业": "job work office boss interview meeting company colleague business",
    "家庭生活": "family mother father children home husband wife daughter son",
    "休闲娱乐": "film movie music concert party weekend camping book game sport picnic beach",
    "天气自然": "weather rain sunny snow wind forecast cold hot",
    "社会交往": "friend party invitation visit phone call appointment dinner",
    "体育运动": "team player game sport race football basketball match coach",
}


def scene_of(q):
    text = ((q.get("stem") or "") + " " + " ".join(opts_of(q)) + " "
            + (q.get("analysis") or "")).lower()
    best, best_score = None, 0
    for scene, kws in SCENES.items():
        score = sum(min(text.count(" " + w), 2) for w in kws.split())
        if score > best_score:
            best, best_score = scene, score
    return best if best_score >= 2 else "日常对话"


# ---------------------------------------------------------------- 完形词类
ADV_WORDS = set("however therefore moreover instead meanwhile otherwise "
                "finally recently suddenly gradually actually probably "
                "certainly especially particularly nearly almost quite "
                "rather instead besides furthermore nevertheless still "
                "yet already just even also only often always never "
                "sometimes rarely seldom frequently immediately "
                "eventually originally basically generally naturally "
                "seriously carefully slowly quickly easily hardly "
                "scarcely barely merely simply truly really fully "
                "deeply highly widely largely mainly mostly partly "
                "together apart alone ahead abroad asleep awake".split())
PREP_WORDS = set("in on at for with by from to of about through over "
                 "under between among against without within upon "
                 "towards toward behind beyond across along around "
                 "before after during since until despite besides "
                 "except into onto off out up down per via".split())
CONJ_WORDS = set("and but or so because although though if unless "
                 "while when whereas since as than whether both either "
                 "neither not only".split())
PRON_WORDS = set("anything everything something nothing anyone "
                 "everyone someone nobody anybody everybody somebody "
                 "it they he she we you i him her them us me his hers "
                 "theirs ours mine yours its their our your my this "
                 "that these those one ones himself herself themselves "
                 "itself myself yourself".split())
ADJ_SUFFIX = ("ous", "ful", "less", "ive", "able", "ible", "ical",
              "ary", "ory", "ent", "ant", "ish", "like", "some")
NOUN_SUFFIX = ("tion", "sion", "ness", "ment", "ity", "ance", "ence",
               "ship", "hood", "ism", "ist", "dom", "age", "ure",
               "sis", "ium", "ery", "ory")


def word_pos(w):
    w = w.lower().strip(".,;:'\"()")
    if not w:
        return None
    if " " in w:
        return "短语"
    if w in ADV_WORDS:
        return "副词"
    if w in PREP_WORDS:
        return "介词"
    if w in CONJ_WORDS:
        return "连词"
    if w in PRON_WORDS:
        return "代词"
    if w.endswith("ly") and w not in ("friendly", "lonely", "lovely",
                                      "lively", "likely", "daily",
                                      "early", "family", "apply",
                                      "reply", "supply", "fly"):
        return "副词"
    if w.endswith(NOUN_SUFFIX):
        return "名词"
    if w.endswith(ADJ_SUFFIX):
        return "形容词"
    if w.endswith("ings"):
        return "名词"
    if w.endswith(("ed", "ing")):
        return "动词"
    if w.endswith(("er", "or")) and len(w) > 4:
        return "名词"
    if w.endswith("y") and len(w) > 3:
        return "形容词"
    if w.endswith("al") and len(w) > 4:
        return "形容词"
    if w.endswith("ic") and len(w) > 4:
        return "形容词"
    return None


def cloze_pos(q):
    """完形选项词类: 解析明示 > 选项后缀投票 > 空格句法位置。"""
    analysis = q.get("analysis") or ""
    m = re.search(r"考查(动词|名词|形容词|副词|介词|连词|代词|动词短语|"
                  r"名词短语|形容词短语)", analysis)
    if m:
        return "短语" if "短语" in m.group(1) else m.group(1)
    options = opts_of(q)
    if options and all(o.lower().strip(".,") in (
            "however", "therefore", "moreover", "instead", "otherwise",
            "besides", "furthermore", "nevertheless", "meanwhile",
            "consequently", "finally", "firstly", "secondly",
            "in addition", "on the other hand", "as a result",
            "for example", "in fact", "after all") for o in options):
        return "连词"
    if options and all(" " in o for o in options):
        return "短语"
    votes = collections.Counter(p for p in (word_pos(o) for o in options)
                                if p)
    stem_low = (q.get("stem") or "").lower()
    m_prev = re.search(r"([a-z']+)\s+(?:_{2,}\d*_{0,}|___)", stem_low)
    if options and sum(1 for o in options
                       if o.lower().endswith("s")) >= 3 and m_prev \
            and m_prev.group(1) in (
                "a", "an", "the", "this", "that", "these", "those",
                "his", "her", "their", "my", "our", "your", "small",
                "big", "other", "many", "few", "all", "some", "any",
                "such", "certain", "different", "various"):
        votes["名词"] += 3
    if votes:
        top, n = votes.most_common(1)[0]
        if n >= 2:
            return top
    # 空格句法位置
    stem = q.get("stem") or ""
    no = str(q.get("no"))
    m = re.search(r"([A-Za-z']+)\s+_{2,}\s*" + no + r"\s*_{0,}\s*"
                  r"([A-Za-z']*)", stem)
    if not m and not re.search(r"_{2,}\s*\d+", stem):
        m = re.search(r"([A-Za-z']+)\s+(?:_{2,}|___)\s*([A-Za-z']*)",
                      stem)
    if m:
        prev, nxt = m.group(1).lower(), m.group(2).lower()
        if prev in ("a", "an", "the", "this", "that", "his", "her",
                    "their", "my", "our", "your", "its", "each",
                    "every", "any", "some", "no"):
            if nxt and votes.get("形容词"):
                return "形容词"
            return "名词"
        if prev == "to":
            return "动词"
        if prev in ("was", "were", "is", "are", "be", "been", "being",
                    "feel", "felt", "seem", "seemed", "look", "looked",
                    "become", "became", "get", "got", "very", "so",
                    "too", "more", "most", "quite", "rather"):
            return "形容词"
        if prev in PREP_WORDS:
            return "名词"
        if prev in ("he", "she", "it", "they", "we", "you", "i"):
            return "动词"
    if votes:
        return votes.most_common(1)[0][0]
    return "动词"


FIXED_CUES = re.compile(
    r"固定搭配|短语|意为.{0,4}(?:把|对|为)|"
    r"\b(?:put|take|make|give|pay|keep|hold|break|catch|come|go|"
    r"turn|look|set|bring|carry|run|fall|get|have|do)\s+"
    r"(?:up|down|out|off|on|in|away|back|over|through|into|to|for|"
    r"with|about|after|against)\b")


def cloze_mid(q):
    analysis = q.get("analysis") or ""
    options = opts_of(q)
    if cloze_pos(q) == "连词":
        return "逻辑衔接"
    if "固定搭配" in analysis or "短语" in analysis:
        return "固定搭配"
    if options and all(" " in o for o in options):
        return "固定搭配"
    # 答案选项为动词短语且解析给出短语释义
    ans = clean_answer(q)
    idx = ord(ans.upper()) - 65 if ans and ans[0].isalpha() else -1
    if 0 <= idx < len(options) and " " in options[idx] \
            and FIXED_CUES.search(analysis + options[idx]):
        return "固定搭配"
    return "语境推断"


# ---------------------------------------------------------------- 语法填空
IRREG_PAST = set(
    "was were had did went came took saw gave made found thought told "
    "became left felt put brought began kept held wrote stood heard let "
    "meant set met ran paid sat spoke lay led read grew lost fell sent "
    "built understood drew broke spent cut rose drove bought wore chose "
    "ate caught won taught sold threw dealt fought sought flew forgot "
    "shook stole swore tore woke bore beat bit blew dug fed fought "
    "froze hid hurt lent lit rode rang sang sank slept slid stuck "
    "swam swung tore understood withdrew wound knew shown".split())
IRREG_PART = set(
    "been done gone come taken seen given made found thought told become "
    "left felt put brought begun kept held written stood heard let meant "
    "set met run paid sat spoken lain led read grown lost fallen sent "
    "built understood drawn broken spent cut risen driven bought worn "
    "chosen eaten caught won taught sold thrown dealt fought sought "
    "flown forgotten shaken stolen sworn torn woken borne beaten bitten "
    "blown dug fed frozen hidden hurt lent lit ridden rung sung sunk "
    "slept slid stuck swum swung withdrawn wound known shown named "
    "educated injured left".split())
BE_FORMS = {"am", "is", "are", "was", "were", "be", "been", "being"}
HAVE_FORMS = {"have", "has", "had", "having"}
MODALS = {"will", "would", "can", "could", "may", "might", "shall",
          "should", "must", "ought"}
ORDINALS = set("first second third fourth fifth sixth seventh eighth "
               "ninth tenth eleventh twelfth twentieth thirtieth "
               "hundredth".split())
COMPARATIVES = set("better worse more less larger smaller greater "
                   "higher lower longer shorter older younger earlier "
                   "later further farther healthier happier easier "
                   "bigger stronger weaker richer poorer faster slower "
                   "harder softer deeper wider narrower thicker thinner "
                   "heavier lighter brighter darker warmer cooler "
                   "closer farther fewer".split())
SUPERLATIVES = set("best worst most least largest smallest greatest "
                   "highest lowest longest shortest oldest youngest "
                   "earliest latest furthest farthest healthiest "
                   "happiest easiest biggest strongest weakest richest "
                   "poorest fastest slowest hardest softest deepest "
                   "widest heaviest lightest brightest warmest".split())


def prompt_and_context(q):
    """提取提示词与空格前后上下文词。

    空格定位优先级: 编号空格 __N__ > 第N空（word）> 与答案同根的
    提示词空格 > 首个空格。提示词只取紧跟所选空格的括号词, 避免
    全文题干中其它空格的提示词串扰。"""
    stem = q.get("stem") or ""
    no = str(q.get("no"))
    ans = clean_answer(q).lower()
    m = re.search(r"第\s*" + no + r"\s*空\s*[（(]\s*([A-Za-z][A-Za-z\- ]*?)\s*[）)]",
                  stem)
    if m:
        return m.group(1).strip().lower(), "", "", stem[:m.start()], ""
    blanks = list(re.finditer(
        r"_{2,}\s*(\d*)\s*_{0,}\s*(?:\(\s*([A-Za-z][A-Za-z\- ]*?)\s*\))?"
        r"|\b" + no + r"\s*\(\s*([A-Za-z][A-Za-z\- ]*?)\s*\)", stem))
    if not blanks:
        return None, "", "", stem, ""
    def score(m):
        num = m.group(1) or ""
        prompt = (m.group(2) or m.group(3) or "").lower()
        sc = 0
        if num == no:
            sc += 10
        if prompt and ans:
            common = 0
            for a, b in zip(prompt, ans.split()[-1]):
                if a != b:
                    break
                common += 1
            sc += common
        return sc
    pos = max(blanks, key=score)
    prompt = (pos.group(2) or pos.group(3) or None)
    if prompt:
        prompt = prompt.strip().lower()
    before = stem[max(0, pos.start() - 90):pos.start()]
    after = stem[pos.end():pos.end() + 90]
    words = re.findall(r"[A-Za-z']+", before)
    prev_word = words[-1].lower() if words else ""
    words = re.findall(r"[A-Za-z']+", after)
    next_word = words[0].lower() if words else ""
    return prompt, prev_word, next_word, before, after


def is_participle(w):
    return w in IRREG_PART or (w.endswith("ed") and len(w) > 3)


def is_past(w):
    return w in IRREG_PAST or (w.endswith("ed") and len(w) > 3)


def grammar_tags(q):
    """返回 [语法点, 细化子点] (可含第三个联合标签)。"""
    ans_raw = clean_answer(q)
    ans = ans_raw.lower()
    words = ans.split()
    analysis = q.get("analysis") or ""
    prompt, prev, nxt, before, after = prompt_and_context(q)
    stem = q.get("stem") or ""

    # 解析明示的强信号 (与答案形式一致时优先)
    if re.search(r"考查虚拟|虚拟语气|虚拟条件", analysis):
        return ["虚拟语气", "虚拟条件句"]
    if re.search(r"考查倒装|倒装结构|部分倒装", analysis):
        return ["倒装", "部分倒装"]
    if re.search(r"考查强调|强调句型|强调结构", analysis):
        return ["强调句", "it is/was...that"]
    if "定语从句" in analysis:
        sub = {"which": "关系代词which", "who": "关系代词who",
               "whom": "关系代词whom", "whose": "关系代词whose",
               "that": "关系代词that", "where": "关系副词where",
               "when": "关系副词when", "why": "关系副词why",
               "as": "as引导非限制性定语从句"}.get(ans, "关系词选择")
        if "非限制性" in analysis and not sub.startswith("as"):
            sub = "非限制性定语从句"
        return ["定语从句", sub]
    for sub in ("宾语从句", "表语从句", "主语从句", "同位语从句"):
        if sub in analysis:
            return ["名词性从句", sub]
    if "名词性从句" in analysis:
        return ["名词性从句", "引导词选择"]
    if "情态动词" in analysis:
        return ["情态动词", "情态动词表推测" if "推测" in analysis
                else "情态动词用法"]

    if len(words) == 1 and words[0] in (
            "its", "their", "his", "her", "my", "our", "your"):
        return ["代词", "形容词性物主代词"]
    if len(words) == 1 and words[0] in (
            "itself", "themselves", "himself", "herself", "myself",
            "yourself", "ourselves", "one", "ones"):
        return ["代词", "反身代词" if words[0].endswith("self")
                or words[0].endswith("selves") else "代词指代"]
    # 无提示词: 功能词
    if prompt is None and len(words) == 1:
        w = words[0]
        if w in ("a", "an"):
            return ["冠词", "不定冠词"]
        if w == "the":
            return ["冠词", "定冠词"]
        if w in ("which", "who", "whom", "whose"):
            return ["定语从句", f"关系代词{w}"]
        if w == "as" and prev and "," in before[-3:]:
            return ["定语从句", "as引导非限制性定语从句"]
        if w in ("where", "when", "why"):
            if prev in ("know", "see", "tell", "ask", "show", "explain",
                        "remember", "wonder", "is", "was", "are", "were",
                        "about", "of") or "宾语" in analysis:
                return ["名词性从句", "宾语从句"]
            if not prev or before.rstrip().endswith((".", "。")):
                return ["状语从句", "时间状语从句" if w == "when"
                        else "地点状语从句"]
            return ["定语从句", f"关系副词{w}"]
        if w in ("what", "how", "whether", "whatever", "whoever",
                 "whichever"):
            if prev in BE_FORMS:
                return ["名词性从句", "表语从句"]
            if not prev or before.rstrip().endswith((".", "。")):
                return ["名词性从句", "主语从句"]
            return ["名词性从句", "宾语从句"]
        if w == "that":
            if prev in ("fact", "news", "idea", "belief", "hope", "truth",
                        "possibility", "suggestion", "evidence", "sign"):
                return ["名词性从句", "同位语从句"]
            if prev in ("say", "said", "think", "thought", "believe",
                        "believed", "know", "knew", "show", "showed",
                        "mean", "means", "find", "found", "feel", "felt",
                        "realize", "realized", "hope", "hoped", "is",
                        "was", "are", "were", "be", "seems", "seemed"):
                return ["名词性从句",
                        "表语从句" if prev in BE_FORMS else "宾语从句"]
            if prev in ("so", "such"):
                return ["状语从句", "结果状语从句"]
            return ["定语从句", "关系代词that"]
        if w == "as" and nxt in ("a", "an", "the", "this", "that"):
            return ["介词", "介词短语"]
        if w in ("because", "since", "as"):
            return ["状语从句", "原因状语从句"]
        if w in ("although", "though", "even"):
            return ["状语从句", "让步状语从句"]
        if w in ("if", "unless"):
            return ["状语从句", "条件状语从句"]
        if w == "until" and nxt in ("a", "an", "the", "this",
                                     "that", "then", "now"):
            return ["介词", "固定搭配"]
        if w in ("while", "before", "after", "until", "once",
                 "whenever"):
            return ["状语从句", "时间状语从句"]
        if w == "than":
            return ["比较等级", "比较级"]
        if w in ("but", "and", "or", "yet", "so", "nor"):
            return ["连词", "并列连词"]
        if w in ("however", "therefore", "moreover", "otherwise",
                 "nevertheless", "instead", "besides", "furthermore",
                 "meanwhile", "consequently"):
            return ["逻辑衔接", "副词作状语"]
        if w in ("its", "their", "his", "her", "my", "our", "your"):
            return ["代词", "形容词性物主代词"]
        if w in ("itself", "themselves", "himself", "herself", "myself",
                 "yourself", "ourselves"):
            return ["代词", "反身代词"]
        if w in ("one", "ones", "it", "they", "them", "this", "that",
                 "these", "those", "each", "both", "all", "none",
                 "either", "neither", "another", "other", "others"):
            return ["代词", "代词指代"]
        if w in PREP_WORDS or w in ("unlike", "despite", "like",
                                    "including", "besides"):
            sub = "介词短语"
            if "固定搭配" in analysis or "搭配" in analysis:
                sub = "固定搭配"
            return ["介词", sub]
        if w in MODALS:
            return ["情态动词", "情态动词用法"]

    # 多词答案: 时态语态 / 非谓语 / 虚拟
    if len(words) >= 2:
        if words[0] == "to":
            if len(words) >= 3 and words[1] == "be":
                return ["非谓语动词", "不定式被动式"]
            if prev in ("aim", "want", "wanted", "decide", "decided",
                        "hope", "hoped", "plan", "planned", "learn",
                        "learned", "choose", "chose", "agree", "agreed",
                        "promise", "promised", "manage", "managed",
                        "offer", "offered", "refuse", "refused",
                        "expect", "expected", "wish", "wished",
                        "begin", "began", "start", "started", "try",
                        "tried", "need", "needed", "like", "love",
                        "prefer", "afford", "attempt", "attempted"):
                return ["非谓语动词", "不定式作宾语"]
            if prev in ("chance", "ability", "way", "time", "opportunity",
                        "decision", "effort", "attempt", "right",
                        "power", "need", "wish", "plan", "desire"):
                return ["非谓语动词", "不定式作定语"]
            if "宾语" in analysis:
                return ["非谓语动词", "不定式作宾语"]
            if "定语" in analysis:
                return ["非谓语动词", "不定式作定语"]
            return ["非谓语动词", "不定式作目的状语"]
        if words[0] in ("would", "could", "might") and "have" in words:
            return ["虚拟语气", "与过去事实相反"]
        if words[0] in MODALS and len(words) >= 3 and words[1] == "be":
            return ["时态语态", "被动语态"]
        if words[0] in HAVE_FORMS and is_participle(words[-1]):
            if "been" in words:
                return ["时态语态", "被动语态"]
            return ["时态语态",
                    "过去完成时" if words[0] == "had" else "现在完成时"]
        if words[0] in BE_FORMS:
            if is_participle(words[-1]):
                return ["时态语态", "被动语态"]
            if words[-1].endswith("ing"):
                return ["时态语态",
                        "过去进行时" if words[0] in ("was", "were")
                        else "现在进行时"]
            return ["时态语态", "一般现在时"]
        if words[0] in MODALS:
            if words[0] == "would":
                return ["时态语态", "过去将来时"]
            return ["时态语态", "一般将来时"]
        if words[0] == "having":
            return ["非谓语动词", "现在分词完成式作状语"]
        if words[0] == "being":
            return ["非谓语动词", "现在分词被动式"]
        # 其余多词 (如 more likely / in contrast to)
        return ["词性转换", "固定搭配"]

    w = words[0] if words else ""
    # 数词 / 比较等级
    if w in ORDINALS:
        return ["数词", "序数词"]
    if w in SUPERLATIVES or (prompt and w.endswith("est")):
        return ["形容词最高级", "比较等级"]
    if w in COMPARATIVES or (prompt and w.endswith("er")
                             and len(w) > len(prompt)):
        return ["形容词比较级", "比较等级"]
    # 副词
    if w.endswith("ly") and word_pos(w) == "副词":
        return ["词性转换", "副词作状语"]
    # -ing 形式
    if w.endswith("ing") and prompt:
        if prev in PREP_WORDS or prev in ("by", "without", "after",
                                          "before", "on", "in", "for"):
            return ["非谓语动词", "动名词作宾语"]
        if "动名词" in analysis:
            return ["非谓语动词", "动名词作主语"
                    if "主语" in analysis else "动名词作宾语"]
        if nxt and word_pos(nxt) is None and prev in (
                "a", "an", "the", "this", "that"):
            return ["非谓语动词", "现在分词作定语"]
        if "定语" in analysis:
            return ["非谓语动词", "现在分词作定语"]
        return ["非谓语动词", "现在分词作状语"]
    if prompt and w.startswith(("un", "in", "im", "dis", "ir")) \
            and w[2:].startswith(prompt[:4]):
        return ["词性转换", "否定前缀"]
    # 过去分词 / 过去式 (提示词为动词)
    if prompt and (is_participle(w) or is_past(w)) and w != prompt:
        if re.search(r"一般过去时|过去时态|用过去时", analysis) \
                and "分词" not in analysis:
            return ["时态语态", "一般过去时"]
        if re.search(r"一般现在时|现在时态", analysis) \
                and "分词" not in analysis:
            return ["时态语态", "一般现在时", "主谓一致"]
        if "过去分词" in analysis or "后置定语" in analysis:
            return ["非谓语动词", "过去分词作定语"]
        if prev in ("become", "became", "feel", "felt", "get", "got",
                    "seem", "seemed", "remain", "remained", "look",
                    "looked"):
            return ["非谓语动词", "过去分词作表语"]
        if not prev or before.rstrip().endswith((".", "。", ",")) \
                and "," in after[:60]:
            # 句首分词短语作状语 (后随逗号)
            if after.lstrip().startswith(",") or "," in after[:40]:
                return ["非谓语动词", "过去分词作状语"]
        if nxt and prev in ("a", "an", "the", "this", "that", "his",
                            "her", "their", "newly", "recently"):
            return ["非谓语动词", "过去分词作定语"]
        if prev and prev not in BE_FORMS and prev not in HAVE_FORMS \
                and not re.search(r"\b(he|she|it|they|we|you|i|"
                                  r"man|woman|people|students?|"
                                  r"government|book|law|law)\b",
                                  before.lower()):
            # 名词后分词短语多为后置定语
            if "," in before[-4:] or prev not in ("and", "but", "then"):
                return ["非谓语动词", "过去分词作定语"]
        return ["时态语态", "一般过去时"]
    # 名词复数 vs 谓语三单: 限定词/形容词/数词后为名词复数
    if prompt and (w == prompt + "s" or w == prompt + "es"
                   or (w.endswith("ies") and prompt.endswith("y"))
                   or w in ("feet", "teeth", "children", "men",
                            "women", "lives", "leaves", "knives")):
        if prev in ("a", "an", "the", "this", "that", "these",
                    "those", "his", "her", "their", "its", "my",
                    "our", "your", "many", "few", "several", "two",
                    "three", "half", "rural", "common", "other",
                    "various", "different", "all", "some", "any",
                    "of") or "复数" in analysis or "名词" in analysis:
            return ["名词单复数", "可数名词复数"]
    # 谓语动词形式: 三单 / 原形
    if prompt and w.endswith("s") and w[:-1].startswith(prompt[:4]):
        return ["时态语态", "一般现在时", "主谓一致"]
    if prompt and w == prompt:
        # 原形: 谓语 (复数主语/情态后) 或祈使
        if prev in MODALS:
            return ["情态动词", "情态动词用法"]
        return ["时态语态", "一般现在时", "主谓一致"]
    # 名词复数
    if prompt and w == prompt + "s" or (prompt and w.endswith("ies")
                                       and prompt.endswith("y")) \
            or w in ("feet", "teeth", "children", "men", "women",
                     "people", "lives", "leaves", "knives"):
        return ["名词单复数", "可数名词复数"]
    # 词性转换: 名词 / 形容词
    if w.endswith(NOUN_SUFFIX) or "名词" in analysis:
        if prev in ("a", "an", "the", "this", "that", "his", "her",
                    "their", "its", "environmental") or "宾语" in analysis:
            return ["词性转换", "名词作宾语"]
        if "主语" in analysis:
            return ["词性转换", "名词作主语"]
        return ["词性转换", "名词作宾语"]
    if w.endswith(ADJ_SUFFIX) or w.endswith(("y", "al", "ic")) \
            or "形容词" in analysis:
        if prev in BE_FORMS or prev in ("become", "became", "feel",
                                        "felt", "more", "most", "so",
                                        "very", "too", "fall", "fell",
                                        "get", "got", "seem", "seemed",
                                        "look", "looked", "remain",
                                        "remained", "stay", "stayed",
                                        "keep", "kept", "grow", "grew") \
                or "作表语" in analysis:
            return ["词性转换", "形容词作表语"]
        return ["词性转换", "形容词作定语"]
    if prompt and w.startswith(("un", "in", "im", "dis", "ir")):
        return ["词性转换", "否定前缀"]
    # 兜底: 按解析关键词
    if "被动" in analysis:
        return ["时态语态", "被动语态"]
    if "时态" in analysis:
        return ["时态语态", "动词时态"]
    if "介词" in analysis:
        return ["介词", "介词短语"]
    if "代词" in analysis:
        return ["代词", "代词指代"]
    if "冠词" in analysis:
        return ["冠词", "定冠词"]
    return ["词性转换", "词形变化"]


# ---------------------------------------------------------------- 写作
WRITING_GENRE = [
    ("邀请信", r"邀请.{0,12}(参加|一起)|invite"),
    ("建议信", r"建议|advice|suggestion"),
    ("申请信", r"申请|apply for"),
    ("演讲稿", r"演讲|发言稿|speech"),
    ("征文投稿", r"征文|投稿|栏目|报.{0,4}举办|英文报"),
    ("图表作文", r"图表|调查结果|chart"),
    ("通知", r"通知|notice"),
    ("邮件", r"邮件|email|e-mail|写一封信|回信|回复"),
]


def writing_tags(q, section):
    stem = q.get("stem") or ""
    if section == "读后续写":
        topic = topic_of(stem, min_score=3) or "成长叙事"
        return ["读后续写", "记叙文", "情节续写", topic]
    genre = None
    for name, pat in WRITING_GENRE:
        if re.search(pat, stem, re.I):
            genre = name
            break
    topic = topic_of(stem, min_score=2)
    tags = ["应用文写作", "书面表达"]
    if genre:
        tags.append(genre)
    if topic:
        tags.append(topic)
    if len(tags) < 3:
        tags.append("邮件")
    return tags


def reading_expression_skill(q):
    stem = (q.get("stem") or "")
    tail = stem[-320:].lower()
    if re.search(r"false|underline it and explain|判断|纠错|正误", tail):
        return "判断纠错"
    if re.search(r"your (opinion|view)|what do you think|开放|"
                 r"in your opinion|do you agree|40 words|"
                 r"what else could you|describe one of your|"
                 r"share your experience", tail):
        return "开放表达"
    # 北京阅读表达末题多为开放题: 题号为本节最后一题且问建议/看法
    if re.search(r"suggest|advice|learn from|启示|建议", tail):
        return "开放表达"
    if re.search(r"infer|probably|推理", tail):
        return "推理判断"
    return "细节理解"


# ---------------------------------------------------------------- 逐题派生
def derive_tags(q, cluster_text, cluster_idx):
    section = section_of(q)
    stem = q.get("stem") or ""
    analysis = q.get("analysis") or ""
    topic = topic_of(cluster_text)
    if section == "阅读理解":
        tags = ["阅读理解", reading_skill(q)]
        genre = genre_of(cluster_text, section, cluster_idx)
        if genre:
            tags.append(genre)
        if topic:
            tags.append(topic)
        return tags
    if section == "七选五":
        options = opts_of(q)
        heading = options and sum(1 for o in options
                                  if len(o.split()) <= 6) >= 5
        tags = ["七选五", "语篇衔接",
                "小标题选择" if heading else "逻辑衔接"]
        if topic:
            tags.append(topic)
        return tags
    if section == "完形填空":
        tags = ["完形填空", cloze_mid(q), cloze_pos(q) + "辨析"]
        genre = genre_of(cluster_text, section, cluster_idx)
        if genre:
            tags.append(genre)
        if topic:
            tags.append(topic)
        return tags
    if section == "语法填空":
        tags = ["语法填空"] + grammar_tags(q)
        if topic:
            tags.append(topic)
        return tags
    if section == "听力":
        tags = ["听力", listening_skill(q), scene_of(q)]
        return tags
    if section == "阅读表达":
        tags = ["阅读表达", reading_expression_skill(q)]
        tags.append(topic or topic_of(stem + " " + analysis,
                                      min_score=1) or "说明文")
        return tags
    if section in ("应用文写作", "读后续写"):
        return writing_tags(q, section)
    if section == "短文改错":
        tags = ["短文改错", "语法纠错"]
        for kw in ("时态语态", "定语从句", "非谓语动词", "冠词", "代词",
                   "主谓一致", "固定搭配", "词性转换", "介词", "连词"):
            if kw in analysis or kw.rstrip("语态") in analysis:
                tags.append(kw)
            if len(tags) >= 5:
                break
        return tags
    if section == "语音辨析":
        return ["语音辨析", "发音与重音", "词汇与语法"]
    if section == "单词填空":
        ans = clean_answer(q).lower()
        pos = word_pos(ans) if ans and " " not in ans else None
        tags = ["单词填空", "词义拼写"]
        if "选词填空" in (q.get("tags") or []):
            tags = ["选词填空", "语境推断"]
        if pos and pos != "短语":
            tags.append(pos + "运用")
        if " " in ans or "搭配" in analysis or re.search(
                r"意为.{0,20}(?:to|for|with|about|on|in)\b", analysis):
            tags.append("固定搭配")
        if topic:
            tags.append(topic)
        if len(tags) < 3:
            tags.append("词汇运用")
        return tags
    return [section, "语篇理解", "语境推断"]


GENRES = {"记叙文", "说明文", "议论文", "应用文", "书评", "人物访谈",
          "人物传记", "科普说明文"}
CANONICAL = SECTION_TAGS | GENRES | set(TOPICS) | {
    "细节理解", "推理判断", "主旨大意", "段落大意", "词义猜测",
    "观点态度", "写作目的", "篇章结构", "体裁判断", "语篇衔接",
    "逻辑衔接", "小标题选择", "语境推断", "固定搭配", "动词辨析",
    "名词辨析", "形容词辨析", "副词辨析", "短语辨析", "介词辨析",
    "连词辨析", "代词辨析", "定语从句", "名词性从句", "状语从句",
    "非谓语动词", "时态语态", "虚拟语气", "倒装", "强调句",
    "情态动词", "词性转换", "冠词", "介词", "代词", "连词",
    "比较等级", "形容词比较级", "形容词最高级", "名词单复数",
    "数词", "主谓一致", "被动语态", "语法纠错", "判断纠错",
    "判断正误", "开放表达", "情节续写", "词义拼写", "发音与重音",
    "邮件", "邀请信", "建议信", "申请信", "演讲稿", "征文投稿",
    "图表作文", "通知", "成长叙事", "传统文化", "校园生活"}


def merge_tags(q, derived):
    section = section_of(q)
    keep = preserved_tags(q, section)
    # 现有策展体裁优先于派生体裁; 现有具体话题优先于派生泛话题
    if any(t in GENRES for t in keep):
        derived = [t for t in derived if t not in GENRES]
    if any(t not in CANONICAL for t in keep):
        derived = [t for t in derived if t not in TOPICS]
    skills = {"细节理解", "推理判断", "主旨大意", "段落大意",
              "词义猜测", "观点态度", "写作目的", "篇章结构",
              "体裁判断", "小标题选择", "逻辑衔接", "判断纠错",
              "判断正误", "开放表达"}
    if any(t in skills for t in keep):
        derived = [t for t in derived if t not in skills
                   or t in keep]
    if any(t.endswith("辨析") for t in keep):
        derived = [t for t in derived
                   if not t.endswith("辨析") or t in keep]
    for prefix in ("不定式作", "过去分词作", "现在分词作", "动名词作",
                   "名词作", "形容词作", "副词作"):
        if any(t.startswith(prefix) for t in keep):
            derived = [t for t in derived
                       if not t.startswith(prefix) or t in keep]
    merged = []
    for t in derived + keep:
        if t not in merged:
            merged.append(t)
    # 听力保留无音频元数据标签
    for t in q.get("tags") or []:
        if t.startswith("听力（") and t not in merged:
            merged.append(t)
    return merged[:6]


# ---------------------------------------------------------------- 主流程
def english_files():
    files = []
    for d in DIRS:
        path = os.path.join(ROOT, "shared-data", d)
        for fn in sorted(os.listdir(path)):
            if not fn.endswith(".json") or fn.endswith("index.json"):
                continue
            data = json.load(open(os.path.join(path, fn),
                                  encoding="utf-8"))
            if data.get("paper", {}).get("subject") == "英语":
                files.append((d, fn, data))
    return files


def baseline_tags(files):
    """从 git origin/main 批量读取基线 tags (幂等校验)。"""
    paths = [f"shared-data/{d}/{fn}" for d, fn, _ in files]
    proc = subprocess.run(
        ["git", "-C", ROOT, "cat-file", "--batch"],
        input=("\n".join(f"origin/main:{p}" for p in paths)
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
        for q in data.get("questions", []):
            base[q["id"]] = q.get("tags") or []
    return base


def write_mirrors(d, fn, data):
    raw = open(os.path.join(ROOT, "shared-data", d, fn),
               encoding="utf-8").read()
    if raw.startswith("{\n") or raw.startswith("[\n"):
        indent = len(raw.split("\n")[1]) - len(raw.split("\n")[1].lstrip())
        text = json.dumps(data, ensure_ascii=False, indent=indent or 2)
    else:
        text = json.dumps(data, ensure_ascii=False)
    if raw.endswith("\n"):
        text += "\n"
    for mirror in MIRRORS:
        with open(os.path.join(ROOT, mirror, d, fn), "w",
                  encoding="utf-8") as fh:
            fh.write(text)


def main():
    dry = "--dry-run" in sys.argv
    sample = 0
    if "--sample" in sys.argv:
        sample = int(sys.argv[sys.argv.index("--sample") + 1])
    files = english_files()
    base = baseline_tags(files)
    stats = collections.Counter()
    tag_counter = collections.Counter()
    section_stats = collections.defaultdict(collections.Counter)
    examples = []
    for d, fn, data in files:
        questions = data["questions"]
        info = passage_clusters(questions)
        for q in questions:
            # 派生只依赖基线 tags (幂等): 以基线 tags 覆盖当前 tags 输入
            q_input = dict(q)
            if q["id"] in base:
                q_input["tags"] = base[q["id"]]
            text, ci, _ = info[q["id"]]
            derived = derive_tags(q_input, text, ci)
            tags = merge_tags(q_input, derived)
            assert len(tags) >= 3, (q["id"], tags)
            assert len(tags) == len(set(tags)), (q["id"], tags)
            section = section_of(q_input)
            stats["n"] += 1
            stats["before"] += len(base.get(q["id"], []))
            stats["after"] += len(tags)
            if tags != base.get(q["id"], []):
                stats["changed"] += 1
            tag_counter.update(tags)
            ss = section_stats[section]
            ss["n"] += 1
            ss["before"] += len(base.get(q["id"], []))
            ss["after"] += len(tags)
            if sample and len(examples) < sample * 20 \
                    and stats["n"] % max(1, 1710 // sample) == 0:
                examples.append((section, q["id"], q.get("no"),
                                 base.get(q["id"], []), tags,
                                 (q.get("stem") or "")[:110]
                                 .replace("\n", " "),
                                 str(q.get("answer"))[:30],
                                 opts_of(q)))
            q["tags"] = tags
        if not dry:
            write_mirrors(d, fn, data)
    n = stats["n"]
    print(f"英语 {n} 题 ({len(files)} 卷): 平均 tags/题 "
          f"{stats['before']/n:.2f} -> {stats['after']/n:.2f}, "
          f"改动 {stats['changed']} 题, 不同标签 {len(tag_counter)} 个")
    for sec, ss in sorted(section_stats.items(),
                          key=lambda x: -x[1]["n"]):
        print(f"  {sec}: {ss['n']} 题, {ss['before']/ss['n']:.2f} -> "
              f"{ss['after']/ss['n']:.2f} tags/题")
    print("标签频次:", tag_counter.most_common(45))
    for sec, qid, no, before, tags, stem, ans, options in examples:
        print(f"[{sec}] {qid} no={no} ans={ans} {before} -> {tags}\n"
              f"    {stem} | {options}")
    if dry:
        print("(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
