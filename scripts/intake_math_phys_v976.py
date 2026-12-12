# -*- coding: utf-8 -*-
"""v9.76 Lane C 数学+物理模拟入库 6套, 基线e05bd79(v9.75,547套/8769题).
优先缺口: 数学必修一第五章三角(115/359最缺)3套; 物理第十二章闭合电路
(50/272)、选必二第一章磁场(32/182)、选必一第二章简谐(60/195)各1套.
来源只许公开免费网页公开预览, 不付费不绕登录不登录小红书/抖音.
双验: 逐题独立复算与原答案对照一致才入库; 维基教科书无原答案例题
自制参考答案并明示, 其例18原解答把cos2x公式误写为sin2x、答案符号
错误, 双验不一致跳过明示. 公式/选项缺失、图拓扑不明题跳过, 绝不编造.
数学禁词与向量间乘号0命中; 图依赖题带SVG(虚线/字母齐全).
三镜像同步, index/papers-index更新. 不合main不发包, 不动18道三电荷与v8.3."""
import json, os, glob, hashlib, re, collections
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MIRRORS = ["shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
           "android/app/src/main/assets/mock-papers"]
PAPERS_INDEX = ["shared-data/papers-index.json", "ios/StudyBot/Resources/papers-index.json",
                "android/app/src/main/assets/papers-index.json"]

def svg(body, vb="0 0 360 220"):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" font-family="sans-serif" '
            'font-size="14" fill="none" stroke="#222" stroke-width="1.6">%s</svg>' % (vb, body))
# 简谐: 水平弹簧振子 A-O-B
SHM1 = svg('<rect x="28" y="60" width="10" height="90" fill="#d6dbdf"/>'
 '<path d="M38 105 l14 -16 l14 32 l14 -32 l14 32 l14 -16" stroke="#2471a3"/>'
 '<rect x="108" y="88" width="34" height="34" fill="#f5cba7"/><line x1="38" y1="105" x2="330" y2="105" stroke-dasharray="5 4"/>'
 '<line x1="70" y1="150" x2="70" y2="180"/><line x1="125" y1="150" x2="125" y2="180"/><line x1="180" y1="150" x2="180" y2="180"/>'
 '<g fill="#222" stroke="none"><text x="62" y="198">A</text><text x="118" y="198">O</text><text x="173" y="198">B</text>'
 '<text x="105" y="80">小球</text><text x="200" y="100">光滑细杆</text><text x="40" y="50">轻弹簧</text></g>')
# 简谐: B-O-C, D在B外侧
SHM2 = svg('<rect x="20" y="60" width="10" height="90" fill="#d6dbdf"/>'
 '<path d="M30 105 l13 -16 l13 32 l13 -32 l13 32 l13 -16" stroke="#2471a3"/>'
 '<rect x="95" y="88" width="34" height="34" fill="#f5cba7"/><line x1="30" y1="105" x2="340" y2="105" stroke-dasharray="5 4"/>'
 '<g stroke="#c0392b"><line x1="60" y1="150" x2="60" y2="180"/><line x1="112" y1="150" x2="112" y2="180"/>'
 '<line x1="190" y1="150" x2="190" y2="180"/><line x1="268" y1="150" x2="268" y2="180"/></g>'
 '<g fill="#222" stroke="none"><text x="53" y="198">D</text><text x="105" y="198">B</text><text x="183" y="198">O</text>'
 '<text x="261" y="198">C</text><text x="150" y="80">平衡位置O，B、C为最大位移处</text></g>')
# 磁场1 两粒子轨迹 A左偏小半径 B右偏大半径
MAG1 = svg('<g fill="#2471a3" stroke="none"><circle cx="60" cy="40" r="3"/><circle cx="150" cy="40" r="3"/>'
 '<circle cx="240" cy="40" r="3"/><circle cx="60" cy="120" r="3"/><circle cx="300" cy="120" r="3"/></g>'
 '<path d="M180 195 V120 A55 55 0 0 0 125 65" stroke="#c0392b" stroke-width="2.2"/>'
 '<path d="M180 195 V120 A110 110 0 0 1 290 10" stroke="#2471a3" stroke-width="2.2"/>'
 '<path d="M180 195 l-6 -14 M180 195 l6 -14" stroke="#222"/>'
 '<g fill="#222" stroke="none"><text x="168" y="212">入射点 v0向上</text><text x="95" y="60">A(r1)</text>'
 '<text x="292" y="30">B(r2=2r1)</text><text x="30" y="25">匀强磁场</text></g>')
# 磁场2 挡板MN上方矩形磁场 O点光电子
MAG2 = svg('<rect x="70" y="35" width="230" height="140" stroke-dasharray="6 4"/>'
 '<line x1="40" y1="175" x2="330" y2="175" stroke-width="3"/>'
 '<path d="M110 175 A45 45 0 0 1 200 175" stroke="#c0392b"/><path d="M110 175 A70 70 0 0 1 250 105" stroke="#2471a3"/>'
 '<circle cx="110" cy="175" r="4" fill="#c0392b"/>'
 '<g fill="#222" stroke="none"><text x="42" y="195">M</text><text x="318" y="195">N</text><text x="102" y="165">O(钠)</text>'
 '<text x="120" y="55">矩形匀强磁场 B垂直纸面向外</text><text x="210" y="195">挡板MN</text></g>')
# 磁场3 x轴上方磁场 阴影区 M N
MAG3 = svg('<line x1="40" y1="180" x2="340" y2="180"/><path d="M332 174 l10 6 l-10 6"/>'
 '<line x1="90" y1="205" x2="90" y2="25"/><path d="M84 35 l6 -10 l6 10"/>'
 '<path d="M90 180 A95 95 0 0 1 280 180 A95 95 0 0 0 90 180" fill="#aed6f1" fill-opacity="0.55"/>'
 '<g fill="#2471a3" stroke="none"><text x="150" y="60">x</text><text x="230" y="60">x</text><text x="150" y="130">x</text></g>'
 '<g fill="#222" stroke="none"><text x="72" y="200">O</text><text x="78" y="95">M</text><text x="282" y="200">N</text>'
 '<text x="322" y="200">x</text><text x="96" y="40">y</text><text x="150" y="105">粒子能经过的区域</text>'
 '<text x="185" y="212">ON=L，B垂直纸面向里</text></g>')
# 磁场4 平板MN上方P点发射
MAG4 = svg('<line x1="30" y1="180" x2="340" y2="180" stroke-width="3"/>'
 '<circle cx="150" cy="95" r="4" fill="#c0392b"/><line x1="150" y1="95" x2="150" y2="180" stroke-dasharray="5 4"/>'
 '<path d="M150 95 A85 85 0 0 1 235 180" stroke="#2471a3"/><path d="M150 95 A85 85 0 0 0 65 180" stroke="#c0392b"/>'
 '<g fill="#222" stroke="none"><text x="32" y="200">M</text><text x="326" y="200">N</text><text x="142" y="85">P</text>'
 '<text x="156" y="145">d</text><text x="200" y="70">轨迹半径=d</text><text x="120" y="212">绝缘平板MN</text></g>')
# 磁场5 x=a与x=2a间磁场
MAG5 = svg('<rect x="190" y="25" width="90" height="170" fill="#aed6f1" fill-opacity="0.45"/>'
 '<line x1="35" y1="110" x2="345" y2="110"/><path d="M337 104 l10 6 l-10 6"/>'
 '<line x1="80" y1="200" x2="80" y2="25"/><path d="M74 35 l6 -10 l6 10"/>'
 '<path d="M80 110 L190 110 M80 110 L190 47 M80 110 L190 173" stroke-dasharray="5 4"/>'
 '<path d="M190 47 A95 95 0 0 1 280 110" stroke="#c0392b" stroke-width="2.2"/>'
 '<g fill="#222" stroke="none"><text x="68" y="128">O</text><text x="180" y="212">x=a</text><text x="258" y="212">x=2a</text>'
 '<text x="322" y="128">x</text><text x="86" y="40">y</text><text x="196" y="45">B向外，半径2a</text>'
 '<text x="105" y="80">30°</text><text x="105" y="150">30°</text></g>')
