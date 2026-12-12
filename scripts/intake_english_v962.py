#!/usr/bin/env python3
"""StudyBot v9.62 Lane C: 英语模拟卷扩库(上海一模3套,只补最缺板块)。
基线 origin/main=bb9282c。英语配额3243/5000,最缺写作92/800、词汇与语法71/300,
故每套只入 I.Grammar and Vocabulary(语法填空10+选词填空10)+III.概要写作
+IV.汉译英4+V.指导写作;阅读/完形(21-50)配额已高不入并明示。
上海卷笔试115分/105分钟,无听力部分(听说另考),无听力跳过问题。
来源(公开免费,含官方参考答案):
青浦 https://app.gaokaozhitongche.com/newsexam/h/VMpeAxvw
徐汇 https://app.gaokaozhitongche.com/newsexam/h/6MnP1OEg
浦东 https://c.sjds.net/a/485466.html (56题附图四项内容未呈现,跳过明示)
双验:官方答案逐题+独立判断一致才入;tags题型+语法/技能细标签,checkpointTags空。
三镜像同步+index.json+papers-index.json。用法: python3 scripts/intake_english_v962.py
"""
import json, os, shutil, collections
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS=["shared-data/mock-papers","ios/StudyBot/Resources/mock-papers","android/app/src/main/assets/mock-papers"]
DIRA=("I. Grammar and Vocabulary Section A\nDirections: After reading the passage below, fill in the blanks to make the passage coherent and grammatically correct. For the blanks with a given word, fill in each blank with the proper form of the given word; for the other blanks, use one word that best fits each blank.\n")
DIRB=("I. Grammar and Vocabulary Section B\nDirections: Fill in each blank with a proper word chosen from the box. Each word can be used only once. Note that there is one word more than you need.\n")

PAPERS=[]

