#!/usr/bin/env python3
"""StudyBot v9.72 Lane A 英语扩库。基线 bdc6e47（461套/7995题）。
优先写作各子类+读后续写+七选五（完形/语法超配额不收，听力无录音稿不收）。
新收6套公开免费来源共32题：
1 山东一模应用文A 6（专题08山东专用公开预览前10/21页：滨州投稿数字极简/青岛投稿
  劳动名言/日照求助阅读调查/临沂询建议AI发明/东营跟帖蔬菜基地/枣庄邀请太极）。
2 山东一模应用文B 6（同预览：济宁发言音乐/聊城应聘志愿者/淄博图表投稿（数据
  75/60/55/10转录入题干非图依赖）/潍坊投稿碎片运动/济南推荐书法课/菏泽建议英语角；
  预览后11页未展示不入）。
3 全国一模应用文 6（专题08全国通用公开预览前10/34页：石家庄感谢故事书/涿州介绍
  心理健康周/渭南申请策划团队/太原汇报标识调查求指导/邯郸分享劳动实践/马鞍山投稿
  时间管理；预览后24页未展示不入）。
4 湖南二模读后续写A 4（专题08湖南专用公开预览前10/25页：岳阳错推车火锅/湘潭一中
  生日爷爷（范文tum更正turn明示）/长郡社区花园/湘潭洗狗善意循环）。
5 湖南二模读后续写B 4（同预览：常德坠井救援/张家界救狐/郴州金币魔术传承/长沙名校
  联盟恐龙数学；预览后15页未展示不入）。
6 时文冲刺07七选五5+建议信1（教师版公开预览前6/12页：考试焦虑BEACF+建议Jack；
  同卷阅读/完形/语法未收，完形语法超配额）。
双验：逐题独立作答/要点复核与原答案对照一致才入。图依赖：本批无图依赖入库存
（淄博图表数据转录已明示）。tags多标签均值>=6，checkpointTags空。
用法: python3 scripts/intake_english_v972.py
"""
import json, os, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,
                analysis=analysis,tags=tags,source=source)
