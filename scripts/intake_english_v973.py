#!/usr/bin/env python3
"""StudyBot v9.73 Lane A 英语扩库。基线 af90c99（478套/8098题，英语4073/5000，
写作327/800最缺，七选五315/400）。公开免费来源新收6套共32题：
1 全国一模应用文A 6（专题08全国通用91432041公开预览前10/35页：大湾区建议
  美食短视频/开封建议劳动活动（例文1含library与题干不符弃用、取例文2）/
  佛山投稿科技展/泉州投稿Everyday Hero/芜湖报道听力改革/高州征文粽子）。
2 全国一模应用文B 5（同预览：沧州介绍美术馆/郑州介绍悦读中国/湖北分享标志
  设计/重庆广播稿创意写作/南京开幕辞文物活起来）。
3 求助信5（专题练13求助信91417454公开预览前10/19页：徐州Anderson节日
  分享会/江门Brown社团抉择/海口Lucy复习困难/九师Davis名师答疑专栏/
  湖南Charles艺术节设想）。
4 2025二模读后续写6（专题08读后续写91433569公开预览前10/28页：晋城
  Thompson幼苗/乌兰察布气候演讲/河南Jim/云南Jake棒球场/陕西渭南独自购物
  （题干tuned更正turned明示）/青海西宁红帽子；攀枝花Elsa与存量
  mock-2025-continuation-english-3重复跳过明示）。
5 时文05七选五5+邀请信1（91483636公开预览前6/11页：终身学习BEACD+
  邀请Peter传统节日展；同卷阅读/完形/语法未收，完形语法超配额）。
6 静安概要写作4（天天资源网581042公开全文，带原文：2020智能家居/
  2019出勤主义（题干swifly更正swiftly明示）/2018非洲象/2017可穿戴
  （范文shin更正skin明示）；2016劳动力短缺篇截断无答案跳过明示）。
双验：逐题独立作答/要点复核与原答案对照一致才入。图依赖：本批无图依赖。
tags多标签，checkpointTags空。用法: python3 scripts/intake_english_v973.py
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
S=["概要写作","书面表达","summary writing"]
# ---- 1 全国一模应用文A ----
PAPERS.append(dict(
file="2026-national-writing-a2-english.json",pid="mock-2026-national-writing-a2-english",
province="全国（写作专项）",year=2026,grade="高三",duration=60,totalScore=90,
title="全国一模应用文A2 6题：建议x2+投稿x2+报道+征文（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432041.html",
note="夜雨聆风专题08全国通用教师版公开预览（共35页，公开展示前10页）入库6题：大湾区建议美食短视频主题+开封建议劳动活动（例文1含library arrangement与题干两活动不符弃用明示、取例文2）+佛山投稿科技展感言+泉州投稿My Everyday Hero+芜湖报道听力改革讲座+高州征文粽子。范文逐题独立要点复核一致。每题15分、满分90分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·广东大湾区·一模）假定你是李华，你的英国朋友Chris计划拍摄Taste of China短视频系列推介中国美食，他想从“Famous Dishes”和“Street Snacks”两个拍摄主题中选择其一，现征求你的意见。请给Chris写一封邮件表达你的看法，内容包括：（1）你的选择；（2）说明理由。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题纸的相应位置作答。\nDear Chris,\nI'm thrilled about your Taste of China series!\nYours,\nLi Hua",
[],
"Dear Chris,\nI'm thrilled about your Taste of China series! After comparing the two themes, I think Street Snacks would be a more compelling choice.\nStreet snacks, which are deeply rooted in people's daily lives, are not only affordable but also carry strong local characteristics, making it easier for viewers to relate. Moreover, filming at street stalls allows you to capture lively scenes of vendors skillfully preparing food and people chatting happily while enjoying their snacks. This way, you can showcase the delicious food as well as the vibrant atmosphere of Chinese communities.\nI believe such a series will be a great success, which is definitely a good opportunity to help spread Chinese culinary culture. Looking forward to your amazing videos!\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：选Street Snacks/扎根日常价廉具地方特色与街摊烟火气两理由两要点全覆盖；含which非限制性定语从句与not only but also句式。",
W+["建议信","观点表达","中国美食","短视频","街头小吃","文化传播"],
"建议信：美食短视频主题选择（2026广东大湾区一模）"),
Q(2,"写作·应用文",15,
"（2026·河南开封·一模）假定你是李华，你校下周末有两个劳动实践活动同时开展：一个是校内传统美食制作活动，另一个是校外社区公益植树。你的交换生朋友Mike来信询问该选哪个，请你回复邮件，内容包括：1.你的建议；2.说明理由。注意：1.写作词数应为100个左右；2.可适当增加细节，以使行文连贯。\nDear Mike,\nYours,\nLi Hua",
[],
"Dear Mike,\nDelighted to receive your letter asking for advice on choosing between the two labor practice activities! Personally, I wholeheartedly recommend you to participate in the traditional Chinese food-making activity on campus.\nFirstly, this activity serves as a vivid window into Chinese culinary culture. You'll get hands-on experience in crafting classic delicacies such as tangyuan (glutinous rice balls) or zongzi (rice dumplings), each carrying profound cultural significance and festival traditions. Secondly, cooperating with fellow students in the kitchen will not only strengthen your bonds but also allow you to exchange cultural insights in a relaxed atmosphere. Additionally, the on-campus setting spares you the trouble of long-distance travel, ensuring a convenient and safe experience.\nIf you're interested, I'd be more than happy to share some tips for making these snacks in advance. I'm sure you'll have an unforgettable time exploring the charm of Chinese food!\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：荐校内传统美食制作/亲手做汤圆粽子窥饮食文化、与同学合作交流、校内便利安全三理由两要点全覆盖。原例文1含library arrangement与题干两活动不符、弃用明示，入库为例文2。",
W+["建议信","劳动实践","传统美食制作","活动选择","理由阐释","交换生"],
"建议信：劳动实践活动选择（2026河南开封一模）"),
Q(3,"写作·应用文",15,
"（2026·广东佛山·一模）上周你校组织学生参观了青少年科技展览会。请写一篇参观感言，给你校英文报专栏“Youth View”投稿，内容包括：1.你最喜欢的展品及原因；2.你的感悟。注意：1.写作词数应为80左右；2.请按如下格式在答题卡的相应位置作答。\nA Visit to the Youth Science and Technology Fair",
[],
"A Visit to the Youth Science and Technology Fair\nLast week, our school organized a visit to the Youth Science and Technology Exhibition, and it was a truly inspiring experience.\nMy favorite exhibit was a solar-powered car designed by a team of young engineers. The car runs entirely on renewable energy, and its design was both practical and eco-friendly. I was amazed by how technology can help us address environmental issues.\nThis exhibition has taught me that innovation has the power to solve real-world problems. It inspired me to think about how we can use science and technology for a better future. I now feel more motivated to pursue my interests in this field and contribute to society.",
"参考范文核对+独立要点复核一致：太阳能车全用可再生能源实用环保最喜欢展品及原因/创新解决现实问题立志投身科技感悟两要点全覆盖；含how宾语从句。",
W+["投稿","参观感言","科技展览会","太阳能汽车","创新感悟","环保科技"],
"投稿：青少年科技展览会感言（2026广东佛山一模）"),
Q(4,"写作·应用文",15,
"（2026·福建泉州·一模）假定你是李华，你校英文报开设了“My Everyday Hero”专栏，请你写一篇短文投稿，分享校园中感动或影响过你的人。内容包括：1．人物简介；2．具体事例；3．对你的影响。注意：1．写作词数80左右；2．请按如下格式在答题卡的相应位置作答。\nMy Everyday Hero",
[],
"My Everyday Hero\nOf all the people I encounter in my school, our security guard Uncle Wang stands out with his unwavering smile that has brightened countless mornings for students like me.\nOne afternoon, I ran into him near the dormitory, while I was struggling with a heavy suitcase at the school gate. Although he was off duty, he approached me with his familiar smile without hesitation and carried it all the way to my dormitory. He performed it with such genuine joy and thoughtfulness, which lifted my entire day.\nTrue greatness lives in warm-hearted dedication to others — even in the most ordinary jobs.",
"参考范文核对+独立要点复核一致：保安王叔叔微笑照亮清晨人物简介/下班仍帮扛行李到宿舍具体事例/平凡岗位热心奉献即伟大影响三要点全覆盖；范文Uncle Wang后多余逗号已删明示。",
W+["投稿","人物描写","校园英雄","保安","具体事例","感动影响"],
"投稿：My Everyday Hero（2026福建泉州一模）"),
Q(5,"写作·应用文",15,
"（2026·安徽芜湖·一模）上周末你参加了学校为高三学生组织的“新高考英语听力改革”主题讲座。请为校英文报写一篇报道，内容包括：1.讲座的内容（听力形式改变、心态调整等）；2.收获与感想。提示词：英语听力机考：computer-based English listening test。注意：1.写作词数应为80词左右；2.请按如下格式在答题卡的相应位置作答。\nNew Gaokao Listening Reform",
[],
"New Gaokao Listening Reform\nLast weekend, our school held a lecture on the new Gaokao listening reform for Senior 3 students, who attended it with great enthusiasm.\nThe lecturer explained the switch to the computer-based English listening test, introducing its differences in operation and audio from the traditional one. He also shared practical mindset adjustment strategies, like taking deep breaths to stay calm.\nThis lecture was really helpful. Not only did we clearly understand the reform, but we also gained valuable listening skills. We all felt grateful for the school's timely guidance, which gave us more confidence for the coming exam.",
"参考范文核对+独立要点复核一致：机考操作音频差异与深呼吸调心态讲座内容/懂改革获听力技巧增信心收获感想两要点全覆盖；含not only倒装句式。报道子类薄弱补量。",
W+["报道","新闻报道","听力改革","主题讲座","收获感想","校英文报"],
"报道：新高考英语听力改革讲座（2026安徽芜湖一模）"),
Q(6,"写作·应用文",15,
"（2026·广东高州·一模）你校英语报社正在组织“My Favourite Traditional Chinese Food”为主题的英语征文活动。请选择一种食物，完成征文。内容包括：1.相关背景和特色；2.你喜欢的原因。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nMy Favourite Traditional Chinese Food",
[],
"My Favourite Traditional Chinese Food\nIn China, there are rich traditional foods, among which my favourite is zongzi.\nA very popular dish during the Dragon Boat Festival is zongzi. This tasty dish consists of rice dumplings with meat, peanut, egg or other fillings wrapped in bamboo leaves. The legend behind zongzi dates back over 2,000 years ago, during the Warring States Period in China.\nEating zongzi is not only a way for me to enjoy the food but also an opportunity for me to connect with my relatives and friends. Sharing zongzi with others is a sign of goodwill, and exchanging different kinds of zongzi encourages me to communicate more actively. Zongzi is more than a delightful treat; it serves as a bridge connecting people to their heritage, culture, and each other.",
"参考范文核对+独立要点复核一致：端午粽子竹叶裹馅源于战国传说背景特色/联结亲友传递善意沟通文化喜欢原因两要点全覆盖；含among which非限制性定语从句。",
W+["征文","投稿","传统美食","粽子","端午节","文化传承"],
"征文：我最喜欢的中国传统食物粽子（2026广东高州一模）"),
]))
# ---- 2 全国一模应用文B ----
PAPERS.append(dict(
file="2026-national-writing-b2-english.json",pid="mock-2026-national-writing-b2-english",
province="全国（写作专项）",year=2026,grade="高三",duration=50,totalScore=75,
title="全国一模应用文B2 5题：介绍x2+分享+广播稿+开幕辞（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432041.html",
note="夜雨聆风专题08全国通用教师版公开预览（共35页，公开展示前10页）入库5题：沧州介绍新建美术馆+郑州介绍悦读中国读书活动+湖北分享社团标志设计+重庆广播稿创意写作大赛+南京开幕辞让文物活起来（取Another version）；预览后25页未展示不入。范文逐题独立要点复核一致。每题15分、满分75分、时长50分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·河北沧州·一模）假设你是李华，你校的外国交换生Tom周末想去本市新建的美术馆参观，请给他写一封邮件介绍该馆。内容包括：(1)美术馆的名称、地点、面积；(2)展出内容；(3)展出时间。注意：(1)写作词数80左右；(2)可适当增加细节，以使行文连贯。\nDear Tom,\nYours,\nLi Hua",
[],
"Dear Tom,\nI'm delighted to hear you plan to visit our city's new art museum this weekend. Let me introduce it to you briefly.\nThe museum is named City Central Art Museum, situated in the downtown area, with a total area of about 10,000 square meters. It's easy to get there by bus or subway.\nInside, there are a variety of artworks on display, such as traditional Chinese paintings, modern sculptures and international photography works. It's a great chance to appreciate different cultures.\nIt opens from 9:30 a.m. to 6:00 p.m. on weekends, and admission is free. Hope you have a wonderful time there!\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：市中心美术馆名地点万平面积/国画雕塑摄影展出内容/周末9:30至18:00免费展出时间三要点全覆盖；含situated过去分词状语。介绍信子类薄弱补量。",
W+["介绍信","美术馆介绍","名称地点面积","展出内容","开放时间","交换生"],
"介绍信：新建美术馆（2026河北沧州一模）"),
Q(2,"写作·应用文",15,
"（2026·河南郑州·一模）假定你是李华，你的新西兰笔友Sophia想了解你校最近举行的“悦读中国”（Reading China）英语读书活动，请用英语给她回复邮件，介绍相关情况。内容包括：（1）活动的内容；（2）收获与感想。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Sophia,\nBest wishes,\nLi Hua",
[],
"Dear Sophia,\nI'm glad to tell you about our school's \"Reading China\" English reading activity held recently. It lasted for a whole week and attracted many students to participate.\nThe activity included reading English versions of Chinese classics and modern works, followed by group discussions. What impressed me most was how these books vividly present China's culture and values. It was through this event that I gained a deeper understanding of my own culture while improving my English.\nI truly believe such events bridge cultural gaps. If you're interested, I can send you some recommended titles!\nBest wishes,\nLi Hua",
"参考范文核对+独立要点复核一致：一周读中国经典现代作品英译本并小组讨论活动内容/深解本国文化提升英语弥合文化差距收获感想两要点全覆盖；含强调句。与存量无锡Reading China通知题不同题、查重无重复。",
W+["介绍信","活动介绍","悦读中国","英语读书活动","收获感想","文化交流"],
"介绍信：悦读中国读书活动（2026河南郑州一模）"),
Q(3,"写作·应用文",15,
"（2026·湖北八校·一模）假定你是李华，上周你参与了所在社团的标志设计比赛。请你给美国友人Chris写信分享这次经历，内容包括：1.你设计的作品；2.你的感想。注意：1.写作词数应为80个左右；2.请按如下格式在答题纸的相应位置作答。\nDear Chris,\nYours,\nLi Hua",
[],
"Dear Chris,\nI am writing to share with you a competition I took part in last week. The school reading club I am in organized a logo design contest, and I submitted my own work.\nHere's my logo. I used a stylized image of a book with a rising sun behind it to demonstrate the club's spirit. The book stands for knowledge, and the sun represents the bright future. The book is open, revealing a world map, which shows our global perspective and passion for learning about different cultures. I chose a simple yet vibrant color to make it eye-catching and memorable.\nThe whole experience was exciting! Not only did I contribute to our club but I showcased my creativity. I feel proud to have taken part and hope that my design will be awarded a prize. I will keep you updated with the result, and I'm so glad I could share this with you.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：书与旭日世界地图标志寓意设计作品/兴奋自豪展示创意盼获奖感想两要点全覆盖；含not only倒装与which非限制性定语从句。",
W+["分享信","标志设计","社团比赛","作品介绍","感想分享","创意展示"],
"分享信：社团标志设计比赛（2026湖北八校一模）"),
Q(4,"写作·应用文",15,
"（2026·重庆巴蜀中学·一模）假定你是校广播站英语节目“Campus Highlights”的负责人李华，你校正在举办创意写作大赛（Creative Writing Contest）。请你写一则广播稿介绍该活动，内容包括：1.投稿须知；2.参赛方式。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nGood afternoon, listeners. This is Li Hua on Campus Highlights.",
[],
"Good afternoon, dear listeners. This is Li Hua from Campus Highlights. Our school is currently hosting an exciting Creative Writing Contest.\nFor the submission, your work must be original and relevant to school life. Try to express your unique perspectives and experiences. Keep the word count within 300 words, which encourages you to distill your thoughts concisely.\nTo take part, send your composition to the email address creativewriting@school.com before next Friday. We sincerely hope every one of you can seize this opportunity to showcase your creative writing skills. Looking forward to your wonderful works!",
"参考范文核对+独立要点复核一致：原创贴校园生活300词内投稿须知/下周五前发邮箱参赛方式两要点全覆盖；范文To take part后逗号已补明示。广播稿子类薄弱补量。",
W+["广播稿","活动介绍","创意写作大赛","投稿须知","参赛方式","校园广播"],
"广播稿：创意写作大赛（2026重庆巴蜀中学一模）"),
Q(5,"写作·应用文",15,
"（2026·南京二十九中·一模）你是某国际学校学生会主席。你校准备组织一次“让文物活起来”（Bring Cultural Relics to Life）的活动，请你用英语写一篇开幕辞，欢迎参加活动的师生。内容包括：1.表示欢迎；2.活动目的；3.活动内容。注意：1.写作词数应为80左右；2.参考词汇：手工艺品artifact。",
[],
"Dear teachers and fellow students,\nWelcome to our \"Bringing Cultural Relics to Life\" event. As president of the Student Union, I'm honored to have the opportunity to open this wonderful occasion.\nThe purpose of this event is to encourage everyone to explore the history and culture behind the artifacts and appreciate their beauty. There will be an exhibition featuring various cultural artifacts brought by students which have been passed down through their families. Also, we will be holding a workshop where students are encouraged to create their own cultural artifacts that look like cultural relics in ancient times.\nThank you for your attendance, and I wish you all a meaningful and enjoyable experience.",
"参考范文核对+独立要点复核一致：欢迎师生/探文物背后历史文化赏其美目的/家传文物展与自制文物工作坊内容三要点全覆盖；取Another version入库明示。开幕辞发言子类补量。",
W+["开幕辞","发言稿","让文物活起来","活动目的","活动内容","学生会主席"],
"开幕辞：让文物活起来（2026南京二十九中一模）"),
]))
# ---- 3 求助信 ----
PAPERS.append(dict(
file="2026-writing-help-english.json",pid="mock-2026-writing-help-english",
province="全国（求助信专项）",year=2026,grade="高三",duration=50,totalScore=75,
title="求助信5题：节日分享会+社团抉择+复习困难+答疑专栏+艺术节（专题练13公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91417454.html",
note="夜雨聆风一模前专题练13求助信教师版公开预览（共19页，公开展示前10页）入库5题：徐州Anderson传统节日分享会+江门Brown社团抉择+海口Lucy高考复习困难+九师联盟Davis名师答疑专栏+湖南Charles艺术节设想；预览后9页未展示不入。范文逐题独立要点复核一致。每题15分、满分75分、时长50分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（江苏省徐州市部分学校2025-2026学年高三上学期10月月考）假定你是班长李华，你班计划举办“传统节日文化分享会”，以帮助同学们了解传统习俗，拓宽文化视野。你班目前在筛选分享内容和设计活动形式上存在困难，请你给学校负责传统文化活动的外教Anderson写一封求助信。内容包括：1.说明举办分享会的目的；2.提及遇到的具体困难；3.恳请Anderson提供指导。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Anderson,\nYours sincerely,\nLi Hua",
[],
"Dear Anderson,\nHope you're doing well. To help students in our class broaden their horizons by learning about traditional customs, our class is planning to hold a \"Traditional Festival Culture Sharing Session\". I sincerely want you to offer me some advice.\nTraditional festivals carry the essence of Chinese culture, and are the treasure of our national spirit. It is hard for us to determine what content to share and how to design the activity forms. Would you give me some advice? It would be better if you could give a description of some suitable festival themes and proper activity forms with respective features.\nI would be grateful if you are capable of helping me. Looking forward to your early reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：拓宽文化视野目的/难定分享内容与活动形式具体困难/请荐节日主题与活动形式恳请指导三要点全覆盖；含It is hard for sb to do句式。求助信子类薄弱补量。",
W+["求助信","传统节日","文化分享会","具体困难","恳请指导","外教"],
"求助信：传统节日文化分享会（徐州2025-2026高三10月月考）"),
Q(2,"写作·应用文",15,
"（广东省江门市2025-2026学年高三上学期11月调研）假定你是李华，你校近期将举办社团招新活动。你在Literature Club和Volunteer Club之间难以抉择，陷入困惑。请你给外教Mr. Brown写一封邮件，向他咨询建议。内容包括：1.你难以抉择的原因；2.向外教寻求帮助。注意：1.写作词数应为80左右；2.请按如下格式在答题卡相应位置作答。\nDear Mr. Brown,\nYours,\nLi Hua",
[],
"Dear Mr. Brown,\nI hope my email finds you well. I'm confused about choosing between the Literature Club and Volunteer Club in the upcoming recruitment, as both appeal to me greatly.\nI have a deep passion for reading and writing, so the Literature Club's book discussions and essay contests attract me deeply. Meanwhile, I also want to contribute to society, which makes the Volunteer Club's community service activities equally attractive.\nCould you give me some practical advice based on my interests? I would really appreciate your guidance.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：爱读写文学社讨论征文与愿贡献社会志愿服务两难原因/请按兴趣给实用建议寻求帮助两要点全覆盖；含which非限制性定语从句。",
W+["求助信","咨询建议","社团招新","文学社","志愿者社","难以抉择"],
"求助信：社团抉择咨询（江门2025-2026高三11月调研）"),
Q(3,"写作·应用文",15,
"（海南海口市四中2025-2026学年高三上学期第一次月考）假定你是李华，正在为高考紧张复习，但最近遇到了一些问题，于是你向你校的外教Lucy写一封信寻求帮助。内容包括：1.写信目的；2.求助内容；3.希望得到Lucy的帮助。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。参考词汇：高考 the national college entrance examination。\nDear Lucy,\nYours,\nLi Hua",
[],
"Dear Lucy,\nHow are you doing these days? I'm Li Hua, a senior student preparing for the national college entrance examination. I'm writing to ask for your help as I'm facing some difficulties in my studies.\nFirst of all, I've been struggling with English, especially reading comprehension and vocabulary accumulation. What's more, I often feel nervous during exams, which greatly affects my performance. Besides, I find it hard to manage my time effectively, leading to low review efficiency.\nI wonder if you could give me some practical advice on improving my English skills, reducing exam stress and managing time better. I would be very grateful if you could spare some time to help me. Looking forward to your reply.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：备考遇困难写信目的/阅读词汇吃力考试紧张时间管理差求助内容/请给提英语减压管时间建议希望帮助三要点全覆盖；含I wonder if you could句式。",
W+["求助信","高考复习","阅读词汇","考试紧张","时间管理","外教"],
"求助信：高考复习困难（海口四中2025-2026高三第一次月考）"),
Q(4,"写作·应用文",15,
"（湖北省等九师联盟2025-2026学年高三上学期10月月考）假定你是校英文报编辑李华。请给外教Davis写一封邮件，就报纸设立“名师答疑(Ask a Teacher)”专栏咨询他的意见。内容包括：1.设立该专栏的目的；2.寻求他的建议或帮助。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Davis,\nYours sincerely,\nLi Hua",
[],
"Dear Davis,\nI hope this email finds you well. As the editor of our school's English newspaper, I'm writing to consult you about a new column called \"Ask a Teacher.\"\nThe purpose of this column is to provide students with a platform to seek academic advice from experienced teachers like you. We believe it will encourage interaction and enhance language skills.\nCould you kindly share specific suggestions on how to make this column engaging and effective? We would also appreciate any possible help you could offer in contributing answers. I'm sure your expertise would be invaluable, meaning a lot to us. Looking forward to your reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：为学生搭向名师求学术建议平台促互动提语言能力目的/请分享让专栏吸引有效建议并参与答疑寻求帮助两要点全覆盖。",
W+["求助信","咨询意见","名师答疑专栏","校英文报","设立目的","寻求帮助"],
"求助信：名师答疑专栏咨询（九师联盟2025-2026高三10月月考）"),
Q(5,"写作·应用文",15,
"（2026届湖南省高三上学期阶段性检测二）假定你是李华，负责你校即将举办的艺术节。你的英国好友Charles参加过很多艺术展。请你给他写封邮件。内容包括：1.介绍设想；2.征求建议。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Charles,\nYours,\nLi Hua",
[],
"Dear Charles,\nHow's everything going? I'm writing to seek your advice regarding our upcoming school art festival, which I will be in charge of this year.\nOur plan includes integrating technology with traditional art forms, like setting up interactive digital art installations, hosting VR art experience workshops, and organizing a digital music performance. Our goal is to create a dynamic and immersive environment, where technology enhances artistic expression instead of overshadowing it.\nGiven your expertise, I would greatly appreciate your suggestions on how to better mix technology with art in ways that engage the audience. Also, if you have any examples of successful tech-driven art events or general organizational tips, please do share them. Any advice you could offer would be of great benefit.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：科技融传统艺术数字装置VR工作坊数字音乐沉浸氛围设想/请教融合吸引观众方法与成功案例组织技巧征求建议两要点全覆盖；含which与where定语从句。",
W+["求助信","征求建议","艺术节","科技与艺术","介绍设想","英国好友"],
"求助信：艺术节设想征求建议（2026届湖南高三阶段性检测二）"),
]))
# ---- 4 2025二模读后续写 ----
PAPERS.append(dict(
file="2025-continuation-ermo-english.json",pid="mock-2025-continuation-ermo-english",
province="全国（读后续写专项）",year=2025,grade="高三",duration=60,totalScore=150,
title="2025二模读后续写6题：幼苗+演讲+Jim+棒球场+独自购物+红帽子（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91433569.html",
note="夜雨聆风专题08读后续写教师版（2025二模分类汇编）公开预览（共28页，公开展示前10页）入库6题：晋城Thompson幼苗+乌兰察布气候演讲+河南Jim+云南曲靖Jake棒球场+陕西渭南独自购物（题干tuned更正turned明示）+青海西宁红帽子；攀枝花Elsa流浪狗与存量mock-2025-continuation-english-3重复跳过明示，预览后18页未展示不入。范文逐题独立情节复核一致。每题25分、满分150分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,
"（2025·山西晋城·二模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nMrs. Thompson had been a middle school math teacher for over 30 years. Her classroom was always warm, even in winter. Most important of all, she was well-known for her insightful advice and genuine willingness to help her students. Many of us often turned to her for guidance.\nI once was extremely troubled and felt uncertain about myself after I kept failing the math exams. One day, I decided to knock on her door.\n\"Mrs. Thompson, I have been trying my best,\" I said, with my eyes fixing on the floor. \"But I just feel that I am stuck.\"\nI explained what I had done for my last math test, and told her my anxiety about the upcoming college examination.\n\"My friends seem to advance effortlessly through their studies,\" I added. \"But I'm struggling to survive. The fear that I'm falling behind only deepens my sense of hopelessness.\"\nMrs. Thompson listened with patience. After I finished, she handed me a seedling (苗) in a pot. \"Let's plant this in the garden,\" she said gently. \"Water it every day and make sure it gets enough sunlight. Please don't focus on its progress. Just trust that it's growing.\"\nWe took it to the garden in the school and planted it in a clearing so that it could get enough sunlight. Every day after school, I faithfully watered the little plant but resisted the urge to look for some signs that my efforts were making a difference.\nA few weeks later, a tiny yellow flower caught my attention when I bent to water it. It was so pretty in the fading sunlight that I flew to Mrs. Thompson's office and told her the good news.\n\"Mrs. Thompson! It's flowering!\" I shouted.\n\"Let's go and check on the plant,\" Mrs. Thompson said.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nAs we approached the clearing, I was still filled with excitement.\nInspired by her words, my hopelessness was replaced by a sense of confidence and optimism.",
[],
"As we approached the clearing, I was still filled with excitement. When I observed more closely, I was amazed to see that the seedling had changed so much. Looking at me straight in the eye, Mrs. Thompson said gently but firmly, \"Sam, with patience and persistence, every plant would surely grow, flower and eventually bear fruit. All you need is a little bit faith in it, just like in your studies. If you can stop comparing yourself with others and stay more focused, your effort will surely bear fruit, too.\"\nInspired by her words, my hopelessness was replaced by a sense of confidence and optimism. I realized that my failure was just temporary if I was willing to learn lessons from my mistakes and find better ways to study. I also saw that comparing myself to others would only make things worse. From then on, I decided to study at my own pace, knowing that, like the seedling, I would grow and succeed in my own time. Actually, I did make it!",
"参考范文核对+独立情节复核一致：近看幼苗大变老师喻耐心坚持终结果承段首/悟失败暂时的按己节奏终成功收束，幼苗伏笔全回收。",
C+["师生情谊","数学挫折","幼苗开花","耐心坚持","成长感悟","宾语从句"],
"读后续写：Thompson老师与幼苗（2025山西晋城二模）"),
Q(2,"写作·读后续写",25,
"（2025·内蒙古乌兰察布·二模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nThe spotlight burned hotter than I'd imagined. My palms left damp prints on the crumpled (弄皱的) speech draft. Somewhere beyond the blinding lights, 200 students waited in the silent auditorium. Two minutes until my turn.\nThree weeks earlier, Ms. Thompson had cornered me after class. \"Your essay on climate change is brilliant,\" she said, adjusting her owl-shaped glasses. \"But you'll need to speak up at the competition. Literally.\" My face burned. Last year's disaster flashed back — my voice cracking on the first slide, the projector remote slipping from trembling fingers. That day, I still remembered, as I stepped off the stage, my heart sank. The applause felt distant, and my mind replayed every stumble and pause. Though disappointed, I reminded myself that this experience would only make me stronger for the next challenge.\nNow, backstage, I traced the wrinkles on my notes. A hand touched my shoulder. \"Breathe through your toes,\" whispered Carlos, the drama club president who'd coached me. His ridiculous advice made me laugh, the tension snapping (绷断) like a rubber band.\nThe MC (主持人) announced my name. My shoes clicked across the stage. I was so nervous. Then I saw them. Third row center — Mom in her faded clothes, Dad's camera obscuring (遮蔽) his face. They'd taken double shifts to buy me this new jacket. My throat tightened.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nI began.\nA single clap broke the silence.",
[],
"I began. The first words emerged thin. But as I described polar bears swimming through melted ice, something shifted. My hands stopped shaking. The audience leaned forward, a sea of nodding heads. Then I talked about greenhouse effect, extreme weather and natural disasters worldwide. I also imitated Dad's terrible coal plant impression. The timer turned red. \"... and that's why we must be the generation that...\" My voice caught. The dreaded blankness.\nA single clap broke the silence. Then another. Soon, the room thundered with applause I hadn't earned. My eyes found Ms. Thompson, nodding like a metronome. I bowed, my ponytail swinging. The trophy didn't matter. What mattered was the girl who stepped off the stage, regaining courage and confidence and already drafting her next speech in her head. It was through this unforgettable campaign that I found something new in myself — a persistent girl who tried her utmost to overcome her tension and failure, thus making a difference in her life!",
"参考范文核对+独立情节复核一致：开讲渐稳讲北极熊温室效应至忘词承段首/掌声雷动重获勇气信心收束，气候演讲与父母新衣伏笔回收。",
C+["演讲比赛","气候变化","克服紧张","勇气信心","家庭亲情","强调句"],
"读后续写：气候变化演讲（2025内蒙古乌兰察布二模）"),
Q(3,"写作·读后续写",25,
"（2025·河南·二模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nAs a middle school teacher, I've been blessed to guide numerous young minds throughout my career. I have also had the privilege of shaping young minds and hearts, each with their own unique stories and challenges.\nOne particular year, I encountered a student named Jim, whose family circumstances were awful. Every day, he would arrive with a simple sandwich wrapped in a piece of worn-out paper for lunch — a humble meal that obviously contrasted with the delicate lunches brought by other students. His backpack, old and worn at the edges, carried not just books but the weight of his family's struggles.\nOne of my colleagues, Sarah, a new teacher who had just graduated, shared the same concern for Jim. She made a proposal that we should help Jim somehow. Determined to make a difference, I, teaming up with Sarah, made a plan to incorporate (使融入) Jim more meaningfully into our classroom community. We began by \"hiring\" Jim for small tasks around the class or our school, such as helping to organize the library or assisting with classroom setups. In return, we paid him a modest \"salary\" from our own funds, careful to make it clear that this was not charity but recognition of his hard work and valuable contributions. We also took the time to instruct Jim, offering after-school teaching lessons to help him with his studies and providing encouragement and guidance for his future ambitions. Sarah and I made a conscious effort to create a supportive environment where Jim felt safe to express himself. We listened to his stories, acknowledged his struggles, and celebrated his successes, no matter how small.\nHowever, life took an unexpected turn. Two weeks later, I had to leave the school due to unforeseen circumstances. My heart was heavy with concern for Jim, especially about how Sarah, a young and possibly less experienced teacher would handle this situation. I worried about whether she would be able to continue the delicate balance of support and encouragement that we had carefully built. Moreover, Jim had become used to our regular guidance and the stability we provided.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nThinking about all these, I couldn't wait to give Sarah a call.\nWhen I revisited the school, I was amazed to see the transformation in Jim.",
[],
"Thinking about all these, I couldn't wait to give Sarah a call. With a heavy heart, I dialed Sarah's number. My mind raced with questions and concerns, but as soon as she picked up, her calm voice reassured me. \"Don't worry,\" she said softly. \"I've been thinking about Jim a lot too.\" And she promised to do her best to maintain the balance we had established. She added that she wouldn't let me down. Her words were like comforting hands, easing my worried mind and filling me with a sense of hope.\nWhen I revisited the school, I was amazed to see the transformation in Jim. He was no longer the quiet, reserved student I once knew. He was actively participating in class discussions, sharing his ideas with enthusiasm. Sarah had not only continued the support but had also encouraged him to explore his passions and talents. Seeing Jim progress under Sarah's guidance, I realized the true impact of sympathy and devotion in shaping a young life. It was a powerful reminder that even in the face of challenges, with the right trust, a young teacher can grow stronger and a child's potential can also be developed.",
"参考范文核对+独立情节复核一致：致电Sarah获承诺维持支持承段首/重访见Jim积极参与课堂悟同情奉献收束，两段首句衔接完整。",
C+["师生情谊","贫困学生","雇佣小任务","支持鼓励","信任成长","宾语从句"],
"读后续写：Jim的转变（2025河南二模）"),
Q(4,"写作·读后续写",25,
"（2025·云南曲靖·二模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nAs the sun rose on a seemingly ordinary day, 12-year-old Jake bid farewell to his mother, got on the bus and embarked on his journey to school.\nThen the bus came to a stop, picking up Christel, a 56-year-old woman from the next stop, smelling funky and looking dirty and wet. Some passengers frowned at her, but she was least bothered about them. Moments later, she wobbled (摇晃) toward an empty seat, just two seats away from Jake.\n\"Tickets, please?!\" said the conductor to the new passengers on the bus.\nThe conductor gave away tickets and collected money from the passengers until he finally reached Christel's seat. \"Hurry up... What are you digging in your bag, lady? Make it quick. $3, hurry up...\"\nChristel's face slowly started to flush red. \"One second, I'm looking for my purse,\" she replied.\n\"Make it fast, lady!\"\n\"I... uh... I don't have money. I forgot to bring my purse,\" Christel stammered (结巴), embarrassed. \"I'll just get down at the next stop.\"\n\"YOU DON'T HAVE MONEY FOR THE TICKET?\" yelled the conductor as the crowd of passengers turned toward Christel all at once. \"Lady, this is not a charity ride that picks up beggars for free. I'm stopping the bus right now. Get out!\"\nChristel was surprised. She had never met anybody before who was so rude and unkind to her, let alone in public.\nJake witnessed everything and was disappointed at how the conductor treated the poor woman. Then he remembered he still had some change. \"HEY, WATCH YOUR WORDS, CONDUCTOR! And hey there! Your ticket is on me!\" yelled Jake.\nAs the bus continued on its journey, Jake and Christel struck up a conversation. \"I wanted to go to a private school where they have a nice baseball park. But my current school cannot afford such facilities,\" revealed Jake.\n\"So you want to be a baseball player? That's cool,\" Christel said, curious.\n\"Yes! But I don't want to trouble my mom. She's already working hard in the restaurant to raise my sister and me. I'm grateful that she can still send me to school.\"\nAs the bus arrived at its destination, the two parted ways. Christel stared a second time at his school, watching him disappear inside the gate. \"I'll come back for you, Jake!\" she said and kept her word the next week when she paid the school a surprise visit in her expensive car.\n注意：1.续写词数应为150左右；2.请按照如下格式在答题卡的相应位置作答。\n\"Grandma! What a surprise?! What are you doing here?\" exclaimed Jake after seeing Christel.\nAs Jake gazed upon the transformed baseball field, his eyes welled up with tears.",
[],
"\"Grandma! What a surprise?! What are you doing here?\" exclaimed Jake after seeing Christel. Standing rooted to the spot, he was frozen in sheer disbelief, eyes widening to their fullest extent. There she was, Christel, elegantly dressed in a tailored outfit, gracefully emerging from what appeared to be a rather costly car. Christel turned out to be a wealthy woman and a retired architect, contrary to what the people on the bus must have thought of her — a poor, dirty woman. She looked at him happily and her eyes twinkled with genuine warmth and kindness, instantly putting Jake at ease. \"Jake, honey, do you mind visiting your field? I have a surprise for you there!\" Nodding his head, Jake did as he was told and hurried to the school playground, only to gasp in astonishment.\nAs Jake gazed upon the transformed baseball field, his eyes welled up with tears. Out before him now was a baseball field that had been completely changed. The once-rough, worn-out ground was now a perfect one. Brand-new equipment, polished to a high shine and neatly arranged in an orderly fashion around the field, seemed to appeal to him forward. Overwhelmed by the magnificent sight, tears rolled down his cheeks. He felt a flood of gratitude welling up inside him towards Christel. This newly transformed baseball field was not merely a place to engage in sport; it was also a message of belief, of unwavering support. This heartwarming tale of unexpected connections and transformative acts of kindness serves as a reminder that the power to make a difference is within us all.",
"参考范文核对+独立情节复核一致：Christel盛装乘豪车现身邀看球场承段首/棒球场焕然一新感动落泪悟善意力量收束，车票与棒球梦想伏笔全回收；范文第二段首transformed field补回baseball与题干一致明示。",
C+["善行义举","公交车票","棒球梦想","意外回报","感恩","独立主格"],
"读后续写：Jake与Christel的棒球场（2025云南曲靖二模）"),
Q(5,"写作·读后续写",25,
"（2025·陕西渭南·二模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nHe had finally allowed it. Today, for the first time, I was shopping on my own.\nIt felt like a small victory, but to me, it meant everything. Ever since I turned fourteen last month, I had been begging my dad to let me go places alone. I wasn't a little kid anymore — I could handle myself. But my dad, who had always been overprotective, wasn't convinced. He said the world wasn't as safe as I thought, that there were dangers I wasn't ready for. Maybe it was because I was his only child, or maybe it was because of the time I got lost at the county fair when I was seven, sending him into a full-blown panic. I had only been missing for twenty minutes, but to him, it felt like hours. He never let me out of his sight after that.\nBut I was older now. I needed my independence.\nThis morning, after weeks of pleading, he had finally relented. With a sigh, he pulled a crisp twenty-dollar bill from his wallet and handed it to me.\n\"Call me if you need anything,\" he had said, his brow furrowed in concern.\n\"I'll be fine, Dad,\" I had replied, rolling my eyes but secretly thrilled.\nNow, as I wandered through the aisles (过道) of Walmart, I felt a rush of independence. I lingered (逗留) in the beauty section, picking up different bottles of shampoo, comparing labels, and enjoying the simple pleasure of making my own choices. No one was there to hurry me along or tell me what to buy. I was free, and it felt amazing.\nThen, out of nowhere, a woman hurried toward me. She looked to be in her forties, with short, dark hair and a worried expression.\n\"I don't mean to scare you,\" she said in a hushed voice, \"but there's a man following you. He's been peeking (偷窥) at you from the next aisle.\"\n注意：(1)续写词数应为150左右；(2)请按如下格式在答题卡的相应位置作答。\nMy heart stopped.\nI sighed, shaking my head with a knowing smile.",
[],
"My heart stopped. What? This was exactly what my dad had warned me about. The dangers of being alone, of wandering through stores without someone watching out for me. For a moment, panic gripped me, my mind racing through every possibility. I swallowed hard. \"Who is it?\" The woman gave a small nod toward the cleanser aisle. \"That's him.\" I turned my head cautiously, my pulse racing. And then I caught a glimpse of the familiar gray jacket. It was my dad.\nI sighed, shaking my head with a knowing smile. \"That's my father,\" I told the woman. She laughed softly and then walked away. I turned and made my way toward him. I raised an eyebrow and asked, \"Dad, were you following me?\" He hesitated, then let out a small sigh. \"I just wanted to make sure you were okay.\" I should have been annoyed. But as I looked at him — the concern in his eyes — I realized something. This wasn't about him not trusting me. This was about love.",
"参考范文核对+独立情节复核一致：心跳骤停循指认见熟悉灰夹克原是爸爸承段首/上前质问悟非不信任而是爱收束；题干tuned更正turned、may be更正maybe明示。",
C+["家庭亲情","独自购物","父爱","独立成长","跟踪误会","现在分词状语"],
"读后续写：第一次独自购物（2025陕西渭南二模）"),
Q(6,"写作·读后续写",25,
"（2025·青海西宁·二模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nIt was very cold outside, but Grandpa still wanted to take his routine walk. \"Do you want to take a walk with me, Tyler?\"\nLooking at his mother, Tyler said, \"I think it's too cold outside for Grandpa to go out today.\"\n\"The fresh air and the greeting will be good for him,\" Mama said. \"Grandpa doesn't want to miss waving at the neighbors. When they wave back, it makes him happy, too.\"\n\"I'm coming, Grandpa,\" Tyler called back.\nTyler walked out of the front door and saw Grandpa wrapping a gray scarf around his neck and putting on his red hat there. \"I do hope I can meet the neighbors on such a cold day,\" said Grandpa.\nSince Grandma died, Grandpa still walked along the same route every day as they had done before and the neighbors had become so used to his presence, especially his red hat, that they usually greeted Grandpa even when he did not see them. When Grandpa and Tyler turned a corner, they saw an old man wearing a black hat and scarf.\n\"Hi, Henry,\" Grandpa said. \"I don't see you out much these days.\"\n\"My doctor suggests I take walks for my health, but I really don't want to get out,\" Henry complained and pulled his scarf up over his mouth and nose. \"It's still autumn, but it feels like the dead of winter.\"\nSuddenly, a strong wind blew off both men's hats, which flew toward a nearby pond. Tyler ran after the hats and grabbed Grandpa's just in time, while Henry's went into the pond. He fished it out of the water and returned it to Henry.\n\"It's wet. Just throw it away. I'll have to buy a new one,\" Henry said coldly and walked away. Henry seemed very lonely and was in a bad mood since his wife passed away recently.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nTyler looked at Grandpa's red hat and came up with a plan.\nTyler caught up with Henry and handed the red hat to him.",
[],
"Tyler looked at Grandpa's red hat and came up with a plan. He knew that the red hat always brought smile to people's faces and made them wave back at Grandpa. Tyler wondered whether it could brighten Henry's day, too. Tyler turned to Grandpa who was talking with a neighbor, and asked Grandpa whether he could borrow the red hat for a few minutes. With a knowing smile, Grandpa nodded immediately.\nTyler caught up with Henry and handed the red hat to him. Noticing the skeptical look on Henry's face, Tyler suggested that he could do the shopping for him. Henry hesitated for a moment and eventually accepted the hat and put it on his head. Just then, a car passed by, and the driver, who might mistake Henry for Grandpa, waved and shouted cheerfully, \"Good morning, Grandpa in red hat!\" Henry's face lit up and he waved back. \"Would you please find a red hat for me, too? I think it's time to try a different color,\" Henry said shyly.",
"参考范文核对+独立情节复核一致：借红帽子盼照亮Henry承段首/司机误认挥手Henry展颜想买红帽收束，红帽招呼伏笔全回收。",
C+["善行义举","红帽子","孤独老人","邻里温情","借帽计划","宾语从句"],
"读后续写：爷爷的红帽子（2025青海西宁二模）"),
]))
# ---- 5 时文05七选五+邀请信 ----
EXAM="""阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。
Lifelong learning is no longer just a nice-to-have skill, but a necessity in today's fast-changing world. With technology developing rapidly and industries transforming constantly, the ability to keep learning new things throughout your life is the key to staying competitive and fulfilled. 16 .
Set clear, achievable learning goals.
Many people give up on lifelong learning because they set goals that are too vague or too ambitious. Instead of saying "I want to learn a new language", break it down into specific, small steps: "I will learn 10 new words every day" or "I will finish one lesson per week". 17 . This way, you can track your progress and stay motivated.
18 .
One of the biggest barriers to lifelong learning is the belief that you don't have enough time. The truth is, you don't need to spend hours every day learning. Even 15-20 minutes of consistent learning every day adds up to huge progress over time. You can listen to a podcast while commuting, read a book chapter during your lunch break, or watch an educational video before bed.
Embrace a growth mindset.
People with a fixed mindset believe that their abilities are unchangeable, so they avoid challenges and give up easily when they fail. 19 . They see mistakes as opportunities to learn, and challenges as chances to grow. When you embrace a growth mindset, you won't be afraid to try new things, even if you're not good at them at first.
Build a learning community.
Learning with others can make the process more enjoyable and more effective. Join an online course, a local study group, or a community of people with the same learning interests. 20 . You can share your progress, ask for help when you get stuck, and celebrate each other's achievements."""
EOPTS=["A. Make learning a daily habit, not a chore.","B. Here are some practical ways to develop lifelong learning habits.","C. People with a growth mindset, however, believe that they can improve their abilities through effort.","D. You can also find a learning partner to hold you accountable for your goals.","E. Each small goal should be measurable and have a clear deadline.","F. Learning a new skill can bring you a lot of happiness and a sense of achievement.","G. It's important to choose the right learning method that suits you best."]
PAPERS.append(dict(
file="2026-shiwen05-seven-english.json",pid="mock-2026-shiwen05-seven-english",
province="全国（七选五专项）",year=2026,grade="高三",duration=30,totalScore=27.5,
title="时文冲刺05七选五5题+邀请信1题：终身学习（教师版公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91483636.html",
note="夜雨聆风时文阅读与高考模拟冲刺试卷05教师版公开预览（共11页，公开展示前6页）入库七选五终身学习5空（答案BEACD）+邀请信传统节日文化展1题；同卷阅读理解/完形填空/语法填空未收（完形语法超配额）。逐空独立作答与原答案对照一致，范文要点复核一致。七选五每空2.5分、写作15分，满分27.5分、时长30分钟为专项推定明示。",
qs=[
Q(1,"七选五",2.5,EXAM+"\n请选出第16空的最佳选项。",EOPTS,"B",
"原答案核对+独立作答一致：空前终身学习为必需，B项practical ways总起引出下文四法。",
["七选五","阅读理解","说明文","终身学习","总起句","段落衔接","学习方法"],
"七选五终身学习篇第16空（时文冲刺05）"),
Q(2,"七选五",2.5,EXAM+"\n请选出第17空的最佳选项。",EOPTS,"E",
"原答案核对+独立作答一致：空前拆小目标举例，E项measurable有期限承接具体小步，空后跟踪进度保持动力。",
["七选五","阅读理解","说明文","终身学习","学习目标","逻辑关系","段落衔接"],
"七选五终身学习篇第17空（时文冲刺05）"),
Q(3,"七选五",2.5,EXAM+"\n请选出第18空的最佳选项。",EOPTS,"A",
"原答案核对+独立作答一致：空为小标题，空后每天15至20分钟碎片学习，A项daily habit概括段意且与其它小标题祈使句式平行。",
["七选五","阅读理解","说明文","终身学习","段落标题","主旨概括","日常习惯"],
"七选五终身学习篇第18空（时文冲刺05）"),
Q(4,"七选五",2.5,EXAM+"\n请选出第19空的最佳选项。",EOPTS,"C",
"原答案核对+独立作答一致：空前固定型思维避挑战易放弃，C项however转折成长型思维信努力可提升，空后视错误为机会。",
["七选五","阅读理解","说明文","终身学习","成长型思维","转折关系","段落衔接"],
"七选五终身学习篇第19空（时文冲刺05）"),
Q(5,"七选五",2.5,EXAM+"\n请选出第20空的最佳选项。",EOPTS,"D",
"原答案核对+独立作答一致：本段建学习共同体，D项learning partner督促目标与空后分享进度求助庆祝并列呼应。",
["七选五","阅读理解","说明文","终身学习","学习共同体","并列关系","段落衔接"],
"七选五终身学习篇第20空（时文冲刺05）"),
Q(6,"写作·应用文",15,
"假定你是李华，你的英国笔友Peter对中国传统节日文化非常感兴趣。请你给他写一封邮件，邀请他参加你校将于4月4日举办的“中国传统节日文化展”，内容包括：1.展览的时间、地点；2.展览的主要内容；3.邀请他参加并陪同参观。注意：1.词数80左右；2.可以适当增加细节，以使行文连贯。\nDear Peter,\nYours,\nLi Hua",
[],
"Dear Peter,\nKnowing that you're keen on Chinese traditional festival culture, I'm writing to invite you to the \"Chinese Traditional Festival Culture Exhibition\" to be held in our school's art hall on April 4.\nThe exhibition will display pictures, handicrafts and videos about traditional Chinese festivals, from the well-known Spring Festival to the lesser-known Double Ninth Festival. There will also be live demonstrations of traditional food making and folk art performances.\nI'd be more than happy to accompany you around the exhibition. Looking forward to your reply.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：4月4日校艺术厅时间地点/图片手工艺视频与美食制作民俗表演主要内容/陪同参观期待回复三要点全覆盖；含Knowing that现在分词状语。",
W+["邀请信","传统节日文化展","时间地点","展览内容","陪同参观","期待回复"],
"邀请信：中国传统节日文化展（时文冲刺05）"),
]))
# ---- 6 静安概要写作 ----
PAPERS.append(dict(
file="2020-jingan-summary-english.json",pid="mock-2020-jingan-summary-english",
province="上海",year=2020,grade="高三",duration=40,totalScore=100,
title="上海静安二模概要写作4题：智能家居+出勤主义+非洲象+可穿戴（带原文）",
sourceName="天天资源网",url="https://www.ttzyw.com/zy/581042.html",
note="天天资源网上海静安区2016-2020年五年高考二模概要写作汇编公开全文入库4题（均带原文）：2020智能家居+2019出勤主义（题干swifly更正swiftly明示）+2018非洲象+2017可穿戴技术（范文shin更正skin明示）；2016全球劳动力短缺篇截断无答案跳过明示。范文逐题独立要点复核一致、概要要点标记已剥离。每题25分、满分100分、时长40分钟为专项推定明示。",
qs=[
Q(1,"写作·概要写作",25,
"（2020届上海市静安区高三二模）Directions: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\nWhen Everything Gets Smart\nIt still feels magical to light up your living room by saying \"Alexa, turn on the lights.\" Tech companies are adding internet connections to just about everything you can imagine. Cars, door locks, toasters, refrigerators, toothbrushes, motorcycle helmets. More and more technology powers are taking part in this trend — known by \"the internet of things.\"\nThere is no denying that smart technology will lead to conveniences. You can use voice commands to turn on the lights, coffee maker and music. You can get reminders from your toothbrush to brush and tips on how best to do it. Thanks to the internet of things, you could live like the Beast in the Disney movie, with animated objects around taking care of your every need. That's the appeal of smart homes for most people, and why they are supposed to be a $27 billion market by 2021.\nHowever, the facts are not always so rosy. The smart objects in your home can be a source of annoyance. Usually people have to download dozens of different apps to a smartphone to control everything, which means creating an account for each one of those apps. The fantasy of the smart home is that it will save us time and effort. But the trouble involved in getting various devices from different companies to work together means that many things may take longer to do.\nWorse still, there may be security risks. Smart home systems are part of a larger suite (套) devices, apps, websites and spaces that collect and analyze personal data about users. To get the full benefits of smart home systems, users must share their locations, routines, tastes in music, shopping history and so forth. It might manage your digital life quite well. On the other hand, however, providing so much personal information benefits companies like Amazon. As they gain access to users' personal information, they may capitalize on (获利) it in the form of targeted advertisements. Perhaps that's why Wired magazine says, \"Amazon's next big business is selling you.\"\nSmartened everything comes with broader security concerns. Unsecured devices connected to the \"internet of things\" can be targets for hackers. Access to smart devices might provide hackers a well-spring of useful data, including information about when users are home — or not.\nConsidering the disadvantages, why not slow down a bit as we head toward an uncertain future?",
[],
"Connecting everything to the internet brings people conveniences. However, users can't ignore the disadvantages. Firstly, the seemingly smart home is time-consuming and troublesome. Secondly, technology powers benefit from users' personal data. Thirdly, smartened everything makes it easy for hackers to target users. Therefore, smart technology should be applied with caution.",
"参考概要核对+独立要点复核一致：联网便利/智能家居费时麻烦/科技公司获利个人数据/黑客易攻击/谨慎应用五要点全覆盖，原文齐全。",
S+["概要写作","说明文","智能家居","物联网","隐私安全","利弊分析"],
"概要写作：When Everything Gets Smart（2020上海静安二模）"),
Q(2,"写作·概要写作",25,
"（2019届上海市静安区高三二模）Directions: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\nPeter woke up one morning with all the usual signs of a nasty cold: severe headache and blocked nose. Then he did what almost everyone does on a day like this. He got up and went to work. Such is the state of what the human resources industry has come to call presenteeism.\nMany experts claim that presenteeism is now a bigger problem in the UK than absenteeism and could even help explain the country's weak productivity growth. A growing number of companies are realizing presenteeism and doing something about it. This generally takes the form of programmes full of once unimaginable sweets: cheap gym membership, veggie salads in the canteen, stand-up desks and the odd massage. Of course, there's nothing against lunchtime dentistry or free workout. They do more good than harm. But such welfares alone won't do much to stop people from presenteeism.\nThe chief reasons why people soldier on have nothing to do with how fit they are. They work for leaner, more stressed companies where dismissals are common. This makes some people worried that they will be targeted in the next round of job cut if they have taken a lot of time off. Others worry about troubling stretched colleagues with more work in their absence. How annoying it is to be faced with cold faces when you return to office after two days' rest at home.\nThere is not much to be said for \"silly things\" like ping-pong tables and office bean bags. The key to dealing with presenteeism lies in training managers to be better at spotting swiftly when employees are under too much stress or ill, and dealing with the situation sensibly — putting the sick employee to sick leave although he is reluctant. Of course, work has to be done to eliminate employee's concern about his job prospect thereof.",
[],
"Presenteeism, going to work when ill, though common in the UK, harms productivity. The responsive staff benefits companies offer are of no avail to solve the problem. The real reasons lie in sick employees' fear of potential layoff and concern about additional workload on colleagues. The solution depends on management's timely detection of presenteeism and strategic compulsory leave mechanism.",
"参考概要核对+独立要点复核一致：带病上班损生产率/公司福利无济于事/怕裁员怕加重同事负担真因/管理及时发现强制休假解法四要点全覆盖，原文齐全；题干swifly更正swiftly明示。",
S+["概要写作","说明文","出勤主义","带病上班","职场健康","原因对策"],
"概要写作：Presenteeism（2019上海静安二模）"),
Q(3,"写作·概要写作",25,
"（2018届上海市静安区高三二模）Directions: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\nAfrican elephants are in trouble. Their numbers have fallen violently from as many as ten million a hundred years ago to as few as 400,000 today. Losses are largely from poaching (偷猎) for the illegal ivory trade, and also because of the smaller living space for elephants, as people open up land for farming and development.\nKilling some elephants to help save the species is one suggested strategy for preserving them. Here's the thinking: Invite rich hunters to pay generous fees to shoot specified numbers of elephants, and use that money as sources for various conservations.\nSome people claim that trophy hunting can provide generous financial support for people to conserve and restore wild elephant numbers, protect wildlife from poaching, and to help give local communities a boost in economy. Doing that, the theory goes, poor villagers won't need to poach elephants to feed their families.\nTo look into the new business closely, the trophy hunting industry does not provide significant benefits to the communities where it occurs. Across Africa, there are only about 15,000 hunting-related jobs created by the business — a tiny number, especially considering that the six main game-hunting countries alone have a population of nearly 150 million.\nBesides that, it is true the total income from trophy hunting is substantial. Take an unnamed area for example, the total income to wild conservancies from trophy hunting, amounted to $165,000. Six years later, this is expected to increase almost tenfold to $1,330,000. Yet after various kinds of processing fees and expenses are reduced, the local communities make an average of only ten cents a hectare (25 cents an acre) from trophy hunting.\nThe return is so small that it justly explains locals' lack of interest in preserving hunting areas and their continued poaching.",
[],
"African elephants are endangered with greatly reduced numbers due to unlawful poaching and shrinking habitat. Trophy hunting, legal elephant shooting for conservation fund, is considered a solution. According to some, it helps maintain elephant population and benefits local economy. However, it turns out the business employs few people and hunt fee trickling down to local villagers and communities is minimal.",
"参考概要核对+独立要点复核一致：偷猎栖息地缩小致濒危/战利品狩猎筹保护资金方案/或护象群益经济主张/就业少村民收益微反驳四要点全覆盖，原文齐全。",
S+["概要写作","说明文","非洲象","偷猎","战利品狩猎","野生动物保护"],
"概要写作：African Elephants（2018上海静安二模）"),
Q(4,"写作·概要写作",25,
"（2017届上海市静安区高三二模）Directions: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\nWearable technology can reportedly tell you a lot more than just the number of calories you're burning or how many steps you've walked... That clever smartwatch can actually tell that you're about to get a cold, days before you start feeling poorly. As New Scientist reports, researchers at Stanford University in California have discovered that wearable tech can now detect when you're about to fall prey to (感染) a frightening winter bug, simply by tracking your vital statistics.\nAfter monitoring 40 smartwatch users for up to two years, the team has demonstrated that the devices can be used to detect the first signs of coming illness. The participants' pulse and skin temperature were continuously monitored throughout the period, with the scientists noting that their smartwatches recorded unusually higher heart rates and skin temperatures up to three days before the volunteers began displaying symptoms of cold or flu.\nStudy leader Michael Snynder said: \"Once these wearables collect enough data to know what your normal baseline readings are, they can get very good at sensing when something goes wrong. We think that if your heart rate and skin temperature are elevated for about two hours, there's a strong chance you're getting sick.\"\n\"Continuous tracking of your vital signs is more informative than having a doctor measure them once a year and comparing them with population averages,\" he added.\nThe team now hopes to create an algorithm (算法) that will let smartwatches notify you when you're about to get sick. Well, at least that might give us the chance to stock up on vitamins and wrap up warm before the germ attacks!",
[],
"A smart watch can forecast its users' potential illness by recording their essential data. Having followed some users for 24 months and monitored their pulse and skin temperature constantly, the team draws a conclusion that a constant record of necessary data is superior to a regular check-up. Thus, users can take some measures to prevent disease.",
"参考概要核对+独立要点复核一致：智能手表记数据预测患病/两年监测脉搏皮温/持续记录胜年度体检/可提前预防四要点全覆盖，原文齐全；范文shin更正skin明示。",
S+["概要写作","说明文","可穿戴技术","智能手表","疾病预测","健康监测"],
"概要写作：Wearable Technology（2017上海静安二模）"),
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
        idx['batch']=("v9.73 Lane A（2026-12-12，分支v973-mock-eng，基线af90c99）英语扩库新增6套/32题："
          "全国一模应用文11（建议x2/投稿x3/报道/征文/介绍x2/分享/广播稿/开幕辞）"
          "+求助信5+2025二模读后续写6（幼苗/演讲/Jim/棒球场/独自购物/红帽子）"
          "+时文05七选五5+邀请信1+静安概要写作4（带原文）；开封例文1不符弃用、Elsa重复跳过、"
          "2016概要截断跳过、完形语法超配额未收，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.73 Lane A英语：建议信+2、投稿+3、报道+1、征文+1、介绍信+2、分享信+1、广播稿+1、开幕辞+1、求助信+5、读后续写+6、七选五+5、邀请信+1、概要写作+4（带原文）；跳过明示：各专题预览未展示页不入、开封例文1含library与题干不符弃用、攀枝花Elsa与存量重复跳过、静安2016概要截断无答案跳过、时文05同卷阅读完形语法未收（完形语法超配额）、听力无录音稿不收。")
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
