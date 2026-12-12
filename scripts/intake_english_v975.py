#!/usr/bin/env python3
"""v9.75 Lane A 英语扩库 基线2fddccb 527套/8575题(英语配额4174/5000,写作373/800,阅读841/1400,听力435/600)。
新增6套58题:湖北八校联考听力20(带录音稿,无音频)+阅读15(A作家博物馆/B书法与身份/C个人理财课/D城市农业碳足迹)
+写作2(标志设计分享信+读后续写Popsicle Kids);湖南二模应用文A5(常德农产品邀请/张家界节日展邀请/怀化未来计划征文/娄底护眼演讲/长沙机器人分享)
+应用文B4(岳阳文旅推荐/长郡音乐会劝说/永州课外阅读图表征文带SVG/湘潭二胡小提琴商讨);
新闻报道阅读3篇12题(常州Lagos公园/徐州大学养老/南通拉贝日记身份确认)。
来源:言德育才湖北八校整卷公开页;夜雨聆风公开预览91465914(湖南二模应用文,前8页)/91415877(新闻报道专练,前10页取前3篇)。
跳过明示:湖北完形15+语法填空10超配额不收,七选五5接近配额(350/400)本批不收;
湖南湘潭一中Safe Trip图表题范文仅明示38/30/20三类、余类无法忠实重绘跳过,预览未展示8页不入;
新闻专练第4篇起预览后段本批未收;合肥一模公开页OCR乱码(西里尔字母混排)未收;
91432129/91432031/91433660等存量已用专题不重复收。双验:逐题独立作答/要点复核与原答案一致。
源页瑕疵明示:湖北Q3选项源作At 2:0 p.m.疑漏0按2:00录入,Q17-20指令源作回答18到20题按17-20录入,
应用文分值题面15分而答案页作10分按题面15分,阅读每题2分按原卷录入。"""
import json,os,collections,glob
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source,figure=None):
    d=dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,analysis=analysis,tags=tags,source=source)
    if figure: d['figure']=figure
    return d
L=["听力","听力理解","对话理解"]
R=["阅读理解"]
W=["应用文写作","书面表达","应用文"]
C=["读后续写","书面表达","记叙文续写"]
# ---------- 1 湖北八校听力20 ----------
T1="Text 1\nW: Everyone's sleeping, Francis. Please, keep your voice down.\nM: Sorry. I didn't realize the little ones were sleeping. I just wanted to let you know that I'm back.\nW: OK.\n"
T2="Text 2\nW: Would you please come to my office at five o'clock this afternoon?\nM: Can I meet you tomorrow instead? My son will be home from school at 5:30 p.m. I must finish this report before then.\n"
T3="Text 3\nW: May I come to see you at 3:00 p.m. this afternoon, Professor White?\nM: I'm sorry, Sally, but I'm meeting my students then. The meeting will last about half an hour. Why don't you come at 3:30 p.m.?\nW: OK, no problem.\n"
T4="Text 4\nW: How is your broken leg after the operation?\nM: Oh, Dr. Smith, it's recovering well. I couldn't walk on it two weeks ago, but yesterday I managed to get to the school and go back. The medicine you gave me really works.\nW: That's not bad. It's only a month since the accident on the field.\n"
T5="Text 5\nM: Excuse me, I'm trying to find the art gallery. Is it near here, do you know?\nW: I'm sorry. I'm a visitor here as well. I'm just waiting for my husband to take a photo.\nM: OK, thanks anyway. I'll go into one of the shops and ask.\n"
T6="Text 6\nW: Max, the sales department called and said something about a broken air conditioner. Unfortunately, a meeting with important customers starts right after lunch and they want to make sure it works properly before the meeting. Can you go and see if you can fix it?\nM: Oh, I have a couple of urgent repairs first thing this morning. Broken lights, broken copy machines and things. Can you check if someone can stay around until twelve noon or so? I should be able to look at it right before lunch time.\nW: I'll call and find out. I'll let you know in a while.\n"
T7="Text 7\nW: Excuse me, Dr. Darren, we are planning to have a party next Friday. Which room could we use? Ah, we are expecting around 300 people. Dr. Dennis suggested the Pine Room, but there are too many used books inside and it can only hold 250 people. What would you suggest?\nM: One moment, please. I would suggest the White Room. It can hold 350 people at the most. Besides, it was newly decorated. Is it okay?\nW: Sure. Thank you.\nM: What time will you need it?\nW: I believe that six to ten p.m. would be okay.\nM: OK. It's all yours during those four hours.\nW: Thank you very much. Oh, Dr. Darren, would you please join us in the party on that day?\nM: I'd like to, but I'm afraid I can't. I have to work on a speech with Dr. Miller that night.\n"
T8="Text 8\nW: City Pizzas, can I help you?\nM: Hello, my name's Henry Cox. I'm calling you because you delivered our pizzas five minutes ago, but you haven't sent the number I ordered.\nW: Oh, that's surprising. Can you give me your order number please?\nM: Yes, it's 1049.\nW: Well, let me check our records. I've got down that you wanted 13 pizzas. Just...\nM: Did you say 13? I ordered 30, not 13. No wonder we haven't got enough.\nW: I'm very sorry about that. So you're missing 17 pizzas, aren't you?\nM: That's right.\nW: How about sending you all 30 this time? And they will all be hot.\nM: That would be great. How to deal with the 13 ones we have here? Shall we give them back?\nW: No, you keep them and we won't charge you for them. It's obviously our mistake.\nM: Thank you very much.\nW: Thank you for your understanding, Mr. Cox. We apologize for the mistake again. Bye.\n"
T9="Text 9\nM: Can I ask you a favor?\nW: What is it, Sam?\nM: Well, I was just wondering if you could help me with my history lessons because I've been absent for three days.\nW: Sure, why were you absent for so long?\nM: I was pretty sick after my trip to London, so the doctor suggested that I should not attend classes for a couple of days in order to rest. And my father helped me ask for sick leave. I decided to ask for your help because you always get good grades in history.\nW: I'm sorry to hear that you were sick, Sam. Don't worry, I'll help you out. Where should we start? What is the last topic you have in your notes?\nM: Let me see. I do recall that the last notes I have are about the wars between Athens and Sparta. I missed pretty much everything that came after that period in history.\nW: OK, there is a lot of information to cover then.\nM: So what time is convenient for you? Then I'll come to your home, say six p.m.?\nW: We'd better start an hour later because we usually have dinner at that time.\nM: Okay.\n"
T10="Text 10\nGood afternoon, I would like to tell you about Madame Tussauds Museum before taking you around. First, let me give you some information about the tickets. Well, our most popular ticket is 39 pounds. With that, you can also visit three more of London's most popular top attractions. The standard price that you have to pay when visiting four attractions is 55 pounds. Madame Tussauds has a long history. It was started by a lady who worked for the French king. She was an art teacher. Here you can see life-sized figures of the most famous people in the world, like David Beckham, the footballer, or the Queen of England. Madame Tussauds is not only in London. The second Madame Tussauds opened in Amsterdam in 1992, and now there are museums in Las Vegas, Hollywood and New York. In 2008 the fourth American Madame Tussauds opened in Washington. After you visit, you can buy some gifts from the museum shop, and if anybody is hungry, there is a cafe and some great eating places in Baker Street. The museum is open seven days a week and you can see the times in the guidebook of the museum, which I will give you in a minute.\n"
def lq(no,text,q,opts,ans,ana,tags,src):
    return Q(no,"听力",1.5,text+q,opts,ans,"录音稿核对+独立作答一致："+ana,L+tags,src)
