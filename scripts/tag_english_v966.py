#!/usr/bin/env python3
"""StudyBot v9.66 Lane D: 英语细标签细化。

基线 origin/main=c887e2b (v9.65)。英语全库 3405 题, tags 均值 6.064。
1. v9.65 新增英语 6 卷 14 题逐题细化: 便条/留言条 2、调查报告 1、
   影评 1、书评 1、概要写作 5、邀请信/五句表达/观点议论文等。
   补应用文父标签、数据分析/正反观点、电话留言代办、欢送会邀请、
   概要同义转述与各篇主题细标签。乔布斯题强调句经范文核实
   (It was he who...) 为真, 保留并补被强调主语。
2. 低标签三卷细化 (全库最低): 2022东城 26 题 (5.00)、2022通州
   44 题 (5.05)、2026广州名校 47 题 (5.06), 共 117 题。按问法/
   选项词性/答案词/解析逐题补阅读问法子类、七选五衔接、完形词义
   语义场、语法结构细标签。广州卷误打修正: 广交会占比/关税题
   环境保护->国际贸易 (2 处), 海鸥乔纳森小说题说明文->记叙文
   (4 处), 北极熊题健康生活->生态环境/环境保护 (4 处), 完形
   选项词性误标 (principles/food-related/Family/fruit/power)
   5 处, 口音观点文应用文/应用文写作->观点论述 (2 处)。
3. 斜杠复合误打修正 6 处: mock-xhs4-eng-g2-final03 阅读题
   "推理判断/主旨大意" 已有精确标签并存, 删斜杠复合留精确标签
   并补问法细标签。语法类斜杠 (which/that 等) 为真实可搜索
   备选形式, 保留不删。
4. 薄弱考点审计: 虚拟语气 22/倒装 7/强调句 17 逐题核证据——
   误打 2 处修正: 2022朝阳完形10 强调句 (篇章无 It is...that
   结构) 删除; 2024新高考II卷37 倒装 (Although 从句无倒装)
   删除并补让步状语从句/状语从句。题干/解析提及薄弱考点词
   而未打标者 0 处; 语法题模式扫描候选经逐题核均为篇章级
   偶现结构非考查点, 不打 (宁缺毋滥)。便条 2/影评 1/日记 1/
   海报 2/启事 1/通知 1/道歉信 1/投诉信 1 为真稀缺, 无新证据
   不编造。概要写作 9/读后续写 37 正常。
5. 父/同义标签补齐 (子类确凿才补): 应用文写作->应用文、
   目的状语从句->状语从句、主语/表语从句->名词性从句、
   发言稿->演讲稿、倡议信/倡议短文->倡议书、活动报道->新闻报道、
   回信->书信。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags
字段 0 差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
用法: python3 scripts/tag_english_v966.py [--dry-run]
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
            "启事", "通知", "道歉信", "投诉信", "演讲稿", "新闻报道",
            "应用文", "状语从句", "名词性从句", "定语从句"]
T12 = "mock-papers/2017-writing-test12-english.json"
T18 = "mock-papers/2017-writing-test18-english.json"
SUM = "mock-papers/2024-summary-writing-english.json"
BR = "mock-papers/2026-writing-book-review-english.json"
FR = "mock-papers/2026-writing-film-review-english.json"
NJ = "mock-papers/2026-writing-note-jack-english.json"
DC = "mock-papers/2022-dongcheng-english.json"
TZ = "mock-papers/2022-tongzhou-english.json"
GZ = "mock-papers/2026-guangzhou-mingxiao-english.json"
X4 = "mock-papers/mock-xhs4-eng-g2-final03.json"
NEW_FILES = [T12, T18, SUM, BR, FR, NJ]
LOW_FILES = [DC, TZ, GZ]

# (file, no): (add, remove) —— 证据见行尾注释
OPS = {
    # ---- 任务1: v9.65 新增 6 卷 14 题 ----
    (T12, 1): (["应用文", "数据分析", "正反观点"], []),
    # 校服问卷统计表 like60/dislike30/no idea10 + 个人看法
    (T12, 2): (["态度对比", "自我反思", "议论文写作"], []),
    # 考试失败消极/积极两种态度 + 自身观点
    (T18, 1): (["外出告知", "代办事项"], []),
    # 留言条: 外出购物/替房东还书/Tracy电话留言转述 (应用文父标签补齐)
    (T18, 2): (["欢送会邀请", "时间地点", "祝贺表达"], []),
    # 邀请信邮件: 祝贺通过考试/感谢/时间地点路线
    (T18, 3): (["应用文", "活动计划", "定语从句"], []),
    # 五句表达夏令营计划 (目的状语从句->状语从句父标签补齐)
    (T18, 4): (["应用文", "生平介绍", "成就介绍", "被强调主语"], []),
    # 范文 It was he who led... 强调句为真
    (T18, 5): (["读写结合", "观点概要", "同义转述"], []),
    # 网上购物利弊读写任务概要
    (SUM, 1): (["同义转述", "历史态度", "逻辑衔接"], []),
    # 皮肤污垢态度变迁说明文概要
    (SUM, 2): (["同义转述", "因果关系", "研究结论"], []),
    # 吸烟饮酒相互依赖研究概要
    (SUM, 3): (["同义转述", "分享动机", "段落主旨"], []),
    # 网络分享积极因素概要
    (SUM, 4): (["同义转述", "育儿方式", "段落主旨"], []),
    # 家庭教育议论文概要
    (BR, 1): (["应用文", "情节介绍", "阅读感悟"], []),
    # Jane Eyre 读后感 (主语从句->名词性从句父标签补齐)
    (FR, 1): (["情节介绍", "人物事迹", "观影活动"], []),
    # 《钱学森》观后感投稿 (应用文/新闻报道父标签补齐)
    (NJ, 1): (["代收物品", "接风晚餐", "外出告知"], []),
    # 给Jack留言条: 机场接人/代收书/外出吃饭
    # ---- 任务2a: 低标签卷东城 26 题 (5.00) ----
    (DC, 1): (["任务主题", "名词词义"], []),  # task
    (DC, 2): (["人际关系", "名词词义"], []),  # friends
    (DC, 3): (["物品名词", "语境线索"], []),  # book
    (DC, 4): (["动词短语", "方向短语"], []),  # looked up
    (DC, 5): (["发现观察", "动词词义"], []),  # spotted
    (DC, 6): (["时间副词", "事件发展"], []),  # eventually
    (DC, 7): (["动词词义", "变化主题"], []),  # change
    (DC, 8): (["一词多义", "动词词义"], []),  # takes (It only takes one)
    (DC, 9): (["情感状态", "形容词词义"], []),  # alone
    (DC, 10): (["观点争论", "动词词义"], []),  # argue
    (DC, 11): (["介词后动名词", "女性教育"], []),  # by starting
    (DC, 12): (["被动关系", "新书出版"], []),  # newly published book
    (DC, 13): (["介词as", "人物评价"], []),  # described her as
    (DC, 14): (["数量表达", "农村女孩"], []),  # thousands of rural girls
    (DC, 15): (["时间先后", "学校建筑"], []),
    # had helped to build...was destroyed by fire
    (DC, 16): (["先行词指人", "关系代词作主语"], []),  # a person who tries
    (DC, 17): (["时间标志词", "筹款活动"], []),  # Now, she is raising money
    (DC, 18): (["情感体验", "引导词选择"], []),
    # Feelings are how... (表语从句->名词性从句父标签补齐)
    (DC, 19): (["比较级结构", "情感形容词"], []),
    # more comfortable...than
    (DC, 20): (["不定式作真正主语", "情感话题"], []),
    # It's natural to experience
    (DC, 21): (["网站信息", "兼职赚钱"], []),  # StudySoup 上传笔记赚钱
    (DC, 22): (["产品功能", "滑板车充电"], []),  # Charge scooters
    (DC, 23): (["全文概括", "兼职选择"], []),  # job options for students
    (DC, 24): (["情感推断", "异国生活"], []),  # moving to England feel
    (DC, 25): (["短语猜测", "习语理解"], []),  # a lost cause
    (DC, 26): (["人物影响", "克服孤独"], []),  # Baronet influence
    # ---- 任务2b: 低标签卷通州 44 题 (5.05) ----
    (TZ, 1): (["自然场景", "地点名词"], []),  # bushes
    (TZ, 2): (["好奇心理", "情感形容词"], []),  # Curious
    (TZ, 3): (["死亡话题", "情感名词"], []),  # death (亡父)
    (TZ, 4): (["动词搭配", "附上信件"], []),  # attached (气球捎信)
    (TZ, 5): (["动静观察", "名词词义"], []),  # movement
    (TZ, 6): (["方式副词", "勇敢品质"], []),  # bravely
    (TZ, 7): (["物品名词", "包裹信件"], []),  # package
    (TZ, 8): (["动词词义", "快速移动"], []),  # raced
    (TZ, 9): (["事件发生", "动词词义"], []),  # happened
    (TZ, 10): (["祝福表达", "情感动词"], []),  # blessing
    (TZ, 11): (["手机过度使用", "主谓一致"], []),
    # overuse is affecting health
    (TZ, 12): (["政策规则", "游戏限制"], []),  # rules to limit gaming
    (TZ, 13): (["先行词指人", "未成年人"], []),  # under-18s, who were limited
    (TZ, 14): (["副词修饰动词", "绘画描写"], []),  # clearly drew
    (TZ, 15): (["主动关系", "马匹描写"], []),  # moving hair on mane
    (TZ, 16): (["诗画结合", "艺术传统"], []),  # developed tradition
    (TZ, 17): (["被动关系", "作品介绍"], []),  # works written throughout
    (TZ, 18): (["时间标志词", "声誉名望"], []),
    # By the time...had enjoyed a reputation
    (TZ, 19): (["转折语境", "音乐才能"], []),  # When...however
    (TZ, 20): (["年龄表达", "介词in"], []),  # in his late twenties
    (TZ, 21): (["产品科技", "传感器"], []),  # Wearable X sensors
    (TZ, 22): (["振动强度", "姿势准确性"], []),  # vibration strength
    (TZ, 23): (["产品广告", "网站广告"], []),  # type: website advertisement
    (TZ, 24): (["目的理解", "航班改签"], []),  # announcement purpose
    (TZ, 25): (["原因理解", "善意助人"], []),  # offer to volunteer
    (TZ, 26): (["情感态度", "机场等待"], []),  # extra 4-hour stay
    (TZ, 27): (["善意回报", "主题升华"], []),  # Kindness Gives Back
    (TZ, 28): (["目的理解", "稀土金属"], []),  # deep sea mining purpose
    (TZ, 29): (["实验推断", "海洋生态"], []),  # Hjalmar Thiel test
    (TZ, 30): (["态度判断", "深海采矿"], []),  # Steven Scolt attitude
    (TZ, 31): (["大脑发育", "青少年心理"], []),  # teen brain difference
    (TZ, 32): (["形容词词义", "同义替换"], []),  # susceptible=sensitive
    (TZ, 33): (["原因理解", "发育不同步"], []),  # brain regions pace
    (TZ, 34): (["研究意义", "成人指导"], []),  # significance of research
    (TZ, 35): (["技术变革", "高速服务"], []),  # D revolutionize
    (TZ, 36): (["担忧引入", "健康风险"], []),  # G worry about risks
    (TZ, 37): (["信号频率", "差异说明"], []),  # C frequency difference
    (TZ, 38): (["健康风险", "因果衔接"], []),  # E skin cancer
    (TZ, 39): (["条件状语从句", "安全规范"], []),
    # F As long as producers follow... (状语从句父标签补齐)
    (TZ, 40): (["原因理解", "专业选择"], []),  # science attractive major
    (TZ, 41): (["人文价值", "观点引用"], []),  # Simon Schama liberal arts
    (TZ, 42): (["科技与人文", "乔布斯观点"], []),  # Jobs false part
    (TZ, 43): (["专业选择", "理由阐述"], []),  # major choice open
    (TZ, 44): (["志愿者申请", "传统文化活动", "个人优势"], []),
    # 申请信: 传统文化进校园志愿者
    # ---- 任务2c: 低标签卷广州名校 47 题 (5.06) ----
    (GZ, 1): (["数据计算", "百分比信息", "国际贸易", "广交会"],
              ["环境保护"]),  # BRI69%+RCEP21%=90%, 非环保题
    (GZ, 2): (["政策作用", "关税减免", "国际贸易"], ["环境保护"]),
    # RCEP reduced tax expenses
    (GZ, 3): (["绿色智能产品", "AI应用"], []),  # AI app navigation
    (GZ, 4): (["人物性格", "小说阅读", "记叙文"], ["说明文"]),
    # 海鸥乔纳森小说 Flexible and perceptive
    (GZ, 5): (["誓言理解", "记叙文"], ["说明文"]),  # vows refer to
    (GZ, 6): (["飞行技巧", "记叙文"], ["说明文"]),
    # held forewings tight...terminal velocity
    (GZ, 7): (["主题理解", "打破常规", "记叙文"], ["说明文"]),
    # novel convey breaking conventions
    (GZ, 8): (["研究发现", "认知能力"], []),  # Horvath Gen Z cognitive
    (GZ, 9): (["因果链条", "屏幕时间"], []),  # cognitive drop course
    (GZ, 10): (["形容词词义", "同义替换"], []),  # rigor=strict
    (GZ, 11): (["认知下降", "家长担忧"], []),  # best title
    (GZ, 12): (["开篇方式", "普遍观念", "生态环境", "北极熊"],
              ["健康生活"]),  # 斯瓦尔巴德北极熊篇章结构
    (GZ, 13): (["研究方法", "类比理解", "生态环境"], ["健康生活"]),
    # study design similar
    (GZ, 14): (["饮食调整", "海冰减少", "环境保护"], ["健康生活"]),
    # diet adjustment amid sea ice loss
    (GZ, 15): (["情感态度", "生存担忧", "环境保护", "气候变化"],
              ["健康生活"]),  # concern about ice-free survival
    (GZ, 16): (["疑问句衔接", "开篇设问"], []),
    # C What does it take to become the best?
    (GZ, 17): (["观点引入", "早期专注"], []),
    # E dispels notion early narrow focus
    (GZ, 18): (["对比衔接", "成就对比"], []),
    # F but that isn't as high as...later age
    (GZ, 19): (["让步说明", "努力必要性"], []),
    # D don't suggest you don't need effort
    (GZ, 20): (["鼓励结尾", "情感共鸣"], []),  # A in good company
    (GZ, 21): (["自我认知", "复合名词"], []),  # self-knowledge
    (GZ, 22): (["人物评价", "形容词词义"], []),  # brilliant
    (GZ, 23): (["情感动词", "饮食话题"], []),  # hate
    (GZ, 24): (["动词词义", "挽救主题"], []),  # saved
    (GZ, 25): (["名词辨析", "原则信念"], ["动词辨析"]),
    # principles (选项皆名词)
    (GZ, 26): (["推测理解", "动词词义"], []),  # figured
    (GZ, 27): (["回忆想起", "短语动词"], []),  # think of
    (GZ, 28): (["形容词辨析", "复合形容词"], ["动词辨析"]),
    # food-related (选项皆复合形容词)
    (GZ, 29): (["形容词词义", "普通平常"], []),  # regular
    (GZ, 30): (["动词辨析", "动词词义"], ["名词辨析"]),
    # power (选项 follow/defeat/establish 皆动词)
    (GZ, 31): (["名词辨析", "家庭话题"], ["形容词辨析"]),
    # Family (选项皆名词)
    (GZ, 32): (["名词辨析", "食物名词"], ["形容词辨析"]),
    # fruit (选项皆名词)
    (GZ, 33): (["动词词义", "拥有表达"], []),  # possessed
    (GZ, 34): (["时间名词", "季节话题"], []),  # season
    (GZ, 35): (["动词词义", "强调表达"], []),  # stress=emphasize
    (GZ, 36): (["便携主题", "后缀构词"], []),  # portable (port)
    (GZ, 37): (["名词后缀", "文化延续"], []),  # continuity (continue)
    (GZ, 38): (["冠词运用", "茶文化"], []),  # the 特指
    (GZ, 39): (["地点描写", "动词形式"], []),  # located
    (GZ, 40): (["对过去虚拟", "would have done"], []),
    # would have missed 与过去相反
    (GZ, 41): (["对比介词", "句首介词"], []),  # Unlike
    (GZ, 42): (["where引导", "地点指代"], []),  # where 地点状语从句
    (GZ, 43): (["时间延续", "旅程经历"], []),  # has journeyed
    (GZ, 44): (["介词词义", "语境填空"], []),  # in
    (GZ, 45): (["第三人称单数", "象征意义"], []),  # represents
    (GZ, 46): (["观点论述", "口音话题", "个人经历"],
              ["应用文", "应用文写作"]),
    # 明确观点阐释原因举例的观点文, 非应用文
    (GZ, 47): (["支教故事", "师生情谊", "段首衔接"], []),
    # Lin Wan 支教读后续写
    # ---- 任务3: 斜杠复合修正 xhs4-g2-final03 6 题 ----
    (X4, 23): (["共同点理解", "女性科学家"], ["推理判断/主旨大意"]),
    (X4, 27): (["主题归纳", "艺术创作"], ["推理判断/主旨大意"]),
    (X4, 30): (["特征理解", "人工智能"], ["推理判断/主旨大意"]),
    (X4, 31): (["目的理解", "人工智能"], ["推理判断/主旨大意"]),
    (X4, 34): (["结论理解", "孤独研究"], ["推理判断/主旨大意"]),
    (X4, 35): (["段落理解", "孤独研究"], ["推理判断/主旨大意"]),
    # ---- 任务4: 薄弱考点误打修正 2 题 ----
    ("mock-papers/2022-chaoyang-english-g2down.json", 10):
        (["情感理解", "奖学金故事"], ["强调句"]),
    # 篇章仅 it was a surprising trick, 无强调结构
    ("papers-structured/2024-newgaokao2-english.json", 37):
        (["让步状语从句", "状语从句", "文化名人"], ["倒装"]),
    # Although they could never have met 无倒装
}

PARENT_RULES = [
    ("应用文写作", "应用文"),
    ("时间状语从句", "状语从句"), ("条件状语从句", "状语从句"),
    ("原因状语从句", "状语从句"), ("方式状语从句", "状语从句"),
    ("目的状语从句", "状语从句"), ("地点状语从句", "状语从句"),
    ("让步状语从句", "状语从句"),
    ("宾语从句", "名词性从句"), ("同位语从句", "名词性从句"),
    ("主语从句", "名词性从句"), ("表语从句", "名词性从句"),
    ("发言稿", "演讲稿"),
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
    for label, group in [("v965新增6卷", NEW_FILES), ("低标签三卷", LOW_FILES)]:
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