# 磁场6 P(0,16cm) x轴上方磁场
MAG6 = svg('<line x1="35" y1="165" x2="345" y2="165"/><path d="M337 159 l10 6 l-10 6"/>'
 '<line x1="140" y1="205" x2="140" y2="20"/><path d="M134 30 l6 -10 l6 10"/>'
 '<circle cx="140" cy="55" r="4" fill="#c0392b"/>'
 '<path d="M140 55 A62 62 0 0 1 215 165" stroke="#2471a3"/><path d="M140 55 A62 62 0 0 0 92 165" stroke="#c0392b"/>'
 '<g fill="#2471a3" stroke="none"><text x="200" y="60">.</text><text x="260" y="60">.</text><text x="70" y="60">.</text></g>'
 '<g fill="#222" stroke="none"><text x="146" y="50">P(0,16 cm)</text><text x="128" y="185">O</text>'
 '<text x="322" y="185">x</text><text x="146" y="35">y</text><text x="78" y="185">-8 cm</text><text x="205" y="185">12 cm</text>'
 '<text x="215" y="105">B=0.2 T向外</text></g>')
# 闭合电路 人大附: R1干路, R0与R2并联, V测路端, A测R2支路
CIR1 = svg('<path d="M40 185 H40 45 H110"/><rect x="110" y="33" width="55" height="24"/>'
 '<path d="M165 45 H300 V85"/><rect x="272" y="85" width="55" height="24" transform="rotate(90 300 97)"/>'
 '<path d="M300 125 V185 H40"/><path d="M225 45 V70"/><rect x="197" y="70" width="55" height="24" transform="rotate(90 225 82)"/>'
 '<path d="M225 110 V135"/><circle cx="225" cy="152" r="14"/><path d="M225 166 V185"/>'
 '<circle cx="140" cy="105" r="15"/><path d="M110 45 V90 M165 45 V90 M110 90 H125 M155 90 H165"/>'
 '<g fill="#222" stroke="none"><text x="122" y="50">R1</text><text x="308" y="102">R0</text><text x="232" y="88">R2</text>'
 '<text x="219" y="158">A</text><text x="134" y="111">V</text><text x="18" y="198">E,r</text>'
 '<text x="255" y="205">R0滑片向下滑动</text></g>')
# 闭合电路 内外功率-电流曲线 C1内 C2外
CIR2 = svg('<line x1="55" y1="190" x2="340" y2="190"/><path d="M332 184 l10 6 l-10 6"/>'
 '<line x1="55" y1="205" x2="55" y2="25"/><path d="M49 35 l6 -10 l6 10"/>'
 '<path d="M55 190 Q150 175 235 60" stroke="#c0392b" stroke-width="2.2"/>'
 '<path d="M55 190 Q140 95 195 105 T300 190" stroke="#2471a3" stroke-width="2.2"/>'
 '<line x1="195" y1="105" x2="195" y2="190" stroke-dasharray="5 4"/><line x1="55" y1="105" x2="195" y2="105" stroke-dasharray="5 4"/>'
 '<g fill="#222" stroke="none"><text x="238" y="55">C1</text><text x="150" y="88">C2</text><text x="188" y="208">2</text>'
 '<text x="295" y="208">4</text><text x="30" y="110">4</text><text x="318" y="208">I/A</text><text x="58" y="40">P/W</text>'
 '<text x="200" y="98">输出功率最大值4 W</text></g>')
# 闭合电路 U-I 直线A电源 直线B电阻 交点(2,2)
CIR3 = svg('<line x1="55" y1="190" x2="340" y2="190"/><path d="M332 184 l10 6 l-10 6"/>'
 '<line x1="55" y1="205" x2="55" y2="25"/><path d="M49 35 l6 -10 l6 10"/>'
 '<line x1="55" y1="55" x2="300" y2="190" stroke="#c0392b" stroke-width="2.2"/>'
 '<line x1="55" y1="190" x2="235" y2="40" stroke="#2471a3" stroke-width="2.2"/>'
 '<circle cx="155" cy="112" r="4" fill="#222"/>'
 '<line x1="155" y1="112" x2="155" y2="190" stroke-dasharray="5 4"/><line x1="55" y1="112" x2="155" y2="112" stroke-dasharray="5 4"/>'
 '<g fill="#222" stroke="none"><text x="285" y="182">A(电源)</text><text x="238" y="45">B(电阻R)</text>'
 '<text x="28" y="60">3</text><text x="28" y="116">2</text><text x="148" y="208">2</text>'
 '<text x="318" y="208">I/A</text><text x="58" y="40">U/V</text><text x="162" y="105">交点(2,2)</text></g>')
# 电动机电路
CIR4 = svg('<path d="M50 180 H50 50 H150"/><circle cx="185" cy="50" r="24"/><path d="M209 50 H310 V180 H50"/>'
 '<g fill="#222" stroke="none"><text x="178" y="57">M</text><text x="120" y="42">电动机</text>'
 '<text x="18" y="195">E,r</text><text x="215" y="95">额定电压U，额定电流I</text><text x="215" y="118">线圈电阻RM</text></g>')
# 弹性导体电路 R与弹性导体串联 V测弹性导体
CIR5 = svg('<path d="M40 180 H40 45 H105"/><rect x="105" y="33" width="55" height="24"/>'
 '<path d="M160 45 H215"/><rect x="215" y="33" width="60" height="24"/><path d="M275 45 H320 V180 H40"/>'
 '<circle cx="245" cy="105" r="15"/><path d="M215 45 V90 M275 45 V90 M215 90 H230 M260 90 H275"/>'
 '<path d="M245 57 V78 M232 78 H258 L245 95 Z" fill="#d6dbdf"/>'
 '<g fill="#222" stroke="none"><text x="122" y="50">R</text><text x="205" y="28">弹性导体a-b</text>'
 '<text x="239" y="111">V</text><text x="18" y="195">E,r</text><text x="252" y="88">重物</text></g>')
# 磁敏电阻小车
CIR6 = svg('<rect x="45" y="120" width="250" height="55"/><circle cx="95" cy="190" r="14"/><circle cx="245" cy="190" r="14"/>'
 '<rect x="150" y="132" width="42" height="32" fill="#f5cba7"/>'
 '<path d="M70 148 l12 -10 l12 20 l12 -20 l12 20 l12 -10 M192 148 l12 -10 l12 20 l12 -20 l12 20 l12 -10" stroke="#2471a3"/>'
 '<rect x="52" y="132" width="16" height="32"/><path d="M60 120 V70 H150"/><circle cx="175" cy="70" r="14"/>'
 '<path d="M189 70 H270 V120"/><g fill="#222" stroke="none"><text x="158" y="153">磁铁</text>'
 '<text x="48" y="128">R</text><text x="169" y="76">A</text><text x="230" y="62">V测R两端电压</text>'
 '<text x="120" y="212">小车（两弹簧固定磁铁）</text></g>')

def Q(no, typ, score, stem, options, answer, analysis, tags, ck, source, figure=None):
    q = {"no": no, "type": typ, "score": score, "stem": stem, "options": options,
         "answer": answer, "analysis": analysis, "tags": tags, "checkpointTags": ck, "source": source}
    if figure: q["figure"] = figure
    return q

PAPERS = []
def paper(file, title, grade, url, src, province, year, duration, total, subject, note, questions, pid):
    for q in questions:
        q.update({"id": pid.upper() + "-%02d" % q["no"],
                  "paperId": pid, "province": province + "（专项练习）", "subject": subject, "year": year})
    PAPERS.append({"file": file, "title": title, "grade": grade, "url": url, "src": src,
        "province": province, "year": year, "duration": duration, "total": total, "subject": subject,
        "note": note, "data": {"answerNote": note,
            "paper": {"duration": duration, "id": pid, "province": province + "（专项练习）",
                      "subject": subject, "totalScore": total, "year": year},
            "questions": questions}})

