#!/usr/bin/env python3
"""v9.79 Lane A 英语扩库 基线184c2c6 620套/9521题(英语写作428/800)。
新增6套67题:潍坊一模阅读15/七选五5+写作1(读后续写Reba娃娃,应用文存量已收);
濮阳一模阅读15/七选五5+写作2(教孩子做饭投稿+读后续写Leo救狗,源页无答案自制);
丰台二模阅读14/七选五5+写作5(阅读表达Hou Lei4+网络安全回信1)。
来源:高考直通车公开页三整卷(潍坊/丰台含参考答案,濮阳仅试题)。
跳过明示:三整卷听力(优先写作阅读七选五,潍坊虽附录音稿本批不收)/完形/语法填空超配额不收;
大湾区3月联考应用文存量已收不重复。双验:潍坊/丰台逐题独立作答与原答案一致;
濮阳无原答案,逐题自制参考答案并复核。源页OCR瑕疵规范化明示:潍坊33题选项C误标B、
答案32-35 BARA中R为B之误、七选五G项ali补全alive、A篇equity句残缺按上下文规范化;
丰台D篇重复句去重、42题参考答案表述按原文更正。题意答案不变。"""
import json,os,collections,glob
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,analysis=analysis,tags=tags,source=source)
def rq(no,passage,ques,opts,ans,ana,tags,src,score=2.5,selfmade=False):
    pre="自制参考答案+独立复核一致：" if selfmade else "原答案核对+独立作答一致："
    return Q(no,"阅读理解",score,passage+f"\n{no}. {ques}",opts,ans,pre+ana,["阅读理解"]+tags,src+f"阅读第{no}题")
def sq(no,passage,opts,ans,ana,tags,src,score=2.5,selfmade=False):
    pre="自制参考答案+独立复核一致：" if selfmade else "原答案核对+独立作答一致："
    return Q(no,"阅读理解七选五",score,passage+f"\n{no}. （选出能填入第{no}空的最佳选项）",opts,ans,
      pre+ana,["阅读理解","七选五","语篇结构","逻辑衔接"]+tags,src+f"七选五第{no}题")
def wq(no,stem,ans,ana,tags,src,score=15,selfmade=False):
    pre="自制参考范文+独立要点复核一致：" if selfmade else "参考范文核对+独立要点复核一致："
    return Q(no,"写作·应用文",score,stem,[],ans,pre+ana,["应用文写作","书面表达","应用文"]+tags,src)
def cq(no,stem,ans,ana,tags,src,selfmade=False):
    pre="自制参考续写+独立情节复核一致：" if selfmade else "参考续写核对+独立情节复核一致："
    return Q(no,"写作·读后续写",25,stem,[],ans,pre+ana,["读后续写","书面表达","记叙文续写"]+tags,src)

