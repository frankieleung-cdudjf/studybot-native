#!/usr/bin/env python3
"""v9.78 Lane A 英语扩库 基线237d90c 596套/9301题(英语写作421/800,阅读933/1400)。
新增6套63题:渭南二模阅读15/七选五5+写作2(年度关键词展板+读后续写Rusty);
清远一模阅读13/七选五5+写作2(半天计划投稿+读后续写Mike存钱);
成都石室二诊阅读14/七选五5+写作2(美食文化节邀请+读后续写Penny)。
来源:高考直通车公开页(渭南/清远整卷含答案);四季读书网公开页(石室整卷含答案解析)。
跳过明示:三整卷听力(无录音稿)/完形/语法填空超配额或无稿不收;清远24题A选项源页截断
(have some fast后无文)、34题选项为建筑图片源页无图无法忠实转录,跳过;
石室34题C/D两项均与原文相符(双解)跳过;广州名校联盟存量已收不重复。
双验:逐题独立作答/要点情节复核与原答案一致(阅读42+七选五15全对原键,写作6要点一致)。
源页OCR瑕疵规范化明示:渭南瘟疫/kecps等、清远夏蒂浦尔解析笔误、石室Hirano首现/
volcano surfing重复/political plans等按上下文规范化,题意答案不变。"""
import json,os,collections,glob
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,analysis=analysis,tags=tags,source=source)
def rq(no,passage,ques,opts,ans,ana,tags,src):
    return Q(no,"阅读理解",2.5,passage+f"\n{no}. {ques}",opts,ans,
      "原答案核对+独立作答一致："+ana,["阅读理解"]+tags,src+f"阅读第{no}题")
def sq(no,passage,opts,ans,ana,tags,src):
    return Q(no,"阅读理解七选五",2.5,passage+f"\n{no}. （选出能填入第{no}空的最佳选项）",opts,ans,
      "原答案核对+独立作答一致："+ana,["阅读理解","七选五","语篇结构","逻辑衔接"]+tags,src+f"七选五第{no}题")
def wq(no,stem,ans,ana,tags,src):
    return Q(no,"写作·应用文",15,stem,[],ans,"参考范文核对+独立要点复核一致："+ana,
      ["应用文写作","书面表达","应用文"]+tags,src)
def cq(no,stem,ans,ana,tags,src):
    return Q(no,"写作·读后续写",25,stem,[],ans,"参考续写核对+独立情节复核一致："+ana,
      ["读后续写","书面表达","记叙文续写"]+tags,src)

