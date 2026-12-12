#!/usr/bin/env python3
"""v9.76 Lane A 英语扩库 基线e05bd79 547套/8769题(英语配额4232/5000,写作384/800,阅读868/1400,听力455/600)。
新增7套59题:黑吉辽蒙二模应用文16(看法建议/邀请/推荐x2/建议x3/分享x3/感谢/演讲x2/介绍/倡议投稿/通知,拆A6+B5+C5)
+重庆名校联盟一联听力20(带录音稿,无音频)+写作2(中国品牌分享信+读后续写洪水之夜)
+淄博一模阅读15(A中医闻诊/B独木舟慢行/C城市记忆/D时间起源)+七选五5(人形机器人安全)+读后续写1(警犬Hunter)。
来源:夜雨聆风公开预览91432141(黑吉辽蒙二模应用文,前10页16题);言德育才重庆名校联盟整卷公开页;
四季读书网sjds淄博一模整卷公开页。
跳过明示:两整卷完形15+语法填空10超配额不收;淄博听力页题称含原文但正文未展示录音稿,不带稿不收;
淄博图表应用文(课后英语学习方式75%/60%/55%/10%)与存量山东一模B淄博图表投稿同题,查重剔除;
重庆阅读15本批未收(D篇藏经洞发现年份源作1990应为1900、B篇Februrary/probelms等拼写源误多,阅读本批由淄博补);
重庆七选五本批未收(G选项源作already made a mistake疑漏not);91432141预览未展示15页不入;
广州名校联盟整卷存量已收不重复。双验:逐题独立作答/要点复核与原答案一致(听力20+阅读15+七选五5全对原键)。
源页瑕疵明示:淄博B篇Creek按Cree录入(标题选项作Cree)、D篇does not naturally treats按treat录入;
重庆听力稿标点规范化、题干问号补齐;黑吉辽蒙吉林二模/长春二模各出现两题不同主题,按源页出处原样录入。"""
import json,os,collections,glob,re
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
def wq(no,stem,ans,ana,tags,src):
    return Q(no,"写作·应用文",15,stem,[],ans,"参考范文核对+独立要点复核一致："+ana,W+tags,src)
