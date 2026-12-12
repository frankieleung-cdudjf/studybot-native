#!/usr/bin/env python3
"""StudyBot v9.69 Lane D: 英语细标签细化。

基线 origin/main=db6fe43 (v9.68 final)。英语全库3835题, tags均值6.513。
1. v9.68新入库英语50题逐题细化: 特殊句式15 (强调/倒装/省略子类+
   语境主题)、状语从句25 (连接词功能+语境主题)、应用文/续写10
   (子类要点+主题), 每题+2细标签 (另父标签补齐)。
2. 存量低标签三卷细化 (全库最低): 2023石景山高二下44题(5.23)、
   2024牛栏山高二56题(5.23)、2022门头沟44题(5.25), 共144题逐题
   +2细标签 (问法子类/选项词性/答案词语义/语法结构/主题)。
3. 复合/子类父标签补齐 (子类确凿才补): 上轮规则保留并对新入库卷
   生效 (时间/让步/条件状语从句->状语从句, 倒装句->倒装,
   不定式省略->不定式->动词不定式, 演讲稿->演讲); 新增精确规则:
   形容词比较级/比较级结构等->比较级, 形容词最高级/最高级结构等
   ->最高级, 征文/校报/观点投稿/投稿信->投稿 (投稿方式/呼吁/语言
   不补), 书信写作/李华书信->书信, 语法填空·非谓语动词->非谓语
   动词, 现在分词-numbering->现在分词, 过去分词辨析/副词修饰过去
   分词->过去分词, 动词不定式/疑问词不定式->不定式,
   一般将来时/过去将来时->将来时。强调与倒装为章节名不双补
   (逐题已有强调句或倒装, 已逐题核); 环保海报竞赛/演讲比赛为
   阅读/邀请主题不补海报/演讲; 建议信息不补建议信。
4. 误打修正: 天河4 重复特殊句式去重; 江西状语24 阅读删除;
   江西写作2 读后感/书评删除 (道歉信, 读书交流仅话题)、3 新闻
   报道删除 (投稿倡议); 石景山3 动词辨析->形容词辨析 (upset)、
   7 形容词辨析->名词辨析 (guitar)、14-16 科技与创新->语言文化
   (OED词典, 3处)、22 地点信息->活动信息; 牛栏山8 动词辨析->
   形容词辨析 (best)、10 社会生活删除、26-28 说明文->应用文
   (Mirthy网站介绍)、29 记叙文/体育运动->应用文、36 地点信息
   删除; 门头沟6 动物自然删除 (香菜)、14 健康生活->体育运动
   (滑雪医生)、18 不定式作目的状语->不定式作定语 (a chance to
   do)、36/39 校园生活删除 (墙面阴影技术)、44 信息整合删除;
   斜杠复合标签3处拆分 (定语从句-which/that、定语从句-who/that、
   deserve doing/to be done)。
5. 薄弱考点证据补打: 江西状语13 as倒装排除补倒装。中文提及未打
   全库复查: 虚拟语气/强调句/情态动词/名词性从句/便条/影评/
   调查报告/演讲稿/书评/投诉信/道歉信均0; 倒装4处中强调6
   that后不倒装、2024新高考II-37 there be倒装但空考名词复数,
   均不补 (宁缺毋滥); 通知3/日记2/启事1/海报2为阅读篇章内容词,
   非写作体裁, 不补。便条4/影评1/通知3/日记2/海报3/调查报告4
   为真稀缺, 无新证据不编造。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags 字段
0 差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
用法: python3 scripts/tag_english_v969.py [--dry-run]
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
            "演讲", "便条", "道歉信", "概要写作", "读后续写",
            "动词不定式", "不定式", "现在分词", "过去分词", "动名词",
            "比较级", "最高级", "投稿", "书信", "将来时", "书评"]
TH = "mock-papers/2016-tianhe-special-english.json"
JX = "mock-papers/2017-jiangxi-adverbial-english.json"
JW = "mock-papers/2017-jiangxi-writing35-english.json"
CT = "mock-papers/2026-continuation-ermo-english.json"
BR = "mock-papers/2026-writing-book-review2-english.json"
SN = "mock-papers/2026-writing-survey-note-english.json"
NEW_FILES = [TH, JX, JW, CT, BR, SN]
SJ = "mock-papers/2023-shijingshan-english-g2down.json"
NL = "mock-papers/2024-niulanshan-english-g2.json"
MT = "mock-papers/2022-mentougou-english.json"
LOW_FILES = [SJ, NL, MT]

OPS = {
    # ---- v9.68新入库: 天河特殊句式15 ----
    (TH, 1): (["被强调时间状语", "等车偶遇"], []),
    (TH, 2): (["mean to do", "致谢未果"], []),
    (TH, 3): (["only状语前置", "加薪条件"], []),
    (TH, 4): (["and并列祈使", "托付帮忙"], []),
    (TH, 5): (["until省略", "沉默寡言"], []),
    (TH, 6): (["why强调疑问", "健康对比"], []),
    (TH, 7): (["as让步结构", "工作不力"], []),
    (TH, 8): (["not until疑问式", "认出伙伴"], []),
    (TH, 9): (["little否定前置", "危险无畏"], []),
    (TH, 10): (["by no means否定", "英语进步"], []),
    (TH, 11): (["how强调疑问", "火箭消息"], []),
    (TH, 12): (["地点状语前置", "受伤男子"], []),
    (TH, 13): (["众人呼喊", "叙事场景"], []),
    (TH, 14): (["should虚拟倒装", "取消球赛"], []),
    (TH, 15): (["植树造林", "未来无树"], []),
    # ---- v9.68新入库: 江西状语从句25 ----
    (JX, 1): (["before以防", "清理玻璃"], []),
    (JX, 2): (["until句首", "秘密消息"], []),
    (JX, 3): (["hardly倒装", "散步遇雨"], []),
    (JX, 4): (["when突发", "透露秘密"], []),
    (JX, 5): (["since时间起点", "同事相识"], []),
    (JX, 6): (["for fear that目的", "隐瞒病情"], []),
    (JX, 7): (["where地点", "优劣对比"], []),
    (JX, 8): (["wherever地点", "放置箱子"], []),
    (JX, 9): (["although让步", "工程师成功"], []),
    (JX, 10): (["while让步", "喜欢他人"], []),
    (JX, 11): (["however让步", "任务挑战"], []),
    (JX, 12): (["even if让步", "诺贝尔奖"], []),
    (JX, 13): (["as倒装排除", "乡村旧屋", "倒装"], []),
    (JX, 14): (["when既然", "电影付费"], []),
    (JX, 15): (["while让步", "电商配送"], []),
    (JX, 16): (["provided that条件", "行为得体"], []),
    (JX, 17): (["so that目的", "防灾措施"], []),
    (JX, 18): (["in case目的", "预订酒店"], []),
    (JX, 19): (["now that原因", "有车少锻炼"], []),
    (JX, 20): (["unless省略", "图书馆小说"], []),
    (JX, 21): (["unless条件", "餐桌供水"], []),
    (JX, 22): (["when突发", "上菜来客"], []),
    (JX, 23): (["unless条件", "公园野餐"], []),
    (JX, 24): (["if条件", "书籍改变人生"], ["阅读"]),
    (JX, 25): (["where地点", "雾霾空气"], []),
    # ---- v9.68新入库: 写作/续写10 ----
    (JW, 1): (["旅游频率", "旅游目的"], []),
    (JW, 2): (["缺席致歉", "借阅摘要"], ["读后感", "书评"]),
    (JW, 3): (["节水节电", "投稿倡议"], ["新闻报道"]),
    (CT, 1): (["段落续写", "城乡对比"], []),
    (CT, 2): (["段落续写", "梦想抉择"], []),
    (CT, 3): (["段落续写", "祖孙隔阂"], []),
    (BR, 1): (["读书分享", "作品介绍"], []),
    (BR, 2): (["狼来了寓言", "诚信举例"], []),
    (SN, 1): (["兴趣调查", "设施建议"], []),
    (SN, 2): (["送机提醒", "赠书致谢"], []),
    # ---- 低标签: 2023石景山高二下44 ----
    (SJ, 1): (["名词词义", "火车停驶"], []),
    (SJ, 2): (["形容词词义", "异常停驶"], []),
    (SJ, 3): (["形容词辨析", "乘客心烦"], ["动词辨析"]),
    (SJ, 4): (["complete strangers", "陌生乘客"], []),
    (SJ, 5): (["名词词义", "抱怨火车"], []),
    (SJ, 6): (["名词词义", "师生重逢"], []),
    (SJ, 7): (["名词辨析", "吉他合唱"], ["形容词辨析"]),
    (SJ, 8): (["名词词义", "救助病孩"], []),
    (SJ, 9): (["动词词义", "欢呼开动"], []),
    (SJ, 10): (["动词词义", "平静旅程"], []),
    (SJ, 11): (["be doing when", "鳄鱼袭击"], []),
    (SJ, 12): (["一般过去时叙事", "游向岸边"], []),
    (SJ, 13): (["safe词性转换", "拖上河岸"], []),
    (SJ, 14): (["年份介词", "词典编纂", "语言文化"], ["科技与创新"]),
    (SJ, 15): (["which定语从句", "词汇条目", "语言文化"], ["科技与创新"]),
    (SJ, 16): (["现在进行时持续", "语言发展", "语言文化"], ["科技与创新"]),
    (SJ, 17): (["不定式目的", "预测技能"], []),
    (SJ, 18): (["现在分词状语", "知识联系"], []),
    (SJ, 19): (["过去分词定语", "科学预测"], []),
    (SJ, 20): (["一般现在时被动", "预测形成"], []),
    (SJ, 21): (["时间细节", "绘画展览"], []),
    (SJ, 22): (["活动信息", "莎士比亚戏剧"], ["地点信息"]),
    (SJ, 23): (["价格细节", "音乐会票价"], []),
    (SJ, 24): (["原因细节", "珠峰拥堵"], []),
    (SJ, 25): (["目的细节", "适应环境"], []),
    (SJ, 26): (["人物细节", "七大洲登顶"], []),
    (SJ, 27): (["研究主旨", "锻炼成绩"], []),
    (SJ, 28): (["研究发现", "女生科学"], []),
    (SJ, 29): (["derived词义", "获得收益"], []),
    (SJ, 30): (["研究介绍", "锻炼学业"], []),
    (SJ, 31): (["原因细节", "点击量至上"], []),
    (SJ, 32): (["观点理解", "谣言成真"], []),
    (SJ, 33): (["新闻编辑室", "假新闻"], []),
    (SJ, 34): (["假新闻成因", "网络新闻"], []),
    (SJ, 35): (["段落衔接", "耐心培养"], []),
    (SJ, 36): (["段落衔接", "情绪超越"], []),
    (SJ, 37): (["内心解决", "痛苦应对"], []),
    (SJ, 38): (["段落衔接", "忽视痛苦"], []),
    (SJ, 39): (["段落衔接", "自我对话"], []),
    (SJ, 40): (["人物细节", "喜剧课程"], []),
    (SJ, 41): (["内容细节", "心理学喜剧"], []),
    (SJ, 42): (["判断纠错", "喜剧来源"], []),
    (SJ, 43): (["开放观点", "创伤应对"], []),
    (SJ, 44): (["中国礼仪", "跨文化交际"], []),
    # ---- 低标签: 2024牛栏山高二56 ----
    (NL, 1): (["字母a发音", "弱读元音"], []),
    (NL, 2): (["字母h发音", "不发音字母"], []),
    (NL, 3): (["字母o发音", "弱读元音"], []),
    (NL, 4): (["ch字母组合", "辅音辨析"], []),
    (NL, 5): (["第一音节重音", "多音节词"], []),
    (NL, 6): (["jump at短语", "免费课程"], []),
    (NL, 7): (["动词词义", "节省费用"], []),
    (NL, 8): (["形容词辨析", "国际象棋大师"], ["动词辨析"]),
    (NL, 9): (["动词词义", "通过课程"], []),
    (NL, 10): (["职业规划", "技能应用"], ["社会生活"]),
    (NL, 11): (["名词词义", "课程成绩"], []),
    (NL, 12): (["名词词义", "课堂之外"], []),
    (NL, 13): (["名词词义", "决策技能"], []),
    (NL, 14): (["动词词义", "分析形势"], []),
    (NL, 15): (["名词词义", "记者角色"], []),
    (NL, 16): (["before时间状语", "科学兴趣"], []),
    (NL, 17): (["形容词宾补", "趣味科学"], []),
    (NL, 18): (["一般过去时叙事", "制作火箭"], []),
    (NL, 19): (["动名词主语", "学习困难"], []),
    (NL, 20): (["不定式目的", "克服困难"], []),
    (NL, 21): (["动名词宾语", "写作练习"], []),
    (NL, 22): (["apply to搭配", "人工智能教育"], []),
    (NL, 23): (["名词复数", "学生群体"], []),
    (NL, 24): (["what宾语从句", "所学内容"], []),
    (NL, 25): (["that定语从句", "学习目的地"], []),
    (NL, 26): (["目的细节", "在线社区", "应用文"], ["说明文"]),
    (NL, 27): (["活动细节", "唱歌课程", "应用文"], ["说明文"]),
    (NL, 28): (["会员信息", "在线报名", "应用文"], ["说明文"]),
    (NL, 29): (["网站推荐", "活动介绍", "应用文"], ["记叙文", "体育运动"]),
    (NL, 30): (["人物细节", "哥哥体育"], []),
    (NL, 31): (["原因细节", "科学团队"], []),
    (NL, 32): (["自我认同", "兄弟关系"], []),
    (NL, 33): (["细节理解", "师生关系"], []),
    (NL, 34): (["研究方法", "数据追踪"], []),
    (NL, 35): (["师生关系", "成年健康"], []),
    (NL, 36): (["文章出处", "健康杂志"], ["地点信息"]),
    (NL, 37): (["研究发现", "意志力储备"], []),
    (NL, 38): (["tap into词义", "利用储备"], []),
    (NL, 39): (["类比作用", "自控练习"], []),
    (NL, 40): (["观点选择", "单一目标"], []),
    (NL, 41): (["段落衔接", "主动回忆"], []),
    (NL, 42): (["段落衔接", "好奇心学习"], []),
    (NL, 43): (["段落衔接", "教给他人"], []),
    (NL, 44): (["段落衔接", "查漏补缺"], []),
    (NL, 45): (["段落衔接", "主动学习"], []),
    (NL, 46): (["grateful拼写", "感激之情"], []),
    (NL, 47): (["passionate拼写", "项目热忱"], []),
    (NL, 48): (["arrangements拼写", "派对安排"], []),
    (NL, 49): (["recommend拼写", "书籍推荐"], []),
    (NL, 50): (["hosted拼写", "巴黎奥运"], []),
    (NL, 51): (["welling拼写", "眼泪涌出"], []),
    (NL, 52): (["动词形式", "人格反映"], []),
    (NL, 53): (["人格类型", "句首对比"], []),
    (NL, 54): (["形容词表语", "灵活人格"], []),
    (NL, 55): (["be likely to", "反应倾向"], []),
    (NL, 56): (["汉语学习", "学习建议"], []),
    # ---- 低标签: 2022门头沟44 ----
    (MT, 1): (["grow into", "香菜种植"], []),
    (MT, 2): (["副词词义", "耐心等待"], []),
    (MT, 3): (["代词词义", "种子未芽"], []),
    (MT, 4): (["形容词词义", "失望情绪"], []),
    (MT, 5): (["surprise短语", "嫩芽出现"], []),
    (MT, 6): (["be crowded with", "植物种植"], ["动物自然"]),
    (MT, 7): (["名词词义", "自由之歌"], []),
    (MT, 8): (["动词词义", "收获香菜"], []),
    (MT, 9): (["brighten up", "生活明亮"], []),
    (MT, 10): (["reward with", "耐心回报"], []),
    (MT, 11): (["猎狗捕猎", "时间状语"], []),
    (MT, 12): (["被动语态叙事", "猎狗松口"], []),
    (MT, 13): (["副词修饰", "严厉责骂"], []),
    (MT, 14): (["who定语从句", "滑雪医生", "体育运动"], ["健康生活"]),
    (MT, 15): (["with携带", "医疗包"], []),
    (MT, 16): (["过去分词定语", "受伤运动员"], []),
    (MT, 17): (["乔迁派对", "单数主语"], []),
    (MT, 18): (["不定式作定语", "亲友祝贺"], ["不定式作目的状语"]),
    (MT, 19): (["what宾语从句", "新房参观"], []),
    (MT, 20): (["名词复数", "乔迁礼物"], []),
    (MT, 21): (["目的细节", "面试沟通"], []),
    (MT, 22): (["行为细节", "模仿面试官"], []),
    (MT, 23): (["栏目判断", "杂志文章"], []),
    (MT, 24): (["人物细节", "猫王天赋"], []),
    (MT, 25): (["on a roll词义", "事业成功"], []),
    (MT, 26): (["影响细节", "摇滚挑战"], []),
    (MT, 27): (["猫王影响", "音乐人物"], []),
    (MT, 28): (["细节理解", "养殖鱼福利"], []),
    (MT, 29): (["态度理解", "基金会关切"], []),
    (MT, 30): (["鱼类福利", "呼吁改善"], []),
    (MT, 31): (["细节理解", "AI诊断"], []),
    (MT, 32): (["例证作用", "视网膜照片"], []),
    (MT, 33): (["医疗AI", "医患关系"], []),
    (MT, 34): (["AI诊断应用", "医疗科技"], []),
    (MT, 35): (["段落衔接", "墙面阴影"], []),
    (MT, 36): (["活动监测", "拐角监视"], ["校园生活"]),
    (MT, 37): (["段落衔接", "光晕反射"], []),
    (MT, 38): (["记录活动", "墙面拍摄"], []),
    (MT, 39): (["段落衔接", "系统局限"], ["校园生活"]),
    (MT, 40): (["概念细节", "季节性抑郁"], []),
    (MT, 41): (["人群细节", "易感人群"], []),
    (MT, 42): (["判断纠错", "运动建议"], []),
    (MT, 43): (["开放观点", "季节心情"], []),
    (MT, 44): (["邀请要点", "电子邮件"], ["信息整合"]),
    # ---- 斜杠复合标签拆分 ----
    ("mock-papers/2025-chaoyang-english-g1up.json", 27):
        (["关系代词which", "关系代词that"], ["定语从句-which/that"]),
    ("mock-papers/2026-quzhou-english-g2up.json", 61):
        (["关系代词who", "关系代词that"], ["定语从句-who/that"]),
    ("mock-papers/2025-mudanjiang2-english-g1down.json", 67):
        (["deserve doing", "deserve to be done"],
         ["deserve doing/to be done"]),
}

# 子标签(子串) -> 父标签; EXACT: 前缀为整词精确匹配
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
    ("非限制性定语从句", "定语从句"),
    ("现在分词作", "现在分词"), ("现在分词完成式", "现在分词"),
    ("现在分词被动式", "现在分词"), ("现在分词结果状语", "现在分词"),
    ("过去分词作", "过去分词"),
    ("动名词作", "动名词"), ("介词后动名词", "动名词"),
    ("动名词并列", "动名词"), ("动名词被动", "动名词"),
    ("动名词复合结构", "动名词"),
    ("不定式作", "不定式"), ("不定式被动式", "不定式"),
    ("不定式进行式", "不定式"), ("不定式复合结构", "不定式"),
    ("不定式结果状语", "不定式"), ("不定式完成被动", "不定式"),
    ("不定式省略", "不定式"),
    ("不定式", "动词不定式"),
    ("情态动词用法", "情态动词"), ("情态动词推测", "情态动词"),
    ("情态动词基本义", "情态动词"), ("情态动词后动词原形", "情态动词"),
    ("情态动词加完成式", "情态动词"), ("情态动词加have done", "情态动词"),
    ("建议类动词宾语从句", "宾语从句"), ("wish宾语从句", "宾语从句"),
    ("insist宾语从句非虚拟", "宾语从句"),
    ("主语从句虚拟", "主语从句"), ("同位语从句虚拟", "同位语从句"),
    ("同位语从句非虚拟", "同位语从句"),
    ("海报设计", "海报"), ("竞选演讲", "演讲"),
    ("一般过去时被动语态", "被动语态"),
    ("一般将来时被动语态", "被动语态"),
    # v9.69 新增精确规则
    ("EXACT:形容词比较级", "比较级"), ("EXACT:比较级结构", "比较级"),
    ("EXACT:比较级more", "比较级"), ("EXACT:否定加比较级", "比较级"),
    ("EXACT:形容词最高级", "最高级"), ("EXACT:最高级结构", "最高级"),
    ("EXACT:最高级含义", "最高级"),
    ("EXACT:形容词最高级-at its finest", "最高级"),
    ("EXACT:最高级-strongest", "最高级"),
    ("EXACT:征文投稿", "投稿"), ("EXACT:校报投稿", "投稿"),
    ("EXACT:观点投稿", "投稿"), ("EXACT:投稿信", "投稿"),
    ("EXACT:书信写作", "书信"), ("EXACT:李华书信", "书信"),
    ("EXACT:语法填空·非谓语动词", "非谓语动词"),
    ("EXACT:现在分词-numbering", "现在分词"),
    ("EXACT:过去分词辨析", "过去分词"),
    ("EXACT:副词修饰过去分词", "过去分词"),
    ("EXACT:动词不定式", "不定式"), ("EXACT:疑问词不定式", "不定式"),
    ("EXACT:不定式-be proud to do", "不定式"),
    ("EXACT:一般将来时", "将来时"), ("EXACT:过去将来时", "将来时"),
    ("EXACT:过去将来时-would come", "将来时"),
    ("EXACT:将来时被动-will be rewarded", "将来时"),
    ("EXACT:一般将来时被动语态", "将来时"),
]


def child_hit(child, tags):
    if child.startswith("EXACT:"):
        return child[6:] in tags
    return any(child in t for t in tags)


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
            if len(tags) != len(set(tags)) or any(
                    parent not in tags and child_hit(child, tags)
                    for child, parent in PARENT_RULES):
                files.add(rel)
                break
    stats = {}
    refined_ids = set()
    removed = 0
    deduped = 0
    for rel in sorted(files):
        data, fmt = load(rel)
        orig = copy.deepcopy(data)
        table = by_file.get(rel, {})
        hit = 0
        for q in data["questions"]:
            if q.get("subject") != "英语":
                continue
            old_tags = list(q["tags"])
            tags = list(dict.fromkeys(old_tags))
            deduped += len(old_tags) - len(tags)
            if q["no"] in table:
                add, remove = table[q["no"]]
                removed += sum(1 for t in remove if t in tags)
                tags = [t for t in tags if t not in remove]
                for t in add:
                    if t not in tags:
                        tags.append(t)
                hit += 1
            for _ in range(3):
                changed = False
                for child, parent in PARENT_RULES:
                    if parent not in tags and child_hit(child, tags):
                        tags.append(parent)
                        changed = True
                if not changed:
                    break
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
    for label, group in [("v9.68新入库六卷", NEW_FILES),
                         ("低标签三卷", LOW_FILES)]:
        n = sum(stats[r][0] for r in group)
        old = sum(stats[r][1] for r in group)
        new = sum(stats[r][2] for r in group)
        print(f"{label}: {n}题 tags均值 {old/n:.2f} -> {new/n:.2f}")
        for r in group:
            rn, ro, rnew = stats[r]
            print(f"  {r}: {rn}题 {ro/rn:.2f} -> {rnew/rn:.2f}")
    print(f"本轮实际改动英语题 {len(refined_ids)} 题 "
          f"(手工OPS {len(OPS)} 题 + 父标签补齐, 去重后), "
          f"误打/非标标签移除 {removed} 处, 重复标签去重 {deduped} 处")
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