# ---------- 1 渭南二模阅读+七选五 ----------
WN="渭南二模"
WNA="""Weather and Climate in Your Neighborhood
Objective: To investigate patterns and variations in local weather and climate by comparing historical weather data for your city.
Time required: ≤1 day
Material availability: Readily available
Cost: Under $20
Resources
A free online database will be used to search for historical weather data. This site (www.wunderground.com) provides access to almost any type of weather data, including radar and satellite images, astronomical data, storm warnings, and more.
Check out books from your local library to learn more about weather and climate.
Materials and equipment
Computer with Internet access
Pencil and paper
Procedures
First, decide which historical dates to use. The database contains monthly averages for many localities dating back to the early 1900s. The range of dates available for selection will depend on how far back the data extends for your specific city. Choose a series of months and years.
Decide how you will organize and record your data in a table.
Go to www.wunderground.com and search for your city. On the city's weather page, locate and click the "History" button to access the historical data lookup tool. You can look up minimum, maximum and average temperatures for a day, week or month in a specific year.
Look up and record the corresponding average temperature for each of your chosen months and years on your data sheet.
Create a summary graph of the monthly temperatures over a one-year cycle by superimposing (叠加) the data for different years to determine whether the average temperature in your area has increased or decreased over the years and whether it fluctuates (起伏不定) or remains constant, and to identify any recurring patterns."""
WNB="""About 15 years ago, a humble idea for a historical fiction series erupted into a worldwide literary phenomenon, now known as the I Survived series. Every novel transports readers into the middle of true, real-life catastrophes. Whether it is a shocking weather event or a widespread plague (瘟疫), each story illustrates how a kid rises to the occasion.
In 2010, Lauren Tarshis released her first book. She never could have imagined that over the next 15 years the series would become a bestseller, printing over 20 million copies to date. Tarshis has published 25 novels in the series and her newest release came out last October.
Tarshis visited the Blue Willow Bookshop's Tweens Read Book Festival at Dobie High School in Houston and spoke about her recent novel, in which a boy named Ray fights the dangers of the Dust Bowl in the Panhandle of Texas. A lot of kids have suggested this topic and asked for a story about the Great Depression. So this is sort of two books in one. My research for the new novel was exciting because I visited places I had never been to. It's been a great experience," she said.
The idea for the series originated in her family. Tarshis, a mother of four, noticed her son Dylan was having a hard time finding books he enjoyed. "Dylan said to me, 'I want to read a book about a cool topic with a main character that's a kid like me.' That was really a big inspiration. I saw that when there was a topic featuring a real kid at its heart, those were the stories that kids really liked to read," she said.
Although each book in the series may be a page-turner, the messages and themes are long-lasting and impactful. "I want kids to learn about the world and places they didn't know about but now feel connected to. I want them to see that people go through really hard things, and it's not just about surviving. It's about healing, finding help, and being patient about recovering from something scary.\""""
WNC="""The world's appetite for seafood is growing, and the industry is racing to keep up. As a result, mariculture — farming seafood in the ocean — is expanding rapidly. A new study, published in the journal Nature Ecology Evolution, suggests that mariculture could be expanded to feed more people while reducing harm to marine biodiversity.
The study was led by Deqiang Ma, a scholar at the University of Michigan. "We can achieve this sustainable mariculture development with strategic planning," said Ma.
Ma and an international team of researchers developed a model to analyze what mariculture growth could bring to over 20,000 marine species. The team's model created a baseline for mariculture's current impact, and simulated how it could change by 2050 under different scenarios. The researchers also factored in two climate change models, which assumed varying levels of warming and greenhouse gas emissions.
In the best-case situation, seafood production could increase by 2.36-fold compared to current production, while the global mariculture impact would decrease by up to 30.5%. However, the worst-case scenario painted a completely different picture. If new farms were built in the most ecologically sensitive areas, the damage to marine biodiversity could be more than four times worse than the damage that would happen if farms were placed randomly.
"Our study shows it's essential to use the growing insights across disciplines, whether it's climate change science or economics or marine production," said senior study author Neil Carter, an associate professor at the University of Michigan. "All these different parts have to come together from other sources to make these forecasts."
One key takeaway is that there's no universal solution. What works in the South Pacific may not be ideal for coastal Europe. Additionally, in all scenarios examined, mariculture expansion could negatively impact some marine mammals like whales, seals, and sea lions. Understanding these trade-offs is essential for policymakers who must balance food security with conservation goals."""
WND="""Character traits lead us to think, feel, and act in certain ways. When seeing children or animals suffering, a cold-hearted person might think they deserve what they're getting and neglect their situation day after day. A compassionate person, however, might feel motivated to take action and provide support.
Some character traits have to do with being a morally good or bad person, while others do not. Clearly, honesty contributes to being a good person, while creativity could be used in either a good or bad way. The morally relevant traits come in two varieties — the moral virtues like honesty and the moral vices like dishonesty. The moral virtues are positive qualities we should develop.
However, being a virtuous person is more complicated than it seems. For example, consider Samantha, who holds a high-level position at work. As she was leaving the office last night, she had a chance to take home some office supplies for personal use, but she did not. Is that enough for us to conclude she's honest? The answer is no, for we don't know whether she takes home supplies on other nights.
So let's change the example. Suppose she never takes home any office supplies, and does that do the trick? The answer is again no, for we don't know whether she's dishonest in other areas of her work life. She might misreport the company's taxes to the government.
Now suppose that Samantha never steals supplies from the company, never falsifies (篡改) the company's tax reporting, and consistently avoids such misconduct. How does that sound? It's still not good enough. A virtue like honesty should extend to all areas of one's life — home, work, school, and all the rest.
Anyhow, being a good person is never simple. The truth, however, is that character is malleable. Through everyday choices, we can gradually shape who we are. Each step toward honesty, kindness, and courage matters. Every time we choose integrity over deceit, compassion over indifference, and generosity over selfishness, we refine our character. It is this ongoing pursuit that gives depth and meaning to a life."""
WN7="""Between soccer practices, music lessons and school projects, many families find themselves questioning whether there's time or even a need for their children to do chores at home. But according to Elizabeth Harris, a child and adolescent psychologist, asking kids to pitch in around the house can have powerful lifelong benefits.
Chores are not just about keeping a house clean. __36__ One thing that often surprises parents is how chores build empathy. When kids understand what it takes to maintain a home, they become more aware of and grateful for what others do for them. That kind of perspective can be a game-changer in emotional development.
__37__ During the school year, kids thrive on routine. But during vacations, that structure often disappears. Adding a few regular responsibilities, especially ones the child helps choose, can provide much-needed rhythm and stability.
Assigning regular household duties can also enhance children's cognitive development. __38__ They develop stronger working memory, better emotional regulation and more mental flexibility. These are foundational skills not just for success in school, but in life.
So when should a kid start? As early as preschool. Younger children love to feel capable. Simple tasks like cleaning up toys or wiping and setting the table foster autonomy. __39__ They include maintaining their room, helping cook meals and managing pet care. Harris encourages parents to frame these not as punishments, but as opportunities to grow. But when there's room, lean into those opportunities. Kids don't need to do everything, but they should do something. Giving children and teens consistent, age-appropriate chores is one of the simplest and most effective ways to help them grow into responsible, capable adults."""
WN7O=["A. The benefits go even deeper.","B. Chores also reinforce structure.","C. When life gets busy, it's okay to pull back.","D. These are skills that serve them well, far into adulthood.","E. Kids who have chores are typically better self-managers.","F. For older children and teens, tasks can become more complex.","G. Children who have age-appropriate chores develop stronger relationships."]
PAPERS.append(dict(
file="2026-weinan-reading-seven-english.json",pid="mock-2026-weinan-reading-seven-english",
province="陕西渭南（二模）",year=2026,grade="高三",duration=50,totalScore=50,
title="2026渭南高三二模英语阅读15题+七选五5题：天气气候/I Survived/海水养殖/品格美德/家务益处",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/Pgv6JBpg",
note="渭南市2026届高三教学质量检测（Ⅱ）阅读15题+七选五5题入库，每题2.5分满分50分时长50分钟为专项推定明示；听力无录音稿、完形语法超配额不收。逐题独立作答与原答案一致（21-23 ABD 24-27 BDCD 28-31 CABD 32-35 BBCD 36-40 ABEFC）；源页OCR瑕疵规范化明示。",
qs=[
rq(21,WNA,"How can the historical weather data be found?",["A. By searching a free website.","B. By consulting a school teacher.","C. By checking out books from a library.","D. By writing to the national weather service."],"A","免费在线数据库wunderground可查历史天气数据。",["细节理解","应用文","天气气候","实验说明"],WN),
rq(22,WNA,"Why is a summary graph created?",["A. To predict future temperature trends.","B. To identify long-term temperature trends.","C. To compare weather data from different cities.","D. To record the corresponding average temperature."],"B","叠加不同年份月均温判断升降、波动与 recurring patterns，即识别长期趋势。",["目的判断","应用文","数据图表","天气气候"],WN),
rq(23,WNA,"What is the text?",["A. A news article about climate change.","B. A report about a science project.","C. An advertisement for a weather website.","D. A set of instructions for an experiment."],"D","含目标/材料/步骤的实验操作说明。",["文体判断","应用文","实验说明"],WN),
rq(24,WNB,"What is a key feature of the I Survived series?",["A. Each story is set during the 20th century.","B. Each story is about a child in a real disaster.","C. Each story pictures a child's real school life.","D. Each story presents historical events in detail."],"B","每部小说把孩子置于真实灾难中迎难而上。",["细节理解","记叙文","历史小说","灾难求生"],WN),
rq(25,WNB,"What can be inferred from paragraph 3 and paragraph 4 about Tarshis's writing?",["A. It avoids hardship and emotional depths.","B. It centers on entertainment over education.","C. It's mainly based on personal experiences.","D. It's reader-focused with meaningful themes."],"D","选题听孩子建议、以真实孩子为核心且主题疗愈耐心，读者导向有深意。",["推理判断","记叙文","作家创作","读者导向"],WN),
rq(26,WNB,'What does the underlined word "page-turner" mean?',["A. A book that is hard to read.","B. A book that tells true stories.","C. A book that keeps readers engaged.","D. A book that changes readers' habits."],"C","page-turner指引人入胜、让人想一直读下去的书。",["词义猜测","记叙文","阅读体验"],WN),
rq(27,WNB,"What message is mainly conveyed through Tarshis's novels?",["A. History is full of unexpected events.","B. Survival depends on luck and external help.","C. Reading is the best way to understand the past.","D. True courage involves enduring and overcoming hardship."],"D","不只是求生，更是疗愈、求助与耐心恢复，勇气在于 endure 并克服困境。",["主旨大意","记叙文","勇气成长","主题升华"],WN),
rq(28,WNC,"What is the purpose of the new study?",["A. To develop technologies for modern mariculture.","B. To reduce seafood prices by developing mariculture.","C. To balance seafood demand with marine conservation.","D. To promote mariculture as an alternative to marine fishing."],"C","扩产喂饱更多人同时减少对海洋生物多样性伤害，平衡需求与保护。",["目的判断","说明文","海水养殖","海洋保护"],WN),
rq(29,WNC,"What mainly determines mariculture's impact according to the study?",["A. The location of the farming.","B. The speed of climate change.","C. The type of seafood being farmed.","D. The size of the global seafood market."],"A","建在生态敏感区损害四倍于随机选址，选址决定影响。",["细节理解","说明文","海水养殖","选址规划"],WN),
rq(30,WNC,"What does Carter emphasize in paragraph 5?",["A. Reducing seafood demand worldwide.","B. Using knowledge from multiple fields.","C. Expanding mariculture into all oceans.","D. Prioritizing the protection of marine animals."],"B","essential to use insights across disciplines，强调跨学科知识。",["细节理解","说明文","跨学科","科学研究"],WN),
rq(31,WNC,"What can be inferred from the last paragraph?",["A. Climate change plays a vital role in mariculture.","B. Seafood farming can sometimes benefit biodiversity.","C. Mariculture's impacts can be eliminated with technology.","D. There isn't a single global way to expand seafood farming."],"D","no universal solution，南太平洋与欧洲海岸做法不同。",["推理判断","说明文","海水养殖","因地制宜"],WN),
rq(32,WND,"What does the contrast in paragraph 1 show?",["A. Inborn traits define our capacity for virtues.","B. Personality shapes how one responds to situations.","C. Most people tend to offer support to those in need.","D. Moral judgment influences our reactions to suffering."],"B","冷漠者忽视、同情者行动，品格塑造应对方式。",["推理判断","议论文","品格特质","对比论证"],WN),
rq(33,WND,"Why does the author give several versions of Samantha's story?",["A. To prove small actions determine honesty.","B. To explain virtues require broad consistency.","C. To show virtues bring professional reputation.","D. To reveal virtues affect one's decision-making."],"B","层层加码仍不足，美德须在生活各领域一贯体现。",["目的判断","议论文","诚实美德","例证论证"],WN),
rq(34,WND,"What is the author's attitude towards developing character?",["A. Skeptical.","B. Unconcerned.","C. Hopeful.","D. Cautious."],"C","character is malleable，日常选择逐步塑造自我，态度积极希望。",["观点态度","议论文","品格塑造"],WN),
rq(35,WND,"Which of the following can be the best title for the text?",["A. How to Develop Moral Virtues","B. Samantha: A Model of Honesty?","C. Character Traits: Born or Made?","D. The Complexity of Being Virtuous"],"D","全文论做有德之人并不简单，D概括最准。",["标题归纳","议论文","品格美德"],WN),
sq(36,WN7,WN7O,"A","家务不止清洁，益处更深，引出同理心。",["家务劳动","同理心","段落衔接"],WN),
sq(37,WN7,WN7O,"B","下文routine/structure/rhythm，家务强化结构。",["家务劳动","生活规律","主题句"],WN),
sq(38,WN7,WN7O,"E","认知发展后接better self-managers，再展开记忆与情绪调节。",["家务劳动","认知发展","自我管理"],WN),
sq(39,WN7,WN7O,"F","幼儿简单任务后转older children and teens复杂任务。",["家务劳动","年龄适宜","转折衔接"],WN),
sq(40,WN7,WN7O,"C","忙时可退一步，与后文lean into opportunities呼应。",["家务劳动","忙碌生活","让步衔接"],WN),
]))