# ---- 数学1 三角函数图像平移与伸缩 (必修一第五章, 最缺) ----
S1 = "夜雨聆风学习网公开预览《重难点专题16三角函数的图像与性质八大题型汇总（解析版）》题型1 https://www.yeyulingfeng.com/wendang/91592706.html"
T1 = ["必修第一册·第五章 三角函数", "函数 y=Asin(ωx+φ) 与三角函数的应用"]
CK1 = ["三角函数的图像变换（平移与伸缩的两种路径）", "y=Asin(ωx+φ) 中 A、ω、φ 的物理与图像意义"]
paper("2026-trig-shift-math.json", "数学专项·三角函数图像平移与伸缩（必修一第五章）", "高一",
 "https://www.yeyulingfeng.com/wendang/91592706.html", "公开网页", "全国", 2026, 40, 50, "数学",
 "公开免费源专项(补必修一第五章115/359,全科最缺):公开预览前10页题型1共6题,逐题独立复算与原答案一致入库;"
 "预览外48页未刊部分不编造。总分50、时长40分钟为专项推定明示。来源:" + S1,
 [Q(1,"单选",8,"要得到函数f(x)=sin(2x+π/3)的图象,可以将函数g(x)=sin(2x+π/12)的图象（　）",
   ["A. 向左平移π/4个单位","B. 向左平移π/8个单位","C. 向右平移π/4个单位","D. 向右平移π/8个单位"],"B",
   "f(x)=sin(2x+π/3)=sin[2(x+π/8)+π/12],故将g(x)图象向左平移π/8个单位得到f(x)。选B,与原答案一致。",
   T1+["图像平移","相位变换","单选题","考点匹配"],CK1,S1+" 例题1"),
  Q(2,"单选",8,"把函数y=f(x)图象上所有点的横坐标伸长到原来的2倍,纵坐标不变,再把所得曲线向右平移π/6个单位长度,得到函数y=cos(x+π/4)的图象,则f(x)=（　）",
   ["A. cos(2x-5π/12)","B. cos(x/2+5π/12)","C. cos(2x+5π/12)","D. cos(x/2-5π/12)"],"C",
   "逆变换:将y=cos(x+π/4)先向左平移π/6得y=cos(x+5π/12),再横坐标缩短为原来的1/2得f(x)=cos(2x+5π/12)。选C,与原答案一致。",
   T1+["逆向变换","伸缩变换","单选题","考点匹配"],CK1,S1+" 变式1-1第1题"),
  Q(3,"单选",8,"将函数y=sin(2x+π/3)图像上各点的横坐标缩短到原来的2/3,纵坐标不变,再将图像向右平移π/6个单位长度,得到函数y=f(x)的图像,以下方程是函数y=f(x)图像的对称轴方程的是（　）",
   ["A. x=-π/3","B. x=-2π/9","C. x=2π/9","D. x=π/3"],"C",
   "横坐标缩短到原来的2/3得y=sin(3x+π/3),右移π/6得f(x)=sin(3x-π/6)。对称轴满足3x-π/6=kπ+π/2,即x=kπ/3+2π/9,k=0时x=2π/9。选C,与原答案一致。",
   T1+["对称轴","伸缩变换","单选题","考点匹配"],
   CK1+["正弦、余弦函数的单调性与最值"],S1+" 变式1-1第2题"),
  Q(4,"多选",10,"(多选)已知函数f(x)=sin(x+φ)(0<φ<2π),g(x)=sin(ωx+π/3)(ω>0),若把f(x)的图象上每个点的横坐标缩短为原来的1/2倍后,再将图象向右平移π/6个单位,可以得到g(x),则下列说法正确的是（　）",
   ["A. φ=2π/3","B. g(x)的周期为π","C. g(x)的一个单调递增区间为(7π/12,7π/6)","D. g(x)=1/2在区间(a,b)上有5个不同的解,则b-a的取值范围为(2π,3π]"],"ABD",
   "变换后得y=sin(2x-π/3+φ),与g(x)比较得ω=2、φ=2π/3,A、B正确;g(x)=sin(2x+π/3),x∈(7π/12,7π/6)时2x+π/3∈(3π/2,8π/3),不单调,C错误;5个解要求区间长度大于2个周期、至多3个周期,D正确。选ABD,与原答案一致。",
   T1+["周期","单调区间","方程解的个数","多选题"],
   CK1+["正弦、余弦函数的周期性与奇偶性","正弦、余弦函数的单调性与最值"],S1+" 变式1-1第3题"),
  Q(5,"单选",8,"将函数g(x)=sinωx(ω>0)的图象向左平移φ/ω(0<φ<π)个单位长度得到函数f(x)的图象,f(0)=1/2,f'(x)为f(x)的导函数,且f'(0)<0,若当x∈[0,π]时,f(x)的取值范围为[-1,1/2],则ω的取值范围为（　）",
   ["A. 2/3≤ω<1","B. 2/3≤ω≤1","C. 2/3≤ω<4/3","D. 2/3≤ω≤4/3"],"D",
   "f(x)=sin(ωx+φ),由f(0)=sinφ=1/2、f'(0)=ωcosφ<0及0<φ<π得φ=5π/6,f(x)=cos(ωx+π/3)。x∈[0,π]时ωx+π/3∈[π/3,πω+π/3],值域为[-1,1/2]要求π≤πω+π/3≤5π/3,解得2/3≤ω≤4/3。选D,与原答案一致。",
   T1+["含参值域","导函数符号","单选题","考点匹配"],
   CK1+["三角函数性质的综合应用（含参）","三角函数的定义域与值域综合"],S1+" 变式1-1第4题"),
  Q(6,"单选",8,"将函数f(x)=cos2x的图象向右平移π/6个单位长度后,再将所得图象上所有点的横坐标缩短为原来的1/ω(ω>1),得到函数g(x)的图象,若g(x)在区间[0,π)内有5个零点,则ω的取值范围是（　）",
   ["A. 23/12≤ω<29/12","B. 23/12<ω≤29/12","C. 29/12≤ω<35/12","D. 29/12<ω≤35/12"],"D",
   "变换得g(x)=cos(2ωx-π/3)。x∈[0,π)时2ωx-π/3∈[-π/3,2ωπ-π/3),有5个零点要求9π/2<2ωπ-π/3≤11π/2,解得29/12<ω≤35/12。选D,与原答案一致。",
   T1+["零点个数","含参范围","单选题","考点匹配"],
   CK1+["三角函数性质的综合应用（含参）"],S1+" 变式1-1第5题")],
 "mock-2026-trig-shift-math")

