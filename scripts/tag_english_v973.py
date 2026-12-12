#!/usr/bin/env python3
"""StudyBot v9.73 Lane D: 英语细标签细化。

基线 af90c99 (v9.72 final)。英语全库4073题, tags均值7.026,
checkpointTags非空0。
1. v9.72新入库英语32题逐题细化: 山东应用文12/全国应用文6/
   湖南读后续写8/时文七选五5+建议信1, 每题+2细标签
   (子类要点/语义场/语法结构/主题, 另父标签补齐)。
2. 存量低标签三卷细化 (新入库卷外全库最低): 2026新高考I卷67题
   (5.493)、2024新高考I卷67题(5.507)、2025新高考II卷47题
   (5.511), 共181题逐题+2细标签 (问法子类/选项词义/
   语法结构/主题)。
3. 父/同义标签补齐 (子类确凿才补): 沿用v9.69-v9.72全部规则,
   新增求助信/询建议信/应聘信/汇报信/介绍信/催稿信->书信。
   新题证据触发: 强调句+倒装 (山东A5 not only倒装与强调句),
   定语从句 (山东A6 where), 非限制性定语从句 (山东B5 which),
   倒装 (全国1 not only)。
4. 误打修正: 时文七选五5 阅读理解删除 (七选五不冒充阅读理解,
   沿既有口径); 2026新I-12 作者态度->观点态度, 21-23 说明文
   ->应用文 (体育场指南), 24 词义猜测删除 (查词方式细节),
   44 形容词辨析->名词辨析 (novelty), 49 名词辨析->动词辨析
   (value), 55 名词辨析->动词辨析 (trust), 57 名词作宾语->
   名词作主语 (dates and frequency vary), 64 家庭亲情删除
   (介词before动名词), 66 信息整合删除 (排序观点);
   2024新I-18/19/20 校园学习/教育学习/校园生活删除 (杂志
   专栏), 21-23 说明文->应用文 (志愿者招募), 24 作者态度
   删除 (已有观点态度), 43/45 动物自然删除 (马拉松完形),
   58 不定式作宾语->不定式作目的状语, 59 过去分词作定语->
   形容词作表语 (stays closed), 62 时态语态/一般现在时/
   主谓一致/心理情感->名词单复数/可数名词复数 (favorites),
   66 记叙文删除 (邮件分享);
   2025新II-1 体裁判断删除+应用文 (旅游指南), 6 词义猜测->
   指代关系 (it指代), 8-11 饮食美食删除 (室内植物),
   16 人物故事删除 (家庭志愿), 22 名词辨析->形容词辨析
   (wake-up), 30 环境保护删除 (垫脚石), 37 名词作宾语->
   形容词作定语 (central heating), 46 征文投稿/投稿删除
   +催稿信/邮件 (询问进展提醒交稿)。
5. 薄弱考点证据补打: 见3。中文提及未打全库复查: 虚拟语气/
   情态动词/名词性从句/表语从句/状语从句/读后续写/便条/
   影评/调查报告/投诉信/道歉信/演讲稿/书评/概要写作均0;
   强调句1/定语从句2/倒装新题3处本轮补齐, 倒装余2处为既有
   不补项; 海报3/通知4/启事1/日记2为阅读或活动内容词,
   非写作体裁不补。便条/影评/海报/通知/启事/日记/调查报告/
   投诉信/道歉信/书评为真稀缺, 无新证据不编造。
   附注 (非tags问题, 本轮不改): 2026新I-7 答案B与解析
   (短期项目) 矛盾, 待数据修复线核原卷。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags
字段0差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
引擎复用 scripts/tag_english_v969.py (OPS/规则注入后运行其 main)。
用法: python3 scripts/tag_english_v973.py [--dry-run]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tag_english_v969 as eng

SA = "mock-papers/2026-shandong-writing-a-english.json"
SB = "mock-papers/2026-shandong-writing-b-english.json"
NA = "mock-papers/2026-national-writing-english.json"
HA = "mock-papers/2026-hunan-continuation-a-english.json"
HB = "mock-papers/2026-hunan-continuation-b-english.json"
SH = "mock-papers/2026-shiwen07-seven-english.json"
N26 = "papers-structured/2026-newgaokao1-english.json"
N24 = "papers-structured/2024-newgaokao1-english.json"
N25 = "papers-structured/2025-newgaokao2-english.json"

# 每行一题 (按卷内题序): 空格分隔新增标签, -前缀为移除误打标签
ROWS = {
SA: [
 "放下手机 体验世界",
 "高尔基名言 番茄收获",
 "问卷过泛 英文呈现",
 "监测睡眠 压力放松",
 "分拣番茄 强调句 倒装",
 "武术展示 定语从句",
],
SB: [
 "缓紧张 提语言",
 "熟名胜 耐心友善",
 "四组数据 多练口语",
 "课间跳绳 步行上学",
 "笔墨纸砚 非限制性定语从句",
 "形式单一 分组建议",
],
NA: [
 "爱不释手 倒装",
 "学会放松 愿沟通",
 "文化沙龙 DIY工作坊",
 "中式英语 修订资源",
 "挖坑播种 食物不易",
 "拖延熬夜 分时段",
],
HA: [
 "熬底料 切豆腐",
 "长椅故事 道歉原谅",
 "刷篱笆 Green-Ark",
 "免费修接头 免单洗狗",
],
HB: [
 "抱腰抓绳 消防救援",
 "开夹安抚 狐归森林",
 "赠金币 认出女孩",
 "举手答三 画圈演示",
],
SH: [
 "可管理 转折引出 -阅读理解",
 "提前准备 制计划 -阅读理解",
 "现实目标 祈使平行 -阅读理解",
 "冥想深呼吸 并列举例 -阅读理解",
 "熬夜突击 睡眠呼应 -阅读理解",
 "制计划 睡足运动",
],
N26: [
 "新员工 职责介绍",
 "点餐买单 餐厅场景",
 "报纸照片 谈话主题",
 "近午夜 长途驾驶",
 "改约推迟 电话请假",
 "哥本哈根 生活压力",
 "短期项目 永久工作",
 "二十人 人均三十",
 "退休送别 员工晚宴",
 "邮件菜单 Mr-Lee",
 "录专辑 开演唱会",
 "赚钱生意 观点态度判断 -作者态度",
 "播放歌曲 热门单曲",
 "古巴比伦 食物发源",
 "泥板食谱 医学误认",
 "Bottéro Hussey证实",
 "防护眼镜 实验安全",
 "碰倒容器 报告老师",
 "轮换角色 平等练习",
 "清理工作区 提前完成",
 "Rams主场 最多场次 应用文 -说明文",
 "马路对面 最近酒店 应用文 -说明文",
 "ParkWhiz 停车证 应用文 -说明文",
 "手机查词 查词方式 -词义猜测",
 "睁大眼睛 连连惊叹",
 "铅笔标记 词条见证",
 "内在动机 好奇求知",
 "异戊二烯 臭氧危害",
 "调整树种 新种植",
 "oblivious-to 没有意识",
 "减少用车 汽车中心",
 "陶土作品 美感打分",
 "大问题 超越日常",
 "排除情绪 真正因素",
 "欣赏艺术 抽象思维",
 "In-short 首段总结",
 "Furthermore 多语导览",
 "These-capabilities 预测老化",
 "量身定制 孩童专家",
 "隐私规则 数据滥用",
 "realization意识 俄亥俄",
 "only仅仅 三小时半",
 "questions问题 连珠炮",
 "novelty新奇 独角兽 名词辨析 -形容词辨析",
 "thankful-for 感激根基",
 "complain-about 抱怨偏僻",
 "however转折 热爱小镇",
 "leaving离开 意识到爱",
 "value重视 动词辨析 -名词辨析",
 "extension延伸 邻居家人",
 "lifestyle方式 慢节奏",
 "surroundings环境 留意周围",
 "look-forward-to 期待回访",
 "experience经历 成长感激",
 "trust相信 动词辨析 -名词辨析",
 "for结构 被动不定式",
 "frequency频率 名词作主语 -名词作宾语",
 "the-Han 朝代冠词",
 "were复数 过去语境",
 "necessities日用品 复数形式",
 "trade-for 以物换物",
 "Drawn被吸引 句首大写",
 "which主语 逗号非限制",
 "before-heading 回家之前 -家庭亲情",
 "much-cheaper 农户便宜",
 "排序理由 大学要素 -信息整合",
 "暴风雪困境 圣诞前夕",
],
N24: [
 "机场送别 Sydney",
 "婚礼歌曲 二十年",
 "艺术展 最后一天",
 "改期配送 周六送达",
 "quarter-to-ten 十一站台",
 "强风警告 冷湿天气",
 "待在室内 挪车避风",
 "搬家安顿 California",
 "兄妹关系 Tom-Fiona",
 "看望母亲 致谢Dave",
 "步行上学 小学时期",
 "理解家长 开车接送",
 "过度保护 家长问题",
 "在线日记 记录进展",
 "草莓丰产 新手推荐",
 "胡萝卜难种 厨房园艺",
 "保持乐观 园艺建议",
 "杂志专栏 末页文章 文化艺术 -校园学习 -教育学习 -校园生活",
 "幽默写作 体育专栏 -校园学习 -教育学习 -校园生活",
 "1985年 Sports-Times -校园学习 -教育学习 -校园生活",
 "栖息地恢复 Marin生态 应用文 -说明文",
 "十岁以上 志愿年龄 应用文 -说明文",
 "风雨无阻 志愿工作 应用文 -说明文",
 "odd古怪 同事看法 -作者态度",
 "针灸受益 宠物针灸",
 "整体医学 疗效段落",
 "协会佐证 Farber观点",
 "shine-through 显而易见",
 "浅层假设 轻视数字",
 "抓住注意 音视频教学",
 "纸质文本 不可替代",
 "电子记录 物种数据",
 "观察数据 Daru研究",
 "采样不当 数据偏差",
 "指导公民 生物应用",
 "That-means 语法拼写",
 "spellchecker 不顾语境",
 "精确定义 区分近义",
 "词源用法 偶尔查阅",
 "阅读乐趣 浏览词典",
 "won赢得 马拉松",
 "regularly定期 开始跑步",
 "training训练 双马拉松 -动物自然",
 "hated讨厌 无聊慢跑",
 "achievement成就 显得微小 -动物自然",
 "reason理由 大狗追赶",
 "turned-to 转向骑行",
 "dreamed-of 梦想参赛",
 "borrowed借 妹妹单车",
 "problem问题 上坡山谷",
 "challenges挑战 从未面对",
 "passed超过 百名骑手",
 "appealing吸引 兴趣减退",
 "matured成熟 认识改变",
 "goals目标 自我设定",
 "engineering工程 技术短语",
 "functional功能 修饰结构",
 "to-give 目的状语 不定式作目的状语 -不定式作宾语",
 "closed紧闭 形容词作表语 -过去分词作定语",
 "walks带领 三单形式",
 "for-the-first-time 固定搭配",
 "favorites喜爱 名词单复数 可数名词复数 -时态语态 -一般现在时 -主谓一致 -心理情感",
 "stand-as 作为成就",
 "which-that 先行词物",
 "richness丰富 of宾语",
 "公园美术 作品感想 -记叙文",
 "Gunter 暴风滞留",
],
N25: [
 "大宪章 Hereford 应用文 -体裁判断",
 "Severn河 环绕城镇",
 "Cornish-pie 港口美食",
 "患病儿童 医院学校",
 "多重角色 教练顾问",
 "指代关系 不布置作业 -词义猜测",
 "心怀希望 梦想延续",
 "订单暴增 植物网店 -饮食美食",
 "提升效率 植物环境 -饮食美食",
 "反复练习 医生律师 -饮食美食",
 "Plants-Boost-Mood 标题 -饮食美食",
 "南非成长 食物短缺",
 "wastED 唤醒意识",
 "边角食材 菜品构成",
 "如期结束 短期实验",
 "家庭志愿 凝聚家人 -人物故事",
 "更有时间 志愿感受",
 "五十五岁 记忆健康",
 "青少年志愿 成绩自信",
 "发现天赋 家庭联结",
 "exercise锻炼 开始健身",
 "wake-up警醒 形容词辨析 -名词辨析",
 "ultimately最终 接受手术",
 "make-a-change 做出改变",
 "healthy健康 生活方式",
 "passion热情 举重爱好",
 "fitness健身 爱好者",
 "grow肌肉 社交粉丝",
 "no-reason 没有理由",
 "stepping-stone 垫脚石 -环境保护",
 "Help帮助 激励他人",
 "shared分享 成功更甜",
 "goal目标 感觉良好",
 "doubters质疑者 证明错误",
 "inspiration灵感 社交榜样",
 "where地点 浙江乡村",
 "central中央 形容词作定语 -名词作宾语",
 "prepared-for 为之准备",
 "adapt-and-learn 并列动词",
 "found-myself 宾补结构",
 "scent-is 一般现在时",
 "chance-to-discover 发现奇观",
 "absence-absence 无雾霾",
 "afternoons下午 复数形式",
 "left晾晒 阳光味道",
 "催稿信 邮件 询问进展 -征文投稿 -投稿",
 "名字挑战 国际学生",
],
}

EXPECTED = {SA: 6, SB: 6, NA: 6, HA: 4, HB: 4, SH: 6,
            N26: 67, N24: 67, N25: 47}
OPS = {}
for rel, rows in ROWS.items():
    assert len(rows) == EXPECTED[rel], (rel, len(rows))
    for i, row in enumerate(rows):
        toks = row.split()
        add = [t for t in toks if not t.startswith("-")]
        remove = [t[1:] for t in toks if t.startswith("-")]
        assert len(add) >= 2, (rel, i + 1, row)
        OPS[(rel, i + 1)] = (add, remove)
assert len(OPS) == 213, len(OPS)

eng.OPS = OPS
eng.NEW_FILES = [SA, SB, NA, HA, HB, SH]
eng.LOW_FILES = [N26, N24, N25]
eng.KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
                "名词性从句", "定语从句", "应用文", "读后续写",
                "概要写作", "投诉信", "道歉信", "通知", "日记",
                "影评", "海报", "启事", "便条", "调查报告",
                "演讲稿", "书评", "比较级", "最高级", "书信",
                "表语从句", "现在分词", "非谓语动词", "报告"]
eng.PARENT_RULES = eng.PARENT_RULES + [
    # v9.70 规则 (引擎为 v9.69 版, 在此补齐)
    ("让步倒装", "倒装"), ("only倒装", "倒装"),
    ("比较级重复", "比较级"),
    ("寻物启事", "启事"), ("电影海报", "海报"),
    ("口头通知", "通知"), ("书面通知", "通知"),
    # v9.71 规则
    ("EXACT:请假条", "便条"), ("EXACT:留言条", "便条"),
    ("EXACT:招领启事", "启事"), ("EXACT:招募启事", "启事"),
    ("EXACT:形容词比较级", "比较级"),
    ("EXACT:不规则比较级", "比较级"),
    ("EXACT:多音节比较级", "比较级"),
    ("EXACT:比较级修饰语", "比较级"),
    ("EXACT:比较级and比较级", "比较级"),
    ("EXACT:the加比较级", "比较级"),
    ("EXACT:副词比较级", "比较级"),
    ("EXACT:形容词最高级", "最高级"),
    ("EXACT:多音节最高级", "最高级"),
    ("EXACT:the加最高级", "最高级"),
    ("EXACT:限制性定语从句", "定语从句"),
    ("EXACT:电子邮件", "邮件"),
    ("EXACT:邀请信", "书信"), ("EXACT:建议信", "书信"),
    ("EXACT:感谢信", "书信"), ("EXACT:申请信", "书信"),
    ("EXACT:道歉信", "书信"), ("EXACT:投诉信", "书信"),
    ("EXACT:推荐信", "书信"), ("EXACT:告知信", "书信"),
    ("EXACT:投稿信", "书信"), ("EXACT:倡议信", "书信"),
    ("EXACT:分享信", "书信"), ("EXACT:致歉信", "书信"),
    ("EXACT:回信", "书信"),
    # v9.72 规则
    ("EXACT:约稿信", "书信"), ("EXACT:看法信", "书信"),
    ("EXACT:调查报告", "报告"),
    # v9.73 新增精确规则
    ("EXACT:求助信", "书信"), ("EXACT:询建议信", "书信"),
    ("EXACT:应聘信", "书信"), ("EXACT:汇报信", "书信"),
    ("EXACT:介绍信", "书信"), ("EXACT:催稿信", "书信"),
]

# 引擎 main() 的分组标签为 v9.69 文案, 仅打印用途, 数据不受影响
if __name__ == "__main__":
    eng.main()