# ---------- 2 渭南写作 ----------
PAPERS.append(dict(
file="2026-weinan-writing-english.json",pid="mock-2026-weinan-writing-english",
province="陕西渭南（二模）",year=2026,grade="高三",duration=40,totalScore=40,
title="2026渭南高三二模英语写作2题：年度关键词展板+读后续写Rusty重逢",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/Pgv6JBpg",
note="渭南二模写作2题入库：应用文My Word of the Year班级展板说明（15分）+读后续写Daniel与Rusty芯片重逢（25分，原文与段首句齐全），满分40分时长40分钟为专项推定明示。范文逐题独立要点/情节复核一致。",
qs=[
wq(66,"假定你是李华，你班正在制作以“My Word of the Year”为主题的班级展板。请你为自己的展示写一段英文说明；内容包括：\n1. 你的年度关键词；\n2. 说明该词对你的意义。\n注意：1. 词数 80 左右；2. 可适当增加细节，使行文连贯。\nMy Word of the Year",
"My Word of the Year\nMy word of the year is fearless. This year has taught me that life rewards those who face challenges head-on and refuse to let fear hold them back. From giving presentations in front of the whole class to tackling the toughest assignments, there were countless moments when I felt nervous, uncertain, or even tempted to give up. Yet, I learned to act despite the fear, take risks, and push my limits.\nBeing fearless doesn't mean never feeling afraid — it means transforming fear into energy to grow, achieve, and embrace every opportunity with courage, energy, and determination.",
"关键词fearless/当众演讲攻坚作业等经历说明意义两要点全覆盖；含From...to...与transforming...into结构。",
["展板说明","年度关键词","无畏成长","个人感悟"],"展板说明：My Word of the Year（2026渭南二模）"),
cq(67,"""阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。
A Long Way Back
Growing up as an only child, Daniel Harper often wished he had someone to share his quiet afternoons with. His parents both worked long hours, and the house felt especially silent after school. Everything changed on his eleventh birthday when his aunt arrived with a small cardboard box. Inside it was a lively brown puppy with bright eyes and a constantly wagging tail. Daniel named the puppy Rusty.
From that day on, Rusty became Daniel's constant companion. Every afternoon, Rusty waited by the door for Daniel to return from school. The moment Daniel stepped inside, Rusty would jump up excitedly, circling him and barking happily.
They spent hours in the backyard playing fetch or simply lying on the grass together. Whenever Daniel felt upset about school or friends, Rusty seemed to understand. The dog would quietly sit beside him, resting his head on Daniel's knee. To Daniel, Rusty was more than a pet — he was family.
But when Daniel was fifteen, things suddenly changed. His mother was offered a job in another city, and the family had to move into a small apartment that did not allow pets. For weeks, Daniel tried to persuade his parents to keep Rusty, but the rules were strict. In the end, the family made the painful decision to leave Rusty at a local animal rescue center, hoping someone kind would adopt him.
Daniel still remembered the day clearly. Rusty kept wagging his tail, thinking it was just another trip outside. Daniel hugged him tightly before leaving, promising in a whisper that he would never forget him. Rusty had been given a microchip at the vet when he was a puppy, but after that day, Daniel never heard anything about him again.
Years passed. Daniel grew up, finished college, and eventually became a teacher. One weekend, while helping his students with a community service project at a local animal shelter, he noticed an older dog resting quietly in a corner. The dog's fur was now a little gray, but something about him seemed familiar.
注意：续写词数应为150左右。
Para.1 When Daniel walked closer, the dog slowly stood up and stared at him.
Para.2 After thinking for a moment, he asked the staff if the dog had a microchip.""",
"When Daniel walked closer, the dog slowly stood up and stared at him. Then, surprisingly, the dog's tail began to wag. Daniel knelt down, his heart suddenly beating faster. The dog stepped forward and gently placed his head against Daniel's arm, just as Rusty used to do long ago. It felt like meeting an old friend he had lost many years before. The shelter staff explained that the dog had been rescued from another town and that they didn't know much about his past. Still, Daniel couldn't shake the strange feeling that this dog might somehow be Rusty.\nAfter thinking for a moment, he asked the staff if the dog had a microchip. A few minutes later, the staff member returned with the scanner results. Daniel watched nervously as the numbers appeared on the screen. When they compared the number with the old record Daniel had kept for years, they realized something unbelievable. The numbers were exactly the same. Daniel stood there in stunned silence before finally laughing with relief. After all those years, Rusty had somehow found his way back to him. This time, Daniel made sure they would never be separated again.",
"第一段老狗摇尾贴头如当年Rusty、工作人员不知来历；第二段芯片号码与旧记录一致确认重逢、永不分离，段首句衔接与人宠情深主题一致；含独立主格与that宾语从句。",
["人宠情深","动物收容所","芯片重逢","情节衔接","主题升华"],"读后续写：Rusty重逢（2026渭南二模）"),
]))