# ---------- 1 黑吉辽蒙二模应用文A6 ----------
PAPERS.append(dict(
file="2026-heijiliaomeng-writing-a-english.json",pid="mock-2026-heijiliaomeng-writing-a-english",
province="黑吉辽蒙（二模应用文专项）",year=2026,grade="高三",duration=60,totalScore=90,
title="黑吉辽蒙二模应用文A 6题：视频账号看法+乒乓招新邀请+端午云展推荐+城市推荐+留学建议+乡村分享",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432141.html",
note="夜雨聆风专题08黑吉辽蒙二模应用文教师版公开预览（共25页，公开展示前10页）入库A组6题：鞍山名胜视频账号看法建议+辽宁名校联盟乒乓球队招新邀请+哈师大附中端午数字云展推荐+呼和浩特中国游城市推荐+黑龙江留学劝说建议+齐齐哈尔乡村走访分享；每题15分满分90分时长60分钟为专项推定明示。范文逐题独立要点复核一致。",
qs=[
wq(1,"（2026·辽宁鞍山·二模）假定你是李华，你校英国交换生Chris想开设一个介绍中国名胜古迹的视频账号（video account），并询问你对这个话题的看法。请你给他回一封邮件，内容包括：1.你的看法及理由；2.提出建议。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Chris,\nYours,\nLi Hua",
"Dear Chris,\nI'm glad to hear that you'll start a video account to introduce places of interest in China. I'm totally in favor of your plan.\nThis topic is very appealing, as China boasts lots of fantastic historic sites and scenic spots, which are unique in the world. Your videos will not only serve as a great window for people to better understand China, but also arouse their interest in coming here in person. To make your videos more vivid, I suggest you share fascinating legends or historical facts behind each site.\nI'm convinced that your video account will definitely go viral online. Wish you great success!\nYours,\nLi Hua",
"完全赞成看法+名胜独特作窗口引人来华理由/分享传说史实建议两要点全覆盖；含as原因状语从句、which非限制性定语从句与that宾语从句。",
["回复信","邮件","看法表达","建议","名胜古迹","视频账号"],"回复信：名胜视频账号看法（2026辽宁鞍山二模）"),
wq(2,"（2026·辽宁名校联盟·二模）假定你是李华，你所在的校乒乓球队正在招收新队员。请给你的交换生朋友Chris写一封邮件，邀请他加入。内容包括：1．球队招新；2．乒乓球的益处；3．报名方式及截止日期。注意：1．写作词数应为80个左右；2．请按如下格式在答题卡的相应位置作答。\nDear Chris,\nYours,\nLi Hua",
"Dear Chris,\nHow's everything going? I'm writing to tell you that our school table tennis team is recruiting new members, and I thought you might be interested.\nPlaying table tennis is a great way to stay fit and improve your reaction time. Plus, it's an excellent opportunity to make new friends who share the same hobby. Since you enjoy sports, this could be perfect for you!\nIf you'd like to join, please sign up at the Sports Center before next Friday, March 25th. Let me know if you need any help!\nYours,\nLi Hua",
"球队招新告知/健身提反应交友益处/体育中心下周五前报名方式截止三要点全覆盖；含that宾语从句与who定语从句。",
["邀请信","邮件","球队招新","乒乓球","运动益处","报名"],"邀请信：乒乓球队招新（2026辽宁名校联盟二模）"),
wq(3,"（2026·哈师大附中·二模）假设你是李华，你的英国好友David对中国传统文化有着浓厚的兴趣。本月，你市博物馆正在举办端午文化数字云展。请你给David写一封邮件，推荐他观看。内容包括：1．云展内容；2．推荐理由。参考词汇：Online Digital Exhibition 数字云展。注意：1．写作词数应为80个左右；2．请按如下格式在答题卡的相应位置作答。\nDear David,\nI hope this email finds you well.\nYours,\nLi Hua",
"Dear David,\nI hope this email finds you well. Since the museum in my city is holding an Online Digital Exhibition highlighting the Dragon Boat Festival, I'm writing to highly recommend it to you.\nThe display offers a fascinating insight into the festival's history, rice dumpling making and dragon boat races with vivid 3D images and interactive AI. By clicking and personalized instructions, you can have access to 3D displays, VR experiences and interactive games which will instantly transport you to the festive atmosphere.\nPersonally, the showcase is a real must-see. If interested, you will definitely enjoy traditional Chinese culture through high-tech fun!\nYours,\nLi Hua",
"历史粽子龙舟3D与AI互动云展内容/高科技感受传统文化必看理由两要点全覆盖；含since原因状语从句、现在分词highlighting作后置定语与which定语从句。",
["推荐信","邮件","端午节","数字云展","传统文化","博物馆"],"推荐信：端午文化数字云展（2026哈师大附中二模）"),
wq(4,"（2026·内蒙古呼和浩特·二模）中国游已成为全球社交平台上的热门话题，你的外国朋友Mike即将来中国旅行，请你给Mike写一封邮件，推荐一座城市。内容包括：(1)推荐城市；(2)推荐理由。注意：(1)写作词数应为80个左右；(2)请按如下格式在答题卡的相应位置作答。\nDear Mike,\nYours,\nLi Hua",
"Dear Mike,\nI'm thrilled to hear that you're coming to China! I highly recommend Beijing as your destination.\nBeijing is a city brimming with history and culture. The Forbidden City, a magnificent palace complex, showcases ancient Chinese architectural brilliance. The Great Wall, which is a world-famous wonder, offers breathtaking views and a sense of awe. Moreover, it's a food paradise. You can savor delicious Peking Duck, a local specialty with crispy skin and tender meat.\nI'm sure you'll have an unforgettable time here.\nYours,\nLi Hua",
"推荐北京/故宫长城历史文化与北京烤鸭美食理由两要点全覆盖；含that宾语从句与which非限制性定语从句。",
["推荐信","邮件","中国游","北京","旅游城市","传统文化"],"推荐信：中国游推荐北京（2026呼和浩特二模）"),
wq(5,"（2026·黑龙江·二模）假如你是李华，你收到英国笔友Mike的来信（如下所示）。请写一封回信，给予他建议，帮助他解决当前遇到的难题。\nTo: Lihua@163.com\nFrom: Mike@163.com\nSubject: An Urgent Trouble — Need Your Advice\nDear Li Hua,\nI am in a dilemma. With graduation approaching, there are divided opinions among my family regarding my future study. I intend to study abroad in China, but my parents want me to stay in the U.K. I find it hard to persuade them. Could you please give me some useful suggestions?\nYours,\nMike\n注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Mike,\nI'm sorry to hear that you're having trouble persuading your parents to let you study in China.\nYours sincerely,\nLi Hua",
"Dear Mike,\nI'm sorry to hear that you're having trouble persuading your parents to let you study in China. I quite understand your situation, and I'd like to share some useful suggestions with you.\nInitially, you'd better have a sincere and calm conversation with your parents. Explain your strong interest in Chinese culture, language and the high-quality education here. At the same time, tell them you will take good care of yourself and keep in touch regularly. In addition, you can show them your clear study plan to prove you are responsible. I believe your parents will understand and support you in the end.\nMay everything go smoothly for you!\nYours sincerely,\nLi Hua",
"真诚平静沟通讲兴趣与教育质量/承诺自理常联系/出示学习计划证明负责建议齐全，回应来信困境；含that宾语从句与不定式目的状语。",
["建议信","回信","邮件","留学抉择","亲子沟通","学习计划"],"建议信：说服父母来华留学（2026黑龙江二模）"),
wq(6,"（2026·黑龙江齐齐哈尔·二模）假定你是李华。为了讲好中国乡村故事，你班上周末分组举办了乡村走访活动。请你给你的英国笔友Peter写封邮件，分享这次活动，内容包括：1．活动内容；2．你的收获。注意：1．写作词数应为80左右；2．请按如下格式在答题卡的相应位置作答。\nDear Peter,\nYours,\nLi Hua",
"Dear Peter,\nI'm writing to share a meaningful class activity with you. To tell stories of China's countryside effectively, our class visited a nearby village last weekend.\nDivided into small groups, we walked around the village, admiring tidy new houses and green farmland. We chatted with local villagers, who shared their pleasant daily life and the great changes in recent years. We also took photos and wrote down their stories to keep the precious memories.\nThis activity enriched my knowledge of rural life and filled me with strong pride in our homeland. It also equipped me with skills to introduce China's countryside to foreign friends clearly and vividly.\nYours,\nLi Hua",
"分组走访看新房农田聊村民拍照记录活动内容/丰富乡村认识自豪并学会介绍收获两要点全覆盖；含过去分词与现在分词作状语、who非限制性定语从句。",
["分享信","邮件","乡村走访","中国故事","活动分享","收获感想"],"分享信：乡村走访活动（2026齐齐哈尔二模）"),
]))
# ---------- 2 黑吉辽蒙二模应用文B5 ----------
PAPERS.append(dict(
file="2026-heijiliaomeng-writing-b-english.json",pid="mock-2026-heijiliaomeng-writing-b-english",
province="黑吉辽蒙（二模应用文专项）",year=2026,grade="高三",duration=50,totalScore=75,
title="黑吉辽蒙二模应用文B 5题：分享活动感谢+劳模展分享+微笑演讲+AI依赖建议+可再生能源介绍",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432141.html",
note="夜雨聆风专题08黑吉辽蒙二模应用文教师版公开预览（前10页）入库B组5题：乌兰察布My Favorite Teacher分享活动感谢+吉林劳模事迹展分享+长春Smile for life演讲+朝阳AI过度依赖建议+长春可再生能源介绍；每题15分满分75分时长50分钟为专项推定明示。吉林二模与长春二模在预览中各出现两题不同主题，按源页出处原样录入明示。范文逐题独立要点复核一致。",
qs=[
wq(1,"（2026·内蒙古乌兰察布市·二模）假定你是李华，你校英语俱乐部新增的主题为“My Favorite Teacher”的每周分享活动深受同学们喜爱。请你代表俱乐部给提供过建议的外教Mr. Brown写一封邮件，内容包括：1.活动影响；2.表达感谢。注意：1.写作词数应为80个左右；2.请按如下格式在答题卡的相应位置作答。\nDear Mr. Brown,\nYours sincerely,\nLi Hua",
"Dear Mr. Brown,\nI would like to extend our sincerest thanks for your valuable suggestion. The newly added weekly sharing session, My Favorite Teacher, has been warmly welcomed by most students.\nThis activity has created a meaningful opportunity for us to express gratitude and share inspiring stories about our teachers. Not only does it encourage public speaking, but it also strengthens the bond between students and teachers. Many members have told us how much they enjoy listening to and participating in these heartfelt stories.\nWe truly appreciate your thoughtful ideas and continued support. Your contribution has made our club more engaging and vibrant.\nYours sincerely,\nLi Hua",
"鼓励表达拉近师生距离受喜爱活动影响/代表俱乐部致谢两要点全覆盖；含Not only部分倒装与how much宾语从句。",
["感谢信","邮件","英语俱乐部","分享活动","师生情谊","外教"],"感谢信：My Favorite Teacher分享活动（2026乌兰察布二模）"),
wq(2,"（2026·吉林·二模）假定你是李华，上周你和同学们参观了市里的劳动模范事迹展览。请你给外国网友Tom写一封电子邮件，和他分享此事，内容包括：（1）参观过程；（2）你的收获。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Tom,\nYours,\nLi Hua",
"Dear Tom,\nI'm writing to share with you an unforgettable experience. Last Sunday, I visited an inspiring exhibition featuring the city's labor models with my classmates.\nDuring the visit, we watched some videos about the models' daily work and read detailed introductions of their stories. They came from different walks of life, devoting themselves to their jobs with great enthusiasm and perseverance, and made remarkable contributions to our city's development.\nI gained a lot from the experience. It taught me that hard work and devotion can create great value.\nI'm looking forward to hearing from you soon.\nYours,\nLi Hua",
"看视频读事迹介绍参观过程/勤奋奉献创造价值收获两要点全覆盖；含现在分词featuring作定语与that宾语从句。",
["分享信","邮件","劳模展览","劳动精神","参观经历","收获感想"],"分享信：劳动模范事迹展（2026吉林二模）"),
wq(3,"（2026·吉林长春·二模）假设你参加一场英语演讲比赛，你抽到的题目是“Smile for life and every day will be sunshine”。请你就该话题展开演讲。演讲的开头已经给出。你的演讲包含以下要点：1.你对此话的理解；2.举个例子。注意：1.写作词数应为80左右；2.请按如下格式在答题卡的相应位置作答。\nDear judges,\nIt is my great honor to give a speech.",
"Dear judges,\nIt is my great honor to give a speech.\nI believe the saying \"Smile for life, and every day will be sunshine\" conveys a powerful truth: our attitude shapes our reality. A genuine smile reflects inner strength and optimism, helping us face challenges with courage and discover hope in ordinary moments.\nLet me illustrate this with an example. Helen Keller, though blind and deaf, chose to embrace life with incredible positivity. Her famous words, \"Keep your face to the sunshine and you cannot see the shadow,\" show how her optimistic spirit turned darkness into light.\nLet us smile not just with our lips, but with our hearts. When we do so, every day truly becomes filled with sunshine. Thank you!",
"态度塑造现实微笑显内在力量乐观理解/海伦凯勒例证两要点全覆盖；含though让步状语从句省略结构与how宾语从句。",
["演讲稿","演讲","微笑人生","乐观态度","举例论证","海伦凯勒"],"演讲稿：Smile for life（2026长春二模）"),
wq(4,"（2026·辽宁朝阳·二模）假定你是李华，你班外教正在鼓励学生使用AI工具辅助英语学习。但你发现部分同学过度依赖AI，不愿独立思考。请你给外教Smith写一封邮件，内容包括：1.说明这一现象；2.提出合理使用AI的建议。注意：1.写作词数应为80个左右；2.请按如下格式作答。\nDear Smith,\nYours,\nLi Hua",
"Dear Mr. Smith,\nI'm Li Hua. I'm writing to share my concern about our use of AI tools in English learning.\nIt can't be denied that AI helps us a lot ranging from checking grammar to finding example sentences for new words. However, I've noticed some classmates rely too heavily on AI. Some classmates have started copying answers directly without thinking and others don't even read the AI-generated content before submitting it. I'm concerned that we won't improve our skills because only when we struggle a little does learning happen.\nI suggest we set some class guidelines. We use it only for checking grammar or explaining difficult points after thinking deeply. Thank you for your time.\nYours,\nLi Hua",
"抄答案不读生成内容过度依赖现象/定班级规范深思后查语法讲难点建议两要点全覆盖；含it形式主语that主语从句与only状语前置倒装。范文称呼作Dear Mr. Smith，题面格式作Dear Smith，明示。",
["建议信","邮件","AI工具","独立思考","英语学习","外教"],"建议信：合理使用AI（2026辽宁朝阳二模）"),
wq(5,"（2026·吉林长春·二模）假定你是李华，你的英国网友Vincent听闻中国可再生能源（renewable energy）的发展在近些年取得巨大进步，写信给你，想了解其发展现状。请你写一封回信，内容包括：（1）中国可再生能源的种类和应用；（2）相较于化石燃料（fossil fuel）的优势。注意：（1）写作词数应为80个左右；（2）请按如下格式在答题卡的相应位置作答。\nDear Vincent,\nBest wishes,\nLi Hua",
"Dear Vincent,\nKnowing that you are interested in the development of renewable energy in China, I'm writing to introduce its types, applications and advantages.\nRecently, renewable energies, ranging from wind power to solar power, have greatly benefited China. For instance, hydro power enables factories to limit their impact on the environment. Besides, street lamps powered by solar energy line the streets. Compared with fossil fuels, not only does renewable energy relieve the energy shortage but also decreases the emission of greenhouse gases.\nHas renewable energy made a difference to your country? I can't wait to hear from you and learn more details.\nBest wishes,\nLi Hua",
"风电太阳能水电种类与工厂路灯应用/缓解能源短缺减温室气体优势两要点全覆盖；含现在分词Knowing作状语、过去分词Compared作状语与Not only部分倒装。",
["介绍信","回信","邮件","可再生能源","绿色发展","环境保护"],"介绍信：中国可再生能源（2026长春二模）"),
]))
# ---------- 3 黑吉辽蒙二模应用文C5 ----------
PAPERS.append(dict(
file="2026-heijiliaomeng-writing-c-english.json",pid="mock-2026-heijiliaomeng-writing-c-english",
province="黑吉辽蒙（二模应用文专项）",year=2026,grade="高三",duration=50,totalScore=75,
title="黑吉辽蒙二模应用文C 5题：球场倡议投稿+模联分享+文化节建议+征文通知+善举演讲",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91432141.html",
note="夜雨聆风专题08黑吉辽蒙二模应用文教师版公开预览（前10页）入库C组5题：大连乒乓球场文明使用倡议投稿+吉林纽约模联气候发言分享+乌兰察布校园文化节给校长建议+东北三省四市I Write with AI征文通知+哈尔滨Small Acts of Kindness演讲；预览未展示15页不入明示。每题15分满分75分时长50分钟为专项推定明示。范文逐题独立要点复核一致。",
qs=[
wq(1,"（2026·辽宁大连·二模）假定你是李华，发现有些同学为了打乒乓球在校园抢占场地。请给学校英文报社“Campus and Me”栏目投稿，呼吁同学们文明规范使用球场，内容包括：1．描述现状；2．提出倡议。注意：1．词数80左右；2．可适当增加细节，以使行文连贯。\nA Call for Proper Use of Table Tennis Courts\nLi Hua",
"A Call for Proper Use of Table Tennis Courts\nRecently, it has become an increasingly noticeable issue that many table tennis enthusiasts occupy the courts inconsiderately, bringing about inconvenience and even unpleasant quarrels among players. To address this, I would like to call on everyone to use the courts in a more civilized and appropriate way.\nFirst, we should avoid using one court for too long, ensuring fair access for more sports lovers. Second, it is essential to follow the \"first come, first served\" principle. Only in this way can we create a more friendly campus atmosphere.\nLet's embrace table tennis with politeness and self-discipline, and work together to make our school a more civilized and warm home for everyone.\nLi Hua",
"抢占场地引不便争吵现状/限时使用先来先到倡议两要点全覆盖；含it形式主语that主语从句、现在分词结果状语与Only倒装。",
["倡议书","投稿","校英文报","乒乓球场","文明规范","校园生活"],"倡议投稿：文明使用乒乓球场（2026大连二模）"),
wq(2,"（2026·吉林·二模）假定你是李华，你最近受邀请参加了纽约举行的国际模拟联合国大会（Model UN），并在一场关于气候变化的全体会议中代表中国发言。以此经历，请给你的英国笔友Maddy写一封电子邮件，内容包括：1.会议前的准备工作；2.辩论中阐述的主要观点；3.你的感想。注意：1.写作词数应为80词左右；2.结构清晰，逻辑严密，语法准确，用词得当；3.请按照如下格式在答题卡的相应位置作答。\nDear Maddy,\nYours,\nLi Hua",
"Dear Maddy,\nI hope this email finds you well. I'm excited to share my experience at the Model UN in New York.\nBefore the conference, I did extensive research on China's climate policies and collected much data.\nDuring the plenary session on climate change, I presented China's efforts like promoting clean energy and carbon neutrality goals.\nIt was an amazing experience. I not only enhanced my understanding of global issues but also felt proud to represent my country on an international stage.\nWhat about you? Have you had any similar experiences?\nYours,\nLi Hua",
"调研气候政策收集数据准备/清洁能源碳中和观点/增进理解自豪代表中国感想三要点全覆盖；含省略that宾语从句与not only...but also并列谓语。",
["分享信","邮件","模拟联合国","气候变化","国际视野","经历感想"],"分享信：纽约模联气候发言（2026吉林二模）"),
wq(3,"（2026·内蒙古自治区乌兰察布市·二模）假定你是李华，你所在的学校计划举办一场校园文化节，并希望通过此次活动展示学生的多元才艺和创意。请你根据以下提示，给校长写一封建议信，提出你的活动设想。内容包括：1.活动目的及形式；2.表达期待。注意：1.词数80左右；2.内容连贯，语言得体；3.开头和结尾已给出，不计入总词数。\nDear Principal,\nSincerely,\nLi Hua",
"Dear Principal,\nI'm writing to share some ideas for the upcoming campus culture festival.\nGiven that it aims to showcase students' diverse talents and creativity, I suggest holding talent shows, art exhibitions and handicraft fairs. These activities will not only provide platforms for students to display their skills but also foster an atmosphere of creativity and cooperation. I firmly believe that with careful planning, this event will surely be a great success.\nI'm looking forward to your consideration and the wonderful festival.\nSincerely,\nLi Hua",
"展示多元才艺创意目的与才艺展美术展手工集市形式/期待采纳与节日成功两要点全覆盖；含given that原因状语从句与that宾语从句。",
["建议信","校长","校园文化节","活动设想","才艺展示","创意合作"],"建议信：校园文化节设想（2026乌兰察布二模）"),
wq(4,"（2026·东北三省四市教研联合体·二模）你校正在进行英语征文活动，要求参赛学生以“I Write with AI”为题写一篇征文。作为学生会主席，请写一个活动通知。内容包括：1.活动的目的；2.征文的题目及要求；3.鼓励参加。注意：(1)词数80左右；(2)请按如下格式在答题卡的相应位置作答。\nNotice",
"Notice\nOur school is holding an English essay-writing competition with the theme \"I Write with AI\". The aim is to arouse your awareness of the impact of AI on writing and boost your creativity.\nThe required title is \"I Write with AI\". Your essay should be within 120 words, clearly stating your experiences, feelings, and opinions about writing with the assistance of AI. It should be original and well-structured.\nThis is a great platform to demonstrate your writing skills and innovative thinking. We sincerely hope all of you can actively participate.\nPlease submit your essays to your English teachers before September 20th.",
"唤起AI写作影响意识激发创意目的/同题120词内原创结构清晰要求/鼓励参加并9月20日前交稿三要点全覆盖；含现在分词stating作状语。",
["通知","活动通知","征文比赛","AI写作","学生会","校园活动"],"通知：I Write with AI征文（2026东北三省四市二模）"),
wq(5,"（2026·黑龙江哈尔滨·二模）你校将举办一次以Small Acts of Kindness为主题的英语演讲比赛。请你写一篇演讲稿参加此项活动，内容包括：1.践行小善举的意义；2.具体建议；3.发出倡议。注意：1.写作词数应为80个左右；2.请按如下格式在答题纸的相应位置作答。\nSmall Acts of Kindness\nGood morning, everyone!\nThank you!",
"Small Acts of Kindness\nGood morning, everyone!\nToday, I'd like to talk about small acts of kindness. Small acts of kindness are like tiny seeds, which seem insignificant but can grow into something amazing. A simple smile, a helping hand or a kind word can brighten someone's day and create a ripple effect of positivity.\nI suggest we start with small steps: offer to carry a neighbor's groceries, hold the door for someone or pick up a piece of trash on the street. Let's make kindness a habit. Together, we can create a warmer, more caring world. Let your small acts of kindness inspire others to do the same.\nThank you!",
"小善如种子点亮他人涟漪效应意义/提杂货扶门捡垃圾具体建议/让善意成习惯倡议三要点全覆盖；含which非限制性定语从句与suggest省略that宾语从句。",
["演讲稿","演讲","小善举","善意","倡议","社会责任"],"演讲稿：Small Acts of Kindness（2026哈尔滨二模）"),
]))
# ---------- 4 重庆名校联盟听力20 ----------
T1="Text 1\nM: I need to talk to that man. Let's grab a taxi and follow him!\nW: Which man? The one that just got on a bus?\nM: No. The one that rode away on a motorcycle.\n"
T2="Text 2\nM: How do I separate my recycling material again?\nW: The big blue box is for paper products, the medium-sized one is for metal waste, and the small one is for plastic.\n"
T3="Text 3\nM: Wow, Jennifer! You just ran a new personal record! If you were three seconds faster, you would have broken this year's school record.\nW: My time is 10 seconds slower than the national record. I still have a lot of work to do.\n"
T4="Text 4\nW: It is already 4 o'clock. My flight leaves in two hours.\nM: You'd better leave now. Rush hour starts at 5 o'clock.\n"
T5="Text 5\nW: Can you turn off the light in the kitchen, please? I can see the reflection on the screen.\nM: No problem. Do you want me to make us something to eat for the movie?\n"
T6="Text 6\nM: May I help you?\nW: Yes, I have a reservation at a hotel. The address is One Beach Road. Can you tell me the best way to get there?\nM: Excellent choice, madam. You are staying at the best place in Singapore. To get there, you can take a taxi, or the underground also stops very nearby. From the stop, you'll just have to walk several minutes to the front desk. But once you check in, the doorman will help you with your bags.\nW: OK, the underground, and then a short walk. Thanks a lot.\n"
T7="Text 7\nW: How are you, Mr. Smith?\nM: Fine. It's nice to see you. So, are you enjoying the party?\nW: Yeah, it's great. The music, the decorations, the food... everything.\nM: How time flies! I can't believe all you kids are graduating. I don't know when we can meet again.\nW: Right. I will miss you. I'll never forget your lively lectures and your sense of humor.\nM: Thanks. Do you have any plans this summer before you go to college?\nW: I've applied for a job at a store as a salesgirl. Who else has plans for the vacation?\nM: Mary is applying for a part-time job at a restaurant, and Peter is going to volunteer at a hospital.\nW: Wonderful! Oh, excuse me. Peter seems to be leaving. I just want to tell him something.\nM: No problem.\n"
T8="Text 8\nW: Have your aunt and uncle left their home yet?\nM: Yes, they arrived in San Francisco two weeks ago. It seems like they'll be staying with us for a while.\nW: I hope it isn't too long before they can return to Hawaii. Is their community in danger?\nM: No, it isn't anywhere near the volcanic activity. It's actually on the other side of the island. They left just in case the volcano erupts in a very big way. All the recent activity has been relatively slow. If the volcano explodes suddenly, it will be too late.\nW: How long do your relatives plan to stay?\nM: I have no idea. Maybe another month, maybe two months... We watch the news every day to find out what the volcano is doing.\nW: They must be afraid!\nM: Not my aunt and uncle! They've lived in Hawaii all their lives. They've experienced a few major eruptions, too. They think it's fun living with my family. They only complain that it's too cold.\n"
T9="Text 9\nM: Do you know what you're going to do for spring break?\nW: My parents want to take my brother and me to Mexico. But I don't really want to go outside the country.\nM: Why not? Mexico is supposed to be amazing!\nW: To tell you the truth, I'm a little scared of flying.\nM: Have you been on a plane before?\nW: Yeah, a few times... and I hated it every time!\nM: Well, maybe you can just listen to some relaxing music during the flight.\nW: I guess so. But I also don't speak Spanish. How am I supposed to enjoy my vacation when I can't even communicate with anyone?\nM: I'm sure you could pick up a few words. Spanish is a pretty easy language to learn. I've only been taking it for a year and I can already have some simple conversations with people. But tons of people in Mexico speak English.\nW: They do?\nM: Of course. Have you seen pictures of the beaches in Mexico?\nW: Uh, no...\nM: Take a look at this. My cousin went to Cancun last summer vacation, and he had a great time.\nW: Wow, those are some beautiful beaches. Maybe I would like Mexico after all.\n"
T10="Text 10\nRitchie Valens is one of the most famous American rock and roll musicians from the 1950's. He was born in Los Angeles, California to Mexican parents. When he was little, he taught himself to play the guitar, which he played for many years later. He was originally left-handed, but taught himself to play with his right. He also learned two other instruments. In 1958, someone heard his song Donna and helped him make his first record. One song, La Bamba, became an instant hit and is still considered one of the greatest songs of all time. Sadly, on February 3rd, 1959, Ritchie Valens died in a plane crash, along with two other famous musicians, Buddy Holly and J. P. Richardson. After a concert, some of the musicians decided to fly home. Unfortunately, there was only one small plane and not everyone could fit. J. P. Richardson was given a seat because he was sick. Ritchie Valens won a game with another musician, and Buddy Holly knew the pilot. That day is now remembered as \"The Day the Music Died\". Another musician named Don McLean wrote a beautiful song for them called American Pie.\n"
def lq(no,text,q,opts,ans,ana,tags,src):
    return Q(no,"听力",1.5,text+q,opts,ans,"录音稿核对+独立作答一致："+ana,L+tags,src)
