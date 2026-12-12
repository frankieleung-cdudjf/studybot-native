#!/usr/bin/env python3
"""StudyBot v9.70 Lane A 英语扩库。基线 origin/main=b87901c。
优先最缺子类：报告3/影评2/海报4/通知5/日记5/启事6/演讲12（存量标签计数）。
新收6套公开免费来源共82题：
1 夜雨聆风专题09启事讲义教师版公开预览前10页8题（寻物2+招领1+招募1+请假3+留言1；
  招募邮箱缺@、请假lesion拼写、Dear Black称谓更正明示；预览后12页未展示不入）。
2 通知报道演讲9题：夜雨聆风专题08学生版讲座通知+读书分享报道2范文，
  摄影展/毕业典礼通知+短视频报道3题原页无范文自制参考范文注明，
  发言稿3题（手工/篮球/科学家，夜雨聆风应用文页无范文自制注明）+
  新东方毕业典礼演讲范文1题；同页调查报告3题图表数据未展示图依赖无图跳过，
  真题溯源题（2018全国II/2024新课标/2023甲乙/2024甲/2022乙）不入模拟库明示。
3 七选五10题：夜雨聆风专题12解析版公开预览友谊5空+认知卸载5空两篇完整篇章；
  澳洲饮食篇原文截断（......）跳过，其余节选篇（每篇仅2-3空）未收明示。
4 读后续写3题：夜雨聆风专题08解析版公开预览小鸟/约塞米蒂露营/麦当劳式哭闹；
  原文keep then/eachnight/could have tear等拼写语法更正明示。
5 海南全真模拟听力20题带完整录音稿（高考直通车公开页；无音频注明，录音稿入题干；
  同卷其余部分未收，续写原文多处截断跳过明示）。
6 形容词副词综合小测32题：夜雨聆风专题06教师版公开预览单选13+语法填空14+改错5；
  跳过明示：单选原4题（more/better两解）、原8题（old enough/too old两解）、
  语法填空原11空（an important两词违一词要求）；基础/高阶/完形节选未收。
双验：逐题独立作答/要点复核与原答案对照一致才入；自制范文逐要点复核注明。
图依赖：本批无图依赖入库存（调查报告图表题已跳过）。tags多标签，checkpointTags空。
用法: python3 scripts/intake_english_v970.py
"""
import json, os, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
PAPERS=[]
def Q(no,typ,score,stem,options,answer,analysis,tags,source):
    return dict(no=no,type=typ,score=score,stem=stem,options=options,answer=answer,
                analysis=analysis,tags=tags,source=source)