# ---- 数学2 三角恒等变换 (必修一第五章) ----
S2 = "维基教科书公开页面《高中数学/函数与三角/三角恒等变换》https://zh.wikibooks.org/wiki/高中数学/函数与三角/三角恒等变换"
T2 = ["必修第一册·第五章 三角函数", "三角恒等变换"]
CK2 = ["两角和与差的正弦、余弦、正切公式", "二倍角公式及其变形"]
paper("2026-trig-identity2-math.json", "数学专项·三角恒等变换（必修一第五章）", "高一",
 "https://zh.wikibooks.org/wiki/%E9%AB%98%E4%B8%AD%E6%95%B0%E5%AD%A6/%E5%87%BD%E6%95%B0%E4%B8%8E%E4%B8%89%E8%A7%92/%E4%B8%89%E8%A7%92%E6%81%92%E7%AD%89%E5%8F%98%E6%8D%A2",
 "公开网页", "全国", 2026, 45, 60, "数学",
 "公开免费源专项(补必修一第五章115/359):维基教科书例题7题,原页多无答案,参考答案为独立复算自制并明示;"
 "原页例18解答误用公式、答案符号错误,双验不一致跳过;根式/分数在原页渲染中脱落处按可解性唯一复原并在解析中明示,无法唯一复原者未收。"
 "总分60、时长45分钟为专项推定明示。来源:" + S2,
 [Q(1,"填空",8,"已知A>0,b为实数,且2cos²x+sin2x=Asin(ωx+φ)+b对一切实数x成立(其中ω>0),则A=________,b=________。",
   [],"A=√2,b=1(φ可取π/4,ω=2)",
   "2cos²x+sin2x=1+cos2x+sin2x=1+√2sin(2x+π/4),比较系数得A=√2,b=1。(自制参考答案;原页根号渲染脱落,按辅助角公式复原)",
   T2+["辅助角公式","降幂公式","填空题","考点匹配"],
   CK2+["半角与辅助角公式（a sin x + b cos x 的化简）"],S2+" 辅助角相关例题2"),
  Q(2,"解答",10,"求函数y=(1/2)sin2x+sin²x(x为实数)的值域。",
   [],"[-1/2,3/2]",
   "y=(1/2)sin2x+(1-cos2x)/2=sin(2x-π/4)+1/2,由-1≤sin(2x-π/4)≤1得值域为[-1/2,3/2]。(自制参考答案,与原页解答一致)",
   T2+["辅助角公式","值域","解答题"],
   CK2+["半角与辅助角公式（a sin x + b cos x 的化简）","三角函数的定义域与值域综合"],S2+" 辅助角相关例题3"),
  Q(3,"解答",10,"求函数y=sin(x-π/6)cosx的最大值。",
   [],"3/4",
   "y=(sinx·√3/2-cosx·1/2)cosx=(√3/4)sin2x-(1/4)cos2x-1/4=(1/2)sin(2x-π/6)+1/4≤3/4,最大值3/4。(自制参考答案,与原页解答一致)",
   T2+["积化和差意识","最大值","解答题"],
   CK2+["半角与辅助角公式（a sin x + b cos x 的化简）"],S2+" 辅助角相关例题4"),
  Q(4,"填空",8,"已知x∈(-π/2,0),cosx=4/5,则tan2x的值为________。",
   [],"-24/7",
   "由x∈(-π/2,0)得sinx=-3/5,tanx=-3/4,tan2x=2tanx/(1-tan²x)=(-3/2)/(7/16)=-24/7。(自制参考答案)",
   T2+["同角关系","正切二倍角","填空题","考点匹配"],
   CK2+["已知一个三角函数值求其他值"],S2+" 二倍角相关例题13"),
  Q(5,"填空",8,"已知tanx=2,则tan(x-π/4)+tan2x的值为________。",
   [],"-1",
   "tan(x-π/4)=(tanx-1)/(1+tanx)=1/3,tan2x=2tanx/(1-tan²x)=4/(1-4)=-4/3,和为-1。(自制参考答案)",
   T2+["两角差正切","正切二倍角","填空题","考点匹配"],CK2,S2+" 二倍角相关例题14"),
  Q(6,"解答",12,"已知x∈(π/2,π),sinx=4/5。(1)求tan2x的值;(2)求cos(2x-π/4)的值。",
   [],"(1)24/7;(2)-31√2/50",
   "cosx=-3/5,tanx=-4/3。(1)tan2x=2tanx/(1-tan²x)=(-8/3)/(-7/9)=24/7。(2)cos2x=cos²x-sin²x=-7/25,sin2x=2sinxcosx=-24/25,cos(2x-π/4)=cos2x·√2/2+sin2x·√2/2=-31√2/50。(自制参考答案)",
   T2+["给值求值","两角差余弦","解答题"],
   CK2+["给值求值（角的配凑）"],S2+" 二倍角相关例题16"),
  Q(7,"解答",12,"已知A,B∈(0,π/2),sinA=1/7,cos(A+B)=3/5。(1)求sin(2A-π/2)的值;(2)求cosB的值。",
   [],"(1)-47/49;(2)(12√3+4)/35",
   "(1)sin(2A-π/2)=-cos2A=-(1-2sin²A)=-(1-2/49)=-47/49。(2)A+B∈(0,π)且cos(A+B)=3/5>0,故sin(A+B)=4/5;cosA=4√3/7。cosB=cos[(A+B)-A]=cos(A+B)cosA+sin(A+B)sinA=(3/5)(4√3/7)+(4/5)(1/7)=(12√3+4)/35。(自制参考答案)",
   T2+["角的配凑","诱导公式","解答题"],
   CK2+["给值求值（角的配凑）","用诱导公式化简求值"],S2+" 二倍角相关例题12")],
 "mock-2026-trig-identity2-math")

# ---- 数学3 三角函数图像与性质 (必修一第五章) ----
S3 = "通通好课公开PDF《第18练 三角函数的图象与性质》体验高考部分 https://cdn.att.tthaoke.com/testpaper/release/9/9deea079d75714da140c4fd9c4de6e12/第18练三角函数的图象与性质.pdf"
T3 = ["必修第一册·第五章 三角函数", "三角函数的图像与性质"]
CK3 = ["正弦、余弦函数的单调性与最值", "正弦、余弦函数的周期性与奇偶性"]
paper("2026-trig-property-math.json", "数学专项·三角函数的图像与性质（必修一第五章）", "高一",
 "https://cdn.att.tthaoke.com/testpaper/release/9/9deea079d75714da140c4fd9c4de6e12/%E7%AC%AC18%E7%BB%83%E4%B8%89%E8%A7%92%E5%87%BD%E6%95%B0%E7%9A%84%E5%9B%BE%E8%B1%A1%E4%B8%8E%E6%80%A7%E8%B4%A8.pdf",
 "公开网页", "全国", 2026, 40, 50, "数学",
 "公开免费源专项(补必修一第五章115/359):公开PDF体验高考5题(2015-2016年高考题,非近十年真题库内卷),逐题独立复算与原答案一致入库;"
 "后续图象识别题依赖原图拓扑未收。总分50、时长40分钟为专项推定明示。来源:" + S3,
 [Q(1,"单选",8,"(2015·湖南)将函数f(x)=sin2x的图象向右平移φ(0<φ<π/2)个单位后得到函数g(x)的图象,若对满足|f(x1)-g(x2)|=2的x1,x2,有|x1-x2|的最小值为π/3,则φ等于（　）",
   ["A. 5π/12","B. π/3","C. π/4","D. π/6"],"D",
   "g(x)=sin(2x-2φ)。|f(x1)-g(x2)|=2要求两函数值一为1一为-1,由此得|x1-x2|最小值为π/2-φ,令其等于π/3得φ=π/6。选D,与原答案一致。",
   T3+["图像平移","最值点距离","单选题","考点匹配"],
   CK3+["三角函数的图像变换（平移与伸缩的两种路径）"],S3+" 体验高考第1题"),
  Q(2,"单选",8,"(2016·四川)为了得到函数y=sin(2x-π/3)的图象,只需把函数y=sin2x的图象上所有的点（　）",
   ["A. 向左平行移动π/3个单位长度","B. 向右平行移动π/3个单位长度","C. 向左平行移动π/6个单位长度","D. 向右平行移动π/6个单位长度"],"D",
   "y=sin(2x-π/3)=sin[2(x-π/6)],故向右平移π/6个单位。选D,与原答案一致。",
   T3+["图像平移","单选题","考点匹配"],
   CK3+["三角函数的图像变换（平移与伸缩的两种路径）"],S3+" 体验高考第2题"),
  Q(3,"单选",8,"(2016·课标全国乙)已知函数f(x)=sin(ωx+φ)(ω>0,|φ|≤π/2),x=-π/4为f(x)的零点,x=π/4为y=f(x)图象的对称轴,且f(x)在(π/18,5π/36)上单调,则ω的最大值为（　）",
   ["A. 11","B. 9","C. 7","D. 5"],"B",
   "零点到相邻对称轴距离为四分之一周期的奇数倍:π/2=(4k+1)T/4,得ω=4k+1(k为自然数)。单调区间长度π/12≤T/2=π/ω,得ω≤12,故ω最大值为9。选B,与原答案一致。",
   T3+["零点与对称轴","含参单调","单选题","考点匹配"],
   CK3+["三角函数性质的综合应用（含参）"],S3+" 体验高考第3题"),
  Q(4,"填空",10,"(2015·浙江)函数f(x)=sin²x+sinxcosx+1的最小正周期是________,单调递减区间是________。",
   [],"π;[3π/8+kπ,7π/8+kπ](k为整数)",
   "f(x)=(1-cos2x)/2+(1/2)sin2x+1=(√2/2)sin(2x-π/4)+3/2,最小正周期T=π。由π/2+2kπ≤2x-π/4≤3π/2+2kπ解得单调递减区间为[3π/8+kπ,7π/8+kπ]。与原答案一致。",
   T3+["降幂化简","单调区间","填空题","考点匹配"],
   CK3+["半角与辅助角公式（a sin x + b cos x 的化简）"],S3+" 体验高考第4题"),
  Q(5,"解答",16,"(2016·天津)已知函数f(x)=4tanx·sin(π/2-x)·cos(x-π/3)-√3。(1)求f(x)的定义域与最小正周期;(2)讨论f(x)在区间[-π/4,π/4]上的单调性。",
   [],"(1)定义域为{x|x≠π/2+kπ,k为整数},最小正周期为π;(2)在[-π/4,-π/12]上单调递减,在[-π/12,π/4]上单调递增",
   "(1)由tanx有意义得定义域为{x|x≠π/2+kπ}。f(x)=4sinx·cos(x-π/3)-√3=2sinxcosx+2√3sin²x-√3=sin2x-√3cos2x=2sin(2x-π/3),最小正周期T=π。(2)令-π/2+2kπ≤2x-π/3≤π/2+2kπ得递增区间[-π/12+kπ,5π/12+kπ],与[-π/4,π/4]求交得f(x)在[-π/12,π/4]上单调递增,在[-π/4,-π/12]上单调递减。与原答案一致。",
   T3+["定义域","化简求周期","区间单调性","解答题"],
   CK3+["正切函数的图像与性质","三角函数的定义域与值域综合"],S3+" 体验高考第5题")],
 "mock-2026-trig-property-math")

