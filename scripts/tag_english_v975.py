#!/usr/bin/env python3
"""StudyBot v9.75 Lane D: 英语细标签细化。

基线 2fddccb (v9.74 final)。英语全库4174题, tags均值7.251,
checkpointTags非空0, 重复标签2处。
1. v9.74新入库英语39题逐题细化: 读后续写6/应用文A3 5/B3 6/
   七选五20/概要写作2, 每题+2细标签 (子类要点/语义场/语法
   结构/主题, 另父标签补齐)。
2. 存量低标签三卷细化 (新入库卷外全库最低): 2022乙卷52题
   (5.635)、2024全国甲卷52题(5.635)、2021乙卷52题(5.654),
   共156题逐题+2细标签 (问法子类/选项词义/语法结构/主题)。
3. 父/同义标签补齐 (子类确凿才补): 沿用v9.69-v9.74全部规则,
   新增引导词从句子类精确规则7条 (that/when/where定语从句->
   定语从句, that/how/what/whether宾语从句->宾语从句)。
   新题证据触发: 定语从句 (A3-1 that/A3-2 when/A3-4非限制性/
   A3-5 where), 状语从句 (A3-1 when时间/A3-3 because原因),
   名词性从句 (A3-3/B3-1/B3-4 that宾语、B3-5 how宾语、B3-4
   同位语), 现在分词 (A3-2/B3-3现在分词作状语), 倒装
   (A3-4 only部分倒装), 演讲稿/演讲 (B3-6发言稿), 现在分词 (概要1 transforming)。
4. 误打修正: 七选五20 阅读理解删除 (七选五4/5各十题, 七选五
   不冒充阅读理解, 沿既有口径); 概要写作2 重复标签去重;
   B3-6 概要写作删除 (发言稿交流假期作业, 写概要仅作业内容
   非概要写作体裁); 2022乙8-11 旅行探索删除 (无人机巡检
   铁路, 非旅行), 52 建议信/书信删除 (图表讨论短文投稿,
   建议为内容要点非建议信体裁); 2024甲52 旅行探索删除
   (中国交通发展发言稿); 2021乙44 时间状语从句/状语从句/
   连词删除 (not...until+名词短语, until为介词非从句引导词,
   改打not-until结构)。
只改 tags 字段, checkpointTags 保持原样 (英语题全空), 非 tags
字段0差异; 三镜像同步 (shared-data / ios / android) 并验 md5。
引擎复用 scripts/tag_english_v969.py (OPS/规则注入后运行其 main)。
用法: python3 scripts/tag_english_v975.py [--dry-run]
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tag_english_v969 as eng

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONT = "mock-papers/2026-continuation-heijiliao-english.json"
A3 = "mock-papers/2026-national-writing-a3-english.json"
B3 = "mock-papers/2026-national-writing-b3-english.json"
S4 = "mock-papers/2026-seven-choice4-english.json"
S5 = "mock-papers/2026-seven-choice5-english.json"
SUM = "mock-papers/2026-summary-hotspot2-english.json"
Y22 = "papers-structured/2022-yi-english.json"
J24 = "papers-structured/2024-quanguojiajuan-english.json"
Y21 = "papers-structured/2021-yi-english.json"

# 每行一题 (按卷内英语题序): 空格分隔新增标签, -前缀为移除误打标签
ROWS = {
CONT: [
 "群里集结 手术轮护",
 "面包摊合影 小善大不同",
 "文化节展台 众人试筷",
 "试卷肯定 坚韧释怀",
 "北京活力 开学接纳",
 "排队照镜 勇敢宣言",
],
A3: [
 "that定语从句 when时间状语从句",
 "when定语从句 现在分词作状语",
 "that宾语从句 because原因状语从句",
 "only部分倒装 非限制性定语从句",
 "where定语从句 温暖校园",
],
B3: [
 "that宾语从句 孙悟空冒险",
 "课堂现实桥 全身投入",
 "现在分词作状语 虚拟屏探索",
 "that宾语从句 同位语从句",
 "how宾语从句 绿色智能交通",
 "not-only-but-also 五十词概要 -概要写作",
],
S4: [
 "指出无用 as原因 -阅读理解",
 "说服无果 争论无胜 -阅读理解",
 "无法离开 游戏心态 -阅读理解",
 "宝贵经验 小标题总领 -阅读理解",
 "do-this指代 勿染陋习 -阅读理解",
 "These指代 接触渠道 -阅读理解",
 "久寻所爱 品质辨别 -阅读理解",
 "身体反应 胜过潮流 -阅读理解",
 "艺术命脉 them指代 -阅读理解",
 "市场次要 联结优先 -阅读理解",
],
S5: [
 "These-methods 小步大收益 -阅读理解",
 "断联具体化 社媒电话 -阅读理解",
 "These-environments 半野放松 -阅读理解",
 "三天沉浸 四日呼应 -阅读理解",
 "效果数周 PTSD缓解 -阅读理解",
 "找实习难 计划致易 -阅读理解",
 "资源简化 岗位列举 -阅读理解",
 "带简历 自信展示 -阅读理解",
 "Some指代 未公开岗位 -阅读理解",
 "职业基石 简历之外 -阅读理解",
],
SUM: [
 "威胁贝类 厨师推广 现在分词作状语",
 "来源标签褪色 Loftus研究",
],
Y22: [
 "讲座时间 周四场次",
 "成人票价 儿童免费",
 "教师带队 团体优惠",
 "单室学校 落基山行",
 "雪被寒夜 生活艰苦",
 "铁路修建 毛骨悚然",
 "书评体裁 Nothing-Daunted",
 "电线检查 铁路应用 -旅行探索",
 "maintenance词义 检查修理 -旅行探索",
 "故障预警 高速反应 -旅行探索",
 "无人机前景 安全省费 -旅行探索",
 "儿童肥胖 征税目的",
 "降低含糖 厂商应对",
 "高糖可乐 免税品类",
 "政策成功 体育筹资",
 "约定时间 坚持联系",
 "写信弥补 语音群聊",
 "共情双方 去留敏感",
 "纪念生日 重要日子",
 "社媒联系感 努力维系",
 "escaping目光 躲猫猫",
 "bad不擅长 遮眼露身",
 "exposed暴露 身体外露",
 "interpreted解读 自我中心",
 "surprising结果 推翻旧说",
 "contradicted矛盾 发展心理学",
 "child孩子 实验室",
 "ears耳朵 遮耳实验",
 "see看见 听觉并列",
 "thing事情 遮嘴情形",
 "Now承接 新情形",
 "speak说话 遮嘴误解",
 "experiments实验 排除误解",
 "comprehended理解 问题明了",
 "exactly确切 所问内容",
 "responses回答 真实信念",
 "belief信念 互视原则",
 "insist-on 相互认同",
 "findings发现 毯子躲藏",
 "effective有效 他人使用",
 "by执行者 国际茶日",
 "茶日节日 冠词特指",
 "addressed致辞 开幕式",
 "largest最高级 产茶大国",
 "responsibility责任 茶业发展",
 "shared未来 命运共同体",
 "and并列 合作交流",
 "To-strengthen 青年联结",
 "inviting邀请 茶人直播",
 "its物主 普洱茶展",
 "骑行益处 十处纠错",
 "听歌看影 读书担忧 -建议信 -书信",
],
J24: [
 "娱乐活动 哈佛艺术",
 "水彩绘画 Light-Awash",
 "手工艺品 无脊椎艺术",
 "喵叫求助 生存技能",
 "气味评估 熟悉气味",
 "take-up-a-notch 做得更好",
 "喵叫嗅觉 行为解读",
 "流动医院 只纳病人",
 "偏远农村 医疗援助",
 "两周停留 补给返回",
 "赞赏态度 狭小专注",
 "结局不满 教授讨论",
 "文学类型 独特结局",
 "不可预测 符合发展",
 "本期主题 技巧拆解",
 "吃得更少 适度定义",
 "慢食营养 上班路上",
 "健康食物 零食远离",
 "情绪进食 悲伤无聊",
 "健康早餐 全天能量",
 "kitchen厨房 洗碗帮忙",
 "As-always 童年故事",
 "experienced经历 二战前夕",
 "school上学 无机会",
 "favored重男 典型家庭",
 "housework家务 留家操持",
 "study学习 旁听机会",
 "lessons语文 家庭教师",
 "closely仔细 长桌旁听",
 "practical实用 倒读中文",
 "beach海滩 深水盘腿",
 "breath呼吸 水下屏息",
 "admire钦佩 水下睁眼",
 "eyes眼睛 海底安坐",
 "happy快乐 童年对比",
 "grateful感激 免经磨难",
 "go-through 磨难经历",
 "education教育 受教问题",
 "talk-to 交谈惊叹",
 "come-alive 历史鲜活",
 "tend-to 国家公园",
 "treasures宝藏 美国遗产",
 "what宾语从句 怀俄明",
 "were过去 探险队",
 "be-done被动 美地处置",
 "its物主 自然之美",
 "for目的 全民享受",
 "completion完成 旅程终点",
 "largest最高级 黄石公园",
 "which主语 1978纪念碑",
 "火车旅行 十处纠错",
 "共享单车 高铁新能源 -旅行探索",
],
Y21: [
 "容纳人数 二十五万",
 "最早场馆 1922开放",
 "仍在使用 大型赛事",
 "手机普及 随时通话",
 "concede承认 座机非必需",
 "婴儿潮一代 座机使用",
 "终将淘汰 煤气灯类比",
 "塑料雕塑 唤起关注",
 "吸管难回收 体小质轻",
 "刷新认知 一卡车入海",
 "雕塑转化 标题最佳",
 "专注工作 共享空间",
 "七十分贝 创造思维",
 "不断打扰 开放办公",
 "出版作家 访谈书籍",
 "第一步探索 勇于露面",
 "如何到达 趣味回答",
 "喝多话多 酒杯讲台",
 "话题转移 无话领域",
 "赞美主人 尴尬沉默",
 "nurse护士 感谢不足",
 "grades程度 感恩分级",
 "put-to-test 想法考验",
 "recovering康复 膝关节置换",
 "attempting试图 上床倒下",
 "eventually最终 心脏病发",
 "requiring需要 急救团队",
 "slowly缓慢 四周出院",
 "grateful感激 医护团队",
 "delight喜悦 康复分享",
 "leaving离开 出院告别",
 "goodbye告别 护理团队",
 "reached走到 五镑纸币",
 "refused拒绝 接受钱财",
 "doing本职 只是工作",
 "replied回应 病人困惑",
 "care照顾 非为护理",
 "given理所当然 头发造型",
 "saving拯救 生命本职",
 "extra额外 做发报酬",
 "educated了解 低影响旅行",
 "development发展 当地受益",
 "its物主 起源运动",
 "not-until结构 1980年代末 -时间状语从句 -状语从句 -连词",
 "定冠词特指 日益流行",
 "types-of 各种旅行",
 "visiting动名词 影响最小",
 "financial财务 当地援助",
 "activities活动 观鲸徒步",
 "aim-to 低影响住宿",
 "家务益处 十处纠错",
 "智能学习 建议提出",
],
}

EXPECTED = {CONT: 6, A3: 5, B3: 6, S4: 10, S5: 10, SUM: 2,
            Y22: 52, J24: 52, Y21: 52}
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
assert len(OPS) == 195, len(OPS)

eng.OPS = OPS
eng.NEW_FILES = [CONT, A3, B3, S4, S5, SUM]
eng.LOW_FILES = [Y22, J24, Y21]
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
    # v9.74 规则
    ("EXACT:not-only倒装", "倒装"),
    ("EXACT:书评写作", "书评"),
    # v9.75 新增精确规则 (引导词+从句子类 -> 从句父标签)
    ("EXACT:that定语从句", "定语从句"),
    ("EXACT:when定语从句", "定语从句"),
    ("EXACT:where定语从句", "定语从句"),
    ("EXACT:that宾语从句", "宾语从句"),
    ("EXACT:how宾语从句", "宾语从句"),
    ("EXACT:what宾语从句", "宾语从句"),
    ("EXACT:whether宾语从句", "宾语从句"),
]

# 引擎 main() 的分组标签为 v9.69 文案, 仅打印用途, 数据不受影响
if __name__ == "__main__":
    eng.main()