# ---------- 3 清远一模阅读+七选五 ----------
QY="清远一模"
QYA="""Eco-Explorers Summer Camp 2027
Eco Explorers is our series for 8—14 year olds! Our Summer Camp is back: join us daily for outdoor adventures, learning about local wildlife.
Our Eco-Explorers Summer Camp will run for 4 days from Wednesday 21 July to Saturday 24 July. Young people will learn how to identify, record and understand wildlife around them. During the week, they will take part in practical conservation activities and also learn how to share their knowledge with others!
Programme
Day 1 Investigating plants. Take a closer look at the trees and other plants around the public green space.
Day 2 Navigating (导航) and wayfinding. Understand how to navigate around open spaces and safely explore wild spaces.
Day 3 Investigating invertebrates (无脊椎动物). Compare the wildlife living in different habitats.
Day 4 Engaging in conservation activities. Assist with habitat management activities and learn how to use art and creative skills to engage the community with nature.
The daily camp runs from 09:30 to 15:30, with scheduled breaks and social activities. All sessions are guided by the centre's Education and Lifelong Learning Manager and a professional volunteer team.
Ticket Pricing
General Admission £120 Covers all activities during the four-day camp for children.
Discounted Admission £60 Available only to children aged 8—10, with limited spaces. A maximum of one discounted place per family.
According to the payment policy, if you cancel within two weeks before the camp starts, you cannot get all your money back. Under certain conditions, participants can rebook similar environmental activities."""
QYB="""Working from home meant I was always "at the office", and it could be hard for me to find boundaries. E-mails arrived at a fast clip the moment I hung up the phone. That afternoon I would never have considered breaking for lunch, had it not been for my dog, Mason, who was barking for a walk.
"It's going to have to be a quick one," I said. We headed down the long road, where I could just hear a small stream running alongside it. Mason sniffed (嗅) along its edge, taking in nature's blessings, while I was still planning the rest of my afternoon in my head: finish those e-mails, then one more phone call, maybe two.
On our way back, Mason ran to something in the tall grass. "What did you find?" Looking down, I saw a good-sized turtle. Instead of hiding inside its shell, it held its head high on its outstretched neck, as if proud of the progress it was making. Every short-legged step was purposeful. It had a destination in mind, and it moved at its own pace, calm and steady. Something in me slowed to the speed of its crawl (爬).
Back inside, I had barely started on my e-mails when the screen went black — the whole area had gone dark, and the power would not return for hours. Frustrated, I blamed the turtle. I sat near the window, where a little light still came in. Without the low sound of the computer, the house was quiet, Mason rested at my feet and birds sang outside. After sunset, we walked to the stream and watched the moonlight dancing on the water. I felt the same quiet fascination I had felt earlier. Perhaps the turtle had been delivering a message: time is not only for racing against. It is also a gift to enjoy.
The electricity was back on by morning, and I awoke refreshed. Mason was quite surprised when I suggested an afternoon walk — before he did."""
QYC="""Restricting your eating to a nine-hour window each day and stopping all consumption four hours before you go to bed could be linked with a reduced risk of developing dementia (痴呆症) for overweight women, researchers have said. Results from a small randomised clinical trial were presented on Sunday at the annual meeting of the American Society of Nutrition in Maryland, looking at whether time-restricted eating could have any impact on dementia risk.
The study examined 47 women aged between 50 and 79 who were classed as overweight or obese (肥胖). All of the women were asked to reduce their intake of calories by 500 per day, with 25 of the participants asked to restrict their eating to a window of nine hours, while the rest continued to eat in the typical window with about 12 hours between their first and last food of the day. Those in the time-restricted group tended to eat only between 10 a.m. and 6 p.m., with an average window of 8.2 hours, compared with an average of 12.3 hours for the other group.
After six months, the participants had lost an average of 6.8 kg, with no difference between the two groups. However, those who ate only within the reduced nine-hour window showed significant improvements on spatial planning and problem-solving tests at the end of the weight loss programme compared with the performances of the other group. They also showed a trend toward fewer errors on memory and learning tests, but there was no significant difference in performance on multitasking or reaction time tests.
The researchers said that eating patterns may play a role in affecting the biological rhythms that govern our sleep, body temperature and hormone (荷尔蒙) release. They said that further studies in larger groups were needed to confirm the findings.
"Alzheimer's disease (阿尔茨海默症) and other forms of dementia have become more common as populations age, and women and people who are overweight or obese tend to face a higher likelihood of developing these conditions," researchers said. "Diet and other lifestyle factors have been linked to dementia risk, but few studies have examined whether modifying these factors can reduce that risk.\""""
QYD="""The Hawa Mahal, also called the Palace of Winds, stands in Jaipur, a city in India that suffers from extremely hot summers. This five-storey building built in 1799 has 953 windows arranged in a honeycomb pattern. These windows are not just for decoration; they form one of the oldest natural air conditioning systems in history.
When hot wind hits the building, the honeycomb lattice (蜂巢格栅) creates high pressure on the sunny side and low pressure on the shaded side. Because of this difference, outside air is pushed through the small openings into the rooms, while hot and stuffy air inside is pulled out through the openings on the other side. As air passes through the tiny holes, the Venturi effect (文丘里原理) makes it speed up. This produces a soft but steady wind that feels cool even when the air is very hot. In addition, the multiple lattice blocks most direct sunlight, so the inside stays much cooler than the street outside.
The palace rises like a pyramid, with each floor smaller than the one below. This design lets the upper walls shade the lower floors and stops hot air from collecting in the rooms. Instead of normal stairs, the palace uses gentle slopes (缓坡) which work like air passages: they guide hot air upward to openings at the top, where it can escape. The thick pink sandstone walls also help. They soak up heat during the day and slowly release it after sunset.
The main front of the building faces east, so it receives soft morning sunlight but avoids the intense afternoon heat.
Perhaps the most astonishing thing is that this building has no ordinary foundation. Its curved and leaning walls spread the weight through mathematical balance, and the open space near the base lets air move freely instead of getting trapped. Even when Jaipur's summer temperature reaches about 45°C, the Hawa Mahal remains comfortable without using any electricity. Long before air conditioning was invented, the builders understood geometry, airflow, and materials so well that they created comfort with stone. That's a valuable lesson in sustainable design: the most effective solutions are often written in wind, light, and shadow."""
QY7="""Regrets Are Good for You
We all have regrets, big and small. We wish we had left earlier, sent a different e-mail, or made a wiser choice. These feelings can be painful, and we often become victims of the past. __36__ In fact, we can learn to accept ourselves and use them to grow.
What you need to do is acknowledge your regrets. They are a common human experience. Some regrets about relationships, work or health can run deep. That doesn't mean you should ignore them. __37__ Then you can decide how much emotional power they have over you. Remind yourself that nobody makes all the right decisions at exactly the right moments.
Accepting the past also matters. It is easy to blame yourself for what happened, but you may be judging your past self with the knowledge you have now. A decision that seems wrong today probably made sense at the time. Actually, we did the best we could with what we knew. __38__
__39__ Regrets can be long-lasting and convincing. They draw you in and exhaust your energy. To break the habit, do not engage with them or try to eliminate them. Allow the memory to exist, but do not let it rule you. When negative thoughts return, breathe deeply, give out the negative emotion, and choose not to re-engage.
The most valuable lesson is to learn from your regrets and forgive yourself. Regrets can show what you value and motivate you to change. __40__ Forgiving yourself is not a sign of weakness.
By living purposefully rather than perfectly, you can turn regrets into positive change."""
QY7O=["A. The key is to recognize their existence.","B. That is the first step toward feeling better.","C. Focusing on perfection only exposes weaknesses.","D. Breaking the habit of overthinking is worthwhile.","E. But we should give ourselves permission to have them.","F. They can become valuable experiences that help you grow.","G. This can help you understand your past self and start healing."]
PAPERS.append(dict(
file="2026-qingyuan-reading-seven-english.json",pid="mock-2026-qingyuan-reading-seven-english",
province="广东清远（一模）",year=2027,grade="高三",duration=45,totalScore=45,
title="清远一模英语阅读13题+七选五5题：生态夏令营/乌龟慢生活/限时进食/风之宫殿/遗憾有益",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/9gyBWALD",
note="广东清远2026-2027学年第一学期普通高中供题训练（清远一模，2027届）阅读13题+七选五5题入库，每题2.5分满分45分时长45分钟为专项推定明示；完形语法超配额不收。跳过明示：24题A选项源页截断、34题选项为建筑图片源页无图无法忠实转录。逐题独立作答与原答案一致（21-23 CAB 25-27 ADB 28-31 DACB 32-33 DD 35 C 36-40 EAGDF）。",
qs=[
rq(21,QYA,"What is the main goal of the camp?",["A. To teach kids to plant trees nearby.","B. To guide kids to make friends in nature.","C. To lead kids to join in protection efforts.","D. To train kids to become wildlife researchers."],"C","识别记录野生动物并参与practical conservation activities，带领孩子参与保护。",["主旨大意","应用文","生态夏令营","自然保护"],QY),
rq(22,QYA,"What are campers expected to do on 22 July?",["A. Identify safe directions.","B. Study tiny creatures.","C. Develop creative skills.","D. Observe wild plants."],"A","7月21日Day1，22日Day2导航与辨向，识别安全方向。",["细节理解","应用文","活动日程","导航辨向"],QY),
rq(23,QYA,"What is the minimum cost for a family with 3 kids aged 8, 10 and 13?",["A. £240.","B. £300.","C. £320.","D. £360."],"B","折扣票£60限8-10岁且每户一张，60+120+120=300。",["推理判断","应用文","票价计算","数字推理"],QY),
rq(25,QYB,"What can we learn about the turtle from Paragraph 3?",["A. It advanced steadily at its own speed.","B. It hid secretly to keep itself safe.","C. It walked freely with no clear purpose.","D. It moved slowly to avoid being seen."],"A","destination in mind且moved at its own pace, calm and steady。",["细节理解","记叙文","乌龟","慢生活"],QY),
rq(26,QYB,"How did the author feel without the sound of the computer?",["A. Frustrated at her wasted time.","B. Delighted at the sudden break.","C. Worried about the unfinished work.","D. Relaxed in the quiet atmosphere."],"D","屋内安静、鸟鸣月光，quiet fascination中放松。",["推理判断","记叙文","停电感悟","情绪变化"],QY),
rq(27,QYB,"What does the author's experience show?",["A. Every dog has his day.","B. Stop and smell the roses.","C. Slow and steady wins the race.","D. The early bird catches the worm."],"B","时间不只是赛跑也是享受的礼物，停下来欣赏生活。",["主旨大意","记叙文","谚语理解","生活感悟"],QY),
rq(28,QYC,"What did the study focus on?",["A. The ideal eating window for overweight women.","B. The weight loss effect of time-restricted eating.","C. The link between obesity and dementia in women.","D. The effect of time-restricted eating on dementia risk."],"D","whether time-restricted eating could impact dementia risk。",["细节理解","说明文","限时进食","痴呆风险"],QY),
rq(29,QYC,"According to Paragraph 2, participants in the time-restricted group",["A. ate within a shorter period than required.","B. took typical food every day as planned.","C. followed their 12-hour eating rule strictly.","D. consumed fewer calories than the other group."],"A","要求9小时窗口实际平均8.2小时，比要求更短。",["细节理解","说明文","临床试验","数据对比"],QY),
rq(30,QYC,"What can be inferred about the time-restricted eating group?",["A. They improved their multitasking skills.","B. They lost more weight than the other group.","C. They performed better in handling difficulties.","D. They made fewer mistakes in response time tests."],"C","空间规划与problem-solving显著提升，处理难题更好。",["推理判断","说明文","认知测试","限时进食"],QY),
rq(31,QYC,"What do the researchers' words suggest?",["A. The test will be justified.","B. More research needs to be done.","C. More findings will be applied.","D. The results need to be reviewed."],"B","further studies in larger groups were needed。",["推理判断","说明文","科学研究","样本局限"],QY),
rq(32,QYD,"How do the honeycomb windows mainly help keep the palace cool?",["A. They block sunlight so no heat can enter.","B. They channel hot air upward so it can escape.","C. They cool incoming air through the Venturi effect.","D. They drive air exchange through a pressure difference."],"D","向阳面高压背阴面低压，压差推动空气交换。",["细节理解","说明文","风之宫殿","自然通风"],QY),
rq(33,QYD,'What does the underlined phrase "soak up" in Paragraph 3 mean?',["A. Give off.","B. Hold back.","C. Reflect on.","D. Take in."],"D","白天吸收热量日落后释放，soak up=take in。",["词义猜测","说明文","建筑材料","热量吸收"],QY),
rq(35,QYD,"What is a suitable title for the text?",["A. Hawa Mahal: The Magic of the Venturi Effect","B. Hawa Mahal: Honeycomb Windows Catching Wind","C. Hawa Mahal: A Unique Building Working with Nature","D. Hawa Mahal: The History behind Jaipur's Famous Palace"],"C","不用电靠几何气流材料与自然共生，C概括全文。",["标题归纳","说明文","可持续设计","风之宫殿"],QY),
sq(36,QY7,QY7O,"E","遗憾痛苦但应允许自己拥有，转折引出积极态度。",["遗憾管理","情绪接纳","转折衔接"],QY),
sq(37,QY7,QY7O,"A","不能忽视遗憾，关键是承认其存在。",["遗憾管理","正视遗憾","承上启下"],QY),
sq(38,QY7,QY7O,"G","接纳过去有助于理解过去的自己并开始疗愈。",["遗憾管理","接纳过去","因果衔接"],QY),
sq(39,QY7,QY7O,"D","本段总领：值得改掉过度思虑的习惯。",["遗憾管理","过度思虑","主题句"],QY),
sq(40,QY7,QY7O,"F","遗憾可成为宝贵经历助力成长。",["遗憾管理","自我宽恕","成长价值"],QY),
]))