PAPERS.append(dict(
file="2026-chongqing-mingxiao-listening-english.json",pid="mock-2026-chongqing-mingxiao-listening-english",
province="重庆（名校联盟一联）",year=2026,grade="高三",duration=20,totalScore=30,
title="2026届重庆名校联盟一联英语听力20题（带录音稿，无音频）",
sourceName="言德育才",url="http://www.yandeyc.com/daan/20251101223664.html",
note="重庆市名校联盟2025-2026学年度第一期第一次联合考试（高2026届）英语听力部分20题入库，题干含完整录音稿，无音频文件（注明无音频，靠录音稿核对）；同卷写作2题另套入库，阅读15与七选五5本批未收（D篇藏经洞年份源作1990应为1900等源误明示）、完形语法超配额不收。录音稿标点规范化、题干问号补齐明示。每题1.5分满分30分时长20分钟按原卷。逐题独立作答与原答案一致。",
qs=[
lq(1,T1,"1. Which person does the man want to follow?",["A. The man on the bus.","B. The woman in the taxi.","C. The man on the motorcycle."],"C","男士否定公交上的人，明说要跟骑摩托离开的人。",["细节理解","人物辨别","出行场景","否定排除"],"重庆名校联盟听力第1题"),
lq(2,T2,"2. Where should the man put used envelopes?",["A. In the biggest box.","B. In the medium-sized box.","C. In the smallest box."],"A","信封是纸制品，大蓝箱装paper products，即最大的箱子。",["细节理解","垃圾分类","推理判断","生活场景"],"重庆名校联盟听力第2题"),
lq(3,T3,"3. What record did the woman just break?",["A. Her personal record.","B. The school record.","C. The national record."],"A","男士明说ran a new personal record，校纪录差3秒、全国纪录差10秒均未破。",["细节理解","数字辨别","体育场景","干扰项辨别"],"重庆名校联盟听力第3题"),
lq(4,T4,"4. When will the flight take off?",["A. At 4 o'clock.","B. At 5 o'clock.","C. At 6 o'clock."],"C","现在4点、航班两小时后起飞，即6点；5点是晚高峰开始。",["时间计算","细节理解","出行场景","数字辨别"],"重庆名校联盟听力第4题"),
lq(5,T5,"5. Where does the conversation most likely take place?",["A. At a cinema.","B. At the speakers' home.","C. At a restaurant."],"B","关厨房灯、做吃的看电影，对话发生在家里。",["地点推断","家庭场景","细节理解","推断"],"重庆名校联盟听力第5题"),
lq(6,T6,"6. What is the woman doing?",["A. Asking the way.","B. Making a reservation.","C. Getting help with her bags."],"A","女士已订酒店，问去One Beach Road的最佳路线，是在问路。",["行为理解","问路","酒店场景","细节理解"],"重庆名校联盟听力第6题"),
lq(7,T6,"7. How will the woman go next?",["A. By taxi.","B. On foot.","C. By subway."],"C","女士选the underground再短距离步行，主要交通是地铁。",["出行方式","细节理解","选择确认","酒店场景"],"重庆名校联盟听力第7题"),
lq(8,T7,"8. What are the speakers doing?",["A. Attending a party.","B. Discussing a lecture.","C. Working part-time at a hospital."],"A","男士问are you enjoying the party，谈音乐装饰食物，两人在参加派对。",["活动理解","毕业派对","细节理解","校园场景"],"重庆名校联盟听力第8题"),
lq(9,T7,"9. Which job has the woman applied for?",["A. Waitress.","B. Volunteer.","C. Salesgirl."],"C","女士明说applied for a job at a store as a salesgirl；服务员与志愿者是Mary与Peter的计划。",["细节理解","职业辨别","干扰项辨别","假期计划"],"重庆名校联盟听力第9题"),
lq(10,T7,"10. What is the probable relationship between the speakers?",["A. Father and daughter.","B. Teacher and student.","C. Classmates."],"B","女士难忘男士的lectures与幽默感，男士称you kids毕业，两人是师生。",["人物关系","校园场景","推断","毕业"],"重庆名校联盟听力第10题"),
lq(11,T8,"11. Why did the man's aunt and uncle leave their home?",["A. To visit family.","B. To have a vacation.","C. To escape the natural disaster."],"C","为防火山大喷发just in case提前离开夏威夷，属躲避自然灾害。",["原因理解","火山","细节理解","推断"],"重庆名校联盟听力第11题"),
lq(12,T8,"12. How do the man's relatives find out what the volcano is doing?",["A. They call their relatives.","B. They read the newspaper.","C. They watch news programs."],"C","明说We watch the news every day了解火山动向。",["细节理解","新闻","火山","信息获取"],"重庆名校联盟听力第12题"),
lq(13,T8,"13. What do the man's aunt and uncle think about San Francisco?",["A. It isn't very fun.","B. It's too cold.","C. It's scary to visit."],"B","他们觉得同住有趣，only complain that it's too cold。",["细节理解","态度理解","居住感受","干扰项辨别"],"重庆名校联盟听力第13题"),
lq(14,T9,"14. What are the speakers talking about?",["A. Their trip abroad.","B. Vacation plans.","C. Cultural differences."],"B","开篇问spring break打算，围绕去墨西哥的假期计划展开。",["主旨理解","假期计划","旅游","话题概括"],"重庆名校联盟听力第14题"),
lq(15,T9,"15. Why doesn't the woman want to go to Mexico?",["A. She's afraid of flying.","B. She hates the food there.","C. She went there with her cousin last summer."],"A","女士明说a little scared of flying且每次坐飞机都讨厌。",["原因理解","细节理解","旅游","情感理解"],"重庆名校联盟听力第15题"),
lq(16,T9,"16. What do we know about the man?",["A. He relaxes himself through music during the flight.","B. He's been learning Spanish for a year.","C. He can fluently speak Spanish."],"B","男士学西班牙语一年、能简单对话，非流利；听音乐是给女士的建议。",["细节理解","语言学习","干扰项辨别","人物信息"],"重庆名校联盟听力第16题"),
lq(17,T9,"17. What probably makes the woman change her mind?",["A. The beauty of the beaches in Mexico.","B. The possibility of learning some Spanish.","C. Many people speaking English in Mexico."],"A","看过坎昆海滩照片后女士说Maybe I would like Mexico after all，海滩美景使她改主意。",["原因推断","旅游","态度转变","细节理解"],"重庆名校联盟听力第17题"),
lq(18,T10,"18. In which year did Ritchie Valens make his first record?",["A. 1950.","B. 1958.","C. 1959."],"B","独白明说In 1958有人听到Donna帮他录了第一张唱片；1959是空难年份。",["数字辨别","独白理解","音乐人物","细节理解"],"重庆名校联盟听力第18题"),
lq(19,T10,"19. What was Ritchie Valens's most famous song?",["A. La Bamba.","B. American Pie.","C. Donna."],"A","La Bamba instant hit且被视为史上最伟大歌曲之一；American Pie是Don McLean纪念之作。",["细节理解","独白理解","音乐人物","干扰项辨别"],"重庆名校联盟听力第19题"),
lq(20,T10,"20. Who got a seat on the plane because of illness?",["A. Don McLean.","B. Buddy Holly.","C. J. P. Richardson."],"C","独白明说J. P. Richardson was given a seat because he was sick。",["细节理解","独白理解","音乐人物","原因理解"],"重庆名校联盟听力第20题"),
]))
# ---------- 5 重庆名校联盟写作2 ----------
PAPERS.append(dict(
file="2026-chongqing-mingxiao-writing-english.json",pid="mock-2026-chongqing-mingxiao-writing-english",
province="重庆（名校联盟一联）",year=2026,grade="高三",duration=40,totalScore=40,
title="2026届重庆名校联盟一联英语写作2题：中国品牌分享信+读后续写洪水之夜",
sourceName="言德育才",url="http://www.yandeyc.com/daan/20251101223664.html",
note="重庆市名校联盟一联写作两节入库：应用文回信分享欣赏的中国品牌（15分，开头已给）+读后续写城市洪水被困获陌生人收留（25分，原文与段首句齐全）；满分40分时长40分钟为专项推定明示。范文逐题独立要点/情节复核一致。",
qs=[
Q(1,"写作·应用文",15,
"假设你是明光中学的学生李华，你的英国笔友Mike在邮件中提到，他感觉中国的科技产品在全球越来越有影响力，但了解不多。请你给他写一封回信，与他分享一个你欣赏的中国品牌。内容包括：1.简要介绍该品牌及其成就；2.阐述它带给你的启示。注意：1.词数80左右；2.可适当增加细节，以使行文连贯；3.请按书信格式作答，信的开头已给出，不计入总词数。\nDear Mike,\nI am so glad to receive your email and learn about your interest in Chinese brands.\nYours,\nLi Hua",
[],
"Dear Mike,\nI was so glad to receive your email and learn about your interest in Chinese brands. You asked me to share one that I truly admire—and Huawei immediately came to mind.\nAs a global leader in communication technology, Huawei is not only known for its innovative products but also for its remarkable spirit. What inspires me most is its determination. Even when facing significant challenges, Huawei never gave up on its mission. Its story has taught me that real success comes from facing difficulties with confidence and perseverance, not avoiding them.\nI believe brands like Huawei are truly illuminating the world stage. I'm really curious to know what you think! Looking forward to your reply.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：华为通信技术全球领先创新产品成就介绍/面对挑战不放弃使命的决心启示两要点全覆盖；含What主语从句与that宾语从句。范文开头作I was so glad，题面已给开头作I am so glad，明示。",
W+["分享信","回信","邮件","中国品牌","科技创新","品牌精神"],"分享信：欣赏的中国品牌（2026重庆名校联盟一联）"),
Q(2,"写作·读后续写",25,
"阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nWaking up, I looked at the overcast sky, thought a bit and then decided to go to work after all. This was two years ago, when I worked at a bank. As I travelled from my house, the rain kept advancing. I reached the office quite smoothly, but a few hours later, our phones started buzzing with news of flooding in various parts of the city.\nLooking out of the window, my colleagues and I found that the steady drizzle (毛毛雨) had grown into a downpour. We got a bit nervous, since none of us in the city have forgotten its worst floods a decade ago.\nAt about 12:30 pm, after an alert from the city government, the bank let the staff leave early. Some colleagues, who had already left, called to say that they were stranded (被滞留的). The train services had been stalled (停止运转) and there were no other means of transport available either. A senior colleague, who happened to live in the same district, offered me a lift in his car. I agreed happily, and so did other colleagues, since it would have been risky to walk into the driving rain.\nThe rain poured down continuously, with waist-high water soon on the road. In the midway, the rainwater reached our car's engine. We had no option but to park nearby. The first dry place we found was under a giant tree. We also spotted a tea stall nearby and got ourselves some much-needed tea and refreshments.\nAll along, I got phone calls from my wife and parents, who were tracking the flood situation on TV and anxious for me. We looked up weather updates on our mobile phones and got more and more tense—home seemed far away. If it had not been for my portable (便携的) power bank, all our phones would have been dead.\nOur train of thought was suddenly interrupted by a raised voice. We looked around and found a lady calling out from the balcony of a building behind us, \"Please come in and make yourselves comfortable. How long will you stand out there?\" She shouted out. We thanked her, but continued to wait.\n注意：(1)续写词数应为150个左右；(2)请按如下格式在答题卡的相应位置作答。\nAfter half an hour or so, I felt a touch on my shoulder.\nWe didn't want further favours, but the family seemed to sense our must to spend the night.",
[],
"After half an hour or so, I felt a touch on my shoulder. The lady from the balcony came with her brother. They persuaded us to follow them. We were pleased to meet the family. We were offered tea and the use of their washroom. Grateful for everything, we assured them that we would leave as soon as the water went down. However, the family insisted that we have dinner that was being cooked for us.\nWe didn't want further favours, but the family seemed to sense our must to spend the night. Despite our hesitation, they brought carpets and mats, spread them out and asked us to make ourselves comfortable. We were simply touched by their kindness. At about 4 am, the floodwaters finally started to go down. Extremely relieved at this, we started heading out. Not wanting to disturb our sleeping hosts, we quietly slipped a thank-you note under their door and left.",
"参考续写核对+独立情节复核一致：第一段女士与弟弟下楼劝入、奉茶借洗手间、坚持留晚饭；第二段铺毯垫留宿、凌晨四点水退、留感谢字条悄然离开，段首句衔接与陌生人善意主题一致；含that宾语从句与现在分词状语。",
C+["城市洪水","陌生人善意","被困获助","感恩","情节衔接","主题升华"],"读后续写：洪水之夜获收留（2026重庆名校联盟一联）"),
]))
# ---------- 6 淄博一模阅读15 ----------
PA="""A
TCM Olfaction Diagnosis Meets Modern Sensing Technology
TCM Olfaction Diagnosis
Traditional Chinese Medicine (TCM), with a history of thousands of years, uses four main methods for diagnosis. Among them, olfaction diagnosis, diagnosis by smell, known as "Wen Zhen", plays a vital role. It involves assessing a patient's health by noticing smells from their breath or body. However, this method has long depended heavily on the doctor's personal experience, which can lead to inconsistent results and makes it difficult to measure precisely.
Modern Tech's Transformation
Modern technology is now transforming this long-standing challenge. Scientists have found that human breath contains a variety of minute chemical substances known as volatile organic compounds (VOCs). These VOCs, when captured and analyzed by modern detecting devices, form a unique digital "breathprint" for each individual — a specific profile of VOCs. This profile can reflect the body's health conditions, which corresponds with the core principles of TCM olfaction diagnosis. By analyzing the breathprint, the subjective art of traditional olfactory diagnosis can be converted into objective and measurable data, laying a solid foundation for its scientific standardization.
Future prospects
With the help of VOC detection methods and artificial intelligence (AI), TCM smell diagnosis is becoming more scientific. AI can analyze complex VOC data to recognize TCM patterns and even point out possible problems in certain body systems with much greater consistency. Although challenges remain, such as setting standards for breath sample collection and clearly defining TCM patterns, integrating ancient TCM wisdom with modern science keeps the value of traditional TCM while giving it a new scientific foundation. This combination is expected to make TCM diagnosis more standard and open up new opportunities for healthcare development around the world.
"""
PB="""B
For fifteen years as a Toronto corporate lawyer, my life was measured in hours and deadlines. Efficiency was not just a habit; it was my identity. Then I joined a wilderness canoe (独木舟) trip in northern Quebec — a decision that would challenge everything I believed about time.
Our guide, a Cree elder named Joseph, moved with a deliberateness that initially frustrated me. Each morning, he spent nearly an hour making tea, watching the lake, reading the sky. I calculated how much ground we could cover. Three days later, I finally asked why we couldn't pack up faster.
He looked at me with something between amusement and pity. "Where are you going that's so important?" The question caught me off guard. I opened my mouth and realized I had nothing to say. A sudden emptiness washed over me, leaving me completely speechless. But his next words struck deeper. "My people have traveled these waters for thousands of years," he said. "The ones who hurry make mistakes. They miss the signs. They tip their canoes in rapids they should have seen. The river doesn't care how fast you want to go."
I brushed off his words as romantic wisdom until we ran a set of rapids. I was in the bow, paddling hard, focused on speed. Joseph called from the stern (船尾): "Slow down. Feel the water." I turned a deaf ear to him. Moments later, we caught an edge I hadn't noticed, and the canoe tipped, throwing us both into freezing water.
As we dragged the canoe ashore, Joseph said nothing. His silence was more overwhelming than any lecture. That night, sitting by the fire, I began to understand. My whole life had been about conquering time. But here, speed had literally sunk me.
I returned to Toronto with something fundamental shifted. When colleagues race through meetings, checking emails while pretending to listen, I find myself thinking of Joseph. The river still flows through me — a quiet reminder that some things cannot be rushed. The unhurried are not always slow; sometimes, they are simply wise enough to recognize what deserves their full attention.
"""
PC="""C
Berlin's East Side Gallery attracts millions of visitors each year. Tourists crowd before vibrant murals (壁画) painted after the Cold War, but few pause to consider what lies beneath the paint: an original section of the Berlin Wall. The art has become the attraction; the history it covers has faded into background. This pattern extends far beyond Berlin. Across the globe, old buildings fall for new developments. The logic seems unarguable: cities must grow, economies must expand. But what disappears when we erase (清除) the physical traces of our past?
Urban historian Dolores Hayden describes cities as "palimpsests" — manuscripts written upon repeatedly, earlier versions never fully erased. In her study of Los Angeles, she documented how development projects repeatedly tore down communities inhabited by Mexican-American and African-American families, replacing them with freeways and squares. The new structures served economic ambitions, but they also erased material evidence that these communities ever existed. "When the buildings disappear," Hayden writes, "so does the tangible (有形的) proof that these people lived here, worked here, mattered here."
Some argue that memory can survive through photographs and documents. In fact, there is a difference between knowing about a place and experiencing it. A photograph of an old church conveys its appearance; walking through its doors conveys something else entirely — the height of the ceiling, the echo of footsteps, the weight of silence. These are not details; they are the substance of embodied memory.
Research in environmental psychology suggests that physical spaces maintain collective identity. When communities lose familiar landmarks, they lose reference points that connect individuals to shared history. The result can be spatial disorientation — not merely not knowing where you are, but not knowing who you are in relation to those who came before.
None of this argues against all development. Every generation inherits a city and passes one on. Some walls are meant to fall. Others are meant to stand — physical spaces ground memory in ways that images alone cannot, grounding us in a past that continues to shape who we are.
"""
PD="""D
Time is something we feel every day — rushing to school, glancing at watches, counting down minutes. Yet, surprisingly, modern physics struggles to explain why time moves forward at all. Einstein's theory of relativity describes time as part of a fixed 4D spacetime, where past, present, and future coexist like pages in a book. Quantum mechanics (量子力学) does not naturally treat time as special — many processes could run backward just as well. So where does time's flow come from?
A groundbreaking perspective was proposed in 1983 by scientists Page and Wootters. They proposed that time is an illusion (幻觉) created by quantum entanglement (纠缠). They envisioned the universe as a timeless quantum state. When one part acts as a "clock" and becomes entangled with the rest, time seems to emerge — just like page numbers help us read a story in order.
Experimental support is accumulating. In a 2024 study, scientists created a model using entangled quantum magnets and a spring. The entire system was static (静态的), yet the spring's state changed over time relative to the clock, demonstrating how time might arise from entanglement.
But what could serve as the universe's real clock? Italian physicist Paola Verrucci points to black holes. They are isolated, highly energetic, and — thanks to Hawking radiation — can entangle with the outside world. "It's a perfect clock," she says. "You can't touch it, but you can be linked to it."
More strikingly, Verrucci argues time's direction may come from quantum measurement. Each time we observe reality, possibilities collapse into facts — a one-way process. "You create time," she says, "when you ask what time it is." This view transforms our role from passive witnesses of time to active participants. Time may not be a pre-existing river carrying us, but a story we co-write through our interactions with a quantum universe.
"""
def rq(no,passage,q,opts,ans,ana,tags,src,score=2.5):
    return Q(no,"阅读理解",score,passage+q,opts,ans,"原答案核对+独立作答一致："+ana,R+tags,src)