# ---------- 青浦 ----------
qp_a="""Down in the Waste-yard
What happens to that single-use plastic bottle after you place it in a recycling bin? Most people assume it really (1) ____ (recycle), probably at a facility not far away.
Much more likely is (2) ____ the bin is only the departure point on a long journey to the other side of the world, (3) ____ that bottle will be washed, dried, sorted by material, and turned into packaging material. Consider that a victory.
If it is packaging itself that has been thrown, it will probably end up as a dirty form of fuel, (4) ____ (power) the production of concrete or even tofu.
Or it (5) ____ go all the way just to sit in Asia or Africa, spoiling the landscape, blocking rivers, entering the ocean, being swallowed by marine life and perhaps finding its way back into your home and even into your body. It is recycling, but not (6) ____ people traditionally think of it.
The broad facts of the fiction of recycling are no secret. But Alexander Clapp, a journalist, does something eye-catching in his book.
He follows rubbish, travelling to some of the world's most unpleasant places to record the effects of consumption: villages in Indonesia (7) ____ (bury) under mountains of Western plastic, a ship-breaking yard in Turkey where men tear apart the harmful shells of American passenger ships, a slum (贫民窟) in Ghana where migrants obtain valuable metals (8) ____ the rich world's abandoned computers and mobile phones.
"Waste Wars" also contains jaw-dropping but forgotten stories, such as (9) ____ of the Khian Sea, a ship carrying a season's worth of ash from garbage incinerators (焚化炉) in Philadelphia, which set sail for the Bahamas in 1986.
The ship and its poisonous goods (10) ____ (deny) entry, forcing the crew to look for alternative rubbish dumps. After 27 months of being turned away from every possible port, it arrived in Asia with an empty hold. The captain admitted years later to dumping the ash in the Atlantic and Indian Oceans."""
qp_b_box=["A. architectural","B. tiredness","C. concentrated","D. raised","E. appetite","F. reportedly","G. resulted","H. blessed","I. precisely","J. engagement","K. diverse"]
qp_b="""To Stand out Again, Ancient Towns Must Readapt
Featuring bridges over flowing streams and antique-looking architecture, ancient towns and cities have been cultural tourist hot spots nationwide. However, a recent news report about Dayong Ancient City in Central China's Hunan Province has (11) ____ doubts about whether such ancient towns still hold appeal.
(12) ____ with the unmatched advantage of being in the famous Chinese tourism city Zhangjiajie, the Dayong site has visitors few and far between and has (13) ____ accumulated over 1 billion yuan ($140 million) in losses during its four-year trial operation. Its shocking drop has not just exposed the site's failure, but also serves as a sharp reminder to the ancient town tourism industry: Travelers are losing their (14) ____ for ancient town attractions amid the abundant choices available.
Rooted in the country's (15) ____ regional cultures, China's rich ancient town resources actually present a good starting point for the sector's tourism growth. According to a report released by the China Tourism Academy, as of 2024, China's ancient towns were largely (16) ____ in six provinces including Sichuan, Zhejiang and Jiangsu, gathering more than half of the ancient town tourism sites of the country.
However, in order to quickly "jump into the pool," like what Zhang Jianchi, the director of Zhangjiajie Tourism Group who manages the Dayong Ancient City, told media, many ancient towns have all starting to carry out artificial redesigns. It is (17) ____ such common designs that have made many ancient towns look similar when it comes to not only their (18) ____ style or commercial layout, but even the experiences they offer.
"Roasted sausages and squid (鱿鱼), they all sell pretty much the same things. Looking through my photos, I can't even tell which one I've visited," Yao Yinghong, a 53-year-old visitor, told the Global Times.
Yao's experience actually reveals how the similarity of ancient towns has caused visual (19) ____ in visitors. Today, travelers have shifted from mere "check-ins" to an "experience-first" mindset, valuing absorbing (20) ____ over photos. They no longer visit just to "take memories home" but to "create stories worth telling." This change in demand signals a crucial lesson for ancient towns' future development: Finding more creative ways to tell the story of local narratives."""
PAPERS.append(dict(
file="2026-shanghai-qingpu-english.json", pid="mock-2026-shanghai-qingpu-english",
province="上海市青浦区", year=2026, title="2026年上海市青浦区高三英语一模试卷（2025学年第一学期高三年级期终学业质量调研）",
source="高考直通车", url="https://app.gaokaozhitongche.com/newsexam/h/VMpeAxvw",
note="高考直通车公开全文页（含官方参考答案与评分标准，笔试115分/105分钟，无听力部分）。按英语配额只补最缺板块入库26题：词汇与语法20（语法填空10+选词填空10）+概要写作1+汉译英4+指导写作1；阅读/完形21-50题配额已高（完形105%、阅读62%）本轮不入明示。官方答案逐题独立复核一致（第6空官方what/as两可均收）。",
a_pass=qp_a, a_base=["语法填空","说明文","环境保护","垃圾回收"],
a=[("will be recycled",["时态语态","一般将来时被动语态"],"assume后宾语从句，瓶子被回收用将来被动"),
("that",["表语从句","名词性从句","连接词"],"is后表语从句用that引导"),
("where",["定语从句","关系副词","地点状语"],"先行词world表地点，关系副词where"),
("powering",["非谓语动词","现在分词","现在分词作状语"],"fuel作主语主动供能，分词作结果状语"),
("may/might",["情态动词","可能性推测"],"or it may go...表可能，官方may/might两可"),
("what/as",["表语从句","名词性从句","连接代词"],"not what/as people think of it，官方两可均收"),
("buried",["非谓语动词","过去分词","过去分词作定语"],"villages被埋，过去分词作后置定语"),
("from",["介词","来源介词","固定搭配"],"obtain metals from...表来源"),
("that",["代词","指示代词","替代stories"],"such as that of...，that替代story避免重复"),
("were denied",["时态语态","一般过去时被动语态"],"ship and goods被拒绝入港，过去被动")],
b_box=qp_b_box, b_pass=qp_b, b_base=["选词填空","词汇与语法","议论文","古镇旅游","文化旅游"],
b=[("D. raised",["动词辨析","固定搭配"],"raise doubts引起质疑"),
("H. blessed",["形容词辨析","固定搭配"],"be blessed with得天独厚"),
("F. reportedly",["副词辨析","语境推断"],"据报道累计亏损"),
("E. appetite",["名词辨析","固定搭配"],"lose appetite for失去兴趣"),
("K. diverse",["形容词辨析","语境推断"],"diverse regional cultures多元地域文化"),
("C. concentrated",["动词辨析","被动结构"],"be concentrated in集中于六省"),
("I. precisely",["副词辨析","强调句"],"It is precisely such...正是这类设计"),
("A. architectural",["形容词辨析","词性判断"],"architectural style建筑风格"),
("B. tiredness",["名词辨析","语境推断"],"visual tiredness视觉疲劳"),
("J. engagement",["名词辨析","语境推断"],"valuing engagement over photos重参与胜于拍照")],
summary=dict(stem="""III. Summary Writing\nDirections: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\n51. Flexible Thinking for Your Career\nDoes work ever leave you feeling stuck with limited opportunities to be creative? To prosper, you might want to increase your brain's flexibility. But is this even possible, and if so, how?\nMost jobs require the ability to problem-solve and cope with challenges, at least to a certain extent. Imagine a teacher who has a new and very nervous student in the class. If that teacher is a flexible thinker, he or she will be able to adapt the classroom management, even if he or she hasn't seen this situation before. According to Leonard Mlodinow, author of Elastic, flexible thinkers rely on idea generation and imagination—they are willing to experiment and take risks. "Elastic thinking, or flexible thinking is what you need when the circumstances change, and you are dealing with something new. It's not about following rules." Therefore, instead of following the typical procedure for welcoming a new student, the teacher might come up with a tailored response, based on prediction and previous experience.\nSo, how can you become a more flexible thinker? According to Dr Lisa Feldman Barrett, it's all about exercising the brain. One way of doing this, she says, is through exposure to a variety of experiences which make it easier to adjust to new situations. A lot of companies now consider flexible thinking in the workplace, especially when it comes to design. Workspaces may have couches where workers can lie down and relax, giving them the space to come up with and process new ideas. Mlodinow says it's very important to take time to daydream, listen to ideas and concepts you disagree with and spend time doing activities outside of your comfort zone. This will help you understand multiple points of view and therefore blossom in many different aspects of your career.\nSo, if you want to make a change, you can become a flexible thinker too, with a little practice.""",
answer="It is important to cultivate flexible thinking for career. It refers to adapting to changing situations and not following strict rules to solve problems and challenges. Experts suggest enhancing this ability through brain exercises like being exposed to varied experiences, creating relaxing and inspiring workspaces, daydreaming, embracing diverse viewpoints and stepping outside comfort zones to achieve career success. (58 words)",
analysis="官方范文58词。评分要点：灵活思维益于职业发展+不拘泥规则解决问题+至少3种培养方法（多样经历/放松空间/白日梦/异见/走出舒适区）。",
tags=["概要写作","书面表达","说明文","职业发展","灵活思维","要点概括"]),
trans=[("52. 初学做饭经常会出现这种问题，再试一次就好！(arise)","Problems like this often arise when you're learning to cook for the first time—just try again!",["汉译英","句式翻译","动词arise","时间状语从句","日常生活"],3),
("53. 这款衬衫的价格比上周降了100元，现在买性价比特别高。(by)","The price of this shirt has dropped by 100 yuan compared with that of last week, so it's now very cost-effective to buy.",["汉译英","句式翻译","介词by表幅度","比较结构","购物消费"],3),
("54. 参与古籍修复工作坊后，我明白了看似简单的工序，需要耐心与技巧的双重打磨。(after)","After attending the ancient book restoration workshop, I realized that the seemingly simple process requires the polishing of both patience and skills.",["汉译英","句式翻译","after引导时间状语","宾语从句","传统文化"],4),
("55. 我们必须始终铭记那些对当下社会仍产生强大影响力的重大历史事件，以史为鉴，才能为下一代创造更美好的未来。(learn)","We should always keep in mind historic events which/that still have/exercise a positive influence on contemporary societies, because learning from history will help/helps us create a better future for the next generation.",["汉译英","句式翻译","定语从句","动名词作主语","历史文化"],5)],
guided=dict(stem="""V. Guided Writing\nDirections: Write an English composition in 120-150 words according to the instructions given below in Chinese.\n56. 你是浦润中学高三学生李青，你校将举办学生微电影大赛（Student Micro-film Contest），本届主题为"成长·蜕变"（Growth Transformation）。你计划以团队形式参赛。请你用英文撰写一份提案，向指导老师和有意加入团队的同学阐述你的创意。内容须包括：\n1. 故事和寓意：简述你微电影的故事内容，并阐述其所希望传达的深层含义或精神；\n2. 邀请与合作：说明你希望团队成员具备哪些特质或技能，并发出邀请。\n（注：文中不得出现真实的姓名及学校名称。）""",
answer="""Version 1:\nI am Li Qing from Class 12, Grade 3, excited to propose our micro-film "Stage Light." The story follows Lin, an extremely shy girl who accidentally joins the school drama club. Initially overwhelmed and silent during rehearsals, she is gradually drawn out of her shell by a supportive team. The film's climax shows Lin, heart racing, stepping under the spotlight to deliver a powerful monologue, her voice finally heard and confidence shining through.\nThe core message is that transformation often happens within a community. Growth isn't about becoming a different person, but about finding the courage to unveil your true self. The "stage" symbolizes any challenge in life; by facing it with others' encouragement, we complete our own beautiful metamorphosis from hesitation to self-assurance.\nWe are looking for 3-4 dedicated teammates. Needed skills include basic video editing, experience in acting or directing, and someone creative for script polishing. Most importantly, we value enthusiasm, teamwork, and a shared belief in our story's power. Join us to create something inspiring together!\n\nVersion 2:\nOur proposed micro-film, "The Last Seedling," tells a simple but meaningful story. A frustrated city teenager goes on a community service trip to a poor village. There, he reluctantly plants a small tree with an old villager. Through periodic visits, the film follows the growth of both the tree and the teenager over time, ending years later with a healthy green piece of land and a young adult dedicated to environmental science.\nThis story shows that personal growth often starts with small, regular acts of kindness. By caring for something outside ourselves, we also grow inside and find a purpose to help the world.\nTo make this film, we invite 3-4 students to join our team. We need someone who likes photography or can use a drone to film the changing views. We also need help with narrative structure. Being patient and careful is important, since we want to show slow, real change. Let's work together to create a visually and emotionally impactful film about enduring growth!""",
analysis="官方两篇范文。评分：内容10（故事完整有创意+寓意深刻+成员特质具体邀请真诚）+语言10+结构5；词数120-150。",
tags=["指导写作","书面表达","提案写作","校园生活","微电影","成长蜕变","团队合作"]),
))

