#!/usr/bin/env python3
"""StudyBot v9.78 Lane D: 英语细标签细化。

基线 origin/main=237d90c (v9.77 final)。英语全库4467题, tags均值7.506,
checkpointTags非空0, 重复标签3题 (合肥七选五36/东北三校七选五37,40
逻辑衔接重复, 引擎去重)。v9.77后无新入库英语卷, 本批取全库最低
标签11卷共319题逐题+2细标签 (问法子类/证据细节/答案词语义/语法
结构/主题, 另父标签补齐):
四川字节阅读写作13 (5.00)、合肥阅读七选五19 (5.05)、东北三校阅读
七选五续写19 (5.42)、合肥听力20 (5.75)、丰台高二下44 (5.80)、
四川字节听力20 (5.90)、丰台高二上42 (5.91)、东北三校听力20
(6.05)、雅礼月考47 (6.06)、状语从句专项28 (6.11)、高二期末03
47 (6.23)。
父/同义标签补齐 (子类确凿才补): 沿用v9.69-v9.77全部规则; 新增
精确规则: 慰问信->书信, whom定语从句->定语从句,
what同位语从句->同位语从句, while时间状语从句->时间状语从句。
新题证据触发: 书信 (四川慰问/建议信), 名词性从句 (what主语从句/
省略that宾语从句/that宾语从句), 状语从句 (while时间状语从句),
定语从句 (which/who/where/whom), 比较级 (happier/better),
最高级 (most successful), 倒装 (never否定倒装, 状语专项原有
no sooner/hardly类已打)。
误打修正: 合肥听力17-20/四川听力18-20/东北听力17-20 对话理解
删除 (Text10独白, 已有独白理解); 丰台高二上8 强调句删除
(it was at that time I realized非分裂句, 虚拟语气about time保留);
3题重复逻辑衔接去重。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags
字段0差异; 三镜像同步并验 md5。个位数真稀缺 (影评/海报/日记/
便条/广播稿/开幕辞等) 无新证据不编造。
引擎复用 scripts/tag_english_v969.py (OPS/规则注入后运行其 main)。
用法: python3 scripts/tag_english_v978.py [--dry-run]
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tag_english_v969 as eng

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCR = "mock-papers/2026-sichuan-zijie-reading-writing-english.json"
HFR = "mock-papers/2026-hefei-reading-seven-english.json"
DBR = "mock-papers/2026-dongbei3-reading-seven-continuation-english.json"
HFL = "mock-papers/2026-hefei-listening-english.json"
FTD = "mock-papers/2022-fengtai-english-g2down.json"
SCL = "mock-papers/2026-sichuan-zijie-listening-english.json"
FTU = "mock-papers/2022-fengtai-english-g2up.json"
DBL = "mock-papers/2026-dongbei3-listening-english.json"
YL = "mock-papers/mock-xhs4-eng-yali27-4.json"
ADV = "mock-papers/2025-adverbial-clause-english.json"
F03 = "mock-papers/mock-xhs4-eng-g2-final03.json"

# 每行一题 (按卷内英语题序): 空格分隔新增标签, -前缀为移除误打标签
ROWS = {
SCR: [
 "两百吨污染 海水冷却非驱动",
 "州长支持项目 阻力凸显",
 "环境律师志向 不肯沉默",
 "发声带来改变 角色榜样",
 "exponential快速 工业革命增长",
 "AI借口裁员 常规裁员",
 "观点对比 棋手例子",
 "聊天机器人安全 误信息防范",
 "过度工作压力 合理待遇",
 "AI参与经济 赋权惠人",
 "客观呈现 观点并陈",
 "what主语从句 播客看剧建议",
 "独立主格 that宾语从句 瓷裂纽带",
],
HFR: [
 "friends-only可见 照片权限",
 "发帖前思考 隐私保护建议",
 "媒体叙事反差 真实中国",
 "南通纺织商人 干劲创造力",
 "运木者比喻 幕后不可或缺",
 "二十年记录 讲述中国",
 "disparity机会不均 博物馆机会",
 "融入课程 定期参观",
 "参与度提升 实证支持",
 "多学科联系 有效课堂延伸",
 "亚洲种群增长 谨慎纠偏",
 "温和气候 商业养蜂扩张",
 "强保护政策 种群恢复",
 "趋势澄清 对策提出",
 "揉捏变软 易于塑形",
 "塑形引出 直杆圆心形",
 "potato-wonderland 趣味短语",
 "烘烤后冷却 投入使用前",
 "砂纸打磨 粗糙边缘",
],
DBR: [
 "湖区酒馆小酌 活动信息",
 "夏至日出 历法推测",
 "四处地标 历史底蕴",
 "三天连周末 数省实施",
 "stoke激发 刺激消费",
 "秋假催生旅行 全文主线",
 "抬头看云 不视作理所当然",
 "公众判读云型 AI训练数据",
 "科学杂志 云与气候",
 "深圳AI公务员 福利记录漏洞",
 "伦理守护者 最终决策者",
 "效率与伦理 就业冲击",
 "能否取代公务员 疑问式标题",
 "跳过生日聚会 回避活动举例",
 "提升奖赏敏感度 策略引出",
 "零食犒劳 朋友视频",
 "快乐词汇 积极情绪描述",
 "silver-linings 负面中见积极",
 "while时间状语从句 分号并列",
],
HFL: [
 "心理学选课 周五班",
 "环巢湖骑行 募捐骑行",
 "父母晚餐 超市采购",
 "旧车常坏 试驾电动车",
 "南极纪录片 分享链接",
 "数学专题没把握 家校电话",
 "总体肯定 建设性建议",
 "工作日每天一小时 每周五小时",
 "学校接Bella 母女关系",
 "羽毛球武术舞蹈 体育选择多样",
 "面料薄不耐穿 网购裙子",
 "便宜易替换 不珍惜衣物",
 "少买买好 利钱包地球",
 "珍惜每口食物 爷爷农场",
 "农活循环无休 疲惫感受",
 "周末带孩子 农场体验建议",
 "海外华人家庭 寻根对象 -对话理解",
 "故宫长城 家中故事变体验 -对话理解",
 "身份认同 来自哪里 -对话理解",
 "文化寻根项目 推广讲话 -对话理解",
],
FTD: [
 "heard听见 飞机低鸣",
 "wrong出问题 深夜盘旋",
 "found发现 飞行员开灯",
 "immediately立即 跑去帮忙",
 "task任务 送重病女孩",
 "but转折 光线不够",
 "directions指示 排队照明",
 "成功降落 众人照明",
 "took-off起飞 载女孩就医",
 "positive积极 社区行动评价",
 "which指代乡村 山地滑雪",
 "不规则最高级 Messner-Traverse",
 "介词后宾语从句 成就自豪",
 "is-produced被动 青鸟六幕剧",
 "while加现在分词 寻找青鸟",
 "to-bring使复活 魔法钻石",
 "amaze变形容词 修饰journey",
 "welcomed迎接 神舟十三归来",
 "safely安全着陆 safe变副词",
 "their物主代词 六个月太空探索",
 "礼品卡付费 周日餐馆",
 "工时长报酬低 勉强养家",
 "大面额钞票 给小费",
 "体谅服务员 乐于助人",
 "线上捐款 红十字志愿",
 "Teensgive网站 十二岁以下儿童",
 "TED演讲字幕 双语志愿",
 "线上志愿介绍 疫情毕业季",
 "瞳孔变化 神经疾病筛查",
 "在家测试 瞳孔反应",
 "惠及老年人 后续研究",
 "应用吸引注意力 设计机制",
 "detox戒瘾 数字排毒",
 "应用设计之过 过度使用归因",
 "发挥团队效能 方法总述",
 "认识工作价值 目标认同",
 "开放沟通 递进补充句",
 "分歧处理规则 So因果句",
 "非简单拼凑 激励为要",
 "水泵无用 资源技术缺乏",
 "捐赠匹配需求 长期成长",
 "肯尼亚纺织业 进口衣物冲击",
 "街头食物 捐书儿童",
 "暑假文化节 艺术厅活动",
],
SCL: [
 "交通堵塞 员工会议",
 "创新大赛决赛 闭幕式昨天",
 "未进全国决赛 安慰鼓励",
 "办公楼火灾 电线起因",
 "历史课题优先 遛狗推迟",
 "在家休养一周 医生嘱咐",
 "代做课堂展示 邮件妈妈发",
 "二月下旬 等二十天",
 "采摘成熟豆荚 越摘越产",
 "今年主题垃圾 往年雨林水",
 "旧乐器回收 Talk-Zone演讲",
 "不喜欢电子游戏 Games-Zone",
 "学生半价 三美元票价",
 "邻居告知项目 雨林志愿",
 "记录鹦鹉行为 文字记录难",
 "项目网站视频 最享受活动",
 "吉他演出 慈善筹款",
 "Tony代班主持 致谢讲话 -对话理解",
 "Chris民谣节目 回归主持 -对话理解",
 "线上频道延续 嘉宾答问 -对话理解",
],
FTU: [
 "lasted长久 友谊持续",
 "different不同环境 纽约新生活",
 "build建立友谊 新朋友",
 "time没时间 喝咖啡",
 "call称得上朋友 人数少",
 "communication交流 无接触无交流",
 "experienced体验 美妙感觉",
 "realized意识到 省略that宾语从句 -强调句",
 "connections联系 同事学生",
 "happier更快乐 比较级",
 "to-make逗笑 身体面部表情",
 "successful形容词 最高级",
 "who定语从句 流浪汉先行词",
 "But句首转折 猎人威胁",
 "where定语从句 和平安全之地",
 "介词后动名词 象牙制品",
 "what同位语从句 hydrogen氢",
 "which定语从句 things先行词",
 "清晨七点半 开放前上山",
 "周到服务 White-Carpet-Club",
 "宣传吸引游客 滑雪项目",
 "车祸重伤 轮椅模特梦",
 "turned-a-corner 度过难关",
 "伤疤不自信 付费模特工作",
 "有志者事竟成 模特故事主旨",
 "即时通讯分心 家长担忧",
 "新技术担忧夸大 电子游戏电视",
 "研究者支持 即时通讯态度",
 "一万五千种 药用植物灭绝",
 "it指sustainability 可持续性指代",
 "保护任重道远 药用植物保护",
 "灭绝威胁 最佳标题",
 "选课理由总述 忙碌人群",
 "时间管理秘诀 在线学习成功",
 "安静房间 远离喧闹",
 "小干扰浪费时间 分心提醒",
 "课程知识 职业成功装备",
 "社区学院偏见 四年制落榜说",
 "新闻课教授 记者之路影响",
 "专业未定 非优等生原因",
 "学习方式重于地点 四年制学费",
 "扫码支付 网购便利",
],
DBL: [
 "三双九折 一百零八美元",
 "重大账目错误 Karl被炒",
 "护照钱包忘带 健忘特点",
 "电影无聊 令人反感",
 "爱丁堡旅行 包与戒指",
 "明天二月七日 上海机票",
 "支票不收 信用卡付款",
 "开幕式一小时太长 缩短仪式",
 "大厅安静 听清发言",
 "照顾车祸丈夫 首位发言者缺席",
 "教材短缺五十多本 数量有误",
 "与他人共用教材 建议共用",
 "下周留书 室友借书",
 "老板礼貌 从不呵斥",
 "做午餐三明治 蛋糕专职厨师",
 "心算技能 计算器依赖",
 "建筑众多 系别增至五 -对话理解",
 "英语系最大 全院之最 -对话理解",
 "美国澳大利亚教师 少数英加 -对话理解",
 "周日后天 今天周五 -对话理解",
],
YL: [
 "Signs-of-Our-Community 社区特征主题",
 "设计落地安装 公共区域一等奖",
 "非商业宣传 团队至多两人",
 "乡村缺书 移动图书馆起因",
 "decommissioned退役 不再使用巴士",
 "村民自发帮忙 潜移默化改变",
 "坚持八年 风雨无阻",
 "指出产品缺点 hidden-weaknesses",
 "厌倦虚假完美 心理学家归因",
 "Product-A与B 营销套路例证",
 "反向带货兴起 全文标题",
 "气流直接运动 非气压感应",
 "人耳麦克风对比 原理对比说明",
 "镀金丝宽频 弱声检测",
 "蜘蛛丝启发 听觉设备主旨",
 "拒绝改变非优点 批判思维引出",
 "信念连身份 质疑自我",
 "超越舒适解释 忽略细节风险",
 "如何质疑信念 段首提问",
 "按证据判断 保持或改变立场",
 "resolution新年决心 学车驾照",
 "delayed拖延 预约第一课",
 "missed-my-window 窗口期错过",
 "strangely莫名尴尬 成年学车",
 "judging评判 想象他人目光",
 "convinced说服自己 他人都在前进",
 "comparing比较 与同龄人进度",
 "behind落后 人生进度感",
 "expanded扩大 担忧蔓延",
 "quiet潜藏不安 insecurities不安",
 "practical实际原因 交通费用",
 "burden经济负担 financial-burden",
 "careful仔细规划 careful-planning",
 "pressure自我施压 课时缓解",
 "directions不同方向 人生走向",
 "吐鲁番冷水鱼 近来变化",
 "不定冠词a 看似不可能的渔获",
 "ponds池塘复数 坎儿井养鱼",
 "后置定语 渠道相连",
 "一般现在时被动 融水来源",
 "from遮蔽阳光 shelter-water-from",
 "referring指代 generally-referring-to",
 "where定语从句 高纬高海拔水域",
 "better更好收益 good比较级",
 "to-employ采用模式 attract-sb-to-do",
 "第一步名言 朗读练口语",
 "整理错题学Leo 数学进步感悟",
],
ADV: [
 "疫情聚集传播 赛事取消",
 "even-if让步 合格建议者",
 "not-until结构 周五离校见父母",
 "so-complete-that 雪落声可闻",
 "ever-since结构 依赖植物生存",
 "in-case以防 河边玩耍警告",
 "such-good-English-that 英美长大误认",
 "圣诞临近 孩子兴奋",
 "where引导地点 无水之地",
 "whether-or让步 男女平等对待",
 "where地点从句 借书可见处",
 "no-sooner-than 见父母落泪",
 "be-doing-when 终点线摔倒",
 "if条件句 重读诗歌理解",
 "whatever让步 时间利用改进空间",
 "be-about-to-when 陌生人闯入",
 "until时间从句 真理美被注意",
 "过去完成时主句 灯全熄灭",
 "since时间从句 赴加三年未通音讯",
 "no-matter-how 大雪赶羊回家",
 "however让步 难题求助老师",
 "than比较从句 more-done比较",
 "unless省略 stated菜单供两三人",
 "whatever让步句 公司困难勿求加薪",
 "whether-or-not 派对准时开始",
 "in-order-that 攒币给母亲礼物",
 "never否定倒装 保护海洋不弃",
 "not-long-before 追上队伍",
],
F03: [
 "Hedy-Lamarr 好莱坞演员",
 "青蒿素发现 挽救数百万",
 "四位女性科学家 改变世界共同点",
 "艺术处理议题 Maya-Lin理念",
 "越战纪念墙 阵亡美军姓名",
 "奥巴马总统中心 母亲雕塑安放",
 "触动情感 艺术主题",
 "与家人共处 关怀AI建议",
 "女性家务负担 Akin开发动因",
 "体贴创新 关怀系统特征",
 "未来型AI介绍 全文目的",
 "craving渴望 desiring同义",
 "脑扫描对比 孤独饥饿反应",
 "社交基本需求 饥渴类比",
 "个体差异 修复孤独不易",
 "总有可做之事 推进前行",
 "寻找工具策略 知识补缺",
 "Ask-for-guidance 求教段首句",
 "少有人走之路 尝试新方向",
 "进步源于错误 失败中学习",
 "misfortune不幸 缺脚考拉",
 "noticed注意到 缺一只脚",
 "cover覆盖 袜子护残肢",
 "weight重量 put-weight-on",
 "stop止步 couldnt-stop-there",
 "available可获得 无考拉假体",
 "take-on承接 牙医接案",
 "attempts多次尝试 未果",
 "solution解决办法 邻里寻得",
 "volunteered主动提出 制作假肢",
 "Naturally自然 与牙科不同",
 "model模型 残肢模型先行",
 "freedom行动自由 freedom-of-movement",
 "ordinary平常小事 改变生活",
 "attached装上 跳跃奔跑",
 "by-volunteering 敬老院志愿",
 "located位于 住宅区养老院",
 "whom定语从句 some-of-whom",
 "It-was-the-first-time 参与活动",
 "with分享 share-topics-with",
 "activities活动复数 art-activities",
 "regularly定期 return修饰",
 "was-concerned-that 相处担忧",
 "to-be结果 turn-out-to-be",
 "a不定冠词 make-a-difference",
 "黄山研学 生态旅游感受",
 "父亲开导 U-Mass重新评估",
],
}

EXPECTED = {SCR: 13, HFR: 19, DBR: 19, HFL: 20, FTD: 44, SCL: 20,
            FTU: 42, DBL: 20, YL: 47, ADV: 28, F03: 47}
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
assert len(OPS) == 319, len(OPS)

eng.OPS = OPS
eng.NEW_FILES = [SCR, HFR, DBR, HFL, SCL, DBL]
eng.LOW_FILES = [FTD, FTU, YL, ADV, F03]
eng.KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
                "名词性从句", "定语从句", "应用文", "读后续写",
                "概要写作", "投诉信", "道歉信", "通知", "日记",
                "影评", "海报", "启事", "便条", "调查报告",
                "演讲稿", "书评", "比较级", "最高级", "书信",
                "表语从句", "现在分词", "非谓语动词", "报告",
                "求助信", "邀请信", "建议信", "介绍信", "分享信",
                "广播稿", "开幕辞", "宾语从句", "过去分词",
                "动名词", "不定式", "被动语态", "倡议书", "投稿",
                "慰问信", "回信", "独白理解", "对话理解"]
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
    # v9.76 规则
    ("EXACT:劝说信", "书信"), ("EXACT:商讨信", "书信"),
    ("EXACT:which定语从句", "定语从句"),
    ("EXACT:that表语从句", "表语从句"),
    ("EXACT:让步状语省略", "状语从句"),
    # v9.77 规则
    ("EXACT:回复信", "书信"),
    ("EXACT:who定语从句", "定语从句"),
    ("EXACT:who非限制性定语从句", "定语从句"),
    ("EXACT:which非限制性定语从句", "定语从句"),
    ("EXACT:what主语从句", "主语从句"),
    ("EXACT:only状语前置倒装", "倒装"),
    # v9.78 新增精确规则
    ("EXACT:慰问信", "书信"),
    ("EXACT:whom定语从句", "定语从句"),
    ("EXACT:what同位语从句", "同位语从句"),
    ("EXACT:while时间状语从句", "时间状语从句"),
]

# 引擎 main() 的分组标签为 v9.69 文案, 仅打印用途, 数据不受影响
if __name__ == "__main__":
    eng.main()
