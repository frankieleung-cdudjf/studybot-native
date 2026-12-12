#!/usr/bin/env python3
"""v9.74 Lane A 英语扩库 基线01539ee 509套/8476题。新增6套39题:
应用文A3 5(汕头persistence/深圳赞美/江门标语演讲/哈尔滨乒乓倡议/大连解忧倡议)
应用文B3 6(承德邀请短剧/盐山社会实践/唐山数字时代传统文化/襄阳心理求助/衡阳交通发言/胶州假期作业发言)
读后续写黑吉辽蒙6(Love猫/沈阳酸面包/鞍山筷子/大庆几何C/吉林Tom北京/吉林魔法镜)
七选五4 10(重庆难相处的人FEDBC+福州艺术品味CBEAF)
七选五5 10(大庆户外健康GDFCB+绵阳实习ECD FB)
概要热点2 2(蓝蟹/AI虚假记忆,带原文)
来源夜雨聆风公开预览91432031/91433660/91417312/91432407。
跳过明示:91432031已入库6题(石家庄/涿州/渭南/太原/邯郸/马鞍山)及滨州/济宁/菏泽/聊城/青岛等存量重复不收;
91432407高考典例1-3疑真题同源不收,热点4-11存量已入,12青浦存量,15金山存量;
91417312典例2022新课标I真题不收,第5篇聊城韧性预览截断未收;
91433660长春/赤峰/白山等预览后段未收(本批取前6篇完整);
完形/语法超配额未收。双验逐题独立复核与原答案一致。"""
import json,os,collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,analysis=analysis,tags=tags,source=source)
W=["应用文写作","书面表达","应用文"]
C=["读后续写","书面表达","记叙文续写"]
S=["概要写作","书面表达","summary writing"]
V=["七选五","阅读理解","说明文"]
PAPERS.append(dict(
file="2026-national-writing-a3-english.json",pid="mock-2026-national-writing-a3-english",
province="全国（写作专项）",year=2026,grade="高三",duration=50,totalScore=75,
title="全国一模应用文A3 5题：征文x2+标语演讲+倡议x2（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432031.html",
note="夜雨聆风专题08全国通用教师版公开预览（共34页，公开展示前10页）入库未收5题：汕头征文persistence+深圳征文The Power of Praise（取Possible version 1）+江门标语演讲+哈尔滨乒乓球场倡议+大连解忧便利贴倡议；同预览石家庄感谢/涿州介绍/渭南申请/太原汇报/邯郸分享/马鞍山时间管理已在存量mock-2026-national-writing-english，查重剔除不重复入，滨州数字极简/济宁音乐发言/菏泽英语角/聊城应聘亦存量不收。范文逐题独立要点复核一致。每题15分、满分75分、时长50分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·广东汕头·一模）假定你是李华，你校英语社将举办题目为“The Very Word That Best Describes My Senior Three”的征文比赛，请你写一篇文章投稿，内容如下：1.介绍你的年度词汇；2.说明理由和表达感悟。注意：1.写作词数应为80左右；2.请按如下格式在答题卡的相应位置作答。\nThe Very Word That Best Describes My Senior Three",
[],
"The Very Word That Best Describes My Senior Three\nThe word that best describes my Senior Three is \"persistence\". It's the light guiding me through countless late nights and tough exams.\nWhen I struggled with math problems or felt worn out by endless exercises, persistence kept me going. I kept practicing, asking teachers for help and never gave up even when progress was slow. This year, I've learned that persistence isn't just about working hard, but about sticking to my goals no matter what difficulties I face.\nSenior Three's persistence has made me stronger. It will be a precious lesson for my future life, reminding me that hard work always pays off.",
"参考范文核对+独立要点复核一致：年度词汇persistence照亮深夜与难考介绍/数学难题与无尽练习中坚持不放弃理由/努力终有回报感悟三要点全覆盖；含that定语从句与when时间状语从句。",
W+["征文","投稿","年度词汇","坚持","高三感悟","理由阐释"],
"征文：描述高三的词汇persistence（2026广东汕头一模）"),
Q(2,"写作·应用文",15,
"（2026·广东深圳·一模）你校英文报举办以The Power of Praise为题的征文比赛，请你写一篇短文投稿，具体内容如下：1.赞美的意义；2.一次被赞美的经历；3.你的希望。注意：1.写作词数应为80词左右；2.标题和开头已给出，不计入总词数。3.请按如下格式在答题卡的相应位置作答。\nThe Power of Praise\nPraise is significant.",
[],
"The Power of Praise\nPraise is significant. It possesses the power to uplift spirits and ignite motivation. It serves as a beacon of recognition, affirming efforts and instilling the confidence to aim higher.\nI vividly recall a defining moment when my teacher, Miss Zhang, praised my creative writing. She remarked, \"Your story is captivating, with vivid characters and settings that breathe life into your imagination.\" Her heartfelt words filled me with pride, not only boosting my self-assurance but also igniting my passion for storytelling.\nI hope more people embrace offering praise, as even a simple compliment can spark creativity and foster an encouraging atmosphere where everyone shines.",
"参考范文核对+独立要点复核一致：赞美提振精神点燃动力意义/张老师夸创意写作被赞经历/盼更多人乐于赞美希望三要点全覆盖；取Possible version 1入库，version 2含did she made语法错误弃用明示。",
W+["征文","投稿","赞美的力量","被赞经历","希望","校英文报"],
"征文：The Power of Praise（2026广东深圳一模）"),
Q(3,"写作·应用文",15,
"（2026·广东江门·一模）假定你是李华，你班要选一个标语，以激励同学们的英语学习。以下标语是你的推荐，请你在英语课上做一个演讲，内容包括：（1）解释此标语的内涵；（2）说明推荐理由。\nSpeak another language, share cultural joys.\n注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nGood morning, everyone! Here is the slogan I recommend.\nThank you!",
[],
"Good morning, everyone! Here is the slogan I recommend.\nSpeak another language, share cultural joys.\nThis slogan tells us that learning English is more than acquiring language skills. It enables us to understand different cultures, appreciate foreign traditions and communicate with people globally. Meanwhile, we can introduce our own culture to the world.\nI recommend this slogan because it motivates us to learn English with purpose and passion. It links language study to cultural exchange, making learning more enjoyable and meaningful. It also helps us become more open-minded and confident.\nThank you!",
"参考范文核对+独立要点复核一致：学英语不止技能更懂文化通世界传本国文化标语内涵/激励有目的有热情地学、联结文化交流推荐理由两要点全覆盖；含that宾语从句与because原因状语从句。演讲稿子类补量。",
W+["演讲稿","发言稿","标语推荐","英语学习","文化交流","内涵解释"],
"演讲稿：标语Speak another language（2026广东江门一模）"),
Q(4,"写作·应用文",15,
"（2026·黑龙江哈尔滨·一模）假定你是李华，发现很多学生为了打乒乓球，会提前占领场地，请给学校英文报社“campus and me”栏目投稿，呼吁合理使用球场，内容包括：1.描述现状；2.提出倡议。注意：1.词数100左右；2.可适当增加细节，以使行文连贯。\nDear editor,\nI'm writing to share my concern about the improper use of our school's table tennis courts.\nYours sincerely,\nLi Hua",
[],
"Dear editor,\nI'm writing to share my concern about the improper use of our school's table tennis courts. Recently, many students arrive extremely early to occupy the courts, even long before the break starts. As a result, some students who want to exercise have nowhere to play, which causes inconvenience and even unpleasant arguments.\nSports grounds are public resources for everyone. Therefore, I'd like to make several proposals. First, we should take turns to play and avoid occupying courts for too long. Second, please don't save seats or take up spaces in advance. Most importantly, we should learn to be considerate and put ourselves in others' shoes.\nLet's enjoy sports in a polite and orderly way. Only in this way can we create a harmonious campus for all.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：提前占场致他人无处打球起争执现状/轮流使用不提前占位体谅他人倡议两要点全覆盖；含only部分倒装。倡议书子类薄弱补量。",
W+["倡议书","投稿","乒乓球场","合理使用","描述现状","提出倡议"],
"倡议书：合理使用乒乓球场（2026黑龙江哈尔滨一模）"),
Q(5,"写作·应用文",15,
"（2026·辽宁大连·一模）假定你是李华，你校学生会发现许多同学面临压力却不愿倾诉。学生会决定发起“解忧便利贴”活动，在教室设置“解忧板”，让大家匿名写下烦恼，其他人用便利贴回复鼓励。请你以学生会的名义写一封倡议书，发布在校英语报上。注意：1.词数80左右；2.可适当增加细节，使行文连贯。提示：匿名的anonymous\nWorry Wall: Share Your Burden, Receive a Hug in Words\nThe Student Union",
[],
"Worry Wall: Share Your Burden, Receive a Hug in Words\nFeeling anxious about exams or friendship? You're not alone. Many of us carry worries silently, afraid to speak out.\nThat's why the Student Union is launching Worry Wall in every classroom. Here's how it works. Stick your anonymous worry on the wall, and others will reply with encouraging sticky notes. A simple \"I believe in you\" or \"You've got this\" might be exactly what someone needs.\nLet's create a safe space where kindness flows. One small note can brighten someone's darkest day. Together, we can make our school a warmer place!\nThe Student Union",
"参考范文核对+独立要点复核一致：同学有压力不愿倾诉背景/匿名贴烦恼他人便利贴鼓励活动方式/共创温暖校园倡议要点全覆盖；含where定语从句。倡议书子类补量。",
W+["倡议书","解忧便利贴","匿名烦恼","鼓励回复","学生会","心理健康"],
"倡议书：解忧便利贴Worry Wall（2026辽宁大连一模）"),
]))
PAPERS.append(dict(
file="2026-national-writing-b3-english.json",pid="mock-2026-national-writing-b3-english",
province="全国（写作专项）",year=2026,grade="高三",duration=60,totalScore=90,
title="全国一模应用文B3 6题：邀请+投稿x3+发言x2（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432031.html",
note="夜雨聆风专题08全国通用教师版公开预览（共34页，公开展示前10页）入库未收6题：承德邀请西游记短剧+盐山社会实践投稿+唐山数字时代传统文化征文+襄阳心理求助投稿+衡阳家乡交通发言+胶州假期作业发言；同预览青岛劳动名言与存量山东写作A第2题重复剔除，青州书法推荐与存量济南书法题同题材近重复未收明示。范文逐题独立要点复核一致。每题15分、满分90分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·应用文",15,
"（2026·河北承德·一模）假定你是李华，最近你正在策划一部根据中国四大名著之一改编的短剧。请你给英国笔友Michael写一封电子邮件，内容包括：1.介绍该短剧内容；2.邀请他参加表演。注意：1.写作词数应为80左右；2.请按如下格式在答题卡的相应位置作答。\nDear Michael,\nYours sincerely,\nLi Hua",
[],
"Dear Michael,\nHow is everything going? I'm excited to share that I'm organizing a short play based on one of China's Four Great Classical Novels — Journey to the West. The story follows the Monkey King's adventure, full of courage and wisdom, and we're adapting it with a creative twist.\nI sincerely invite you to take part in the performance! You could play a character like a foreign monk joining the journey. It would be a fun cultural exchange. Let me know if you're interested!\nLooking forward to your reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：西游记孙悟空冒险创意改编短剧内容/邀演外国僧人参与表演两要点全覆盖；含that宾语从句。邀请信子类补量。",
W+["邀请信","短剧表演","西游记","四大名著","文化交流","英国笔友"],
"邀请信：西游记短剧表演（2026河北承德一模）"),
Q(2,"写作·应用文",15,
"（2026·河北盐山·一模）请结合你参与社会实践活动的经历给校英文报供稿，分享你的见解，内容要点包括：1.阐述活动意义；2.提出实施建议。注意：1.词数80左右；2.请按如下格式在答题卡的相应位置作答。\nUnlock Growth Through Social Practice",
[],
"Unlock Growth Through Social Practice\nSocial practice serves as a crucial bridge connecting classroom learning to real-world application. In the vacation, I volunteered at a local library for half a month, assisting in sorting out and maintaining classical historical works.\nThis experience enhances my practical skills and deepens my understanding of community needs. More importantly, it shapes my social awareness and personal growth.\nBased on my experience, I'd like to make some suggestions. First, select work that genuinely interests you. Whether it's environmental protection or elderly care, passion will sustain your motivation. Secondly, engage fully in the process. Ask questions, take initiative, and immerse yourself in every task. Your active participation makes the experience truly rewarding. Finally, remember to reflect throughout your journey. Keep a simple journal to record insights and challenges. This practice helps internalize lessons and maximizes learning.\nSocial practice, if its true purpose is achieved, will turn your experience into a journey of growth that shapes you into a responsible and capable citizen.",
"参考范文核对+独立要点复核一致：图书馆志愿半月联结课堂与现实提技能塑意识活动意义/选感兴趣工作全身心投入坚持反思实施建议两要点全覆盖；范文较长照录明示。",
W+["投稿","社会实践","图书馆志愿","活动意义","实施建议","个人成长"],
"投稿：社会实践解锁成长（2026河北盐山一模）"),
Q(3,"写作·应用文",15,
"（2026·河北唐山·一模）假定你是李华。你校英文报正在开展以“Traditional Culture in the Digital Age”为主题的征文活动。请你写一篇短文，内容包括：1.数字化如何影响中国传统文化的传承；2.你对这种影响的看法。注意：1.写作词数应为80左右；2.请在答题卡的相应位置作答。\nTraditional Culture in the Digital Age",
[],
"Traditional Culture in the Digital Age\nIn the digital age, traditional Chinese culture is experiencing a new form of preservation. For example, the Palace Museum uses digital technology to document each cultural relic in detail, allowing people to explore them on virtual screens. This not only lets them \"live forever\" digitally but also conveys the brilliance of Chinese civilization. Through such technology, we can explore restored ancient relics at any time.\nDigital tools thus bridge the past and the future of Chinese culture. They make cultural resources easier to access and more engaging for the public. By combining technology with respect for tradition, I believe we can ensure that traditional culture continues to live.",
"参考范文核对+独立要点复核一致：故宫数字化记录文物虚拟屏探索使文化永生传承影响/数字工具架桥过去未来科技加尊重保文化延续看法两要点全覆盖；含现在分词状语。",
W+["征文","投稿","传统文化","数字时代","故宫博物院","文化传承"],
"征文：数字时代的传统文化（2026河北唐山一模）"),
Q(4,"写作·应用文",15,
"（2026·湖北襄阳·一模）请你写一篇短文向校英文报“Health”栏目投稿，主题为“Asking for Psychological (心理的) Help: Weakness or Growth?”，内容包括：(1)你的观点；(2)说明理由。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nAsking for Psychological Help: Weakness or Growth?",
[],
"Asking for Psychological Help: Weakness or Growth?\nFacing moments of stress or anxiety, many students shy away from seeking help, fearing it may label them as weak. However, I firmly believe that asking for psychological help is a remarkable sign of growth.\nFirstly, it reflects our self-awareness that we can identify our emotional states, which is a crucial step towards personal development. Secondly, by reaching out for help, we show our determination to overcome difficulties and improve ourselves. Lastly, seeking psychological assistance equips us with coping strategies, enabling us to better handle challenges.\nIn conclusion, don't let the fear of being seen as weak hold you back. Let's embrace this opportunity for a healthier and more mature self.",
"参考范文核对+独立要点复核一致：求心理帮助是成长标志观点/自我觉察、克服困难决心、获应对策略三理由两要点全覆盖；含that宾语从句与同位语从句。",
W+["投稿","观点表达","心理健康","求助成长","理由阐释","校英文报"],
"投稿：寻求心理帮助是弱点还是成长（2026湖北襄阳一模）"),
Q(5,"写作·应用文",15,
"（2026·湖南衡阳·一模）假定你是李华，你校英语角下周将举办一场讨论会，讨论近年来你们家乡交通的发展变化。请你写一篇英文稿，在会上发言，内容包括：(1)交通方式发生的具体变化；(2)展望未来交通发展的趋势。注意：(1)写作词数应为100个左右；(2)请按如下格式在答题卡的相应位置作答。",
[],
"Dear friends,\nI'm Li Hua and I'm excited to share with you how transportation in my hometown has evolved.\nIn the past, most people relied heavily on motorbikes for short trips. Now, new energy vehicles have entered our lives, providing an advanced and environmentally friendly means of transport. Besides, the outdated green trains, which were slow and stopped at old stations that lacked essential facilities such as elevators and accessible signage, have been replaced by high-speed trains, which effectively connect us to major cities. And the stations have upgraded outdated equipment.\nLooking ahead, I believe smart transportation will become the mainstream. AI could optimize traffic flow and reduce traffic jams. With greener technology, our city will be both efficient and eco-friendly.\nThank you for listening!",
"参考范文核对+独立要点复核一致：摩托到新能源车、绿皮车到高铁车站升级具体变化/AI优化流量绿色智能交通未来趋势两要点全覆盖；含how宾语从句。发言稿子类补量。",
W+["发言稿","演讲稿","家乡交通","新能源汽车","高铁","未来展望"],
"发言稿：家乡交通发展变化（2026湖南衡阳一模）"),
Q(6,"写作·应用文",15,
"（2026·山东胶州·一模）你班英语老师要求你们完成一项假期自主作业。请你写一份发言稿，返校后在英语课上交流，内容包括：1.作业形式和内容；2.你的感想和收获。注意：1.写作词数应为80左右；2.请按如下格式在答题卡的相应位置作答。",
[],
"Dear teacher and classmates,\nDuring the holiday, I finished the English homework you assigned. It mainly included two parts: reading an English short story and writing a 50-word summary about it, as well as recording a 1-minute oral introduction of my favorite character in the story.\nThis homework brought me great gains. It not only improved my reading and writing skills but also helped me practice my spoken English. I became more confident in using English and realized the fun of learning it through interesting stories. Thank you, teacher, for this meaningful homework.",
"参考范文核对+独立要点复核一致：读短篇写50词概要录1分钟人物介绍作业形式内容/读写口语提升更自信感想收获两要点全覆盖；含not only but also句式。",
W+["发言稿","假期作业","英语短篇","概要写作","口头介绍","感想收获"],
"发言稿：假期英语自主作业交流（2026山东胶州一模）"),
]))
PAPERS.append(dict(
file="2026-continuation-heijiliao-english.json",pid="mock-2026-continuation-heijiliao-english",
province="黑吉辽蒙（读后续写专项）",year=2026,grade="高三",duration=60,totalScore=150,
title="2026黑吉辽蒙一模读后续写6题：Love猫+酸面包+筷子+几何C+Tom北京+魔法镜（专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91433660.html",
note="夜雨聆风专题08读后续写黑吉辽蒙专用教师版公开预览（共29页，公开展示前10页）入库前6篇完整题：辽宁Love猫+沈阳酸面包+鞍山筷子+大庆几何C+吉林Tom搬北京+吉林魔法镜；预览后段长春欺凌/赤峰父亲/白山Alex等本批未收明示，预览未展示页不入。范文逐题独立情节复核一致。每题25分、满分150分、时长60分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,
"（2026·辽宁·一模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nI was a victim of social anxiety disorder, so I'm not talkative, not to mention making friends with others. But after visiting a cat rescue and adoption center, it seemed that I was saved by the cute pets and the love between humans and animals.\nGradually, I found my symptoms of social anxiety disorder lessened. And later, at this rescue and adoption center, I made the acquaintance of my friend, Sally, who was a regular at the center: She always took a stray cat (流浪猫) home or helped these stray cats to be adopted.\nAbout a few weeks ago, Sally posted a picture on her Twitter, which was a photo of a heavily-injured cat near her home on the eastern outskirts of Oakland. I was shocked and heartbroken when she told me the terrible situation about the cat — it had lost large patches of skin and the bones were almost exposed.\nShe said she had taken the cat to a nearby clinic, and we all believed that the doctors could save this little poor thing. But thinking about its serious injury, I feared the worst.\nMeanwhile, Sally sent me an invitation to a chat group, in which I got to know other friends of mine. They were from different walks of life, but had the same loving heart. We were gathered for the cause. With more people joining our chat group, we now numbered 10—all brought together by Love, the name that Sally gave the cat. And the doctor at the clinic would share the condition of Love with us in the chat group.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nOne day, we were suddenly informed that Love's condition had worsened.\nWe immediately brought Love to a big hospital.",
[],
"One day, we were suddenly informed that Love's condition had worsened. The clinic's equipment was limited, and the doctor suggested transferring her to a larger animal hospital immediately. Panic spread through our chat group. We exchanged messages anxiously, discussing how to get Love the urgent care she needed. Sally was already on her way to the clinic, and the rest of us quickly made plans to meet there. Although I usually avoided social gatherings, this time I didn't hesitate. Love needed us, and for the first time, I felt a strong sense of belonging and responsibility toward others. We agreed to pool our resources and do whatever it took to save her.\nWe immediately brought Love to a big hospital. Upon arrival, the veterinary team rushed her into surgery. Hours later, the doctor finally came out with a smile — Love had survived the operation. Though she still needed time to recover, the worst was over. We all sighed with relief, some even shedding tears of joy. In the following days, we took turns visiting Love, bringing her food and gentle care. Through this experience, our bond grew stronger, and I realized how much I had changed. The anxiety that once isolated me began to fade, replaced by warmth and connection. Love not only survived — she brought us all closer, proving that even small acts of kindness can heal both animals and humans.",
"参考范文核对+独立情节复核一致：病情恶化群里集结转院承段首/手术成功轮流照顾焦虑消散收束，社交焦虑与Love命名伏笔全回收。",
C+["社交焦虑","流浪猫救助","病情恶化","转院手术","归属感","让步状语从句"],
"读后续写：Love猫与社交焦虑（2026辽宁一模）"),
Q(2,"写作·读后续写",25,
"（2026·辽宁沈阳·一模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nFor two whole years living in a foreign country, I was wrapped by a deep sense of loneliness, until a single afternoon turned my world around.\nI was taking a much-needed walk near Boston's Symphony Hall, feeling homesick after weeks of not calling home. The distance between Boston and my Chinese family felt overwhelming. Just as I paused to catch my breath, I noticed an elderly Asian woman standing alone at the crosswalk, clutching a lime-green tote bag and scanning the street anxiously.\nOur eyes met as I crossed the street. Her direct gaze made me smile and wave politely. \"How can I help?\" I asked. She smiled warmly, as if we were old friends, and showed me a photo of Trader Joe's on her phone. I tried showing directions, but her confused expression told me I was failing. \"I'll take you there myself,\" I said, gesturing for her to follow. She blinked in surprise before smiling and falling into step beside me, murmuring \"Cảm ơn\" every few steps, from which I could easily tell she was a Vietnamese and that she sincerely extended her gratitude.\nI'm not sure why I was taking a stranger to the grocery. Maybe she reminded me of my Chinese family. Maybe it was simply that I knew I could help. When we arrived, I asked her whether she needed anything else. She scrolled to a second screenshot, this time of sourdough bread, and turned her phone toward me with an expectant look. I laughed and nodded, and she tugged me into the store. As we entered, she smiled at me and raised her eyebrows as though I were her nephew and we were on our weekly routine for groceries. The shop assistant greeted us and brought a shopping basket for us. With smiles on my \"new auntie\", it dawned on me that she was excited to be here.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nWe headed straight for the bread stand.\nBread in hand, I said goodbye after taking the photo.",
[],
"We headed straight for the bread stand. The shelves were lined with different kinds of bread, and the elderly woman quickly spotted the sourdough bread that she had shown me in the screenshot. As she handed the bread to the shop assistant to scan, she turned to me and said, \"I'm so glad you came with me. I was worried I wouldn't find it.\", her eyes shining with gratitude, which made me feel that what I had done was truly meaningful. After paying for the bread, she suggested that we take a photo together to remember this moment, which made me feel warm.\nBread in hand, I said goodbye after taking the photo. She squeezed my hand and said, \"You are like my family here.\" Hearing what she said, I felt a warmth spread through me. I knew that this simple act of kindness had not only helped her but also made me feel less lonely in this foreign land. As I walked away, I realized that sometimes the smallest gestures can make the biggest difference, and that by reaching out to others, we can create connections that bridge cultural and language barriers.",
"参考范文核对+独立情节复核一致：直奔面包摊找到酸面包老人致谢提议合影承段首/道别如家人般温暖悟小善举大不同收束，异国孤独伏笔回收。",
C+["异国孤独","越南老妇","酸面包","善举温暖","文化联结","定语从句"],
"读后续写：波士顿酸面包（2026辽宁沈阳一模）"),
Q(3,"写作·读后续写",25,
"（2026·辽宁鞍山·一模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nStudying abroad in Canada, I never thought that the small chopsticks would become a unique barrier in my cross-cultural adaptation.\nFor a Chinese student, using chopsticks to eat is the most natural thing. But here, every time I ate in the cafeteria and skillfully picked up food with chopsticks, the foreign classmates around me always cast curious and slightly confused looks, and from time to time, there were whispers: \"How do they do that?\" At first, I would smile and briefly explain how to use chopsticks to them. But as the number of times increased, the sense of strangeness brought about by cultural differences gradually made me feel uncomfortable. Even for a moment, I hesitated to switch to a knife and fork to eat in order to fit in.\nDuring a group dinner, everyone sat around the restaurant. I habitually reached out for chopsticks. Jack, who was in the same group, saw this and exclaimed excitedly: \"Hey, let's see your magic with chopsticks!\" As he spoke, he also picked up a pair of chopsticks and clumsily imitated. But before he could pick up anything, the chopsticks slipped from his hand. The other classmates laughed, and my face burned. I lowered my head to eat awkwardly, but my heart was in a mess. I realized that in their eyes, chopsticks were just a novel \"performance prop (道具)\", and I, as a \"foreigner\" using chopsticks, seemed to have become an object of observation.\nAfter that, when facing others' curiosity about chopsticks, I lost the initial enthusiasm to share and just casually smiled. I was afraid of this excessive attention, afraid that my cultural habits would become an \"outsider label\" in the eyes of others. I even began to deliberately reduce the number of times I used chopsticks in public, trying to make myself \"fit in\" with the local dining style.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nUntil one day, the school held an international cultural festival.\nI started to patiently explain how to hold chopsticks and what they symbolize.",
[],
"Until one day, the school held an international cultural festival. Each country's student union was required to set up a booth to showcase their own culture. Our Chinese student union decided to take chopsticks as the theme. At first, I was a little hesitant, but when I saw my classmates actively preparing, I was also infected by their enthusiasm. I thought, since chopsticks are an important part of Chinese culture, why not let more people know and understand them?\nI started to patiently explain how to hold chopsticks and what they symbolize. I told them that chopsticks represent the wisdom and philosophy of the Chinese people. They are not only a tool for eating, but also a cultural carrier. As I spoke, more and more people gathered around our booth. Some of them were curious, some were amazed, and some even tried to use chopsticks under my guidance. Looking at their serious expressions and the smiles on their faces, I felt a sense of pride and satisfaction. I realized that cultural differences are not a barrier, but a bridge. As long as we are willing to share and communicate, we can understand and respect each other's cultures.",
"参考范文核对+独立情节复核一致：文化节以筷子为主题犹豫后加入承段首/讲解筷子智慧哲理众人试用悟差异是桥梁收束，outsider label伏笔回收。",
C+["跨文化适应","筷子文化","国际文化节","文化自信","差异桥梁","原因状语从句"],
"读后续写：加拿大筷子（2026辽宁鞍山一模）"),
Q(4,"写作·读后续写",25,
"（2026·黑龙江大庆·一模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nC, a disappointing C, right at the top of the mid-term paper. Cs are absolutely unacceptable for me, because I won't be salutatorian (致辞学生) with a C.\nFrom first grade to high school, I had never made a C. In fact, only a handful of Bs had ever got into the mix of As on my report card. But I had hit a trouble in high school — geometry (几何). I truly couldn't \"see\" how those little triangles and squares fit together.\nFriends tried to help me and I spent hours every night, going over problems with other honor students. And then a mid-term came and I made another C.\nUntil the year I took geometry, I was in the running to be salutatorian to represent all the students to deliver the graduation speech. According to my mother, she had been pre-elected as her class salutatorian. Then, because of pneumonia (肺炎) and several weeks of missed classes, her grades fell. Though she didn't put much pressure on me, I was determined to realize that dream for her.\nAfter getting the C in geometry, I studied like I had never studied before. The last hope to raise my grade was the final exam. I would have to make an A in order to raise my overall average to a B. It was a long shot, but it was all I had left.\nI'll never forget taking that final exam. My hands were sweaty. I worked and reworked every problem. When I finally finished my paper, I believed that it was the best I could do. After school, I rushed to my geometry teacher's office. She had already graded the papers. I made a B — a strong, solid B. It was not enough to change my average. I would get a C in geometry on my report card and that was final. I was heartbroken because I knew not only would I lose salutatorian spot but also I had lost my last chance to realize my mother's dream.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nThe geometry teacher sensed my depression and offered to let me stay.\nAfter a long silence, the teacher said firmly, \"Then you should be proud.\"",
[],
"The geometry teacher sensed my depression and offered to let me stay. She pulled out my final exam paper from the stack and pointed to the problems I had solved correctly. \"Look at these,\" she said gently, \"You didn't just guess. You showed clear thinking in every step. I've seen how hard you've worked — staying after class, asking thoughtful questions, practicing even when it was frustrating. That effort matters more than a single letter grade.\" Her words made my eyes water. I had been so focused on the C that I forgot to see how far I'd come.\nAfter a long silence, the teacher said firmly, \"Then you should be proud.\" She leaned forward, her voice warm but serious. \"Salutatorian is an honor, but it doesn't define you. What defines you is that you didn't give up when things got hard. You faced a subject that challenged you and fought for every point. That resilience will take you further in life than any title ever could.\" As I left her office, the weight in my chest lifted. I still wished for a better grade, but for the first time, I didn't feel like a failure. I felt like someone who had tried — and that was enough.",
"参考范文核对+独立情节复核一致：老师指试卷正确处肯定努力承段首/荣誉不定义人坚韧更重要释怀收束，母亲致辞梦伏笔回收。",
C+["几何挫折","致辞学生","师生鼓励","坚韧品质","自我接纳","主语从句"],
"读后续写：几何C与骄傲（2026黑龙江大庆一模）"),
Q(5,"写作·读后续写",25,
"（2026·吉林·一模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nTom had lived in Chicago with his parents for as long as he could remember. The brick house with a maple tree in the yard, the corner cafe where he got chocolate milk every Saturday, and the old bookstore with a cat napping on the counter were all part of his world. He'd just finished his 8th-grade final exam when he ran home, backpack bouncing, ready to proudly tell about his math score.\nBut the moment he pushed open the door, the air felt different — boxes were piled up by the sofa, and his mom was folding his clothes into a suitcase. \"We're moving,\" she said softly, when Tom froze by the door. \"Back to Beijing, Grandpa's not well, and we need to be with him.\"\nTom's ears buzzed. He stared at the boxes, and thought of his soccer team, his best friend Jake who lived next door, the maple tree he'd carved his name into. \"But… this is home,\" he mumbled, throat tight. His dad put a hand on his shoulder. \"It'll be different, but it's our real home too — your grandma's dumplings, the streets I grew up on. You'll see.\"\nFor the next two weeks, Tom went through the days like a ghost. He hugged Jake goodbye, ran his fingers over the maple tree one last time, and didn't say a word on the long flight. When the plane landed in Beijing, the sun-baked air hit his face, warm and sweet with the smell of something he couldn't name. He followed his parents out of the airport, squinting (眯着眼看) at the bright sun, wondering what this \"real home\" would feel like.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nPara 1. Tom looked out of the taxi window, feeling Beijing's vitality (活力).\nPara 2. Family joy still lingering, Tom set off for his first day at school.",
[],
"Tom looked out of the taxi window, feeling Beijing's vitality. The streets hummed with life: vendors selling crispy pancakes, cyclists moving smoothly through crowds, and the soft sound of tea pouring from roadside stalls. Ancient alleys stood beside glass skyscrapers, and the scent of sweet flowers drifted nearby. When his mom pointed to the Forbidden City's golden roofs glinting in the sun, she squeezed his hand. As they reached the courtyard, the smell of grandma's dumplings wrapped around him, and a flicker of warmth mixed with his curiosity — maybe this city held more than he'd feared.\nFamily joy still lingering, Tom set off for his first day at school. His hands trembled as he entered the classroom, but a grinning boy waved him over. At lunch, classmates pressed dumplings into his bowl, laughing as he fumbled with chopsticks. By afternoon, when he joined a basketball game, the beat of the ball and shared laughter lightened his chest. For the first time, he thought: home isn't a place — it's the people who make you feel you belong.",
"参考范文核对+独立情节复核一致：出租车窗外北京活力故宫奶奶饺子承段首/开学被同学接纳悟家是归属感的人收束，芝加哥枫树与real home伏笔回收。",
C+["举家搬迁","芝加哥到北京","奶奶饺子","新学校友谊","家与归属","定语从句"],
"读后续写：Tom搬回北京（2026吉林一模）"),
Q(6,"写作·读后续写",25,
"（2026·吉林·一模）阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nAnyunna Phillips was a kindergarten teacher who taught in Atlanta. From the first week of the new semester, she noticed a quiet unease in her classroom. Many kids hid themselves under the books when called on, their little hands trembling even if they knew the answer. None seemed more withdrawn than Bob. The thin boy with curly hair would press himself into the corner of his desk during group activities, eyes fixed on his shoes, and when Miss Phillips tried to ask him a simple question, he'd mumble so softly she could hardly catch the words.\nDetermined to light a spark, Miss Phillips spent a weekend working out a plan. On Monday, the class opened their eyes wide when they saw a full-length mirror placed near the reading corner, its frame wrapped in glittery paper and covered with sticky notes: \"You're brave,\" \"Your voice matters,\" \"You're amazing just as you are.\" \"This is our Magic Mirror,\" she announced, clapping her hands. \"Every morning, we'll take turns looking at ourselves here and saying something good — something true.\"\nAt first, the mirror stayed mostly untouched. Kids looked at it shyly during breaks but ran away when Miss Phillips glanced over. Bob avoided it entirely, as if the glass might bite. So she started small: she stood in front of it herself, grinning, and said, \"I'm proud to be your teacher!\" Then she picked the boldest girl, Mia, to join her. Mia giggled, but when she met her own eyes in the mirror, she whispered, \"I'm smart.\" Miss Phillips gave her a thumbs up and big hug, which made her and other kids encouraged a lot.\n注意：1.续写词数应为150个左右；2.请按如下格式在答题卡的相应位置作答。\nPara 1. Slowly, the children began to change.\nPara 2. For Bob, Miss Phillips' efforts eventually paid off, too.",
[],
"Slowly, the children began to change. Each morning, an increasing number of kids would actively line up by the mirror. As they said uplifting things to their reflections, their once-hesitant voices gradually grew firm. Mia took on the role of a little \"cheerleader\", using a gentle push or a bright smile to encourage her classmates. Kids raised their hands more readily in class, eager to share their thoughts, and group activities were filled with more laughter and participation. Bob, though still quiet, would occasionally look up during discussions.\nFor Bob, Miss Phillips' efforts eventually paid off, too. Standing before the mirror, Bob took a deep breath and, in a clear and unwavering voice, said, \"I'm brave.\" After the shock wore off, cheers and applause erupted. Tears welled up in Miss Phillips' eyes as she hugged Bob tightly. From that day on, Bob completely changed. He joined group games, answered questions aloud, and even helped a struggling classmate. As Miss Phillips watched her students thrive, she knew that sowing the seeds of confidence would help them grow into fearless and kind-hearted souls.",
"参考范文核对+独立情节复核一致：孩子排队照镜声音渐坚Mia当啦啦队承段首/Bob镜前说I'm brave彻底改变播撒自信收束，魔法镜伏笔回收。",
C+["幼儿园教师","魔法镜","内向孩子","自信培养","师生情谊","时间状语从句"],
"读后续写：魔法镜与Bob（2026吉林一模）"),
]))
def seven(no,stem,opts,ans,analysis,tags,source):
    return Q(no,"七选五",2.5,stem,opts,ans,analysis,tags,source)