# ---------- 1 潍坊阅读+七选五 ----------
WF="潍坊一模"
WFA="""College Board's Advanced Placement Program (AP) enables willing and academically prepared students in high school to pursue college-level studies—with the opportunity to earn college credit, advanced placement, or both—before applying to college.
Through AP courses in 38 subjects, each ending in a challenging exam, students learn to think critically, construct solid arguments, and see many sides of an issue—skills that prepare them for college and beyond. Students who score a 3 or higher on an AP Exam typically experience greater academic success in college and are more likely to earn a college degree.
Enrolling Students: Equity (公平) and Access
Equitable access is a guiding principle for AP programs. All students should have access to academically challenging courses before they enroll in AP classes, which can prepare them for AP courses.
How AP Exams Are Scored
While multiple-choice questions are scored by machine, the five-response questions and through-course performance assessments are scored by thousands of college professors and expert AP teachers. They are thoroughly trained, and their work is monitored for fairness and consistency. In each subject, a highly respected college member serves as Chief Consultant to maintain the accuracy of the scoring standards.
Scores on the free-response questions and performance assessments are weighted and combined with the results of the computer-scored multiple-choice questions, and this raw score is translated into an overall AP score on a 1-5 scale.
The Validity of AP Scores
AP Score | Credit Recommendation | College Grade Equivalent (对等)
5 | Extremely well qualified | A
4 | Well qualified | A-, B+, B
3 | Qualified | B-, C+, C
2 | Possibly qualified | n/a (not available)
1 | No recommendation | n/a (not available)
How to Apply
Visit http://collegeboard.org/apreading for qualification requirements and to start the application process."""
WFB="""Andrew Diggs worked as a member of a joint search and rescue team to help find people missing in the flood of the Guadalupe River. While he was searching, he came across an old wooden paddle (船桨) with markings that gave him pause: the year 1962, Greek letters.
It was just another personal item lost among the ruins. But the more he looked at it, the more it felt like a message—someone, somewhere, had loved this object deeply enough to hold onto it for 60 years. That meant something. And after everything that had already been taken by the flood, it was a 1-of-1 piece of memorial lost in the chaos. He knew he couldn't let this be one more thing lost to time. He made it his mission to find its owner.
That mission led him to Tom Schulze, who had given the paddle to his wife when they went to a University of Texas Formal Dance in 1962. It had been hanging in his daughter's house more than 3 miles from where it was found—but the house was heavily damaged in the flood.
When reunited with the paddle, Tom called it a bright spot in a time of loss and suffering. To him, it wasn't just wood and paint. It was family. History. Resilience (韧性). Tom expressed his gratitude to Diggs and a promise that he would never clean it up and would do something to preserve it as a reminder of that night of disaster.
Diggs had never been very emotional about material things but a minimalist, who believed memories live in heart. That has changed, though. The stories behind the paddle made him realize it was a physical thing that could remind people of so many good times. He had seen so many small things that he previously would have considered insignificant, but now he can see what they mean to people."""
WFC="""In our fast-paced, stressful lives, we're often turning to social media, online shopping, or gaming to escape daily pressures. However, the experience can often be the opposite, leaving us more exhausted. This begs the question: do we scroll because we're stressed, or are we stressed because we scroll?
To better understand the subtle (微妙的) relationship of stress and internet use, particularly how specific online behaviors influence stress levels, Belal's team, from Finland's Aalto University, conducted one of the first studies. They recorded real-world internet usage through tracking software installed on participants' devices. Combined with a large sample size and a lengthy observation period, the findings offer especially valuable insight into how online habits tie in with stress.
The study, published in the Journal of Medical Internet Research, collected internet usage data from around 1,500 adults over a seven-month period, comprising nearly 47 million web visits and 14 million app sessions. When compared with participants' self-reported stress levels from questionnaires, researchers found a strong link between internet use and increased stress, particularly among those who already experienced daily stress. Women consistently reported higher stress levels than men, while stress tended to decrease with age and wealth. Not all online activities were equal, though. The study found that extended time spent on social media, online shopping, and gaming platforms was associated with higher stress levels compared to activities like checking emails or reading the news.
There are always concerns over internet life, especially increasing social media engagement, and some countries, such as Australia, banned social media for anyone under 16. The researchers hope that by gathering more detailed information about people's internet habits, they can eventually develop concrete recommendations and tools that support healthier, more regulated online engagement. Juhi Kulshrestha, assistant professor at the Department of Computer Science, cautions against oversimplified solutions. She believes that blanket bans on internet use may overlook the emotional support certain online spaces provide. And it's really crucial to study these issues further so the chicken and egg problem can be solved.
The research team plans to explore how different types of news—political, entertainment, or sports coverage—affect stress, helping further clarify the internet's complex role in mental health."""
WFD="""For most, the sound of rain hitting rooftops is just noise, and the droplets are simply water to be channeled away. However, a team of researchers at UNIST, led by Young-Bin Park, has found a way to turn the energy of falling raindrops into a power source.
To capture energy, the researchers turned to carbon fiber-reinforced polymer (聚合物), known as CFRP, which can both stand the natural elements and move electricity. It is incredibly lightweight, yet stronger than many metals. Using it as the foundation for their droplet-based electricity generator, or DEG, they created a device called the S-FRP-DEG.
Falling through the atmosphere, each raindrop typically carries a positive charge. The surface of the S-FRP-DEG, however, is engineered to be negatively charged. When a raindrop hits it, a transfer of charges occurs. To make this process efficient, they applied a lotus-leaf inspired coating to the device. As a droplet strikes, it spreads out and rolls away instantly. This quick motion is what drives an electric current through the carbon fibers. This way, the mechanical energy of the falling rain is translated into electricity.
Through laboratory tests, the researchers found that a single raindrop—measuring roughly 92 microliters in volume—was capable of generating a surprising 60 volts of electricity. They proved its scalability by connecting four of these generator units in series, whose combined power can briefly illuminate 144 LED lights. When testing it on real-world rooftops, they discovered the S-FRP-DEG could act as a sensor to autonomously distinguish between a drizzle and a storm. When a storm hits, these signals can be used to automatically activate drainage pumps (排水泵) without needing any external electricity or batteries.
Park suggests that this technology could one day be integrated into mobility systems. Imagine a car or a plane that harvests energy from the rain it passes through. By turning rain into a source of power, this research provides a sustainable, and autonomous way to protect our cities and keep our technology running, even in the middle of a storm."""
WF7="""From posters to newspaper articles to presidential speeches, inspirational quotes are everywhere. __36__ Perhaps some have been wrongly attributed (归因) over time, but others are just fake.
There's an often-shared internet meme (网络梗) that says: "The problem with quotes found on the internet is that they are often not true—Abraham Lincoln." Of course, Lincoln didn't say this! This internet meme perfectly illustrates the problem, but misattributed quotes are not a digital-age invention.
__37__ For example, in 1919, American author Mark Twain who had died in 1910 was quoted as saying: "A lie will fly around the whole world while the truth is getting its boots on." It's a nice quote. But Garson O'Toole who investigates the origins of quotes on Quote Investigator believes Mark Twain never said such a thing. The quote is probably based on something the English-Irish writer Jonathan Swift wrote in 1710: "Falsehood flies, and the Truth comes limping after it." This changed over time, and somehow got attributed to Twain.
People like to attribute quotes to famous people because the name gives authority to the statement. That's why you might see quotes attributed to people like Albert Einstein, Marilyn Monroe or Winston Churchill. __38__
The internet has just made these quotes spread faster and farther. __39__ But others are used to mean harm, perhaps to give the impression that a hurtful idea has been supported by a respected person—making it feel more acceptable to agree with.
So how can we spot these fake quotes? It's not always easy, say experts, because some have been attributed wrongly by thousands of websites and publications, including reputable ones. As with fake news, doing a bit of research is a good idea if you want to make sure you're using an accurate quote. __40__"""
WF7O=["A. Some are shared quite harmlessly.","B. Therefore, never coin your own quote.","C. But there's just one problem: many are incorrect.","D. And Quote Investigator isn't a bad place to start.","E. It was not Lincoln but Mark Twain who said that.","F. The history of untrue quotes is far older than the internet.","G. They were even having quotes misattributed to them while alive."]
PAPERS.append(dict(
file="2026-weifang-reading-seven-english.json",pid="mock-2026-weifang-reading-seven-english",
province="山东潍坊（一模）",year=2026,grade="高三",duration=50,totalScore=50,
title="潍坊一模英语阅读15题+七选五5题：AP课程/洪水船桨/刷屏压力/雨滴发电/假名言",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/dwA49xGM",
note="潍坊一模阅读15题+七选五5题入库（每题2.5分，满分50分时长50分钟为专项推定明示）。原答案逐题独立作答核对一致（21-35 DBC DBCD DCAC BABA，36-40 CFGAD；源页答案32-35误印BARA中R按独立复算更正为B，33题选项C误标B已规范化，七选五G项ali补全alive，A篇equity句残缺按上下文规范化）。听力/完形/语法填空超配额不收。",
qs=[
rq(21,WFA,"What can students gain by taking AP courses?",["A. Entry to college.","B. A college degree.","C. Teaching competence.","D. Higher-order thinking skills."],"D","学批判思考、构建论证、多角度看问题，属高阶思维技能。",["细节理解","应用文","AP课程","批判性思维","大学先修"],WF),
rq(22,WFA,"What is a Chief Consultant responsible for?",["A. Training AP teachers.","B. Guaranteeing scoring quality.","C. Assessing student performance.","D. Grading multiple-choice sections."],"B","首席顾问维护评分标准的准确性，即保障评分质量。",["细节理解","应用文","AP评分","首席顾问","评分标准"],WF),
rq(23,WFA,"What is the minimum AP score for college grade equivalent?",["A. 1.","B. 2.","C. 3.","D. 4."],"C","表格显示3分对应B-/C+/C，2分以下无对等成绩。",["细节理解","应用文","AP分数","表格信息","学分对等"],WF),
rq(24,WFB,"What did Diggs do with the paddle?",["A. He removed its markings.","B. He kept it for himself.","C. He donated it to the museum.","D. He returned it to its owner."],"D","他立志找到主人，最终物归Tom Schulze。",["细节理解","记叙文","洪水救援","船桨寻主","物归原主"],WF),
rq(25,WFB,"Why did Tom decide to keep the paddle as it was?",["A. To preserve its paint.","B. To keep it as a witness.","C. To repair it for later use.","D. To maintain its commercial value."],"B","不清洗、保存下来作为那晚灾难的提醒，即见证。",["推理判断","记叙文","家庭记忆","韧性","纪念物"],WF),
rq(26,WFB,"What has changed for Diggs?",["A. His ambition for the future.","B. His daily routine of work.","C. His attitude to physical things.","D. His appreciation of life meaning."],"C","从极简主义到认识到实物承载美好时光，对实物态度转变。",["推理判断","记叙文","极简主义","态度转变","实物记忆"],WF),
rq(27,WFB,"What is the best title for the passage?",["A. A Narrow Escape","B. A Huge Disaster","C. A Flood Rescue Mission","D. A Rediscovered Treasure"],"D","失而复得的船桨承载家庭与历史，Rediscovered Treasure最贴切。",["标题归纳","记叙文","失而复得","船桨","主旨大意"],WF),
rq(28,WFC,"Why did Belal's team conduct their research?",["A. To compare job-related stress levels.","B. To prove why internet use results in stress.","C. To create apps to help lower stress in adults.","D. To study how stress interacts with internet use."],"D","研究压力与网络使用的微妙关系及具体行为的影响。",["细节理解","说明文","网络使用","压力研究","研究目的"],WF),
rq(29,WFC,"What is a feature of the research method?",["A. Focusing on a specific age group.","B. Conducting nationwide online interviews.","C. Collecting large-scale real data over time.","D. Using lab experiments to measure stress levels."],"C","1500名成人七个月真实上网数据，大样本长周期。",["细节理解","说明文","研究方法","大数据","追踪软件"],WF),
rq(30,WFC,"Which online activity likely causes the least stress according to the research?",["A. Checking emails.","B. Shopping.","C. Playing games.","D. Chatting."],"A","社媒购物游戏压力更高，查邮件看新闻相对较低。",["细节理解","说明文","社交媒体","压力对比","查邮件"],WF),
rq(31,WFC,"What does Juhi warn against?",["A. Judging a book by its cover.","B. Sacrificing tomorrow for today.","C. Painting everything with the same brush.","D. Counting your chickens before they hatch."],"C","警告勿用一刀切禁令，即一概而论。",["推理判断","说明文","一刀切禁令","习语理解","社交媒体监管"],WF),
rq(32,WFD,"Why did the researchers choose CFRP to capture energy?",["A. It is light and cost-effective.","B. It is durable and conductive.","C. It is sustainable and heat-absorbing.","D. It is stretchable and environmental-friendly."],"B","CFRP既能耐受自然环境又能导电。",["细节理解","说明文","雨滴发电","碳纤维","导电耐久"],WF),
rq(33,WFD,"What is paragraph 3 mainly about?",["A. The working principle.","B. The design inspiration.","C. The surface engineering.","D. The functional instructions."],"A","第三段讲电荷转移与电流产生的工作原理。",["段落大意","说明文","发电原理","电荷转移","荷叶涂层"],WF),
rq(34,WFD,"How can the device help fight floods?",["A. It can collect falling rainwater.","B. It can be a self-powered rain sensor.","C. It can be an automatic drainage system.","D. It can transport electricity to the LED lights."],"B","可自主区分毛毛雨与暴雨并激活排水泵，是自供能雨量传感器。",["细节理解","说明文","防洪","自供能传感器","排水泵"],WF),
rq(35,WFD,"What is Park's suggestion about the invention?",["A. Apply it to vehicles.","B. Make cities free of storms.","C. Improve road facilities.","D. Update self-driving system."],"A","建议整合进交通系统，如汽车飞机收集雨水能量。",["细节理解","说明文","应用前景","交通系统","可持续能源"],WF),
sq(36,WF7,WF7O,"C","励志名言无处不在，但许多并不正确，转折引出下文。",["假名言","转折衔接","名言归因"],WF),
sq(37,WF7,WF7O,"F","误引名言远早于互联网，下举1919年马克·吐温例。",["假名言","历史溯源","举例衔接"],WF),
sq(38,WF7,WF7O,"G","名人甚至在世时就被误引名言，承接名人权威。",["假名言","名人权威","递进衔接"],WF),
sq(39,WF7,WF7O,"A","有些假名言无害分享，与下文有害使用对照。",["假名言","网络传播","对照衔接"],WF),
sq(40,WF7,WF7O,"D","查证名言可从Quote Investigator开始，收束建议。",["假名言","查证方法","总结衔接"],WF),
]))

