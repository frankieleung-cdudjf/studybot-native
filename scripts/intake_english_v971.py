#!/usr/bin/env python3
"""StudyBot v9.71 Lane A 英语扩库。基线 origin/main=cfdee38（444套/7897题）。
优先写作各子类与七选五（完形超配额不收）。新收6套公开免费来源共35题：
1 13类应用文精选4题（夜雨聆风专题05公开预览前10/21页：邀请戏剧评委/建议文化社团/
  推荐长江之行/感谢夏洛的网；同页真题8篇（2019全国III申请/2021北京道歉/2024新课标
  告知/2020全国III求助/2015全国I约稿/2023浙江新闻报道/2021新课标I征文/2024九省联考
  通知）不入模拟库，咨询信广告图未展示图依赖无图跳过，均明示）。
2 河南二模应用文A 6题（专题07河南专用公开预览前9/18页：开封报道摄影周/洛阳申请
  最佳社团/信阳招领手提包/信阳约稿Iris/南阳邀请评委/信阳通知校园花园）。
3 河南二模应用文B 6题（同预览：濮阳投稿食物浪费/郑州投稿运动/开封告知绿色校园/
  信阳图表博物馆（图表数据31/10/6/1转录入题干非图依赖）/河南看法AI摄影/信阳投稿
  设计课程；预览后9页未展示不入）。
4 读后续写二模A 4题（专题08二模汇编公开预览Passage4-7：宁德画板/台州饼干/
  浙江新阵地雪花/东莞餐桌规则；Passage1-3已在库2026-continuation-ermo-english查重
  撤下，台州篇题干指令行预览缺失按标准指令补明示、乱码注释清理明示）。
5 读后续写B 3题（揭阳Tom一句话（范文一基础版，范文二三未入明示）+2026第二次模拟
  全国一卷万圣节面具+全国二卷幼儿园重逢；万圣节范文首句That's更正为段首句That was
  明示）。
6 七选五2篇10题+演讲倡议2题（2026第二次模拟全国一卷批判性思维EACGB+演讲人机互动，
  全国二卷正念饮食FDEBC+倡议体育锻炼；同卷听力/阅读/完形/语法未收，完形超配额）。
双验：逐题独立作答/要点复核与原答案对照一致才入。图依赖：本批无图依赖入库存
（咨询信广告图、博物馆图表转录已明示）。tags多标签，checkpointTags空。
用法: python3 scripts/intake_english_v971.py
"""
import json, os, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,
                analysis=analysis,tags=tags,source=source)