# ---- 物理1 简谐运动的描述与能量 (选必一第二章) ----
S4 = "21世纪教育网公开预览《2.1 第2课时 描述简谐运动的物理量及简谐运动的能量 导学案（含解析）》https://zy.21cnjy.com/26985711"
T4 = ["选择性必修一·第二章 机械振动", "简谐运动的描述"]
CK4 = ["振幅", "周期与频率"]
paper("2026-shm-physics.json", "物理专项·简谐运动的描述与能量（选必一第二章）", "高二",
 "https://zy.21cnjy.com/26985711", "公开网页", "全国", 2026, 40, 50, "物理",
 "公开免费源专项(补选必一第二章60/195):公开预览5题,逐题独立复算与原答案一致入库;"
 "应用题(小球套细杆)与存量mock-xhs5-phys-vibration同题查重跳过;随堂检测第3题选项公式缺失、第4题D选项公式残缺,跳过不编造。总分50、时长40分钟为专项推定明示。来源:" + S4,
 [Q(1,"解答",8,"一理想弹簧振子,O点为它的平衡位置,A、A'点关于O点对称。从振子某一时刻经过O点开始计时,至振子下一次再经过O点的时间为一个周期吗?说明理由。",
   [],"不是",
   "经过一个周期,振子应以相同速度(大小和方向都相同)再次经过O点;下一次经过O点时速度方向与初始相反,经历的时间为半个周期。与原解答一致。",
   T4+["周期概念","全振动","解答题","考点匹配"],CK4+["机械振动与平衡位置"],S4+" 任务1第1问",figure=SHM1),
  Q(2,"解答",8,"一理想弹簧振子,O点为平衡位置。先后将振子拉到A点和B点(A、B为平衡位置两侧不同距离处)由静止释放,两种情况下振子振动的周期相同吗?振子完成一次全振动通过的位移相同吗?路程相同吗?",
   [],"周期相同;位移相同(均为零);路程不相同",
   "弹簧振子周期由系统本身决定,与振幅无关;一次全振动后回到出发点,位移为零;一个周期路程为4倍振幅,振幅不同则路程不同。与原解答一致。",
   T4+["周期与振幅无关","位移与路程","解答题","考点匹配"],CK4+["位移、路程的计算"],S4+" 任务1第2问",figure=SHM1),
  Q(3,"单选",8,"一个做简谐运动的质点,它的振幅是4 cm,频率是2.5 Hz,该质点从平衡位置开始经过2.5 s后,位移的大小和经过的路程分别为（　）",
   ["A. 4 cm,10 cm","B. 4 cm,100 cm","C. 0,24 cm","D. 0,100 cm"],"B",
   "周期T=1/f=0.4 s,2.5 s=6.25T。从平衡位置出发,6.25T末质点在最大位移处,位移大小4 cm;路程为6.25个周期对应25个振幅,即100 cm。选B,与原答案一致。",
   T4+["振幅与路程","周期计算","单选题","考点匹配"],CK4+["位移、路程的计算"],S4+" 应用(振幅与路程)"),
  Q(4,"单选",8,"如图所示,弹簧振子以O为平衡位置,在B、C间做简谐运动,D为B外侧一点,则（　）",
   ["A. 从B→O→C为一次全振动","B. 从O→B→O→C为一次全振动","C. 从C→O→B→O→C为一次全振动","D. 从D→C→O→B→O为一次全振动"],"C",
   "一次全振动路程为4倍振幅且回到出发状态。A路程2倍振幅,B路程3倍振幅,D路程大于3倍小于4倍振幅,均不是全振动;C路程4倍振幅且回到C点,是全振动。选C,与原答案一致。",
   T4+["全振动判定","单选题","考点匹配"],CK4+["机械振动与平衡位置"],S4+" 随堂检测第1题",figure=SHM2),
  Q(5,"解答",10,"用频闪照相的方法拍到的一个水平放置的弹簧振子的振动情况:图1是振子静止在平衡位置的照片,图2是振子被拉伸到左侧距平衡位置20 mm处,放手后向右运动四分之一周期内的频闪照片。已知频闪的频率为10 Hz。(1)求相邻两次闪光的时间间隔t0和弹簧振子振动的周期T0;(2)若振子的质量为20 g,弹簧的劲度系数为50 N/m,则振子的最大加速度是多少?",
   [],"(1)t0=0.1 s,T0=1.2 s;(2)50 m/s²",
   "(1)闪光间隔t0=1/10 s=0.1 s;由频闪照片知振子从最大位移处运动到平衡位置经历0.3 s,为四分之一周期,故T0=1.2 s。(2)振幅A=20 mm=0.02 m,最大回复力F=kA,am=kA/m=50×0.02/0.02 m/s²=50 m/s²。与原答案一致(两问数据为原题分别给定;四分之一周期据原解析复原)。",
   T4+["频闪照相","最大加速度","解答题"],
   CK4+["弹簧振子模型","加速度与位移的关系"],S4+" 随堂检测第2题",figure=SHM1)],
 "mock-2026-shm-physics")