# ---------- 2 潍坊写作 ----------
PAPERS.append(dict(
file="2026-weifang-writing-english.json",pid="mock-2026-weifang-writing-english",
province="山东潍坊（一模）",year=2026,grade="高三",duration=25,totalScore=25,
title="潍坊一模英语写作1题：读后续写Reba的娃娃（应用文存量已收）",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/dwA49xGM",
note="潍坊一模写作1题入库：读后续写妈妈手缝娃娃衣（25分，原文与段首句齐全），满分25分时长25分钟为专项推定明示。应用文Small Moves投稿存量专题已收（2026-shandong-writing-b第4题）不重复。范文独立情节复核一致（续写范文源页个别拼写按上下文规范化）。",
qs=[
cq(67,"""阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整短文。
"Did you bring your doll?" my friend Reba greeted me at the door. I showed her the bag I was hiding behind my back and followed her to her bedroom—all to herself, unlike the one I shared with my sister. But envy struck when I saw the newest doll on her shelf with a stylish wardrobe (全套服装). To me, Reba was the luckiest girl. Yet I wanted to level the playing field with one of the birthday presents I was expecting.
Settled on the floor, I presented my hand-me-down doll—a figure with unbending legs, dated hair, faded fabrics, and mismatched shoes. Meanwhile, everything about Reba's doll, from its silky hair to cool sunglasses, said young and free. With a click, Reba folded its knees, settled it behind the wheel of its tiny convertible (敞篷车) car and rolled it away with a goodbye wave to mine.
As night fell, it was time to head home. We parted with a promise to compare our dolls another day. I knew a convertible was a fantasy, so my birthday wish was simple: a genuine, store-bought fashion set for my doll, anything brand new. My parents always did the best they could for my sisters and me, and I knew my mom would take my request to heart.
Finally, the big day arrived. Mom offered her gift—a humble shoebox. I lifted the top carefully. The shoebox was full to the top, but as I pulled out the top piece, my heart sank. It wasn't a store-bought set. I knew that fabric—it was from my own outgrown clothes.
"Brand-new and never been worn by a doll!" Mom said. "I made these outfits just for you!" She was so proud of her accomplishment. I swallowed my disappointment and ran over to hug her. She must have been secretly working at her sewing machine for weeks, carefully cutting out patterns, choosing fabrics, adding tiny details with her needle and thread and an abundance of patience. All so my doll could look her best. But they were not what I had desired, after all.
注意：1. 续写词数应为150左右；2. 请按如下格式在答题卡的相应位置作答。
Reba invited me over to play a few days later.
"Lucky you!" Reba said, her eyes shining with envy.""",
"Reba invited me over to play a few days later. I put my shoebox under my arm, knocked on the door and prepared to be envious. \"Look! I got three fashion packs!\" she announced, spreading them on the bed. And I hesitantly opened my shoebox. Reba peered in, then carefully lined up a couple of my outfits beside hers. \"They're... not store-bought,\" I said quickly before she could point it out. \"My mom made them.\" Reba grew quiet, studying each piece, holding some up to the light. Her curiosity slowly melted into a different expression—one I recognized deeply, because I'd worn it myself not long before.\n\"Lucky you!\" Reba said, her eyes shining with envy. She gently took one of them, her fingers tracing the fine needlework. \"May I?\" she whispered, holding it up to her doll. \"Look,\" she breathed. \"It fits perfectly.\" She then tried each piece on her own doll. \"Fashion packs are common,\" she whispered, \"but your shoebox holds stories.\" Reba's words struck me deeply: her envy wasn't for the items but for the love and patience woven into them by mom's hands. At that moment, the old hand-me-down doll, dressed in love's vocabulary, was beyond compare. And I finally felt I was the luckiest girl in the world.",
"第一段带鞋盒赴约、Reba细看手缝衣由好奇转羡慕；第二段点明羡慕的是母爱与耐心，段首句衔接与主题升华一致；含holding现在分词与not...but结构。",
["母爱","手缝娃娃衣","羡慕转变","情节衔接","主题升华"],"读后续写：Reba的娃娃（2026潍坊一模）"),
]))