PAPERS.append(dict(
file="2026-hubei-baxiao-listening-english.json",pid="mock-2026-hubei-baxiao-listening-english",
province="湖北（八校联考）",year=2026,grade="高三",duration=20,totalScore=30,
title="2026届湖北八校联考一模英语听力20题（带录音稿，无音频）",
sourceName="言德育才",url="http://www.yandeyc.com/daan/20251026222952.html",
note="2026届湖北省八校联考高三上学期一模英语听力部分20题入库，题干含完整录音稿，无音频文件（注明无音频，靠录音稿核对）；同卷阅读15题与写作2题另套入库，七选五接近配额、完形语法超配额不收。Q3选项源页作At 2:0 p.m.疑漏0按2:00录入明示；Q17-20指令源页作回答18到20题按17-20录入明示。每题1.5分满分30分时长20分钟按原卷。逐题独立作答与原答案一致。",
qs=[
lq(1,T1,"1. What is the woman asking the man to do?",["A. Get home early.","B. Speak more quietly.","C. Go to sleep immediately."],"B","孩子们在睡觉，女士请男士keep your voice down，即说话小声些。",["请求","细节理解","家庭场景"],"湖北八校听力第1题"),
lq(2,T2,"2. What is the man going to do first?",["A. Have a meeting with the woman.","B. Pick up his son from school.","C. Work on a report."],"C","男士须在儿子5:30到家前finish this report，先做报告。",["计划安排","细节理解","时间推理"],"湖北八校听力第2题"),
lq(3,T3,"3. When will the woman meet with Professor White?",["A. At 2:00 p.m.","B. At 3:00 p.m.","C. At 3:30 p.m."],"C","教授3点见学生约半小时，改约3:30，女士同意。选项A源页作2:0疑漏0明示。",["时间计算","预约","细节理解"],"湖北八校听力第3题"),
lq(4,T4,"4. Where are the speakers?",["A. At school.","B. In a hospital.","C. On the field."],"B","谈术后断腿恢复、药物效果，对话发生在医院。",["地点推断","就医场景","细节理解"],"湖北八校听力第4题"),
lq(5,T5,"5. What is the probable relationship between the speakers?",["A. Strangers.","B. A couple.","C. Shopkeeper and customer."],"A","男士问路、女士自称也是游客等丈夫拍照，两人是陌生人。",["人物关系","问路","推断"],"湖北八校听力第5题"),
lq(6,T6,"6. What is broken in the sales department?",["A. A light.","B. An air conditioner.","C. A copy machine."],"B","销售部broken air conditioner，灯与复印机是其他紧急维修的干扰项。",["细节理解","维修","干扰项辨别"],"湖北八校听力第6题"),
lq(7,T6,"7. What is Max going to do first?",["A. Deal with other urgent repairs.","B. Entertain important customers.","C. Arrange a lunch appointment."],"A","Max今早先处理a couple of urgent repairs，午饭前再修空调。",["先后顺序","细节理解","工作安排"],"湖北八校听力第7题"),
lq(8,T7,"8. How many people are expected to attend the party?",["A. About 250.","B. About 300.","C. About 350."],"B","expecting around 300 people；250是Pine Room容量、350是White Room容量。",["数字辨别","细节理解","聚会安排"],"湖北八校听力第8题"),
lq(9,T7,"9. Why can't the party be held in the Pine Room?",["A. It is a bit far.","B. The decoration isn't good.","C. There's not enough room."],"C","Pine Room旧书太多只能容250人，不够300人用。",["原因理解","细节理解","场地选择"],"湖北八校听力第9题"),
lq(10,T7,"10. What will Dr. Darren do next Friday night?",["A. Work on a speech.","B. Take part in a party.","C. Listen to a report."],"A","Darren当晚要与Miller博士work on a speech，无法参加聚会。",["计划安排","细节理解","婉拒邀请"],"湖北八校听力第10题"),
lq(11,T8,"11. Why does the man make the call?",["A. The quality of the pizzas is poor.","B. He got the wrong number of pizzas.","C. His delivery is seriously delayed."],"B","订30送13，数量不对，男士来电投诉。",["投诉原因","数字辨别","订餐场景"],"湖北八校听力第11题"),
lq(12,T8,"12. How does the woman solve the problem?",["A. Return the money.","B. Send the pizzas once more.","C. Take back the delivered pizzas."],"B","店方重送30个热披萨，已送13个免费保留不收回。",["解决方案","细节理解","投诉处理"],"湖北八校听力第12题"),
lq(13,T8,"13. What is the woman's attitude toward the man's complaint?",["A. Annoyed.","B. Carefree.","C. Apologetic."],"C","女士多次I'm very sorry并致谢理解，态度歉意。",["态度推断","投诉处理","情感理解"],"湖北八校听力第13题"),
lq(14,T9,"14. What is the probable relationship between the speakers?",["A. Classmates.","B. Brother and sister.","C. Teacher and student."],"A","Sam请对方帮补历史课、对方成绩好，两人是同学。",["人物关系","校园场景","推断"],"湖北八校听力第14题"),
lq(15,T9,"15. Why did Sam miss some classes?",["A. He looked after his father.","B. He took a trip to London.","C. He asked for sick leave."],"C","伦敦之行后生病，医生建议休息、父亲帮忙请病假；旅行是病因非缺课直接原因。",["原因理解","细节理解","干扰项辨别"],"湖北八校听力第15题"),
lq(16,T9,"16. When will the speakers meet in the evening?",["A. At 5:00.","B. At 7:00.","C. At 6:00."],"B","Sam提议6点，女士因晚饭推迟一小时，即7点。",["时间计算","约定","细节理解"],"湖北八校听力第16题"),
lq(17,T10,"17. How much is the most popular ticket?",["A. 39 pounds.","B. 43 pounds.","C. 55 pounds."],"A","独白明说most popular ticket is 39 pounds；55是四景点标准价。选项补pounds明示。",["数字辨别","独白理解","票价"],"湖北八校听力第17题"),
lq(18,T10,"18. Who started Madame Tussauds Museum?",["A. A French king.","B. An art teacher.","C. A footballer."],"B","创始人是为法国国王工作的女士、职业art teacher。",["细节理解","独白理解","博物馆"],"湖北八校听力第18题"),
lq(19,T10,"19. Where is the fourth Madame Tussauds Museum?",["A. In London.","B. In Amsterdam.","C. In Washington."],"C","独白：2008年fourth American Madame Tussauds在Washington开业，按原答案C。",["细节理解","独白理解","地点辨别"],"湖北八校听力第19题"),
lq(20,T10,"20. What is the speaker about to do?",["A. Hand out some guidebooks.","B. Have a rest in a cafe.","C. Tour around the museum shop."],"A","结尾guidebook which I will give you in a minute，即将发指南。",["行动推断","独白理解","导游场景"],"湖北八校听力第20题"),
]))
# ---------- 2 湖北八校阅读15 ----------
PA="""A
Here are some museums in honor of famous writers you can visit.
The Shakespeare Birthplace Trust
William Shakespeare, perhaps the greatest playwright in English literature, is celebrated at the Shakespeare Birthplace Trust. You can visit his childhood home, explore exhibits about his life and works, and experience live performances in the Royal Shakespeare Theatre. You can also visit Anne Hathaway's house, where Shakespeare courted her.
Location: Stratford-upon-Avon, England
Reading suggestion: Macbeth
The Louisa May Alcott's Orchard House
Discover the literary legacy (遗产) of Louisa May Alcott, author of Little Women, at her former home, Orchard House. Explore the rooms where Alcott penned her famous novel and learn about the inspirations behind her beloved characters. There have been no major changes to the house, so the rooms look much the same.
Location: Concord, the US
Reading suggestion: Little Women
The Hans Christian Andersen Museum
Enjoy the fairy tales that have attracted generations at the Hans Christian Andersen Museum. Explore the life and imagination of the Danish author behind his short stories like The Little Mermaid. From the moment you step into the building, the exhibition takes you deeper into Andersen's fairy tales.
Location: Odense, Denmark
Suggested reading: The Little Mermaid
The Pablo Neruda House
Bury yourself in the poetry of Pablo Neruda, the Chilean poet. The Pablo Neruda House showcases his collection of art, poetry, and personal artifacts, offering a poetic journey through his life and creative expressions. I wish I knew Spanish well enough to read Neruda's works in his native language.
Location: Santiago, Chile
Suggested reading: Twenty Love Poems and a Song of Despair
"""
PB="""B
At the start of my first lesson in Chinese calligraphy, my teacher told me to write my name. After I put it down, he said, plainly: "Now I will teach you how to make it beautiful." I felt my breath catch.
Growing up in Singapore, I had an uneasy relationship with my Chinese name. My parents are ethnically Chinese but they didn't speak Mandarin. Unfamiliar with Chinese characters, they used fortune tellers to decide my name based on the ideal number of strokes (笔画) for each character, which was calculated for the best fortune. Chinese names can be truly poetic. Not mine. Embarrassingly, the characters for my Chinese name mean, roughly, "old," "barley" and "warm." My personal and cultural histories were messy knots.
When I arrived in America for college at 18, I embraced critical analysis and creative expression. It felt like a way to abandon the strict formalities that defined my early years in Singapore's high-pressure education system, and with it, perhaps, parts of my identity. Suddenly, I felt the need to present myself in a way that Americans would accept. I put on an American accent and set aside my Chinese name. Ultimately, after 14 years in the States, I decided to learn calligraphy. Why not get back in touch with my heritage, I thought.
In calligraphy, the idea is to replicate (复制) the old masters' techniques, thereby enhancing your own. Every week, my teacher would evaluate my writing. "You need to be braver," he once observed. "Your challenge is in producing a bold stroke." For years, I had prided myself on developing an image of integration and confidence despite deep insecurities, but my writing betrayed me.
I had been learning calligraphy to try to get in touch with my cultural roots, but what I was really seeking was a return to myself. That first lesson came with the terrific promise that what had been shameful in myself could be made beautiful — and that I could be the one to do that work. I know now that what calligraphy teaches me is not the value of replication but the possibility that I could know myself more fully.
"""
PC="""C
"Then would you invest short-term or long-term?" asks Jennifer Varga, a teacher at Memorial Middle School in New Jersey.
Personal-finance courses targeted at pupils are being popularized across America, promoted by rules requiring such instruction. Since 2020, 17 states have adopted laws that make taking a financial course necessary for completing high school, bringing the total up to 25. That figure will probably grow.
Pupils in these classes learn not only how to save their earnings in order to have something to invest in the first place, but simple economic problems. Courses cover comparison shopping and the basics of how to properly bank, budget, handle credit and pay for college. Young people badly need these courses.
Few teenagers score highly on financial knowledge assessments. Are personal-finance courses the answer? For a long time, the studies said no. Many analyses, including one cited over 2,500 times, claimed that financial courses were of no avail. The analyses made intuitive (直觉的) sense, as many teenagers have yet to work or manage a household. But more recent findings have shown an opposite picture. Research has gotten better and the courses themselves have also improved. Studies that use the gold standard of investigation have found the courses are working well and useful in improving financial knowledge and behaviour.
The newest survey conducted in 33 countries found people who take these courses learn the content and budget better. And pupils who take personal-finance courses borrow less money. If they do borrow for college, they choose low-cost options. Some worry about adding one more graduation requirement to the long list, but schools are willing to remove courses with less direct bearing on life skills. "When I was 20, it would have been nice to have this class," Ms Varga says. She got into some financial trouble as a young adult. "I want them to be better than my generation."
"""
PD="""D
Urban agriculture, the practice of farming within the limits of a city, is becoming increasingly popular worldwide and is considered a way to make cities and urban food systems more sustainable. Despite strong evidence of the social and nutritional benefits of urban agriculture, its carbon footprint remains understudied.
Most previously published studies have focused on high-tech, energy-intensive forms of urban agriculture — such as vertical (垂直的) farms and rooftop greenhouses. The new study aimed to fill some of the knowledge gaps by comparing the carbon footprints of food produced at low-tech urban agriculture sites to conventional crops.
The researchers calculated the greenhouse gas emissions (排放) associated with on-farm materials and activities over the lifetime of the farm. The emissions, expressed in kilograms of carbon dioxide equivalents per serving of food, were then compared to foods raised by conventional methods.
Farmers and gardeners at urban agriculture sites across the world were employed to use daily diary entries to take down inputs — the materials used to construct farms and cultivate crops — and harvests from their food-growing sites throughout the 2019 season.
"By assessing actual inputs and outputs on urban agriculture sites, we were able to determine climate change impacts to each serving of produce," says study co-lead author Benjamin Goldstein, assistant professor in the School for Environment and Sustainability. On average, food produced through urban agriculture released 0.42 kilograms of carbon dioxide equivalents per serving, six times higher than the 0.07 kg CO2e per serving of conventionally grown produce.
It's also found that most of the climate impacts at urban farms are driven by the infrastructure (基础设施), such as the raised beds in which food is grown, or pathways between plots. "These farms typically only operate for a few years, so the greenhouse gases used to produce those materials are not used effectively. Conventional agriculture, instead, is very efficient and hard to compete with," Goldstein says. For example, conventional farms often grow a single crop with the help of pesticides and fertilizers, resulting in larger harvests and a reduced carbon footprint when compared to urban farms, he says.
"""
def rq(no,passage,q,opts,ans,ana,tags,src,score=2):
    return Q(no,"阅读理解",score,passage+q,opts,ans,"原答案核对+独立作答一致："+ana,R+tags,src)
