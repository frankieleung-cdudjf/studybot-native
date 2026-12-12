#!/usr/bin/env python3
"""StudyBot v9.77 Lane D: 英语细标签细化。

基线 origin/main=68b7cb7 (v9.76 final)。英语全库4354题, tags均值7.405,
checkpointTags非空0, 重复标签1处 (淄博七选五39 逻辑衔接重复, 引擎去重)。
1. 近期新入库英语122题逐题细化: 抖音江淮十校55+范文合集8 (bc04a09,
   v9.76 engtags基线后并入) 与 v9.76 Lane A 59题 (黑吉辽蒙写作16/
   重庆听力20+写作2/淄博阅读15+七选五续写6), 每题+2细标签
   (问法子类/证据细节/范文语法结构/主题, 另父标签补齐)。
2. 存量低标签三卷细化 (近期新卷外全库最低梯队): 2026大连八校67题
   (5.746)、2024新高考II卷67题(5.761)、2026 Z20联盟67题(5.791),
   共201题逐题+2细标签。手工合计323题。
3. 父/同义标签补齐 (子类确凿才补): 沿用v9.69-v9.76全部规则;
   新增精确规则: 回复信->书信, who定语从句/who非限制性定语从句/
   which非限制性定语从句->定语从句, what主语从句->主语从句,
   only状语前置倒装->倒装。新题证据触发: 书信 (黑吉辽蒙邀请/推荐/
   建议/分享/感谢/介绍信及回复信父标签), 定语从句 (which/who/where
   非限制性等), 状语从句 (as/since/while/though/given-that),
   名词性从句 (that/how宾语、what/it形式主语主语从句), 倒装
   (not-only/only/Small-as让步), 强调句 (范文1/4), 虚拟语气
   (哈市演讲suggest省略that宾语从句), 现在/过去分词作状语/定语,
   投稿 (征文投稿父标签)。
4. 误打修正: 重庆听力18-20 对话理解删除 (Text10独白); 淄博39
   重复逻辑衔接去重; 江淮听力6/7 听力长对话/独白斜杠标签改对话
   理解、20改独白理解; 大连3 心理情感、7 社会生活、17-20 日常
   对话/社会交往删除改独白理解 (Text10独白)、35 动物自然删除
   (丘吉尔镇); 2024II 1-3 说明文/环境保护改应用文/户外步行
   (步行活动信息), 4-7 人物故事删除 (BART故事亭), 12-15 文化
   艺术/说明文改书评 (推荐AI之书), 21/25 教育学习删除,
   43 不定式作目的状语改不定式作原因状语 (amazed to find),
   46 记叙文删除改分享信, 64-67 日常对话删除改独白理解
   (领导力讲座); Z20 2 校园学习/教育学习/校园生活/社会生活
   删除改酒店预订 (民宿booking), 8/12/18-20 餐饮美食/饮食美食/
   健康医疗等删除 (美术馆/项目分工/机器人独白), 14-16 家庭
   生活/家庭亲情删除改树屋设计, 31 词义猜测改推理判断,
   36-40 校园生活删除 (家庭教育), 54 形容词辨析改名词辨析
   (hope), 58 名词作宾语改形容词作定语 (faithful),
   66 信息整合删除。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags
字段0差异; 三镜像同步并验 md5。个位数真稀缺 (影评/海报/日记等)
无新证据不编造。
引擎复用 scripts/tag_english_v969.py (OPS/规则注入后运行其 main)。
用法: python3 scripts/tag_english_v977.py [--dry-run]
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tag_english_v969 as eng

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DY = "mock-papers/mock-dy1-eng-jianghuai10-2026.json"
ME = "mock-papers/mock-dy1-eng-model-essays.json"
HA = "mock-papers/2026-heijiliaomeng-writing-a-english.json"
HB = "mock-papers/2026-heijiliaomeng-writing-b-english.json"
HC = "mock-papers/2026-heijiliaomeng-writing-c-english.json"
CL = "mock-papers/2026-chongqing-mingxiao-listening-english.json"
CW = "mock-papers/2026-chongqing-mingxiao-writing-english.json"
ZR = "mock-papers/2026-zibo-reading-english.json"
ZS = "mock-papers/2026-zibo-seven-continuation-english.json"
DL = "mock-papers/2026-dalian8-english-g3.json"
N24 = "papers-structured/2024-newgaokao2-english.json"
Z20 = "mock-papers/2026-z20-english.json"

# 每行一题 (按卷内英语题序): 空格分隔新增标签, -前缀为移除误打标签
ROWS = {
DY: [
 "举行庆祝 计划问法",
 "不满情绪 学校决定",
 "求职面试 行为问法",
 "验血建议 就医场景",
 "三十八元 付款金额",
 "办公室地点 对话理解 -听力长对话/独白",
 "教授忙碌 拒绝原因 对话理解 -听力长对话/独白",
 "惊讶感受 独白理解 -听力长对话/独白",
 "海牛同游 Crystal-River",
 "能见度差 Cooper-River",
 "水温恒定 两地共同点",
 "取得文凭 自豪落泪",
 "两年内毕业 文凭要求",
 "金星激励 小进步符号",
 "有志者事竟成 谚语主旨",
 "减少排放 慢旅行环保",
 "保护传统工艺 慢旅行影响",
 "feasible可行 词义语境",
 "日渐流行 慢旅行前景",
 "等离子体1337秒 法国纪录",
 "超一亿度 稳定性难题",
 "延长维持时间 实验目标",
 "核聚变突破 全文主旨",
 "明确目标分工 小标题句",
 "有效沟通基石 总起句",
 "冲突不可避免 建设性处理",
 "梳理成员差异 优势分工",
 "定期检查反馈 保持一致",
 "副词辨析 刚毕业",
 "intended旨在 过去分词作定语",
 "immersed沉浸 动词辨析",
 "unearthed发现 助人之乐",
 "Fascinated着迷 形容词辨析",
 "tough艰难 形容词辨析",
 "slowly-but-surely 连词辨析",
 "progress进步 动词辨析",
 "accomplishment成就感 名词辨析",
 "setbacks挫折 名词辨析",
 "served-as 短语辨析",
 "perseverance坚持 名词辨析",
 "by-the-end-of 时间短语",
 "passionate-about 形容词辨析",
 "significant重大 形容词辨析",
 "不定冠词a 辅音音素开头",
 "which非限制性定语从句 四世纪洞窟",
 "现在分词作定语 reflecting文明交融",
 "一般现在时 主谓一致involves",
 "副词修饰动词 accurately准确",
 "accessible-to 对公众可及",
 "名词作宾语 survival存续",
 "not-only-but-also 并列结构",
 "enable-sb-to-do 不定式作宾补",
 "形容词作定语 interactive互动",
 "职业规划选修课 while让步状语从句",
 "道歉和解 裂纹花瓶",
],
ME: [
 "What强调结构 歌曲共鸣",
 "现在分词作状语 汉语会话课",
 "not-only倒装 though让步状语从句",
 "it-was-that强调 羽毛球社团",
 "what主语从句 Small-as让步倒装",
 "现在分词作状语 栏目二选一",
 "which非限制性定语从句 分享信",
 "whether宾语从句 课桌整洁之辩",
],
HA: [
 "as原因状语从句 which非限制性定语从句",
 "that宾语从句 who定语从句",
 "since原因状语从句 现在分词作定语",
 "that宾语从句 which非限制性定语从句",
 "that宾语从句 不定式作目的状语",
 "who非限制性定语从句 现在分词作状语",
],
HB: [
 "not-only倒装 how宾语从句",
 "现在分词作定语 that宾语从句",
 "though让步状语省略 how宾语从句",
 "it形式主语 only状语前置倒装",
 "现在分词作状语 过去分词作状语",
],
HC: [
 "it形式主语 现在分词作状语",
 "省略that宾语从句 气候发言",
 "given-that原因状语从句 that宾语从句",
 "现在分词作状语 征文通知",
 "which非限制性定语从句 虚拟语气",
],
CL: [
 "摩托车男子 跟踪对象",
 "纸制品大箱 信封分类",
 "个人纪录 三秒之差",
 "六点起飞 晚高峰干扰",
 "家中看电影 厨房灯光",
 "One-Beach-Road 酒店问路",
 "地铁出行 步行接驳",
 "音乐装饰食物 师生重逢",
 "商店售货员 他人计划干扰",
 "师生关系 讲座幽默",
 "躲避火山 夏威夷撤离",
 "每日看新闻 火山动向",
 "太冷抱怨 同住感受",
 "春假计划 墨西哥之旅",
 "害怕飞行 拒绝出国",
 "学西班牙语一年 简单对话",
 "坎昆海滩 改主意",
 "一九五八首唱 Donna -对话理解",
 "La-Bamba成名曲 史上伟大歌曲 -对话理解",
 "病者让座 Richardson -对话理解",
],
CW: [
 "what主语从句 that宾语从句",
 "that宾语从句 现在分词作状语",
],
ZR: [
 "客观可测 VOC分析",
 "breathprint形成 检测环节",
 "医疗科技期刊 出处判断",
 "一语点醒 Joseph提问",
 "turned-a-deaf-ear 忽视词义",
 "知何为重要 河流节奏",
 "The-Rivers-Pace 标题喻义",
 "东边画廊 艺术掩盖历史",
 "洛杉矶拆迁 发展代价",
 "身份迷失 地标消失",
 "物理空间锚定记忆 不可替代",
 "四维时空 量子时间观",
 "弹簧时钟 纠缠生时",
 "观测创造时间 Verrucci观点",
 "量子关联 探索起源",
],
ZS: [
 "动态稳定 断电跌倒",
 "按能力分类 放弃humanoid",
 "示意意图 转弯示向",
 "类人期望 放松警惕",
 "However转折 全球共识难",
 "who非限制性定语从句 while时间状语从句",
],
DL: [
 "比赛紧张 担心出错",
 "中英翻译 AI用途",
 "三十留六 每人八块 -心理情感",
 "室内跑步机 健身房推断",
 "排除干扰 专注做事",
 "生物考试 同学互助",
 "考前呼吸法 十秒呼气 -社会生活",
 "专注休息 主旨问法",
 "回复邮件 时间占用",
 "只卖饮品 宠物咖啡初衷",
 "首尔宠物咖啡 灵感来源",
 "服务客人 桌间走动",
 "寻找新店址 开分店计划",
 "社媒视频 非研究起点",
 "请教可信之人 研究起点",
 "可靠来源 观点甄别",
 "饮食习惯 多数人决心 独白理解 -日常对话 -社会交往",
 "朋友鼓励 限用手机 独白理解 -日常对话 -社会交往",
 "省出时间 最大震撼 独白理解 -日常对话 -社会交往",
 "展示研究报告 手机减压 独白理解 -日常对话 -社会交往",
 "英国手工 无尺寸限制",
 "八月十一日 展览揭晓",
 "媒体报道 提升知名度",
 "温和点拨 说真话更容易",
 "新手套致谢 奖励诚实",
 "更清晰可感 放慢旅程",
 "诚实耐心 人生主旨",
 "主动专注 后半程下滑小",
 "任务适配水平 两组干预",
 "专注本身胜内容 持续专注",
 "阅读拼图 持续专注活动",
 "海冰减少 拓展观鲸极光",
 "社区接管 港口铁路修复",
 "带解决方案 不要抱怨",
 "危机应对重生 标题结构 -动物自然",
 "急于建议 弊大于利",
 "帮忙驱动力 自身焦虑",
 "先认同后方案 建立联结",
 "好奇谦逊 尊重决定权",
 "行动胜承诺 真诚关怀",
 "effortless毫不费力 摆拍姿势",
 "perfect完美一天 定时票",
 "landmark地标 数百年斜塔",
 "positioned摆姿势 扶塔拍照",
 "eagerly急切 孩子轮候",
 "anxiety焦虑 登顶担忧",
 "slowed放慢 头晕登塔",
 "looking-forward-to 期待已久",
 "unfolded展开 城市脚下",
 "refreshing清爽 凉风拂面",
 "changed改变 观看方式",
 "expectations期待 照片回忆",
 "moments时刻 炎热人群",
 "abandoned放弃 预设一天",
 "living体验 孩子过日子",
 "present-to 赠礼介词",
 "过去时谓语 posted发布图片",
 "过去分词并列 laid平铺",
 "名词复数 replies评论回复",
 "名词形式 enthusiasm热情",
 "what主语从句 庆祝对象",
 "现在分词作结果状语 allowing沉浸",
 "并列主语 手绘兔与字样",
 "不定冠词a 泛指品牌",
 "un前缀 unchanged保持不变",
 "排序三要素 自律好奇反思",
 "撕稿重写 诚信升华",
],
N24: [
 "应用文 户外步行 一点五小时 -说明文 -环境保护",
 "应用文 户外步行 穿着要求 -说明文 -环境保护",
 "应用文 户外步行 周末安排 -说明文 -环境保护",
 "满足乘客需求 故事亭 -人物故事",
 "按长度分类 故事亭 -人物故事",
 "组织故事竞赛 Trost近况 -人物故事",
 "客流量增长 Trost展望 -人物故事",
 "农场到餐桌 BMF优势",
 "植物状态 app信息",
 "环保意识 BMF员工",
 "BMF主要优势 全文主旨",
 "书评 作者能力不足 -文化艺术 -说明文",
 "书评 平实文风 -文化艺术 -说明文",
 "书评 共同管控AI -文化艺术 -说明文",
 "书评 推荐AI之书 -文化艺术 -说明文",
 "停止旅行之问 否定回答",
 "为自己旅行 小标题句",
 "冷门景点 地区替代",
 "错峰出行 小标题句",
 "回馈社区 保护目的地",
 "settle定居 意大利首选 -教育学习",
 "struggled吃力 问路点餐",
 "string-together 串成句子",
 "praised称赞 语言技能",
 "language-barrier 语言障碍 -教育学习",
 "warm-hearted热心 意大利人",
 "remind提醒 关车窗",
 "acts-of-kindness 善举归家",
 "appetite食欲 美食家",
 "traditional-dish 传统菜肴",
 "gather聚餐 周日生日",
 "come-up-with 想出借口",
 "accompanied-by 伴随笑声",
 "disadvantages缺点 意大利生活",
 "forgotten遗忘 聚餐解忧",
 "who非限制性定语从句 亚洲莎士比亚",
 "名词复数 themes共同主题",
 "过去时谓语 were复数主语",
 "be-similar-to 相似介词",
 "后置定语 inspired灵感来源",
 "一般过去时被动 was-built落成",
 "名词形式 visibility知名度",
 "不定式作原因状语 amazed-to-find -不定式作目的状语",
 "句首分词 Recalling回忆",
 "并列谓语 hear-and-see",
 "分享信 公园美术课 -记叙文",
 "错失巴士 Gunter相助",
 "昨晚购物 错过才艺秀",
 "湖边休息 咖啡提神",
 "周末晚餐 周六改期",
 "去外婆家 末班火车",
 "读完章节 喂猫拖延",
 "健身中心 运动求助",
 "坚持锻炼 规律健身",
 "预订餐桌 周五晚餐",
 "八点到店 时间协商",
 "Anderson订位 姓名信息",
 "解释决定 退出小组",
 "四人小组 人数信息",
 "同学关系 课堂项目",
 "一年一次 公园乐队",
 "乡村音乐 今晚演出",
 "先去图书馆 讲座取消",
 "筹办会议 独白理解 -日常对话",
 "与员工交谈 独白理解 -日常对话",
 "接待员Susan 独白理解 -日常对话",
 "重视人际关系 独白理解 -日常对话",
],
Z20: [
 "剩余十五镑 购物午餐",
 "酒店预订 两晚含早 -校园学习 -教育学习 -校园生活 -社会生活",
 "引人入胜 放不下小说",
 "交给专业人员 电工开关",
 "照片辨认 戴帽同桌",
 "邻居关系 新搬入住",
 "带妻子去杂货店 周末采购",
 "毕加索展 展前午餐 -餐饮美食 -饮食美食",
 "现场购票 售票处旁餐厅",
 "过敏非感冒 Bill病因",
 "合作项目 Donaldson课堂",
 "网上检索 Bill分工 -健康医疗 -健康生活",
 "去Joseph家取包 陪同前往",
 "邻居委托 树屋设计 -家庭生活 -家庭亲情",
 "风格多样 小屋神庙 -家庭生活 -家庭亲情",
 "建造更快 折叠小屋 -家庭生活 -家庭亲情",
 "出差见闻 折叠灵感",
 "捕虫供能 Slugbot 独白理解 -餐饮美食 -饮食美食 -日常对话",
 "恶劣环境 独白理解 -餐饮美食",
 "无法排废 Ecobot 独白理解 -餐饮美食 -饮食美食 -日常对话",
 "价格更低 无屏追踪器",
 "减少污染 海洋塑料微塑料",
 "智能生活 栏目判断",
 "艺名致敬偶像 Houdini",
 "逃脱成名 成功之路",
 "揭露骗局 正义责任",
 "不止逃脱艺术 标题覆盖",
 "流行文化引入 Lassie与Garfield",
 "末轮换食物玩具 猫不行动之因",
 "retrieving取来 助人行为",
 "推理判断 只在值得时帮忙 -词义猜测",
 "社交摩擦 道德成长",
 "谄媚AI 误判担责",
 "商业利益冲突 参与度目标",
 "谨慎担忧 跨学科协作",
 "数字风险 家长介入 -校园生活",
 "真诚交谈 了解想法 -校园生活",
 "隐私定位强密码 措施回指 -校园生活",
 "可疑链接陷阱 陌生人识别 -校园生活",
 "开放对话 风险意识总结 -校园生活",
 "tightened发紧 刷录取消息",
 "take-shape 未来成形",
 "lie谎话 自我安慰",
 "measure比较 与他人衡量",
 "borrowed借来 勉强微笑",
 "tired疲惫 眼睛肩膀",
 "version版本 成功自我",
 "eased缓坐 奶奶入椅",
 "bitterly苦笑 镜子真话",
 "ready准备好 看见真相",
 "attention关注 早芽种子",
 "forced奋力 向上生长",
 "fix解决 奶奶话语",
 "名词辨析 hope希望 -形容词辨析",
 "compared比较 滤镜人生",
 "后置定语 named-after命名",
 "形式宾语 Legend-has-it",
 "形容词作定语 faithful忠诚 -名词作宾语",
 "名词形式 presence存在",
 "现在分词作伴随状语 telling故事",
 "Despite让步介词 城市化变迁",
 "一般过去时被动 was-introduced进课堂",
 "un前缀 uncommon不常见",
 "不定冠词a 文化对话",
 "which定语从句 voice先行词",
 "谚语理解 亲身经历 -信息整合",
 "放生抉择 价值成长",
],
}

EXPECTED = {DY: 55, ME: 8, HA: 6, HB: 5, HC: 5, CL: 20, CW: 2,
            ZR: 15, ZS: 6, DL: 67, N24: 67, Z20: 67}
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
assert len(OPS) == 323, len(OPS)

eng.OPS = OPS
eng.NEW_FILES = [DY, ME, HA, HB, HC, CL, CW, ZR, ZS]
eng.LOW_FILES = [DL, N24, Z20]
eng.KEYWORDS = ["虚拟语气", "倒装", "强调句", "情态动词", "状语从句",
                "名词性从句", "定语从句", "应用文", "读后续写",
                "概要写作", "投诉信", "道歉信", "通知", "日记",
                "影评", "海报", "启事", "便条", "调查报告",
                "演讲稿", "书评", "比较级", "最高级", "书信",
                "表语从句", "现在分词", "非谓语动词", "报告",
                "求助信", "邀请信", "建议信", "介绍信", "分享信",
                "广播稿", "开幕辞", "宾语从句", "过去分词",
                "动名词", "不定式", "被动语态", "倡议书", "投稿"]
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
    # v9.77 新增精确规则
    ("EXACT:回复信", "书信"),
    ("EXACT:who定语从句", "定语从句"),
    ("EXACT:who非限制性定语从句", "定语从句"),
    ("EXACT:which非限制性定语从句", "定语从句"),
    ("EXACT:what主语从句", "主语从句"),
    ("EXACT:only状语前置倒装", "倒装"),
]

# 引擎 main() 的分组标签为 v9.69 文案, 仅打印用途, 数据不受影响
if __name__ == "__main__":
    eng.main()