# ---------- 3 濮阳阅读+七选五（源页无答案，自制） ----------
PY="濮阳一模"
PYA="""Multisport Races in 2026
The Island Ultra San Miguel de Cozumel, Quintana Roo, Mexico 26 April (Sunday)
The Ultraman Distance Triathlon (三项赛) on the tropical island of Cozumel, Mexico offers an extraordinary challenge for endurance (耐力) athletes seeking to push their limits. Swim in the clear waters of the Caribbean Sea, cycle through Cozumel's jungle roads, and run past breathtaking coastal attractions. The event includes a warm welcome breakfast, digital timing, and a comprehensive athlete kit to ensure you're prepared for the journey ahead. After the race, unwind with sunset live music and enjoy refreshing wine in a perfect tropical setting.
ATW Dorney Triathlon
Dorney Lake, United Kingdom
02 May (Saturday)
Test your endurance at a renowned venue featuring clear open water and fast, flat terrain (地势), where you can compete in either triathlon or aquabike formats. The clear swim, rapid bike, and running routes are perfect for athletes targeting chip-timed Personal Bests or seeking the focus of a closed-course race. For multisport athletes who prefer to focus on the swim and bike, the aquabike format is offered.
Rumpus in Bumpass Triathlon Festival
Bumpass, VA, United States
18 April (Saturday)
The Rumpus in Bumpass Triathlon is held at Pleasants Landing Marina on Lake Anna, featuring a swim course in the southeastern part of the lake, where water temperatures are typically warmer than the rest of the lake. Participants can enjoy scenic views of Lake Anna and the Blue Ridge Mountains. The triathlon offers an inclusive atmosphere suitable for both experienced triathletes and newcomers.
TriTour Deltebre Triathlon
Deltebre, Catalonia, Spain
11-12 April (Saturday-Sunday)
Athletes benefit from a downstream swim in the Ebro River, a flat and fast cycling course, and a run on even terrain, ensuring speed, excitement, and great racing conditions. With five race formats available throughout the weekend, triathletes of all levels can find their perfect challenge."""
PYB="""Farmers and ranchers (牧场主) across the country gathered at CattleCon to recognize leadership and advocacy within the beef industry, and this year that spotlight landed on Oklahoma producer Connie Tabor of Agra, named the 2026 American National CattleWomen CattleWoman of the Year. Speaking with senior farm and ranch broadcaster Ron Hays, Tabor reflected on both her family's operation and her passion for agriculture.
Tabor and her husband run a diversified business. She described how that diversification evolved into a direct-to-consumer model built around Oklahoma Certified Beef. "I got my certification and started selling the beef just from home," she said, noting that the effort has grown a loyal customer base. Their beef has even reached high-profile tables, as she proudly shared, "We were the first ones to have our Oklahoma Certified Beef put in the governor's mansion (官邸), being served there."
Tabor also explained that her involvement with Oklahoma CattleWomen and American National CattleWomen grew from a desire to communicate with consumers. After moving back to Oklahoma in 2014, she said she recognized there was a great need to tell the beef story. She emphasized how much she enjoys working with consumers at both the state and national levels.
From serving as Oklahoma CattleWomen president to holding national committee roles, Tabor said the organization helps people "find their voice" through promotion and education. At home, she continues that mission through her on-ranch beef sales, where customers see cattle up close. "That's the fun part," she said, explaining how families visit her ranch and learn firsthand where beef comes from—an experience she believes builds trust and appreciation for the industry she proudly represents.
Mentorship (指导) and youth development have been central to her leadership philosophy. "Being a mentor to the young kids, giving them the opportunities to learn more about the industry," she said, "is critical, because having knowledge on all aspects of the industry really helps them, whether they return to the family farm or pursue another path." """
PYC="""Decades after commercial whaling nearly drove them to extinction, a feeding behavior known as bubble (气泡) netting is helping humpback whales in Canada recover, a study has found. In the Kitimat Fjord System in northern British Columbia, humpback whale counts have been growing at a rate of 6 to 8 percent per year.
There, groups of up to sixteen humpbacks can now be spotted bubble netting as a team. Some of them swim in circles while blowing air through their blowholes, others vocalize (发声). Below the water's surface, groups of fish get trapped in rings of bubbles, making it easy for the whales to catch them.
Bubble netting had already been well-documented in Alaska by the time scientists started tracking it at the Kitimat Fjords in 2005, in collaboration with the Gitga'at First Nation people, who continuously survey the population.
Sightings of bubble netting have increased steadily, and peaked when a heat wave struck the northern Pacific from 2014 to 2016. As the number of fish became smaller, the tactic proved practical—through it, whales accessed more kinds of food than they would have through hunting for it alone.
Using nearly 7,500 photographs, the researchers built a map of the whales' social interactions. The results suggest that certain key individuals within the group taught the others how to bubble net. "Feeding strategies like bubble netting help whales adapt to a changing environment. If a boat strikes and kills one whale that can teach bubble netting, the whole population becomes less adaptable. This is why locations like the Kitimat Fjord System, where whales learn to feed from others, need to be targeted for conservation," says Éadin O'Mahony, a marine mammal ecologist.
"The Gitga'at people have kept the ecosystem that the whales are a part of in balance for thousands of years," says coauthor Nicole Robinson, a member of the Gitga'at First Nation. The core of their knowledge is to recognize shifts in food sources to harvest them sustainably. Ultimately, it comes down to one value. "In my language, we call it loomsk: respect," Robinson says. "Respect for our lands, waters, elders, and children." """
PYD="""If you're the parent of a child or teenager, you may want to learn about social psychologist Jonathan Haidt, or at the very least his wildly influential book, The Anxious Generation.
In sum, the book argues that the rise of smartphones and social media over the past decade and a half has rewired the brains of young people, leading to a mental health crisis. Haidt's arguments and approach have been challenged by critics (批评者), many of whom point out that his work doesn't refer to the many other potential factors at play affecting mental health. Yet, The Anxious Generation has undeniably had a significant impact. Haidt is leading a movement, which we have already seen translate into legislation (立法) in many states around the U.S. limiting the use of phones in schools.
As the parent of a 10-year-old and a 14-year-old, I can say that not a week has gone by in nearly a decade that the use of certain forms of technology and their applications (iPhones, Chromebooks and tablets; video games, social media and YouTube) hasn't led to some form of argument or disagreement. It's not that these technologies are all bad, but their addictive design, and the lack of cultural norms and especially regulations around such devices, have shaped people's use of them in often damaging and destructive ways. Endless elements of day-to-day life, including learning and socialization especially for young people, have been negatively impacted.
While it is often exciting to have the world at your fingertips—my teenager has learned how to handmake pasta with the help of online videos, and I have happily spent precious hours online watching interviews of some of my favorite writers—it's hard to deny the increasing losses when real-life trial-and-error gives way to passive viewing. For many, the balance is clearly off.
What seems especially amazing about The Anxious Generation is that it can get people thinking more critically about the products that shape their everyday lives. The book feels like an important antidote (良方) to the daily pull and messaging of the online world."""
PY7="""For many people, art is healing (治愈). __36__ Every aspect of the creative process becomes an instrument for communicating one's emotional landscape. Somatic art is doing just that by allowing creators to share their artwork and move through emotions that can feel "stuck" in the body.
Somatic art invites you to move, let go, and put your energy into projects without thinking about the outcome. This form of therapy (疗法) combines art therapy with somatic therapy, which works with the connection between the mind and body to help you heal.
__37__ "It often looks simple: scribbling (涂鸦), painting, or making on large paper, sometimes on the floor or wall, sometimes using broad movements rather than precise detail," says Chloe Bean, a therapist.
Somatic art has a variety of benefits. By paying attention to sensations in your body, somatic art allows you to notice and let go of stored emotional tension. It can also help heal since you can process buried emotions in a gentle and safe way. Additionally, somatic art is empowering. __38__ By getting in touch with your body and creativity, you learn more about who you are.
To try somatic art, first gather your supplies. Choose a large surface and grab any materials you like, including pastels, markers, or paint. Next, leave your thoughts at the door and pick the color that speaks to you. Then notice how it feels to create art. __39__, including the pressure of your pen, what it's like to move, and even the smell of your supplies. Make sure to move by swaying and jumping around. Release the need to fix "mistakes". __40__"""
PY7O=["A. Tune into sensory details","B. Your inner artist acts as a therapist","C. The best part about somatic art is that it is highly accessible","D. In this practice, healing is the priority and there's beauty in imperfection","E. It's a powerful way to express what is sometimes difficult to put into words","F. When you try this practice, a new voice and way of self-expression may arise within","G. It is particularly helpful if you tend to analyze your emotions instead of feeling them"]
PAPERS.append(dict(
file="2026-puyang-reading-seven-english.json",pid="mock-2026-puyang-reading-seven-english",
province="河南濮阳（一模）",year=2026,grade="高三",duration=50,totalScore=50,
title="濮阳一模英语阅读15题+七选五5题：多项赛事/养牛女杰/座头鲸气泡网/焦虑的一代/躯体艺术",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/Vw7EJZQD",
note="濮阳一模阅读15题+七选五5题入库（每题2.5分，满分50分时长50分钟为专项推定明示）。源页仅试题无参考答案，按标准逐题自制参考答案随题入库并独立复核（21-35 ADBD DBC ABCC DBCA，36-40 EC FAD）。听力/完形/语法填空超配额不收。",
qs=[
rq(21,PYA,"Where is the event with a tropical setting held?",["A. In Mexico.","B. In America.","C. In Britain.","D. In Spain."],"A","热带岛屿Cozumel位于墨西哥。",["细节理解","应用文","铁人三项","赛事地点","热带岛屿"],PY,selfmade=True),
rq(22,PYA,"How is ATW Dorney Triathlon different from the other three events?",["A. It is inaccessible to bikers.","B. It is known for uneven terrain.","C. It lasts more than one weekend.","D. It takes place in a different month."],"D","其余三项均在4月，Dorney在5月2日。",["细节理解","应用文","赛事日期","对比信息","铁人三项"],PY,selfmade=True),
rq(23,PYA,"What do the last two events have in common?",["A. They are part of nationwide festivals.","B. They are open to triathletes of all levels.","C. They offer free comprehensive athlete kits.","D. They have several lakes as swimming venues."],"B","后两项均欢迎各水平选手参与。",["细节理解","应用文","包容性","各水平选手","共同点"],PY,selfmade=True),
rq(24,PYB,"What was highlighted when Tabor mentioned the governor's mansion?",["A. Her inconsistent customer base.","B. A low-cost direct-to-consumer model.","C. Her dream to sell the beef from home.","D. A significant achievement in her business."],"D","牛肉首进州长官邸是其事业的重大成就。",["推理判断","新闻报道","牛肉产业","州长官邸","事业成就"],PY,selfmade=True),
rq(25,PYB,"Why did Tabor join Oklahoma CattleWomen and American National CattleWomen?",["A. To settle in Oklahoma.","B. To write stories about beef.","C. To attract foreign consumers.","D. To tell consumers the beef story."],"D","她认识到需要向消费者讲述牛肉故事。",["细节理解","新闻报道","消费者沟通","牛肉故事","行业倡导"],PY,selfmade=True),
rq(26,PYB,"What does Tabor most probably regard on-ranch beef sales as?",["A. A solution to illegal exchanges.","B. A way to promote the beef industry.","C. An opportunity to get close to nature.","D. An unexpected boost to family bonds."],"B","牧场直销让顾客了解牛肉来源，建立信任推广行业。",["推理判断","新闻报道","牧场直销","建立信任","行业推广"],PY,selfmade=True),
rq(27,PYB,"What is the best title for the text?",["A. A Mentor Inspiring Young Generations on the Farm","B. A Storyteller Known for Her Passion for Green Food","C. A Cattlewoman Honored for Leadership and Advocacy","D. A Businesswoman Building Trust Through Ranch Visits"],"C","全文围绕她获年度养牛女杰表彰领导与倡导。",["标题归纳","新闻报道","年度人物","领导力","主旨大意"],PY,selfmade=True),
rq(28,PYC,"What can be known about bubble netting?",["A. It requires collaboration.","B. It is intended for deaf whales.","C. It wasn't recorded until recently.","D. It is limited to whales in Alaska."],"A","多达十六头座头鲸组队吹泡发声协作捕食。",["细节理解","说明文","座头鲸","气泡网","团队协作"],PY,selfmade=True),
rq(29,PYC,"What does the underlined word \"tactic\" probably mean in paragraph 4?",["A. Stability.","B. Strategy.","C. Conservation.","D. Attack."],"B","tactic指气泡网这一捕食策略。",["词义猜测","说明文","捕食策略","语境推断","座头鲸"],PY,selfmade=True),
rq(30,PYC,"What is Éadin O'Mahony's advice?",["A. Relocate endangered whales to other places.","B. Stop researching whales' social interactions.","C. Protect whales that can teach bubble netting.","D. Monitor whales' ability to escape boat strikes."],"C","能传授气泡网的鲸鱼栖息地应 targeted for conservation。",["细节理解","说明文","鲸鱼保护","文化传承","生态适应"],PY,selfmade=True),
rq(31,PYC,"What do the Gitga'at people advocate according to the last paragraph?",["A. A time-saving feeding behavior.","B. A habitat totally free of competition.","C. A sustainable and balanced ecosystem.","D. A society prioritizing survival over respect."],"C","可持续收获、生态平衡，核心价值是尊重。",["推理判断","说明文","原住民智慧","可持续","尊重自然"],PY,selfmade=True),
rq(32,PYD,"What do many critics say about The Anxious Generation?",["A. It has underestimated the impact of social media.","B. It has led to unnecessary legislation in many states.","C. It has placed too much blame on technology companies.","D. It has ignored other possible causes of mental health issues"],"D","批评者指出书中未提影响心理健康的其他因素。",["细节理解","书评议论","焦虑的一代","批评意见","心理健康"],PY,selfmade=True),
rq(33,PYD,"What is paragraph 3 mainly about?",["A. Various types of social media.","B. Negative impacts of technologies.","C. Unwise ways to use smartphones.","D. Conflicts between parents and kids."],"B","第三段讲成瘾性设计对日常生活学习的负面影响。",["段落大意","书评议论","成瘾设计","负面影响","亲子冲突"],PY,selfmade=True),
rq(34,PYD,"What does the author mean by \"the balance is clearly off\" in paragraph 4?",["A. Schools are not doing enough to limit phone use.","B. Technology companies refuse to change their designs.","C. Passive screen time has replaced real-life experiences.","D. Parents are losing control of their kids' online activities."],"C","真实试错让位于被动观看，平衡明显失衡。",["推理判断","书评议论","被动观看","真实体验","平衡失衡"],PY,selfmade=True),
rq(35,PYD,"What is the author's purpose in writing the text?",["A. To recommend a book.","B. To criticize a view in a book.","C. To share parenting challenges.","D. To introduce the history of technology."],"A","虽述批评，终称该书是重要良方，意在推荐。",["写作目的","书评议论","推荐书籍","批判性思考","主旨大意"],PY,selfmade=True),
sq(36,PY7,PY7O,"E","艺术疗愈是表达难以言说情感的有力方式，引出下文。",["躯体艺术","情感表达","承上启下"],PY,selfmade=True),
sq(37,PY7,PY7O,"C","躯体艺术易上手，下引治疗师涂鸦大纸等简单形式。",["躯体艺术","易上手","引言衔接"],PY,selfmade=True),
sq(38,PY7,PY7O,"F","赋能之后新的自我表达声音涌现，进而认识自己。",["躯体艺术","自我表达","递进衔接"],PY,selfmade=True),
sq(39,PY7,PY7O,"A","留意感官细节，与下文笔压气味等列举呼应。",["躯体艺术","感官细节","列举衔接"],PY,selfmade=True),
sq(40,PY7,PY7O,"D","放下修正错误，疗愈优先、不完美亦美，收束全文。",["躯体艺术","接纳不完美","总结衔接"],PY,selfmade=True),
]))