PAPERS.append(dict(
file="2026-hubei-baxiao-reading-english.json",pid="mock-2026-hubei-baxiao-reading-english",
province="湖北（八校联考）",year=2026,grade="高三",duration=35,totalScore=30,
title="2026届湖北八校联考一模英语阅读15题：作家博物馆/书法身份/理财课/城市农业",
sourceName="言德育才",url="http://www.yandeyc.com/daan/20251026222952.html",
note="2026届湖北八校联考一模阅读理解第一节15题入库（A应用文作家博物馆3题+B记叙文书法与身份4题+C说明文个人理财课程4题+D科普说明文城市农业碳足迹4题）；每题2分满分30分按原卷（原卷阅读两节满分40分），时长35分钟为专项推定明示。七选五接近配额本批不收。逐题独立作答与原答案一致。",
qs=[
rq(21,PA,"21. What can visitors do at the Shakespeare Birthplace Trust?",["A. Watch live shows.","B. Learn to write plays.","C. Meet Anne Hathaway.","D. Read drafts of Macbeth."],"A","原文experience live performances in the Royal Shakespeare Theatre，即观看现场演出。",["应用文","细节理解","作家博物馆","文化旅游"],"湖北八校阅读A第21题"),
rq(22,PA,"22. Which of the works was probably written in Spanish?",["A. Macbeth.","B. Little Women.","C. The Little Mermaid.","D. Twenty Love Poems and a Song of Despair."],"D","作者希望西班牙语够好以母语读Neruda作品，其推荐作即D项。",["应用文","推理判断","作家博物馆","语言推断"],"湖北八校阅读A第22题"),
rq(23,PA,"23. Who is the text intended for?",["A. Art reviewers.","B. Literature enthusiasts.","C. Theatre performers.","D. Architecture designers."],"B","全文介绍作家故居博物馆与阅读建议，面向文学爱好者。",["应用文","读者对象","主旨理解","作家博物馆"],"湖北八校阅读A第23题"),
rq(24,PB,"24. What criterion guided the selection of the author's Chinese name?",["A. Poetic sound patterns.","B. Ideal symbolic images.","C. Favorable stroke counts.","D. Positive literal meanings."],"C","父母请算命者按ideal number of strokes取吉祥笔画定名。",["记叙文","细节理解","中文名","文化身份"],"湖北八校阅读B第24题"),
rq(25,PB,"25. Why did the author adopt an American accent?",["A. To break with tradition.","B. To fit into the community.","C. To achieve academic success.","D. To facilitate language learning."],"B","作者感到需以美国人接受的方式呈现自己，装美国口音、搁置中文名，为融入。",["记叙文","原因理解","文化身份","融入"],"湖北八校阅读B第25题"),
rq(26,PB,"26. What have we learned about the author's experience with calligraphy?",["A. It revealed her inner self.","B. It improved her public image.","C. It presented no challenge to her.","D. It enhanced her replication skills."],"A","书法暴露其不安全感，追寻的实为return to myself，揭示内在自我。",["记叙文","推理判断","书法","自我认识"],"湖北八校阅读B第26题"),
rq(27,PB,"27. What has the author learned from calligraphy?",["A. Fortune favors the bold.","B. Embrace who you truly are.","C. Our roots define our identity.","D. Planning is good, but doing is better."],"B","末段know myself more fully、羞耻处可由自己变美，即接纳真实自我。",["记叙文","主旨大意","书法","主题升华"],"湖北八校阅读B第27题"),
rq(28,PC,"28. What fuels the spread of personal-finance courses?",["A. A major demand from schools.","B. The unsteadiness of finance.","C. A new requirement for graduation.","D. The popularity of banking."],"C","多州立法使理财课成为完成高中所必需，规则推动普及。",["说明文","细节理解","个人理财","教育政策"],"湖北八校阅读C第28题"),
rq(29,PC,"29. What can students learn in personal-finance courses?",["A. Long-term investment.","B. Daily finance management.","C. Strategies for earning money.","D. Policies on financial development."],"B","课程涵盖比较购物、银行、预算、信用与付大学费，属日常理财管理。",["说明文","细节理解","个人理财","课程内容"],"湖北八校阅读C第29题"),
rq(30,PC,"30. What does the underlined phrase \"of no avail\" mean in paragraph 4?",["A. Unfamiliar.","B. Unsystematic.","C. Inaccessible.","D. Ineffective."],"D","旧研究称课程无用、与新研究working well相反，意为无效。",["说明文","词义猜测","个人理财","语境推断"],"湖北八校阅读C第30题"),
rq(31,PC,"31. What do the survey results imply?",["A. The courses have lasting value.","B. More attention is needed to finance.","C. Fewer students borrow for college.","D. The graduation standards are high."],"A","33国调查显示学得更好、预算更强、借款更少，课程有持久价值。",["说明文","推理判断","个人理财","调查结果"],"湖北八校阅读C第31题"),
rq(32,PD,"32. What is a benefit of urban agriculture?",["A. Sustainable food supply.","B. High food output.","C. Effective energy conservation.","D. Low carbon footprint."],"A","首段明说使城市与食物系统more sustainable。",["科普说明文","细节理解","城市农业","可持续"],"湖北八校阅读D第32题"),
rq(33,PD,"33. How is the research data collected?",["A. By accessing online database.","B. By examining previous studies.","C. By conducting personal interviews.","D. By recording information every day."],"D","农户用daily diary entries记录投入与收获。",["科普说明文","细节理解","城市农业","研究方法"],"湖北八校阅读D第33题"),
rq(34,PD,"34. What could be done to reduce carbon footprint according to Goldstein?",["A. Increase varieties of crops.","B. Extend infrastructure lifetimes.","C. Promote rooftop greenhouses.","D. Use modern agriculture facilities."],"B","农场只运营几年、基础设施材料未有效利用，延长使用年限可降碳足迹。",["科普说明文","推理判断","城市农业","碳足迹"],"湖北八校阅读D第34题"),
rq(35,PD,"35. What is the passage mainly about?",["A. The benefits of traditional crops.","B. The popularity of urban agriculture.","C. The strategies to fight global warming.","D. The carbon footprint of urban farm produce."],"D","研究比较低技术城市农业与传统作物的碳足迹，全文围绕城市农产品碳足迹。",["科普说明文","主旨大意","城市农业","碳足迹"],"湖北八校阅读D第35题"),
]))
# ---------- 3 湖北八校写作2 ----------
PAPERS.append(dict(
file="2026-hubei-baxiao-writing-english.json",pid="mock-2026-hubei-baxiao-writing-english",
province="湖北（八校联考）",year=2026,grade="高三",duration=40,totalScore=40,
title="2026届湖北八校联考一模英语写作2题：标志设计分享信+读后续写Popsicle Kids",
sourceName="言德育才",url="http://www.yandeyc.com/daan/20251026222952.html",
note="2026届湖北八校联考一模写作两节入库：应用文给Chris分享社团标志设计比赛（题面15分、答案页作10分，按题面15分明示）+读后续写The Popsicle Kids（25分，原文与段首句齐全）；满分40分时长40分钟为专项推定明示。范文逐题独立要点复核一致。",
qs=[
Q(1,"写作·应用文",15,
"假定你是李华，上周你参与了所在社团的标志设计比赛。请你给美国友人Chris写信分享这次经历，内容包括：1. 你设计的作品；2. 你的感想。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题纸的相应位置作答。\nDear Chris,\nYours,\nLi Hua",
[],
"Dear Chris,\nI am writing to share with you a competition I took part in last week. The school reading club I am in organized a logo design contest, and I submitted my own work.\nHere's my logo. I used a stylized image of a book with a rising sun behind it to demonstrate the club's spirit. The book stands for knowledge, and the sun represents the bright future. The book is open, revealing a world map, which shows our global perspective and passion for learning about different cultures. I chose a simple yet vibrant color to make it eye-catching and memorable.\nThe whole experience was exciting! Not only did I contribute to our club but I showcased my creativity. I feel proud to have taken part and hope that my design will be awarded a prize. I will keep you updated with the result, and I'm so glad I could share this with you.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：书+朝阳+世界地图的标志设计及象征意义介绍/兴奋自豪盼获奖感想两要点全覆盖；含which非限制性定语从句与Not only倒装。题面15分、答案页作10分按题面录入明示。",
W+["分享信","书信","标志设计","社团活动","作品介绍","感想表达"],
"分享信：社团标志设计比赛（2026届湖北八校联考）"),
Q(2,"写作·读后续写",25,
"阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nThe Popsicle Kids\nA nearly empty box of Popsicles (棒冰) in the freezer, left from a grandchild's visit, caught my attention. Initially, I wanted to throw it away, but my wife suggested we give the remaining Popsicles to the neighborhood children. Her suggestion changed our life and led us to a future full of \"Popsicle Kids.\" My wife and I, retired on Social Security, live in an apartment complex. After careers in sales and nursing, our daily concerns revolved around aches, pains, and dinner. We often wondered what good we were to the world.\nThat changed dramatically after we gave away the first Popsicle.\nMinutes after watching a neighbor boy, a second grader, walk away with an icy treat, our doorbell rang. An adorable blond girl, about six, smiled sweetly, \"Is it true you're giving away Popsicles?\"\nWith the box empty, we returned to our concerns.\nEarly the next morning, the doorbell rang repeatedly. Standing on our porch were the four children from the previous day. They vocalized their wants, chanting (有节奏地喊), \"We want Popsicles! We want Popsicles!\"\nLooking into their eager young faces, I wondered, \"What have I started?\" Sensing a victory, they nodded eagerly when I explained the rules: ring the bell once, one Popsicle per day, and share something good about their day. But their thin shoulders bent downwards in disappointment when I mentioned they had to give something in return. I came to the rescue, suggesting they share something positive about their day, like what they learned at school or helping another student. Over time, new rules were added: \"Ladies first,\" \"Don't interrupt,\" and \"Properly get rid of the sticks.\"\nOn holidays, they expressed their understanding of why the day was celebrated. Over the years, about fifty youngsters visited. Some became part of my life, like the four kids who joined me on the steps one spring to read \"Where the Red Fern Grows.\" We discussed catching crawfish, loving pets, and family relationships. This simple act of sharing Popsicles transformed our life, bringing joy and meaning to both the children and ourselves.\n注意：1. 续写词数应为150个左右；2. 请按如下格式在答题卡的相应位置作答。\nParagraph 1: One night, another boy appeared at the door, saying \"I don't want a Popsicle; I just need to talk.\"\nParagraph 2: I've sensed it's more than Popsicles that bring these kids to our door.",
[],
"Paragraph 1: One night, another boy appeared at the door, saying \"I don't want a Popsicle; I just need to talk.\" Surprised but concerned, I invited him in and offered a seat. He sat on the couch, looking down at his shoes, his face filled with anxiety. Slowly, he opened up about the argument he had with his best friend at school that day. I listened attentively, nodding occasionally to show I was there for him. After he poured out his feelings, I shared some stories of my own childhood conflicts and how I resolved them. By the end of our talk, his frown had turned into a faint smile. Before leaving, he thanked me earnestly, and I realized that our little Popsicle tradition had become a safe haven for these kids.\nParagraph 2: I've sensed it's more than Popsicles that bring these kids to our door. Beyond the sweet treats, it's the sense of trust and understanding we've built. We've become their confidants, their listening ears. For us, these interactions have filled our retired life with purpose and warmth. We've witnessed their growth, their joys, and their sorrows. Each time the doorbell rings, it's not just the anticipation of sharing a Popsicle but an opportunity to connect, to offer comfort, and to be a part of these young lives. In return, they've given us a new perspective on life and a deeper appreciation for the simple yet profound power of human connection.",
"参考续写核对+独立情节复核一致：第一段男孩倾诉与好友争吵、作者倾听分享童年冲突、男孩转笑致谢；第二段升华信任理解、退休生活有了目的与温暖，段首句衔接与主题一致；含that宾语从句与after时间状语从句。",
C+["邻里温情","退休生活","倾听陪伴","情感升华","情节衔接","主题升华"],
"读后续写：The Popsicle Kids（2026届湖北八校联考）"),
]))
# ---------- 4 湖南二模应用文A5 ----------
PAPERS.append(dict(
file="2026-hunan-writing-a-english.json",pid="mock-2026-hunan-writing-a-english",
province="湖南（二模应用文专项）",year=2026,grade="高三",duration=50,totalScore=75,
title="湖南二模应用文A 5题：农产品邀请+节日展邀请+未来计划征文+护眼演讲+机器人分享",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91465914.html",
note="夜雨聆风专题07湖南二模应用文教师版公开预览（共16页，公开展示前8页）入库前5题：常德农产品展销会邀请+张家界传统节日文化展邀请+怀化My Plans for the Future征文+娄底衡阳郴州护眼演讲+长沙名校联盟机器人获奖分享；每题15分满分75分时长50分钟为专项推定明示。范文逐题独立要点复核一致。",
qs=[
Q(1,"写作·应用文",15,
"（2026·高三·湖南常德·二模）假定你是李华，你的家乡正在举办农产品展销会以助力乡村发展。请你给外教Smith先生写一封邮件，邀请他前来参观体验。内容包括：1．发出邀请；2．介绍展销会；3．表达期待。注意：1．写作词数应为80左右；2．请按如下格式在答题卡的相应位置作答。\nDear Mr. Smith,\nYours sincerely,\nLi Hua",
[],
"Dear Mr. Smith,\nI'm Li Hua. I'm writing to sincerely invite you to visit the agricultural products exhibition being held in my hometown, which is aimed at promoting local products and boosting rural development in China.\nThe exhibition gathers a variety of high-quality local agricultural products, such as fresh fruits, organic vegetables, handmade food and traditional Chinese medicinal materials. Besides displaying products, there are also on-site tasting activities, where you can taste authentic local flavors for free. You can also talk with local farmers to learn about how these products are planted and made.\nI believe this exhibition will let you know more about my hometown's culture and rural development. I'm looking forward to your arrival and I will be your guide then.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：发出邀请/展品品尝与农民交流介绍展销会/期待到访并当向导三要点全覆盖；含which非限制性定语从句与where定语从句。",
W+["邀请信","邮件","农产品展销会","乡村发展","外教","活动介绍"],
"邀请信：农产品展销会（2026湖南常德二模）"),
Q(2,"写作·应用文",15,
"（2026·高三·湖南张家界·二模）假定你是校学生会主席李华，你校将于下周举办“中华传统节日文化展”活动，请你给外教Mr. Smith写一封邮件，邀请他参加。内容包括：1．活动的时间、地点；2．活动的主要内容；3．邀请他参加的原因。注意：1．写作词数应为80左右；2．可以适当增加细节，以使行文连贯。",
[],
"Dear Mr. Smith,\nI'm Li Hua, chairman of the Student Union. I'm writing to invite you to our Chinese Traditional Festival Culture Exhibition, which will be held in the school hall next Friday afternoon from 2 p.m. to 5 p.m.\nThe exhibition will include picture shows of traditional festivals, handcraft works like paper-cutting and lanterns, and a food-tasting area. We would be honored if you could come and share your country's festival culture with us, helping us learn more about cultural differences.\nLooking forward to your reply.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：下周五下午2至5点学校礼堂时间地点/图片展手工艺品美食区内容/请分享本国节日文化学差异原因三要点全覆盖；含which非限制性定语从句与if条件句。",
W+["邀请信","邮件","传统节日","文化展","学生会","外教"],
"邀请信：中华传统节日文化展（2026湖南张家界二模）"),
Q(3,"写作·应用文",15,
"（2026·高三·湖南怀化·二模）假定你是李华，你校英文报正在举办以“My Plans for the Future”为题的征文活动。请你写一篇短文投稿，内容包括：（1）介绍你的计划；（2）谈谈你的决心。注意：（1）写作词数应为100个左右；（2）请按如下格式在答题卡的相应位置作答。\nMy Plans for the Future",
[],
"My Plans for the Future\nAs a senior three student, I have clear plans for my future. First of all, I will work hard to be admitted to my ideal university. I plan to choose a major that I am interested in and keep improving myself. Besides, I hope to take part in more meaningful activities to develop my abilities and serve society in the future.\nTo make my plans come true, I will be strict with myself. I will keep studying hard and never give up when facing difficulties. I am determined to hold on to my dreams and move forward step by step. I believe I will have a bright future.",
"参考范文核对+独立要点复核一致：考理想大学选感兴趣专业参加活动服务社会计划/严格自律永不放弃决心两要点全覆盖；含that定语从句与不定式目的状语。",
W+["征文","投稿","未来计划","决心","校英文报","自我规划"],
"征文：My Plans for the Future（2026湖南怀化二模）"),
Q(4,"写作·应用文",15,
"（2026·高三·湖南娄底/衡阳/郴州·二模）假定你是学生会主席李华，受学校英语社团的邀请给高一的新生做演讲，谈谈如何保护眼睛、预防近视。演讲稿的内容包括：（1）眼睛的重要性；（2）预防近视的措施。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear fellow students,\nGood morning.",
[],
"Dear fellow students,\nGood morning. I feel more than delighted to make a speech here on the topic of how to protect eyes.\nAs students, you should first be aware of the importance of eyes, which are the windows to the soul. Therefore, it is important for all of you to form good habits of using your eyes, such as keeping a certain distance from books and screens. Another aspect worthy of attention is that you should take regular breaks and do eye exercises to reduce the tiredness.\nFollow these steps, and I am convinced that you will be at lower risk of developing short-sightedness.",
"参考范文核对+独立要点复核一致：眼睛是心灵之窗重要性/保持距离定期休息做眼操预防措施两要点全覆盖；含which非限制性定语从句与that表语从句。",
W+["演讲稿","演讲","护眼","预防近视","健康生活","新生"],
"演讲稿：保护眼睛预防近视（2026湖南娄底衡阳郴州二模）"),
Q(5,"写作·应用文",15,
"（2026·高三·湖南长沙名校联盟·二模）假定你是李华，你设计的机器人在你校举办的“Tech Lights Up Life”创新设计大赛中获奖。请给你的英国好友Alex写封邮件，内容包括：1. 作品介绍；2. 参赛感受。注意：1. 写作词数应为80个左右；2. 请按如下格式在答题卡的相应位置作答。\nDear Alex,\nYours,\nLi Hua",
[],
"Dear Alex,\nI'm extremely thrilled to tell you that my robot, which I designed specifically for the school's \"Tech Lights Up Life\" innovation competition, has won an award!\nCalled \"Smart Helper\", my robot is capable of cleaning rooms and watering plants automatically. What makes it truly special is that it is equipped with sensors, without which it couldn't avoid obstacles, and a timer, by which users are reminded of daily tasks.\nNot only did I gain valuable technical skills during the process, but I also came to realize how important it is to combine creativity with technology.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：Smart Helper清洁浇花传感器定时器作品介绍/收获技能领悟创意与技术结合感受两要点全覆盖；含which定语从句与Not only倒装。",
W+["分享信","邮件","机器人","科技创新","作品介绍","参赛感受"],
"分享信：机器人获奖（2026湖南长沙名校联盟二模）"),
]))
# ---------- 5 湖南二模应用文B4 ----------
FIG_READING='''<svg viewBox="0 0 420 300" xmlns="http://www.w3.org/2000/svg" font-family="Noto Sans CJK SC, sans-serif" font-size="13"><rect x="0" y="0" width="420" height="300" fill="white"/><text x="210" y="24" text-anchor="middle" font-size="14" font-weight="bold">Survey Results of High School Students' Reading Choices</text><text x="210" y="44" text-anchor="middle" font-size="13">Beyond the Classroom (%)</text><g stroke="black" stroke-width="1.4"><line x1="70" y1="60" x2="70" y2="240"/><line x1="70" y1="240" x2="390" y2="240"/></g><g fill="#4a7ebb" stroke="black" stroke-width="1"><rect x="95" y="80" width="48" height="160"/><rect x="175" y="140" width="48" height="100"/><rect x="255" y="152" width="48" height="88"/><rect x="335" y="188" width="40" height="52"/></g><g text-anchor="middle"><text x="119" y="72">40%</text><text x="199" y="132">25%</text><text x="279" y="144">22%</text><text x="355" y="180">13%</text><text x="119" y="258">Classic</text><text x="119" y="274">novels</text><text x="199" y="258">Magazine</text><text x="199" y="274">articles</text><text x="279" y="258">Popular science</text><text x="279" y="274">books</text><text x="355" y="258">Others</text></g></svg>'''
PAPERS.append(dict(
file="2026-hunan-writing-b-english.json",pid="mock-2026-hunan-writing-b-english",
province="湖南（二模应用文专项）",year=2026,grade="高三",duration=40,totalScore=60,
title="湖南二模应用文B 4题：文旅推荐+音乐会劝说+课外阅读图表征文+合奏商讨",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91465914.html",
note="夜雨聆风专题07湖南二模应用文教师版公开预览（前8页）入库后4题：岳阳一日文旅行程推荐+长郡名校联盟郊外音乐会劝说（取参考范文1）+永州Reading Beyond the Classroom图表征文（数据经典小说40%/杂志25%/科普22%/其他13%据范文重绘SVG柱状图）+湘潭二胡小提琴合奏商讨；同预览湘潭一中Safe Trip图表题范文仅明示三类占比、余类无法忠实重绘跳过明示，预览未展示8页不入。每题15分满分60分时长40分钟为专项推定明示。范文逐题独立要点复核一致。",
qs=[
Q(1,"写作·应用文",15,
"（2026·高三·湖南岳阳·二模）假定你是李华，你的外国网友Tom对你家乡的文化很感兴趣，计划暑假来亲身体验。请给他回一封邮件推荐一天的文旅行程。内容包括：(1)推荐行程；(2)推荐理由。注意：(1)写作词数应为80左右；(2)请按如下格式在答题卡的相应位置作答。\nDear Tom,\nYours,\nLi Hua",
[],
"Dear Tom,\nOverjoyed to learn that you're fascinated by culture in my hometown and planning a summer visit, I can't wait to share a tailored one-day cultural tour with you.\nIn the morning, we'll visit the Yueyang Tower, where you'll dive into profound local history. Afterwards, we'll experience authentic tea culture and taste distinctive local snacks. In the afternoon, a hands-on paper-cutting workshop will be arranged for you. Guided by skilled craftsmen, you will learn to create your own unique artwork.\nI'm convinced it will be an unforgettable experience, allowing you to immerse yourself in traditional Chinese culture fully. Looking forward to your coming!\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：上午岳阳楼茶文化小吃下午剪纸工坊行程/沉浸传统文化难忘理由两要点全覆盖；含where非限制性定语从句与现在分词状语。",
W+["推荐信","邮件","文旅推荐","岳阳楼","传统文化","行程安排"],
"推荐信：一日文旅行程（2026湖南岳阳二模）"),
Q(2,"写作·应用文",15,
"（2026·高三·湖南长郡名校联盟·二模）假定你是李华，计划与英国好友Tim下周五共赴一场郊外露天音乐会，但Tim由于路远、交通不便等原因犹豫不决。请你给他写一封邮件，内容包括：（1）提议解决问题的方法；（2）阐释音乐会的独特价值。注意：（1）写作词数应为100个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Tim,\nYours sincerely,\nLi Hua",
[],
"Dear Tim,\nHope you're having a great day. I'm following up on our plan to attend the outdoor concert next Friday.\nI understand that transportation may be an issue for you, but we could share a cab and split the cost. The distance may seem challenging, yet this is not a pop music concert. It's a classical one where several celebrated symphony orchestras will perform well-known compositions. It must be a feast for us. We may even get an album with performers' autographs. You should never miss such an incredible opportunity!\nHopefully, you'll consider joining me for this musical treat. Let me know your thoughts, and we can work out the details together.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：拼车分摊费用解决交通/古典交响盛宴签名专辑独特价值两要点全覆盖，取参考范文1入库；含that宾语从句与where定语从句。",
W+["劝说信","邮件","音乐会","解决问题","音乐鉴赏","邀请"],
"劝说信：郊外露天音乐会（2026湖南长郡名校联盟二模）"),
Q(3,"写作·应用文",15,
"（2026·高三·湖南永州·二模）学校英文报正在开展以Reading Beyond the Classroom为题的讨论。请使用图表中的调查结果（见图示）写一篇短文投稿，内容包括：1.调查结果描述；2.简单评论；3.你的建议。\nSurvey Results of High School Students' Reading Choices Beyond the Classroom (%)\n注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nReading Beyond the Classroom\nThere are various reading choices for students to make beyond the classroom.",
[],
"Reading Beyond the Classroom\nThere are various reading choices for students to make beyond the classroom.\nRecently, a survey about after-class English reading preferences has been carried out, and the results are quite clear. Among the options, classic novels are the most popular choice, accounting for 40% of students' selections. Magazine articles follow closely, chosen by 25% of respondents. Popular science books are less favored, with 22% of students picking them, while other types are the least popular, making up only 13%.\nIt turns out that students prefer novels and magazines to popular science books and other types, as the former are more engaging and accessible. However, a balanced reading plan is most beneficial. Therefore, students should mix favorite and less-chosen reading materials to improve language skills and cultural understanding.",
"参考范文核对+独立要点复核一致：经典小说40%杂志25%科普22%其他13%结果描述/小说杂志更吸引人评论/均衡阅读建议三要点全覆盖，图示数据与范文一致；含现在分词状语与as原因状语从句。",
W+["征文","投稿","图表作文","课外阅读","调查结果","建议"],
"图表征文：Reading Beyond the Classroom（2026湖南永州二模）",figure=FIG_READING),
Q(4,"写作·应用文",15,
"（2026·高三·湖南湘潭·二模）假定你是李华，你将与交换生Alex在校园音乐节进行二胡与小提琴的合奏。请给他写一封邮件，商讨合奏事宜，内容包括：(1)提出建议；(2)说明理由。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nDear Alex,\nYours,\nLi Hua",
[],
"Dear Alex,\nI've been thinking about how to make our performance shine at the campus festival.\nI suggest we play a piece of famous but slow-paced music. I will play the erhu first, then you play the same part on the violin. Finally, we perform together. This way, the audience can hear the difference between the two instruments. We can stay seated close so we can watch each other's bowing and stay perfectly in rhythm. We only need two chairs on the stage, no other equipment, so it is simple.\nWhat do you think? We can meet on Friday afternoon in the music room to try it.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：慢节奏名曲二胡先行小提琴跟进合奏坐近两椅建议/听辨乐器差异保持节奏简单理由两要点全覆盖；含疑问词+不定式与suggest宾语从句虚拟语气。",
W+["商讨信","邮件","音乐合作","二胡","小提琴","校园音乐节"],
"商讨信：二胡与小提琴合奏（2026湖南湘潭二模）"),
]))
# ---------- 6 新闻报道阅读12 ----------
N1="""（2026·江苏常州·模拟预测）
Seven children line up, awaiting their turn on a slide. As each child rushes down, the ones behind laugh and cheer. Such scene is rare in Lagos, one of Africa's fastest-growing cities, with a population of about 17 million. But on the city's suburbs, a garbage-site-turned park is providing room for kids to play. The project is the brainchild of 17-year-old Amara Nwuneli, who wants to prove that even in Lagos' most crowded corners, children can have fun.
For Amara, the path to building parks began when a terrible flood struck her hometown in 2020. Heavy rains swallowed entire neighborhoods, leaving thousands of families homeless. "People just said it was government failure or bad luck," Amara recalls. But, later, she realized it was what was called Nigeria's "climate apathy": the tendency to view floods, heat waves, and droughts as isolated (孤立的) incidents rather than consequences of a warming planet.
"I wanted to change the mindset," Amara says. "If people don't feel connected to nature, they won't fight to protect it. And I knew that had to start with creating spaces people could actually see and feel."
It was no easy task. Amara first approached the Lagos State Government, which offered land but imposed (施加) restrictions that made long-term construction impossible. After months of dead ends, she shifted strategy and started looking for alternative spaces that were accessible to high-risk communities. Eventually, Amara secured a garbage site. She then mobilized a team of artists, volunteers, and small donors to clear the trash and rebuild the site with recycled materials. Three months later, the park opened.
Amara is now planning two more parks. She says communities from across the country have been reaching out to her team for advice on how to recycle abandoned spaces for public use. "That creates a kind of cycle," Amara reflects. "I take action, others notice, they want to take action, too. And together, it grows."
"""
N2="""（25-26高三上·江苏徐州·期末）
"ARE WE ALONE in the universe?" This question is posed by Meenakshi Wadhwa, a planetary scientist linked to NASA, to her engaged class at Arizona State University. In this lecture hall, the presence of hearing aids signals something unique — many of the students are senior citizens.
Mirabella, a 20-storey "university retirement community" on ASU's campus, is home to over 300 retired people. Since its opening in 2020 during the pandemic, it has been highly popular. The residents here are having a wonderful time. They hold university passes, which enable them to participate in classes and cultural events just like regular students, yet without the burden of exams. Golf buggies are available for transportation, though many are fit enough for mountain biking.
This is a growing trend. Around 85 colleges in America are affiliated with some form of senior living, a concept that emerged in the 1980s. Today, universities from Central Florida to Iowa State to Stanford offer senior-living arrangements. Andrew Carle, at Georgetown University, estimates that as many as 20,000 older Americans live like this. With more than 10,000 baby-boomers in America turning 65 every day, the opportunity for alternative forms of retirement is large.
For universities, welcoming the retired can make sense too. Many face an "enrolment cliff", caused partly by demographic (人口的) shifts. Nationally, undergraduate enrolment dropped from over 18m in 2010 to below 16m in 2022. Mr Carle regularly consults with universities who wonder what to do with the extra space. The smartest ones, he says, provide a series of care even for the very last stage of life. "The charity is the icing on the cake," he says of the potential that residents will include universities in their wills.
Bill Gates — not that one, but an 80-year-old former newspaper editor — moved to Mirabella with his wife, who has a PhD in chemistry, two years ago. They have made friends with both fellow residents and younger students. "Being among young people is really uplifting," says Mr Gates. At "pizza and a slice of future", a discussion group about AI with pizza served halfway through, one of the topics was whether a lifespan of 200 or 250 years would be desirable. "The 20-year-olds were enthusiastic," he reflects, but those in their 70s and 80s "had some reservations", he chuckles.
"""
N3="""（2026·江苏南通·一模）
Chinese historians have confirmed the identity of the Chinese refugee whom John Rabe helped escort (护送) out of Nanjing, Jiangsu province, in 1938 as Huang Guanghan, a former squadron leader in China's early air force.
The identification resolves a decades-old question surrounding the name "Kwang Han-Hwang" recorded in The Diaries of John Rabe.
Researchers announced the conclusion after cross-checking military records, family memoirs (回忆录), and wartime publications.
Huang, who had shot down several Japanese aircraft during the Battle of Shanghai, was severely injured in November 1937 and later hid in Nanjing with assistance from George Fitch, who worked at the Safety Zone. He later moved to Rabe's place.
Rabe sheltered him before disguising him as a household servant and escorting him out of the city on Feb 23, 1938, to Hong Kong.
For years, "Kwang Han-Hwang" was mistranslated due to confusion over the name's proper Chinese form.
The breakthrough came when historian Zhang Yuanqing found a 1937 photograph in a collection documenting (记载) the War of Resistance Against Japanese Aggression (1931-1945), identifying a pilot as "Hwang Kwang-han", which matched the diary's spelling with only the name order reversed (颠倒的).
Huang's elder brother wrote in his book that after the fall of Nanjing, Huang Guanghan "entered the Nanjing Safety Zone for refugees" and later "proceeded to Hong Kong for medical treatment". This aligns (吻合，一致) with relevant details recorded in The Diaries of John Rabe.
Huang Shijun, Huang Guanghan's son, told Yangtze Evening News his father had told him of the story. His elder sister also recalled that "our father sent a birthday card to John Rabe every year".
Zhang Sheng, president of the Research Association for the History of the Nanjing Massacre (大屠杀) by Japanese Invaders, said that the confirmation of Huang Guanghan's identity highlights Rabe's extraordinary courage and humanitarian spirit, demonstrates the fearless protection provided by international friends to Chinese military personnel and civilians during the Nanjing Massacre, and supplements valuable details of the history of the Chinese air force's resistance against Japanese aggression.
"""
PAPERS.append(dict(
file="2026-news-reading-english.json",pid="mock-2026-news-reading-english",
province="全国（新闻报道阅读专项）",year=2026,grade="高三",duration=30,totalScore=30,
title="新闻报道阅读3篇12题：Lagos垃圾场公园/大学养老社区/拉贝日记身份确认",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91415877.html",
note="夜雨聆风2026届三轮冲刺卷阅读理解之新闻报道专练教师版公开预览（共32页，公开展示前10页）入库前3篇12题：常州模拟预测Lagos公园+徐州期末大学养老+南通一模拉贝日记；第4篇起预览后段本批未收明示。每题2.5分满分30分时长30分钟为专项推定明示。逐题独立作答与原答案一致。",
qs=[
rq(1,N1,"1. What might be a problem Lagos is facing?",["A. Insufficient public areas.","B. Poor garbage management.","C. Limited recreational (娱乐的) activities.","D. Uncontrolled population growth."],"A","首段Such scene is rare、公园providing room for kids to play，公共活动区域不足。",["新闻报道","细节理解","城市公园","气候意识"],"新闻阅读Lagos篇第1题",score=2.5),
rq(2,N1,"2. What made Amara determined to build parks?",["A. Losses from natural disasters.","B. People's ignorance of climate change.","C. Disappointment in government failure.","D. Nigeria's inadequacy in public education."],"B","她意识到climate apathy并想change the mindset，人们对气候变化漠视促其建园。",["新闻报道","原因理解","气候冷漠","人物动机"],"新闻阅读Lagos篇第2题",score=2.5),
rq(3,N1,"3. What quality does Amara demonstrate when completing the project?",["A. Integrity.","B. Optimism.","C. Flexibility.","D. Patience."],"C","政府用地受限后shifted strategy另寻垃圾场，灵活变通。",["新闻报道","推理判断","人物品质","灵活变通"],"新闻阅读Lagos篇第3题",score=2.5),
rq(4,N1,"4. What does Amara want to convey in the last paragraph?",["A. Small steps make a big difference.","B. Every cloud has a silver lining.","C. All roads lead to Rome.","D. It is never too late to act."],"A","I take action, others notice...together, it grows，小行动带来大改变。",["新闻报道","推理判断","主题升华","行动循环"],"新闻阅读Lagos篇第4题",score=2.5),
rq(5,N2,"1. What benefits do senior residents get from \"university retirement community\"?",["A. They can teach courses.","B. They can get free medical care.","C. They can work part-time on campus.","D. They can enjoy campus resources and facilities."],"D","持大学通行证参加课程文化活动无考试负担，享校园资源设施。",["新闻报道","细节理解","大学养老","老年生活"],"新闻阅读大学养老篇第1题",score=2.5),
rq(6,N2,"2. What does the underlined expression \"are affiliated with\" in Paragraph 3 probably mean?",["A. are ignorant of","B. are competent in","C. are separated from","D. are associated with"],"D","约85所大学与老年居住形式相关联，后文多校推出安排佐证。",["新闻报道","词义猜测","大学养老","语境推断"],"新闻阅读大学养老篇第2题",score=2.5),
rq(7,N2,"3. What can be inferred about the trend?",["A. It is a sudden success.","B. It is a win-win situation.","C. It causes great anxiety for Carle.","D. It enables baby-boomers to retire later."],"B","老人享退休生活、大学解招生与空间闲置并可能获捐赠，双赢。",["新闻报道","推理判断","大学养老","双赢模式"],"新闻阅读大学养老篇第3题",score=2.5),
rq(8,N2,"4. What does the discussion about lifespan imply?",["A. AI has a great impact on people's view of lifespan.","B. Long lifespan will be a common phenomenon soon.","C. Young people are more concerned about health issues.","D. Different views are likely to appear between two generations."],"D","20岁者对200/250岁寿命enthusiastic、七八十岁者有reservations，代际观点不同。",["新闻报道","推理判断","代际差异","寿命讨论"],"新闻阅读大学养老篇第4题",score=2.5),
rq(9,N3,"1. What was the key breakthrough in confirming Kwang Han-Hwang as Huang Guanghan?",["A. A 1937 record of Huang's birthday cards to Rabe.","B. A photo with a name matching the diary's (except order).","C. Military records related to Huang Guanghan.","D. Fitch's memoirs of a pilot in the Safety Zone."],"B","1937年照片标注Hwang Kwang-han与日记拼写仅顺序颠倒，为关键突破。",["新闻报道","细节理解","拉贝日记","身份确认"],"新闻阅读拉贝篇第1题",score=2.5),
rq(10,N3,"2. What can we infer from the passage about Huang Guanghan and John Rabe?",["A. They kept a long grateful relationship.","B. Rabe was Huang's military comrade.","C. Huang became Rabe's servant after the war.","D. Rabe helped Huang for military purposes."],"A","黄每年给拉贝寄生日卡，长期感恩关系。",["新闻报道","推理判断","拉贝日记","感恩关系"],"新闻阅读拉贝篇第2题",score=2.5),
rq(11,N3,"3. What does the confirmation of Huang's identity reflect?",["A. Rabe's support for China's military resistance.","B. The great value of family memoirs in history research.","C. International humanitarian aid during the Nanjing Massacre.","D. The accuracy of all records in The Diaries of John Rabe."],"C","末段彰显拉贝勇气与人道主义、国际友人保护军民，即国际人道援助。",["新闻报道","推理判断","南京大屠杀","人道主义"],"新闻阅读拉贝篇第3题",score=2.5),
rq(12,N3,"4. What is the main idea of the passage?",["A. Rabe's contributions to saving refugees.","B. Identifying Huang as the refugee in Rabe's diary.","C. Huang's heroic deeds as a pilot.","D. The historical value of Rabe's diaries."],"B","全文确认日记中Kwang Han-Hwang即黄光汉，主旨为身份确认。",["新闻报道","主旨大意","拉贝日记","身份确认"],"新闻阅读拉贝篇第4题",score=2.5),
]))
def build(p):
    qs=[]
    for q in p['qs']:
        d={"id":f"{p['pid']}-{q['no']}","no":q['no'],"paperId":p['pid'],
          "province":p['province'],"subject":"英语","year":p['year'],"type":q['type'],
          "score":q['score'],"stem":q['stem'],"options":q['options'],"answer":q['answer'],
          "analysis":q['analysis'],"tags":q['tags'],"source":q['source'],"checkpointTags":[]}
        if q.get('figure'): d['figure']=q['figure']
        qs.append(d)
    return {"answerNote":p['note']+" 来源："+p['url'],
            "paper":{"id":p['pid'],"province":p['province'],"subject":"英语","year":p['year'],
                     "duration":p['duration'],"totalScore":p['totalScore']},
            "questions":qs}