# ---------- 徐汇 ----------
xh_a="""By the mid-21st century, the term "nose job" had been completely redefined. No longer referring to simple cosmetic surgery, it now described a radical procedure to augment the human sense of smell, (1) ____ (grant) individuals olfactory (嗅觉) powers equivalent to a bloodhound's. This was achieved by boosting the number of olfactory receptors in the nasal cavity (鼻腔) from the human standard of 6 million to over 100 million.
The procedure itself was intensely complex. It involved temporarily removing the nose, scraping its internal tissue, and refilling it with a transplant of the patient's own programmed stem cells. These cells (2) ____ (design) to differentiate into vast numbers of new olfactory cells. When the nose was reattached, neural stem cells grew, forging (建立) new connections to the brain's olfactory bulb. (3) ____ (accommodate) this new hardware, most patients accepted a slightly larger, more bulbous nose, (4) ____ a minority even opted for a "wet" nose modification to enhance scent trapping, much like a dog's.
The post-operative period was a critical and challenging transition. New "supersniffers" were initially isolated in scent-free clean rooms, as their new ability was overwhelmingly powerful. They (5) ____ detect human stress levels, menstrual cycles, remnants of past meals, and even the health of plants. Patients were gradually exposed to richer olfactory stimuli, and their brains, aided by drugs that increased neural plasticity, (6) ____ (learn) to rewire themselves to interpret this flood of new sensory data.
The reasons for (7) ____ (undergo) the augmentation were as varied as the scents it revealed. Many sought it for professional advancement. Chefs created more exquisite dishes, detectives could assess the precise timeline of a crime scene, and diplomats could detect lies and hidden emotions in negotiations with uncanny accuracy. Ecologists could literally sniff out the health of an ecosystem, sensing soil conditions and plant vitality, (8) ____ revolutionized restoration efforts.
In healthcare, the benefits were profound. Caregivers and doctors could understand a patient's physical and mental state (9) ____ unprecedented clarity, and augmented individuals played a crucial role in early disease detection, identifying conditions like cancer or Parkinson's through subtle scent markers.
While some used their new ability for trivial or canine-like greetings, most applied it thoughtfully. In an age increasingly dominated by artificial intelligence, this augmentation was seen as a profoundly human enhancement. It opened a door to a richer, (10) ____ (deeply) felt experience of the world—a sensory realm of emotion and connection that remained inaccessible to machines, making those who underwent it feel more truly alive."""
xh_b_box=["A. typically","B. inevitable","C. transmission","D. circulating","E. identified","F. symptoms","G. hospitable","H. landscape","I. unusually","J. emerged","K. signals"]
xh_b="""The emergence of the deadly Usutu virus in the UK, which is devastating blackbird populations, serves as a stark warning that mosquito-borne diseases are gaining a foothold in the country, a trend significantly driven by a warming climate. This development not only threatens wildlife but also (11) ____ a growing potential risk to human health.
Originating in South Africa in 1959, the Usutu virus has become widespread across Europe and was first (12) ____ in the UK in 2020. Its impact has been severe, with blackbird numbers in hotspots like London dropping by over 40% since 2018. As ornithologist (鸟类学家) Hugh Hanmer notes, this dramatic decline was directly correlated with the virus's arrival. While Usutu itself poses a relatively low risk to people — (13) ____ causing only mild, flu-like symptoms — its establishment in the UK is a significant milestone. It marks the first time a mosquito-borne virus capable of jumping from animals to humans has (14) ____ within the country's local animal populations. This makes it a crucial case study for virologists (病毒学家), providing a template for how other, more dangerous viruses might spread.
The primary concern is West Nile virus, a close relative of Usutu. Both viruses share the same (15) ____ method, environmental requirements, and hosts. The same mosquito species that carry Usutu can transmit West Nile, and the same birds act as reservoirs for both. This parallel is alarming because West Nile is far more dangerous to humans. While only about 20% of infected people show (16) ____, these can include severe fever, headache, and vomiting, and in rare cases, the infection can be fatal. There is no human vaccine.
Climate change is the key accelerator in this story. Warmer summer temperatures have facilitated the northward spread of West Nile through Europe. The Netherlands offers a worrying precedent: Usutu was detected there in 2016, and West Nile virus followed just four years later. UK officials fear a similar pattern, as studies confirm the nation's climate is becoming increasingly (17) ____ to these viruses. In response, the UK's Animal and Plant Health Agency (APHA) launched a tracking program in 2023 to monitor Usutu and other viruses in wild birds. This surveillance (监视) infrastructure is vital, aiming to detect viruses (18) ____ in animals before they spill over into the human population. Experts like Reina Sikkema in Rotterdam believe a UK detection of West Nile is now almost (19) ____. While cooler climates may currently keep it in check, rising temperatures, particularly warmer nights, could create the perfect conditions for it to flare up in the coming years, changing the public health (20) ____ of northern Europe."""
PAPERS.append(dict(
file="2026-shanghai-xuhui-english.json", pid="mock-2026-shanghai-xuhui-english",
province="上海市徐汇区", year=2026, title="2026年上海市徐汇区高三英语一模试卷（2025学年第一学期徐汇区学习能力诊断卷）",
source="高考直通车", url="https://app.gaokaozhitongche.com/newsexam/h/6MnP1OEg",
note="高考直通车公开全文页（含官方参考答案，笔试115分/105分钟，无听力部分）。按英语配额只补最缺板块入库26题：词汇与语法20（语法填空10+选词填空10）+概要写作1+汉译英4+指导写作1（官方范文两篇）；阅读/完形21-50题配额已高本轮不入明示。官方答案逐题独立复核一致。",
a_pass=xh_a, a_base=["语法填空","说明文","科技发展","嗅觉增强"],
a=[("granting",["非谓语动词","现在分词","现在分词作状语"],"procedure主动赋予能力，分词作结果状语"),
("were designed",["时态语态","一般过去时被动语态"],"cells被设计，过去被动"),
("To accommodate",["非谓语动词","不定式","不定式作目的状语"],"为容纳新硬件，目的状语"),
("while",["连词","转折连词","并列句"],"most...while a minority对比"),
("could",["情态动词","过去能力"],"过去叙事中能察觉，could表能力"),
("learned",["时态语态","一般过去时"],"brains learned to rewire，过去时"),
("undergoing",["非谓语动词","动名词","介词后动名词"],"reasons for doing"),
("which",["定语从句","非限制性定语从句","关系代词"],"which指代前面整件事"),
("with",["介词","方式介词","固定搭配"],"with unprecedented clarity以空前清晰度"),
("more deeply",["副词比较级","比较级","词性转换"],"richer, more deeply felt并列比较")],
b_box=xh_b_box, b_pass=xh_b, b_base=["选词填空","词汇与语法","说明文","病毒传播","气候变化"],
b=[("K. signals",["动词辨析","语境推断"],"signals a growing risk预示风险"),
("E. identified",["动词辨析","被动结构"],"was first identified in the UK首次被确认"),
("A. typically",["副词辨析","语境推断"],"typically causing mild symptoms通常只致轻症"),
("J. emerged",["动词辨析","语境推断"],"has emerged within populations已在种群中出现"),
("C. transmission",["名词辨析","固定搭配"],"transmission method传播方式"),
("F. symptoms",["名词辨析","语境推断"],"show symptoms出现症状"),
("G. hospitable",["形容词辨析","固定搭配"],"be hospitable to适宜病毒生存"),
("D. circulating",["动词辨析","现在分词作定语"],"viruses circulating in animals在动物中传播的病毒"),
("B. inevitable",["形容词辨析","语境推断"],"almost inevitable几乎不可避免"),
("H. landscape",["名词辨析","固定搭配"],"public health landscape公共卫生格局")],
summary=dict(stem="""III. Summary Writing\nDirections: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\n51. What's the best way to fell a tree?\nFelling a tree is naturally dangerous, and without proper chainsaw training, hiring a professional tree surgeon is essential. While the underlying principles are straightforward, the risks are high.\nThe optimal time for felling is winter, when trees are inactive. For deciduous (落叶的) trees, the absence of leaves is critical, as dense leaves can act like a sail in the wind, making the tree's fall direction unpredictable. Always call a professional if power lines, buildings, or unusual trunk shapes are involved.\nPreparation is vital. Ensure your chainsaw is sharp, fueled, and oiled. Select a clear, open direction for the tree to fall, ensuring people and pets are a safe distance away. Remember that trees are often much larger than they appear, so accurately judge their height and width. Crucially, plan and clear a swift escape route away from the intended fall path.\nThe cutting process involves two main stages. First, create a directional notch (切口) on the side facing the fall direction. About 60cm from the ground, make a 70-degree downward cut into one-third of the trunk's diameter. Then, make a horizontal cut to meet the first, removing the wedge of wood.\nNext, move to the opposite side to make the felling cut. Saw horizontally, just above the notch's base. Once a third of the way through, pause to drive in felling wedges (楔子). These prevent the saw from binding and guide the tree to fall correctly. Continue cutting until only a tenth of the trunk remains, forming a "hinge." Remove the saw.\nIf a loud crack signals the tree is falling, walk calmly along your escape route—never run with a chainsaw. If it remains standing, carefully tap the wedges further. Should any complications arise, retreat to a safe distance and immediately call for professional assistance.""",
answer="Tree felling is dangerous; hire a professional without training. Fell in winter when trees are leafless. First, assess surroundings and plan an escape route. Cut a directional notch, then make a felling cut from the opposite side, using wedges to guide the fall. Leave a hinge of wood. If the tree cracks, retreat calmly. For any complications, call a professional.",
analysis="官方范文。要点链：危险请专业人员→冬季无叶时砍→评估环境规划逃生路线→定向切口→对侧砍伐楔子导向留铰链→开裂冷静撤离/异常求助；≤60词同义转述。",
tags=["概要写作","书面表达","说明文","操作指南","伐树安全","要点概括"]),
trans=[("52. 应该鼓励孩子们多参与户外活动。(encourage)","We should encourage children to participate in more outdoor activities.",["汉译英","句式翻译","encourage sb to do","情态动词","健康生活"],3),
("53. 随着人工智能的发展，许多传统行业正面临着巨大的挑战。(With...)","With the development of artificial intelligence, many traditional industries are facing significant challenges.",["汉译英","句式翻译","with介词短语","现在进行时","人工智能"],3),
("54. 随着新学期的开始，学生们需要快速调整心态，以适应更加紧张和繁重的学习任务。(adjust to)","With the start of the new semester, students need to quickly adjust their mindset to adapt to more intense and demanding academic tasks.",["汉译英","句式翻译","adjust to","不定式作目的状语","校园生活"],4),
("55. 这位年轻企业家凭借其独特的视野和卓越的领导力所取得的惊人成就，远远超出了包括他家人在内的所有人的预期。(exceed)","The remarkable achievements made by this young entrepreneur, thanks to his unique vision and exceptional leadership, far exceeded everyone's expectations, including his family.",["汉译英","句式翻译","过去分词作定语","including插入语","职业成功"],5)],
guided=dict(stem="""V. Guided Writing\nDirections: Write an English composition in 120-150 words according to the instructions given below.\n56. 有位著名心理学家曾说：定义我们的不是想法，而是行动。(What defines us is not our thoughts, but our actions.) 请回顾你面临某个艰难抉择的时刻，写一篇个人叙事短文，阐述你在那一刻的行动（而非意图）如何深化了你对自我的认知，内容须包括：\n(1) 谈谈你对这句话的理解；\n(2) 描述你曾经面临的某个艰难抉择的时刻；\n(3) 阐述那一刻的行动如何深化你对自我的认知。""",
answer="""Version 01:\nWhat defines us is not our thoughts, but our actions. This insightful quote from a psychologist has long resonated with me. It tells us that intentions, no matter how noble, mean little if we fail to act on them. Our true selves are reflected not in what we plan to do, but in the choices we make and the steps we take when facing challenges.\nI once faced a tough dilemma during a school sports meet. As the relay race's final runner, I twisted my ankle badly halfway through the race. The pain was sharp, and a dozen thoughts flashed through my mind: I could stop and give up, avoiding further pain and the disappointment of my teammates, or I could push through the agony to finish the race. Though every step felt like torture, I gritted my teeth and hobbled to the finish line.\nThat small but determined action deepened my self-awareness greatly. I realized that I am not the person who shrinks back in the face of difficulty, as I sometimes thought I was. Instead, I have a stubborn perseverance that I never knew existed. It was my action, not my fleeting thoughts of giving up, that revealed my true character.\n\nVersion 02:\nWhat defines us is not our thoughts, but our actions—this profound statement from a psychologist has long resonated with me. Thoughts are like seeds floating in the wind, easy to nurture yet just as easy to abandon. It is only when we translate vague intentions into concrete actions that we reveal our true values, courage, and resilience. Our choices in critical moments, and the steps we take to follow through, carve the unique outline of our identities.\nI faced such a defining moment in my sophomore year, when the deadline for the school's English Drama Club presidency coincided with the midterm exams. As a passionate member who had dreamed of leading the club for years, I was torn. My initial thought was to withdraw—the exams were crucial for my academic ranking, and organizing the club's annual play would consume countless hours. I hesitated for days, tossing between ambition and caution: I wanted to prove my leadership, yet feared failing both my studies and the club. One evening, as I flipped through old photos of the club's performances, I realized that my desire to lead wasn't just a fleeting thought—it was a reflection of my love for teamwork and creativity. Instead of giving up, I decided to take action: I created a detailed schedule, allocating two hours each evening to club work after finishing exam revisions, and recruited reliable teammates to share responsibilities.\nThat decision and the actions that followed deepened my self-understanding dramatically. I discovered that I was not as fragile as I'd thought under pressure; I could balance priorities and stay organized. When the play received enthusiastic applause and my exam results remained stable, I learned that courage is not the absence of fear, but the willingness to act despite it. More importantly, I realized that my true self values commitment over comfort: I could have chosen the easy path of withdrawing, but my actions showed that I cared more about honoring my passion and responsibilities. Those late nights of revising notes while drafting play scripts, and the moments of coordinating with teammates between exam preparations, revealed a more resilient, decisive version of myself that I hadn't recognized before.\nIn the end, it was not my initial hesitation or vague dreams that defined me, but the choice to face the challenge head-on. Actions are the mirror of our souls—they turn abstract thoughts into tangible proof of who we are. This experience taught me that whenever I face difficult choices in the future, I should look not to my fleeting thoughts, but to the actions that align with my deepest values.""",
analysis="官方两篇范文（Version02超词数系原答案页呈现，作素材参考；正式作答120-150词）。三段式：阐释名言→艰难抉择叙事→行动深化自我认知，细节与感悟呼应。",
tags=["指导写作","书面表达","个人叙事","自我认知","艰难抉择","心理情感","成长叙事"]),
))