# ---------- 4 清远写作 ----------
PAPERS.append(dict(
file="2026-qingyuan-writing-english.json",pid="mock-2026-qingyuan-writing-english",
province="广东清远（一模）",year=2027,grade="高三",duration=40,totalScore=40,
title="清远一模英语写作2题：半天计划投稿+读后续写Mike存钱买车",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/9gyBWALD",
note="清远一模（2027届）写作2题入库：应用文半天计划二选一投稿（15分，源页两篇范文取科创实践版）+读后续写Mike存钱买自行车（25分，原文与段首句齐全，源页两篇范文取第一篇），满分40分时长40分钟为专项推定明示。范文逐题独立要点/情节复核一致。",
qs=[
wq(66,"你校英文报就“每周半天计划”校外实践活动征求意见，请在“科创实践类（Science and Innovation Practice）”和“职业体验类（Career Experience）”两种活动类型中做出选择，并阐述理由。\n请你写一篇短文投稿。\n注意：(1) 写作词数应为 80 个左右；(2) 请按如下格式在答题卡的相应位置作答。\nMy Preference for Half-Day Programme",
"My Preference for Half-Day Programme\nOf the two activities for the Half-Day Programme, I choose Science and Innovation Practice without hesitation.\nTo begin with, Science and Innovation Practice allows us to take part in hands-on projects like building simple robots, writing basic computer programs and doing chemistry experiments. Besides, it helps us develop creativity and problem-solving skills, which are important in modern society. What's more, compared with Career Experience, it is more interactive and energetic, giving us an opportunity to see how science is applied in real life. Admittedly, career experience activities also have value, but science practice better satisfies our curiosity and prepares us for the future.\nIn my view, it is a practical choice. It not only enriches our school life but also broadens our horizons. I hope my suggestion will be considered.",
"明确选科创实践/动手项目+创造力解题力+更互动三理由并让步对比，要点全覆盖；含which定语从句与compared with结构。",
["投稿","半天计划","科创实践","观点理由"],"投稿：My Preference for Half-Day Programme（清远一模）"),
cq(67,"""阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。
Mike's money disappeared like ice cream in July. No matter how much money he started with, he had a hard time holding on to it for more than a few days.
It wasn't that Mike didn't want to save money. He dreamed of buying a new bike and wanted to get a better phone. But every time he got his hands on some cash — from his weekly pocket money, or from doing extra chores around the house — it seemed to burn a hole in his pocket.
Last week, he saved up nearly 50 dollars. But then he went to the mall with his friends. They stopped at the arcade (游戏中心), and Mike couldn't resist playing a few games. Then they bought snacks. By the time he got home, he had less than 10 dollars left. He felt a familiar feeling of regret, but the feeling always faded by the next weekend.
His older sister, Megan, was the complete opposite. She had a savings account at the local bank and talked about something called compound interest (利息). Mike didn't really understand it, but he knew it meant she was making money just by leaving her money in the bank.
Mike's father always said, "It's not about how much you make. It's about how much you keep."
Mike nodded, but inside he felt hopeless. Saving money felt like suffering. He couldn't imagine waiting so long for something he wanted. He was beginning to think he was just the kid who couldn't save.
One Saturday morning, Mike's father handed him an envelope with a $100 bill, tapped the envelope and told Mike that the bike he wanted cost 160 dollars, and that if Mike could keep the $100 bill for a month without spending a cent, he would be rewarded with 50 dollars.
注意：(1) 续写词数应为 150 左右；(2) 请按如下格式在答题卡的相应位置作答。
At first, Mike carried the envelope everywhere, eager to spend.
A month later, Mike stood in front of the bike shop with his savings.""",
"At first, Mike carried the envelope everywhere, eager to spend. When his friends invited him to the mall and the arcade, he was strongly attracted by fun games and delicious snacks, struggling to hold back his desire. Nevertheless, the sight of the shiny new bike he had long dreamed of flashed across his mind. Recalling his father's promise, he regained his determination and politely declined his friends' invitation. To better resist temptation, he turned to Megan for help and accompanied her to the bank to deposit the money. Whenever the urge to spend money arose, he would remind himself of his goal, gradually overcoming his bad spending habit.\nA month later, Mike stood in front of the bike shop with his savings. Feeling nervous but excited, he could hardly believe his dream bike was finally within reach. After a month's effort, he had not only saved $100 and earned his father's reward, but also learned how compound interest made money grow. Proudly, he walked in and paid in full. Riding home on his new bike, he thought that with the money from extra chores, he could buy Megan a gift to thank her for her help. With three more months of effort, he could buy a better phone.",
"第一段拒商场诱惑、求助Megan存银行克服乱花习惯；第二段存满加奖励买车、懂复利、想谢姐姐，段首句衔接与自律存钱主题一致；含Whenever状语从句与not only...but also结构。",
["存钱自律","父子约定","复利","情节衔接","主题升华"],"读后续写：Mike存钱买车（清远一模）"),
]))