def dedup_check(built):
    new_ids={q['id'] for _,d in built for q in d['questions']}
    new_files={p['file'] for p,_ in built}
    keys=["Popsicle Kids","Amara Nwuneli","Mirabella","agricultural products exhibition","My Plans for the Future","Reading Beyond the Classroom","Huang Guanghan","personal-finance courses targeted"]
    for f in glob.glob(os.path.join(ROOT,"shared-data/mock-papers/*.json")):
        if os.path.basename(f) in new_files or f.endswith('index.json'): continue
        txt=open(f,encoding='utf-8').read()
        for k in keys:
            assert k not in txt, (k,f)
        d=json.loads(txt)
        for q in d.get('questions',[]):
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
        idx['batch']=("v9.75 Lane A（2026-12-12，分支v975-mock-eng，基线2fddccb）英语扩库新增6套/58题："
          "湖北八校听力20（带录音稿无音频）+阅读15（作家博物馆/书法身份/理财课/城市农业）"
          "+写作2（标志分享信/读后续写Popsicle Kids）"
          "+湖南二模应用文9（邀请x2/征文x2含图表SVG/演讲/分享/推荐/劝说/商讨）"
          "+新闻报道阅读12（Lagos公园/大学养老/拉贝日记）；完形语法超配额、七选五接近配额、"
          "图表数据不全与预览未展示跳过明示，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.75 Lane A英语：听力+20（带录音稿无音频）、阅读+27、应用文+10（邀请2/征文2/演讲1/分享2/推荐1/劝说1/商讨1）、读后续写+1；跳过明示：湖北完形语法超配额与七选五接近配额不收、湖南湘潭一中Safe Trip图表余类无法忠实重绘不收、91465914与91415877预览未展示页不入、合肥一模公开页OCR乱码未收、存量已用专题不重复收。")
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