# ---- 物理2 带电粒子在匀强磁场中的运动 (选必二第一章, 最缺) ----
S5 = "格物公开PDF《掌握“语言翻译”求解有界磁场问题（一）直线边界、平行边界》https://ykmfile.geshuinfo.cn/video/七纵物理/掌握“语言翻译”求解有界磁场问题（一）直线边界、平行边界/掌握“语言翻译”求解有界磁场问题（一）直线边界、平行边界.pdf"
T5 = ["选择性必修二·第一章 安培力与洛伦兹力", "带电粒子在匀强磁场中的运动"]
CK5 = ["匀速圆周运动的半径与周期", "带电粒子在有界磁场中的运动"]
paper("2026-magnetic-field-physics.json", "物理专项·带电粒子在匀强磁场中的运动（选必二第一章）", "高二",
 "https://ykmfile.geshuinfo.cn/video/%E4%B8%83%E7%BA%B5%E7%89%A9%E7%90%86/%E6%8E%8C%E6%8F%A1%E2%80%9C%E8%AF%AD%E8%A8%80%E7%BF%BB%E8%AF%91%E2%80%9D%E6%B1%81%E8%A7%A3%E6%9C%89%E7%95%8C%E7%A3%81%E5%9C%BA%E9%97%AE%E9%A2%98%EF%BC%88%E4%B8%80%EF%BC%89%E7%9B%B4%E7%BA%BF%E8%BE%B9%E7%95%8C%E3%80%81%E5%B9%B3%E8%A1%8C%E8%BE%B9%E7%95%8C/%E6%8E%8C%E6%8F%A1%E2%80%9C%E8%AF%AD%E8%A8%80%E7%BF%BB%E8%AF%91%E2%80%9D%E6%B1%81%E8%A7%A3%E6%9C%89%E7%95%8C%E7%A3%81%E5%9C%BA%E9%97%AE%E9%A2%98%EF%BC%88%E4%B8%80%EF%BC%89%E7%9B%B4%E7%BA%BF%E8%BE%B9%E7%95%8C%E3%80%81%E5%B9%B3%E8%A1%8C%E8%BE%B9%E7%95%8C.pdf",
 "公开网页", "全国", 2026, 45, 60, "物理",
 "公开免费源专项(补选必二第一章32/182,物理最缺章之一):公开PDF6题,逐题独立复算与原答案一致入库;"
 "图示按题干与原解析重绘SVG(轨迹/边界/字母齐全)。总分60、时长45分钟为专项推定明示。来源:" + S5,
 [Q(1,"多选",8,"(多选)(2019·广东“六校”第三次联考)一束带电粒子以同一速度v0从同一位置进入匀强磁场,在磁场中它们的轨迹如图所示。若粒子A的轨迹半径为r1,粒子B的轨迹半径为r2,且r2=2r1,粒子A、B的电荷量分别为q1、q2,质量分别为m1、m2。则下列分析正确的是（　）",
   ["A. A带正电、B带负电","B. A带负电、B带正电","C. (q1/m1):(q2/m2)=1:2","D. (q1/m1):(q2/m2)=2:1"],"AD",
   "由图A向左偏、B向右偏,结合左手定则知A带正电、B带负电,A正确。由qvB=mv²/r得r=mv/(qB),荷质比与半径成反比,(q1/m1):(q2/m2)=r2:r1=2:1,D正确。选AD,与原答案一致。",
   T5+["洛伦兹力方向","荷质比","多选题","考点匹配"],
   CK5+["洛伦兹力的方向","半径的确定与几何关系"],S5+" 第1题",figure=MAG1),
  Q(2,"多选",10,"(多选)(2020·山西五地联考)如图所示,在一挡板MN的上方,存在磁感应强度为B的矩形匀强磁场,磁场方向垂直纸面向外。MN边上O点处放置了发生光电效应的极限频率为ν0的金属钠,现用频率为2ν0的光去照射钠,已知电子质量为m、电荷量为e,普朗克常量为h,不计电子的重力和电子间的相互作用,粒子打到挡板上时均被挡板吸收。则没有电子从磁场逸出的矩形磁场的可能的面积为（　）",
   ["A. 8mhν0/(e²B²)","B. 12mhν0/(e²B²)","C. 16mhν0/(e²B²)","D. 24mhν0/(e²B²)"],"BCD",
   "光电子最大初动能为h(2ν0)-hν0=hν0,最大速度vm=√(2hν0/m),最大轨迹半径R=mvm/(eB)=√(2mhν0)/(eB)。无电子逸出的最小矩形面积S=(3R)(2R)=6R²=12mhν0/(e²B²),面积不小于此值均可,故B、C、D正确。选BCD,与原答案一致。",
   T5+["光电效应","临界面积","多选题","考点匹配"],
   CK5+["临界问题与多解问题"],S5+" 第2题",figure=MAG2),
  Q(3,"单选",8,"(2019·福建泉州市期末质量检查)如图所示,在x轴上方空间存在磁感应强度大小为B、方向垂直纸面向里的匀强磁场。在原点O处有一粒子源,沿纸面各个方向不断地放出同种粒子,粒子以相同的速率v射入磁场。粒子重力及粒子间的作用均不计。图中的阴影部分表示粒子在磁场中能经过的区域,其边界与y轴交点为M,与x轴交点为N,已知ON=L。下列说法正确的是（　）",
   ["A. 能经过M点的粒子必能经过N点","B. 粒子的电荷量与质量之比为v/(LB)","C. 从ON的中点离开磁场的粒子在磁场中运动的时间可能为πL/(6v)","D. 从N点离开磁场的粒子在磁场中运动的时间为3πL/(4v)"],"C",
   "ON=2R=L,R=L/2,由qvB=mv²/R得q/m=2v/(LB),B错误。沿x轴正方向射出的粒子能经过M点后回到原点,不能到达N点,A错误。从ON中点离开的粒子转过的圆心角可能为60°或300°,时间可能为πL/(6v)或5πL/(6v),C正确。从N点离开的粒子运动半个周期,时间为πL/(2v),D错误。选C,与原答案一致。",
   T5+["磁发散","运动时间多解","单选题","考点匹配"],
   CK5+["磁聚焦与磁发散","轨迹的描绘与运动时间"],S5+" 第3题",figure=MAG3),
  Q(4,"多选",10,"(多选)(2019·安徽安庆市期末调研检测)如图所示,空间存在方向垂直纸面的匀强磁场,一粒子发射源P位于足够大绝缘平板MN的上方距离为d处,在纸面内向各个方向发射速率均为v的同种带电粒子,不考虑粒子间的相互作用和粒子重力,已知粒子做圆周运动的半径大小也为d,则粒子（　）",
   ["A. 能打在板上的区域长度为2d","B. 能打在板上离P点的最远距离为2d","C. 到达板上的最长时间为3πd/(2v)","D. 到达板上的最短时间为πd/(2v)"],"BC",
   "由临界轨迹几何关系,能打在板上的区域长度为(1+√3)d,A错误;打在板上离P最远距离为2d,B正确。周期T=2πd/v,最长运动时间为3T/4=3πd/(2v),最短为T/6=πd/(3v),C正确、D错误。选BC,与原答案一致。",
   T5+["临界轨迹","最长最短时间","多选题","考点匹配"],
   CK5+["临界问题与多解问题","轨迹的描绘与运动时间"],S5+" 第4题",figure=MAG4),
  Q(5,"多选",12,"(多选)(2020·宁夏银川市高三质检)如图所示,在xOy平面内的坐标原点处,有一个粒子源,某一时刻以同一速率v发射大量带正电的同种粒子,速度方向均在xOy平面内,且对称分布在x轴两侧的30°角的范围内。在直线x=a与x=2a之间包括边界存在匀强磁场,方向垂直于xOy平面向外,已知粒子在磁场中运动的轨迹半径为2a。不计粒子重力及粒子间的相互作用力,下列说法正确的是（　）",
   ["A. 最先进入磁场的粒子在磁场中运动的时间为πa/(3v)","B. 最先进入和最后进入磁场中的粒子在磁场中运动的时间都相等","C. 最后从磁场中射出的粒子在磁场中运动的时间为4πa/(3v)","D. 最后从磁场中射出的粒子出场的位置坐标为(a,-7√3a/3)"],"ACD",
   "沿x轴方向射出的粒子最先进入磁场,偏转角30°,时间=(30°/360°)·2π·2a/v=πa/(3v),A正确。沿与x轴成30°斜向下方进入的粒子偏转角120°,时间为4πa/(3v),为最后射出者,B错误、C正确。其弦长为2·2a·sin60°=2√3a,入场点纵坐标为-a·tan30°=-√3a/3,出场纵坐标为-(2√3a+√3a/3)=-7√3a/3,坐标(a,-7√3a/3),D正确。选ACD,与原答案一致。",
   T5+["平行边界","偏转角","多选题","考点匹配"],
   CK5+["圆心的确定","轨迹的描绘与运动时间"],S5+" 第5题",figure=MAG5),
  Q(6,"解答",12,"(2019·河南八市重点高中联盟第三次模拟)如图所示,平面直角坐标系xOy内,x轴上方存在垂直纸面向外的匀强磁场,磁感应强度B=0.2 T,y轴上一点P(0,16 cm)有一粒子源,能向各个方向释放出比荷为4×10⁸ C/kg的正粒子,粒子初速度v0=8×10⁶ m/s,不计粒子重力,求x轴上有粒子穿过的坐标范围。",
   [],"-8 cm≤x≤12 cm",
   "粒子在磁场中做匀速圆周运动,qv0B=mv0²/r,得r=v0/[(q/m)B]=8×10⁶/(4×10⁸×0.2) m=0.1 m=10 cm。由临界轨迹几何关系,右侧最远穿出点xA=√[(2r)²-yP²]=√(400-256) cm=12 cm,左侧最远穿出点坐标为-√[r²-(yP-r)²]=-√(100-36) cm=-8 cm。故坐标范围为-8 cm≤x≤12 cm。与原答案一致。",
   T5+["比荷计算","临界范围","解答题"],
   CK5+["半径的确定与几何关系","临界问题与多解问题"],S5+" 第6题",figure=MAG6)],
 "mock-2026-magnetic-field-physics")