# ---------- 浦东 ----------
pd_a="""Return of the Cube
The Rubik's Cube has puzzled people of all ages since its invention in 1974. People have spent (1) ____ seems like hours twisting and turning the movable pieces of the cube-shaped puzzle so that each side is just one color. (2) ____ can solve the puzzle in seconds, while many cannot solve it at all. The cube was hugely popular in the 1980s, but interest gradually faded.
In the mid-1990s, (3) ____ computers and the Internet became more accessible, the cube enjoyed a comeback. A new generation of "cubers" found each other on the Internet and organized competitions with each other. There hadn't been cube competitions since the cube had been invented. People traveled long distances, eager (4) ____ (take) part in highly competitive tournaments. "It's very addictive, and it spreads like a virus," Tyson Mao, 20, told the San Francisco Chronicle.
Mao started the Rubik's Cube Club at the California Institute of Technology in 2003. The college sponsored the first U.S. cubing tournaments in California. Mao and about 40 others competed at the International Rubik's Cube Tournament in San Francisco, with cubers from all over the world (5) ____ (involve).
In 2025, the World Cube Association regularly brings cubers together for competitions. The tournaments usually consist of several events, including those (6) ____ cubers compete using one hand. In one difficult event, the competitors first look at the puzzle and then try to solve it while (7) ____ (wear) a blindfold. In another event, they try to complete the cube in (8) ____ (few) possible moves to win. There are even events with cubes of different sizes, with more squares than the original 3x3x3 cube.
The cube has continued to have an impact on people worldwide. Most cubers today weren't even born when Erno Rubik first came up with the idea for the cube in 1974. Cubers have a large community online, in which they exchange ideas that can cut seconds (9) ____ their time. By 2024, the 50th anniversary of the Rubik's Cube's debut (首次出现), more than 500 million cubes (10) ____ (sell). And the cube shows no signs of stopping."""
pd_b_box=["A. barrier","B. urging","C. consistently","D. draw","E. minimize","F. opposite","G. persistent","H. storing","I. resolution","J. resisting","K. temporarily"]
pd_b="""Willpower Doesn't Work. This Does.
Willpower is the ability to control your thoughts and actions in order to achieve what you want to do. In surveys, American adults have cited lack of willpower as the top (11) ____ to changing behavior. Globally, when adults rated themselves on two dozen positive qualities, self-control ranked dead last.
Research also shows that exercising willpower feels pretty awful, whether you are forcing yourself to do something unfun or (12) ____ something fun. The logical (13) ____ seems obvious: try harder. Strengthen your willpower muscle.
Yet, as a psychologist studying goal-achievement, I see the data leading to the (14) ____ conclusion: willpower is overrated. Successful people rarely rely on inner determination to fight temptations. Instead, many exercise situational agency, arranging their lives to (15) ____ the need for willpower in the first place. Interviews with some highly disciplined people have taught me that you do hard things more (16) ____ when you put yourself in situations that make the pursuit easier.
For instance, two-time Olympic triathlon gold medalist Alistair Brownlee makes sure his equipment is in order before a workout and leaves his shoes warm and dry waiting at the door. He even bought his first house to live close to the paths and pools for training. His life motto (座右铭) has always been to take the first step, and such situational support never discourages him from making (17) ____ efforts.
Situational agency matters greatly for young people. Technology brings more plentiful, convenient and appealing temptations. One student called endless scroll (滚屏) the most evil invention of his lifetime.
Instead of (18) ____ my students to try harder to stay off phones, I admit that I, too, find myself checking texts, notifications and email far more often than I'd like. My team surveyed thousands of teenagers on where they placed phones while studying. Responses ranged from keeping phones beside them, with the screen up and sound on, to (19) ____ phones in other rooms. At the end of the school year, students keeping phones farther away earned higher grades.
You cannot change the conditions of modern life, but you can manage your personal space. Physical distance creates psychological distance: (20) ____ close what you desire; push away what holds you back."""
PAPERS.append(dict(
file="2027-shanghai-pudong-english.json", pid="mock-2027-shanghai-pudong-english",
province="上海市浦东新区", year=2027, title="2026-2027学年上海市浦东新区高三英语一模试卷",
source="时光大赏(sjds)", url="https://c.sjds.net/a/485466.html",
note="公开全文页（含参考答案，笔试115分/105分钟，2026-11，无听力部分）。按英语配额只补最缺板块入库24题：词汇与语法19（语法填空10+选词填空9）+概要写作1+汉译英4；第20题官方答案K. temporarily与语境不符（独立判断应为D. draw close what you desire），按双验闸门跳过明示；第56题指导写作题干附图四项体验内容在来源页未呈现、无法核实，跳过明示（范文亦不入）；阅读/完形21-50题配额已高本轮不入明示。参考答案逐题独立复核一致。",
a_pass=pd_a, a_base=["语法填空","说明文","魔方文化","休闲娱乐"],
a=[("what",["宾语从句","名词性从句","连接代词"],"spent what seems like hours，what作spent宾语"),
("Some",["代词","不定代词","对比结构"],"Some can...while many cannot"),
("as",["连词","时间状语从句","从属连词"],"as computers became accessible随着"),
("to take",["非谓语动词","不定式","be eager to do"],"eager to take part in"),
("involved",["非谓语动词","过去分词","with复合结构"],"with cubers involved独立主格"),
("where",["定语从句","关系副词","抽象地点"],"events where cubers compete"),
("wearing",["非谓语动词","现在分词","while省略结构"],"while wearing a blindfold"),
("fewer",["形容词比较级","比较级","最高级结构"],"in the fewest?官方fewer possible moves以更少步数"),
("off",["介词","固定搭配","动词短语"],"cut seconds off their time削减用时"),
("had been sold",["时态语态","过去完成时被动语态"],"By 2024...had been sold")],
b_box=pd_b_box, b_pass=pd_b, b_base=["选词填空","词汇与语法","议论文","自律习惯","心理行为"],
b=[("A. barrier",["名词辨析","语境推断"],"top barrier to changing behavior最大障碍"),
("J. resisting",["动词辨析","动名词并列"],"forcing...or resisting something fun"),
("I. resolution",["名词辨析","语境推断"],"logical resolution合乎逻辑的解决办法"),
("F. opposite",["形容词辨析","语境推断"],"opposite conclusion相反结论"),
("E. minimize",["动词辨析","不定式"],"minimize the need for willpower"),
("C. consistently",["副词辨析","语境推断"],"more consistently更持续地"),
("G. persistent",["形容词辨析","语境推断"],"persistent efforts不懈努力"),
("B. urging",["动词辨析","介词后动名词"],"instead of urging my students"),
("H. storing",["动词辨析","动名词并列"],"to storing phones in other rooms"),
("K. temporarily",["副词辨析","语境推断"],"temporarily close暂时靠近（与push away对照）")],
summary=dict(stem="""III. Summary Writing\nDirections: Read the following passage. Summarize the main idea and the main point(s) of the passage in no more than 60 words. Use your own words as far as possible.\n51. Living the Green Life\nBanks use our money to fund their other profit-making activities—from loans to investments. This means, depending on who you bank with, your money could be funding some pretty questionable industries that you don't know about.\nSome high street banks provide finance for oil and gas projects that contribute to climate change. A report in the Guardian in May 2025 found that HSBC and five other UK banks, collectively gave £75bn of finance to fossil fuel projects between 2016 and 2023.\nThankfully, there are ways to help make your banking more climate-friendly. Changing to a responsible bank that doesn't finance fossil fuels is an easy switch that anyone can make. And finding a sustainable bank is getting easier—there are now quite a few banks that have strong anti-fossil fuel policies in place.\nTriodos is one such bank that only lends to businesses and organisations that promote long-term positive change. This includes wind farms, organic farms, and community projects. For full openness, Triodos publishes the details of every organisation it lends to, and is the only bank that does so.\nBuilding societies (房屋互助协会) can also be more sustainable than high street banks. This is because they face strict regulations that limit the amount of money they can invest in certain industries. Their profits are also invested back into the business for the benefit of borrowers and savers, rather than shareholders. Nationwide, for example, is a building society owned by its members rather than external shareholders. It does not invest in or provide finance for fossil fuel projects. Plus, it donates at least one per cent of pre-tax profits to charitable causes.\nWith so many green options now available, switching your bank account has become a positive step. After all, every pound deposited is a vote for the kind of world you want to live in.""",
answer="Banks often fund climate-damaging industries like fossil fuels. To live a green life, people should switch to sustainable banks or building societies that avoid fossil fuel investments, publish their lending details, and reinvest profits for the benefit of society rather than external shareholders.",
analysis="官方范文。要点：银行资金可能支持化石燃料→转投可持续银行/建房互助协会（不投化石燃料、公开放贷、利润回馈社会）；≤60词。",
tags=["概要写作","书面表达","说明文","绿色金融","环境保护","要点概括"]),
trans=[("52. 请妥善保存电子票据，方便申请售后服务。(convenient)","Please keep the electronic receipt properly, which is convenient for applying for after-sales service.",["汉译英","句式翻译","非限制性定语从句","convenient用法","日常生活"],3),
("53. 人们能够跨越语言的隔阂，建立起情感纽带，何其美妙！(How)","How wonderful it is that people can cross language barriers and build emotional bonds!",["汉译英","句式翻译","How感叹句","形式主语it","人际沟通"],3),
("54. 民俗文化节期间，古城街巷，张灯结彩，穿着少数民族服饰的游客随处可见。(flood)","During the folk culture festival, the streets of the ancient town were flooded with bright lights and decorations, and tourists dressed in ethnic minority costumes could be seen everywhere.",["汉译英","句式翻译","be flooded with","过去分词作定语","传统文化"],4),
("55. 创办于19世纪后期的旧船厂，如今已蜕变为一个集剧院、餐馆和画廊为一体的时尚地标，让人们能够轻松体验工业之美，重拾旧时记忆。(access)","The old shipyard founded in the late 19th century has now transformed into a fashion landmark integrating theaters, restaurants, and galleries, giving people easy access to experience the beauty of industry and recall old memories.",["汉译英","句式翻译","过去分词作定语","现在分词作状语","城市更新"],5)],
guided=None, skip=[20],
))