STEM1="阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\nHow to Deal with Impossible People\nMost people know someone who seems to make every situation a negative and unmanageable one. ___36___, as they likely don't see a problem with their behavior. Here are tips to help you navigate interactions with these people.\nAvoid getting defensive. Stay calm, and be aware that you will never win in an argument with impossible people — they are referred to as \"impossible\" for a reason. In their mind, you are the problem. ___37___. They've already decided that your opinion doesn't matter and your defence is a decorative evidence.\nAdjust your strategy. ___38___, so treat it like a game. Learn the impossible person's strategy, and develop counter strategies ahead of time. Eventually you'll find what works and what doesn't, plus you'll probably feel better as you realize you're three steps ahead, outwitting (智胜) them at every turn. Just remember your ultimate goal is to help free yourself mentally, not become the person's master.\n___39___. Impossible people offer valuable life experiences. After dealing with them, you will be able to get along with most other people more easily. Try to keep perspective, and realize that what may seem crazy to you may be another person's only way of coping. Try to view these interactions as a way to build strengths such as flexibility, grace, and tolerance.\nWatch out for picking up impossible people's characteristics. You tend to pick up on the behavior of those around you. For this reason, you could find yourself adopting the very characteristics that you dislike by accident. You may engage in the same illogical behavior in response to the impossible person. ___40___."
OPTS1=["A. Accept the situation","B. Consider what you can learn","C. Catch yourself when you start to do this","D. Sometimes you can't leave the situation","E. So nothing you say can convince them to see your side of the story","F. Pointing out that these people are difficult and demanding won't help","G. An impossible person is convinced that they have already made a mistake"]
STEM2="阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\nWhether you buy art for your home or admire it in galleries and museums, establishing your taste is a personal journey. There are countless commercial galleries, museums, and increasingly accessible platforms like social media. ___36___ Here are some tips from leading art collectors on how to develop your taste.\nOne of the surest ways to establish your artistic interests is to look at as much art as you can. Go to museum exhibitions and to galleries. Read art magazines. See an exhibition even if it is not a period you would ever take an interest in. You will learn to appreciate quality, and your eye will see what great art is. ___37___\nThe process of developing artistic taste involves multiple dimensions that go beyond simple visual appreciation. \"I sit with the piece and pay attention to how it settles in me—my throat, my stomach. ___38___\" said Shaokao Cheng, co-founder of a luxury design company. As he grew his personal collection, Cheng approached art not for its potential financial gain, but rather how it makes him feel.\n___39___ Getting to know them and their stories can expand your experience as a collector and enthusiast. Reaching out directly to the artists builds a personal connection to the piece, making the work feel not just seen, but understood.\nStudy the art market, but not too closely. ___40___ While understanding market dynamics can be helpful, the most rewarding aspects of art appreciation come from genuine personal connections with artworks and their creators."
OPTS2=["A. Artists are the lifeblood of the art world.","B. Then in time, you will find something that you love.","C. These provide a wealth of places to engage with art.","D. I always go to museums and galleries to see art exhibitions.","E. That physical response shows more than any trend ever could.","F. Market research is secondary to personal connection with artworks.","G. Online markets have overturned how people appreciate and buy art."]
PAPERS.append(dict(
file="2026-seven-choice4-english.json",pid="mock-2026-seven-choice4-english",
province="全国（七选五专项）",year=2026,grade="高三",duration=25,totalScore=25,
title="七选五4 10空：难相处的人FEDBC+艺术品味CBEAF（专题练05公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91417312.html",
note="夜雨聆风一模前专题练05阅读七选五之说明文解析版公开预览（共16页，公开展示前8页）入库2篇10空：2026届重庆名校联盟难相处的人答案FEDBC+2026届福州一模艺术品味答案CBEAF；典例2022新课标I真题不入明示。每空2.5分、满分25分、时长25分钟为专项推定明示。逐空独立作答与原答案一致。",
qs=[
seven(1,STEM1,OPTS1,"F","原答案核对+独立作答一致：空后as they don't see a problem，F项指出其难相处无用承上启下；G项already made a mistake与语境矛盾为干扰项照录明示。",V+["难相处的人","人际交往","段中衔接","因果逻辑","指代呼应","说明文结构"],"七选五难相处的人篇第36空（2026届重庆名校联盟第一次联考）"),
seven(2,STEM1,OPTS1,"E","原答案核对+独立作答一致：空前In their mind you are the problem，E项说什么都说服不了承接争论无果。",V+["难相处的人","避免防御","段中衔接","逻辑递进","观点立场","说明文结构"],"七选五难相处的人篇第37空（2026届重庆名校联盟第一次联考）"),
seven(3,STEM1,OPTS1,"D","原答案核对+独立作答一致：空后so treat it like a game，D项有时无法离开与下文构成因果。",V+["难相处的人","调整策略","段中衔接","因果逻辑","对策建议","说明文结构"],"七选五难相处的人篇第38空（2026届重庆名校联盟第一次联考）"),
seven(4,STEM1,OPTS1,"B","原答案核对+独立作答一致：空为段首祈使句小标题，B项考虑能学到什么总领下文宝贵经验。",V+["难相处的人","小标题句","段首主题句","祈使句标题","主旨概括","说明文结构"],"七选五难相处的人篇第39空（2026届重庆名校联盟第一次联考）"),
seven(5,STEM1,OPTS1,"C","原答案核对+独立作答一致：空前adopting characteristics you dislike，C项do this指代上文总结段尾。",V+["难相处的人","段尾总结","指代呼应","行为模仿","警示提醒","说明文结构"],"七选五难相处的人篇第40空（2026届重庆名校联盟第一次联考）"),
seven(6,STEM2,OPTS2,"C","原答案核对+独立作答一致：空前列举画廊博物馆社交媒体，C项These指代之总结接触艺术渠道。",V+["艺术品味","收藏建议","段中衔接","指代呼应","渠道列举","说明文结构"],"七选五艺术品味篇第36空（2026届福州高三一模）"),
seven(7,STEM2,OPTS2,"B","原答案核对+独立作答一致：空前学会欣赏品质辨别好艺术，B项久而久之找到所爱为自然结果。",V+["艺术品味","多看艺术","段尾衔接","时间递进","结果逻辑","说明文结构"],"七选五艺术品味篇第37空（2026届福州高三一模）"),
seven(8,STEM2,OPTS2,"E","原答案核对+独立作答一致：空前喉咙胃部身体反应，E项That physical response指代之胜过潮流。",V+["艺术品味","身体感受","段中衔接","指代呼应","引语衔接","说明文结构"],"七选五艺术品味篇第38空（2026届福州高三一模）"),
seven(9,STEM2,OPTS2,"A","原答案核对+独立作答一致：空后them指艺术家，A项艺术家是艺术界命脉段首点题。",V+["艺术品味","艺术家联结","段首主题句","指代呼应","主旨概括","说明文结构"],"七选五艺术品味篇第39空（2026届福州高三一模）"),
seven(10,STEM2,OPTS2,"F","原答案核对+独立作答一致：空前研究市场但别太深入，F项市场研究次于个人联结呼应下文。",V+["艺术品味","艺术市场","段中衔接","对比逻辑","个人联结","说明文结构"],"七选五艺术品味篇第40空（2026届福州高三一模）"),
]))
STEM3="阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\nSpending Time Outdoors Improves Health\nYou don't need extreme diets or painful workout routines to boost your well-being. Try research-backed rules developed by neuroscientist (神经学家) Rachel Hopman of Northeastern University to improve mental and physical health through time spent outdoors. ___36___\n●Get out in nature for 20 minutes. Research shows this is the sweet spot for lowering cortisol, your body's primary stress stimulator. Better yet, you don't need to sweat it out — just sit or walk in a natural setting, bathed in sunlight. However, Dr. Mary Hunter, lead author of the study, emphasizes the importance of disconnecting during these moments. ___37___ Think of it as a mini escape from artificial stuff, designed to reset your stress levels.\n●Aim for five hours a month in half-wild spaces such as state parks. ___38___ Finnish researchers agree, finding wilder settings, with their natural \"chaos,\" help form a sense of calm.\n●___39___ Longer exposure to wild landscapes activates alpha brain waves — those linked to deep thoughts, creativity and deep relaxation, Men's Health reported. Studies even show profound benefits for mental health: a four-day wilderness trip can reduce PTSD symptoms by 29 percent and stress by 21 percent. ___40___\nSo the next time you find yourself needing a \"reset,\" head outside for a quick lunchtime walk, or plan a weekend in the woods. Best of all, it's free, accessible and waiting just outside your door."
OPTS3=["A. Remember to listen to some relaxing music.","B. Its effects can even last for weeks afterward.","C. Bury yourself in nature for three days annually.","D. Avoid the use of social media, phone calls, and reading.","E. The approach can be more effective if parents are involved.","F. These environments provide heightened relaxation compared to city parks.","G. These methods emphasize small, manageable steps that can lead to big rewards."]
STEM4="阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\nAn internship provides students and graduates with valuable practical experience. Employers often place greater importance on a candidate's skills, motivation, and attitude than on their prior experience. ___36___ The first step to getting an internship is finding the right opportunities. Here are some effective ways to help you search for internships.\n___37___ Websites designed for job seekers typically include internship listings too. You can try platforms like Indeed and Monster. These sites also allow you to set a geographic location for your search, helping you find internships near you.\nAttending career fairs is another effective approach. Schools often host these events, offering various internships and a chance to make a personal impression and ask questions directly. ___38___ Don't forget to turn to your teachers or school staff for help. Teachers and professors often know about hidden internship opportunities.\n___39___ If you're in college, you can also reach out to administrators or staff in your major's department. It's best to approach a teacher you're familiar with and whose course content interests you.\nAn internship is not just something to put on your resume. ___40___ If you apply these methods effectively, you can obtain an internship that offers meaningful experience and a strong start to your professional journey."
OPTS4=["A. Ask staff about online internship links.","B. It is the first brick in your future career.","C. Many online resources can simplify your internship search.","D. Remember to bring your resume and present yourself confidently.","E. Finding an internship can be hard, but a good plan makes it easier.","F. Some might know about unadvertised posts or even need help themselves.","G. Social media platforms can also help you connect with industry professionals."]
PAPERS.append(dict(
file="2026-seven-choice5-english.json",pid="mock-2026-seven-choice5-english",
province="全国（七选五专项）",year=2026,grade="高三",duration=25,totalScore=25,
title="七选五5 10空：户外健康GDFCB+寻找实习ECDFB（专题练05公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91417312.html",
note="夜雨聆风一模前专题练05阅读七选五之说明文解析版公开预览（共16页，公开展示前8页）入库2篇10空：2026届大庆一模户外健康答案GDFCB+2026届绵阳一诊寻找实习答案ECDFB；同预览第5篇聊城韧性篇预览截断未收明示。每空2.5分、满分25分、时长25分钟为专项推定明示。逐空独立作答与原答案一致。",
qs=[
seven(1,STEM3,OPTS3,"G","原答案核对+独立作答一致：空前research-backed rules，G项These methods指代之点明小步大收益总起下文。",V+["户外健康","小标题结构","段尾总起","指代呼应","研究法则","说明文结构"],"七选五户外健康篇第36空（2026届大庆高三一模）"),
seven(2,STEM3,OPTS3,"D","原答案核对+独立作答一致：空前强调disconnecting，D项避免社交媒体电话阅读具体化断联。",V+["户外健康","断开联系","段中衔接","具体化阐释","祈使句","说明文结构"],"七选五户外健康篇第37空（2026届大庆高三一模）"),
seven(3,STEM3,OPTS3,"F","原答案核对+独立作答一致：空前half-wild spaces，F项These environments指代之比城市公园更放松。",V+["户外健康","半野外空间","段中衔接","指代呼应","对比逻辑","说明文结构"],"七选五户外健康篇第38空（2026届大庆高三一模）"),
seven(4,STEM3,OPTS3,"C","原答案核对+独立作答一致：空为小标题，C项每年沉浸自然三天与下文longer exposure及four-day呼应。",V+["户外健康","小标题句","段首主题句","祈使句标题","数字呼应","说明文结构"],"七选五户外健康篇第39空（2026届大庆高三一模）"),
seven(5,STEM3,OPTS3,"B","原答案核对+独立作答一致：空前四日荒野行降PTSD与压力，B项Its effects指代之效果持续数周。",V+["户外健康","心理健康","段尾补充","指代呼应","效果持续","说明文结构"],"七选五户外健康篇第40空（2026届大庆高三一模）"),
seven(6,STEM4,OPTS4,"E","原答案核对+独立作答一致：空后first step引出寻找方法，E项找实习难但好计划更易承上启下。",V+["寻找实习","职业规划","段中过渡","转折逻辑","总起下文","说明文结构"],"七选五寻找实习篇第36空（2026届绵阳高三一诊）"),
seven(7,STEM4,OPTS4,"C","原答案核对+独立作答一致：空后求职网站列实习，C项众多网络资源简化搜索段首概括。",V+["寻找实习","网络资源","段首主题句","主旨概括","平台列举","说明文结构"],"七选五寻找实习篇第37空（2026届绵阳高三一诊）"),
seven(8,STEM4,OPTS4,"D","原答案核对+独立作答一致：空前参加招聘会当面留印象，D项带简历自信展示针对性建议。",V+["寻找实习","招聘会","段中衔接","行动建议","祈使句","说明文结构"],"七选五寻找实习篇第38空（2026届绵阳高三一诊）"),
seven(9,STEM4,OPTS4,"F","原答案核对+独立作答一致：空前老师知隐藏机会空后联系院系人员，F项Some指代老师或知未公开岗位承上启下。",V+["寻找实习","教师帮助","段首衔接","指代呼应","隐藏机会","说明文结构"],"七选五寻找实习篇第39空（2026届绵阳高三一诊）"),
seven(10,STEM4,OPTS4,"B","原答案核对+独立作答一致：空前实习不只是简历一项，B项未来职业第一块基石递进收束。",V+["寻找实习","职业价值","段中递进","比喻句","总结收束","说明文结构"],"七选五寻找实习篇第40空（2026届绵阳高三一诊）"),
]))
PAPERS.append(dict(
file="2026-summary-hotspot2-english.json",pid="mock-2026-summary-hotspot2-english",
province="上海（概要写作专项）",year=2026,grade="高三",duration=30,totalScore=50,
title="概要写作热点2 2题：蓝蟹化害为宝+AI虚假记忆（带原文，专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432407.html",
note="夜雨聆风专题08概要写作15篇上海专用教师版公开预览（共29页，公开展示前10页）入库热点练习13蓝蟹+14AI虚假记忆2题带原文；高考典例1-3疑真题同源不收、热点4-11已在存量概要热点集、12灵活思维已在青浦卷、15广告音乐已在金山卷，查重剔除明示。参考概要逐题独立要点复核一致。每题25分、满分50分、时长30分钟为专项推定明示。",
qs=[
Q(1,"写作·概要写作",25,
"Directions: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\nCatania Turns the Tables on Blue Crabs\nIn a suburb of Catania on Sicily's east coast, smoke rises from street stalls grilling horse meat, while youngsters gather around counters selling seltz limone e sale — a soda drink with lemon and sea salt. Amid this lively scene, a family of ex-fishers, the Salamones, have opened La Fish, a seafood restaurant that dares to challenge local diet traditions. Alongside Sicily's classics like swordfish (剑鱼) and tuna, tonight's tasting menu features a surprising newcomer to the island's tables — the Atlantic blue crab.\nThese blue-clawed, olive-shelled crabs, originally from the western Atlantic Ocean, have become an ecological threat in the Mediterranean. Without natural enemies, they feed on young clams, destroying shellfish harvests and destroying Italy's reputation as one of the world's top clam producers. Their rapid spread has been linked to rising sea temperatures, which have made Sicilian waters increasingly welcoming to non-native species.\nWhat began as an environmental concern is gradually turning into a test of human adaptability. People in Sicily are responding in creative ways. One form of response comes from chef Mario Contadino, who celebrates the crab's sweet and delicate flavor. He serves it on sticky sushi rice with onions, bell peppers, garlic, tomatoes, celery, and edible (可食用的) flowers to appeal to hesitant locals. \"Catania people can be closed-minded,\" he admits, \"but that first bite does not lie.\" Another response comes from scientists. Marine biologist Francesco Tiralongo of the University of Catania argues that embracing such non-native species in local diets is \"a necessary response to climate change and ecological challenges.\"\nSocial acceptance is following slowly but steadily. In the fish market behind Piazza del Duomo, shopkeeper Rosario now sells 20 kilograms of blue crab a day, saying customers love its taste. Meanwhile, the Salamone family turns the outsider into opportunity: by presenting blue crab as a fancy food, they show that \"anything can be edible.\"",
[],
"In Sicily, the invasive Atlantic blue crab threatens local shellfish but has inspired creative responses. Chefs like Mario Contadino promote its culinary value, while scientists advocate its consumption as an adaptation to climate change. Gradually, locals are accepting it as a food source, transforming an ecological threat into a culinary opportunity.",
"参考概要核对+独立要点复核一致：入侵蓝蟹威胁贝类/厨师推广食用价值科学家倡气候适应/当地渐接受化威胁为美食机会三要点全覆盖，原文齐全；含while对比与现在分词状语。",
S+["概要写作","说明文","入侵物种","大西洋蓝蟹","气候适应","化害为宝"],
"概要写作：Catania Turns the Tables on Blue Crabs（专题08热点练习13）"),
Q(2,"写作·概要写作",25,
"Directions: Read the following passage. Summarize in no more than 60 words the main idea of the passage and how it is illustrated. Use your own words as far as possible.\nIs artificial intelligence giving us false memories?\nYou may have seen videos spreading online of some celebrities doing strange things — for example, making funny faces. You may also have seen videos of them joining in lively dances at a celebration. The thing is, one of these things really happened and the other is created by artificial intelligence (AI). You might remember both, but can you remember which is which?\nIn psychology, a 'source monitoring framework' describes the processes involved in identifying where our memories came from. The framework records the source of a memory as one piece of information. It gets embedded into the memory alongside other aspects of what we experienced. The 'label' that states where the memory came from can easily fade though, even while other aspects of the memory persist. Thus, AI-generated videos risk mixing up with real events in our minds — a problem that could worsen as AI video improves.\nThis separation between a memory's content and its source happens all the time. How often do you recognise an actor's face on-screen, but can't recall what other films or TV shows you've seen them in? These same memory failures help explain how easy it is to form 'false memories', as shown by the research of Prof Elizabeth Loftus. She observed that when certain ideas are suggested to us, we make them up in our own minds, but later on forget where the ideas initially came from. They can then be easily mistaken for events that actually happened to us.\nBased on Loftus's findings, it seems likely that AI will be able to plant many false memories in our minds, especially if we consume the artificial content in a similar setting to where we consume real news. As such, we need to discuss how to label AI-generated content to make it easier to remember it's not real.",
[],
"Artificial intelligence is blurring the line between real and fake memories, especially in videos. According to psychology's \"source monitoring framework,\" memory sources fade over time, making AI-generated content easily confused with real experiences. Professor Loftus's research shows that people often forget the origin of ideas, leading to false memories. Therefore, clear labeling of AI content is necessary to help distinguish reality from fabrication.",
"参考概要核对+独立要点复核一致：AI模糊真假记忆/来源监测框架来源标签易褪/Loftus研究忘观念来源致虚假记忆/须清晰标注AI内容四要点全覆盖，原文齐全。",
S+["概要写作","说明文","人工智能","虚假记忆","来源监测","内容标注"],
"概要写作：Is AI Giving Us False Memories（专题08热点练习14）"),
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
        idx['batch']=("v9.74 Lane A（2026-12-12，分支v974-mock-eng，基线01539ee）英语扩库新增6套/39题："
          "全国一模应用文11（征文x5/标语演讲/倡议x2/邀请/发言x2）"
          "+黑吉辽蒙读后续写6（Love猫/酸面包/筷子/几何C/Tom北京/魔法镜）"
          "+七选五20空（难相处的人/艺术品味/户外健康/寻找实习）"
          "+概要写作2（蓝蟹/AI虚假记忆带原文）；存量重复与高考典例疑真题、截断篇跳过明示，"
          "完形语法超配额未收，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.74 Lane A英语：征文+5、演讲发言+3、倡议书+2、邀请信+1、读后续写+6、七选五+20、概要写作+2（带原文）；跳过明示：各专题预览未展示页不入、91432031存量已入题与青岛劳动重复及青州书法近重复不收、91432407高考典例1-3疑真题同源不收且热点4-12/15存量不收、91417312典例2022真题与聊城韧性截断不收、91433660长春赤峰白山等后段本批未收、完形语法超配额未收、听力无录音稿不收。")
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
if __name__=='__main__': main()