# ---------- 4 濮阳写作（自制范文） ----------
PAPERS.append(dict(
file="2026-puyang-writing-english.json",pid="mock-2026-puyang-writing-english",
province="河南濮阳（一模）",year=2026,grade="高三",duration=40,totalScore=40,
title="濮阳一模英语写作2题：教孩子做饭投稿+读后续写Leo救流浪狗",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/Vw7EJZQD",
note="濮阳一模写作2题入库：应用文教孩子做饭观点投稿（15分）+读后续写Leo救受伤流浪狗（25分，原文与段首句齐全），满分40分时长40分钟为专项推定明示。源页无参考范文，按标准自制参考范文随题入库并独立要点/情节复核。",
qs=[
wq(66,"如今，越来越多的家长开始重视教孩子做饭。请你就此写一篇文章，向你校英语报专栏“Youth View”投稿。内容包括：\n1. 你的看法；\n2. 说明理由。\n注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nNowadays, more and more parents start to place importance on teaching their children how to cook.",
"Nowadays, more and more parents start to place importance on teaching their children how to cook. In my view, this is a wise and worthwhile trend.\nFirstly, cooking is a basic life skill. Children who can prepare simple meals will not depend entirely on takeaways when they live away from home. Secondly, the kitchen is a great classroom. Measuring ingredients teaches patience and planning, while sharing dishes with family strengthens bonds. Besides, knowing how food is made helps us eat more healthily and waste less.\nIn short, teaching children to cook feeds not only their stomachs but also their independence. Parents should encourage it, starting with simple and safe tasks.",
"赞成观点+生活技能/耐心规划与亲情/健康惜食三理由，要点全覆盖；含who定语从句与while对比结构。",
["征文投稿","观点表达","教孩子做饭","生活技能","独立能力"],"征文投稿：教孩子做饭（2026濮阳一模）",selfmade=True),
cq(67,"""阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。
On his way back home from school, 10-year-old Leo stopped when he heard a weak cry coming from behind a bush. Parting the leaves, he found a small, dusty dog shaking there. One of its back legs was pressed tightly against its body, a thin line of blood tracing down to its paw (爪子). The dog's big, dark eyes held a mix of fear and pain. There was no collar around its neck—it must have been a stray (流浪狗).
While he was staring at the poor dog, Leo's heart ached. It reminded him of the lovely dog he used to walk after school. It belonged to Mrs. Clark's granddaughter, who had to leave it with her grandma for a few months. Leo, who was saving up for a new basketball, had happily taken the job of caring for it. He grew deeply attached to the playful dog, and when the granddaughter eventually returned to take it back, Leo felt its absence like a physical ache. For weeks afterward, Leo would find himself glancing toward Mrs. Clark's yard, hoping to see that familiar furry face one more time. He had even thought about having a dog of his own so that he could always play with it, but his father was allergic to dog fur and their house was crowded even though his mother also loved dogs.
Another weak cry from the small dog pulled Leo's thoughts back. Glancing at his watch, Leo realized he was going to be late for his daily playtime in the park, but looking at the injured dog, he knew he couldn't just walk away and leave it alone and suffering. Gently, he reached out a hand. The dog whimpered (呜咽) at first, but then weakly licked his fingers, as if sensing that this human meant no harm. A wave of warmth washed over Leo—he had to save the poor dog.
注意：1. 续写词数应为150个左右；2. 请按如下格式在答题卡的相应位置作答。
Without hesitation, Leo carefully picked up the dog and rushed back home.
As the dog recovered day by day, Leo started thinking about its future.""",
"Without hesitation, Leo carefully picked up the dog and rushed back home. Mom gasped at the sight of the bleeding paw, but quickly fetched warm water and a clean towel. While she gently cleaned the wound, Leo held the trembling dog and whispered to calm it. Dad, though allergic, kept his distance yet called a vet nearby, who bandaged the leg and said it would heal in two weeks. That night, the dog slept in a cardboard box beside Leo's bed, and Leo named it Lucky.\nAs the dog recovered day by day, Leo started thinking about its future. He knew Lucky could not stay forever—Dad's allergy and their crowded house made it impossible. Then he thought of Mrs. Clark, whose yard was big and who had missed having a dog around. When he carried Lucky to her door, her eyes lit up. She promised to adopt it, and Leo could visit and walk it every day after school. Watching Lucky wag its tail in its new home, Leo smiled: saving a life had also given him a friend forever.",
"第一段抱回家妈妈清创爸爸联系兽医包扎取名Lucky；第二段因过敏拥挤送养Mrs. Clark并可每日探望，段首句衔接与爱心主题一致；含though让步与who定语从句。",
["救流浪狗","爱心责任","送养安排","情节衔接","主题升华"],"读后续写：Leo救流浪狗（2026濮阳一模）",selfmade=True),
]))