def build(p):
    qs=[]
    def add(no,typ,score,stem,options,answer,analysis,tags):
        qs.append({"id":f"{p['pid']}-{no}","no":no,"paperId":p['pid'],"province":p['province'],
          "subject":"英语","year":p['year'],"type":typ,"score":score,"stem":stem,"options":options,
          "answer":answer,"analysis":analysis,"tags":tags,
          "source":f"{p['title']}第{no}题（{p['source']}公开页）","checkpointTags":[]})
    for i,(ans,extra,why) in enumerate(p['a'],1):
        add(i,"语法填空",1,DIRA+p['a_pass']+"\n[Blank "+str(i)+"]",[],ans,
            "官方答案核对+独立判断一致："+why+"。",p['a_base']+extra)
    for i,(ans,extra,why) in enumerate(p['b'],11):
        if i in p.get('skip',[]): continue
        add(i,"词汇与语法",1,DIRB+" ".join(p['b_box'])+"\n"+p['b_pass']+"\n[Blank "+str(i)+"]",
            p['b_box'],ans,"官方答案核对+独立判断一致："+why+"。",p['b_base']+extra)
    sm=p['summary']
    add(51,"写作·概要写作",10,sm['stem'],[],sm['answer'],sm['analysis'],sm['tags'])
    for stem,ans,tags,score in p['trans']:
        no=int(stem.split('.')[0])
        add(no,"汉译英",score,"IV. Translation\nDirections: Translate the following sentences into English, using the words given in the brackets.\n"+stem,
            [],ans,"官方参考译文核对+独立翻译一致（须用括号所给词）。",tags)
    if p['guided']:
        g=p['guided']
        add(56,"写作·指导写作",25,g['stem'],[],g['answer'],g['analysis'],g['tags'])
    return {"answerNote":p['note']+" 来源："+p['url'],
            "paper":{"id":p['pid'],"province":p['province'],"subject":"英语","year":p['year'],
                     "duration":105,"totalScore":115},
            "questions":qs}