# ---- 物理3 闭合电路功率与动态分析 (第十二章, 最缺) ----
S6 = "夜雨聆风学习网公开预览《考点39闭合电路欧姆定律及其应用（解析版）》https://www.yeyulingfeng.com/wendang/91350234.html"
T6 = ["必修第三册·第十二章 电能 能量守恒定律", "闭合电路的功率与效率"]
CK6 = ["电源总功率 P总=EI", "输出功率 P出=UI 随外电阻 R 的变化规律与图像"]
paper("2026-closed-circuit-power-physics.json", "物理专项·闭合电路的功率、效率与动态分析（第十二章）", "高二",
 "https://www.yeyulingfeng.com/wendang/91350234.html", "公开网页", "全国", 2026, 40, 50, "物理",
 "公开免费源专项(补第十二章50/272,物理最缺章):公开预览前10页6题,逐题独立复算与原答案一致入库;"
 "电路拓扑与图线数据按题干、选项与原解析唯一复原并重绘SVG明示;公式残缺无法唯一复原的题(开关功率题、电容器题等)跳过不编造。"
 "总分50、时长40分钟为专项推定明示。来源:" + S6,
 [Q(1,"单选",8,"(2023秋·北京海淀·高三人大附中校考开学考试)如图所示电路,电源内阻不可忽略,R1为干路定值电阻,变阻器R0与定值电阻R2并联,电压表测路端电压,电流表测R2支路电流。开关S闭合后,在变阻器R0的滑动端向下滑动的过程中（　）",
   ["A. 电压表与电流表的示数都增大","B. 电压表与电流表的示数都减小","C. 电源的输出功率一定增大","D. 电源的效率(输出功率与总功率的比值)一定增大"],"B",
   "滑片向下滑动,R0接入电阻减小,并联电阻减小,外电路总电阻减小,干路电流增大、路端电压减小,电压表示数减小;并联部分电压减小,R2支路电流减小,电流表示数减小,A错误、B正确。内外电阻关系未知,输出功率变化不能确定,C错误;效率等于路端电压与电动势之比,减小,D错误。选B,与原答案一致(拓扑据原解析复原)。",
   T6+["动态分析","串反并同","单选题","考点匹配"],
   CK6+["程序法标准推理链","电源效率 η=P出/P总=R/(R+r) 及其随 R 的变化"],S6+" 考向1第2题",figure=CIR1),
  Q(2,"单选",8,"(2023·湖北·模拟预测)如图所示,曲线C1、C2是闭合回路中内、外电路消耗的电功率随电流变化的图线。由该图可知下列说法中错误的是（　）",
   ["A. 电源的电动势为E=4 V,内电阻为r=1 Ω","B. 短路电流为4 A","C. 电源输出功率最大值为4 W","D. 曲线C1是外电路消耗的电功率随电流变化的图线,C2是内电路消耗的电功率随电流变化的图线"],"D",
   "由图输出功率最大值为4 W,短路电流为4 A;最大输出功率在R=r时取得,此时电流为短路电流的一半2 A,由Pm=E²/(4r)及E=Ir短解得E=4 V、r=1 Ω,A、B、C正确。内电路功率P内=I²r随I单调增大为C1,外电路功率先增后减为C2,D错误。本题选错误项,选D,与原答案一致。",
   T6+["功率图像","最大输出功率","单选题","考点匹配"],
   CK6+["最大输出功率条件 R=r、Pmax=E²/(4r)","功率分配图像题"],S6+" 考向2第2题",figure=CIR2),
  Q(3,"单选",8,"(2023·全国·模拟预测)在如图所示的图像中,直线A为某一电源的路端电压与电流的关系图像,直线B为某一电阻R的伏安特性曲线,用该电源直接与电阻R相连组成闭合电路,由图像可知（　）",
   ["A. 电源的电动势为3 V,内阻为2 Ω","B. 电源的输出功率为2 W","C. 电阻R的阻值为1 Ω","D. 电源的效率为33.3%"],"C",
   "直线A纵截距为电动势E=3 V,交点为(2 A,2 V),内阻r=(3-2)/2 Ω=0.5 Ω,A错误;输出功率P=UI=4 W,B错误;电阻R=U/I=1 Ω,C正确;效率为U/E=66.7%,D错误。选C,与原答案一致(图线数据据选项与原解析复原)。",
   T6+["U-I图像","交点含义","单选题","考点匹配"],
   ["电源的 U-I 图像","电源与定值电阻两图线交点的含义","电源效率 η=P出/P总=R/(R+r) 及其随 R 的变化"],S6+" 考向3第1题",figure=CIR3),
  Q(4,"单选",8,"(2023·海南海口·海南中学校考三模)如图所示,一手持迷你小风扇内安装有小直流电动机,其线圈电阻为RM,额定电压为U,额定电流为I。将它与电动势为E、内电阻为r的直流电源连接,电动机恰好正常工作,则（　）",
   ["A. 电源的输出功率为EI","B. 电动机的总功率为I²RM","C. 电动机消耗的热功率为I²r","D. 电动机输出的机械功率为UI-I²RM"],"D",
   "电源总功率为EI,输出功率为UI,A错误;电动机总功率为UI,热功率为I²RM,B、C错误;机械功率为UI-I²RM,D正确。选D,与原答案一致(D选项公式据能量关系复原)。",
   T6+["电动机模型","非纯电阻电路","单选题","考点匹配"],
   ["电动机模型","非纯电阻电路的能量关系","焦耳定律 Q=I²Rt 与热功率 P热=I²R"],S6+" 基础过关第1题",figure=CIR4),
  Q(5,"单选",8,"(2023秋·江苏扬州·高三校联考期末)合肥工业大学科研团队成功研制出兼具自修复性和高导电性的弹性导体,其阻值会随着机械形变而发生变化。如图所示,电压表和电流表是理想电表,a、b两点之间连接一弹性导体并与定值电阻R串联,电压表测弹性导体两端电压。在中间悬挂重物后,下列说法不正确的是（　）",
   ["A. 弹性导体电阻变大","B. 定值电阻R的功率变小","C. 电压表示数变大","D. 弹性导体消耗的功率一定变大"],"D",
   "悬挂重物后弹性导体长度变大、截面积减小,电阻变大,A正确;总电流减小,R的功率I²R变小,B正确;R与内阻上电压减小,弹性导体电压变大,C正确;将R等效为内阻,弹性导体电阻等于R+r时其功率最大,阻值变大时功率不一定变大,D不正确。本题选不正确项,选D,与原答案一致。",
   T6+["等效电源","变化电阻功率","单选题","考点匹配"],
   CK6+["最大输出功率的例外","程序法标准推理链"],S6+" 基础过关第5题",figure=CIR5),
  Q(6,"多选",10,"(多选)(2023·河北邢台·河北巨鹿中学校联考三模)某磁敏电阻R的阻值随外加磁场的磁感应强度B的增大而增大。有一位同学利用该磁敏电阻设计了一款可以测量小车加速度的实验装置,如图所示,条形磁铁的左、右两端分别连接两根相同的轻质弹簧,两弹簧的另一端固定在小车两侧的竖直挡板上,磁铁可以相对小车无摩擦左右移动,磁敏电阻R固定在小车左侧,电压表测R两端电压。下列说法正确的是（　）",
   ["A. 当小车向右做加速直线运动时,电流表示数变大","B. 当小车向右做减速直线运动时,电压表示数变小","C. 当小车向左做加速直线运动时,电流表示数变大","D. 当小车向左做减速直线运动时,电压表示数变小"],"BC",
   "小车向右加速或向左减速时,磁铁相对小车向左靠近磁敏电阻,R阻值变大,电流变小、R两端电压变大,A、D错误;小车向右减速或向左加速时,磁铁向右远离磁敏电阻,R阻值变小,电流变大、电压表示数变小,B、C正确。选BC,与原答案一致。",
   T6+["传感器电路","动态分析","多选题","考点匹配"],
   ["程序法标准推理链","结论法“串反并同”及其适用条件"],S6+" 基础过关第6题",figure=CIR6)],
 "mock-2026-closed-circuit-power-physics")