# ---------- 5 丰台阅读+七选五 ----------
FT="丰台二模"
FTA="""Environment Conservation Volunteering Abroad Programs
Are you passionate about eco-volunteering or climate change? Want to support environmental volunteer abroad projects or get involved with conservation volunteer opportunities around the world?
Join affordable environmental volunteer programs offered by International Volunteer Headquarters (IVHQ)! As an environmental volunteer with IVHQ, you'll have the opportunity to support jungle and rainforest conservation, climate action, environmental education, sustainable cities, organic farming and tree planting volunteer projects within communities abroad.
Choose from 27 Environment and Conservation programs across 20 destinations worldwide.
Work alongside local conservationists—no previous experience required.
Suited to active volunteers who love nature and being outdoors. Help tackle climate change, pollution and protect endangered ecosystems.
Why do environmental volunteering with IVHQ?
Low cost, high impact programs.
Aligns with UN Sustainable Development Goals.
Accommodation, meals, orientation in-country support included.
Pre-departure guidance and 24/7 in-country support.
What to expect from environmental volunteer work abroad
IVHQ's affordable Environment and Conservation volunteer projects are available year-round and are perfectly suited to volunteers who are up for a challenge and don't mind getting their hands dirty.
Conservation volunteer work is varied and dependent on the type of environmental project you choose. From reforestation volunteer programs to climate action projects, you could be collecting data on endangered species, planting trees, learning about sustainable farming techniques, growing organic food, developing green urban spaces, protecting threatened rainforests and much more.
Learn more about our environmental volunteering abroad projects available on the website www.ivhqprogram.com."""
FTB="""When the call came for volunteers to visit local schools for Brain Awareness Week, I jumped at the opportunity. I had spent the past 3 years with my head down, focused on my neuroscience Ph.D., and I liked the idea of getting out and sharing what I was learning. I found it deeply satisfying to help the students understand even just a little bit about why their grandparents might not remember things or why the brains of their autistic (患自闭症的) brothers or sisters might work differently. The next day, I went back to my normal lab routine. But the experience planted a seed, eventually leading me to a new career.
I entered grad school with the hope to become a professor. I wasn't required to teach, but I volunteered as a teaching assistant. But mostly I focused on research, which should be the priority for an academic job. I was happy with that for many years, as I loved making discoveries and publishing papers. But after becoming a postdoc I felt lost in research details and longed to see the big-picture impact.
Amid my struggle, a career symposium (专题研讨会) at my institute drew my attention. Hearing scientists' transitions to positions at museums or research institutes, I realized that science education could be a career. Afterward, I asked the speakers for advice on following in their footsteps, although I admitted, "I don't know if I'm brave enough."
The speakers convinced me of pursuing a career out of my interest. But I realized my new path wasn't as straightforward as the academic route. I wondered how to find relevant jobs and feared my former colleagues would view me as a failed postdoc. But I chose to be courageous and do what was best for me.
I followed a winding path. Initially, I wrote about scientific discoveries for the public and worked at a science center. Eventually I found a job teaching biology. The first year was difficult because I had to learn classroom management and teaching practices. But I soon navigated my new profession and became confident in my choice.
I sometimes miss my research career. But when seeing my impact on young people, I know my new path suits my skills and passions. Scientists can serve society in different ways. It took me a long time to realize that, but I am at peace with it now."""
FTC="""Whales are some of the most highly intelligent species on Earth. Each species of whale has a distinct communication system that often varies within populations. Since humans have been researching and observing these forms of communication, a question has surfaced: Could humans one day engage in acoustic (声学的) interactions with whales? And what could these interactions reveal about non-human intelligence? Researchers from the University of California and the Alaska Whale Foundation have been exploring whale-to-human communication with humpback whales, and they've come up with some fascinating conclusions.
When scientists recorded a humpback whale contact call, known as a whup, and played it underwater around their research vessel, they were surprised when a whale named Twain became a more than willing participant in the call-and-response exchange. Scientists produced a single sound, or whup call, that Twain would then respond with her own whup call to them, a "conversation" described in their PeerJ paper.
"It might loosely translate to 'hello' or some sort of greeting call for when animals come together or just to signal that individuals are in a certain location," says Dawson Hubbard, study author and animal behaviourist with Whale SETI. In this case, it was as if Twain was either saying "hello" to scientists or "I'm over here." But in both instances, she was responding to and engaging with whale signals that humans produced.
Of course, whether whales want to communicate with humans varies by the temperament of the whale and by the situation. Just like some humans are more extroverted than others, this could also be true for whales, although this would need more research to understand. Twain circled around the scientists' boat and was in proximity to its speakers. Permit limitations only allow for researchers to produce the sound for 20 minutes, but once they stopped, Twain continued to produce more signals before leaving. "What's cool about Twain is that she could have left at any point, as it wasn't a caged environment where she couldn't leave, so she was choosing to be close to us," says Hubbard.
Often, a willingness to communicate with humans would be food-mediated, but in this case, it wasn't. There have also been other examples. Gray whales in the San Ignacio lagoon in Mexico, for example, are famously friendly. In fact, some gray whales regularly approach boats and allow visitors to have gentle contact with them.
According to the Oceanic Society, this behaviour isn't shared amongst all gray whales, and in fact, this species of whale was almost hunted to extinction just a generation ago. But the behaviour may have been passed down through generations, and some gray whales in this population voluntarily approach humans. In the end, these and other encounters show that, in some cases, individual whales appear willing to engage with humans. And the more we learn about their mode of communication and what they are saying to us, the more we can learn about them."""
FTD="""What time is it? It's such a basic question and provokes me to take a look at time in the context of both humans and artificial intelligence. Simply put, AI operates inside the now, the perpetual present. Yet humans construct meaning across time. This "temporal divide" creates a key distinction, if not a conflict, that's worthy of a deeper look.
Typically, we evaluate artificial intelligence by capability, which includes things like speed, accuracy, fluency, and even scale. But my take is that this perspective misses something that is both critical and deeply human. Humans build meaning through continuity, and this includes memory, revision, anticipation, and the lived accumulation of experience. AI does not.
For us, meaning is shaped across duration. We don't form understanding from isolated frames. We learn from many moments that inform and reshape each other. The reliability of our beliefs depends on that slow integration. It's how understanding matures into something stable, or perhaps better said, human.
AI collapses time into immediacy. Each output stands alone without reference to what came before and without responsibility toward what may follow. This is why AI can be so persuasive, as it produces coherence (连贯性) without the weight of history behind it.
A recent study that examined reasoning tasks illustrates this rather clearly. AI assistance led participants to perform slightly better, but to feel dramatically more improved than they actually were. This illusion emerges because instant coherence (tech) feels like internal mastery (human). Anyone who has used AI to summarise a concept has felt this. It happens when you read a smooth, confident explanation and suddenly believe you now "understand" it without any of the internal struggle that produces true understanding. The mind confuses the appearance of cognition with the acquisition of cognition. And the key distinction is that AI shortens the distance between exposure and confidence, not between exposure and wisdom.
I think this matters because humans may begin adapting to the temporal logic of machines. If present-tense coherence becomes more rewarding than the slower accumulation of meaning, we could begin to trade our temporal cognition for the immediacy AI offers. The risk is not replacement, but more of a dissociation from the very structure of meaning-making that defines the human mind.
The real question, as I have relentlessly asked, is not whether AI will think like we do. The question is whether we will continue to think like ourselves. To defend the narrative arc is far from a poetic gesture. It's an essential cognitive practice. For me, it means tolerating slower understanding when speed is seductive. It means returning to the longer thread of experience when instant fluency tempts us. It means remembering that wisdom requires the friction of time. And that's something we all should consider. Meaning is temporal. Story is temporal. Identity is temporal. AI does not live there.
We do."""
FT7="""You're in the middle of the afternoon, eyelids heavy, focus slipping. You close your eyes for half an hour and wake up feeling recharged. But later that night, you're tossing and turning in bed, wondering why you can't drift off. __35__
Napping has long been praised as a tool for boosting alertness, enhancing mood, strengthening memory, and improving productivity. Yet for some, they can sabotage nighttime sleep. Napping is a double-edged sword. Done right, it is a powerful way to recharge. Done wrong, it can leave you struggling to fall asleep later. __36__
Most people experience a natural dip in alertness in the early afternoon, typically between 1 pm and 4 pm. Our internal body clock creates cycles of wakefulness and tiredness throughout the day. The early afternoon lull is part of this cycle, which is why so many people feel drowsy at that time. Studies suggest that a short nap allows the brain to rest without slipping into deep sleep. But there's a catch. __37__ This is due to "sleep inertia"—the grogginess (昏沉) and disorientation that comes from waking up during deeper sleep stages. Once a nap extends beyond 30 minutes, the brain transitions into slow-wave sleep, making it much harder to wake up.
For certain groups, napping is essential. __38__ A well-timed nap before a night duty can boost their alertness and reduce the risk of errors and accidents. Similarly, people who regularly struggle to get enough sleep at night—whether due to work, parenting, or other demands—may benefit from naps to bank extra hours of sleep that compensate for their sleep loss.
__39__ Age, lifestyle, and underlying sleep patterns all influence whether naps help or hinder. A good nap is all about strategy—knowing when, how, and if one should nap at all."""
FT7O=["A. Despite the benefits, napping isn't for everyone.","B. Waking from deep sleep leaves you feeling tired for up to an hour.","C. Napping too long may result in waking up feeling worse than before.","D. Relying on naps instead of improving nighttime sleep is a short-term fix.","E. That midday nap which felt so refreshing at the time might be the reason.","F. Shift workers often struggle with broken sleep due to irregular schedules.","G. The key lies in understanding how the body regulates sleep and wakefulness."]
PAPERS.append(dict(
file="2026-fengtai2-reading-seven-english.json",pid="mock-2026-fengtai2-reading-seven-english",
province="北京丰台（二模）",year=2026,grade="高三",duration=40,totalScore=38,
title="丰台二模英语阅读14题+七选五5题：环保志愿/科学教育转行/鲸鱼对话/AI时间观/午睡",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/KwWZ7P8M",
note="丰台二模阅读14题+七选五5题入库（北京卷型每题2分，满分38分时长40分钟为专项推定明示）。原答案逐题独立作答核对一致（21-34 ACD BD BA DB C CADC，35-39 EG CFA；D篇源页重复句去重规范化）。完形/语法填空超配额不收。",
qs=[
rq(21,FTA,"IVHQ's programs are suitable for volunteers who___.",["A. enjoy nature and outdoor life","B. are up for academic challenges","C. are experienced conservationists","D. can offer 24/7 in-country support"],"A","适合热爱自然与户外的活跃志愿者。",["细节理解","应用文","环保志愿","IVHQ","适合人群"],FT,score=2),
rq(22,FTA,"What can volunteers do in IVHQ's environmental projects?",["A. Spread farming techniques.","B. Feed endangered species.","C. Create green city areas.","D. Explore rainforests."],"C","可developing green urban spaces，即创建绿色城市区域。",["细节理解","应用文","环保项目","绿色城市","志愿工作"],FT,score=2),
rq(23,FTA,"What is the purpose of the passage?",["A. To call on volunteers to protect ecosystems.","B. To show the significance of conservation work.","C. To introduce IVHQ's local volunteer programs.","D. To attract volunteers for environmental programs"],"D","全文宣传IVHQ环保志愿项目以吸引志愿者。",["写作目的","应用文","招募志愿者","环保项目","主旨大意"],FT,score=2),
rq(24,FTB,"When accepting the volunteer opportunity, the author wanted to ___.",["A. help cure children with autism","B. communicate science to students","C. finish her Ph.D. program on time","D. seek a teaching job in local schools"],"B","她想走出去分享所学，帮学生理解大脑。",["细节理解","记叙文","大脑意识周","科学传播","志愿经历"],FT,score=2),
rq(25,FTB,"What drove the author to consider science education as a career?",["A. The desire to gain respect from colleagues.","B. The expectation to achieve academic success.","C. The longing to escape from research pressure.","D. The inspiration from other scientists' career shifts."],"D","研讨会上科学家转行博物馆等经历启发了她。",["细节理解","记叙文","职业转型","科学教育","榜样启发"],FT,score=2),
rq(26,FTB,"How does the author think of her current career?",["A. Respectable.","B. Fulfilling.","C. Flexible.","D. Creative."],"B","看到对年轻人的影响，内心平和，职业充实。",["推理判断","记叙文","生物教学","职业满足","人生选择"],FT,score=2),
rq(27,FTB,"What can we learn from the passage?",["A. Stay true to yourself and chart your own course.","B. Opportunities come to those who patiently wait.","C. It is actions, not intentions, that define a person.","D. Smooth seas could never make skillful sailors."],"A","她勇敢追随兴趣走自己的路，忠于自我。",["主旨大意","记叙文","忠于自我","职业道路","人生哲理"],FT,score=2),
rq(28,FTC,"To study whales, the scientists___.",["A. caught whales for controlled experiments","B. trained whales to converse with humans","C. responded to whales with recorded calls","D. played whale calls to interact with them"],"D","播放录制的whup叫声与座头鲸Twain互动。",["细节理解","说明文","座头鲸","whup叫声","人鲸互动"],FT,score=2),
rq(29,FTC,"What can we infer from the passage?",["A. The maximum duration of whales' response is 20 minutes.","B. Gray whales' friendly behaviour may be a learned feature.","C. Whales' personality decides their willingness to interact.","D. Humpback whales respond to humans for food rewards."],"B","灰鲸友好行为可能代代相传，即习得特征。",["推理判断","说明文","灰鲸","友好行为","代际传承"],FT,score=2),
rq(30,FTC,"Which of the following can be the best title for the passage?",["A. Decoding the Talk Between Humans and Whales","B. Are Whales Willing to Talk with Humans?","C. Could Humans Ever Talk with Whales?","D. Unlocking the Secret of Whale Whups"],"C","全文探讨人类能否与鲸鱼声学交流。",["标题归纳","说明文","人鲸交流","非人类智能","主旨大意"],FT,score=2),
rq(31,FTD,"What does the \"temporal divide\" in paragraph 1 refer to?",["A. A distinction in evaluating AI's competences.","B. A gap between present living and past reflection.","C. A difference in how humans and AI make meaning.","D. A divide in time management between humans and AI."],"C","AI活在当下，人类跨时间构建意义，意义生成方式之别。",["词义理解","议论文","AI时间观","意义构建"," temporal divide"],FT,score=2),
rq(32,FTD,"As for the result of the study examining reasoning skills, the author feels ___.",["A. worried","B. surprised","C. doubtful","D. sympathetic"],"A","AI致自信幻觉，作者忧虑人类适应机器时间逻辑。",["作者态度","议论文","AI辅助","自信幻觉","忧虑"],FT,score=2),
rq(33,FTD,"How does the author mainly develop the passage?",["A. By raising questions and solving them one by one.","B. By citing studies and evaluating their limitations.","C. By presenting a study and drawing a conclusion.","D. By introducing a concept and making contrasts."],"D","引入temporal divide概念并人机多重对比展开。",["篇章结构","议论文","概念引入","对比论证","写作手法"],FT,score=2),
rq(34,FTD,"What can we learn from the passage?",["A. Exposure+Confidence=Mastery","B. Coherence+Immediacy=Logic","C. Duration+Friction=Wisdom","D. Speed+Fluency=Insight"],"C","智慧需要时间的摩擦与持续积累。",["主旨大意","议论文","智慧生成","时间摩擦","深度理解"],FT,score=2),
sq(35,FT7,FT7O,"E","午睡后夜里失眠，那场午睡可能正是原因。",["午睡","失眠原因","承上启下"],FT,score=2),
sq(36,FT7,FT7O,"G","关键在于理解身体如何调节睡眠与清醒。",["午睡","睡眠调节","总领衔接"],FT,score=2),
sq(37,FT7,FT7O,"C","午睡太久醒来反而更糟，下接睡眠惯性解释。",["午睡","睡眠惯性","因果衔接"],FT,score=2),
sq(38,FT7,FT7O,"F","轮班工人作息不规律睡眠破碎，下接夜班前午睡。",["午睡","轮班工人","举例衔接"],FT,score=2),
sq(39,FT7,FT7O,"A","尽管有益午睡并非适合所有人，总领末段策略。",["午睡","个体差异","转折总领"],FT,score=2),
]))