W=["应用文写作","书面表达","应用文"]
# ---- 1 13类应用文精选4 ----
PAPERS.append(dict(
file="2026-writing-letters13-english.json",pid="mock-2026-writing-letters13-english",
province="全国（写作专项）",year=2026,grade="高三",duration=60,totalScore=60,
title="应用文13类精选4题：邀请+建议+推荐+感谢（夜雨聆风专题05公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91429840.html",
note="夜雨聆风专题05教师版公开预览（共21页，公开展示前10页）入库4题补推荐信等薄弱子类：邀请信（贵州六盘水戏剧评委）+建议信（福建福州文化社团）+推荐信（河南郑州长江之行，范文反引号改撇号、top of hill补the、落款预览未展示均明示）+感谢信（湖南长沙夏洛的网）；同页真题8篇不入模拟库、咨询信广告图未展示图依赖无图跳过、预览后11页未展示不入，均明示。范文逐题独立要点复核一致。每题15分、满分60分、时长60分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"（25-26高二上·贵州六盘水）假设你是校戏剧社社长李华，戏剧社要组织举办一场英语戏剧表演比赛。请你给外教Mr Johnson写一封邮件，邀请他担任评委，内容包括：1. 比赛时间；2. 活动内容；3. 发出邀请并期待回复。注意：1. 词数80词左右；2. 开头和结尾已给出，但不计入总词数。\nDear Mr Johnson,\nI'm Li Hua, president of our school's Drama Club.\nYours sincerely,\nLi Hua",
[],
"Dear Mr Johnson,\nI'm Li Hua, president of our school's Drama Club. We're going to sponsor an English Drama Performance Competition and I'm writing to sincerely invite you to be a judge.\nAs scheduled, the competition will take place in the school hall from 2:00 p.m. to 5:00 p.m. next Friday. 10 teams from different classes will perform their well-prepared English dramas, covering various themes like friendship and courage. You are expected to team up with other judges to score the teams based on their pronunciation, acting skills and stage design.\nI'd appreciate it if you could take my invitation into consideration. Please let me know your decision at your earliest convenience.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：下周五下午2至5点学校礼堂比赛时间/10支队伍表演与发音演技舞美评分活动内容/诚邀担任评委期待回复三要点全覆盖；含As scheduled与I'd appreciate it if句式。",
W+["邀请信","邀请评委","戏剧比赛","外教","活动安排","期待回复","be scheduled to"],
"邀请信：戏剧比赛评委（夜雨聆风专题05公开预览）"),
Q(2,"写作·应用文",15,
"（25-26高三上·福建福州·阶段练习）假设你是李华，你参加了学校组织的“国际文化交流社团”(the International Culture Exchange Club)。在社团活动开展过程中，你发现存在一些问题。请你给社团负责人Alden写一封邮件，内容包括：1. 指出问题；2. 提出建议。注意：1. 写作词数应为80左右；2. 适当使用连接词，以使行文连贯。",
[],
"Dear Mr. Alden,\nI'm Li Hua, a member of the International Culture Exchange Club. I'm writing to share with you some problems that I have noticed and offer constructive suggestions.\nOn the one hand, club activities mostly focus on Western culture, with little focus on Asian and other cultures, which limits our broad understanding. On the other hand, activities are often announced only two days in advance, leaving us limited time to prepare. Given these factors, I suggest adding sessions about diverse cultures like Chinese festivals or Indian dances. Furthermore, please announce activities at least a week earlier.\nI hope these suggestions can be of help to make the club a success.\nYours Sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：偏重西方文化与提前两天通知准备仓促两问题/增设多元文化专场与至少提前一周通知两建议对应覆盖；含非限制性定语从句与现在分词状语。",
W+["建议信","社团活动","指出问题","提出建议","文化交流","连接词","定语从句"],
"建议信：国际文化交流社团（夜雨聆风专题05公开预览）"),
Q(3,"写作·应用文",15,
"（25-26高三下·河南郑州）假如你是李华。你的英国朋友Jim所在的学校要组织学生来中国旅行，有两条线路可以选择：“长江之行”或者“泰山之旅”。Jim来信希望你能给些建议。请你给他回信，内容包括：1. 你建议的线路；2. 你的理由；3. 你的祝愿。注意：1. 写作词数应为80左右；2. 适当使用连接词，以使行文连贯。",
[],
"Dear Jim,\nI'm more than delighted to hear that you are going to travel around China with your classmates this summer vacation. Of the two routes given by your school, I strongly recommend the trip to the Yangtze River. The reasons are as follows.\nAs we all know, the Yangtze River is the mother river of China, and the Chinese government does everything she can to keep the balance of nature in the area of the Yangtze River. What's more, there are numerous special natural and historical sites along the Yangtze River. Seeing from the top of the hill, you will overlook the beautiful and unforgettable scenery, which will definitely have a huge impact on you.\nI sincerely hope that my recommendation can be of some help to you. The trip, both relaxing and rewarding, is bound to be a memorable experience for you. May you all have an enjoyable time in China!",
"参考范文核对+独立要点复核一致：推荐长江之行线路/母亲河生态保护与沿岸自然历史景观理由/祝愿旅途愉快三要点全覆盖；范文反引号改撇号、top of hill补the、落款预览未展示明示。",
W+["推荐信","线路推荐","长江之行","英国朋友","推荐理由","表达祝愿","定语从句"],
"推荐信：长江之行（夜雨聆风专题05公开预览）"),
Q(4,"写作·应用文",15,
"（25-26高二上·湖南长沙·阶段练习）假定你是李华，英语外教James推荐大家暑假阅读《夏洛的网》(Charlotte's Web)一书，你看完了之后，受益匪浅。请你给外教James写一封感谢信，内容包括：1. 表达感谢；2. 感谢的理由；3. 表达祝愿。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。",
[],
"Dear James,\nHaving read Charlotte's Web in summer vacation, an English novel written by E. B. White, I'm eagerly writing to express my heartfelt gratitude for your recommendation.\nNever before had I had such a challenging but rewarding reading experience. What impressed me most were the moments when Charlotte encouraged Wilbur to find solutions in the face of problems, and protected Wilbur with all her endeavor. Not only have Charlotte's wisdom and selflessness inspired me to be a problem solver in adversity, but also they have made me understand what true friendship is — keeping a promise even at the cost of one's life. Besides, it is by reading this novel that I have accumulated numerous idiomatic expressions and sharpened my language skills, which in turn helps me a lot with my English writing.\nWords fail to express how grateful I am. May you be blessed in everything you do.\nSincerely yours,\nLi Hua",
"参考范文核对+独立要点复核一致：感谢推荐夏洛的网/夏洛智慧无私启发与积累地道表达提升写作理由/表达祝愿三要点全覆盖；含Never before与Not only倒装及强调句。",
W+["感谢信","书评","读后感","夏洛的网","外教","表达祝愿","倒装句","强调句"],
"感谢信：夏洛的网（夜雨聆风专题05公开预览）"),
]))
# ---- 2 河南二模应用文A 6 ----
PAPERS.append(dict(
file="2026-henan-writing-a-english.json",pid="mock-2026-henan-writing-a-english",
province="河南（写作专项）",year=2026,grade="高三",duration=90,totalScore=90,
title="河南二模应用文A组6题：报道+申请+招领+约稿+邀请+通知（夜雨聆风公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91465756.html",
note="夜雨聆风专题07应用文写作河南专用教师版公开预览（共18页，公开展示前9页）入库A组6题：开封新闻报道摄影周+洛阳申请最佳社团+信阳招领手提包（范文未写品牌、日期2025年3月26日与2026二模年份不符，均按原文保留明示）+信阳约稿Iris+南阳邀请征文评委+信阳通知校园花园。范文逐题独立要点复核一致。每题15分、满分90分、时长90分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·河南开封·二模）假定你是校学生会主席李华，上周学生会举办了以“Cultural Heritage Preserved Through Photos”为主题的摄影周活动。请你为校英语报写一篇新闻报道，内容包括：1. 活动内容；2. 活动反响。注意：1. 写作词数应为100左右；2. 请按如下格式在答题卡的相应位置作答。\nCultural Heritage Preserved Through Photos",
[],
"Cultural Heritage Preserved Through Photos\nLast week, to raise students' awareness of heritage protection, the Students' Union launched a photography activity with the theme of \"Cultural Heritage Preserved Through Photos\".\nA lot of students who are interested in photography participated in it. They spent a week taking wonderful photos of the cultural relics in our city. Meanwhile, they interviewed some senior citizens and asked more about the cultural relics behind the photos. Finally, after returning to school, everyone shared the photos and had a discussion about how to protect cultural heritage.\nThe activity turned out to be a great success. All the students were deeply inspired and expressed that they would make every effort to protect the cultural heritage.",
"参考范文核对+独立要点复核一致：上周摄影周拍摄文物采访老人分享讨论活动内容/大获成功深受鼓舞立志保护遗产活动反响两要点全覆盖；报道标题齐全。",
W+["报告","活动报道","新闻报道","摄影周","文化遗产","学生会","标题"],
"报道：摄影周护遗产（2026河南开封二模）"),
Q(2,"写作·应用文",15,
"（2026·河南洛阳·二模）假定你是李华，你校英文报正举办“年度最佳社团”评选活动。请你代表所在社团写一封邮件，申请参选，内容包括：(1) 社团介绍；(2) 申请理由。注意：(1) 词数80左右；(2) 请按如下格式在答题卡的相应位置作答。\nDear Editor,\nI am writing on behalf of my club to apply for the \"Best Club of the Year\".\nYours,\nLi Hua",
[],
"Dear Editor,\nI am writing on behalf of my club to apply for the \"Best Club of the Year\".\nOur club, the Poetry Reading Club, consists of 25 poetry-loving students and two professional teachers who love English poetry. We hold a 90-minute sharing session every Friday, where members exchange reading insights and appreciate classic poems together.\nWe have organized three free public poetry workshops for all students this year, and our annual campus poetry recital has become one of the most anticipated school events, spreading the charm of poetry across the campus. We sincerely hope to get this title to encourage more students to fall in love with literature.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：诗歌朗读社25名学生2名教师周五分享会社团介绍/三次公益工作坊与年度朗诵会申请理由两要点全覆盖；含where非限制性定语从句。",
W+["申请信","申请参选","最佳社团","诗歌社团","社团介绍","申请理由","定语从句"],
"申请信：年度最佳社团（2026河南洛阳二模）"),
Q(3,"写作·应用文",15,
"（2026·河南信阳·二模）北京火车站的一位工作人员，在安检处捡到了一个女生手提包，请根据以下内容替北京火车站写一则失物招领启事。要点如下：1. 拾到的时间、地点；2. 手提包的品牌、颜色与面料；3. 手提包里的若干物品；4. 联系方式与该启事的有效期。注意：1. 80词左右；2. 可适当增加细节，以使行文连贯。\nFound\nBeijing Railway Station",
[],
"Found\nA handbag was found at the security checkpoint of Beijing Railway Station at around 10:00 a.m. on March 26, 2025. It is a black leather bag with a silver buckle. Inside, there are a pink wallet, a set of keys, a lipstick, a mobile phone charger, and a student ID card. The owner is kindly requested to contact the Information Desk at the station or call 010-12306. Please bring valid identification when claiming the bag. This notice is valid for one week.\nBeijing Railway Station",
"参考范文核对+独立要点复核一致：3月26日上午10点安检处拾到/黑色皮质银扣手提包/钱包钥匙口红充电器学生证/咨询台或010-12306联系一周有效四要点覆盖（品牌范文未写明、日期年份与二模不符按原文保留明示）。",
W+["启事","招领启事","失物招领","手提包","火车站","认领信息","有效期"],
"招领启事：火车站手提包（2026河南信阳二模）"),
Q(4,"写作·应用文",15,
"（2026·河南信阳·二模）假定你是校报英语专栏编辑李华，想请外教Iris写一篇介绍澳大利亚“原住民文化(Aboriginal culture)”的文章。请用英语给Iris写一封邮件，内容包括：1. 说明写信目的；2. 提出具体请求（如字数、截止时间等）；3. 表达感谢与期待。注意：1. 写作词数应为80左右；2. 请按如下格式在答题卡的相应位置作答。\nDear Iris,\nBest wishes,\nLi Hua",
[],
"Dear Iris,\nI'm Li Hua, editor of the English column of our school newspaper. I'm writing to ask if you would like to contribute an article introducing Aboriginal culture in Australia, which has drawn great interest among our students.\nIf possible, could you write an article of about 200 words and send it to us by next Friday? We believe it would help students gain a better understanding of this unique culture.\nThank you very much for your time and support. Looking forward to your contribution.\nBest wishes,\nLi Hua",
"参考范文核对+独立要点复核一致：校报编辑约稿介绍澳大利亚原住民文化目的/约200词下周五前交稿具体请求/感谢期待三要点全覆盖；含which非限制性定语从句。",
W+["约稿信","邀请撰稿","原住民文化","外教","校报编辑","字数截止","定语从句"],
"约稿信：致外教Iris（2026河南信阳二模）"),
Q(5,"写作·应用文",15,
"（2026·河南南阳·二模）假定你是校英文报的编辑李华，正策划举办以“科技与生活”为主题的征文活动。请给外教Mr. Smith发一封邮件，邀请他担任评委。内容包括：(1) 说明活动主题与时间；(2) 邀请他担任评委并简述理由。注意：(1) 写作词数应为80左右；(2) 请按如下格式在答题卡的相应位置作答。\nDear Mr. Smith,\nYours,\nLi Hua",
[],
"Dear Mr. Smith,\nI'm Li Hua, an editor of our school English newspaper. We are planning an essay competition with the theme of \"Technology and Life\", which will be held from April 1st to April 15th.\nI'm writing to sincerely invite you to be a judge for this competition. As a foreign teacher with rich experience and a profound understanding of both English writing and modern technology, your professional comments will surely help students improve their works.\nCould you please let me know if you are available? Looking forward to your reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：科技与生活征文4月1至15日主题时间/诚邀担任评委及经验与专业点评理由两要点全覆盖；含which非限制性定语从句。",
W+["邀请信","邀请评委","征文活动","科技与生活","外教","邀请理由","定语从句"],
"邀请信：征文评委（2026河南南阳二模）"),
Q(6,"写作·应用文",15,
"（2026·河南信阳·二模）假定你是学生会主席李华，为了培养学生的劳动意识，你校计划下周五组织全校师生在校园内开垦出一块花园。请你写一则通知发布在校英文网站上，内容包括：1. 活动目的；2. 活动安排；3. 注意事项。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nNotice",
[],
"Notice\nOur school is scheduled to create a campus garden next Friday, aimed at enhancing students' awareness of labor and community spirit, while also beautifying our campus.\nThe event will start at 9:00 am, taking place in the designated area of the school. Our job will involve preparing soil, setting up flower beds, planting flowers, and maintaining the garden. We are supposed to transform a section of our campus into a vibrant garden through collective effort.\nThe school will provide basic gardening tools. Please wear comfortable clothing suitable for gardening, including gloves and hats, to ensure comfort and safety during the work. Looking forward to your enthusiastic participation.",
"参考范文核对+独立要点复核一致：培养劳动意识美化校园目的/下周五9点指定区域备土建床种花安排/学校供工具穿舒适衣物戴手套帽子注意事项三要点全覆盖；书面通知标题齐全。",
W+["通知","书面通知","校园花园","劳动意识","学生会","活动安排","注意事项"],
"通知：开垦校园花园（2026河南信阳二模）"),
]))
# ---- 3 河南二模应用文B 6 ----
PAPERS.append(dict(
file="2026-henan-writing-b-english.json",pid="mock-2026-henan-writing-b-english",
province="河南（写作专项）",year=2026,grade="高三",duration=90,totalScore=90,
title="河南二模应用文B组6题：投稿+告知+图表+看法（夜雨聆风公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91465756.html",
note="夜雨聆风专题07应用文写作河南专用教师版公开预览（共18页，公开展示前9页）入库B组6题：濮阳投稿食物浪费+郑州投稿运动益处+开封告知绿色校园+信阳图表博物馆动机（原题图表数据31/10/6/1据范文转录入题干，非图依赖，明示）+河南看法AI摄影取消资格+信阳投稿设计校园课程；预览后9页未展示不入。范文逐题独立要点复核一致。每题15分、满分90分、时长90分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·河南濮阳·二模）你在学校食堂就餐时发现有食物浪费现象。请你写一篇文章向校英文报投稿，内容包括：（1）具体说明情况；（2）呼吁珍惜食物。注意：（1）写作词数应为80个左右；（2）请按如下格式作答。\nStop Food Waste, Cherish Every Bite\nRecently, I have observed an alarming phenomenon in our school canteen.",
[],
"Stop Food Waste, Cherish Every Bite\nRecently, I have observed an alarming phenomenon in our school canteen. Some students order far more food than they can consume. Plates are often left with large amounts of uneaten dishes, whether it's rice, vegetables or meat. Even some freshly-served food is discarded without a second thought.\nFood waste not only means a waste of resources but also shows a lack of respect for the hard work of farmers. We should always bear in mind that every grain is the fruit of hard labor. Let's start from ourselves, order food rationally, and cherish every bite on our plates. Only in this way can we put an end to food waste in our school.",
"参考范文核对+独立要点复核一致：点餐过量剩菜剩饭随手丢弃具体情况/浪费资源不尊重农民劳动呼吁理性点餐珍惜食物两要点全覆盖；含Only倒装。",
W+["投稿","征文投稿","倡议书","食物浪费","食堂","珍惜粮食","倒装句","标题"],
"投稿：停止食物浪费（2026河南濮阳二模）"),
Q(2,"写作·应用文",15,
"（2026·河南郑州·二模）你校英文报“Sports & Health”专栏正在征集题为“Sports have benefited me a lot”的稿件，请用英语写一篇短文投稿，内容包括：（1）你坚持的一项体育运动；（2）该运动给你带来的益处；（3）向同学们发出运动倡议。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nSports have benefited me a lot",
[],
"Sports have benefited me a lot\nAmong various sports, running is the one I've been doing for long. I run for about thirty minutes every morning.\nRunning has benefited me a lot because it not only makes me strong and energetic, but also helps me relax and study better at school. Additionally, it teaches me to keep trying and never give up easily when I meet with difficulties. Sports are really important and necessary for everyone's physical and mental health.\nSo, I strongly suggest every student take up a sport and stick to it. Let's enjoy sports and grow into a stronger, healthier and happier self!",
"参考范文核对+独立要点复核一致：坚持晨跑三十分钟运动/强身放松助学习培养坚持益处/倡议人人选一项运动坚持下去三要点全覆盖；含not only...but also结构。",
W+["投稿","征文投稿","倡议书","体育运动","跑步","健康生活","标题"],
"投稿：运动使我受益（2026河南郑州二模）"),
Q(3,"写作·应用文",15,
"（2026·河南开封·二模）假定你是李华，上周你参加了你校组织的“绿色校园，你我同行(Green Campus, Together We Act)”环保主题活动。请给你的英国朋友Chris写一封邮件，分享此次经历，内容包括：1. 活动内容；2. 你的感想。注意：1. 写作词数应为80个左右；2. 可适当增加细节，以使行文连贯。\nDear Chris,\nYours,\nLi Hua",
[],
"Dear Chris,\nHow are you? I'm writing to share my experience at our school's \"Green Campus, Together We Act\" event last week.\nTogether with classmates, I planted trees in the school garden and designed posters to promote waste sorting. Though tired after the morning's work, I felt a strong sense of achievement. This activity made me realize that environmental protection starts with small daily actions. Working together for a greener campus was truly inspiring.\nHave you joined in any green activities recently? I'd love to hear about them.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：上周种树设计垃圾分类海报活动内容/疲惫却有成就感环保始于日常小事感想两要点全覆盖；含Though省略让步状语从句。",
W+["告知信","分享经历","绿色校园","环保活动","英国朋友","感想抒发","让步状语从句"],
"告知信：绿色校园活动（2026河南开封二模）"),
Q(4,"写作·应用文",15,
"（2026·河南信阳·二模）学校英文报正在开展以“Exploring Museums”为题的讨论。你对本班48位同学进行了“博物馆参观动机”问卷调查，调查结果如下：31人主要因班级出行或作业要求参观，10人出于个人兴趣，6人陪伴家人朋友，1人只为体验新鲜。请使用调查结果写一篇短文投稿，向学校提出建议，内容包括：1. 参观动机状况描述；2. 简单评论；3. 你的建议。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nExploring Museums: From Requirements to Curiosity\nRecently, I surveyed 48 classmates about why they visit museums.",
[],
"Exploring Museums: From Requirements to Curiosity\nRecently, I surveyed 48 classmates about why they visit museums. The results show that 31 students go mainly for class trips or assignments, 10 out of personal interest, 6 to accompany family or friends, and 1 simply for something different. In short, visits are still largely requirement-driven rather than curiosity-driven.\nTo spark genuine interest in museums, I suggest that the school redesign coursework to offer more interesting assignments, such as treasure hunts and volunteer hours. The school can also partner with local museums to run hands-on workshops. Finally, it is advisable to launch a student museum club to plan weekend visits and share highlights.\nI sincerely hope the school will consider these suggestions to foster students' internal motivation to explore museums.",
"参考范文核对+独立要点复核一致：31/10/6/1四类动机数据描述/需求驱动而非好奇驱动评论/趣味作业合作工作坊博物馆社团建议三要点全覆盖；原题图表数据已转录入题干非图依赖明示。",
W+["投稿","征文投稿","图表作文","调查报告","博物馆","数据描述","提出建议","标题"],
"图表投稿：博物馆参观动机（2026河南信阳二模，图表数据转录）"),
Q(5,"写作·应用文",15,
"（2026·河南·二模）假定你是李华。你的外国笔友Mark在邮件中说，学校摄影比赛中有幅作品因使用AI技术生成而被取消参评资格。请你回复邮件谈谈你对这一事件的看法及理由。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nDear Mark,\nThanks for sharing the disqualified photo case with me.\nBest wishes,\nLi Hua",
[],
"Dear Mark,\nThanks for sharing the disqualified photo case with me. In my view, disqualifying the AI-generated photo is both reasonable and necessary.\nPhotography, as an art form, embodies the photographer's painstaking efforts in composition, lighting adjustment, and on-site shooting, capturing the essence of a real-world moment. AI-generated images, despite their visual appeal, lack the human touch, the emotional resonance, and the genuine creative process that traditional photography offers.\nAllowing such works in a competition would undermine the hard work of sincere participants and distort the very nature of the contest. Thus, this decision upholds the fairness and integrity of the photography competition.\nBest wishes,\nLi Hua",
"参考范文核对+独立要点复核一致：取消AI作品资格合理必要看法/摄影凝聚构图光影实拍心血AI缺人情味与创作过程理由/维护比赛公平诚信结论全覆盖；含动名词主语与定语从句。",
W+["看法信","观点表达","AI摄影","摄影比赛","外国笔友","公平诚信","定语从句"],
"看法信：AI摄影取消资格（2026河南二模）"),
Q(6,"写作·应用文",15,
"（2026·河南信阳·二模）你校英文报正在举办主题为“If I Could Design a Campus Course”的创意征文活动。请你写一篇短文投稿，内容包括：1. 你设计的课程；2. 你的理由。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nIf I Could Design a Campus Course",
[],
"If I Could Design a Campus Course\nIf I could design a campus course, it would be Life Skills and Creative Thinking. It will bridge academic study and real-life needs.\nThis course will include two parts: practical life skills and creative activities. We will learn first aid, time management and simple cooking skills, and also take part in handcraft design, story creation and group brainstorming. All these are closely related to our daily life and easy to put into practice.\nHopefully, this course can help us become more independent and unlock our imagination at the same time.",
"参考范文核对+独立要点复核一致：生活技能与创意思维课程设计/急救时间管理烹饪与手工故事头脑风暴内容理由/独立与想象收束两要点全覆盖；含虚拟语气。",
W+["投稿","征文投稿","创意征文","校园课程","生活技能","虚拟语气","标题"],
"投稿：设计校园课程（2026河南信阳二模）"),
]))
# ---- 4 读后续写二模A 4 ----
CONT_HEAD="阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。注意：续写词数应为150左右。\n"
PAPERS.append(dict(
file="2026-continuation-ermo2-english.json",pid="mock-2026-continuation-ermo2-english",
province="全国（读后续写专项）",year=2026,grade="高三",duration=100,totalScore=100,
title="读后续写二模A组4题：画板爪印+父亲饼干+雪花舞蹈+餐桌规则（夜雨聆风公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91430398.html",
note="夜雨聆风专题08读后续写二模分类汇编教师版公开预览（共150页，公开展示前10页）入库Passage4-7共4题：福建宁德画板爪印+浙江台州父亲饼干（题干指令行预览缺失按标准指令补、stingy乱码注释清理，均明示）+浙江新阵地雪花舞蹈+广东东莞餐桌规则；Passage1-3已在库（2026-continuation-ermo-english）查重撤下，预览后140页未展示不入。范文逐题独立情节复核与段首句衔接一致。每题25分、满分100分、时长100分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,CONT_HEAD+
"Mara was a quiet teenage girl who loved drawing in her spare time. She seldom shared her works with others, fearing they were too ordinary. Deep down, she longed to be seen, but fear always held her back.\nLiving next door was Lila, her dearest friend. They had known each other for years and often spent time together at Mara's home. So Lila had long seen how warm and lovely Mara's drawings were, and truly believed she had a great gift for art.\nOne day, a poster put up in their community called for local residents to create a hand-drawn display board for the shared library box in the nearby park, to remind people to return books on time. Lila rushed to Mara and eagerly encouraged her to give it a try. With her friend's sincere encouragement, Mara decided to challenge herself and began to work on her design. While she was working on the design, Lila stayed with her, sharing creative ideas.\nSuddenly, her cat Pepper jumped onto the draft and left a clear paw (爪子) print in the corner. Mara felt upset at first, worried her work was ruined. But Lila told her it looked special and unique. After a moment's thought, she turned the print into a small flower with soft lines leading to a library box to remind people of timely returns.\nAt that moment, Mara came to realize that imperfections didn't have to ruin a creation. Sometimes, they could even bring unexpected warmth and beauty. It was a tiny but new idea to her, one that quietly planted a seed of courage in her heart. But deep down, she still doubted if she was ready to show it to others.\nWhen the deadline arrived, anxiety flooded her mind. Holding the finished display board in her arms, she stood hesitantly by the door, her hands trembling. Old doubts came back — would others think her work too simple? Too plain? She fell into deep silence, unable to gather the courage to take that final step outside.\nParagraph 1: Just then, a soft knock came at the door.\nParagraph 2: Days later, word came that her work was displayed in the park.",
[],
"Just then, a soft knock came at the door. It was Lila, who had worried about her all afternoon. She stepped in and spotted the finished display board on the desk. Sensing Mara's hesitation, she smiled and pointed at the flower on the board, saying it was the most distinctive part of the design. She told Mara perfection was not the only standard, and sincerity and warmth in the work mattered more. With Lila's comfort and encouragement, Mara felt warm inside. She wiped off nervous sweat, held the board tightly, and plucked up courage to head for the community center with Lila to hand in her work.\nDays later, word came that her work was displayed in the park. Mara felt greatly surprised and excited, so she invited Lila to go there together. When they got to the shared library box, Mara was amazed to see many residents stopping to admire her display board. Passers-by praised its lovely patterns and the creative flower design, and some even took photos. Filled with excitement and pride, Mara realized imperfection could be unique, and bravery to share outweighed perfection. The experience built her confidence and inspired her to keep creating and showing her works to others.",
"参考范文核对+独立情节复核一致：莱拉上门开导不必完美玛拉鼓起勇气递交/作品展出路人称赞爪印小花建立自信两段衔接完整，呼应原文缺憾成就美感主题。",
["读后续写","书面表达","写作","记叙文","绘画成长","友谊鼓励","情节衔接","心理描写","定语从句"],
"读后续写：画板爪印（2026福建宁德二模）"),
Q(2,"写作·读后续写",25,CONT_HEAD+
"As my father grew older, he became increasingly frugal (节俭) — a habit that often annoyed me. He even kept snack wrappers to reuse, and I used to think he was being stingy (小气). One afternoon at the grocery, as we walked down the cookie aisle, I noticed he lingered before the expensive shortbread (黄油酥饼) he loved, the kind he never bought for himself. So I suggested buying it for him. He nodded but hesitated, then added softly, \"Actually, your mom used to buy Nadine's cookies.\" I'd never heard of this brand and rolled my eyes secretly, yet I agreed to look for them to end his hesitation.\nWe split up to search: I checked the lower shelves while he scanned the higher ones. I bent down impatiently, glancing carelessly around, but found no sign of Nadine's. After quickly scanning the labels, I told him I couldn't find them, expecting him to give up. But he sighed softly, his face clouded over with a hint of disappointment. Noticing that, I decided to ask the clerk for help.\nWhen I asked the clerk about Nadine's, he looked confused and said they didn't carry it. \"We have Sandies,\" he added casually. Suddenly, my father's eyes lit up with pure joy — he pointed at the Sandies and exclaimed, \"That's it!\" He then sheepishly explained that he'd named them after his childhood babysitter, Nadine, and had called them \"Nadine's\" for decades. As I watched him smile softly while picking up the packages, my earlier annoyance faded away, and a faint curiosity took hold. In that moment, I suddenly realized how little I knew about him.\nA month later, I saved up my pocket money and bought a tin of authentic UK shortbread as a gift. My father thanked me warmly, but as he set the tin on the coffee table, I heard him mumble to himself, \"Why do I need these?\" I frowned, confused and a little hurt. Just then, I spotted six unopened packs of Sandies on the table. I began to wonder why these simple cookies mattered more to him than my supposedly expensive gift.\nParagraph 1: Seeing my mixed expressions, Dad started to explain.\nParagraph 2: I held the unopened pack of Sandies tightly.",
[],
"Seeing my mixed expressions, Dad started to explain. \"Nadine was my babysitter after my mom passed away,\" he said in a soft, nostalgic voice, picking up one of the packs of Sandies and handing it to me. \"She worked odd jobs to make ends meet, yet she'd save a pack of Sandies every week for me.\" He added, \"Those little packs mattered so much to me.\" Hearing this, I hung my head, realizing how hasty I'd been to judge his frugality without knowing his past. As his words sank in, I felt even more selfish and unthinking for misjudging his habits.\nI held the unopened pack of Sandies tightly. Running my fingers lightly over the unopened wrapper, I felt the weight of the memories it carried. It wasn't just the plain wrapper I once found trivial, but a precious keepsake of his childhood. With a lump in my throat, I approached him and said softly, \"Dad, I'm so sorry I misjudged your frugality without knowing your story.\" He patted my hand gently, his eyes soft with relief, and said, \"I'm glad you get it, kiddo.\" That day, I learned frugality isn't stinginess, but a way to cherish our most precious memories.",
"参考范文核对+独立情节复核一致：父亲讲述保姆纳丁每周留饼干往事作者愧疚/紧握饼干道歉和解领悟节俭非小气两段衔接完整，呼应原文六包未开封饼干伏笔；题干指令行补、乱码注释清理明示。",
["读后续写","书面表达","写作","记叙文","父子亲情","节俭与回忆","情节衔接","心理描写","主题升华"],
"读后续写：父亲的饼干（2026浙江台州二模）"),
Q(3,"写作·读后续写",25,CONT_HEAD+
"I frowned at myself in the dressing-room mirror. I was wearing white tights, a white leotard (紧身连衣裤), and a white cap that hid most of my hair. I was one of 10 snowflakes in my dance school's Winter Wonderland show.\n\"Grandma, I really don't feel like being in the show,\" I said. Grandma Lani looked at me gently, \"Why, mo'opuna?\" Mo'opuna means \"grandchild\" in Hawaiian. Grandma Lani has always lived in Hawaii. \"You love to dance.\" I used to love to dance. Then Ms. Tuttle gave the part of the Snow Queen to Christine Abrams. Christine got to wear a blue leotard and a feathery skirt that drifted out like a cloud every time she twirled. And she got to do a dance once all by herself. The snowflakes just had to run and spin to look like a snowstorm. I sighed. \"I don't like our dance. And no one would notice if I weren't there. There are so many of us.\" \"I would notice,\" she reassured me softly.\nAs Christine walked toward us, Grandma paused and smiled at her. \"What a beautiful costume!\" Christine glided away, her skirt waving behind her. I hung my head. Grandma took my hand, \"What's bothering my Avery?\"\n\"And you won't be able to tell me apart from the other snowflakes,\" I whispered.\nGrandma was about to speak. Then something outside the window caught her eye. She grabbed my hand and my coat and pulled me out of the dressing room and through the doors to the outside. It was snowing. Grandma held her breath and I suddenly thought of something, \"Grandma, have you ever seen snow before?\" \"No, mo'opuna. In Hawaii, it snows only on the very tops of mountains.\"\nI had seen snow lots of times, but now I tried to see it differently, as if it was new. I saw snowflakes twisting through the air in different directions, sparkling and shining at us. So many snowflakes came together to create something magical. \"Aloha,\" Grandma whispered to the sky. Aloha can mean many things, including \"love\", \"hello\", and \"good-bye\". \"I don't know when I'll see something like that again.\" \"I do,\" I said.\nParagraph 1: Back in the dressing room, I knew something within me had quietly changed.\nParagraph 2: As the curtain fell, I heard Grandma's applause rising above the rest.",
[],
"Back in the dressing room, I knew something within me had quietly changed. The frustration about being a nameless snowflake faded, replaced by a heartfelt desire to let Grandma feel the magic of snow through my dance. Backstage, I adjusted my white cap and straightened my leotard, no longer envying Christine's blue costume. When the music started, I joined the other snowflakes. I didn't just perform — I poured my heart into every spin and step, imagining each movement as a tiny snowflake dancing for Grandma. For the first time, I felt proud to be part of the group.\nAs the curtain fell, I heard Grandma's applause rising above the rest. I darted off the stage, white tights swishing, and crashed into her arms. She held me tight, eyes glistening with joy. \"You did it, mo'opuna. You made the snow come alive.\" Just then, Christine wandered over with a genuine smile, saying our snowflake dance was the most magical part of the show. I didn't care if Grandma could tell me apart from others; what I did care about was that I'd shared the snow's magic with her. I squeezed her hand tightly and whispered \"Aloha\" softly, knowing this tiny \"snowflake\" had become a precious gift for both of us.",
"参考范文核对+独立情节复核一致：心态转变用心跳雪花舞/祖母热烈鼓掌克里斯汀赞美放下嫉妒两段衔接完整，呼应原文夏威夷祖母初见雪与Aloha伏笔。",
["读后续写","书面表达","写作","记叙文","舞蹈演出","祖孙亲情","情节衔接","心理描写","主题升华"],
"读后续写：雪花舞蹈（2026浙江新阵地教育联盟二模）"),
Q(4,"写作·读后续写",25,CONT_HEAD+
"It was a cold, rainy Tuesday evening in our small suburban home. The smell of mom's braised pork filled the kitchen, but the dinner table felt as chilly as the weather outside. My 14-year-old brother, Ethan, dragged his schoolbag to the chair, slumping down and immediately grabbing his smartphone, his eyes glued to a cartoon before he even took a bite.\nAs the eldest sister, I'd been desperate to connect with him, to know more about his middle school life and the thoughts he kept locked away. Every night at dinner, I tried every way to strike up a conversation. I asked about his math tests, his soccer practice, the little things that made him laugh or frustrated him.\n\"Did anything fun happen at school today?\" I asked gently, pushing a plate of vegetables toward him.\n\"Nothing much!\" he mumbled, shrugging his shoulders without looking up.\nI tried again, focusing on his favorite hobby. \"How's your robot project going? You've been staying up late working on it, right?\"\nHe only whispered, \"OK.\"\nNo matter how hard I tried, all my sincere efforts only got short, cold answers: \"Good,\" \"Yeah,\" \"Fine.\" Not a single detailed sentence, not a single glance my way. Our communication stayed shallow, and the dinner table was often filled with embarrassing silence that made me feel helpless. To make matters worse, Ethan was always glued to his screen, ignoring our calls even when mom urged him to eat more.\nI was determined to find a way to bring back the warmth of our family meals. One weekend, while browsing the bookstore downtown, I came across a useful book about family communication. It offered many practical, creative ideas to encourage deep, meaningful talks among family members. These ideas instantly gave me hope to rebuild our warm family dinners.\nParagraph 1: Inspired by the book, I made two simple but clear rules for our family dinner.\nParagraph 2: Surprisingly, amazing changes gradually took place in our family.",
[],
"Inspired by the book, I made two simple but clear rules for our family dinner. Looking directly into my brother's eyes, I explained the rules patiently, \"First, put away your smartphone during meals. Second, we share one thing from our day, whether it's a happy moment or a small trouble.\" He lowered his head and twisted his fingers for a second, and then looked up at me with a reluctant but obedient smile. \"Fine, I'll try,\" he mumbled. I smiled and patted his arm lightly, hoping to ease his nervousness. Then I began to share my own day casually, taking the lead to start our conversation.\nSurprisingly, amazing changes gradually took place in our family. The cold silence that once hung over the dinner table was replaced by soft chats and occasional laughter. Wearing a proud smile, my brother opened up a little bit more, talking about how he played with classmates during breaks, and how he managed to complete the robot project. Without smartphones during meals, my brother and I started to exchange interesting stories. These small changes made me realize that family warmth lies in sincere communication, and the distance between us was gradually narrowed, bringing back the warm and harmonious atmosphere we once lost.",
"参考范文核对+独立情节复核一致：定下收手机分享日常两规则弟弟配合/餐桌沉默变欢声笑语姐弟距离拉近两段衔接完整，呼应原文机器人项目伏笔。",
["读后续写","书面表达","写作","记叙文","家庭沟通","姐弟亲情","情节衔接","动作描写","主题升华"],
"读后续写：餐桌规则（2026广东东莞二模）"),
]))
# ---- 5 读后续写B 3 ----
PAPERS.append(dict(
file="2026-continuation-ermo3-english.json",pid="mock-2026-continuation-ermo3-english",
province="全国（读后续写专项）",year=2026,grade="高三",duration=75,totalScore=75,
title="读后续写B组3题：一句话鼓励+万圣节面具+幼儿园重逢（夜雨聆风公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91430398.html",
note="入库3题补读后续写：广东揭阳二模Tom一句话（专题08二模汇编公开预览Passage8，取范文一基础版，范文二标准版范文三欣赏版未入明示）+2026第二次模拟全国一卷万圣节面具（https://www.yeyulingfeng.com/wendang/91419778.html，范文首句That's更正为段首句That was明示）+全国二卷幼儿园重逢（https://www.yeyulingfeng.com/wendang/91419809.html）。范文逐题独立情节复核与段首句衔接一致。每题25分、满分75分、时长75分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,CONT_HEAD+
"Tom was a smart boy with a special way of thinking. He did particularly well in English writing, and his essays once impressed every teacher who read them. Yet everything changed after he went to senior high school.\nWith his parents busy with their work and having little time for him, Tom thought he had gained freedom from tight control. Soon, however, he felt bored with daily life. Nothing seemed interesting except the virtual world, which was far more exciting to him. Night and day, he lost himself in mobile games. He would lie on the sofa, eyes glued to the phone and thumbs dancing over the screen swiftly, unable to pull himself away. The games brought him instant excitement, but his once-excellent grades dropped sharply like falling autumn leaves.\nAs graduation was drawing near and only fifty days remained before the final exam, anxiety flooded Tom's heart, eating him from inside. He saw his once-neat hair turn messy and dark circles under his eyes. He desired to change but could hardly focus on his studies or sleep well. He would pick up his phone out of habit, play for hours, and then throw it away in anger and regret.\nDeep inside, Tom was desperate to make a change, but the games were too attractive and progress too slow to inspire him. Lacking motivation, he had no idea where to start. \"Maybe someone can encourage me to begin again,\" he whispered.\nOne afternoon, he dragged his heavy feet to Mr. Smith, who had guided him greatly in writing. He found the teacher tired, buried under a pile of papers. Tom hesitated at the door for a moment, then stepped in.\n\"Mr. Smith,\" he murmured, eyes falling to the floor, \"could you write me one encouraging sentence every day until the exam? Just one sentence… to keep me going.\"\nParagraph 1: Mr. Smith put down his pen and looked at Tom.\nParagraph 2: \"What? One sentence a day for you?\" Tom raised his head, shocked.",
[],
"Mr. Smith put down his pen and looked at Tom. Seeing his tired look and troubled state, he felt sorry for the boy who used to be excellent but was obsessed with game addiction. He was pleased that Tom wanted to make a change, yet he came up with a better idea. Simple encouragement might not work deeply, but asking Tom to write would make him reflect on himself and grow truly. So he smiled and said gently, asking Tom to write one encouraging sentence for him every day instead.\n\"What? One sentence a day for you?\" Tom raised his head, shocked. Though surprised, he was moved by his teacher's kindness and agreed without hesitation. The next day, he left his first short sentence on the teacher's desk. As days went by, writing calmed his mind and lit up hope in his heart. He gradually stayed away from games and became more positive. On the fiftieth day, his sentence showed his clear change and sincere gratitude, making Mr. Smith fully satisfied with his steady progress.",
"参考范文核对+独立情节复核一致：老师反请Tom每天写一句鼓励/五十天坚持远离游戏重拾希望两段衔接完整，呼应原文五十天与写作特长伏笔；取范文一基础版明示。",
["读后续写","书面表达","写作","记叙文","戒除游戏","师生情谊","情节衔接","心理描写","主题升华"],
"读后续写：一句话鼓励（2026广东揭阳二模）"),
Q(2,"写作·读后续写",25,CONT_HEAD+
"Arizona felt a knot of anxiety in her stomach as Halloween approached. Her friend Keenan was throwing a costume party, and while everyone in her class was excitedly discussing their well-crafted outfits, she remained utterly uninspired. The pressure to create something unique was overwhelming, and each passing day only deepened her despair.\nThe next couple of days, Arizona spent every spare minute trying to come up with the perfect costume idea. One afternoon, as she sat by her window in despair, she looked out of the window and caught sight of a small yellow bird land on the branch outside. Its cheerful song seemed to cut right through her worries. In that moment, her despair vanished, replaced by a clear vision. She immediately called her best friend, Mareya, and announced, \"I know what I'm going to be — a beautiful yellow bird!\" Mareya, who had decided on a tiger costume, was delighted to see her friend's enthusiasm return.\nFueled by newfound excitement, Arizona devoted herself to the project. She found a piece of sparkling gold fabric for wings and a plain eye mask as a base. For hours, she worked with intense focus, carefully gluing soft yellow feathers and tiny, sparkling beads onto the mask. Each detail brought her creation to life, and she couldn't help but smile with pride. The mask became more than a costume; it was a source of pride and the key to her confidence for the party.\nOn the day of the party, Arizona packed her finished wings and painstakingly crafted mask into a bag with great caution. She met Mareya after class, and together they headed to Keenan's house, their excitement growing with every step. They rushed straight to the bathroom to put on the costumes. \"Now for the finishing touch,\" Mareya said, taking out her face-paint kit to paint tiger whiskers (胡须) on her cheeks.\nParagraph 1: That was when Arizona discovered her mask was missing.\nParagraph 2: Mareya begged her not to leave, assuring her that she had a way to help.",
[],
"That was when Arizona discovered her mask was missing. Panic surged through her as she searched desperately through her bag, only to find the sparkling wings staring back at her from a pile of contents. The well-crafted mask was undeniably gone. The familiar knot of anxiety tightened in her stomach again, and hot tears welled up in her eyes. All her hard work, the hours of gluing feathers and beads, the newfound confidence — all seemed to vanish in an instant. \"I have to go home,\" she declared to Mareya, her voice thick with defeat, convinced that a flawed costume would ruin the entire experience and make her a subject of pity.\nMareya begged her not to leave, assuring her that she had a way to help. \"Just give me a few minutes,\" she pointed at her face-paint kit, \"and you'll be the most beautiful bird around!\" Arizona hesitated for a moment, and finally nodded. With incredible skills, Mareya crafted a magnificent bird mask directly on Arizona's skin. Arizona's worry slowly faded as she looked in the mirror and saw a brand-new bird looking back. Together, they walked into the party, and the cheers from their classmates made Arizona realize that the true magic of Halloween lies not in flawless costumes, but in the joy of shared experiences and the creativity that emerges when things don't go as planned.",
"参考范文核对+独立情节复核一致：面具丢失崩溃欲回家/玛瑞亚彩绘鸟形妆容收获欢呼领悟万圣节真谛两段衔接完整，呼应原文彩绘工具伏笔；范文首句That's更正That was明示。",
["读后续写","书面表达","写作","记叙文","万圣节派对","友谊互助","情节衔接","心理描写","主题升华"],
"读后续写：万圣节面具（2026第二次模拟全国一卷）"),
Q(3,"写作·读后续写",25,CONT_HEAD+
"Victoria began her day as usual, heading to the kitchen to make some coffee. She preferred using a French press; the coffee tasted far superior to instant. After a quick breakfast, she showered, got dressed, and headed to the office.\nJane, the receptionist and Victoria's childhood friend, greeted her with a cheerful \"Good morning. What a lovely day!\" Victoria smiled in response. \"Oh, I almost forgot,\" Jane continued, \"the new interviewee will be here in 10 minutes. You need to meet a girl for the editor position. Let's hope she's better than the others.\" Victoria nodded, acknowledging the need for a new editor, and walked into her office.\nAs Victoria settled in, there was a knock on her door. She invited the visitor in and saw a young woman, Katherine, who looked a bit nervous. Katherine introduced herself as the candidate for the editor position. Victoria offered her a seat and tried to make the interviewee as comfortable as possible. However, Katherine remained quite anxious. To ease the tension, Victoria invited her for a coffee break. They discovered a shared love for French press coffee, which seemed to relax Katherine a bit.\nAfter reviewing Katherine's CV (履历), Victoria was impressed. She offered Katherine the job, which Katherine gratefully accepted. They arranged for Katherine to sign the contract the next day and start immediately.\nAs Katherine left, Victoria mentioned that Katherine seemed familiar, though she couldn't quite place where she knew her from. Jane also felt that the name Katherine sounded familiar.\nThe next day, Katherine signed her contract and joined Victoria and Jane for lunch. She was more relaxed and even shared a few jokes. However, halfway through the meal, Victoria suddenly felt dizzy and fainted (晕倒). Jane asked Katherine to stay with Victoria until she woke up. A few hours later, Victoria regained consciousness (意识) and asked Katherine to drive her home. On the way, they passed an old, abandoned building. Katherine mentioned that it used to be her kindergarten, a place where she had many happy memories.\nParagraph 1: Suddenly, Victoria's memory clicked.\nParagraph 2: Victoria, Katherine, and Jane had a delightful lunch together at their old kindergarten next day.",
[],
"Suddenly, Victoria's memory clicked. She realized that Katherine seemed familiar because they had been in the same kindergarten class. Victoria recalled Katherine's distinctive laugh, which had left a lasting impression on her. This realization brought a wave of nostalgia, and the two spent the rest of the drive sharing stories and reminiscing about their childhood. The familiar memories brought them closer, filling the car with laughter and warmth.\nVictoria, Katherine, and Jane had a delightful lunch together at their old kindergarten the next day. They spread a blanket on the grass near the old playground, where they used to play. Jane had brought sandwiches, and Katherine had prepared the sausage cocktail they all loved. As they ate, they shared more stories about their childhood, laughing and reminiscing about the good old days. Victoria felt a deep sense of connection with her old friends. It was amazing how a simple coffee break and a moment of recognition could bring back so many cherished memories.",
"参考范文核对+独立情节复核一致：记忆唤醒认出幼儿园同学分享童年/三人重访幼儿园野餐唤起回忆两段衔接完整，呼应原文似曾相识与法压咖啡伏笔。",
["读后续写","书面表达","写作","记叙文","童年重逢","职场友谊","情节衔接","心理描写","定语从句"],
"读后续写：幼儿园重逢（2026第二次模拟全国二卷）"),
]))
# ---- 6 七选五10+演讲倡议2 ----
CRIT=("阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\n"
"Glance through your WeChat Moments or TikTok feed, and you'll see all kinds of posts: a friend strongly recommending a \"magic study method\" that guarantees top grades or a video claiming \"eating chocolate every day prevents colds\". ____36____ The answer lies in critical thinking.\n"
"Critical thinking doesn't mean being negative or arguing with everyone. It simply means taking a step back, asking questions, and refusing to accept information at face value. ____37____ We tend to believe things that fit our existing ideas or that lots of people are talking about. But this autopilot mode can mislead us.\n"
"Imagine your teammate suggests a plan that everyone else nods along with immediately in a group discussion. A critical thinker won't just agree to avoid conflict. They'll ask: Do we have the resources to pull this off? ____38____ Is there a better way to divide the work? These questions don't make you a troublemaker — they make the project stronger.\n"
"____39____ You've probably heard \"you're either a math person or a language person\". A critical thinker would look for evidence. Research on learning styles proves while people have preferences, anyone can improve at math or languages with the right method. Critical thinking turns you from a passive learner into an active one who takes charge of their own education.\n"
"Next time you're about to hit \"share\" on a post or accept a \"fact\" as true, stop for 10 seconds. ____40____ You'll be surprised by how much better your decisions become and how much more confident you feel in your own voice. After all, the smartest students aren't the ones who know all the answers — they're the ones who know how to ask the right questions.")
CROPTS=["A. Our brains love shortcuts.","B. Turn off your brain's autopilot.","C. Does this plan fit our deadline?",
"D. Why might they share this information?","E. How do you decide which of these to believe?",
"F. Social media is where critical thinking is most needed.","G. Critical thinking also shines in facing study misconceptions."]
MIND=("阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\n"
"How to Start Mindful Eating\n"
"Mindful eating is about waking up to the experience of eating. Experts recommend starting mindful eating gradually. Aim to eat one or a few meals per week in a slower, more attentive way. ____36____ Here's a simple practice to help you get into a more mindful eating mindset.\n"
"● Prepare with intention.\n"
"Before eating, take a moment to acknowledge your hunger level and emotional state. Take a few deep breaths to calm your body and help it shift into \"rest and digest\" mode. Turn off distractions like your phone, the TV, or your unfinished work. ____37____\n"
"● Engage your senses.\n"
"Observe the colors and shapes of your food. ____38____ As you eat, pay attention to the flavors and how the food feels in your mouth. This sensory awareness can help you feel more satisfied and prevent you from overeating.\n"
"● ____39____\n"
"Take small bites and chew each completely. This allows you to fully experience and appreciate the taste and texture of your food, and helps you digest it better.\n"
"● Reflect on fullness and satisfaction.\n"
"____40____ This simple act helps you slow down and check in with your body. Aim to stop eating when you're about 80% full to allow your body enough time to register that you've eaten enough.")
MOPTS=["A. Check your hunger.","B. Eat slowly and chew thoroughly.","C. Put your chopsticks down after each bite.",
"D. In this way you can focus only on your meal.","E. Breathe in the pleasant smell before taking a bite.",
"F. Then work your way up to making it a daily habit.","G. Eating mindfully can boost mood and improve food choices."]
PAPERS.append(dict(
file="2026-seven-choice3-english.json",pid="mock-2026-seven-choice3-english",
province="全国（七选五专项）",year=2026,grade="高三",duration=60,totalScore=55,
title="七选五2篇10题+演讲倡议2题：批判性思维+正念饮食（2026第二次模拟）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91419778.html",
note="2026第二次模拟全国一卷教师版公开预览七选五批判性思维5空+演讲稿人机互动1题，全国二卷教师版公开预览（https://www.yeyulingfeng.com/wendang/91419809.html）七选五正念饮食5空+倡议书体育锻炼1题（范文标题与称呼粘连已分行明示）；同卷听力/阅读/完形/语法填空未收（完形超配额），续写另入续写B组。逐空独立作答与原答案EACGB/FDEBC对照一致，范文逐题要点复核一致。七选五每空2.5分、写作每题15分，满分55分、时长60分钟为专项推定明示。",
qs=[
Q(1,"七选五",2.5,CRIT+"\n请选出第36空的最佳选项。",CROPTS,"E",
"原解析核对+独立作答一致：空前列社交媒体种种帖子，E项How do you decide which to believe提出判断问题，空后The answer lies in critical thinking作答。",
["七选五","阅读理解","说明文","批判性思维","设问衔接","逻辑关系","段落衔接"],
"七选五批判性思维篇第36空（2026第二次模拟全国一卷）"),
Q(2,"七选五",2.5,CRIT+"\n请选出第37空的最佳选项。",CROPTS,"A",
"原解析核对+独立作答一致：空前释义批判性思维，A项Our brains love shortcuts与空后倾向相信既有观念呼应，解释易接受表面信息之因。",
["七选五","阅读理解","说明文","批判性思维","因果关系","线索词汇","段落衔接"],
"七选五批判性思维篇第37空（2026第二次模拟全国一卷）"),
Q(3,"七选五",2.5,CRIT+"\n请选出第38空的最佳选项。",CROPTS,"C",
"原解析核对+独立作答一致：空前后均为批判性思考者提问，C项Does this plan fit our deadline与资源分工问题并列。",
["七选五","阅读理解","说明文","批判性思维","并列关系","句式衔接","段落衔接"],
"七选五批判性思维篇第38空（2026第二次模拟全国一卷）"),
Q(4,"七选五",2.5,CRIT+"\n请选出第39空的最佳选项。",CROPTS,"G",
"原解析核对+独立作答一致：空后举数学人语言人学习误解，G项also shines in facing study misconceptions作段首总述。",
["七选五","阅读理解","说明文","批判性思维","段首句","主旨概括","段落衔接"],
"七选五批判性思维篇第39空（2026第二次模拟全国一卷）"),
Q(5,"七选五",2.5,CRIT+"\n请选出第40空的最佳选项。",CROPTS,"B",
"原解析核对+独立作答一致：空前建议转发前停10秒，B项Turn off autopilot承接上文autopilot mode线索。",
["七选五","阅读理解","说明文","批判性思维","词汇复现","逻辑关系","段落衔接"],
"七选五批判性思维篇第40空（2026第二次模拟全国一卷）"),
Q(6,"七选五",2.5,MIND+"\n请选出第36空的最佳选项。",MOPTS,"F",
"原解析核对+独立作答一致：空前建议每周一两餐渐进练习，F项work your way up to daily habit承接gradually递进。",
["七选五","阅读理解","说明文","正念饮食","健康生活","递进关系","段落衔接"],
"七选五正念饮食篇第36空（2026第二次模拟全国二卷）"),
Q(7,"七选五",2.5,MIND+"\n请选出第37空的最佳选项。",MOPTS,"D",
"原解析核对+独立作答一致：空前关掉手机电视等干扰，D项focus only on your meal说明排除干扰之效。",
["七选五","阅读理解","说明文","正念饮食","健康生活","因果关系","段落衔接"],
"七选五正念饮食篇第37空（2026第二次模拟全国二卷）"),
Q(8,"七选五",2.5,MIND+"\n请选出第38空的最佳选项。",MOPTS,"E",
"原解析核对+独立作答一致：本段调动感官，空前视觉空后味觉触觉，E项Breathe in smell补嗅觉。",
["七选五","阅读理解","说明文","正念饮食","健康生活","线索词汇","段落衔接"],
"七选五正念饮食篇第38空（2026第二次模拟全国二卷）"),
Q(9,"七选五",2.5,MIND+"\n请选出第39空的最佳选项。",MOPTS,"B",
"原解析核对+独立作答一致：空为小标题，空后小口充分咀嚼，B项Eat slowly and chew thoroughly概括段意。",
["七选五","阅读理解","说明文","正念饮食","健康生活","段落标题","主旨概括"],
"七选五正念饮食篇第39空（2026第二次模拟全国二卷）"),
Q(10,"七选五",2.5,MIND+"\n请选出第40空的最佳选项。",MOPTS,"C",
"原解析核对+独立作答一致：空后This simple act指代空处动作，C项Put chopsticks down after each bite与放慢感知身体衔接。",
["七选五","阅读理解","说明文","正念饮食","健康生活","指代衔接","段落衔接"],
"七选五正念饮食篇第40空（2026第二次模拟全国二卷）"),
Q(11,"写作·应用文",15,
"假定你是李华，最近体验了一个“人机互动(Human-AI Interaction)”项目，打算在英语课前三分钟演讲中分享这次体验。请写一篇演讲稿，内容包括：(1) 你的体验感受；(2) 使用AI的建议。注意：(1) 写作词数应为80个左右；(2) 请按如下格式作答。\nGood morning, everyone!",
[],
"Good morning, everyone! Recently I participated in a \"Human-AI Interaction\" program. At first I was curious, then impressed by how quickly AI answered my questions and offered ideas, which gave clear explanations and suggested learning resources. The interaction felt natural and helpful, but I also noticed sometimes AI made mistakes.\nTo make the most of AI, here are my simple tips. Firstly, ask clear questions as specific prompts generate better answers. Secondly, think critically. AI isn't perfect, so we should check its suggestions cautiously. Finally, use it as a tool, not a replacement for real-world practice.\nAI is powerful, but our creativity and effort matter more. Let's embrace technology wisely!",
"参考范文核对+独立要点复核一致：好奇惊叹于AI快速答疑荐资源亦见其出错体验感受/提问具体批判核查作工具不替代实践三建议两要点全覆盖；演讲开场收束齐全。",
W+["演讲","演讲稿","发言稿","人机互动","人工智能","体验分享","使用建议"],
"演讲稿：人机互动体验（2026第二次模拟全国一卷）"),
Q(12,"写作·应用文",15,
"假定你是李华，你注意到身边不少同学因忙于备考而忽视了体育锻炼。请你为校“英语天地”宣传栏写一封倡议书，号召同学们积极参与体育锻炼，内容包括：1. 简述现状；2. 推荐运动项目并说明理由；3. 发出倡议。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nStrive for Dreams, Sweat for Fitness\nDear fellow students,",
[],
"Strive for Dreams, Sweat for Fitness\nDear fellow students,\nRecently, many of us have been so occupied with exam preparation, shoulders stiff, eyes dry, even depression and inefficiency dragging us back. Buried in endless papers, I still urge all of us to work out regularly, for health is the foundation of academic progress.\nSkipping rope is what I strongly recommend. It takes little space, and just 15-20 minutes a day can improve our heart function, build up endurance, and refresh our minds, ultimately refueling our study. Even if the weather is unpleasant or time is tight, we can break it into short indoor sessions that may still help us stay active.\nLet's put down our books for a while and move our bodies. Sweat today, shine tomorrow!",
"参考范文核对+独立要点复核一致：备考久坐肩僵眼干效率低下现状/推荐跳绳占地小强心肺耐力醒脑理由/放下书本动起来倡议三要点全覆盖；范文标题与称呼粘连已分行明示。",
W+["倡议书","投稿","体育锻炼","健康生活","跳绳推荐","发出倡议","标题"],
"倡议书：积极体育锻炼（2026第二次模拟全国二卷）"),
]))
def build(p):
    qs=[]
    for q in p['qs']:
        qs.append({"id":f"{p['pid']}-{q['no']}","no":q['no'],"paperId":p['pid'],
          "province":p['province'],"subject":"英语","year":p['year'],"type":q['type'],
          "score":q['score'],"stem":q['stem'],"options":q['options'],"answer":q['answer'],
          "analysis":q['analysis'],"tags":q['tags'],"source":q['source'],"checkpointTags":[]})
    return {"answerNote":p['note']+" 来源："+p['url'],
            "paper":{"id":p['pid'],"province":p['province'],"subject":"英语","year":p['year'],
                     "duration":p['duration'],"totalScore":p['totalScore']},
            "questions":qs}