# ---------- 5 石室二诊阅读+七选五 ----------
SS="成都石室二诊"
SSA="""Once considered a gateway to hell, the Central America Volcanic Arc is now a playground for volcano enthusiasts from around the world. Whether you tackle several volcanoes on a single trip or take them on one by one, these four volcanoes in Central America are ready for adventurers to explore.
The Santa Ana Volcano in El Salvador
The Santa Ana Volcano, also known as Ilamatepec, is the highest volcano in El Salvador. Standing at 7812ft above sea level, it's the third-highest point in the country. Santa Ana's crater is one of the largest in the world. Guided tours are mandatory for a popular four-hour hike to the summit that offers stunning views of Lake Coatepeque and the Pacific Ocean.
Volcán Rincón de la Vieja in Costa Rica
Situated in a 54 sq mile national park, the expansive Volcán Rincón de la Vieja, which translates to "old lady's nook", is an hour and a half from the town of Liberia. Eruptions in 2021 have closed off hikes to the 6217ft summit. There are shorter hiking loops around the park and to other peaks in the region, such as Volcán Santa Maria, which measures 6286ft.
Barú Volcano in Panama
Located in the Chiriqui Highlands, the dormant (休眠的) volcano and its seven craters are a birdwatching paradise. About 250 species of birds call Parque Nacional Volcán Barú home, including the elusive quetzal. The hike takes 10 to 12 hours. A popular option for experienced hikers is to start a guided ascent at night so that you arrive at dawn and enjoy stunning views at sunrise. The dry season (February to April) is the best time to go.
Cerro Negro in Nicaragua
Just 160 years old, Cerro Negro is the youngest volcano in Central America. Reaching heights of 2388ft, the Nicaraguan volcano located just outside of Leon is one of the most active in the region. But that hasn't stopped a growing subset of people from hopping on specially designed boards and speeding down the black gravel slopes. Volcano surfing is exactly what it sounds like, trading out the water for rocks and ocean spray for plumes of ash. It's a perfect combination of pure joy and what most parents would call complete stupidity. Several agencies in the area offer tours to hike and surf the volcano."""
SSB="""When I first came across Hirono, he didn't really stand out to me. He was among several figurines (小塑像) put in a corner of Pop Mart's studio. Little did I know that was the beginning of a connection I had yet to realize.
It wasn't until I joined Pop Mart as a livestream host last July — part of my job was to familiarize myself with every IP in the company — that my true journey with Hirono began.
As I introduced Hirono to others, I began to appreciate the quiet charm hidden in his world. His expression is always sullen — drooping eyes, slouched posture, an almost "untouchable" aura. Not the cutest or most eye-catching look, I would say, but I came to realize that it's all a protective shell.
In him, I saw a reflection of myself: the loneliness and confusion that surface under life's pressure, and the indifferent masks we sometimes put on to cope with reality. Though I am usually an extrovert, cheerful and bubbly on the outside, the truth is that every story carries untold chapters. Through Hirono, I allow myself to feel the vast wilderness I rarely reach in my heart, and often I see my own emotions projected onto his figure.
One of my favorite series of Hirono is definitely "Echo". As a foreign student in China, homesickness quietly lingers in the background of my life. This series reminds me that these echoes of the past are not just fleeting shadows, but silent companions that resurface when I need them most, giving me strength and allowing me to break free from the weight of reality, even just for a moment. To me, Hirono is a friend who teaches me to embrace both the loneliness and the light within.
Working at Pop Mart has shown me that these toys are not merely figurines, but little "happy pills" that lift spirits and brighten days. Perhaps that is why Hirono continues to live in the hearts of so many young people — not only as a collectible, but as a gentle reminder that we are never truly alone."""
SSC="""At a rehabilitation center in Beijing, a 76-year-old man who once relied on a caregiver can now walk independently with the help of a robotic exoskeleton that learns his movement patterns. Such technologies, once considered science fiction, are becoming more common as China responds to the needs of its fast-aging population.
The eldercare robot industry is expanding quickly. Provinces such as Beijing and Jiangsu have released policy plans encouraging the adoption of intelligent robots in institutions and households. China has also led the creation of an international technical standard for eldercare robots, setting requirements for design and safety. Moreover, with over 310 million Chinese aged 60 or above, many seniors need support with mobility, daily activities, or emotional companionship. Robotics companies report increased inquiries as families search for reliable solutions for aging relatives.
While eldercare robots are still in the early stages of development compared to industrial robots, some users are already beginning to enjoy the convenience these technologies provide. Nursing homes in tech-centered cities like Shenzhen integrate robots that play chess with residents, provide mobility support, and deliver AI-assisted therapy.
Experts say eldercare robots still face multiple obstacles before they can be deployed on a large scale. On the consumer side, some seniors remain skeptical. "Robots are too cold and emotionless. I just can't accept them," said Qu Suling, a 66-year-old resident. "If a machine malfunctions, it could hurt me," she added. Another major hurdle is access to real-world data needed to improve algorithms and the user experience. To improve algorithms and user experiences, companies need large volumes of real-world training data, according to Ji Junjie, an algorithm specialist. "We have limited opportunities to enter seniors' homes or eldercare facilities," Ji said. The high prices of many eldercare robots represent another significant barrier, as they are well beyond the reach of most households.
Experts argue that breakthroughs in core technology, affordability, and data access are essential for eldercare robots to realize their potential. As China advances AI and robotics, these innovations may significantly support healthy aging and improve life for millions of older adults."""
SSD="""Readers may be familiar with the humorous idea that humans are only the third-cleverest species on Earth after mice and dolphins. But perhaps Douglas Adams should have included dolphins' cetacean cousins. In a paper just published in Open Mind, CETI researchers describe a strikingly human-like feature in whale communication. Sperm whales communicate using a series of clicks researchers call "codas", which look a lot like vowels in human languages.
For linguists, vowels are characterized by the free flow of air through a vibrating vocal tract. In contrast, consonants involve disruptions of the airflow. A vowel's basic pitch (technically called F0) is determined by the speaker's sex and body size. But by moving tongue and lips we shape the sound into higher-pitched "formants" (F1, F2, F3, etc.). Whether we hear an "ah" or an "ee" depends on the relationship between these formants.
To humans, sperm-whale codas do not sound like pitches at all; the clicks are much too infrequent and irregular. The clicks become a continuous tone only when they occur 20 to 40 times per second. But when the whales' silences were removed in software, the researchers could consider them as pitches nevertheless, and look more closely at their other qualities.
The next step was taken with the help of artificial intelligence (AI). The researchers used an AI system trained to learn human language to examine the codas. Gasper Begus, a linguist at the University of California and the study's lead author, says that the AI led them to study the pitch patterns of the clicks — ones that work like human vowel sounds.
Sure enough, the whale codas contained two sound patterns resembling those in the F1 and F2 formants of human vowels, but at a much lower pitch. Based on this resemblance, the researchers called them the a-coda and i-coda vowels. They even found that whales could produce diphthongs — two vowels gliding quickly from one to another, like the ah-ee sound in English words like "ride" and "time". The whales do all this often in what researchers call "conversations".
Exactly what the whales may be saying to each other remains unknown — although working that out is CETI's eventual goal. That will require a large body of vocalizations to study, as well as an equally big number of observations of how the animals behave and interact with each other."""
SS7="""As senior three students approach the crucial college entrance examination and look toward their future, the hot topics of 2025 have naturally become part of their concerns. Among these, the integration of AI into education and the changing workplace landscape stand out as two closely related issues.
For most seniors, the rapid development of AI represented by models like DeepSeek has already left traces in their study lives. __36__ Many "double first-class" (双一流) universities have employed localized versions of such AI tools, which will soon become part of campus life for college students. This technological change is not about replacing human learning but about improving the educational experience. __37__ It can help sort out learning materials, analyze weak points, and provide personalized learning suggestions, allowing students to focus more on critical thinking and creative exploration.
__38__ Young people today pay more attention to work-life balance, and emerging forms of employment such as "digital nomads" (数字游民) have sparked widespread discussions. Students should take action to adapt instead of passively accepting changes. The key to responding to these changes lies in cultivating core competencies that AI cannot replace. __39__ These abilities will enable them to adapt to the evolving job market and even leverage AI to create new opportunities.
The 2026 college entrance examination is approaching for millions of students. As the much-anticipated academic milestone draws near, every effort made today is laying the foundation for a better tomorrow. Whether it is understanding technological trends or clarifying career directions, staying informed about hot topics helps seniors better prepare for their upcoming college life and future careers. __40__ The youth should embrace changes with an open mind, meet challenges with a positive attitude, and write their own wonderful stories in the new era."""
SS7O=["A. AI has become an essential tool in modern education.","B. They may wonder how AI will affect their future studies.","C. After all, preparation is the best way to greet the unknown.","D. It is important for seniors to balance study and rest during this period.","E. Besides, the popularity of AI also brings changes in future employment.","F. Among them are critical thinking, emotional intelligence and innovative ability.","G. This educational digitalization trend is accelerating and reshaping learning ways."]
PAPERS.append(dict(
file="2026-shishi-reading-seven-english.json",pid="mock-2026-shishi-reading-seven-english",
province="四川成都石室中学（二诊）",year=2026,grade="高三",duration=47,totalScore=47.5,
title="成都石室二诊英语阅读14题+七选五5题：中美洲火山/Hirono/养老机器人/抹香鲸元音/AI与就业",
sourceName="四季读书网",url="https://sjds.net/630461.html",
note="四川省成都市石室中学2026届高三二诊模拟考试阅读14题+七选五5题入库，每题2.5分满分47.5分时长47分钟为专项推定明示；听力无录音稿、完形语法超配额不收。跳过明示：34题C/D两项均与原文相符（双解）跳过。逐题独立作答与原答案一致（21-23 BBC 24-27 DADA 28-31 BCDC 32-33 DB 35 D 36-40 BGEFC）；源页OCR瑕疵规范化明示。",
qs=[
rq(21,SSA,"Which activity is unique in Barú Volcano?",["A. Surfing.","B. Birdwatching.","C. Hiking.","D. Swimming."],"B","Barú是birdwatching paradise，250种鸟类栖息。",["细节理解","应用文","火山旅游","观鸟"],SS),
rq(22,SSA,"Which place is recommended for racing down slopes?",["A. Barú Volcano in Panama","B. Cerro Negro in Nicaragua","C. The Santa Ana Volcano in El Salvador","D. Volcán Rincón de la Vieja in Costa Rica"],"B","Cerro Negro可踩板speeding down黑色砾石坡火山冲浪。",["细节理解","应用文","火山冲浪","旅游推荐"],SS),
rq(23,SSA,"What do the four volcanoes in Central America have in common?",["A. They offer the stunning sunset.","B. They are situated in national parks.","C. They are suitable for hikers.","D. They are full of pure joy."],"C","四座火山均提hike/hiking loops，适合徒步者。",["归纳判断","应用文","火山徒步","共同点"],SS),
rq(24,SSB,"What made me become interested in Hirono?",["A. My first encounter with Pop Mart.","B. My experience as a foreign student.","C. My appreciation for its eye-catching look.","D. My opportunity to work with Pop Mart."],"D","入职Pop Mart做直播、向他人介绍Hirono后才真正产生兴趣。",["细节理解","记叙文","潮玩IP","职业经历"],SS),
rq(25,SSB,"How did I resonate with Hirono?",["A. Their true selves were hidden from others.","B. They wore cheerful looks on their faces.","C. They were indifferent to the reality.","D. They were protected by their followers."],"A","Hirono阴沉外壳与作者开朗面具下都藏真实自我。",["推理判断","记叙文","情感共鸣","保护壳"],SS),
rq(26,SSB,'Why is "Echo" my favorite series?',["A. It offers me a permanent escape from reality.","B. It symbolizes the rebellious spirit of the youth.","C. It makes me feel nostalgic for my hometown.","D. It empowers me to get away from life pressure."],"D","Echo给力量让人break free from weight of reality。",["细节理解","记叙文","思乡慰藉","情感支持"],SS),
rq(27,SSB,"What's my purpose of writing this passage?",["A. To share a philosophy of life taught by Hirono.","B. To promote the sales of figurines in Pop Mart.","C. To increase the exposure of Hirono in the media.","D. To tell how to choose favorite toys in Pop Mart."],"A","分享拥抱孤独与光亮、玩具如happy pills的人生感悟。",["写作目的","记叙文","人生感悟","情感陪伴"],SS),
rq(28,SSC,"Which major factor contributes to the rapid development of eldercare robots in China?",["A. A decline in traditional medical services.","B. Policy support and rising demand.","C. Financial investment in eldercare centers.","D. Joint efforts made by many provinces."],"B","政策计划+国际标准与3.1亿老人需求共同推动。",["细节理解","说明文","养老机器人","政策需求"],SS),
rq(29,SSC,"Which is NOT the barrier to the large-scale application of eldercare robots?",["A. Insufficient access to real-life usage.","B. High prices which are unafordable.","C. Lack of promotion from high-tech firms.","D. Distrust and hesitation from the elderly."],"C","障碍为老人不信任、真实数据难获取、价格高，未提推广不足。",["细节理解","说明文","养老机器人","应用障碍"],SS),
rq(30,SSC,"What can be inferred about the future of eldercare robots?",["A. They will replace human caregivers in the short term.","B. Their development will slow down as prices increase.","C. They may be more popular with younger population.","D. They can greatly improve the lives of older adults."],"D","突破后support healthy aging、improve life for millions。",["推理判断","说明文","养老机器人","健康老龄化"],SS),
rq(31,SSC,"Which is a suitable title for the text?",["A. High-Technology is Used in Medical Care","B. The Elderly Weigh the Use of Elderly Robots","C. Robotics Elderly Expands with Aging Population","D. An Old Man Benefits from Elderly Robot Industry"],"C","老龄化背景下养老机器人产业扩张，C概括全文（源题C项措辞原样保留）。",["标题归纳","说明文","养老机器人","老龄化"],SS),
rq(32,SSD,"Why does the author refer to Douglas Adams's joke about mice, dolphins and humans?",["A. To illustrate a point","B. To give an example","C. To make a comparison","D. To introduce a topic"],"D","以聪明物种玩笑引出抹香鲸类人交流话题。",["目的判断","说明文","抹香鲸","开篇引入"],SS),
rq(33,SSD,'What does the word "disruptions" underlined in paragraph 2 mean?',["A. complete stops","B. breaks in flow","C. increases in speed","D. extra energy"],"B","辅音涉及气流的阻断，disruptions=breaks in flow。",["词义猜测","说明文","语音学","元音辅音"],SS),
rq(35,SSD,"What can we infer about the CETI researchers from the last paragraph?",["A. They have paid more attention to the whales' vocalizations than to their behaviors.","B. They have uncovered the nature of the whales' social behaviors and interactions.","C. They will decode the whales' calls by observing their behaviors and interactions.","D. They will carry out more research to better understand the whales' conversations."],"D","鲸语含义未明，需大量发声与行为观察继续研究。",["推理判断","说明文","抹香鲸","科学研究"],SS),
sq(36,SS7,SS7O,"B","AI已留痕迹，学生好奇其如何影响未来学习。",["AI教育","未来学习","疑问衔接"],SS),
sq(37,SS7,SS7O,"G","教育数字化趋势加速重塑学习方式，后接整理资料等功能。",["AI教育","数字化趋势","承上启下"],SS),
sq(38,SS7,SS7O,"E","Besides转入AI普及带来的就业变化。",["AI就业","职场变化","递进衔接"],SS),
sq(39,SS7,SS7O,"F","Among them列举批判思维、情商与创新力。",["核心能力","AI不可替代","列举衔接"],SS),
sq(40,SS7,SS7O,"C","准备是迎接未知的最好方式，收束全文。",["高考备考","拥抱变化","总结衔接"],SS),
]))

