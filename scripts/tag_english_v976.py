#!/usr/bin/env python3
"""StudyBot v9.76 Lane D: 英语细标签细化。

基线 origin/main=e05bd79 (v9.75 final)。英语全库4232题, tags均值7.327,
checkpointTags非空0, 重复标签0。
1. v9.75新入库英语58题逐题细化: 湖北八校听力20/阅读15/写作2、
   湖南写作A5/B4、新闻阅读12, 每题+2细标签 (问法子类/证据细节/
   语法结构/主题, 另父标签补齐)。
2. 存量低标签三卷细化 (新入库卷外全库最低梯队): 2025新高考I卷
   67题(5.657)、2022全国甲卷52题(5.712)、2026海淀44题(5.750),
   共163题逐题+2细标签。手工合计221题。
3. 父/同义标签补齐 (子类确凿才补): 沿用v9.69-v9.75全部规则;
   新增精确规则5条: 劝说信/商讨信->书信 (湖南B2/B4邮件体裁),
   which定语从句->定语从句, that表语从句->表语从句,
   让步状语省略->状语从句 (海淀13 Though hesitant)。
   新题证据触发: 定语从句 (湖北写作1/湖南A1/A2/A4/A5/B1/B2),
   状语从句 (湖北写作2 after时间/湖南A2 if条件/B3 as原因),
   名词性从句 (湖南A4 that表语、B2 that宾语), 倒装 (湖北写作1/
   湖南A5 not only), 强调句 (湖北写作2/2025I-67), 虚拟语气
   (湖南B4 suggest), 现在分词 (湖南B3), 过去分词 (湖南B1),
   书信 (湖南邀请/推荐/劝说/商讨/分享信父标签)。
4. 误打修正: 湖北听力17-20 对话理解删除 (Text10独白, 已有独白
   理解); 2025I-3 天气自然删除 (修窗户), 6 校园学习/校园生活
   删除 (学区超速), 32-35 动物自然删除改环境保护 (微塑料),
   37 购物消费/说明文、38 教育学习/说明文、39 饮食美食/说明文
   删除 (七选五咖啡馆人物篇, 说明文与36/40不一致), 43 形容词
   辨析/购物消费删除改动词辨析 (store), 53 动词辨析/科技与创新
   删除改名词辨析 (belongings), 66 征文投稿/投稿删除 (给Jenny
   邮件选栏目, 非投稿, 改看法信/邮件); 2022甲1-3 说明文改应用文
   (剧院演出信息), 4-6 科技与创新改动物自然 (凤头鹦鹉实验),
   8-11 说明文改记叙文 (Ginni南极之旅), 24 动词辨析改形容词
   辨析 (thrilled), 26 副词辨析改名词辨析 (Flora); 海淀21-23/
   28-30 人物故事删除 (留学项目/声音研究), 35-39 小标题选择
   删除 (七选五句子选项, 非小标题)。
只改 tags 字段, checkpointTags 保持原样 (英语题全空/无此字段者
不新增), 非 tags 字段0差异; 三镜像同步并验 md5。
引擎复用 scripts/tag_english_v969.py (OPS/规则注入后运行其 main)。
用法: python3 scripts/tag_english_v976.py [--dry-run]
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tag_english_v969 as eng

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIS = "mock-papers/2026-hubei-baxiao-listening-english.json"
READ = "mock-papers/2026-hubei-baxiao-reading-english.json"
HW = "mock-papers/2026-hubei-baxiao-writing-english.json"
HA = "mock-papers/2026-hunan-writing-a-english.json"
HB = "mock-papers/2026-hunan-writing-b-english.json"
NEWS = "mock-papers/2026-news-reading-english.json"
N25 = "papers-structured/2025-newgaokao1-english.json"
J22 = "papers-structured/2022-jia-english.json"
HD = "mock-papers/2026-haidian-english.json"

# 每行一题 (按卷内英语题序): 空格分隔新增标签, -前缀为移除误打标签
ROWS = {
LIS: [
 "小声说话 孩子睡觉",
 "报告优先 改约明日",
 "改约三点半 教授会面",
 "断腿术后 医院复诊",
 "美术馆问路 陌生人关系",
 "销售部空调 会前修好",
 "紧急维修优先 午饭前空调",
 "三百人聚会 White-Room",
 "Pine-Room容量不足 旧书占地",
 "婉拒聚会 准备发言",
 "订三十送十三 披萨数量错",
 "重送三十个 免费保留",
 "多次致歉 承认失误",
 "历史补课 同学互助",
 "病假缺课 伦敦病后",
 "推迟一小时 七点见面",
 "最受欢迎票 三十九镑 -对话理解",
 "艺术教师创馆 法国国王 -对话理解",
 "华盛顿分馆 二零零八开业 -对话理解",
 "发放指南 博物馆商店 -对话理解",
],
READ: [
 "现场演出 莎士比亚故居",
 "西班牙语原作 聂鲁达诗集",
 "文学爱好者 阅读建议",
 "吉祥笔画 算命取名",
 "美国口音 搁置中文名",
 "不安全感 回归自我",
 "接纳自我 书法启示",
 "立法推动 毕业要求",
 "预算信用 日常理财",
 "of-no-avail 无效词义",
 "借款减少 持久价值",
 "可持续食物 城市农场",
 "每日日记记录 投入收获",
 "延长设施寿命 降低碳足迹",
 "碳足迹对比 研究结论",
],
HW: [
 "which非限制性定语从句 not-only倒装",
 "强调句 after时间状语从句",
],
HA: [
 "which非限制性定语从句 where定语从句",
 "which非限制性定语从句 if条件状语从句",
 "that定语从句 不定式作目的状语",
 "which非限制性定语从句 that表语从句",
 "which定语从句 not-only倒装",
],
HB: [
 "where非限制性定语从句 过去分词作状语",
 "that宾语从句 where定语从句",
 "现在分词作状语 as原因状语从句",
 "虚拟语气 疑问词不定式",
],
NEWS: [
 "公共空间不足 拉各斯公园",
 "漠视气候 改变观念",
 "转换策略 垃圾场建园",
 "小行动大改变 行动带动他人",
 "校园通行证 课程活动",
 "are-affiliated-with 关联词义",
 "招生闲置 双赢局面",
 "二百岁寿命 代际分歧",
 "照片姓名 顺序颠倒",
 "每年生日卡 长期感恩",
 "保护军民 国际援助",
 "身份确认主旨 日记难民",
],
N25: [
 "海关表格 安检之前",
 "商科硕士 毕业深造",
 "玻璃开裂 叫维修工 -天气自然",
 "雪况完美 人有点多",
 "石桥前方 大剧院方向",
 "学区超速 四十五英里 -校园学习 -校园生活",
 "周三早放学 两点半",
 "高中毕业后 老同学重逢",
 "Grace晚餐 Jennifer赴约",
 "先问候Grace 再买饮料",
 "新闻节目减少 晚间新闻",
 "真人秀浪费时间 戏剧不真实",
 "节目教育性 愿望表达",
 "本地高中教师 Cathy身份",
 "观摩课堂 做笔记",
 "成年人生活 职场了解",
 "学校社区关系 项目目标",
 "山谷城市 地点定位",
 "海拔高度 标志数字",
 "艺术改变 项目成功",
 "公路排放占比 图表计算",
 "火车电气化 绿色转型",
 "加快绿能 可再生能源",
 "虚构人物 写作开头",
 "写作不重要 兴趣缺失",
 "staggering惊叹 精彩习作",
 "教学相长 学生启示",
 "行人减少 家长接送",
 "宜居城市 Jane-Jacobs",
 "运动无效 汽车导向城市",
 "匆匆赶路 标题选择",
 "微塑料实例 深海南极雪 环境保护 -动物自然",
 "硬水煮沸 碳酸钙含量 环境保护 -动物自然",
 "瓶装水含量 问题严重 环境保护 -动物自然",
 "升级水厂 应用建议 环境保护 -动物自然",
 "not-only倒装 咖啡馆微笑",
 "喊杯上名字 顾客取饮 -购物消费 -说明文",
 "提前到岗 为学生做咖啡 -教育学习 -说明文",
 "一天好开始 笑容好心情 -饮食美食 -说明文",
 "服务十七年 留守热爱",
 "emptying-out 清空旧居",
 "搬入公寓 关键物品",
 "动词辨析 租地存放 -形容词辨析 -购物消费",
 "stuffed塞满 旧物满屋",
 "valuable值钱 垃圾填埋",
 "additional-photos 更多照片",
 "move-day 搬家临近",
 "description描述 讨厌花瓶",
 "Encouraged鼓舞 继续发布",
 "visits来访 混乱亮光",
 "spare-landfill 少进填埋场",
 "encountered结识 陌生他人",
 "名词辨析 belongings物品 -动词辨析 -科技与创新",
 "take-joy-in 欣慰之情",
 "appreciating欣赏 旧物去向",
 "围棋起源 四千年历史",
 "最高级 二元游戏",
 "hope-to-do 视觉呈现",
 "guidance引导 陷阱跟随",
 "personalities性格 弱点暴露",
 "tries第三人称 尊重对手",
 "by差额 一两分差距",
 "strategic战略 棋子布局",
 "并列主语 黑白平衡",
 "digitally数码生成 丝网印刷",
 "看法信 邮件 栏目选择理由 -征文投稿 -投稿",
 "强调句 兄弟丧妻 Toby陪伴",
],
J22: [
 "应用文 St-Davids-Hall -说明文",
 "应用文 喜剧俱乐部 -说明文",
 "应用文 最古老剧院 -说明文",
 "动物自然 工具取坚果 -科技与创新",
 "动物自然 圆孔放球 -科技与创新",
 "动物自然 触觉线索 -科技与创新",
 "形状分类 鹦鹉选工具",
 "take-the-plunge 挑战新事 记叙文 -说明文",
 "廉价船票 南极决定 记叙文 -说明文",
 "珍贵土地 保护南极 记叙文 -说明文",
 "童年梦想 退休圆梦 记叙文 -说明文",
 "六十年代景点 海港海滩",
 "旧渡船情结 不舍告别",
 "传统流失 现代化代价",
 "年轻又古老 城市魅力",
 "餐馆出丑 礼仪提示",
 "筷子禁忌 直插交叉",
 "墨西哥手抓餐 餐具不适",
 "盐胡椒请求 葡萄牙禁忌",
 "比较级结构 久居融入",
 "companionship陪伴 驱散孤独",
 "reservations顾虑 约会保留",
 "learned得知 猫狗宠物",
 "形容词辨析 thrilled高兴 -动词辨析",
 "worried担心 三狗太多",
 "名词辨析 Flora猫名 -副词辨析",
 "walked遛狗 共同散步",
 "catch-breath 喘口气",
 "so-soon 进展太快",
 "in-that-moment 倒水喂狗",
 "continued继续 约会相处",
 "leg腿部手术 爬楼担忧",
 "constantly不断 伤口撕裂",
 "left离开 搬来同住",
 "worked-fine 一切顺利",
 "respected尊重 Flora空间",
 "caring照顾 团队协作",
 "delight欣喜 戒指求婚",
 "need需要 不必下跪",
 "water喂水 首尾呼应",
 "徒步旅程 丝绸之路",
 "who主语 失明年龄",
 "held举办 一带一路论坛",
 "a-friend-of-his 泛指朋友",
 "protection保护 环境宣传",
 "多音节比较级 meaningful意义",
 "has-walked 五年徒步",
 "highest最高 乞力马扎罗",
 "from-to 西安喀什",
 "planning计划 五月徒步",
 "so-that结构 both-sides",
 "倡议短文 not-only倒装",
],
HD: [
 "eager渴望 港口散步",
 "tripped绊倒 鹅卵石街",
 "fell-flat 脸朝地摔倒",
 "kicked-in 本能反应",
 "handkerchief手帕 蕾丝边",
 "insisted坚持 不怕弄脏",
 "otherwise原本 糟糕一天",
 "expectation期待 不求回报",
 "sacrificing牺牲 擦血手帕",
 "reminder提醒 善意纪念",
 "from来源 钢琴声传出",
 "had-been 钢琴家梦想",
 "让步状语省略 hesitant犹豫",
 "was-threatened 消防员健康",
 "to-monitor 监测毒烟",
 "指挥中心 彩色警报",
 "truly真正 挽救生命",
 "what宾语从句 批评学习",
 "takes练习 优雅回应",
 "状语从句省略 批评成长",
 "学术成绩要求 报名条件 -人物故事",
 "课程选择 推荐选课 -人物故事",
 "校外住宿折扣 ISA住房 -人物故事",
 "铅笔盒 热爱文字",
 "填字游戏 职业尊重",
 "洞察积极 父亲形象",
 "矛盾统一 内心平和",
 "麦克风音质 听者判断 -人物故事",
 "控制变量 声音研究 -人物故事",
 "还原但有意义 研究评价 -人物故事",
 "curated精选组织 网络呈现",
 "相似强化 在线身份",
 "skeptical怀疑 数字呈现",
 "互联时代 身份标题",
 "持续负面暴露 无益身心 -小标题选择",
 "焦虑抑郁 研究显示 -小标题选择",
 "压力循环 刷屏无助 -小标题选择",
 "读书更难 社媒滚动 -小标题选择",
 "现实行动 贡献力量 -小标题选择",
 "汽车撞入厨房 祖父事故",
 "感恩所有 不纠结缺失",
 "remain-significant判断 小事不重要",
 "文化交流 多样性共情",
 "青年担当 校园改善行动",
],
}

EXPECTED = {LIS: 20, READ: 15, HW: 2, HA: 5, HB: 4, NEWS: 12,
            N25: 67, J22: 52, HD: 44}
OPS = {}
for rel, rows in ROWS.items():
    assert len(rows) == EXPECTED[rel], (rel, len(rows))
    data = json.load(open(os.path.join(ROOT, "shared-data", rel),
                          encoding="utf-8"))
    qs = [q for q in data["questions"] if q.get("subject") == "英语"]
    assert len(qs) == len(rows), (rel, len(qs))
    for q, row in zip(qs, rows):
        toks = row.split()
        add = [t for t in toks if not t.startswith("-")]
        remove = [t[1:] for t in toks if t.startswith("-")]
        assert len(add) >= 2, (rel, q["no"], row)
        for t in add:
            assert t not in q.get("tags", []), (rel, q["no"], t)
        for t in remove:
            assert t in q.get("tags", []), (rel, q["no"], t)
        OPS[(rel, q["no"])] = (add, remove)
assert len(OPS) == 221, len(OPS)

eng.OPS = OPS
eng.NEW_FILES = [LIS, READ, HW, HA, HB, NEWS]
eng.LOW_FILES = [N25, J22, HD]
eng.KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
                "名词性从句", "定语从句", "应用文", "读后续写",
                "概要写作", "投诉信", "道歉信", "通知", "日记",
                "影评", "海报", "启事", "便条", "调查报告",
                "演讲稿", "书评", "比较级", "最高级", "书信",
                "表语从句", "现在分词", "非谓语动词", "报告",
                "求助信", "邀请信", "建议信", "介绍信", "分享信",
                "广播稿", "开幕辞", "宾语从句", "过去分词",
                "动名词", "不定式", "被动语态", "倡议书"]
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
    # v9.73 规则
    ("EXACT:求助信", "书信"), ("EXACT:询建议信", "书信"),
    ("EXACT:应聘信", "书信"), ("EXACT:汇报信", "书信"),
    ("EXACT:介绍信", "书信"), ("EXACT:催稿信", "书信"),
    # v9.74 规则
    ("EXACT:not-only倒装", "倒装"),
    ("EXACT:书评写作", "书评"),
    # v9.75 规则
    ("EXACT:that定语从句", "定语从句"),
    ("EXACT:when定语从句", "定语从句"),
    ("EXACT:where定语从句", "定语从句"),
    ("EXACT:that宾语从句", "宾语从句"),
    ("EXACT:how宾语从句", "宾语从句"),
    ("EXACT:what宾语从句", "宾语从句"),
    ("EXACT:whether宾语从句", "宾语从句"),
    # v9.76 新增精确规则
    ("EXACT:劝说信", "书信"), ("EXACT:商讨信", "书信"),
    ("EXACT:which定语从句", "定语从句"),
    ("EXACT:that表语从句", "表语从句"),
    ("EXACT:让步状语省略", "状语从句"),
]

# 引擎 main() 的分组标签为 v9.69 文案, 仅打印用途, 数据不受影响
if __name__ == "__main__":
    eng.main()