def main():
    built=[(p,build(p)) for p in PAPERS]
    for p,d in built:
        for m in MIRRORS:
            with open(os.path.join(ROOT,m,p['file']),'w',encoding='utf-8') as f:
                json.dump(d,f,ensure_ascii=False,indent=1,sort_keys=True)
        print(p['file'],len(d['questions']))
    for m in MIRRORS:
        path=os.path.join(ROOT,m,'index.json'); idx=json.load(open(path,encoding='utf-8'))
        if any(x['id']==built[0][0]['pid'] for x in idx['papers']):
            print('index already has, skip',m); continue
        for p,d in built:
            n=len(d['questions']); obj=sum(1 for q in d['questions'] if q['options'])
            idx['papers'].append({
              "answerFile":{"filename":p['title'],"sourceName":p['sourceName'],"sourceUrl":p['url'],"url":None},
              "credibility":"公开转载","duration":p['duration'],"examType":"mock","grade":p['grade'],"id":p['pid'],
              "note":p['note'],
              "paperFile":{"filename":p['title'],"sourceName":p['sourceName'],"sourceUrl":p['url'],"url":None},
              "province":p['province'],"questionCount":n,
              "structure":{"objective":obj,"subjective":n-obj},
              "structuredFile":p['file'],"subject":"英语","title":p['title'],"totalScore":p['totalScore'],"year":p['year']})
        tot=sum(len(d['questions']) for _,d in built)
        idx['perSubject']['英语']['papers']+=len(built)
        idx['perSubject']['英语']['structured']+=tot
        idx['totals']['papers']+=len(built); idx['totals']['structuredPapers']+=len(built)
        idx['totals']['structuredQuestions']+=tot; idx['totals']['searchIndexEntries']+=len(built)
        idx['version']=idx.get('version',0)+1; idx['updatedAt']="2026-12-12"
        idx['batch']=("v9.71 Lane A（2026-12-12，分支v971-mock-eng，基线origin/main=cfdee38）英语扩库新增6套/35题："
          "应用文13类精选4（邀请/建议/推荐/感谢）+河南二模应用文12（报道/申请/招领/约稿/邀请/通知/投稿x4/告知/图表/看法）"
          "+读后续写7（宁德/台州/雪花/东莞/揭阳/万圣节/幼儿园）+七选五2篇10+演讲倡议2；"
          "真题8篇与咨询信广告图跳过、续写Passage1-3查重撤下、博物馆图表数据转录，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.71 Lane A英语：推荐信+1（1→2）、邀请信+2、建议信+1、感谢信+1（兼书评）、报告/活动报道+1、申请信+1、启事招领+1、约稿信+1、通知+1、投稿+4、告知信+1、图表作文+1（3→4，数据转录）、看法信+1、倡议书+2、演讲/发言稿+1、读后续写+7、七选五+10；跳过明示：专题05真题8篇不入模拟库、咨询信广告图未展示、续写汇编Passage1-3已在库查重撤下、揭阳范文二三未入、同卷听力阅读完形语法未收（完形超配额）。")
        with open(path,'w',encoding='utf-8') as f: json.dump(idx,f,ensure_ascii=False,indent=1,sort_keys=True)
    for rel in ["shared-data/papers-index.json","ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]:
        path=os.path.join(ROOT,rel); pi=json.load(open(path,encoding='utf-8'))
        if any(x['id']==built[0][0]['pid']+'-paper' for x in pi): continue
        for p,d in built:
            n=len(d['questions']); obj=sum(1 for q in d['questions'] if q['options'])
            pi.append({"credibility":"公开转载","duration":p['duration'],"examType":"mock",
              "filename":p['title'],"grade":p['grade'],"id":p['pid']+'-paper',"kind":"paper",
              "note":p['note'],"province":p['province'],"source":p['sourceName'],"sourceUrl":p['url'],
              "structure":{"objective":obj,"subjective":n-obj},"subject":"英语","url":None,"year":p['year']})
        with open(path,'w',encoding='utf-8') as f: json.dump(pi,f,ensure_ascii=False,indent=1,sort_keys=True)
    tags=[len(q['tags']) for _,d in built for q in d['questions']]
    print('total',sum(len(d['questions']) for _,d in built),'tag avg',round(sum(tags)/len(tags),2))
    print(collections.Counter(q['type'] for _,d in built for q in d['questions']))
    print(collections.Counter(t for _,d in built for q in d['questions'] for t in q['tags']).most_common(15))
if __name__=='__main__': main()