W=["应用文写作","书面表达","应用文"]
# ---- 1 启事请假留言8 ----
PAPERS.append(dict(
file="2026-writing-notices-notes-english.json",pid="mock-2026-writing-notices-notes-english",
province="全国（写作专项）",year=2026,grade="高三",duration=120,totalScore=120,
title="启事+请假条+留言条写作8题（夜雨聆风专题09公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91598769.html",
note="夜雨聆风专题09教师版公开预览（共22页，公开展示前10页）入库8题补启事最缺子类：寻物2+招领1+招募1+请假3+留言1；招募邮箱原文缺@更正为TraditionalChinesePainting@163.com、请假条lesion更正为lesson、Dear Black更正为Dear Mr. Black、范文内中文标注删除，均明示；预览后12页未展示不入。范文逐题独立要点复核一致。每题15分、满分120分、时长120分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"假定你是李华，高二学生。你于本周三下午在学校操场不慎遗失一个黑色双肩书包，书包内有课本、笔记本、学生证及少量现金。书包对你十分重要，请你写一则寻物启事，说明遗失情况、物品特征，恳请捡到者归还并留下联系方式。注意：词数80左右。",
[],
"Lost\nI am Li Hua, a student from Senior Two. I accidentally lost my black schoolbag on the school playground on Wednesday afternoon.\nThe bag is a common black backpack with a blue cartoon logo on the front. Inside are my textbooks, study notebooks, student ID card and some pocket money. These study materials and personal documents are of great importance to my daily study and school life.\nI would be grateful if anyone who has found it could contact me. Please call me at 136XXXX8976. I will offer a small reward for your kindness.\nThank you for your help.\nLi Hua",
"参考范文核对+独立要点复核一致：周三下午操场遗失/蓝色卡通标志及包内课本笔记本学生证现金/联系电话+酬谢三要点全覆盖；含倒装Inside are与be of great importance。",
W+["启事","寻物启事","书包遗失","物品特征","联系方式","标题落款","倒装句"],
"寻物启事：黑色双肩书包（夜雨聆风专题09公开预览）"),
Q(2,"写作·应用文",15,
"假定你是李华。你在学校图书馆自习时，不慎丢失一本崭新的英汉词典，词典封面有你的姓名贴纸，是你备考专用工具书，对你意义重大。请写一则寻物启事，详细介绍物品信息、遗失地点，恳请师生帮忙寻找。注意：词数80左右。",
[],
"Lost\nI'm Li Hua. I carelessly lost my new English-Chinese dictionary when I studied in the school library last Friday evening.\nIt is a newly-bought dictionary with a white cover and a name sticker on the corner. As an essential tool for my English study and college entrance examination preparation, this dictionary is extremely precious to me.\nI sincerely hope that kind teachers and classmates can help me look for it. If you find the dictionary, please send it to Class 3, Senior Two or contact me via my phone 138XXXX5678.\nYour generous help will be highly appreciated.\nLi Hua\nJuly 17, 2026",
"参考范文核对+独立要点复核一致：上周五晚图书馆遗失/白色封面姓名贴纸备考专用/送高二3班或电话联系三要点全覆盖。",
W+["启事","寻物启事","词典遗失","图书馆","物品特征","联系方式","标题落款"],
"寻物启事：英汉词典（夜雨聆风专题09公开预览）"),
Q(3,"写作·应用文",15,
"假定你是李华，正在新西兰读书。昨天下午你在学校篮球场捡到了一个背包，请你写一份失物招领，张贴在学校宣传栏里，内容包括：1. 背包的主要特征；2. 认领地点及联系方式。注意：词数100左右；可以适当增加细节，以使行文连贯；题目已给出，不计入总词数。\nLost and Found",
[],
"Found\nI am Li Hua, a Chinese student studying in New Zealand. I picked up a backpack on the school basketball court yesterday afternoon.\nThe backpack is blue and medium-sized, with a simple sports pattern on it. Inside the bag, there are some daily necessities, a few textbooks and a water bottle. No other valuable items have been found.\nThe owner of the backpack is welcome to claim it. Please come to the Students' Union office during working hours to identify your belongings. You can also contact me at 12345678 for further information.\nLi Hua\nJuly 17, 2026",
"参考范文核对+独立要点复核一致：昨天下午篮球场拾得/蓝色中号运动图案及包内物品/学生会办公室认领+电话三要点全覆盖。",
W+["启事","招领启事","失物招领","背包","认领信息","宣传栏","标题落款"],
"招领启事：篮球场背包（夜雨聆风专题09公开预览）"),
Q(4,"写作·应用文",15,
"（2022年广西师范大学附属中学高三英语试题）你校传统中国画社团打算在外籍留学生中招募新成员，请你以社团的名义写一则招聘启事，内容如下：1. 加入社团的好处；2. 如何加入；3. 表示期待。注意：词数100词左右；题目和落款已经为你写好。\nNew Members Wanted\nThe Traditional Chinese Painting Club",
[],
"New Members Wanted\nThe traditional Chinese painting club is looking for new members.\nBy participating in our activities, you will benefit a lot. Not only can you cultivate your patience and imagination, but you can also reach a higher level of artistic thinking. Moreover, learning traditional Chinese paintings makes it possible for you to get easier access to our history and culture. Foreign students of all grades are welcome. If you are interested, please fill in the application form and send it to the email address TraditionalChinesePainting@163.com before June 7th.\nDon't hesitate to join us! We're looking forward to your coming.\nThe Traditional Chinese Painting Club",
"参考范文核对+独立要点复核一致：培养耐心想象力与艺术思维、亲近中国历史文化/填表6月7日前发邮箱/表示期待三要点全覆盖；含Not only倒装；邮箱缺@已更正明示。",
W+["启事","招募启事","社团招新","中国画","外籍留学生","报名方式","倒装句"],
"招募启事：中国画社团招新（夜雨聆风专题09公开预览）"),
Q(5,"写作·应用文",15,
"假定你是李华，你因为经常感到头痛，预约了3月1日去医院进行检查，因此你给班主任Mrs. Smith写了一封信，要求请一天病假。内容包括以下要点：1. 请假的原因和时间；2. 你会如何处理落下的课程。注意：可适当增加细节，以使行文连贯；词数80左右。",
[],
"Dear Mrs. Smith,\nI would like to know if I could ask for one day sick leave on Mar. 1st, this Friday.\nThese days, I have been suffering from a serious headache. Knowing this, my mother urged me to have an examination in the hospital, and she made an appointment with a doctor this Friday. As regards the lesson to be missed during my absence, I will try my best to make up for them, like asking classmates for notes and handing in my homework on schedule.\nI should be very obliged if you will grant me my application.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：3月1日请一天病假/头痛预约医院检查/借笔记按时交作业补课三要点全覆盖。",
W+["请假条","病假","头痛就医","补课承诺","礼貌请求","班主任"],
"请假条：头痛就医（夜雨聆风专题09公开预览）"),
Q(6,"写作·应用文",15,
"假定你是中学生李华，你校外教Lucy要求你周二下午参加一项有关英国文化的知识竞赛，但你因故无法参加。请你写一张请假条，并推荐你的好友李雷参加。要点如下：1. 表示歉意；2. 说明理由；3. 推荐李雷。注意：词数80左右；可以适当增加细节，以使行文连贯。",
[],
"Dear Lucy,\nI'd like to know if I could ask for a casual leave of absence from the competition about the British culture on Tuesday afternoon.\nMy family will go to the countryside to visit my grandmother this Tuesday, because it will be her 85th birthday that day. A dinner party will be arranged, which is a big event that I don't want to miss. Would it be possible for me to recommend Li Lei to be there instead of me? He's best qualified to enter the competition. I do hope to have your permission.\nI am sorry, but your kind permission will be highly appreciated.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：周二下午英国文化竞赛请假/祖母85岁生日家庭聚会/推荐李雷替代并致歉三要点全覆盖；范文中文标注已删除明示。",
W+["请假条","事假","知识竞赛","推荐替代","表示歉意","外教"],
"请假条：竞赛缺席推荐李雷（夜雨聆风专题09公开预览）"),
Q(7,"写作·应用文",15,
"假如你是李华，因为比赛你要缺席下周三下午英语口语课。请你给外教Mr. Black写一张请假条，内容如下：1. 请假时间；2. 请假事由；3. 表示歉意。注意：写作词数应为80左右。",
[],
"Dear Mr. Black,\nI'd like to know if I could ask for a casual leave of absence from your oral English class next Wednesday afternoon.\nAs a member of our school basketball team, I will be competing in the Middle School Basketball Game of the city next week. On account of it, I will be absent from school for a whole week.\nI am sorry, but your kind permission will be highly appreciated and I will try to make up for the missing lesson as soon as I get back.\nYours sincerely,\nLi Hua",
"参考范文核对+独立要点复核一致：下周三下午口语课请假/市中学生篮球赛缺席一周/致歉补课三要点全覆盖；lesion更正lesson、称谓补Mr.明示。",
W+["请假条","事假","篮球比赛","口语课","表示歉意","补课承诺"],
"请假条：篮球赛缺席口语课（夜雨聆风专题09公开预览）"),
Q(8,"写作·应用文",15,
"假定你是李华，本周你去拜访了你校的交换生Mike两次，可是他都不在家。请根据以下要点提示给他写一个留言条：1. 因家庭聚会，周日不能参加郊游；2. 邀请他两周后参加自己的生日聚会。注意：词数100左右；可以适当增加细节，以使行文连贯；开头和结尾已为你写好，不计入总词数。\nDear Mike,\nI called on you twice this week, but you were out.\nYours,\nLi Hua",
[],
"Dear Mike,\nI called on you twice this week, but you were out. So I leave this note to tell you something important.\nFirst, I'm terribly sorry that I can't go on the outing with you this Sunday. My family will hold a big family gathering to visit my grandparents, and I have to attend it. I feel really regretful to miss this fun trip.\nBesides, I'd like to invite you to my birthday party, which will be held in two weeks. There will be delicious food, interesting games and lovely gifts. I sincerely hope you can come and celebrate my birthday with me. I'm looking forward to your arrival.\nYours,\nLi Hua",
"参考范文核对+独立要点复核一致：两次拜访未遇留言/周日家庭聚会无法郊游/邀约两周后生日聚会三要点全覆盖；含非限制性定语从句。",
W+["留言条","便条","留言","郊游取消","生日邀请","交换生","定语从句"],
"留言条：致交换生Mike（夜雨聆风专题09公开预览）"),
]))
# ---- 2 通知报道演讲9 ----
PAPERS.append(dict(
file="2026-writing-notice-report-speech-english.json",pid="mock-2026-writing-notice-report-speech-english",
province="全国（写作专项）",year=2026,grade="高三",duration=135,totalScore=135,
title="通知+活动报道+发言演讲写作9题（公开页，含自制参考范文）",
sourceName="夜雨聆风学习网/新东方在线",url="https://www.yeyulingfeng.com/wendang/91614926.html",
note="入库9题补通知/报告/演讲子类：讲座通知+读书分享报道（夜雨聆风专题08学生版公开预览范文）+摄影展通知/毕业典礼通知/短视频报道（同页题干无范文，自制参考范文注明）+手工发言/篮球发言/科学家演讲（夜雨聆风应用文页https://www.yeyulingfeng.com/a/1194390.html题干无范文，自制参考范文注明）+毕业典礼演讲（新东方在线https://m.koolearn.com/gaokao/20190510/1224383.html范文）；同页调查报告3题图表数据未展示、图依赖无图跳过，真题溯源题不入模拟库明示。每题15分、满分135分、时长135分钟为专项推定明示，年份为入库年份推定。",
qs=[
Q(1,"写作·应用文",15,
"请以学生会名义写一则书面通知，告知全校学生将于6月20日下午3点在学校报告厅举办英语名师讲座，讲座主题为高考写作技巧，欢迎全体高三学生参加，参会需携带笔记本。注意：词数80左右。",
[],
"NOTICE\nTo help senior three students improve their English writing skills, our school will hold a famous teacher lecture on college entrance examination English writing.\nThe lecture is scheduled to start at 3 p.m. on June 20th in the school lecture hall. It will focus on practical writing skills and common mistakes in exam. All senior three students are welcome to attend it. Please remember to bring your notebooks to take notes.\nWe hope you can come on time and benefit a lot from the lecture.\nStudent Union\nJune 15th, 2026",
"参考范文核对+独立要点复核一致：6月20日下午3点报告厅名师讲座/主题高考写作技巧/高三学生带笔记本准时参加三要点全覆盖；书面通知标题落款日期齐全。",
W+["通知","书面通知","英语讲座","学生会","活动安排","落款日期","be scheduled to"],
"通知：英语名师讲座（夜雨聆风专题08公开预览）"),
Q(2,"写作·应用文",15,
"你校正在开展阳光体育活动，学生会拟以“体育精神”为主题举办摄影展。请你代表学生会在英文报上发布一则通知，征集摄影作品，内容包括：1. 活动目的；2. 作品内容和要求；3. 投稿方式和截稿日期。注意：词数80左右。\nNotice\nStudents' Union",
[],
"Notice\nTo promote the Sunshine Sports activities and display the spirit of sports, the Students' Union will hold a photography exhibition themed \"Sports Spirit\". All students are welcome to submit their works.\nYour photos should record wonderful moments of sports activities on campus, such as competitions, training and teamwork. Each participant may hand in at most three photos, with a brief introduction to each work. Please send your photos to the Students' Union office or email them to studentsunion@school.edu.cn before June 30th.\nWe are looking forward to your active participation.\nStudents' Union",
"自制参考范文+逐要点复核（原页无范文注明）：阳光体育弘扬体育精神目的/校园运动瞬间内容与每人至多3幅要求/办公室或邮箱投稿6月30日截稿三要点全覆盖。",
W+["通知","书面通知","摄影展","征集作品","体育精神","投稿方式","截稿日期"],
"通知：体育精神摄影展征稿（夜雨聆风专题08题干，自制参考范文）"),
Q(3,"写作·应用文",15,
"假定你是红星中学的学生会主席李华，高考临近，你校决定举办高三毕业典礼（the Graduation Ceremony），请你代表学生会向全体高三学生发一则通知，内容包括：1. 毕业典礼时间（7月4日）及地点（报告厅lecture hall）；2. 参加者；3. 活动；4. 注意事项。注意：词数100左右；可以适当增加细节，以使行文连贯。\nNotice\nThe Student Union",
[],
"Notice\nThe Graduation Ceremony for Senior Three students will be held in the lecture hall on July 4th. All Senior Three students and their teachers are invited to attend it.\nDuring the ceremony, the headmaster will give a speech and present graduation certificates to representatives. Students will also share their memories of school life and perform songs and dances to express their gratitude to teachers and parents.\nPlease arrive at the lecture hall by 8:30 a.m. and wear your school uniforms. Mobile phones should be turned off during the ceremony.\nThe Student Union",
"自制参考范文+逐要点复核（原页无范文注明）：7月4日报告厅/高三学生与教师参加/校长致辞颁证分享表演/8:30到场穿校服关手机四要点全覆盖。",
W+["通知","书面通知","毕业典礼","学生会","活动安排","注意事项","落款"],
"通知：高三毕业典礼（夜雨聆风专题08题干，自制参考范文）"),
Q(4,"写作·应用文",15,
"假定你是校英文报记者，上周你校举办了校园读书分享活动，请写一篇新闻报道，介绍活动时间、过程、学生参与情况及活动意义。注意：词数80左右。",
[],
"A Wonderful Reading Sharing Activity\nTo encourage students to develop a good reading habit, our school held a campus reading sharing activity in the school hall last week.\nThe activity attracted lots of students to take part in. During the activity, many students shared their favorite books and exchanged their reading feelings sincerely. The whole scene was warm and meaningful.\nThis activity turned out to be very successful. It helped students gain more knowledge and created a strong reading atmosphere in our school.",
"参考范文核对+独立要点复核一致：上周学校礼堂读书分享/学生分享好书交流感受/增长知识营造书香氛围三要点全覆盖；报道标题齐全、过去时为主。",
W+["报告","活动报道","新闻报道","读书分享","校园活动","活动意义","标题"],
"报道：校园读书分享活动（夜雨聆风专题08公开预览）"),
Q(5,"写作·应用文",15,
"（2024·宁夏银川·模拟预测）假定你是李华，最近参加了学校举办的“新时代好少年”（\"Model Students in New Era\"）主题网络短视频制作大赛活动，请你给学校英文报写一篇短文介绍该活动，内容包括：1. 活动设置目的；2. 你的参与情况和感受。注意：词数100词左右；可以适当增加细节，以使行文连贯。参考词汇：新时代好少年 Model Students in New Era\nAn Unforgettable Video-clip Story",
[],
"An Unforgettable Video-clip Story\nRecently, our school held a short video competition themed \"Model Students in New Era\", aiming to encourage students to learn from good examples and show the positive spirit of teenagers.\nI took part in it with two classmates. We filmed a short video about a student who helps others and studies hard. During the process, we wrote the script, shot scenes on campus and edited the video carefully. Though it took us a whole week, we learned teamwork and improved our practical skills.\nThe activity not only enriched our school life but also inspired me to become a better person.",
"自制参考范文+逐要点复核（原页无范文注明）：学习榜样展现少年风貌目的/与同学写脚本拍摄剪辑参与过程/团队合作与自我激励感受三要点全覆盖。",
W+["报告","活动报道","新闻报道","短视频大赛","校园活动","参与感受","标题"],
"报道：新时代好少年短视频大赛（夜雨聆风专题08题干，自制参考范文）"),
Q(6,"写作·应用文",15,
"（25-26高三上·广东深圳·阶段练习）你班英语课开展“手工制作丰富生活（Handicrafting Enriches Life）”为主题的项目学习活动。请你写一篇发言稿，代表小组介绍你们的作品，内容包括：1. 作品描述；2. 创作缘由。注意：写作词数应为80个左右。\nHello, everyone!",
[],
"Hello, everyone!\nOn behalf of my group, I'd like to introduce our handicraft, a small bookshelf made of used cardboard boxes. It has three layers, and we decorated it with colorful paper and drawings of flowers. It can hold books and stationery, making our classroom tidier.\nWe made it because many cardboard boxes are thrown away after online shopping. By reusing them, we hope to reduce waste and protect the environment. The process also taught us patience and teamwork.\nHandicrafting truly enriches our life. Thank you!",
"自制参考范文+逐要点复核（原页无范文注明）：废纸箱三层小书架作品描述/回收利用环保与耐心团队创作缘由两要点全覆盖；发言开场致谢齐全。",
W+["演讲","演讲稿","发言稿","手工制作","作品介绍","环保","项目学习"],
"发言稿：手工制作丰富生活（夜雨聆风应用文页题干，自制参考范文）"),
Q(7,"写作·应用文",15,
"（25-26高二上·云南昆明·阶段练习）假定你观看了今天在学校举办的篮球比赛，请你写一则发言稿，在英语课上分享比赛中令人难忘的时刻，内容包括：1. 描述这一时刻；2. 你的感受。注意：写作词数应为80个左右。",
[],
"Hello, everyone!\nToday I watched the basketball match held in our school, and one moment impressed me most. In the last ten seconds, our class was two points behind. Just then, our captain got the ball, jumped high and scored a three-pointer. The whole playground burst into cheers.\nI felt excited and proud at that moment. More importantly, I learned that we should never give up until the very end. Teamwork and courage can create miracles.\nThat's all. Thank you for listening!",
"自制参考范文+逐要点复核（原页无范文注明）：最后十秒队长三分逆转难忘时刻/激动自豪与永不放弃团队勇气感受两要点全覆盖。",
W+["演讲","演讲稿","发言稿","篮球比赛","难忘时刻","感受抒发","团队精神"],
"发言稿：篮球比赛难忘时刻（夜雨聆风应用文页题干，自制参考范文）"),
Q(8,"写作·应用文",15,
"（25-26高二上·云南文山·阶段练习）假如你是李华，学校将开展“弘扬科学家精神”的演讲比赛。请你用英文介绍一位你最尊敬和爱戴的科学家。内容包括：1. 对该人物的简单介绍；2. 尊敬和爱戴的原因；3. 从其身上得到的启示。注意：写作词数应为80左右。\nLadies and gentlemen,",
[],
"Ladies and gentlemen,\nThe scientist I respect most is Tu Youyou, a Chinese medical scientist who won the Nobel Prize for discovering artemisinin, a drug that has saved millions of lives from malaria.\nI admire her because she devoted decades to research under difficult conditions and never gave up, even after hundreds of failures. Her persistence and love for her country deeply move me.\nFrom her, I learn that success comes from hard work and a strong sense of responsibility. As students, we should study hard and serve our country in the future.\nThank you!",
"自制参考范文+逐要点复核（原页无范文注明）：屠呦呦发现青蒿素获诺贝尔奖人物介绍/数十年坚持爱国敬重原因/努力与责任启示三要点全覆盖。",
W+["演讲","演讲稿","发言稿","科学家精神","人物介绍","屠呦呦","启示"],
"演讲稿：弘扬科学家精神（夜雨聆风应用文页题干，自制参考范文）"),
Q(9,"写作·应用文",15,
"假如你是高三学生李华，请写一篇演讲稿，准备代表全体同学在毕业典礼上发言，内容要点如下：1. 毕业的心情；2. 高中三年的收获；3. 感谢和决心。注意：词数100左右；可以适当增加细节，以使行文连贯；开头语和结束语已为你写好。\nGood morning, everyone!\nI'm Li Hua. It's my great honor to stand here to deliver my speech. It has been three years since I started my high school.\nThank you for your listening.",
[],
"Good morning, everyone!\nI'm Li Hua. It's my great honor to stand here to deliver my speech. It has been three years since I started my high school. At this moment, I cannot bear to part but I am also eager for my new life in university. During the three years, not only have I made some true friends who shared sorrows and joys with me, but also I have gained various knowledge.\nBefore leaving, I'd like to express my sincere gratitude to my teachers. It was they who patiently answered our endless questions. Besides, I owe many thanks to my dear classmates. Without their help and encouragement, I couldn't have overcome so many difficulties. Now I've been determined to lead a more meaningful life in university and I will live up to the expectations of my teachers and my parents.\nThank you for your listening.",
"参考范文核对+独立要点复核一致：不舍又向往大学毕业心情/真朋友与知识收获/感谢师长同学与决心三要点全覆盖；含Not only倒装与强调句。",
W+["演讲","演讲稿","发言稿","毕业典礼","感恩","决心","倒装句","强调句"],
"演讲稿：毕业典礼发言（新东方在线公开页）"),
]))
# ---- 3 七选五10 ----
FRIEND=("阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\n"
"When we walk the \"path of life\", social life is very important. More often than not, close friendships can help us smooth out the sometimes rocky road that we are meant to travel. ____11____: they may comfort the heart, advise the head and help us achieve the goals we set for ourselves. Through friendship, we can become happier, wiser and more satisfied humans.\n"
"The first fruit is that they can comfort the heart, because the peace comes from having someone with whom we share our joy, sadness, success and failure. Here, friendship has a double advantage—happiness takes on a greater meaning and a trouble shared becomes a trouble halved! Naturally, this kind of openness results from a close friendship. With true friends, we feel free to share our joy and sadness in full measure. We know that our friends will both respect our feelings and treasure these moments of closeness. ____12____\n"
"The second one is ____13____ We often find it easier to recognize other people's weaknesses than our own. As a result, if we are guided only by our own feelings, our judgements might be one-sided. On the other hand, our friends are better able to offer advice on important decisions that we all have to make. Also, when we want to talk our problems over with a friend, we have to put our thoughts into words first. This alone helps make our thoughts clearer and brings us a more thorough understanding of our problems.\n"
"The third one is that they can help us achieve the goals we set for ourselves ____14____ Sometimes a friend is even known as our \"second self\". There are so many things in life that can only be achieved with the help of friends. Friends may have many different ideas and skills. They can help us achieve what we want during life and, perhaps, even after death.\n"
"Finally, it should be pointed out that enjoying the company of a crowd is not the same as being with friends. If we want to better walk the \"path of life\" with the comfort, advice and help from our trusted friends, ____15____")
FOPTS=["A. However, when we seek to be alone, we must be careful that we do not always escape into our own world.",
"B. because friends may offer help in many different ways.",
"C. In general, close friendships have three main \"fruits\".",
"D. we should choose friends and develop relationships carefully.",
"E. Indeed, the human heart depends on such opportunities for comfort and protection.",
"F. that they can advise the head because we may have better understanding and judgement that are achieved through conversations with well-meaning and wise friends.",
"G. quiet periods of reflection can lead to personal improvement."]
COG=("阅读下面短文，从短文后的选项中选出可以填入空白处的最佳选项。选项中有两项为多余选项。\n"
"Many of us set goals, but sometimes we fail to achieve them. There are many causes why we don't manage to realize our goals. ____1____ There is a way, though, to help address this problem: set reminders. People employ a psychological strategy called cognitive (认知的) offloading, where we use a physical action to reduce demands on our brain. Specifically, we may outsource our intentions from being stored in our brains to reminders outside our head. ____2____\n"
"Understanding the benefits of cognitive offloading can improve our ability to remember and follow through with our intentions. The biggest benefit is simply that it improves memory performance. It increases the probability that we will work towards the goals we need to reach. ____3____ \"The more we offload unimportant information, such as items on a shopping list, the more we can use our brain for those more significant cognitive tasks, such as creativity,\" said Sam Gilbert, professor at the University College London.\n"
"____4____ Still, there are potential negative parts for it. We are more likely to forget what we offloaded if we no longer access our storage, such as when our smartphone dies. We also tend to offload the important things we most want to remember. In a surprise test where their reminders were wiped clean, the participants were more likely to forget the important items and recall the unimportant ones, that is, the more important the intention we want to remember, the more likely we are to offload it—and to forget it.\n"
"We'd better tend to create reminders when we think we need them, but not necessarily when we do need them. ____5____ \"If our understanding of our memory ability is wrong, this suggests that we will either overuse or underuse reminders,\" Gilbert said. \"We can learn by noticing the times that we have forgotten to do something and could have used reminders to help.\"")
COPTS=["A. Cognitive offloading has noticeable benefits.",
"B. One common reason is that we simply forget them.",
"C. Besides, it can free up our limited cognitive resources.",
"D. A good example can be documents on our smartphone calendars.",
"E. The process of cognitive offloading helps us identify false information.",
"F. Our beliefs about how good our memory is directly influence whether we set them.",
"G. Other experts say it's too soon to understand how cognitive offloading affects our brains."]
PAPERS.append(dict(
file="2024-seven-choice2-english.json",pid="mock-2024-seven-choice2-english",
province="全国（七选五专项）",year=2024,grade="高三",duration=30,totalScore=25,
title="七选五2篇10题：友谊的果实+认知卸载（夜雨聆风专题12公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91439355.html",
note="夜雨聆风专题12解析版公开预览（共27页，公开展示前10页）入库两篇完整七选五共10题：友谊篇（2023上江苏南京秦淮中学校联考期中）5空+认知卸载篇（2023上北京朝阳高三统考期中）5空；澳洲饮食篇原文截断跳过，其余节选篇每篇仅2-3空未收明示。每空2.5分、满分25分、时长30分钟为专项推定明示。逐空独立作答与原答案对照一致。",
qs=[
Q(1,"七选五",2.5,FRIEND+"\n请选出第11空的最佳选项。",FOPTS,"C",
"原解析核对+独立作答一致：空后列comfort the heart/advise the head/achieve goals三项，C项three main fruits总领下文。",
["七选五","阅读理解","说明文","友谊","总分结构","线索词汇","段落衔接"],
"七选五友谊篇第11空（夜雨聆风专题12公开预览）"),
Q(2,"七选五",2.5,FRIEND+"\n请选出第12空的最佳选项。",FOPTS,"E",
"原解析核对+独立作答一致：本段讲友谊安慰心灵、分享喜忧，E项heart depends on comfort and protection承接段意。",
["七选五","阅读理解","说明文","友谊","段尾句","线索词汇","段落衔接"],
"七选五友谊篇第12空（夜雨聆风专题12公开预览）"),
Q(3,"七选五",2.5,FRIEND+"\n请选出第13空的最佳选项。",FOPTS,"F",
"原解析核对+独立作答一致：第二果实对应首段advise the head，F项that they can advise the head与The second one is句式衔接。",
["七选五","阅读理解","说明文","友谊","解释说明句","线索词汇","段落衔接"],
"七选五友谊篇第13空（夜雨聆风专题12公开预览）"),
Q(4,"七选五",2.5,FRIEND+"\n请选出第14空的最佳选项。",FOPTS,"B",
"原解析核对+独立作答一致：空前讲友谊助实现目标，B项because friends may offer help in many different ways构成因果解释。",
["七选五","阅读理解","说明文","友谊","因果关系","解释说明句","段落衔接"],
"七选五友谊篇第14空（夜雨聆风专题12公开预览）"),
Q(5,"七选五",2.5,FRIEND+"\n请选出第15空的最佳选项。",FOPTS,"D",
"原解析核对+独立作答一致：末段区分人群陪伴与真友谊，D项choose friends and develop relationships carefully收束全文。",
["七选五","阅读理解","说明文","友谊","段尾句","主旨升华","段落衔接"],
"七选五友谊篇第15空（夜雨聆风专题12公开预览）"),
Q(6,"七选五",2.5,COG+"\n请选出第1空的最佳选项。",COPTS,"B",
"原解析核对+独立作答一致：空前讲目标难实现有多种原因，B项simply forget them点明原因并引出下文set reminders。",
["七选五","阅读理解","说明文","认知卸载","因果关系","逻辑关系","段落衔接"],
"七选五认知卸载篇第1空（夜雨聆风专题12公开预览）"),
Q(7,"七选五",2.5,COG+"\n请选出第2空的最佳选项。",COPTS,"D",
"原解析核对+独立作答一致：空前解释把意图外包给外部提醒，D项smartphone calendars为例证说明。",
["七选五","阅读理解","说明文","认知卸载","举例说明","逻辑关系","段落衔接"],
"七选五认知卸载篇第2空（夜雨聆风专题12公开预览）"),
Q(8,"七选五",2.5,COG+"\n请选出第3空的最佳选项。",COPTS,"C",
"原解析核对+独立作答一致：空前讲提升记忆表现，C项free up cognitive resources递进并引出专家引言。",
["七选五","阅读理解","说明文","认知卸载","递进关系","逻辑关系","段落衔接"],
"七选五认知卸载篇第3空（夜雨聆风专题12公开预览）"),
Q(9,"七选五",2.5,COG+"\n请选出第4空的最佳选项。",COPTS,"A",
"原解析核对+独立作答一致：段首总述benefits与空后Still转折讲负面作用呼应，A项noticeable benefits作段首句。",
["七选五","阅读理解","说明文","认知卸载","段首句","转折关系","段落衔接"],
"七选五认知卸载篇第4空（夜雨聆风专题12公开预览）"),
Q(10,"七选五",2.5,COG+"\n请选出第5空的最佳选项。",COPTS,"F",
"原解析核对+独立作答一致：空前讲按需创建提醒，F项beliefs about memory influence whether we set them与下文引言呼应。",
["七选五","阅读理解","说明文","认知卸载","逻辑关系","线索词汇","段落衔接"],
"七选五认知卸载篇第5空（夜雨聆风专题12公开预览）"),
]))
# ---- 4 读后续写3 ----
CONT_HEAD="阅读下面材料，根据其内容和所给段落开头语续写两段，使之构成一篇完整的短文。注意：续写词数应为150左右。\n"
PAPERS.append(dict(
file="2024-continuation3-english.json",pid="mock-2024-continuation3-english",
province="全国（读后续写专项）",year=2024,grade="高三",duration=75,totalScore=75,
title="读后续写3题：珍稀小鸟+约塞米蒂露营+哭闹要玩具（夜雨聆风专题08公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91612686.html",
note="夜雨聆风专题08解析版公开预览（共26页，公开展示前10页）入库3题补读后续写：江西鹰潭贵溪实验中学小鸟篇+甘肃武威统考约塞米蒂露营篇+广西南宁三中哭闹要玩具篇；原文keep then更正them、Similarly后 stray引号删除、eachnight更正each night、could have tear更正could have torn、shake更正shaking，均明示；预览后16页未展示不入。范文逐题独立情节复核一致。每题25分、满分75分、时长75分钟为专项推定明示。",
qs=[
Q(1,"写作·读后续写",25,CONT_HEAD+
"Two little birds were happily sitting on the rock, just having finished their lunch. Their parents had allowed them, for the first time, to go and hunt for their lunch by themselves. And they had enjoyed every bit of the freedom.\nSuddenly, a net came and fell on both. They struggled to pass through it but in vain. Two boys jumped down from the branch above them. They quickly gathered the net. One of the boys, Eric, shouted to his little brother Max. \"We have finally succeeded after ten days of waiting.\"\n\"Yes, what luck! They look much more beautiful than ordinary birds. Let's go home and put them in our cage,\" Eric said joyfully. They ran home with the birds.\nThe two little birds were terribly frightened. They thought of their mother who must be anxiously waiting for them.\nWhen the two boys got to the house gate, the sweet smell came out of the kitchen. Their mother Amla was baking cakes, which were what the boys couldn't live without.\nHearing the boys' footsteps, Amla anxiously asked, \"Where have you been? I was getting worried. I'm cooking your favorite cakes.\"\n\"Look, Mom, we have caught two beautiful birds! We are going to cage them. They will play with us.\" Max proudly showed them to Amla.\nSeeing the young birds shivering (发抖) in the boys' hands, Amla said, \"They are indeed beautiful. But they are so young and look so scared! They need their mother. Set them free.\"\nThe boys said, \"We will look after them.\" Amla insisted that they shouldn't keep them. They turned to their father John for help. Similarly, John said, \"It is not good to cage these birds. We should not take away their freedom.\"\nThe boys were in tears and begged, \"We love them so much. Please let us keep them.\"\n\"Well, just put them in the cage for the time being. Let's enjoy your favorite cakes.\" The boys jumped with joy. In the evening, John said to Amla, \"The birds look very rare. We'd better do some research. Maybe we should call the police first.\"\nParagraph 1: The boys woke up only to find a note, \"Mom and Dad go to the police station.\"\nParagraph 2: Just then Dad and Mom returned. On seeing them, the boys asked, \"Why did you see the police?\"",
[],
"The boys woke up only to find a note, \"Mom and Dad go to the police station.\" The two boys grew anxious. Max started crying, \"Are Dad and Mom safe?\" Eric tried to comfort Max by asking his brother to play with the birds. They fed the birds, which refused to eat, looking unhappy. How they wished their parents were at home! It was lunch time. Max and Eric were very hungry, but their parents didn't show up. They missed their Mom and Mom's cakes so much that they realized they couldn't live without Mom.\nJust then Dad and Mom returned. On seeing them, the boys asked, \"Why did you see the police?\" John said, \"We told them about the birds. They got in touch with a bird expert, who said the birds you cage are of a rare species. The best place for them is the nature. Besides, the little ones need to be with their parents.\" Feeling ashamed, the boys said, \"We understand now. It is not right to cage the small birds and make them stay away from home. We'll set them free. But, Mom, will you bake us cakes first? We are so hungry!\" \"Sure!\" Mom hugged them lovingly.",
"参考范文核对+独立情节复核一致：留言焦虑喂鸟拒食想念母亲/父母解释珍稀物种男孩羞愧放生两段衔接完整，主题还鸟自由与亲情呼应原文蛋糕伏笔。",
["读后续写","书面表达","写作","记叙文","动物保护","亲情","情节衔接","心理描写","定语从句"],
"读后续写：珍稀小鸟（2024上江西鹰潭贵溪实验中学校考期末）"),
Q(2,"写作·读后续写",25,CONT_HEAD+
"I drove to Yosemite Valley, California, for the first time in years. This was the first time I'd traveled to the valley by myself. I connected with my friends and found out about Facelift, a project started by a rock climber, Ken Yager. The goal was to spend a week volunteering to clean up trash in Yosemite Valley.\nThankfully, Yosemite Valley only has one or two roads, so it was impossible for me to stay lost for long. I pulled into Yellow Pine, the campground set aside for volunteers at the event.\nI felt shy and insecure as a newcomer. When I found the Group camp area, I saw eight event coordinators (协调者) I'd been talking with recently but had never met. These were outdoor people. I found a campsite, parked, got out, and walked over and introduced myself. They were nice.\nThe week turned into a wonderful learning experience. Meeting new people was a bonus. A few became forever friends. But the nights were really hard! I was alone in my tent in the thick, black forest. There were absolutely no lights. I rarely slept. A ranger (护林员) warned us about recent bear activity in our campground. A mother bear and her cub had been spotted wandering around during the day. The ranger explained that bears with cubs are especially dangerous. Great information, I thought. What should I do with it? I knew, my fear doubled.\nEach night, I wrapped the band of my headlamp around my wrist so I could instantly turn on its bright light. I placed a couple of metal pots by my sleeping bag to make noise if I heard anything. I lay awake most of the night staring at the tent door to see if it moved.\nThe week flew by. I enjoyed every part of it, except for the sleepless nights. My daughter Leah joined me on the last day. We would drive together back home.\nParagraph 1: Leah asked how I did camping alone for the first time.\nParagraph 2: After I finished, Leah gave me a funny look.",
[],
"Leah asked how I did camping alone for the first time. I said I'd remembered much from my outdoorsy past, but the nights were hard, really hard. I told her about the terror each night would bring. How I rarely slept, watching the door of the tent to see if a bear would break in. All night, I would watch that door, listening to any slight sound or movement, dozing only briefly and then waking with a start at the slightest noise. I told her about the headlamp, and the pots and pans.\nAfter I finished, Leah gave me a funny look. Then, there was dead silence for a while. I could tell she was thinking. Finally, with hesitation, she said, \"Uh, you know, Mom, bears don't really know where the door in a tent is once it's closed and zipped up.\" I thought for a moment, putting everything she said in place, and then started laughing happily. The entire week, while I was watching the door, a bear could have torn the thin tent wall right behind my head or the wall right next to my sleeping bag. I felt like such a fool.",
"参考范文核对+独立情节复核一致：向女儿讲述夜守帐篷门防熊/女儿点破熊不识门作者自嘲大笑两段衔接完整，幽默收束呼应原文头灯锅具伏笔；eachnight/tear更正明示。",
["读后续写","书面表达","写作","记叙文","露营","志愿服务","情节衔接","心理描写","幽默结尾"],
"读后续写：约塞米蒂露营（2024上甘肃武威高三统考期末）"),
Q(3,"写作·读后续写",25,CONT_HEAD+
"My mother was a supporter of physical punishment, but for all her talking she has never spanked (打屁股) my siblings and me only once. Instead, she found ways of punishment that left a more lasting memory than giving us a spanking. One of the most memorable of these occasions occurred when I was four.\nIn the early 70's my mother attended college during the day and I was in daycare. One day at daycare I watched an extremely tired mother attempt to pick up her daughter. The little girl asked, \"Momma, are we going to McDonald's for dinner?\" The mother replied, \"Honey, not tonight. Momma has to run a few errands (差事) and then we have to go home and cook dinner for Daddy.\" \"But I wanna go.\" \"Susie, I said not tonight. Maybe, if you are a good girl, we can go tomorrow.\" Susie immediately dropped to the floor, kicking and screaming, \"I want to go to McDonald's.\"\nNo amount of pleading (恳求) or scolding her mother tried stopped Susie's tantrum (发脾气). Finally her mother gave in, \"Okay, Susie, let's go to McDonald's.\" Susie stopped yelling and smiling she grabbed her mother's hand and they left. To say I was amazed would be inaccurate; I was delighted that anything I wanted could be had by throwing a tantrum.\nThat day my mother picked me up early from daycare because we were going to a store to purchase some Christmas items. I was excited by the lights and decorations, and as we walked through the toy section on the way to the counter, I saw a toy I had to have. It was a white and red telephone whose bells rang as it was pulled along on a string. Looking lovingly up at my mother I asked, \"Mama, can I have that telephone?\"\nShe replied, \"Baby, not now, but if you are a good girl, maybe Santa will bring it to you.\" \"But Mama, I want that telephone right now.\" Her eyes narrowed and her hand tightened on mine. \"Becky, you can't have that telephone today, but if you misbehave, you can have a spanking.\"\nParagraph 1: By now we were standing in the long holiday line to pay the bill, and I figured it was a good chance.\nParagraph 2: \"Mama, stop. Mama, get up,\" I tearfully pleaded.",
[],
"Paragraph 1:\nBy now we were standing in the long holiday line to pay the bill, and I figured it was a good chance. I lay down on the ground and began screaming, \"I want that telephone,\" over and over again. Weary Christmas shoppers looked as my mother calmly said, \"Becky, you had better get up by the count of three or else... One... Two... Three.\" Nothing. I was still in full tantrum. So then she lay down beside me on the floor, and began kicking and screaming, \"I want a new car. I want a new house. I want some jewelry. I want...\" Shocked, I stood up.\nParagraph 2:\n\"Mama, stop. Mama, get up,\" I tearfully pleaded. She stood, and brushed herself off. At first stunned, the others waiting in line began to clap, and before I knew it they were cheering and laughing and patting my mother on her back. She blushed and took a little bow and the next thirty minutes in line was pure misery for me as various parents leaving the store, shaking their heads at me and say with a smile, \"Your momma got you good. I bet you'll never try that again.\" And I didn't, because it left a lasting mental picture more effective than any physical mark. Mom didn't give me any punishment but I did learn something.",
"参考范文核对+独立情节复核一致：排队哭闹母亲以其人之道躺地哭闹/众人鼓掌作者羞愧受教两段衔接完整，呼应首段不用体罚留深刻记忆主题。",
["读后续写","书面表达","写作","记叙文","家庭教育","童年回忆","情节衔接","动作描写","主题升华"],
"读后续写：哭闹要玩具电话（2023上广西南宁三中校考阶段练习）"),
]))
# ---- 5 海南听力20 ----
LISTEN=[
("Text 1\nW: Andy, you look really handsome in your new coat. Where did you buy it?\nM: You really have a good taste. My daughter bought it in America on her business trip.",
"What are the speakers talking about?",["A. A business trip.","B. A piece of clothing.","C. The man's daughter."],"B","录音稿核对+独立作答一致：女士夸男士新外套并问购买地，话题为衣物。",["听力","细节理解","日常对话","衣物购物","话题判断"]),
("Text 2\nM: The New Year is coming. Would you like to take part in the park activities with me at night?\nW: I'd like to. But after a second thought, I'd better stay at home with my dog.",
"What will the woman do at night?",["A. Stay at home.","B. Go to the park.","C. Walk her dog."],"A","录音稿核对+独立作答一致：女士婉拒公园活动，决定在家陪狗。",["听力","细节理解","日常对话","计划打算","新年活动"]),
("Text 3\nW: Girls who can play the guitar are so cool. I want to learn it.\nM: Listen to me, dear. I think you should think twice. You just began your violin class a week ago.",
"What does the man mean?",["A. The woman should learn the guitar.","B. The woman should change her mind.","C. The woman should give up the violin."],"B","录音稿核对+独立作答一致：男士劝三思，因一周前刚开始小提琴课，意为改变主意。",["听力","推理判断","日常对话","乐器学习","观点态度"]),
("Text 4\nM: What a beautiful poem! I like Mr. Chen's class very much.\nW: So do I. Listen carefully when Mr. Chen explains this poem in the next class.",
"What is the probable relationship between the speakers?",["A. Classmates.","B. Mother and son.","C. Teacher and student."],"A","录音稿核对+独立作答一致：双方都谈喜欢陈老师的课，下节课听讲，为同学关系。",["听力","推理判断","日常对话","校园学习","人物关系"]),
("Text 5\nW: Welcome to our program! Let's talk about German cars. They're popular in America. Why?\nM: Well, I think it has so many reasons. German cars are safe and, more importantly, they save gas.",
"What does the man think of German cars?",["A. Popular.","B. Energy-saving.","C. Expensive."],"B","录音稿核对+独立作答一致：男士强调德国车安全且更重要的是省油。",["听力","细节理解","节目访谈","汽车","观点态度"]),
("Text 6\nW: Hello, I need to cancel my plane tickets to Tokyo.\nM: Okay. Do you know the date and the booking number?\nW: I booked it yesterday. It is under Emma Brown, number Z21455.\nM: Alright, here's it. Would you like to cancel both of them?\nW: Yes.\nM: You will get back only 85% of the ticket.\nW: I understand.\nM: Alright. Would you like to schedule another plane ticket?\nW: No, not right now.",
"What is the woman calling to do?",["A. Buy tickets.","B. Change tickets.","C. Cancel tickets."],"C","录音稿核对+独立作答一致：女士来电取消去东京的机票。",["听力","细节理解","电话对话","旅行交通","退票"]),
("Text 6\nW: Hello, I need to cancel my plane tickets to Tokyo.\nM: Okay. Do you know the date and the booking number?\nW: I booked it yesterday. It is under Emma Brown, number Z21455.\nM: Alright, here's it. Would you like to cancel both of them?\nW: Yes.\nM: You will get back only 85% of the ticket.\nW: I understand.\nM: Alright. Would you like to schedule another plane ticket?\nW: No, not right now.",
"What will happen to the woman at last?",["A. She will miss her plane.","B. She will lose some money.","C. She can't buy another ticket."],"B","录音稿核对+独立作答一致：退票仅退85%，女士将损失部分钱款。",["听力","细节理解","电话对话","旅行交通","数字信息","退票"]),
("Text 7\nW: Would you like to see the movie Kingsman: The Golden Circle with me tonight after this long working day?\nM: I'd love to, but I need to finish going through my students' papers. Why not take our son to watch it?\nW: Well, I don't think a 5-year-old child could watch this movie. Some stories in the movie are not suitable for him, though it has really cool actions. I just let him watch Disney films for children.\nM: You are right. If you don't mind, tomorrow night would be OK for me.\nW: Wonderful. I have nothing to do then. It's good to relax at the cinema.",
"What does the woman invite the man to do?",["A. See a film.","B. Visit Disney World.","C. Look after their son."],"A","录音稿核对+独立作答一致：女士邀男士今晚看电影Kingsman。",["听力","细节理解","日常对话","休闲娱乐","邀请"]),
("Text 7\nW: Would you like to see the movie Kingsman: The Golden Circle with me tonight after this long working day?\nM: I'd love to, but I need to finish going through my students' papers. Why not take our son to watch it?\nW: Well, I don't think a 5-year-old child could watch this movie. Some stories in the movie are not suitable for him, though it has really cool actions. I just let him watch Disney films for children.\nM: You are right. If you don't mind, tomorrow night would be OK for me.\nW: Wonderful. I have nothing to do then. It's good to relax at the cinema.",
"What does the man do?",["A. He's an actor.","B. He's a writer.","C. He's a teacher."],"C","录音稿核对+独立作答一致：男士需批改学生的试卷，为教师。",["听力","推理判断","日常对话","职业判断","校园学习"]),
("Text 7\nW: Would you like to see the movie Kingsman: The Golden Circle with me tonight after this long working day?\nM: I'd love to, but I need to finish going through my students' papers. Why not take our son to watch it?\nW: Well, I don't think a 5-year-old child could watch this movie. Some stories in the movie are not suitable for him, though it has really cool actions. I just let him watch Disney films for children.\nM: You are right. If you don't mind, tomorrow night would be OK for me.\nW: Wonderful. I have nothing to do then. It's good to relax at the cinema.",
"Why does the man accept the invitation at last?",["A. The woman forces him to do so.","B. The woman agrees to change the time.","C. The cinema is very good."],"B","录音稿核对+独立作答一致：改到明晚后男士接受邀请，女士同意改时间。",["听力","推理判断","日常对话","休闲娱乐","计划打算"]),
("Text 8\nM: Hi. Welcome to Angie's. Can I help you find something or are you just looking?\nW: I'm not sure. Aren't you having a sale right now?\nM: Everything on these two shelves is on sale.\nW: Thanks. This sweater is nice. But it looks a little big. Do you have one in a smaller size?\nM: I think so. Let me look. Oh, here's one.\nW: Nice. I think I'll take it.\nM: Great. How would you like to pay?\nW: Well, I've used a lot of money on my credit card, so I think I'll pay with a check.\nM: Okay, it comes to $55. I can take five dollars off.\nW: Here you are.\nM: Thanks. Enjoy your sweater. And have a nice day.\nW: Thanks. You too.",
"What is the man doing?",["A. Serving others.","B. Doing some shopping.","C. Guarding the door."],"A","录音稿核对+独立作答一致：男士在店内接待顾客找尺码结账，为服务顾客。",["听力","推理判断","购物对话","衣物购物","职业判断"]),
("Text 8\nM: Hi. Welcome to Angie's. Can I help you find something or are you just looking?\nW: I'm not sure. Aren't you having a sale right now?\nM: Everything on these two shelves is on sale.\nW: Thanks. This sweater is nice. But it looks a little big. Do you have one in a smaller size?\nM: I think so. Let me look. Oh, here's one.\nW: Nice. I think I'll take it.\nM: Great. How would you like to pay?\nW: Well, I've used a lot of money on my credit card, so I think I'll pay with a check.\nM: Okay, it comes to $55. I can take five dollars off.\nW: Here you are.\nM: Thanks. Enjoy your sweater. And have a nice day.\nW: Thanks. You too.",
"How much does the woman pay?",["A. $5.","B. $50.","C. $55."],"B","录音稿核对+独立作答一致：毛衣55美元减5美元，实付50美元。",["听力","细节理解","购物对话","数字信息","计算"]),
("Text 8\nM: Hi. Welcome to Angie's. Can I help you find something or are you just looking?\nW: I'm not sure. Aren't you having a sale right now?\nM: Everything on these two shelves is on sale.\nW: Thanks. This sweater is nice. But it looks a little big. Do you have one in a smaller size?\nM: I think so. Let me look. Oh, here's one.\nW: Nice. I think I'll take it.\nM: Great. How would you like to pay?\nW: Well, I've used a lot of money on my credit card, so I think I'll pay with a check.\nM: Okay, it comes to $55. I can take five dollars off.\nW: Here you are.\nM: Thanks. Enjoy your sweater. And have a nice day.\nW: Thanks. You too.",
"Where does the conversation take place?",["A. In a restaurant.","B. At a library.","C. In a shop."],"C","录音稿核对+独立作答一致：促销货架买毛衣支票付款，地点为商店。",["听力","推理判断","购物对话","地点判断","衣物购物"]),
("Text 9\nW: Hi, I'm in Room 4. I'm Carolina.\nM: Hi, Carolina. I'm Charlie, from Japan. Nice to meet you. I'm in Room 3. We're neighbors.\nW: Oh, right. Nice to meet you.\nM: In Room 1 is a girl called Jenny, and in Room 2 is a boy called Hank.\nW: Do you all know each other?\nM: No, we just met this afternoon. Have you just arrived at school?\nW: Yes, I arrived about an hour ago. It took me 12 hours on air here.\nM: 12 hours? Where do you come from?\nW: I toured in China for one month. I just came back from there. But I was born and grew up here in New York.\nM: Oh. Do you want a cup of tea, Carolina?\nW: No, thanks. Do you know where I have to go to post something tomorrow?\nM: Yes, I do. I went there today. I can lead you there if you want tomorrow.\nW: Really? That would be great.",
"Who is a Japanese?",["A. Jenny.","B. Charlie.","C. Carolina."],"B","录音稿核对+独立作答一致：Charlie自称来自日本。",["听力","细节理解","日常对话","人物信息","校园生活"]),
("Text 9\nW: Hi, I'm in Room 4. I'm Carolina.\nM: Hi, Carolina. I'm Charlie, from Japan. Nice to meet you. I'm in Room 3. We're neighbors.\nW: Oh, right. Nice to meet you.\nM: In Room 1 is a girl called Jenny, and in Room 2 is a boy called Hank.\nW: Do you all know each other?\nM: No, we just met this afternoon. Have you just arrived at school?\nW: Yes, I arrived about an hour ago. It took me 12 hours on air here.\nM: 12 hours? Where do you come from?\nW: I toured in China for one month. I just came back from there. But I was born and grew up here in New York.\nM: Oh. Do you want a cup of tea, Carolina?\nW: No, thanks. Do you know where I have to go to post something tomorrow?\nM: Yes, I do. I went there today. I can lead you there if you want tomorrow.\nW: Really? That would be great.",
"Where does Hank live?",["A. In Room 2.","B. In Room 3.","C. In Room 4."],"A","录音稿核对+独立作答一致：Hank住2号房。",["听力","细节理解","日常对话","数字信息","校园生活"]),
("Text 9\nW: Hi, I'm in Room 4. I'm Carolina.\nM: Hi, Carolina. I'm Charlie, from Japan. Nice to meet you. I'm in Room 3. We're neighbors.\nW: Oh, right. Nice to meet you.\nM: In Room 1 is a girl called Jenny, and in Room 2 is a boy called Hank.\nW: Do you all know each other?\nM: No, we just met this afternoon. Have you just arrived at school?\nW: Yes, I arrived about an hour ago. It took me 12 hours on air here.\nM: 12 hours? Where do you come from?\nW: I toured in China for one month. I just came back from there. But I was born and grew up here in New York.\nM: Oh. Do you want a cup of tea, Carolina?\nW: No, thanks. Do you know where I have to go to post something tomorrow?\nM: Yes, I do. I went there today. I can lead you there if you want tomorrow.\nW: Really? That would be great.",
"Where are the speakers now?",["A. In China.","B. In Japan.","C. In America."],"C","录音稿核对+独立作答一致：Carolina生于纽约并刚从中国返回此地，双方在美国。",["听力","推理判断","日常对话","地点判断","旅行交通"]),
("Text 9\nW: Hi, I'm in Room 4. I'm Carolina.\nM: Hi, Carolina. I'm Charlie, from Japan. Nice to meet you. I'm in Room 3. We're neighbors.\nW: Oh, right. Nice to meet you.\nM: In Room 1 is a girl called Jenny, and in Room 2 is a boy called Hank.\nW: Do you all know each other?\nM: No, we just met this afternoon. Have you just arrived at school?\nW: Yes, I arrived about an hour ago. It took me 12 hours on air here.\nM: 12 hours? Where do you come from?\nW: I toured in China for one month. I just came back from there. But I was born and grew up here in New York.\nM: Oh. Do you want a cup of tea, Carolina?\nW: No, thanks. Do you know where I have to go to post something tomorrow?\nM: Yes, I do. I went there today. I can lead you there if you want tomorrow.\nW: Really? That would be great.",
"What will the woman do tomorrow?",["A. Go to post something.","B. Have a meeting.","C. Have a cup of tea."],"A","录音稿核对+独立作答一致：女士问明天去哪里寄东西，男士答应带路。",["听力","细节理解","日常对话","计划打算","校园生活"]),
("Text 10\nW: On a weekend morning in Beijing, Youyou, a 7-year-old child, opened her computer, and greeted her teacher in New Zealand. Then she started her one-on-one online English lesson at home. And so did her teacher, Susan.\nHaving two lessons a week—each lasting about 20 minutes, the first-grade student had been studying this way for almost three months. Her mother, Amy Chang, who had sat with Youyou during all her lessons, was very happy with her performance this time.\n\"She's getting more used to the teaching way, getting to know the knowledge faster and communicating better with the teacher from foreign countries,\" said Chang, who pays about 200 yuan per online lesson.\nShe also said, \"It turned out to be a wise choice.\"\nOne-on-one online teaching for children especially English lessons taught by foreign speakers, is becoming more and more popular in China.",
"What is the little girl doing?",["A. Taking a class online.","B. Playing online games.","C. Chatting with her friends."],"A","录音稿核对+独立作答一致：悠悠在家上与新西兰教师的一对一在线英语课。",["听力","细节理解","独白","在线教育","儿童英语"]),
("Text 10\nW: On a weekend morning in Beijing, Youyou, a 7-year-old child, opened her computer, and greeted her teacher in New Zealand. Then she started her one-on-one online English lesson at home. And so did her teacher, Susan.\nHaving two lessons a week—each lasting about 20 minutes, the first-grade student had been studying this way for almost three months. Her mother, Amy Chang, who had sat with Youyou during all her lessons, was very happy with her performance this time.\n\"She's getting more used to the teaching way, getting to know the knowledge faster and communicating better with the teacher from foreign countries,\" said Chang, who pays about 200 yuan per online lesson.\nShe also said, \"It turned out to be a wise choice.\"\nOne-on-one online teaching for children especially English lessons taught by foreign speakers, is becoming more and more popular in China.",
"Who stays with Youyou?",["A. A foreign speaker.","B. Her classmate.","C. Her mother."],"C","录音稿核对+独立作答一致：母亲Amy Chang每节课都陪在悠悠身边。",["听力","细节理解","独白","在线教育","家庭亲情"]),
("Text 10\nW: On a weekend morning in Beijing, Youyou, a 7-year-old child, opened her computer, and greeted her teacher in New Zealand. Then she started her one-on-one online English lesson at home. And so did her teacher, Susan.\nHaving two lessons a week—each lasting about 20 minutes, the first-grade student had been studying this way for almost three months. Her mother, Amy Chang, who had sat with Youyou during all her lessons, was very happy with her performance this time.\n\"She's getting more used to the teaching way, getting to know the knowledge faster and communicating better with the teacher from foreign countries,\" said Chang, who pays about 200 yuan per online lesson.\nShe also said, \"It turned out to be a wise choice.\"\nOne-on-one online teaching for children especially English lessons taught by foreign speakers, is becoming more and more popular in China.",
"How does Chang feel about her choice?",["A. Sad.","B. Pleased.","C. Regretful."],"B","录音稿核对+独立作答一致：Chang称这是明智选择且对女儿表现很满意。",["听力","推理判断","独白","在线教育","观点态度"]),
]
PAPERS.append(dict(
file="2024-hainan-listening-english.json",pid="mock-2024-hainan-listening-english",
province="海南省",year=2024,grade="高三",duration=30,totalScore=30,
title="2024海南高三全真模拟卷（一）英语听力20题带录音稿（高考直通车公开页）",
sourceName="高考直通车",url="https://app.gaokaozhitongche.com/newsexam/h/ZgPZ8JaM",
note="高考直通车公开页入库听力20题带完整录音稿补听力板块（无音频注明，录音稿入题干供跟读核对）；同卷阅读完形语法写作未收，续写原文多处截断跳过明示。每题1.5分、满分30分、时长30分钟按原卷听力部分。逐题独立作答与原答案1-5 BABAB 6-10 CBACB 11-15 ABCBA 16-20 CAACB对照一致。",
qs=[Q(i,"听力",1.5,t+"\n"+q,o,a,why,tags,f"2024海南全真模拟听力原第{i}题（高考直通车公开页，带录音稿）")
for i,(t,q,o,a,why,tags) in enumerate(LISTEN,1)]))
# ---- 6 形容词副词32 ----
ADJ_MC=[
("The story sounds ______. All the children were deeply moved.",["A. beautifully","B. beautiful","C. wonderfully","D. interestingly"],"B","sound为系动词，后接形容词beautiful作表语。",["形容词","系动词","表语"]),
("Of the two jackets, I'd like to choose the ______ one to save money.",["A. cheaper","B. cheapest","C. more cheaper","D. most cheap"],"A","两者比较用比较级，the cheaper one指两者中较便宜者；原解析不加the表述有误、答案无误明示。",["形容词","比较级","两者比较"]),
("He doesn't speak English as ______ as his sister, but he writes ______.",["A. fluent; better","B. fluently; well","C. fluently; better","D. fluent; well"],"C","第一空修饰动词speak用副词fluently，第二空隐含比较用better。",["副词","as...as结构","比较级","词性判断"]),
("This is by far ______ movie I've seen this year.",["A. more interesting","B. the most interesting","C. the more interesting","D. most interesting"],"B","by far修饰最高级，最高级前加the。",["形容词","最高级","by far"]),
("The problem is ______ difficult that ______ of us can solve it.",["A. so; few","B. such; few","C. so; a few","D. such; a few"],"A","so+形容词+that从句；few表否定几乎没有人。",["形容词","so...that结构","few用法"]),
("She was ______ tired after the long journey that she fell asleep immediately.",["A. too","B. very","C. so","D. such"],"C","so+形容词+that从句表结果。",["形容词","so...that结构","结果状语从句"]),
("The weather is getting ______ in September.",["A. cold and cold","B. colder and colder","C. more and more cold","D. most and most cold"],"B","比较级+and+比较级表越来越。",["形容词","比较级","越来越结构"]),
("The instructions were ______ written that everyone could follow them.",["A. so clearly","B. such clearly","C. so clear","D. such clear"],"A","so+副词+that从句，clearly修饰written。",["副词","so...that结构","词性判断"]),
("John studies ______ than David, but David is ______ at sports.",["A. harder; better","B. more hard; better","C. harder; more good","D. more hardly; better"],"A","hard比较级harder；be good at比较级better。",["副词","比较级","hard用法","固定搭配"]),
("Please listen ______. The news is ______ important.",["A. careful; extreme","B. carefully; extremely","C. careful; extremely","D. carefully; extreme"],"B","修饰动词listen用carefully，修饰形容词important用extremely。",["副词","词性判断","程度副词"]),
("He ______ goes to the cinema because he's always busy.",["A. almost","B. nearly","C. hardly","D. ever"],"C","hardly几乎不，表频率低，与总是忙碌呼应。",["副词","hardly用法","频率副词"]),
("The plane flew ______ above the clouds.",["A. high","B. highly","C. height","D. tall"],"A","具体高度用high，highly表抽象程度。",["副词","high与highly","易混词辨析"]),
("I think we need to consider the problem ______ before deciding.",["A. farther","B. further","C. farthest","D. furthest"],"B","further表抽象意义进一步考虑。",["副词","further用法","易混词辨析"]),
]
ADJ_PASS=("阅读下面短文，在空白处填入1个适当的单词或括号内单词的正确形式。\n"
"Last weekend was probably the (1)______ (bad) weekend of my life. It started (2)______ (bad) enough when I woke up late on Saturday morning. I had to get to my part-time job (3)______ (quick), so I ran out of the house. Unfortunately, I was in such a hurry that I didn't look (4)______ (careful) when crossing the road and (5)______ (near) got hit by a car! The driver stopped just in time and looked at me (6)______ (angry). When I finally arrived at work, my boss told me I was (7)______ (late) than usual. The (8)______ (much) he talked, the (9)______ (bad) I felt. To make matters (10)______ (bad), I then spilled coffee on an important document. My boss was (12)______ (extreme) unhappy. That evening, I felt (13)______ (terrible) and decided to go to bed early. However, I found it (14)______ (hard) to fall asleep than usual. Next time, I'll be (15)______ (careful)!")
ADJ_FILL=[
(1,"worst","最高级，被of my life限定范围。",["形容词","最高级","不规则变化"]),
(2,"badly","副词修饰enough，started badly enough。",["副词","enough结构","词性判断"]),
(3,"quickly","副词修饰动词get。",["副词","词性判断","方式副词"]),
(4,"carefully","副词修饰动词look。",["副词","词性判断","方式副词"]),
(5,"nearly","nearly几乎、差点，修饰got hit。",["副词","nearly用法","易混词辨析"]),
(6,"angrily","副词修饰动词looked表方式。",["副词","词性判断","方式副词"]),
(7,"later","than提示比较级later。",["副词","比较级","late用法"]),
(8,"more","the more..., the worse...结构。",["副词","比较级","the...the结构"]),
(9,"worse","与the more对应，bad比较级worse。",["形容词","比较级","不规则变化","the...the结构"]),
(10,"worse","make matters worse固定搭配。",["形容词","比较级","固定搭配"]),
(12,"extremely","副词修饰形容词unhappy。",["副词","程度副词","词性判断"]),
(13,"terrible","feel为系动词，后接形容词terrible。",["形容词","系动词","表语"]),
(14,"harder","than提示比较级harder。",["形容词","比较级","hard用法"]),
(15,"more careful","隐含与这次比较，下次更小心用more careful。",["形容词","比较级","隐含比较"]),
]
ADJ_FIX=[
("下列句子有一处与形容词或副词相关的错误，请找出并改正。\nShe sings so beautiful that everyone enjoys her performance.",
"beautiful → beautifully。She sings so beautifully that everyone enjoys her performance.",
"修饰动词sings应用副词beautifully。",["副词","句子改错","so...that结构","词性判断"]),
("下列句子有一处与形容词或副词相关的错误，请找出并改正。\nThis is the most easiest question in the whole test.",
"most easiest → easiest。This is the easiest question in the whole test.",
"双重最高级错误，easy最高级为easiest。",["形容词","句子改错","最高级","双重比较"]),
("下列句子有一处与形容词或副词相关的错误，请找出并改正。\nHe is enough tall to reach the top shelf.",
"enough tall → tall enough。He is tall enough to reach the top shelf.",
"enough修饰形容词需后置，tall enough to do。",["形容词","句子改错","enough结构","词序"]),
("下列句子有一处与形容词或副词相关的错误，请找出并改正。\nOf all my classmates, Mary studies more hard.",
"more hard → hardest。Of all my classmates, Mary studies hardest.",
"原解析只改比较级harder，但of all限定最高级范围，应为hardest；按独立复算更正明示。",["副词","句子改错","最高级","hard用法"]),
("下列句子有一处与形容词或副词相关的错误，请找出并改正。\nThe situation is getting more worse day by day.",
"more worse → worse。The situation is getting worse day by day.",
"worse本身已是比较级，不能再加more。",["形容词","句子改错","比较级","双重比较"]),
]
adj_qs=[]
for i,(s,o,a,why,extra) in enumerate(ADJ_MC,1):
    adj_qs.append(Q(i,"单项选择",3,s,o,a,"原解析核对+独立作答一致："+why,
    ["单项选择","词汇与语法","形容词与副词","单句语境"]+extra,
    f"形容词与副词综合小测单选（夜雨聆风专题06公开预览）"))