def norm(s): return re.sub(r'[^0-9a-zA-Z\u4e00-\u9fff]', '', (s or '').lower())
def main():
    built = [(p, p["data"]) for p in PAPERS]
    blob = json.dumps([d for _, d in built], ensure_ascii=False)
    for w in ["叉乘", "叉积", "混合积", "行列式"]:
        assert w not in blob, w
    math_blob = json.dumps([d for p, d in built if p["subject"] == "数学"], ensure_ascii=False)
    assert "×" not in math_blob
    assert "\ufffd" not in blob
    print("forbidden words 0 hits; math multiplication sign 0 hits; replacement char 0")
    pat = re.compile(r'如图|见图|下图|图中|图示|见原卷图|如图所示|图甲|图乙|图丙|图丁|图[1-6①②③④]')
    for p, d in built:
        for q in d["questions"]:
            text = q["stem"] + " " + " ".join(q.get("options") or [])
            if pat.search(text):
                assert q.get("figure", "").startswith("<svg"), (p["file"], q["no"])
    print("figure gate ok (internal)")
    cat = json.load(open(os.path.join(ROOT, "shared-data/review-catalog.json"), encoding="utf-8"))
    assert sum(len(m["points"]) for m in cat["modules"]) == 2503
    subj_key = {"数学": "math", "物理": "physics"}
    points = {}
    for m in cat["modules"]:
        points.setdefault(m["subject"], set()).update(pt["name"] for pt in m["points"])
    for p, d in built:
        for q in d["questions"]:
            for t in q["checkpointTags"]:
                assert t in points[subj_key[p["subject"]]], (p["file"], q["no"], t)
            assert len(q["tags"]) >= 5, (p["file"], q["no"])
            assert len(q["checkpointTags"]) >= 2, (p["file"], q["no"])
    print("checkpointTags all valid vs 2503; tags min>=5")
    existing_ids, existing_stems, existing_sh = set(), set(), []
    for pat2 in ["shared-data/mock-papers/*.json", "shared-data/papers-structured/*.json", "shared-data/questions/*.json"]:
        for f in glob.glob(os.path.join(ROOT, pat2)):
            if f.endswith("index.json") or os.path.basename(f) in [p["file"] for p, _ in built]:
                continue
            d = json.load(open(f, encoding="utf-8"))
            for q in d.get("questions", []) if isinstance(d, dict) else []:
                existing_ids.add(q.get("id")); n = norm(q.get("stem"))
                existing_stems.add(n)
                existing_sh.append({n[i:i+4] for i in range(max(0, len(n)-3))})
    inv = collections.defaultdict(list)
    for i, sh in enumerate(existing_sh):
        for s in sh: inv[s].append(i)
    idx0 = json.load(open(os.path.join(ROOT, MIRRORS[0], "index.json"), encoding="utf-8"))
    already = built[0][1]["paper"]["id"] in [x["id"] for x in idx0["papers"]]
    maxjac = 0.0; worst = None
    for p, d in built:
        for q in d["questions"]:
            n = norm(q["stem"]); sh = {n[i:i+4] for i in range(max(0, len(n)-3))}
            cand = collections.Counter()
            for s in sh:
                for i in inv.get(s, []): cand[i] += 1
            for i, c in cand.items():
                jac = c / len(sh | existing_sh[i]) if sh | existing_sh[i] else 0
                if jac > maxjac: maxjac, worst = jac, q["id"]
                assert jac < 0.40, (q["id"], jac)
            if not already:
                assert q["id"] not in existing_ids, q["id"]
                assert n not in existing_stems, q["id"]
    print("dedup ok vs", len(existing_stems), "existing stems; max shingle jaccard", round(maxjac, 3), worst)
    for m in MIRRORS:
        for p, d in built:
            with open(os.path.join(ROOT, m, p["file"]), "w", encoding="utf-8") as f:
                json.dump(d, f, ensure_ascii=False, indent=1, sort_keys=True)
    for m in MIRRORS:
        path = os.path.join(ROOT, m, "index.json")
        idx = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][1]["paper"]["id"] for x in idx["papers"]):
            print("index already has, skip", m); continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明", "实验"))
            idx["papers"].append({
              "answerFile": {"filename": p["title"] + "（" + p["src"] + "）", "sourceName": p["src"],
                             "sourceUrl": p["url"], "url": None},
              "credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "grade": p["grade"], "id": d["paper"]["id"], "note": p["note"],
              "paperFile": {"filename": p["title"] + "（" + p["src"] + "）", "sourceName": p["src"],
                            "sourceUrl": p["url"], "url": None},
              "province": p["province"], "questionCount": n,
              "structure": {"objective": n - subj, "subjective": subj},
              "structuredFile": p["file"], "subject": p["subject"], "title": p["title"],
              "totalScore": p["total"], "year": p["year"]})
            idx["perSubject"][p["subject"]]["papers"] += 1
            idx["perSubject"][p["subject"]]["structured"] += n
        tot = sum(len(d["questions"]) for _, d in built)
        idx["totals"]["papers"] += len(built)
        idx["totals"]["structuredPapers"] += len(built)
        idx["totals"]["structuredQuestions"] += tot
        idx["totals"]["searchIndexEntries"] += len(built)
        idx["version"] = idx.get("version", 0) + 1
        idx["updatedAt"] = "2026-12-12"
        idx["batch"] = ("v9.76 Lane C（2026-12-12，分支v976-mock-mathphys，基线e05bd79）数学补缺3套/18题+物理补缺3套/17题："
          "三角平移伸缩6题、三角恒等变换7题、三角图像性质5题（均必修一第五章115/359最缺）、"
          "简谐运动5题（选必一第二章）、带电粒子磁场6题（选必二第一章）、闭合电路功率6题（第十二章）；"
          "双验不一致/公式选项缺失跳过明示，无原答案者自制参考答案明示，绝不编造；"
          "checkpointTags逐个核2503二级考点原文，数学禁词0，figure gate通过。三镜像已同步。 | ") + idx.get("batch", "")
        idx["gaps"] = ["v9.76 Lane C数理：数学必修一第五章三角+18（平移伸缩6+恒等变换7+图像性质5）；"
          "物理选必一第二章简谐+5、选必二第一章磁场+6、第十二章闭合电路功率+6；跳过明示："
          "维基教科书例18原解答公式误用双验不一致、简谐随堂3/4选项公式残缺、"
          "闭合电路开关功率/电容器等公式残缺题、三角图象识别依赖原图拓扑题，均不编造。"] + idx.get("gaps", [])
        with open(path, "w", encoding="utf-8") as f:
            json.dump(idx, f, ensure_ascii=False, indent=2)
    for rel in PAPERS_INDEX:
        path = os.path.join(ROOT, rel)
        pi = json.load(open(path, encoding="utf-8"))
        if any(x["id"] == built[0][1]["paper"]["id"] + "-paper" for x in pi):
            continue
        for p, d in built:
            n = len(d["questions"])
            subj = sum(1 for q in d["questions"] if q["type"] in ("解答", "证明", "实验"))
            pi.append({"credibility": "公开转载", "duration": p["duration"], "examType": "mock",
              "filename": p["title"] + "（" + p["src"] + "）", "grade": p["grade"],
              "id": d["paper"]["id"] + "-paper", "kind": "paper", "note": p["note"],
              "province": p["province"], "source": p["src"], "sourceUrl": p["url"],
              "structure": {"objective": n - subj, "subjective": subj}, "subject": p["subject"],
              "url": None, "year": p["year"]})
        with open(path, "w", encoding="utf-8") as f:
            json.dump(pi, f, ensure_ascii=False, indent=2)
    for p, _ in built:
        hs = [hashlib.md5(open(os.path.join(ROOT, m, p["file"]), "rb").read()).hexdigest() for m in MIRRORS]
        assert len(set(hs)) == 1, (p["file"], hs)
    hs = [hashlib.md5(open(os.path.join(ROOT, m, "index.json"), "rb").read()).hexdigest() for m in MIRRORS]
    assert len(set(hs)) == 1, hs
    hs = [hashlib.md5(open(os.path.join(ROOT, rel), "rb").read()).hexdigest() for rel in PAPERS_INDEX]
    assert len(set(hs)) == 1, hs
    print("three-mirror md5 identical")
    tags = [len(q["tags"]) for _, d in built for q in d["questions"]]
    ck = [len(q["checkpointTags"]) for _, d in built for q in d["questions"]]
    print("total", sum(len(d["questions"]) for _, d in built),
          "tag avg", round(sum(tags) / len(tags), 2), "min", min(tags),
          "ckpt avg", round(sum(ck) / len(ck), 2))
    for p, d in built:
        print(p["file"], p["subject"], len(d["questions"]))
if __name__ == "__main__":
    main()