# ---------- 6 石室写作 ----------
PAPERS.append(dict(
file="2026-shishi-writing-english.json",pid="mock-2026-shishi-writing-english",
province="四川成都石室中学（二诊）",year=2026,grade="高三",duration=40,totalScore=40,
title="成都石室二诊英语写作2题：美食文化节邀请+读后续写Penny与Sunny",
sourceName="四季读书网",url="https://sjds.net/630461.html",
note="成都石室二诊写作2题入库：应用文中外美食文化节邀请留学生Tom（15分）+读后续写Aidan与Penny写作互助（25分，原文与段首句齐全），满分40分时长40分钟为专项推定明示。范文逐题独立要点/情节复核一致。",
qs=[
wq(66,"假定你是校学生会成员李华，学校计划举办“中外美食文化节”(Chinese and Foreign Food Culture Festival)，请给留学生 Tom 写一封邮件，内容包括：\n1. 活动时间、地点；\n2. 活动内容。\n注意：1. 写作词数应为 80 个左右；2. 请按如下格式在答题卡相应位置作答。\nDear Tom,\nI'm Li Hua from the Student Union.\nYours sincerely,\nLi Hua",
"Dear Tom,\nI'm Li Hua from the Student Union. I'm writing to share with you some details about the upcoming festival with the name of Chinese and Foreign Food Culture Festival, which will be held this Friday from 3 p.m. to 6 p.m. on the school playground.\nIt's a great chance to explore diverse cuisines. At the festival you can taste delicious food from different countries. There will also be cooking shows where chefs are to demonstrate their food-making skills, and a sharing session for everyone to talk about food cultures from their hometowns.\nWe hope you can join us and share with us your country's food culture. Looking forward to your reply!\nYours sincerely,\nLi Hua",
"周五下午操场时间地点/品尝各国美食+厨艺展示+分享会内容两要点全覆盖；含which与where定语从句。",
["邀请信","邮件","美食文化节","文化交流"],"邀请信：中外美食文化节（2026成都石室二诊）"),
cq(67,"""阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。
I headed to the library for my favorite after-school activity: Writing Club. Today, Miss Lisa, our writing club leader, was going to ask us to share our competition entries with a critique partner. A critique means giving helpful feedback so someone can tell their best story.
My critique partner was Penny. When I handed my story to her, I was nervous. I had no problem coming up with great story ideas, but I did have problems with spelling. And grammar. And punctuation. By contrast, Penny always got perfect scores on these.
Penny didn't look at me as she pushed her story toward me. I read it without stopping. Why did she seem worried about such an incredible story? It was about a dog named Sunny who saved a family from a flooding river on a stormy night. "I don't have any suggestions. It's perfect! You'll definitely win a prize in the competition!" I told her. "Yours too, Aidan," she mumbled, passing mine back without a smile.
When Miss Lisa called it a day, Penny looked relieved. She jumped up, grabbed her backpack, and everything fell out. She quickly shoved her stuff back in and hurried out of the library. I noticed a book under the table. It must have fallen out of Penny's bag. I flipped through the book, titled Sunny the Brave. It was just like Penny's story! I couldn't believe it — Penny had copied the idea!
I felt angry for a moment, but soon I calmed down. I remembered that my job as her critique partner was to give helpful feedback, not to make her feel bad. But what should I say to her? I kept thinking about Penny and her story as I walked home. When I got back, Mom was in the kitchen making dinner with Dad. Dad was chopping vegetables into perfect shapes, and Mom was stirring a sauce on the stove. I realized that Mom and Dad had different skills, which made them a great creative team. With Dad's attention to detail and Mom's sense of adventure, their dinners always turned out delicious.
注意：1. 续写词数应为 150 左右；2. 请按如下格式在答题卡的相应位置作答。
At school the next morning, I held out the book to Penny, saying "You dropped this."
Suddenly, I thought of how my parents cooked together and an idea popped into my mind.""",
"At school the next morning, I held out the book to Penny, saying \"You dropped this.\" Her face reddened as she quietly explained that she had borrowed it for inspiration. \"I thought my ideas were dull, and grammar's my only strength,\" she said. I smiled, \"Your grammar is amazing, and your Sunny story is full of emotion! Although I'm not good at spelling or grammar, I love creating stories. Both of us are remarkable.\"\nSuddenly, I thought of how my parents cooked together and an idea popped into my mind. I suggested, \"Let's be a team — you fix my grammar, and I'll flesh out your plot. As my parents do, we can mix your precision with my creativity.\" Penny's eyes brightened. She looked up, surprised, and agreed. \"But why forgive me for copying?\" she asked. \"Friends grow together,\" I said. We opened our notebooks, using the book as a spark to rewrite her story. When we work as a team, inspiration grows into something we create together.",
"第一段Penny脸红坦白借灵感、Aidan肯定其语法与情感；第二段如父母做菜般组队互补重写，段首句衔接与合作成长主题一致；含Although让步从句与using现在分词。",
["写作俱乐部","同伴互评","合作互补","情节衔接","主题升华"],"读后续写：Penny与Sunny（2026成都石室二诊）"),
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
    keys=["Weather and Climate in Your Neighborhood","I Survived series","mariculture",
      "My Word of the Year","Daniel Harper","Eco-Explorers Summer Camp","Hawa Mahal",
      "Regrets Are Good for You","Half-Day Programme","burn a hole in his pocket",
      "Central America Volcanic Arc","Hirono","eldercare robot","sperm whales communicate",
      "Chinese and Foreign Food Culture Festival","Sunny the Brave"]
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
        idx['batch']=("v9.78 Lane A（2026-12-12，分支v978-mock-eng，基线237d90c）英语扩库新增6套/63题："
          "渭南二模阅读15/七选五5+写作2（年度关键词/Rusty重逢）"
          "+清远一模阅读13/七选五5+写作2（半天计划/Mike存钱）"
          "+成都石室二诊阅读14/七选五5+写作2（美食文化节/Penny互助）；"
          "听力无稿完形语法超配额、清远24截断与34图选项缺失、石室34双解跳过明示，"
          "双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.78 Lane A英语：阅读+42、七选五+15、应用文+3（展板说明/投稿/邀请信）、读后续写+3；跳过明示：三整卷听力无录音稿与完形语法超配额不收、清远24题A选项截断与34题建筑图片选项源页无图、石室34题C/D双解、广州名校联盟存量已收不重复。")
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