for j,(orig,a,why,extra) in enumerate(ADJ_FILL):
    adj_qs.append(Q(14+j,"语法填空",2,ADJ_PASS+f"\n请填第({orig})空。",[],a,
    "原解析核对+独立作答一致："+why,
    ["语法填空","词汇与语法","形容词与副词","语篇填空"]+extra,
    f"形容词与副词综合小测语法填空原第{orig}空（夜雨聆风专题06公开预览）"))
for j,(s,a,why,extra) in enumerate(ADJ_FIX):
    adj_qs.append(Q(28+j,"句子改错",5,s,[],a,
    "独立复算核对："+why,
    ["句子改错","词汇与语法","形容词与副词","单句语境"]+extra,
    "形容词与副词综合小测改错（夜雨聆风专题06公开预览）"))
PAPERS.append(dict(
file="2026-adj-adv-test-english.json",pid="mock-2026-adj-adv-test-english",
province="全国（词汇专项）",year=2026,grade="高三",duration=60,totalScore=92,
title="形容词与副词综合小测32题：单选13+语法填空14+改错5（夜雨聆风专题06公开预览）",
sourceName="夜雨聆风学习网",url="https://www.yeyulingfeng.com/wendang/91463962.html",
note="夜雨聆风专题06教师版公开预览（共15页，公开展示前8页）入库综合小测32题补词汇与语法：单选13（原4题more/better两解、原8题old enough/too old两解跳过）+语法填空14（原11空an important两词违一词要求跳过，题干已填入an important）+改错5（原4题解析只改harder与of all最高级范围矛盾，按独立复算更正hardest明示）；基础巩固/高阶挑战/完形节选未收明示。分值按原小测单选3分填空2分改错5分，满分92分，时长60分钟推定明示，年份为入库年份推定。逐题独立作答与原答案对照一致（改错原4题除外明示）。",
qs=adj_qs))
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
        idx['batch']=("v9.70 Lane A（2026-12-12，分支v970-mock-eng，基线origin/main=b87901c）英语扩库新增6套/82题："
          "启事请假留言8+通知报道演讲9（6题自制参考范文注明）+七选五2篇10+读后续写3"
          "+海南全真模拟听力20带录音稿（无音频注明）+形容词副词综合小测32（两解/两词空跳过）；"
          "调查报告图表题图依赖无图跳过，双验一致，多标签，checkpointTags空，查重零重复。三镜像已同步。 | ")+idx.get('batch','')
        idx.setdefault('gaps',[]).insert(0,"v9.70 Lane A英语：启事+4（6→10，寻物2招领1招募1）、请假条+3、留言条+1、通知+3（5→8）、报告/活动报道+2（3→5）、演讲/发言稿+4（12→16）、七选五+10、读后续写+3（33→36）、听力+20带录音稿、形容词副词+32；跳过明示：调查报告3题图表未展示、七选五澳洲篇截断与节选篇、形副单选2题两解与填空1空两词、海南卷其余部分与截断续写、真题溯源题不入模拟库。")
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