W=["应用文写作","书面表达","应用文"]
C=["读后续写","书面表达","记叙文续写"]
# ---- 1 山东一模应用文A ----
PAPERS.append(dict(
file="2026-shandong-writing-a-english.json",pid="mock-2026-shandong-writing-a-english",
province="山东",year=2026,grade="高三",duration=60,totalScore=90,
title="山东一模应用文A 6题：投稿+求助+询建议+跟帖+邀请（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432114.html",
note="夜雨聆风专题08山东专用教师版公开预览（共21页，公开展示前10页）入库6题：滨州投稿数字极简+青岛投稿劳动名言+日照求助阅读调查+临沂询建议AI发明+东营跟帖蔬菜基地（范文tomatoes后句号空格已规范明示）+枣庄邀请太极交流。范文逐题独立要点复核一致。每题15分、满分90分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·山东滨州·一模）你校英文报“Teenage Life”栏目正在征集有关“Digital Minimalism”的稿件。请你写一篇短文投稿，内容包括：1. 同学们过度使用电子产品的现象；2. 数字极简主义带给你的改变；3. 向同学们发出倡议。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nLess Screen, More Life",
[],
"Less Screen, More Life\nNowadays, we teenagers have been exposed to various digital devices. We have become so dependent on technology that we are losing our ability to connect with one another.\nFortunately, I have benefited a lot from \"digital minimalism\". Firstly, I begin to appreciate the world directly rather than through a screen. For example, I spend more time reading books instead of playing video games. Secondly, I have become more productive. After getting rid of my phone, I have more time to pursue other hobbies.\nI am calling on all of us to put our phones aside and experience this colorful world.",
"参考范文核对+独立要点复核一致：过度依赖电子产品失联结现象/直接赏世界多读书与更高效两改变/放下手机体验世界倡议三要点全覆盖；含so...that与benefit from句式。范文标题为题干给定格式，入库补回标题行明示。",
W+["投稿","数字极简主义","电子产品","倡议","健康生活","so that句型"],
"投稿：数字极简主义（2026山东滨州一模）"),
Q(2,"写作·应用文",15,
"（2026·山东青岛·一模）你校将以五一劳动节为主题举办英语征文比赛。请你结合以下名言，写一篇短文投稿，内容包括：（1）你对名言的理解；（2）你的相关经历。\nThe most beautiful things in the world are created by labor, by the clever hands of people.—Gorky\n注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nFrom what Gorky said, I believe",
[],
"From what Gorky said, I believe true beauty springs from labor and human wisdom. Last summer, I joined a community garden project. At first, I doubted my ability to grow anything. Yet as I dug soil, planted seeds, and watered daily, I witnessed tiny sprouts pushing through earth. My rough hands and sunburned skin felt like badges of honor when we finally harvested fresh tomatoes. That moment taught me: labor changes both land and spirit. The sweetness of those tomatoes came not just from sunshine, but from patience and effort.",
"参考范文核对+独立要点复核一致：美源于劳动与智慧理解/社区菜园挖土播种浇水收获番茄经历两要点全覆盖；含spring from与not just...but句式。",
W+["投稿","征文","劳动节","名言理解","亲身经历","社区菜园"],
"投稿：劳动名言与经历（2026山东青岛一模）"),
Q(3,"写作·应用文",15,
"（2026·山东日照·一模）假定你是校英文报记者李华，正在做关于“青少年阅读习惯”的调查研究，期间遇到了一些困难。请你给外教David写一封邮件，内容包括：（1）你的困难；（2）寻求建议。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear David,\nI am writing to seek your help.\nYours,\nLi Hua",
[],
"Dear David,\nI'm writing to seek your help. These days, I'm conducting a survey about teenagers' reading habits, and I've come across some problems that puzzle me a lot.\nFirst, I find it challenging to design effective survey questions. Many of my questions are either too general or lead to inaccurate answers, which makes the data unconvincing. Second, I'm not sure how to analyze and present the collected data in a professional way in English so that I can draw meaningful conclusions.\nCould you please offer me some suggestions on how to improve my survey questions and data analysis? I'd really appreciate your help.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：问卷设计过泛致数据不可信与英文分析呈现两困难/请教问卷与数据分析建议两要点全覆盖；含either...or与so that句式。",
W+["求助信","寻求建议","阅读习惯调查","问卷设计","数据分析","外教"],
"求助信：阅读习惯调查困难（2026山东日照一模）"),
Q(4,"写作·应用文",15,
"（2026·山东临沂·一模）假定你是李华，你设计了一款助力青少年身心健康的AI小发明，准备参加学校“AI for Health”科技创新大赛。请你给外国好友Jason写一封邮件，询求建议。内容包括：1.介绍作品；2.询求建议。注意：1.写作词数应为80词左右；2.请按如下格式在答题卡的相应位置作答。\nDear Jason,\nYours,\nLi Hua",
[],
"Dear Jason,\nHow is everything going? I'm writing to ask for your advice on my invention for the school AI competition \"AI for Health\".\nI have designed a small AI device to improve teenagers' physical and mental health. It can monitor daily exercise, sleep quality and stress levels, and also give helpful suggestions on study and relaxation. Besides, it provides relaxing music and positive messages to keep us in a good mood.\nSince you're good at AI and design, could you please give me some advice? I wonder whether its functions are practical and how I can make it better.\nLooking forward to your reply.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：监测运动睡眠压力并荐放松音乐作品介绍/功能是否实用如何改进询建议两要点全覆盖；含whether宾语从句。",
W+["询建议信","AI发明","身心健康","科技创新大赛","功能介绍","期待回复"],
"询建议信：AI健康小发明（2026山东临沂一模）"),
Q(5,"写作·应用文",15,
"（2026·山东东营·一模）假定你是学生李华，上周末参加了学校组织的为期一天的蔬菜基地社会实践，收获颇丰。你校英文公众号Youth Voice正发起以Field Labor为主题的互动分享，请你撰写跟帖，内容包括：1. 简述经历；2. 分享收获。（参考词汇：蔬菜基地 vegetable base）注意：1. 词数80词左右；2. 请按如下格式在答题卡的相应位置作答；3. 开头结尾已给出，不计入总词数。\nHello guys!\nDrop your story below!",
[],
"Hello guys! I'm inclined to share my social practice at a nearby vegetable base last Saturday, which turned my textbook knowledge of labor into real-life learning.\nGuided by local farmers, we watered crisp lettuce, cleared stubborn weeds, and sorted plump tomatoes. Besides, we also learned to identify crop pests, use organic compost, and joined a mini soil fertility workshop.\nNot only did the experience teach me every bite of food stems from persistent care, but it also revealed that growth thrives amid the sweat of the field. It is these hands-on experiences that let us taste harvest joy and build a down-to-earth mindset.\nDrop your story below!",
"参考范文核对+独立要点复核一致：浇生菜除草分拣番茄辨虫害堆肥土壤课经历/食物源于悉心照料与脚踏实地收获两要点全覆盖；含not only倒装与强调句。范文tomatoes后句号空格已规范明示。",
W+["跟帖","分享帖","社会实践","蔬菜基地","田间劳动","收获分享"],
"跟帖：蔬菜基地社会实践（2026山东东营一模）"),
Q(6,"写作·应用文",15,
"（2026·山东枣庄·一模）假定你是李华，你校外教Jenny喜欢打太极拳。下周，学校武术社团将进行展示交流活动，请给她写一封邮件，邀请她参加活动，内容包括：（1）时间地点；（2）活动形式。注意：（1）词数80左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Jenny,\nI'm writing to invite you to attend a Chinese martial art activity to be held next week.\nYours,\nLi Hua",
[],
"Dear Jenny,\nI'm writing to invite you to attend a Chinese martial art activity to be held next week.\nThe activity will take place at the school playground from 2:00 pm to 4:00 pm on Saturday. As you love tai chi, it's a great chance for you to communicate with fellow enthusiasts.\nDuring the event, members of the martial art club will show tai chi, kung fu and other forms. There will also be an exchange session where you can share your experience and even try practicing together.\nI sincerely hope you can come and enjoy it. Looking forward to your reply.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：周六下午2至4点学校操场时间地点/太极功夫展示与交流体验活动形式两要点全覆盖；含where定语从句。",
W+["邀请信","太极拳","武术社团","活动邀请","时间地点","期待回复"],
"邀请信：武术展示交流（2026山东枣庄一模）"),
]))
# ---- 2 山东一模应用文B ----
PAPERS.append(dict(
file="2026-shandong-writing-b-english.json",pid="mock-2026-shandong-writing-b-english",
province="山东",year=2026,grade="高三",duration=60,totalScore=90,
title="山东一模应用文B 6题：发言+应聘+图表投稿+推荐+建议（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432114.html",
note="夜雨聆风专题08山东专用教师版公开预览（共21页，公开展示前10页）入库6题：济宁发言音乐与学习+聊城应聘志愿者+淄博图表投稿（图表数据75%/60%/55%/10%转录入题干、非图依赖）+潍坊投稿碎片运动+济南推荐书法课+菏泽建议英语角；预览后11页未展示不入。范文逐题独立要点复核一致。每题15分、满分90分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·山东济宁·一模）外教Jenny计划在下周的口语课上开展题为“Does listening to music disturb your study?”的讨论。请你写一篇发言稿，内容包括：(1)陈述观点；(2)阐释理由。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nGood morning! I feel honored to deliver a speech today.",
[],
"Good morning! I feel honored to deliver a speech today. Does listening to music disturb our study? Absolutely not! Actually, it can serve as a fantastic study companion.\nWhen I'm wrestling with tough problems, soft background music tends to ease my tension, blocking out random distractions. Whenever I get lost in their catchy tunes and vibrant lyrics, it's like opening a door to a linguistic and cultural wonderland. This not only improves my language skills but also gives me a deeper understanding of Western culture.\nPersonally, music doesn't merely make studying less of a chore; it transforms studying into a more enjoyable and fruitful experience. Let's embrace music and make learning a truly delightful journey. Thank you for listening!",
"参考范文核对+独立要点复核一致：音乐不扰学反为伙伴观点/缓紧张屏干扰与提语言懂文化两理由两要点全覆盖；发言开场收束齐全。",
W+["发言稿","演讲稿","音乐与学习","观点阐述","理由阐释","口语课讨论"],
"发言稿：听音乐是否扰学（2026山东济宁一模）"),
Q(2,"写作·应用文",15,
"（2026·山东聊城·一模）假设你是李华，你市外事办正在招募志愿者，在暑期接待外国游客，要求用英语写应聘信。请你写信应聘，内容包括：1. 提出申请；2. 个人优势；3. 希望获准。注意：1. 写作词数应为80左右；2. 请按如下格式在答题卡的相应位置作答。\nDear Sir/ Madam,\nYours,\nLi Hua",
[],
"Dear Sir/ Madam,\nI'm Li Hua, a senior high school student. I'm writing to apply for the volunteer position to receive foreign tourists during the summer vacation.\nI have a good command of English and can communicate fluently with foreigners. Besides, I'm familiar with our city's places of interest and culture, which enables me to introduce our city well. I'm also patient and friendly, good at getting along with people from different countries.\nI sincerely hope I can be admitted as a volunteer. I will try my best to do the job well and leave a good impression on foreign tourists.\nYours faithfully,\nLi Hua",
"参考范文核对+独立要点复核一致：申请暑期接待外宾志愿者/英语流利熟名胜文化耐心友善优势/望获准尽力留好印象三要点全覆盖；含have a good command of句式。",
W+["应聘信","申请信","志愿者","接待外国游客","个人优势","希望获准"],
"应聘信：暑期志愿者（2026山东聊城一模）"),
Q(3,"写作·应用文",15,
"（2026·山东淄博·一模）学校英文报开展了针对Students' Preferred Ways of Learning English After Class的调查。请根据图表中的调查结果写一篇短文投稿，内容包括：(1)描述图表并分析原因；(2)对英语学习提出建议。图表数据（转录）：用App或看视频学英语75%，做纸质练习60%，读英文书刊55%，参加英语角10%。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nStudents' Preferred Ways of Learning English After Class",
[],
"Students' Preferred Ways of Learning English After Class\nA survey about students' after-class English learning methods is shown above. 75% of students prefer learning via apps or watching videos, the most popular choice. 60% of students do paper exercises, 55% choose reading English books or magazines, and only 10% participate in English corner. Digital learning is popular mostly for its great convenience, which caters to most students' study requests.\nIn my opinion, we should combine different ways: practice oral English more besides digital learning to improve overall ability.",
"参考范文核对+独立要点复核一致：75/60/55/10四数据描述与数字学习便利原因/结合多种方式多练口语建议两要点全覆盖；图表数据转录入题干、非图依赖明示。",
W+["投稿","图表作文","调查报告","课后英语学习","数据描述","学习建议"],
"图表投稿：课后英语学习方式（2026山东淄博一模）"),
Q(4,"写作·应用文",15,
"（2026·山东潍坊·一模）近期，你校发起了主题为“Small Moves，Big Health”的倡议，旨在倡导同学们将碎片化运动融入日常生活，提升身心健康。学校英文报社现向全体同学征稿，邀请大家分享参与经历。请你写一篇短文投稿，内容包括：1.你的具体做法;2.你的收获。\nSmall Moves, Big Health",
[],
"Small Moves, Big Health\nSince the launch of the \"Small Moves, Big Health\" activity, I've seized fragmented time to practice light exercise consistently.\nDuring 10-minute class breaks, I skip rope with classmates. On my way to and from school, I walk 20 minutes instead of taking the bus. After evening self-study, I do 5-minute stretches to relax tired muscles. These tiny acts have become my daily routine.\nThe gains are remarkable. Physically, I'm more energetic in classes and rarely get sick. Mentally, short workouts relieve my study stress, helping me focus better. Truly, small consistent moves bring big health benefits.\nI'll stick to these habits, as every tiny step leads to a healthier life.",
"参考范文核对+独立要点复核一致：课间跳绳步行上学晚自习后拉伸做法/精力充沛少生病与减压专注收获两要点全覆盖；含instead of句式。",
W+["投稿","碎片化运动","健康生活","具体做法","收获分享","跳绳"],
"投稿：碎片运动大健康（2026山东潍坊一模）"),
Q(5,"写作·应用文",15,
"（2026·山东济南·一模）假设你是李华，你校英国交换生Charles来信寻求中国传统文化校本课程的选课建议，请你回信，内容包括：(1)推荐一门课程；(2)推荐理由。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nDear Charles,\nYours,\nLi Hua",
[],
"Dear Charles,\nI'm glad you're interested in our school's Chinese traditional culture courses! I highly recommend Chinese Calligraphy.\nCalligraphy isn't just about writing beautifully — it's a window into Chinese philosophy, history, and aesthetics. Through practicing strokes, you'll learn patience, focus, and the balance of form and spirit. Plus, you'll get to use real brushes, ink, and rice paper, which is both relaxing and deeply cultural. Many international students find it surprisingly enjoyable and meaningful!\nIf you choose this course, I'd be happy to practice with you after class.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：推荐中国书法课/窥哲学历史美学练耐心专注用笔墨纸两要点全覆盖；含which非限制性定语从句。",
W+["推荐信","建议信","选课推荐","中国书法","传统文化","交换生"],
"推荐信：书法校本课程（2026山东济南一模）"),
Q(6,"写作·应用文",15,
"（2026·山东菏泽·一模）假定你是李华，外教Lisa计划下周六上午在学校操场举行英语角活动，但是同学们参与积极性不高。请你给她写一封邮件，内容包括：1．分析问题；2．提出建议。注意：1．写作词数应为80个左右；2．请按如下格式在答题卡的相应位置作答。\nDear Lisa,\nI'm Li Hua from Class 1. I'm writing to talk about our campus English Corner next Saturday morning.\nYours,\nLi Hua",
[],
"Dear Lisa,\nI'm Li Hua from Class 1. I'm writing to talk about our campus English Corner next Saturday morning.\nI've noticed that students are not very active in participating. The main reasons are that the activity form is single, usually just free talk, which makes some shy students nervous. Besides, many students think it's hard to keep up with others if their English is not good.\nTo solve this, I suggest adding interesting activities like English games or song singing. It can reduce pressure and attract more students. Also, we can divide students into small groups according to their English level, so everyone can join in easily.\nI hope my suggestions will help.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：形式单一自由谈令羞涩紧张与怕跟不上问题分析/加游戏唱歌与按水平分组建议两要点全覆盖；含suggest doing句式。",
W+["建议信","英语角","问题分析","提出建议","活动改进","外教"],
"建议信：英语角参与度（2026山东菏泽一模）"),
]))
# ---- 3 全国一模应用文 ----
PAPERS.append(dict(
file="2026-national-writing-english.json",pid="mock-2026-national-writing-english",
province="全国（写作专项）",year=2026,grade="高三",duration=60,totalScore=90,
title="全国一模应用文6题：感谢+介绍+申请+汇报+分享+投稿（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432031.html",
note="夜雨聆风专题08全国通用教师版公开预览（共34页，公开展示前10页）入库6题：石家庄感谢故事书+涿州介绍心理健康周+渭南申请策划团队+太原汇报标识调查求指导+邯郸分享劳动实践+马鞍山投稿时间管理；预览后24页未展示不入。范文逐题独立要点复核一致。每题15分、满分90分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·河北石家庄·一模）假定你是李华，外教Henry在回国前赠送了一套英文故事书给你。请你给他写一封邮件，内容包括：（1）表示感谢；（2）读后感受。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Henry,\nYours,\nLi Hua",
[],
"Dear Henry,\nI'm writing to express my sincere thanks for the set of English storybooks you gave me before you returned to your country. I have read them carefully and benefited a lot.\nThe stories are so interesting and attractive that I can hardly put them down. Not only do they make my spare time more enjoyable, but they also help me improve my English vocabulary and reading skills greatly. What's more, I have learned much about foreign cultures from them.\nThank you again for your wonderful gift. I will keep them well.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：谢赠英文故事书/爱不释手增词汇阅读懂异国文化读后感两要点全覆盖；含not only倒装句式。",
W+["感谢信","英文故事书","读后感受","外教","词汇阅读","异国文化"],
"感谢信：英文故事书（2026河北石家庄一模）"),
Q(2,"写作·应用文",15,
"（2026·河北涿州·一模）假定你是李华，你校最近开展了一次“心理健康教育周”活动。请你给外国网友James写一封电子邮件，向他介绍此次活动，内容包括：(1)活动的目的和内容；(2)你的感受。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nDear James,\nYours,\nLi Hua",
[],
"Dear James,\nI'm writing to tell you about a recent \"Mental Health Education Week\" held at our school, which has left a deep impression on me.\nThe activity aimed to help us care more about our mental health. We attended useful lectures on dealing with pressure and joined group discussions to share our feelings.\nI really benefited a lot from it. I learned practical ways to relax myself and became more willing to communicate with others. I hope our school can hold more activities like this.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：关爱心理健康目的与减压讲座小组讨论内容/学会放松更愿沟通感受两要点全覆盖。",
W+["介绍信","活动介绍","心理健康教育周","减压讲座","感受分享","外国网友"],
"介绍信：心理健康教育周（2026河北涿州一模）"),
Q(3,"写作·应用文",15,
"（2026·陕西渭南·一模）假定你是李华，你校国际部计划组建一个“校园生活创意策划团队”。请你给负责人Mr. White写一封申请信加入该团队，内容包括：1.申请原因；2.未来设想；3.自身优势。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Mr. White,\nI am Li Hua from Class 3, Grade 3.\nYours sincerely,\nLi Hua",
[],
"Dear Mr. White,\nI am Li Hua from Class 3, Grade 3. I am writing to apply to join the Campus Life Creative Planning Team, as I am passionate about organizing activities and eager to make our campus life more colorful.\nIf I am accepted, I plan to design interesting activities like campus cultural salons and DIY workshops to enrich students' spare time. I am good at communicating with others and have experience in planning class activities, which enables me to work well in a team.\nI would be grateful if you could give me a chance. Looking forward to your reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：热爱组织活动愿丰富校园申请原因/文化沙龙DIY工作坊设想/善沟通有策划经验优势三要点全覆盖。",
W+["申请信","创意策划团队","申请原因","未来设想","自身优势","校园生活"],
"申请信：校园生活创意策划团队（2026陕西渭南一模）"),
Q(4,"写作·应用文",15,
"（2026·山西太原·一模）假定你是李华，你的外教Mr. Smith上周布置了“调查本地景区英文标识规范性”的项目式学习任务。作为小组长，请你给他写一封邮件，内容包括：(1)汇报调查结果和面临的问题；(2)请求专业指导。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nDear Mr. Smith,\nBest wishes,\nLi Hua",
[],
"Dear Mr. Smith,\nI hope this email finds you well. I'm writing to update you on our project of investigating English signs at local scenic spots.\nOur group members have visited several sites and documented the signs that gave non-standard translations.\nWe've found some common problems, including grammatical errors, spelling mistakes, and Chinglish translations. These issues may confuse foreign visitors and limit effective cultural communication. However, despite our efforts, we remain uncertain about some of the AI-assisted corrections and are in need of your help. Could you kindly guide us on how to revise the non-native expressions as well as recommend relevant resources? Your professional guidance would greatly enhance the quality of our project.\nThank you for your support. We look forward to your advice.\nBest wishes,\nLi Hua",
"参考范文核对+独立要点复核一致：走访多景点记录不规范译法语法拼写中式英语问题/请指导修订荐资源两要点全覆盖。",
W+["汇报信","求助信","英文标识调查","项目式学习","请求指导","景区翻译"],
"汇报信：景区英文标识调查（2026山西太原一模）"),
Q(5,"写作·应用文",15,
"（2026·河北邯郸·一模）假定你是李华，上周你参加了学校组织的“劳动实践周”活动，在当地一个农场体验了干农活。请你给外国网友Chris写一封电子邮件，分享这次经历，内容包括：（1）劳动过程；（2）你的收获。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Chris,\nYours,\nLi Hua",
[],
"Dear Chris,\nI'm writing to share my experience in the \"Labor Practice Week\" organized by our school last week. We went to a local farm and participated in planting vegetables, which was an unforgettable experience.\nUnder the farmers' guidance, I learned to dig holes, sow seeds and water them carefully. At first, I was clumsy, but I kept practicing patiently. After a whole day's hard work, I was exhausted but full of joy.\nThis experience taught me the value of labor and helped me realize how hard it is to get food. I hope you can have a similar experience someday.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：农场挖坑播种浇水由笨拙到熟练过程/懂劳动价值知食物来之不易收获两要点全覆盖。",
W+["分享信","劳动实践周","农场劳动","劳动过程","收获感悟","外国网友"],
"分享信：劳动实践周（2026河北邯郸一模）"),
Q(6,"写作·应用文",15,
"（2026·安徽马鞍山·一模）学校英文报增设一个栏目“Time Management”，请你结合自己的经历写一篇短文投稿，内容包括：你的经历和你的感受。1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。",
[],
"Time Management\nLast semester, I struggled with poor time management. I often procrastinated on assignments and stayed up late cramming before exams. As a result, I felt constantly stressed and my grades suffered.\nDetermined to change, I started using a simple planner. Every Sunday evening, I would list all tasks for the week and prioritize them. I also set specific time blocks for studying and took regular breaks. Within a month, I noticed a significant difference. I finished assignments ahead of deadlines and had more free time for hobbies.\nThis experience taught me that effective time management isn't about squeezing every minute—it's about planning wisely and staying disciplined.",
"参考范文核对+独立要点复核一致：拖延熬夜突击成绩受损到用计划本排优先分时段经历/时间管理贵在规划自律感受两要点全覆盖。",
W+["投稿","时间管理","亲身经历","计划本","感受感悟","学习习惯"],
"投稿：时间管理（2026安徽马鞍山一模）"),
]))
# ---- 4 湖南二模续写A ----
PAPERS.append(dict(
file="2026-hunan-continuation-a-english.json",pid="mock-2026-hunan-continuation-a-english",
province="湖南",year=2026,grade="高三",duration=60,totalScore=100,
title="湖南二模读后续写A 4题：错推车火锅+生日爷爷+社区花园+洗狗善意（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91430436.html",
note="夜雨聆风专题08湖南专用教师版公开预览（共25页，公开展示前10页）入库4题：岳阳错推车四川火锅+湘潭一中生日爷爷（范文tum更正为turn明示）+长郡社区花园+湘潭洗狗善意循环。范文逐题独立情节复核一致。每题25分、满分100分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,
"(2026·高三·湖南岳阳·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之成为一篇完整的短文。\nThe Wrong Trolley (手推车) — an Amazing Food Adventure\nOn Saturday, Mum went to visit her friends in the city, and Ollie, Dad and I went to do the shopping. The car park at the supermarket was very full. Inside, it was packed like sardines in a tin, every checkout full of trolleys and staff busy running around. Dad said we needed to work together: Ollie pushed the trolley, I checked the list, and he did the running and grabbing. When we walked past the flower stand, Dad picked a big bunch of yellow flowers, saying, \"We may be in a rush, but we still have to take time to smell the roses.\"\nWe inched through the crowds, ticking off things on the list one by one. We passed the exotic (异国风味的) foods section without getting anything — our family isn't very good with new foods. Dad picked out a big chicken for a roast dinner. Tired of the slow pace, Dad suggested we leave the trolley, split the list three ways and go back and forth. It worked, and soon we reached the checkout. Dad told us to wait outside and he picked up a magazine while unloading. After Dad came out, he unlocked the car. \"Home!\" said Ollie. \"We'll have a roast dinner tonight!\"\nBack home, I noticed the yellow flowers were missing. As we unpacked, there was no chicken or frozen peas we'd bought, but strange items: Tofu, mushrooms, meatballs, chilli sauce, soup base and others. Dad sighed, \"We've taken the wrong trolley!\" It must have happened when we left the trolley behind or when Dad was distracted by the magazine at the checkout.\nDad looked around in the shopping bags. \"Well, I guess we could try something else. But what on earth do we do with these?\" He held up some packets of spices. We looked on the Internet and found the ingredients were for the spicy hotpot from Sichuan, China, which is often a stew (炖煮的菜肴) served with chilli sauce. \"Your mum quite likes a stew,\" Dad nodded at us.\n注意：(1)续写词数应为150个左右;(2)请按如下格式在答题卡的相应位置作答。\nThat afternoon we got to work, following the online recipe for the Sichuan hotpot.\nWhen Mum returned home, she immediately smelled something different.",
[],
"That afternoon we got to work, following the online recipe for the Sichuan hotpot. We split the tasks right away: Dad handled the spicy soup base, stewing the chilli sauce and spice packets over low heat. Ollie and I washed the mushrooms, diced the tofu, and cut the meatballs into bite-sized pieces. We worked together, chatting and laughing, and before long, a rich, numbing-spicy smell filled the whole kitchen, wrapping us in warmth. By the time we finished, a steaming, fragrant hotpot sat ready on the table, far better than we'd expected.\nWhen Mum returned home, she immediately smelled something different. She walked into the kitchen, eyes wide with surprise at the unexpected feast. After we told her the whole story of the wrong trolley, she burst into laughter and took a bite, praising its amazing flavor nonstop. We sat around the table happily, savoring every bite of this lucky mistake. What started as a silly error turned into an amazing food adventure, and our family, once hesitant to try new foods, fell in love with this bold Sichuan flavor.",
"参考范文核对+独立情节复核一致：分工熬底料洗蘑菇切豆腐肉丸做成火锅承段首/妈妈惊喜大笑品尝全家爱上川味收束，两段首句衔接与错推车伏笔全回收。",
C+["家庭亲情","四川火锅","拿错推车","美食冒险","尝试新事物","独立主格"],
"读后续写：错推车火锅（2026湖南岳阳二模）"),
Q(2,"写作·读后续写",25,
"(2026·高三·湖南湘潭市一中·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nToday I turn eight, so whatever I say goes.\nGrandma was gardening when we pulled up for the party. I ran straight to her. \"Happy birthday, sweetie!\" She squeezed me into a hug, whispering about my favorite chocolate-strawberry cake she had made, and her intention to persuade my parents to let me play video games, which hadn't happened since I was six. Then, I noticed Grandpa, who, contrary to my grandma, always sits outside and complains that the air isn't as fresh as it is in the mountains where he used to go hiking for days when he was young, and that kids have no respect, claiming that all they do is play video games. Now on the porch sat Grandpa, like a sack of wrinkled onions, asleep in a rocking chair, snoring like thunder, on his only grandson's birthday!\n\"Wake up, sleepyhead!\" I mounted the porch steps, only to be greeted by more snores. \"Fine,\" I groaned, \"we'll have the cake without you!\" It was Grandma's request to wait ten more minutes that brought me to tears. An angry hurricane was spinning up inside me, and I exploded. My fists clenched, I had been sobbing and screaming until Dad held my shoulder firmly. Mom touched my hair, instructing me to take a deep breath and relax.\nFinally, Grandpa was awake, coughing, snorting, and squinting right at me like an angry goat. \"Boy,\" he spoke in a rough, low voice, \"come here.\" He was struggling to his feet when Grandma hurried over with his walker, which Grandpa usually pushes at about 0.3 miles per hour. \"You and I,\" said Grandpa, \"are going on a walk.\" \"NO!\" I shouted. \"You can't tell me what to do!\" But Grandpa kept looking at me with that scary look on his face. Not even Grandma came to my rescue. Unwilling as I was, I gave in and dragged myself forward. Then we were inching down the path into the garden. I expected him to lecture me-about ceasing to be a spoiled child and respecting my elders, blah, blah, blah. Instead, he asked in a soft voice whether my parents were very busy. I was too confused to respond.\n注意:1.续写词数应为150左右:2.请按如下格式在答题卡的相应位置作答。\nParagraph 1: \"Help me sit there\", he demanded, pointing to a bench.\nParagraph 2: It hit me how selfish I was.",
[],
"\"Help me sit there\", he demanded, pointing to a bench. Considering that I can do whatever on my birthday, I was about to turn him down when his shaking legs and bent knees forced me to grip his arms and lower him down nice and slow. \"Thank you!\" he said, breathing hard like he had climbed a hill. Then he talked about his youth and his adventures in the mountains. I listened intently and asked good questions, realizing that there was more to him than just the grumpy old man I had seen earlier.\nIt hit me how selfish I was. I had been so focused on my own desires and frustrations that I had failed to see Grandpa as a person with his own stories and struggles. Thinking of all the attempts he had made to connect with me, I realized how impatient and disrespectful I was. It was then that I resolved to be more understanding and patient. When we returned to the party for the cake, I apologized to Grandpa and was responded with a big hug of forgiveness. In cheers of \"happy birthday,\" I shed tears again, but it somewhat felt more like my birthday than ever.",
"参考范文核对+独立情节复核一致：扶爷爷坐长椅听其青年登山故事承段首/自省自私道歉获拥抱原谅收束；范文tum更正为turn明示，两段首句衔接完整。",
C+["家庭亲情","生日","爷爷","成长感悟","理解耐心","强调句"],
"读后续写：八岁生日与爷爷（2026湖南湘潭市一中二模）"),
Q(3,"写作·读后续写",25,
"(2026·高三·湖南长沙长郡中学·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nAs soon as the chilly winds winter gave way to spring, Sarah, Tom, Mia and I would find ourselves in our community garden. Armed with a spade (铲子), seed packets, gardening gloves and the secret smiles that had slept through the long winter, we got to work side by side. Yet this year, the gentle breeze failed to ease the anxiety in my heart. My father's job transfer meant leaving behind the familiar streets, saying goodbye to my friends and parting with the Green Ark (方舟), the community garden shaped by our love and labor.\nOn the day of our departure, a soft rain fell. With misty eyes, we said our goodbyes. Sarah knew every plant by heart; Tom built wooden supports with steady hands; Mia painted flower beds with color and patience; I loved watching seedlings (幼苗) break through the soil. We had planned an autumn exhibition, but before summer arrived, I was gone. \"There will be gardens where you're going,\" Sarah said, tears clouding her eyes. Yes — but none could replace the land we had tended together.\nIn my new community, people passed one another with few greetings exchanged. Doors closed, conversations were brief and neighbors remained strangers. There was little sense of shared space or shared care. So did the garden. Weeds claimed the paths, weathered tools piled in the corner, and the roses bent low in the wind, lonely and tired.\nOne evening, unable to bear the garden, I called Sarah and poured out my loss. Before long, she came to see me, and we met in the garden of my community. Under the mild afternoon sun, we embraced, laughing in surprise. Then came a familiar sound — the click of tools, the sound of big scissors. I turned to see Tom and Mia standing there, as if no time had passed.\n注意：（1）续写词数应为150个左右；（2）请按如下格式在答题卡的相应位置作答。\nPressing a spade into my hand, Sarah led us into action.\nSeeing the well-tended garden, I decided to hold an exhibition in the community.",
[],
"Pressing a spade into my hand, Sarah led us into action. We cleared the overgrown weeds first. Then Tom repaired the wooden supports while Mia painted the weathered garden fence with a fresh coat of soft green. I hesitated for only a moment before digging in. As we worked, laughter and stories flowed, just as we had in the Green Ark. The tightness in my chest slowly eased. Neighbors passing by paused, some even stepping in to help, their initial caution melting into curiosity and then warmth. By sunset, the garden had shed its untended look, glowing with life and the promise of new blooms.\nSeeing the well-tended garden, I decided to hold an exhibition in the community. On the exhibition day, flowers bloomed and people gathered, talking and smiling. To my delight, Sarah, Tom, and Mia joined us as we set up a display of memories from the Green Ark reborn in this community. The garden, once a place of loneliness, became a new ark of connection. Neighbors who once passed silently stopped to chat, and doors that once closed remained open. I was gifted with the realization that it was more than a garden. It was a shared space, alive with care, friendship and a sense of belonging that would last far beyond the season.",
"参考范文核对+独立情节复核一致：除草修支架刷篱笆邻里加入花园重生承段首/办展邻里相聚悟共享空间与归属感收束，Green Ark伏笔全回收。",
C+["友情社区","社区花园","搬迁适应","邻里关系","归属感","定语从句"],
"读后续写：社区花园重生（2026湖南长沙长郡中学二模）"),
Q(4,"写作·读后续写",25,
"(2026·高三·湖南湘潭·二模) 阅读下面材料,根据其内容和所给段落开头语续写两段,使之构成一篇完整的短文。\nWe had a three-station self-service dog wash, which was extremely popular as the area has a lot of farms, and is close to a lot of hiking trails and has a large number of dog show enthusiasts.\nA customer came in one day with three, yes, THREE full-grown Saint Bernard dogs to give them all baths. Fortunately, she is very organized; She brought them in one at a time, and it was in the fall, so it was safe for them to be in the car with the windows cracked for a longer time. She and her delightful pets spent somewhere around five to six hours in the store, cycling one dog at a time and using the same tub (桶) so the other two were open to other customers.\nUnfortunately, one St. Bernard dog got a little too relaxed during her bath and leaned her roughly 130 lbs weight against the spigot (水龙头), causing the elbow joint (接合处) to bend and block the water flow. The customer apologized repeatedly, but my manager assured her it was OK. The customer switched the dog to another tub, and my manager took apart the affected spigot, removing the damaged elbow joint. With that in hand, he grabbed a few $20 and gave them to me with the joint and a request to go to the only nearby store, where the boss has a lovely yellow dog, for a new one.\nThe boss walked by just as I was considering going to ask for help. He greeted me and asked how he could help. I explained I worked at a pet store and that we needed a new part for one of our dog wash tubs. Then I handed him the elbow joint. To my great disappointment, his store didn't have this kind of elbow joint. What was worse, there were no other stores like this in the neighborhood. My store's business was going really well, and being unable to buy this part would affect our operations—I was extremely anxious and didn't know what to do.\n注意：(1)续写词数应为150个左右；(2)请按如下格式在答题卡的相应位置作答。\nThe boss noticed my confusion and glanced back at the elbow joint.\nLater that week, the boss came into our shop with his pet dog.",
[],
"The boss noticed my confusion and glanced back at the elbow joint. He sat down at a special tool, and placed the elbow joint in it. He then explained the problem could be solved if I gave him a couple of minutes. I expressed my surprise and gratitude. We chatted while he fixed the joint. He mentioned he had a dog of his own, asking how our dog wash worked. Within about ten minutes, the elbow joint was fixed. I headed back to my store. When I told my manager the joint had been fixed for free, he was surprised.\nLater that week, the boss came into our shop with his pet dog. I turned to my manager, introducing the boss as the gentleman who'd fixed our pipe fitting a few days earlier. My manager thanked the boss sincerely. Before long, he finished bathing his dog and came up to the registers. He reached for his wallet, but my manager said, \"You did us a solid, and we do you a solid.\" The boss thanked my manager enthusiastically and said he'd definitely bring his dog back next time his dog needed a bath. Truly, you never underestimate the power of the \"small kindnesses always circle back\".",
"参考范文核对+独立情节复核一致：老板免费修好接头回店告知经理承段首/老板带狗洗澡免单善意循环收束，两段首句衔接完整。题干$20后空格已规范明示。",
C+["善行义举","宠物店","水管接头","善意循环","互帮互助","宾语从句"],
"读后续写：洗狗店善意循环（2026湖南湘潭二模）"),
]))
# ---- 5 湖南二模续写B ----
PAPERS.append(dict(
file="2026-hunan-continuation-b-english.json",pid="mock-2026-hunan-continuation-b-english",
province="湖南",year=2026,grade="高三",duration=60,totalScore=100,
title="湖南二模读后续写B 4题：坠井救援+救狐+金币魔术+恐龙数学（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91430436.html",
note="夜雨聆风专题08湖南专用教师版公开预览（共25页，公开展示前10页）入库4题：常德坠井救援+张家界救狐+郴州金币魔术传承+长沙名校联盟恐龙数学；预览后15页未展示不入。范文逐题独立情节复核一致。每题25分、满分100分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,
"(2026·高三·湖南常德·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nPad was a farmer. Her husband Rame was a retired government officer and part-time farmer. They lived in a small town in India. Neither Pad nor Rame was large. But each one's average size and build gave a false impression of a farmer's strength, which came from working the fields.\nOn a misty February morning in 2025, they made their way across their plot of land, where they were harvesting black pepper. Soon, Rame was climbing at the top of a Mexican lilac tree, which was close to the family well. He picked peppers from the vines that wound around its trunk, while Pad worked nearby. Then a sharp cracking sound pierced (划破) the quiet morning. The branch beneath Rame broke, and he lost his balance. He fell into the 40-foot well below, striking his head and back against the wall on the way down.\nPad heard the crash, then the terrifying splash (落水声). She rushed to the well and looked down into the darkness. She called her husband's name. His faint voice echoed back — he was all right. She immediately found a rope and lowered it into the well for him to climb back up. For a few seconds, she waited for a response. Then he cried out, \"I can't. I'm too weak, and my leg is hurt.\"\nPad went into rescue mode. She grabbed the thick rope attached to the well's pulley system (滑轮系统). As she tied one end of the rope to a nearby tree, she called the fire department. After tying the other end of the rope around her waist, Pad walked onto the lip of the well and climbed down. The moss-covered wall was slippery, and her feet kept sliding off. Meanwhile, the rope was cutting into her hands, leaving her palms bloody. Midway down, Pad had to land on a rock stretching out from the well. She looked down into the darkness, hoping to catch sight of Rame. But she couldn't see or hear anything.\n注意：1.续写词数应为150左右；2.请按如下格式在答题卡的相应位置作答。\nWith no time to think, Pad jumped into the dark, cold water.\nThe couple were finally rescued from the well with the firefighters' help.",
[],
"With no time to think, Pad jumped into the dark, cold water. The icy water made her shiver violently, but she pushed forward, feeling around desperately for Rame. After a few anxious seconds, her hands touched his body — he was floating weakly, his leg twisted awkwardly. She wrapped one arm around his waist and held the rope tightly with the other, trying to pull him up. The rope burned her already bloody palms, and her arms ached terribly, but she refused to let go. She kept calling his name to keep him awake, her voice hoarse but firm. Just as her strength was fading, she heard the sound of fire engines approaching, giving her a burst of energy to hold on a little longer.\nThe couple were finally rescued from the well with the firefighters' help. Rame was rushed to the nearby hospital immediately for treatment of his head, back and leg injuries, while Pad was given first aid for her bloody palms and exhausted body. When the doctor told them that Rame would recover soon with proper rest, Pad let out a long sigh of relief. \"You risked your life for me,\" Rame whispered, holding her bandaged hands. Pad simply smiled, her eyes glistening. \"We farmers don't give up on our crops, and we never give up on each other,\" she said quietly. Outside, the February mist had lifted, and the sun was beginning to shine warmly over their pepper fields.",
"参考范文核对+独立情节复核一致：跳水寻夫抱腰抓绳坚持至消防车至承段首/送医得知可康复夫妻相守收束，两段首句衔接完整。",
C+["家庭急救","坠井救援","夫妻相守","印度农民","坚持不放弃","现在分词作状语"],
"读后续写：坠井救援（2026湖南常德二模）"),
Q(2,"写作·读后续写",25,
"(2026·高三·湖南张家界·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nIt was a sunny summer afternoon. Lila and her father were camping in the Pine Ridge Forest. They had set up their tent near a small river, and her father had taught her how to tell different kinds of trees and track small animals. Lila was having the time of her life, running through the woods, collecting pine cones and listening to the birds singing.\nIn the late afternoon, the sky suddenly turned dark. The wind picked up, and the leaves on the trees started to shake loudly. \"A storm is coming,\" her father said, his voice serious. \"We need to get back to the tent right now, before the rain comes.\" They started to walk quickly along the path back to their camp.\nJust as they turned a corner, Lila heard a soft, weak sound. She stopped, her ears pricked up. \"Dad, did you hear that?\" she said. Her father stopped and listened. \"It's just the wind, Lila. We have to hurry.\" But Lila heard it again-a low, sad whimper (呜咽声), coming from the bushes beside the path.\nShe walked over to the bushes and pulled the branches apart. There, under a bush, was a little fox, no bigger than a cat. Its left front leg was caught in a metal trap (捕猎夹), and it was shaking with fear and pain. Its big, round eyes looked up at Lila, filled with terror.\n\"Oh no, Dad!\" Lila cried. \"We have to help it!\" Her father knelt down beside her, his face worried. \"Lila, the storm is almost here. If we don't get back to the tent soon, we'll be stuck in the heavy rain, and it's very dangerous in the woods. The trap is strong, and it will take time to open it.\" Lila looked at the little fox, its leg bleeding a little, and her heart ached. She couldn't leave it here alone, to die in the storm.\n注意：1．续写词数应为150左右；2．请按如下格式在答题卡的相应位置作答。\nParagraph 1: \"Dad, we can't leave it here,\" Lila said firmly, her eyes filled with tears.\nParagraph 2: Just as they managed to free the little fox, the first heavy raindrops began to fall.",
[],
"\"Dad, we can't leave it here,\" Lila said firmly, her eyes filled with tears. \"It will die if we don't help it. Please, let's try to open the trap.\" Her father looked at her determined face, then at the scared little fox, and nodded. He took a small tool from his bag, and knelt down carefully, trying not to frighten the fox. Lila sat beside it, speaking softly to calm it down, her voice gentle and steady. The fox stopped shaking a little, looking up at her with its big eyes.\nJust as they managed to free the little fox, the first heavy raindrops began to fall. The fox limped a little, then turned to look at Lila and her father, as if saying thank you, before running quickly into the woods. Lila and her father hurried back to their tent, just as the storm broke fully, with thunder and heavy rain. Sitting in the warm tent, Lila smiled. She knew she had made the right choice. That day, she not only helped a little fox, but also learned that courage is not just about facing the storm, but about caring for every small life around you.",
"参考范文核对+独立情节复核一致：说服父亲开夹安抚小狐承段首/狐归林父女赶回帐篷悟勇气即关爱小生命收束，两段首句衔接完整。",
C+["动物保护","露营","救小狐狸","暴风雨","勇气关爱","独立主格"],
"读后续写：暴风雨前救狐（2026湖南张家界二模）"),
Q(3,"写作·读后续写",25,
"(2026·高三·湖南郴州/娄底/衡阳·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nGerard worked as a mail sorter in the post office. It was an ordinary job, dull enough to make his enthusiasm fade away. However, there was always a way for him to find his passion back — play a little magic with a gold coin.\nOne day, Gerard was doing his routine work skillfully and responsibly, reading the addresses on the letters and placing them into specific boxes. After hours-long work, he got tired and settled back in his seat to have a rest. His hand reached for the coin habitually, which he put in his inner pocket. The coin immediately transported Gerard back to his innocent and sunny childhood, when he stood right in front of a legendary magician. And the old man's words were still ringing in his ears: You see this coin I have here? Don't blink! Now I'm sure you thought the coin was in this hand. Well, you would be right. I have always found the most exciting trick is about finding magic in the least likely place. Well, there you go, Gerard. You can keep that coin. Keep it safe. Maybe one day there will be a time when you can create a little magic of your own on the stage.\nHow he wished that he were such a great magician like the old man! Gerard was so caught up in the memories that he tossed the coin unthinkingly, which flew out and was nowhere to be seen. All the scenes were witnessed by a little girl and she found the gold coin swiftly, but she just held and appreciated it herself. Aware of her reluctance and unwillingness to return the coin, Gerard offered to perform magic for her. The small girl handed it to Gerard, excitedly waiting for his tricks.\nThe little lady was awed that the coin disappeared mysteriously and appeared from the least likely places even though she didn't blink at all. Secretly, a seed was planted in her heart and she stretched out her hands in the hope of keeping the coin and creating her little magic.\n注意：（1）续写词数应为150个左右；（2）请按如下格式在答题卡的相应位置作答。\nLooking at the small hands, Gerard felt hesitant.\nTwenty years later, Gerard received a letter with a ticket in it.",
[],
"Looking at the small hands, Gerard felt hesitant. Actually he was nearly torn apart by whether to hand the coin to the child or not. At that very moment, the recollection of that famous magician having him keep the gold coin flooded back. Maybe it was time to pass on the coin to someone that had the same dream of becoming a magician. Gazing at the little girl with a longing look and ill-concealed eagerness on her face, Gerard slowly put the coin in her hands, adding gently, \"Keep it safe! One day, you may perform a magic of your own.\"\nTwenty years later, Gerard received a letter with a ticket in it. Much to his surprise and amazement, he found it was an invitation card to a magic show! With burning curiosity and full excitement, he found himself seated in the front row the next day. All the audience were attracted by the young female's tricks and so absorbed was Gerard that he didn't even notice that the lady approached and pressed a coin into his hand. She was the same girl that received the gold coin from Gerard 20 years ago! That night Gerard not only fulfilled his dream of performing magic tricks on the big stage but also felt satisfied to have his dream passed down so successfully!",
"参考范文核对+独立情节复核一致：忆魔术师嘱托赠币小女孩承段首/二十年后受邀观演认出女孩梦想传承收束，金币伏笔全回收。",
C+["善行传承","金币魔术","梦想传承","邮局分拣员","二十年后","倒装句"],
"读后续写：金币魔术传承（2026湖南郴州娄底衡阳二模）"),
Q(4,"写作·读后续写",25,
"(2025-2026·高三·湖南长沙名校联盟·二模) 阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nMs. Rivera had taught math long enough to recognize the look on a student's face when numbers stopped meaning anything. It wasn't boredom exactly. It was a quiet withdrawal, as if the mind had stepped back and closed a door. She saw that look on Jonah in the second week of the semester.\nJonah sat near the back, his notebook crowded not with notes, but with dinosaurs. Long-necked giants marched across the blank areas. Sharp-toothed hunters filled the whole pages. When Ms. Rivera explained math problems, Jonah's pencil slowed, and then drifted back to drawing scales and claws. On quizzes, he left problems unfinished, as if he had started a sentence in a language he no longer trusted himself to speak.\nInstead of reminding Jonah, Ms. Rivera began to watch. She noticed how he stayed after the bell to add shadows to a tail, how he carefully labeled bones, and how his backpack was decorated with a small, worn dinosaur keychain. A student frozen by numbers, yet completely alive when his world had teeth and tails.\nOne afternoon, Ms. Rivera found Jonah in the empty classroom, erasing and redrawing the same creature. When Jonah saw Ms. Rivera, he stiffened, ready for a warning. But she only asked, \"How many species have you drawn so far?\" Jonah hesitated, and then started counting softly. \"Twelve...no, thirteen.\" She nodded. \"And if five of them are meat-eaters and the rest eat plants, how many plant-eaters do you have?\" He answered without realizing it and then looked up, surprised.\nThat evening, a smart idea hit Ms. Rivera for her next lesson. The next day, instead of a list of exercises, the board showed a simple sketch of a group of dinosaurs and a pile of food. \"If three dinosaurs share nine fish,\" she asked, \"how many does each dinosaur get?\" A few students laughed, but Jonah didn't. He leaned forward, counting with his fingers.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nThen, for the first time, Jonah raised his hand.\nAfter that class, Ms. Rivera noticed a change in Jonah.",
[],
"Then, for the first time, Jonah raised his hand. It lingered in the air for a moment, as if he might still pull it back before he spoke. \"Three,\" he said, and then, seeing Ms. Rivera wait, he added, \"Each dinosaur gets three fish.\" His voice was quiet but steady. When she asked how he knew, he walked to the board and drew three small circles under each figure, counting once, then again. A few students leaned closer; someone whispered, \"That makes sense.\" Jonah returned to his seat with strange warmth in his chest — he was less surprised that he was right than that the answer had come without fear.\nAfter that class, Ms. Rivera noticed a change in Jonah. He began raising his head when problems were discussed, and his answers grew clearer. His notebook now held numbers beside sketches. More importantly, he no longer hid from difficulty. Instead, he chose to face it with patience, trying, adjusting, and trying again. Ms. Rivera understood that true education was not about forcing knowledge into a closed mind, but about building a bridge — by meeting a student where his passion already lived and guiding him from there. And she had found that bridge in Jonah's dinosaurs, turning his love for the prehistoric into the key that unlocked the world of numbers.",
"参考范文核对+独立情节复核一致：举手答三上台画圈演示获认可承段首/不再逃避难题教师悟以兴趣搭桥收束，恐龙伏笔全回收。",
C+["学校教育","数学学习","恐龙兴趣","因材施教","克服恐惧","宾语从句"],
"读后续写：恐龙与数学（2026湖南长沙名校联盟二模）"),
]))
# ---- 6 时文07七选五+建议信 ----
EXAM="""阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。
Exam anxiety is a common problem for students of all ages. It's normal to feel a little nervous before an exam, but for some students, the anxiety can be so strong that it affects their performance and even their physical health. 16 . Here are some effective ways to manage exam anxiety.
Prepare well in advance.
One of the main causes of exam anxiety is lack of preparation. If you wait until the last minute to cram for the exam, you will feel more stressed and anxious. 17 . Make a study plan weeks before the exam, break down the material into small parts, and review it regularly. This will help you feel more confident and in control.
18 .
Many students feel anxious because they set unrealistic expectations for themselves, such as "I must get a perfect score" or "If I fail this exam, my life is over". These thoughts can make you feel more stressed and increase your anxiety. Instead, set realistic and achievable goals for yourself. Remember that one exam does not define your worth or your future.
Practice relaxation techniques.
When you feel anxious, your body goes into "fight or flight" mode, with a fast heartbeat, sweaty hands, and rapid breathing. Relaxation techniques can help calm your body and mind. 19 . You can also try deep breathing exercises, progressive muscle relaxation, or listening to calming music. These techniques can be used before and during the exam to reduce anxiety.
Take care of your physical health.
Your physical health has a huge impact on your mental health and anxiety levels. Make sure to get enough sleep, eat healthy meals, and exercise regularly before the exam. 20 . Even a 20-minute walk every day can reduce stress and improve your mood. Avoid drinking too much coffee or energy drinks, as they can increase anxiety."""
EOPTS=["A. Set realistic goals.","B. The good news is that exam anxiety can be managed.","C. You can try meditation to help you relax and focus.","D. Many students don't know how to deal with exam anxiety.","E. The best way to avoid this is to start studying early.","F. Staying up late to cram will only increase your anxiety.","G. You should compare yourself with other students to motivate yourself."]
PAPERS.append(dict(
file="2026-shiwen07-seven-english.json",pid="mock-2026-shiwen07-seven-english",
province="全国（七选五专项）",year=2026,grade="高三",duration=30,totalScore=27.5,
title="时文冲刺07七选五5题+建议信1题：考试焦虑（教师版公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91483647.html",
note="夜雨聆风时文阅读与高考模拟冲刺试卷07教师版公开预览（共12页，公开展示前6页）入库七选五考试焦虑5空（答案BEACF）+建议信缓解焦虑1题；同卷阅读理解/完形填空/语法填空未收（完形语法超配额）。逐空独立作答与原答案对照一致，范文要点复核一致。七选五每空2.5分、写作15分，满分27.5分、时长30分钟为专项推定明示。",
qs=[
Q(1,"七选五",2.5,EXAM+"\n请选出第16空的最佳选项。",EOPTS,"B",
"原答案核对+独立作答一致：空前焦虑伤表现与健康，B项good news可管理转折引出下文应对方法。",
["七选五","阅读理解","说明文","考试焦虑","转折衔接","段落衔接","心理健康"],
"七选五考试焦虑篇第16空（时文冲刺07）"),
Q(2,"七选五",2.5,EXAM+"\n请选出第17空的最佳选项。",EOPTS,"E",
"原答案核对+独立作答一致：空前临阵抱佛脚更焦虑，E项start studying early承接提前准备小标题，空后制计划展开。",
["七选五","阅读理解","说明文","考试焦虑","提前备考","因果关系","段落衔接"],
"七选五考试焦虑篇第17空（时文冲刺07）"),
Q(3,"七选五",2.5,EXAM+"\n请选出第18空的最佳选项。",EOPTS,"A",
"原答案核对+独立作答一致：空为小标题，空后不切实际期望与设现实可达目标，A项Set realistic goals概括段意且与其它小标题祈使句式平行。",
["七选五","阅读理解","说明文","考试焦虑","段落标题","主旨概括","合理定标"],
"七选五考试焦虑篇第18空（时文冲刺07）"),
Q(4,"七选五",2.5,EXAM+"\n请选出第19空的最佳选项。",EOPTS,"C",
"原答案核对+独立作答一致：本段放松技巧，C项meditation与空后深呼吸渐进放松听音乐并列举例。",
["七选五","阅读理解","说明文","考试焦虑","放松技巧","并列关系","段落衔接"],
"七选五考试焦虑篇第19空（时文冲刺07）"),
Q(5,"七选五",2.5,EXAM+"\n请选出第20空的最佳选项。",EOPTS,"F",
"原答案核对+独立作答一致：空前睡好吃好常运动，F项熬夜突击只增焦虑反面呼应睡眠，空后散步减压继续健康管理。",
["七选五","阅读理解","说明文","考试焦虑","健康管理","逻辑关系","段落衔接"],
"七选五考试焦虑篇第20空（时文冲刺07）"),
Q(6,"写作·应用文",15,
"假定你是李华，你的英国笔友Jack最近因为即将到来的期末考试感到非常焦虑。请你给他写一封邮件，给他一些缓解考试焦虑的建议，内容包括：1. 表示理解和安慰；2. 给出2-3条具体的建议；3. 鼓励他积极面对考试。注意：1. 词数80左右；2. 可以适当增加细节，以使行文连贯。\nDear Jack,\nYours,\nLi Hua",
[],
"Dear Jack,\nI'm sorry to hear that you're feeling so anxious about your upcoming final exams. It's completely normal to feel nervous before exams, so don't worry too much about it.\nHere are some suggestions for you. First, make a detailed study plan and start preparing early, which will help you feel more confident. Second, set realistic goals instead of pushing yourself too hard. Also, remember to get enough sleep and do some exercise to relax.\nI believe you can do well in the exams. Just stay calm and do your best.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：理解安慰属正常/制计划早准备设现实目标睡足运动三建议/相信能考好冷静尽力鼓励三要点全覆盖。",
W+["建议信","考试焦虑","缓解焦虑","理解安慰","具体建议","鼓励面对"],
"建议信：缓解考试焦虑（时文冲刺07）"),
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
        idx['batch']=("v9.72 Lane A（2026-12-12，分支v972-mock-eng，基线bdc6e47）英语扩库新增6套/32题："
          "山东一模应用文12（投稿x4/求助/询建议/跟帖/邀请/发言/应聘/图表投稿/推荐/建议）"
          "+全国一模应用文6（感谢/介绍/申请/汇报/分享/投稿）+湖南二模读后续写8（火锅/爷爷/花园/洗狗/坠井/救狐/金币/恐龙）"
          "+时文07七选五5+建议信1；预览未展示页与同卷完形语法阅读跳过、淄博图表数据转录、tum更正turn，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.72 Lane A英语：投稿+5、求助/询建议+3、跟帖+1、邀请信+1、发言稿+1、应聘信+1、图表作文+1（数据转录）、推荐信+1、建议信+2、感谢信+1、介绍信+1、申请信+1、汇报信+1、分享信+1、读后续写+8、七选五+5；跳过明示：各专题预览未展示页不入、时文07同卷阅读完形语法未收（完形语法超配额）、听力无录音稿不收。")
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
    print('total',sum(len(d['questions']) for _,d in built),'tag avg',round(sum(tags)/len(tags),2),'min',min(tags))
    print(collections.Counter(q['type'] for _,d in built for q in d['questions']))
    print(collections.Counter(t for _,d in built for q in d['questions'] for t in q['tags']).most_common(15))
if __name__=='__main__': main()