# ---------- 6 丰台写作（阅读表达4+应用文1） ----------
FTH="""While the world celebrates Beijing's imperial grandeur, Hou Lei, a 43-year-old researcher, is busy documenting the city's easily forgotten details: a neglected jockey club, the specific taste of fermented tofu, and stories of elderly residents who once assisted great historians.
"If local writers don't record these smallest and most hidden details, they will disappear," Hou said. A strikingly overlooked part of Beijing's history is horse racing, which few people know once thrived in the city center. Dating back to the Yuan Dynasty, it became an international sport by the 1920s and was a popular entertainment.
Hou is renowned for uncovering overlooked details, focusing on ordinary Beijingers' daily lives. In his Spring Festival-related books and lectures, he highlights little-seen traditions, including four essential dishes: mustard root, stir-fried pickled cucumber, tofu with fermented black beans, and roupidong. "These modest dishes mattered," Hou said. "Even the poorest families ensured they were on the table."
With his family living in Beijing for over 150 years, he still resides in a hutong to conduct research, often walking alleyways to photograph celebrities' former residences and collect stories. On one such walk, Hou met an elderly man who told him he had once assisted historian Gu Jiegang (1893-1980) and was still dedicated to preserving his research. "That encounter reinforced my belief that Beijing's hutong are treasure," Hou said.
As the author of Beijing Smoke-like Trees and The Record of Beijing's Prosperity, Hou has also recently edited Anecdotes of the Yan Capital, a collection of research on Beijing. "Prose demands discipline and inner strength," he said. "The more you write, the harder it gets because you must keep surpassing yourself."
Still, he believes Beijing's cultural richness leaves plenty to explore. "People have been writing about Beijing since the Yuan Dynasty," Hou said. "Different writers capture its people, its flavors and its stories. I will keep writing in the Beijing dialect, continuing to uncover the memories buried in the city." """
def eq(no,score,ques,ans,ana,tags):
    return Q(no,"阅读表达",score,FTH+f"\n{no}. {ques}",[],ans,"原答案核对+独立作答一致："+ana,
      ["阅读表达","书面表达","北京文化","Hou Lei","细节提取"]+tags,f"丰台二模阅读表达第{no}题")