PAPERS.append(dict(
file="2026-zibo-reading-english.json",pid="mock-2026-zibo-reading-english",
province="山东淄博（一模）",year=2026,grade="高三",duration=35,totalScore=37.5,
title="2026届淄博一模英语阅读15题：中医闻诊/独木舟慢行/城市记忆/时间起源",
sourceName="四季读书网",url="https://sjds.net/586365.html",
note="山东省淄博市2026届高三3月模拟考试（一模）阅读理解第一节15题入库（A科普说明文中医闻诊与传感技术3题+B记叙文独木舟慢行4题+C议论文城市物理空间与记忆4题+D科普说明文量子纠缠与时间起源4题）；每题2.5分满分37.5分按原卷，时长35分钟为专项推定明示。同卷七选五与读后续写另套入库，图表应用文与存量同题查重剔除，听力无录音稿文本不收，完形语法超配额不收。B篇Creek按Cree、D篇treats按treat录入明示。逐题独立作答与原答案一致。",
qs=[
rq(21,PA,"21. Why is VOCs analysis adopted in TCM Olfaction Diagnosis?",["A. To focus on serious diseases.","B. To make diagnosis more objective.","C. To apply artificial intelligence.","D. To replace traditional methods."],"B","闻诊靠个人经验结果不一致难精确测量，VOC分析把主观艺术转为objective and measurable data。",["科普说明文","细节理解","中医闻诊","传感技术","目的理解","传统文化"],"淄博一模阅读A第21题"),
rq(22,PA,"22. In which step is the \"breathprint\" formed?",["A. Sample Collection.","B. VOCs Detection.","C. Data Processing.","D. Results Analysis."],"B","VOCs被现代检测设备captured and analyzed时形成breathprint，属VOCs检测环节。",["科普说明文","细节理解","中医闻诊","流程理解","breathprint","传感技术"],"淄博一模阅读A第22题"),
rq(23,PA,"23. Where is the text probably taken from?",["A. A TCM guidebook.","B. A medical exam paper.","C. A patient care brochure.","D. A medical technology journal."],"D","全文谈闻诊与VOC检测AI结合的科学化，属医疗科技期刊文章。",["科普说明文","出处推断","中医闻诊","文章类型","推理判断","传感技术"],"淄博一模阅读A第23题"),
rq(24,PB,"24. What made the author speechless according to paragraph 3?",["A. His lack of communication skills.","B. Joseph's rude attitude towards him.","C. Joseph's simple but powerful question.","D. His embarrassment at his impatience."],"C","Joseph问Where are you going that's so important，作者无言以对、speechless。源页Creek按Cree录入明示。",["记叙文","细节理解","独木舟","人生感悟","原因理解","人物对话"],"淄博一模阅读B第24题"),
rq(25,PB,"25. What do the underlined words \"brushed off\" mean in paragraph 4?",["A. Ignored.","B. Rejected.","C. Embraced.","D. Doubted."],"A","作者把Joseph的话当浪漫智慧不予理会、turned a deaf ear，意为忽视。",["记叙文","词义猜测","独木舟","语境推断","人生感悟","短语理解"],"淄博一模阅读B第25题"),
rq(26,PB,"26. What does the author's experience show?",["A. Speed itself is an obstacle to real success.","B. Native wisdom offers answers to urban stress.","C. True progress requires knowing what matters.","D. Wilderness travel transforms anyone who tries it."],"C","作者领悟有些事不能催促、不匆忙者懂得什么值得全心投入，即真进步须知何为重要。",["记叙文","推理判断","独木舟","主题理解","人生感悟","慢生活"],"淄博一模阅读B第26题"),
rq(27,PB,"27. Which might be a suitable title for the text?",["A. A Wise Cree Guide","B. A Canoe Adventure","C. The Efficiency Trap","D. The River's Pace"],"D","全文以河流节奏喻不可催促之事，末段The river still flows through me，D最贴主题。",["记叙文","标题选择","独木舟","主旨大意","人生感悟","慢生活"],"淄博一模阅读B第27题"),
rq(28,PC,"28. What is the function of paragraph 1?",["A. To present a phenomenon and introduce the topic.","B. To contrast historical significance with modern appeal.","C. To criticize the over-commercialization of historic sites.","D. To explain why history is overlooked and underestimated."],"A","首段以东边画廊艺术掩盖历史现象引出抹除过去痕迹的议题。",["议论文","段落功能","城市记忆","历史保护","篇章结构","现象引入"],"淄博一模阅读C第28题"),
rq(29,PC,"29. What does the example of Los Angeles intend to illustrate?",["A. The cost of urban development.","B. The role of economic ambitions.","C. The preservation of tangible proof.","D. The success of redevelopment projects."],"A","洛杉矶开发拆毁少数族裔社区建高速广场，抹除存在证据，说明城市发展的代价。",["议论文","例证理解","城市记忆","城市发展","论证方法","历史保护"],"淄博一模阅读C第29题"),
rq(30,PC,"30. What can be inferred about the communities losing landmarks?",["A. They cherish shared history.","B. They face identity confusion.","C. They maintain collective identity.","D. They prioritize growth over memory."],"B","失去地标即失去连接共同历史的参照点，导致不知自己是谁的身份迷失。",["议论文","推理判断","城市记忆","集体认同","地标","空间迷失"],"淄博一模阅读C第30题"),
rq(31,PC,"31. What does the text convey?",["A. History outweighs art in value.","B. Photos preserve memory inadequately.","C. Cities face a growth-or-history choice.","D. Physical spaces hold irreplaceable memory."],"D","末段物理空间以影像无法替代的方式锚定记忆，全文传达其不可替代性。",["议论文","主旨大意","城市记忆","物理空间","历史保护","主题升华"],"淄博一模阅读C第31题"),
rq(32,PD,"32. What can we know from paragraph 1?",["A. The theory of relativity views time as independent of space.","B. Modern physics can explain why time moves forward easily.","C. Quantum mechanics specially focuses on the study of time.","D. Our understanding of time varies from physics perspectives."],"D","相对论视时间为四维时空一部分、量子力学不特殊对待时间，不同物理视角理解各异。源页treats按treat录入明示。",["科普说明文","细节理解","时间起源","相对论","量子力学","观点对比"],"淄博一模阅读D第32题"),
rq(33,PD,"33. Why did the scientists create the model?",["A. To explain the quantum entanglement.","B. To support a timeless quantum state.","C. To show how time comes from entanglement.","D. To confirm time exists in a static universe."],"C","2024模型中弹簧状态相对时钟变化，演示时间如何由纠缠产生。",["科普说明文","目的理解","时间起源","量子纠缠","实验模型","细节理解"],"淄博一模阅读D第33题"),
rq(34,PD,"34. Which viewpoint might Verrucci agree with?",["A. Hawking radiation generated time.","B. There is no ideal clock in universe.","C. Observing time helps to create time.","D. Time existed as a river before humans."],"C","Verrucci明说You create time when you ask what time it is，观测参与创造时间。",["科普说明文","观点理解","时间起源","量子测量","人物观点","推理判断"],"淄博一模阅读D第34题"),
rq(35,PD,"35. What is the main purpose of the text?",["A. To present the history of quantum mechanics.","B. To explore the origin of time from quantum links.","C. To compare a couple of known spacetime theories.","D. To illustrate technology of quantum entanglement."],"B","全文探讨时间流逝源于量子纠缠与测量，旨在从量子关联探索时间起源。",["科普说明文","写作目的","时间起源","量子纠缠","主旨大意","物理前沿"],"淄博一模阅读D第35题"),
]))
# ---------- 7 淄博一模七选五5+读后续写1 ----------
SEVEN="""As humanoid robots begin to enter warehouses and factories, a critical question arises: do we need special safety rules for them? The answer is yes, and for several important reasons.
___36___ Unlike traditional industrial robots that can be stopped instantly by hitting an emergency button, humanoids are "dynamically stable." This means they need power to stay upright. If you cut the power, they will likely fall over, potentially causing serious injury to nearby workers.
There is the challenge of defining what exactly needs to be regulated. How should we classify a humanoid robot? Does it need legs? Arms? A head? ___37___ This approach would allow safety standards to keep pace with technological innovation without being limited by appearance.
Communication between robots and humans presents another concern. If robots are to share space with people, they must be able to signal their intentions clearly. For instance, a robot walking around a corner needs to indicate its direction so that people are not surprised. ___38___
There is a psychological factor to consider. People naturally expect more from robots that look like human. ___39___ Experts recommend that safety standards include emotional safety assessments to prevent confusion or stress.
These standards help companies build trust in their products and sell them more easily in different countries, while also giving regulators a clear guide for creating their own rules. ___40___ As Vicentini notes, a practical standard must find a balance between competing interests, and "everybody equally unhappy is good enough," since aiming for perfect agreement is simply not realistic.
"""
SOPTS=["A. Humanoid robots pose unique physical risks.","B. Without clear dialogues, accidents will happen.","C. Interactions between humanoid robots can prevent accidents.","D. Many believe that physical features are essential for safety standards.","E. People may let their guard down, thinking the robots understand more than they do.","F. However, agreeing on global regulations is hard due to different concerns in the field.","G. Experts suggest dropping the term \"humanoid\" and focusing on a robot's abilities instead."]
def sq(no,ans,ana,tags):
    return Q(no,"阅读理解七选五",2.5,SEVEN+f"{no}. （选出能填入第{no}空的最佳选项）",SOPTS,ans,
      "原答案核对+独立作答一致："+ana,["阅读理解","七选五","语篇结构","逻辑衔接"]+tags,f"淄博一模七选五第{no}题")
