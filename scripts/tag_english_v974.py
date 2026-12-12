#!/usr/bin/env python3
"""StudyBot v9.74 Lane D: 英语细标签细化。

基线 01539ee (v9.73 final)。英语全库4135题, tags均值7.131,
checkpointTags非空0。
1. v9.73新入库英语62题逐题细化: Lane A应用文A2 6/B2 5/求助信5/
   读后续写6/时文七选五5+邀请信1/概要写作4 + 小红书第7批书评1/
   听力19 (缺2号)/七选五10, 每题+2细标签 (子类要点/语义场/
   语法结构/主题, 另父标签补齐)。
2. 存量低标签三卷细化 (新入库卷外全库最低): 2024朝阳二模44题
   (5.523)、2025广州47题(5.553)、2023新高考I卷67题(5.567),
   共158题逐题+2细标签 (问法子类/选项词义/语法结构/主题)。
3. 父/同义标签补齐 (子类确凿才补): 沿用v9.69-v9.73全部规则,
   新增 not-only倒装->倒装、书评写作->书评。
   新题证据触发: 倒装 (应用文A2-5/B2-3 not only), 强调句
   (B2-2), 定语从句/非限制性定语从句 (A2-1/A2-6 among which/
   B2-3/求助信2/求助信5 where), 现在分词 (时文05-6 Knowing
   that), 书评 (小红书书评1经父规则), 现在分词完成式
   (朝阳11 Having won)。
4. 误打修正: 七选五15 阅读理解删除 (时文05五题+小红书七选五
   十题, 七选五不冒充阅读理解, 沿既有口径); 概要写作4 重复
   标签去重; 朝阳11 时态语态/现在完成时/完成时/主动语态删除
   (Having won为现在分词完成式作状语), 31 书评/心理情感删除
   (宇宙膨胀说明文气球类比); 广州35 观点态度/作者态度删除
   (Fletcher建议判断); 2023新I-16 身份关系判断删除 (队员
   国籍), 17 餐饮美食/饮食美食删除 (篮球队), 41 教育学习
   删除 (背人完赛), 57 不定式作目的状语->不定式作宾语
   (decide whether to bite), 65 现在分词作状语->现在分词作
   宾补 (be left wanting)。
5. 薄弱考点证据补打: 见3。中文提及未打全库复查: 虚拟语气/
   情态动词/名词性从句/表语从句/状语从句/读后续写/概要写作/
   投诉信/道歉信/演讲稿/调查报告均0; 倒装余2处为既有不补项
   (2024新II-37空考名词复数、强调专项6 that后不倒装);
   海报3/通知5/启事1/日记2为阅读或活动内容词, 非写作体裁
   不补; 比较级/最高级提及为错项讨论/无比较级形容词/最高级
   后定语从句, 不补; 现在分词余2处 (2022乙卷改错整题、
   牛栏山51宾补) 非本轮卷不补。便条8/影评2/海报4/日记5/
   调查报告6/投诉信7/道歉信6/通知9/启事10为真稀缺, 无新
   证据不编造。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags
字段0差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
引擎复用 scripts/tag_english_v969.py (OPS/规则注入后运行其 main)。
用法: python3 scripts/tag_english_v974.py [--dry-run]
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tag_english_v969 as eng

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A2 = "mock-papers/2026-national-writing-a2-english.json"
B2 = "mock-papers/2026-national-writing-b2-english.json"
HELP = "mock-papers/2026-writing-help-english.json"
CONT = "mock-papers/2025-continuation-ermo-english.json"
SH = "mock-papers/2026-shiwen05-seven-english.json"
SUM = "mock-papers/2020-jingan-summary-english.json"
STONE = "mock-papers/mock-xhs7-eng-book-review-stone.json"
LIS = "mock-papers/mock-xhs7-eng-listening-g3.json"
SEVEN = "mock-papers/mock-xhs7-eng-qixuanwu-rise2.json"
CY = "mock-papers/2024-chaoyang-english2.json"
GZ = "mock-papers/2025-guangzhou-english.json"
N23 = "papers-structured/2023-newgaokao1-english.json"

# 每行一题 (按卷内英语题序): 空格分隔新增标签, -前缀为移除误打标签
ROWS = {
A2: [
 "非限制性定语从句 街摊烟火",
 "汤圆粽子 合作交流",
 "how宾语从句 可再生能源",
 "微笑保安 扛行李",
 "not-only倒装 深呼吸心态",
 "among-which 非限制性定语从句",
],
B2: [
 "situated状语 免费参观",
 "强调句 英译经典",
 "not-only倒装 非限制性定语从句",
 "原创投稿 邮箱参赛",
 "家传文物展 自制文物",
],
HELP: [
 "It-is-hard句式 筛选内容",
 "非限制性定语从句 两难抉择",
 "I-wonder-if句式 减压建议",
 "名师答疑 互动平台",
 "where定语从句 沉浸氛围",
],
CONT: [
 "失败暂时 按己节奏",
 "北极熊融冰 忘词掌声",
 "致电Sarah 课堂参与",
 "豪车现身 球场翻新",
 "灰夹克爸爸 非不信任",
 "借红帽子 Henry展颜",
],
SH: [
 "practical-ways 四法总起 -阅读理解",
 "measurable期限 跟踪进度 -阅读理解",
 "碎片学习 祈使标题 -阅读理解",
 "固定型思维 视错为机 -阅读理解",
 "学习伙伴 分享庆祝 -阅读理解",
 "现在分词作状语 美食民俗",
],
SUM: [
 "费时麻烦 黑客攻击",
 "怕裁员 强制休假",
 "栖息地缩小 村民收益",
 "脉搏皮温 提前预防",
],
STONE: [
 "国王石块 搬石责任",
],
LIS: [
 "手表走时 换新收据",
 "电脑打印机 合计付款",
 "法国申请 英美之外",
 "律师离职 环游写小说",
 "规划技能 尝试新食物",
 "洗菜煮蛋 不求完美",
 "官方页面 现场演出",
 "提前半小时 咖啡见面",
 "短信邀请 订票分工",
 "自行车修理 讨厌公交",
 "机器人设计 图形设计",
 "无需换装 简单实用",
 "澳洲营期 十月整月",
 "体育科学 友谊赛",
 "住宿餐饮 机票自付",
 "母校演讲 法律职业",
 "开放日活动 体验领域",
 "坏消息 持续学习",
 "深有回报 无悔选择",
],
SEVEN: [
 "广告优惠 环境影响 -阅读理解",
 "自制礼物 扎染衣物 -阅读理解",
 "节俭承诺 孩子价值观 -阅读理解",
 "最新电子产品 期望落差 -阅读理解",
 "婴儿衣物 省钱减废 -阅读理解",
 "思维激发 老年项目 -阅读理解",
 "交友技能 归属感 -阅读理解",
 "跟随学习 共同话题 -阅读理解",
 "交通障碍 HOP项目 -阅读理解",
 "身心益处 价值成员 -阅读理解",
],
CY: [
 "afford付不起 剖腹产费",
 "be-delivered 接生孩子",
 "dress-wound 包扎伤口",
 "form-a-bond 情感纽带",
 "lose-touch 失去联系",
 "come-across 偶遇重逢",
 "never-ever 从未料想",
 "excited激动 三十年重逢",
 "amazing惊叹 再次相见",
 "make-a-difference 真正影响",
 "现在分词完成式 非谓语动词 -时态语态 -现在完成时 -完成时 -主动语态",
 "improve健康 跑步目的",
 "马拉松精神 年龄无关",
 "attached后置 马面裙腰带",
 "represents三单 哲学概念",
 "被动语态 汉服偏爱",
 "stressful形容词 压力时期",
 "healthier比较 情绪健康",
 "will-happen 好事将至",
 "where关系副词 心态从句",
 "学分抵课 大学单元",
 "实时答疑 在线平台",
 "平均六十五 申请门槛",
 "噎食阴影 害怕重演",
 "拍背急救 异物松动",
 "袖手旁观 假设他人",
 "行动胜言 急救启示",
 "意识之谜 物理学家",
 "跨学科 排除心理学",
 "否定态度 IIT存疑",
 "气球类比 说明文 -书评 -心理情感",
 "counterintuitive 反直觉",
 "metric度量 时空形状",
 "宇宙膨胀 标题判断",
 "好梦推进 当日任务",
 "积极消极 梦境问题",
 "敬畏韧性 相关研究",
 "第二研究 同样结果",
 "顿悟敬畏 收束全文",
 "他人成功 无关喜悦",
 "生活满意 冲突合作",
 "mental-health 心理健康",
 "亲身经历 四十词",
 "成长活动 定语从句",
],
GZ: [
 "课程支持 博物馆教育",
 "提前一周 预约表格",
 "学校教师 读者对象",
 "森林健康 职业起点",
 "无人机数据 森林损害",
 "技术追踪 森林信息",
 "虚假信息 技术警告",
 "总览效应 深刻洞见",
 "discrepancy差异 词义推断",
 "细节增多 VR绘画",
 "测量学习 写作目的",
 "Fletcher研究 段落主旨",
 "阅读论据 三组任务",
 "高估判断 部分信息",
 "建议判断 补充事实 -观点态度 -作者态度",
 "人手奇迹 精准抓握",
 "触屏按钮 复杂活动减少",
 "大脑手部 成就感",
 "类比人类 减少焦虑",
 "传统数字 课堂混合",
 "confirm核对 支票入账",
 "unsure不确定 新员工",
 "appreciated感激 耐心讲解",
 "occupied忙于 分心他事",
 "instructions指示 经理讲解",
 "procedure流程 理解步骤",
 "reflecting反思 预防方法",
 "lead-to 再次求助",
 "repeatedly反复 离开工位",
 "interrupt打断 日常工作",
 "otherwise否则 核心职责",
 "satisfaction满意 客户体验",
 "independent独立 外援之外",
 "importance重要 清晰愿景",
 "end目标 长远规划",
 "an-event 影像大赛",
 "被动语态 全球投稿",
 "themed主题 山海灵性",
 "entries复数 获奖作品",
 "noticeably副词 东方白鹳",
 "diversity名词 物种多样",
 "when关系副词 离巢时刻",
 "wait-for 等待首飞",
 "broader比较 公众参与",
 "to-reconnect 重联自然",
 "实体书店 读书日",
 "功夫表演 交换学生",
],
N23: [
 "下雨改影院 周末计划",
 "mind-bags 照看行李",
 "周六见Bob 时间定位",
 "账单多收 道歉原因",
 "新年礼物 买书商量",
 "取消饭约 电话致歉",
 "当面谈话 坚持面谈",
 "出租车上 二十分钟",
 "抄近路 穿公园",
 "爷爷家 周末去向",
 "旧机票 书中掉出",
 "费城定居 洛杉矶迁出",
 "兄妹关系 Ashley姐妹",
 "记者采访 印第安纳",
 "高强度训练 举重跑步",
 "不同国家 队员构成 -身份关系判断",
 "团队凝聚 每日进步 -餐饮美食 -饮食美食",
 "创办杂志 Idler",
 "内容广泛 历史哲学",
 "订阅推广 首期免费",
 "车型多样 MacBike",
 "租金计算 手刹三档",
 "大坝广场 导览出发",
 "好奇好学 观察自然",
 "生态机器 污泥测试",
 "福州运河 应用例证",
 "自我修复 自然基础",
 "数字极简 简单生活",
 "declutter清理 三十天远离",
 "具体做法 千六百人实验",
 "工具箱 按需取用",
 "误差抵消 群体智慧",
 "小组讨论 非完全独立",
 "讨论过程 后续研究",
 "肯定态度 影响巨大",
 "自我宽恕 写作练习",
 "列优点 个人长处",
 "无论大小 写下善行",
 "交换想法 试做练习",
 "错误成长 非固定性格",
 "finished完赛 背人冲线 -教育学习",
 "delay延迟 背负参赛者",
 "competitor参赛者 背负对象",
 "race比赛 三分之二",
 "stopped停下 帮助同伴",
 "with-aid 搀扶前行",
 "bent-down 弯腰背人",
 "medical-attention 医疗救助",
 "assessed评估 送医检查",
 "pain疼痛 膝盖重伤",
 "confused困惑 善举反响",
 "big-deal 大事",
 "leave丢下 不能离开",
 "meet比赛 陌生人成友",
 "display展现 善良获胜",
 "tasty美味 汤汁鲜肉",
 "to-bite 不定式作宾语 -不定式作目的状语",
 "whether-or 选择搭配",
 "recognized公认 上海故乡",
 "by-hand 手工压制",
 "夹出蒸笼 皮薄不破",
 "their物主 汤汁内容",
 "a-touch 一点甜味",
 "rarely很少 一笼不够",
 "wanting意犹未尽 现在分词作宾补 -现在分词作状语",
 "随机分组 口语练习",
 "写作比赛 巴西家庭",
],
}

EXPECTED = {A2: 6, B2: 5, HELP: 5, CONT: 6, SH: 6, SUM: 4,
            STONE: 1, LIS: 19, SEVEN: 10, CY: 44, GZ: 47, N23: 67}
OPS = {}
for rel, rows in ROWS.items():
    assert len(rows) == EXPECTED[rel], (rel, len(rows))
    data = json.load(open(os.path.join(ROOT, "shared-data", rel),
                          encoding="utf-8"))
    nos = [q["no"] for q in data["questions"]
           if q.get("subject") == "英语"]
    assert len(nos) == len(rows), (rel, nos)
    for no, row in zip(nos, rows):
        toks = row.split()
        add = [t for t in toks if not t.startswith("-")]
        remove = [t[1:] for t in toks if t.startswith("-")]
        assert len(add) >= 2, (rel, no, row)
        OPS[(rel, no)] = (add, remove)
assert len(OPS) == 220, len(OPS)

eng.OPS = OPS
eng.NEW_FILES = [A2, B2, HELP, CONT, SH, SUM, STONE, LIS, SEVEN]
eng.LOW_FILES = [CY, GZ, N23]
eng.KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
                "名词性从句", "定语从句", "应用文", "读后续写",
                "概要写作", "投诉信", "道歉信", "通知", "日记",
                "影评", "海报", "启事", "便条", "调查报告",
                "演讲稿", "书评", "比较级", "最高级", "书信",
                "表语从句", "现在分词", "非谓语动词", "报告",
                "求助信", "邀请信", "建议信", "介绍信", "分享信",
                "广播稿", "开幕辞"]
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
    # v9.74 新增精确规则
    ("EXACT:not-only倒装", "倒装"),
    ("EXACT:书评写作", "书评"),
]

# 引擎 main() 的分组标签为 v9.69 文案, 仅打印用途, 数据不受影响
if __name__ == "__main__":
    eng.main()