PAPERS.append(dict(
file="2026-fengtai2-writing-english.json",pid="mock-2026-fengtai2-writing-english",
province="北京丰台（二模）",year=2026,grade="高三",duration=35,totalScore=32,
title="丰台二模英语写作5题：阅读表达Hou Lei4题+网络安全回信",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/KwWZ7P8M",
note="丰台二模写作5题入库：阅读表达Hou Lei记录北京细节4题（2+2+3+5分）+应用文网络安全主题教育回信Jim（20分，北京卷型），满分32分时长35分钟为专项推定明示。参考答案逐题独立复核一致（42题源页答案表述按原文更正：错误部分为there is no much left to explore，实为须不断超越自己）。",
qs=[
eq(40,2,"Why does Hou Lei record the details of Beijing life?",
"Because he believes that if local writers don't record them, they will disappear.",
"首段引语直接给出原因：不记录就会消失。",["原因提取","文化传承"]),
eq(41,2,"What reinforced Hou Lei's belief that Beijing's hutong are treasure?",
"His encounter with an elderly man who was dedicated to preserving Gu Jiegang's research.",
"偶遇曾协助顾颉刚且致力保存其研究的老人，强化其信念。",["细节提取","胡同宝藏"]),
eq(42,3,"Please decide which part is false in the following statement, then underline it and explain why.\nWriting becomes more challenging over time, because there is no much left to explore.",
"False part: \"because there is no much left to explore.\" In fact, Hou believes Beijing's cultural richness leaves plenty to explore; writing gets harder because, as he says, \"The more you write, the harder it gets because you must keep surpassing yourself.\"",
"原文称北京文化丰富仍有大量可探索，写作变难源于须不断超越自己。",["判断正误","信息纠正"]),
eq(43,5,"Besides Hou Lei's methods, what other ways would you use to preserve Beijing's traditional culture? (In about 40 words)",
"I would create short videos about disappearing traditions and share them on social media to attract young people. Also, I would organize community workshops where elderly residents teach traditional crafts to children, keeping the skills alive through hands-on experience.",
"短视频传播+社区工作坊老人教手艺，两法具体可行约40词。",["开放表达","文化保护建议"]),
wq(44,"假如你是红星中学高三学生李华。你的外国好友 Jim 得知你校上周举办了“网络安全”（Cyber Security）主题教育活动，来信就此询问。请你用英文给他回复，内容包括：\n1. 活动内容；\n2. 你的收获。\n注意：1. 词数100左右；2. 开头和结尾已给出，不计入总词数。\nDear Jim,\nYours,\nLi Hua",
"Dear Jim,\nKnowing that you are interested in the \"Cyber Security\" themed activity our school held last week, I'm writing to share the details.\nThe event consisted of several engaging parts. First, we attended a lecture given by a cybersecurity expert, who explained common online risks such as fake news and identity theft, with real-life cases. We also joined a workshop where we practiced setting strong passwords and identifying unsafe links. Additionally, there was a poster-making competition, through which we creatively spread safety tips among peers.\nThis activity benefited me a lot. I have learnt that protecting personal information is as important as protecting ourselves. Most importantly, it has made me more aware of how to protect my personal data and stay safe in the digital world.\nI hope you find my experience interesting. Looking forward to your reply.\nYours,\nLi Hua",
"讲座/工作坊/海报比赛活动内容与保护个人信息收获两要点全覆盖；含who与where定语从句。",
["回信","网络安全","主题教育活动","活动介绍","收获感悟"],"回信：网络安全主题教育（2026丰台二模）",score=20),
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
def dedup_check(built):
    new_ids={q['id'] for _,d in built for q in d['questions']}
    new_files={p['file'] for p,_ in built}
    keys=["Advanced Placement Program","Guadalupe River","inspirational quotes are everywhere",
      "Did you bring your doll","Multisport Races in 2026",
      "Connie Tabor","bubble netting is helping humpback","The Anxious Generation",
      "Somatic art invites","teaching their children how to cook","Leo carefully picked up the dog",
      "Environment Conservation Volunteering","Brain Awareness Week","temporal divide",
      "Hou Lei, a 43-year-old","Cyber Security\" themed activity"]
    for pat in ["shared-data/mock-papers/*.json","shared-data/papers-structured/*.json"]:
        for f in glob.glob(os.path.join(ROOT,pat)):
            if os.path.basename(f) in new_files or f.endswith('index.json'): continue
            txt=open(f,encoding='utf-8').read()
            for k in keys:
                assert k not in txt, (k,f)
            try: d=json.loads(txt)
            except Exception: continue
            for q in d.get('questions',[]) if isinstance(d,dict) else []:
                assert q['id'] not in new_ids, q['id']
    print('dedup ok',len(new_ids))
def main():
    built=[(p,build(p)) for p in PAPERS]
    dedup_check(built)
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
        idx['batch']=("v9.79 Lane A（2026-12-12，分支v979-mock-eng，基线184c2c6）英语扩库新增6套/67题："
          "潍坊一模阅读15/七选五5+写作1（Reba娃娃，应用文存量已收）"
          "+濮阳一模阅读15/七选五5+写作2（教孩子做饭/Leo救狗，源页无答案自制）"
          "+丰台二模阅读14/七选五5+写作5（阅读表达Hou Lei/网络安全回信）；"
          "听力完形语法超配额、源页OCR瑕疵规范化明示，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.79 Lane A英语：阅读+44、七选五+15、应用文+2、读后续写+2、阅读表达+4；跳过明示：三整卷听力（潍坊附录音稿本批优先写作阅读不收）与完形语法超配额不收、大湾区3月联考应用文存量已收不重复、濮阳源页无答案自制参考答案范文、潍坊33题选项误标与答案BARA及丰台42题答案表述规范化更正。")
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