PAPERS.append(dict(
file="2026-zibo-seven-continuation-english.json",pid="mock-2026-zibo-seven-continuation-english",
province="山东淄博（一模）",year=2026,grade="高三",duration=40,totalScore=37.5,
title="2026届淄博一模英语七选五5题+读后续写1题：人形机器人安全+警犬Hunter",
sourceName="四季读书网",url="https://sjds.net/586365.html",
note="山东省淄博市2026届高三一模七选五5空（人形机器人安全规则，每空2.5分）+读后续写1题（警犬Hunter搜救失踪男孩，25分，原文与段首句齐全）入库，满分37.5分时长40分钟为专项推定明示；同卷图表应用文与存量山东一模B淄博图表投稿同题查重剔除明示。逐题独立作答/情节复核与原答案一致。",
qs=[
sq(36,"A","空后讲动态稳定断电跌倒伤人，段首总述人形机器人有独特物理风险。",["说明文","段首句","人形机器人","安全规则"]),
sq(37,"G","空前问如何分类是否需腿臂头，空后This approach指放弃humanoid一词聚焦能力。",["说明文","指代衔接","人形机器人","分类标准"]),
sq(38,"B","段讲机器人须明确示意意图，转弯示向免惊吓人，无清晰交流会出事故收束本段。",["说明文","段尾句","人机沟通","安全规则"]),
sq(39,"E","人对类人机器人期望更高，会放松警惕以为其懂得更多，引出情感安全评估。",["说明文","逻辑衔接","心理因素","人形机器人"]),
sq(40,"F","空前讲标准助建信任利监管，空后讲平衡各方利益，However转折引出全球规则难达成共识。",["说明文","转折衔接","全球规则","安全标准"]),
Q(41,"写作·读后续写",25,
"阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。\nIn January 2023, the East Bridgewater Police Department reached a significant milestone by welcoming Hunter, the first police dog in the department's history. Hunter, a two-year-old Belgian Malinois, stood out among candidates due to his sharp intelligence, natural courage, and strong drive to work. He was paired with Officer Michael Connor, a highly respected retired soldier with twelve years on the force and a genuine love for working with dogs.\nTo prepare for the demands of police work, Hunter and Officer Connor underwent months of intensive training together at the Massachusetts State Police K-9 Academy. Their training covered a wide range of critical skills, including tracking missing persons, searching buildings and safely arresting suspects. Through countless exercises and real-world simulations, the pair developed deep trust and effective teamwork. Upon successfully completing their certification, they became an official dual-purpose K-9 team, capable of handling both patrol (巡逻) duties and specialized tasks.\nThe creation of the K-9 program would not have been possible without the generous support of local businesses and community members, who stepped forward with donations to help bring Hunter to the department. Chief Timothy Fernandes praised the initiative as a historic step forward for public safety. He emphasized that Hunter would serve not only as a powerful tool in fighting crime but also as a bridge between the police and the community, especially during visits to schools and local events.\nWhen not on duty, Hunter lives comfortably with Officer Connor and his family, enjoying a warm and caring home environment. He rides in a specially equipped police car and patrols the streets of East Bridgewater every day. Officer Connor often shares that Hunter is much more than a working partner — he is a true member of the family.\nOne afternoon, the team received an urgent call about a child reported missing near a wooded area. Without hesitation, they rushed to the scene. Hunter immediately began sniffing (闻) the ground carefully, quickly picking up a faint scent and leading Officer Connor deeper into the trees.\n注意：1.续写词数应为150左右；2.请按如下格式在答题卡的相应位置作答。\nWithout hesitation, Officer Connor followed Hunter into the woods.\nThe pair led the boy safely out of the woods and sent him home.",
[],
"Without hesitation, Officer Connor followed Hunter into the woods. The path got steeper and darker as they went deeper, but Hunter kept moving forward steadily with his keen nose. Minutes later, Hunter stopped sharply and barked at a bush-covered ditch. Connor rushed over and found the missing boy, who had hurt his ankle and been trapped there, trembling with fear and cold. Connor quickly comforted the boy, while Hunter gently nuzzled the boy's hand to calm him down. Connor then called the rescue team waiting at the edge of the woods.\nThe pair led the boy safely out of the woods and sent him home. The boy's grateful parents hugged Hunter tightly and expressed heartfelt thanks to the pair. This rescue story quickly spread across East Bridgewater, and Hunter became a town celebrity overnight. Just as Chief Fernandes expected, Hunter not only proved his value in rescuing people but also drew the whole community closer to the police. More locals now actively support the K-9 program, and Connor always says Hunter is the most pride-worthy member of both his work team and his family.",
"参考续写核对+独立情节复核一致：第一段深入林地Hunter在沟边吠叫找到扭伤被困男孩、安抚并呼叫救援；第二段送男孩回家父母致谢、Hunter成镇上明星拉近警民关系，段首句衔接与警犬架桥主题一致；含who非限制性定语从句与while时间状语从句。",
C+["警犬搜救","人犬搭档","社区信任","失踪儿童","情节衔接","主题升华"],"读后续写：警犬Hunter搜救（2026淄博一模）"),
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
    keys=["video account to introduce places of interest","table tennis team is recruiting",
      "Online Digital Exhibition highlighting the Dragon Boat Festival","My Favorite Teacher, has been warmly welcomed",
      "Smile for life, and every day will be sunshine","A Call for Proper Use of Table Tennis Courts",
      "Small acts of kindness are like tiny seeds","Ritchie Valens is one of the most famous",
      "TCM Olfaction Diagnosis Meets Modern Sensing","humanoid robots begin to enter warehouses",
      "East Bridgewater Police Department reached a significant milestone","sense our must to spend the night"]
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
        idx['batch']=("v9.76 Lane A（2026-12-12，分支v976-mock-eng，基线e05bd79）英语扩库新增7套/59题："
          "黑吉辽蒙二模应用文16（看法建议/邀请/推荐2/建议3/分享3/感谢/演讲2/介绍/倡议投稿/通知）"
          "+重庆名校联盟听力20（带录音稿无音频）+写作2（中国品牌分享信/读后续写洪水之夜）"
          "+淄博一模阅读15（中医闻诊/独木舟慢行/城市记忆/时间起源）+七选五5（人形机器人安全）+读后续写1（警犬Hunter）；"
          "完形语法超配额、淄博听力无录音稿与图表应用文同题、重庆阅读七选五源误、预览未展示跳过明示，"
          "双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.76 Lane A英语：应用文+17（回复1/邀请1/推荐2/建议3/分享4/感谢1/演讲2/介绍1/倡议投稿1/通知1）、读后续写+2、听力+20（带录音稿无音频）、阅读+15、七选五+5；跳过明示：两整卷完形语法超配额不收、淄博听力正文未展示录音稿不收、淄博图表应用文与存量同题查重剔除、重庆阅读15（藏经洞年份源作1990应为1900等源误）与七选五（G选项疑漏not）本批未收、91432141预览未展示15页不入、广州名校联盟存量已收不重复。")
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