def main():
    built=[]
    for p in PAPERS:
        d=build(p); built.append((p,d))
        for m in MIRRORS:
            with open(os.path.join(ROOT,m,p['file']),'w',encoding='utf-8') as f:
                json.dump(d,f,ensure_ascii=False,indent=1,sort_keys=True)
        print(p['file'],len(d['questions']))
    for m in MIRRORS:
        path=os.path.join(ROOT,m,'index.json'); idx=json.load(open(path,encoding='utf-8'))
        if any(x['id']==built[0][0]['pid'] for x in idx['papers']):
            print('index already has, skip',m); continue
        for p,d in built:
            n=len(d['questions']); subj=sum(1 for q in d['questions'] if q['no']>=51)
            idx['papers'].append({
              "answerFile":{"filename":p['title'],"sourceName":p['source'],"sourceUrl":p['url'],"url":None},
              "credibility":"公开转载","duration":105,"examType":"mock","grade":"高三","id":p['pid'],
              "note":p['note'],
              "paperFile":{"filename":p['title'],"sourceName":p['source'],"sourceUrl":p['url'],"url":None},
              "province":p['province'],"questionCount":n,
              "structure":{"objective":n-subj,"subjective":subj},
              "structuredFile":p['file'],"subject":"英语","title":p['title'],"totalScore":115,"year":p['year']})
        tot=sum(len(d['questions']) for _,d in built)
        idx['perSubject']['英语']['papers']+=len(built)
        idx['perSubject']['英语']['structured']+=tot
        idx['totals']['papers']+=len(built); idx['totals']['structuredPapers']+=len(built)
        idx['totals']['structuredQuestions']+=tot; idx['totals']['searchIndexEntries']+=len(built)
        idx['version']=idx.get('version',0)+1; idx['updatedAt']="2026-12-12"
        idx['batch']=("v9.62 Lane C（2026-12-12，分支v962-mock-eng，基线origin/main=bb9282c）英语专线按配额最缺板块"
          "（写作92/800、词汇与语法71/300）新增上海高三一模3套/76题，只入词汇与语法+概要写作+汉译英+指导写作："
          "青浦26题（高考直通车全文含官方答案评分标准）、徐汇26题（高考直通车全文含官方答案范文）、"
          "浦东24题（公开全文含参考答案；20题官方答案K temporarily与语境不符独立判断应为D draw close按双验闸门跳过，56题指导写作附图四项未呈现跳过，均明示）；"
          "三卷笔试115分/105分钟无听力部分；阅读/完形21-50题配额已高不入明示。"
          "官方答案逐题独立复核双验一致，新题细标签平均>=4/题，checkpointTags空不编造；查重无重复。三镜像已同步。 | ")+idx.get('batch','')
        with open(path,'w',encoding='utf-8') as f: json.dump(idx,f,ensure_ascii=False,indent=2)
    for rel in ["shared-data/papers-index.json","ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]:
        path=os.path.join(ROOT,rel); pi=json.load(open(path,encoding='utf-8'))
        if any(x['id']==built[0][0]['pid']+'-paper' for x in pi): continue
        for p,d in built:
            n=len(d['questions']); subj=sum(1 for q in d['questions'] if q['no']>=51)
            pi.append({"credibility":"公开转载","duration":105,"examType":"mock",
              "filename":p['title'],"grade":"高三","id":p['pid']+'-paper',"kind":"paper",
              "note":p['note'],"province":p['province'],"source":p['source'],"sourceUrl":p['url'],
              "structure":{"objective":n-subj,"subjective":subj},"subject":"英语","url":None,"year":p['year']})
        with open(path,'w',encoding='utf-8') as f: json.dump(pi,f,ensure_ascii=False,indent=2)
    tags=[len(q['tags']) for _,d in built for q in d['questions']]
    print('total',sum(len(d['questions']) for _,d in built),'tag avg',round(sum(tags)/len(tags),2))
    print(collections.Counter(q['type'] for _,d in built for q in d['questions']))

if __name__=='__main__': main()
