#!/usr/bin/env python3
"""StudyBot v9.50 Lane E 第一批: 数学存量题多考点标签回填。

口径: tags = 主考点 + 细化子标签 + 跨考点联合标签 (词形与考点匹配搜索关键词一致,
如 导数隐零点/异面直线夹角/椭圆动点/弦长/导数切线问题/数列求和/圆锥曲线离心率);
checkpointTags = review-catalog.json 数学二级考点 points 原文名。
大题(解答)原则 >=3 tags, 小题 >=2。只改数学题的 tags/checkpointTags,
不改题干/答案/解析/index 计数。三镜像同步 (shared-data + iOS Resources + Android assets)。
原始 tags 从 git origin/main 读取 (幂等重跑); 策展规则 + 人工核定 overrides。
用法: python3 scripts/tag_math_v950.py [--dry-run]
"""
import json, os, re, subprocess, sys, collections, hashlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIRS = ["shared-data/papers-structured", "shared-data/mock-papers"]
MIRRORS = [("shared-data/papers-structured", "ios/StudyBot/Resources/papers-structured",
            "android/app/src/main/assets/papers-structured"),
           ("shared-data/mock-papers", "ios/StudyBot/Resources/mock-papers",
            "android/app/src/main/assets/mock-papers")]

# ---- checkpointTags 词表: tag -> review-catalog 数学 points 原文名 (脚本校验存在性) ----
POINTS = {
    "集合": ["并集与交集"], "集合运算": ["并集与交集", "用数轴求交、并、补"],
    "交集": ["并集与交集"], "并集": ["并集与交集"], "补集": ["全集与补集"],
    "子集": ["子集与真子集的概念", "子集个数与真子集个数公式"],
    "集合含参": ["集合运算中的含参问题", "由包含关系求参数范围"],
    "充分必要条件": ["充分条件、必要条件与充要条件的概念",
                    "充要关系的判断方法（定义法、集合法、等价转化）"],
    "全称量词": ["全称量词命题与存在量词命题"], "命题的否定": ["命题的否定"],
    "基本不等式": ["基本不等式求最值（“一正、二定、三相等”）"],
    "均值不等式": ["基本不等式求最值（“一正、二定、三相等”）"],
    "一元二次不等式": ["一元二次不等式的标准解法"],
    "不等式恒成立": ["一元二次不等式恒成立问题"],
    "比较大小": ["比较两数（式）大小（作差法、作商法）"],
    "二次函数": ["二次函数的图像与性质（一元二次型）"],
    "韦达定理": ["一元二次方程根与系数的关系（韦达定理）"],
    "函数定义域": ["函数的定义域（具体型）"], "函数值域": ["函数的值域（常见求法）"],
    "函数单调性": ["单调性与单调区间的概念", "利用单调性比较大小与解不等式"],
    "函数奇偶性": ["奇偶性的概念与图像特征", "奇偶性的判断与证明"],
    "函数对称性": ["函数的对称性（轴对称与中心对称）"],
    "函数周期性": ["正弦、余弦函数的周期性与奇偶性"],
    "函数图象": ["函数图像的识别（排除法）"], "分段函数": ["分段函数的求值与图像"],
    "函数零点": ["函数的零点与方程的根", "判断零点个数与所在区间"],
    "零点个数": ["判断零点个数与所在区间"], "二分法": ["用二分法求方程的近似解"],
    "函数最值": ["函数的最大（小）值"], "恒成立问题": ["恒成立与能成立问题的导数处理初步"],
    "新定义": ["集合的新定义问题"], "指数运算": ["有理数指数幂的运算性质"],
    "对数运算": ["对数的运算性质", "对数化简求值"],
    "指数函数": ["指数函数的图像与性质"], "对数函数": ["对数函数的图像与性质"],
    "幂函数": ["五个常见幂函数的图像与性质"],
    "三角恒等变换": ["三角恒等变换的综合应用", "两角和与差的正弦、余弦、正切公式"],
    "诱导公式": ["用诱导公式化简求值"], "同角三角函数": ["同角三角函数的基本关系"],
    "二倍角公式": ["二倍角公式及其变形"],
    "辅助角公式": ["半角与辅助角公式（a sin x + b cos x 的化简）"],
    "三角函数图象": ["正弦函数的图像与五点法", "由图像求解析式"],
    "三角函数性质": ["三角函数性质的综合应用（含参）", "正弦、余弦函数的单调性与最值"],
    "弧度制": ["弧度制的概念与角度互化"], "扇形": ["扇形的弧长与面积公式"],
    "正弦定理": ["正弦定理"], "余弦定理": ["余弦定理及其推论"],
    "解三角形": ["用正、余弦定理解三角形（已知类型与解的个数）", "解三角形的综合计算（多小问递进）"],
    "三角形面积": ["三角形面积公式体系"], "边角互化": ["边角互化与齐次式处理"],
    "解三角形最值": ["解三角形中的范围与最值问题"],
    "平面向量": ["向量的数量积的概念与几何意义"],
    "数量积": ["数量积的运算律与夹角、模的计算"],
    "向量夹角": ["数量积的运算律与夹角、模的计算"],
    "向量模": ["数量积的运算律与夹角、模的计算"],
    "向量垂直": ["数量积判定垂直与求投影"], "投影向量": ["数量积判定垂直与求投影"],
    "向量共线": ["向量共线定理", "向量共线的坐标表示"],
    "向量基底": ["平面向量基本定理与基底"],
    "复数": ["复数的代数形式与分类"], "复数运算": ["复数的乘、除法运算"],
    "复数模": ["复数的模"], "共轭复数": ["共轭复数及其性质"],
    "复平面": ["复平面与复数的点表示"],
    "立体几何": ["证明与计算综合大题的结构"],
    "线面平行": ["直线与平面平行的判定定理", "平行关系的证明综合（线线、线面、面面转化）"],
    "面面平行": ["平面与平面平行的判定定理"],
    "线面垂直": ["直线与平面垂直的判定与性质", "垂直关系的证明综合"],
    "面面垂直": ["平面与平面垂直的判定与性质"],
    "线线垂直": ["垂直关系的证明综合"],
    "异面直线": ["空间中直线与直线的位置关系（异面直线）"],
    "异面直线夹角": ["异面直线所成的角"],
    "线面角": ["直线与平面所成的角"],
    "二面角": ["二面角的向量求法", "二面角的概念与作法初步"],
    "点到平面距离": ["点到平面的距离"], "空间距离": ["空间距离的综合计算"],
    "体积": ["柱、锥、台的表面积与体积"], "表面积": ["柱、锥、台的表面积与体积"],
    "外接球": ["外接球与内切球问题"], "内切球": ["外接球与内切球问题"],
    "截面": ["截面问题（作截面与截面计算）"], "折叠问题": ["折叠问题"],
    "空间向量": ["空间向量的坐标运算", "方向向量与法向量"],
    "法向量": ["法向量的求法"],
    "分层抽样": ["分层随机抽样"], "频率分布直方图": ["频率分布表与频率分布直方图"],
    "百分位数": ["百分位数的概念与求法"],
    "平均数": ["众数、中位数、平均数"], "中位数": ["众数、中位数、平均数"],
    "方差": ["极差、方差与标准差"], "标准差": ["极差、方差与标准差"],
    "古典概型": ["古典概型的特征与计算公式"], "几何概型": ["几何概型初步 *"],
    "独立事件": ["独立事件概率的计算"], "条件概率": ["条件概率的概念与计算"],
    "全概率公式": ["全概率公式"], "二项分布": ["伯努利试验与二项分布"],
    "超几何分布": ["超几何分布"], "正态分布": ["正态分布的概率计算"],
    "分布列": ["分布列及其性质", "求分布列的步骤"],
    "数学期望": ["离散型随机变量的均值（期望）"],
    "线性回归": ["一元线性回归模型与经验回归方程", "利用回归方程进行预测"],
    "相关系数": ["样本相关系数"], "独立性检验": ["独立性检验的基本思想"],
    "直线方程": ["直线方程的五种形式", "直线方程的选择与求法"],
    "斜率": ["倾斜角与斜率的概念", "斜率公式与倾斜角的范围"],
    "点到直线距离": ["两点间距离与点到直线的距离"],
    "圆的方程": ["圆的标准方程", "求圆的方程（待定系数与几何法）"],
    "直线与圆": ["直线与圆的位置关系判断"],
    "圆的切线": ["圆的切线问题"], "弦长": ["圆的弦长问题（几何法与弦长公式）",
                                        "弦长与三角形面积问题"],
    "圆与圆": ["圆与圆的位置关系"], "公共弦": ["圆系与公共弦 *"],
    "椭圆": ["椭圆的定义与标准方程"], "双曲线": ["双曲线的定义与标准方程"],
    "抛物线": ["抛物线的定义与标准方程"],
    "圆锥曲线": ["圆锥曲线的统一性质与对照表"],
    "离心率": ["离心率的求值与范围问题"],
    "圆锥曲线离心率": ["离心率的求值与范围问题"],
    "渐近线": ["双曲线的几何性质与渐近线", "离心率与渐近线的互求"],
    "焦点": ["圆锥曲线中的焦点、准线问题"], "准线": ["圆锥曲线中的焦点、准线问题"],
    "焦点三角形": ["椭圆的焦点三角形"],
    "轨迹方程": ["求轨迹方程（定义法、直接法、相关点法）"],
    "直线与椭圆": ["直线与椭圆的位置关系初步", "直线与圆锥曲线联立与韦达定理"],
    "直线与双曲线": ["直线与双曲线的位置关系初步", "直线与圆锥曲线联立与韦达定理"],
    "直线与抛物线": ["直线与抛物线的位置关系初步", "直线与圆锥曲线联立与韦达定理"],
    "直线与圆锥曲线": ["直线与圆锥曲线联立与韦达定理"],
    "中点弦": ["椭圆中的弦长与中点弦 *"], "点差法": ["椭圆中的弦长与中点弦 *"],
    "圆锥曲线定点问题": ["探索性问题与综合大题结构"],
    "定点问题": ["探索性问题与综合大题结构", "含参直线的过定点问题"],
    "定值问题": ["定值问题"], "范围与最值": ["范围与最值问题"],
    "椭圆动点": ["椭圆的几何性质（范围、对称、顶点、离心率）", "范围与最值问题"],
    "双曲线动点": ["双曲线的几何性质与渐近线", "范围与最值问题"],
    "抛物线动点": ["抛物线的几何性质", "范围与最值问题"],
    "斜率之积": ["直线与圆锥曲线联立与韦达定理"],
    "斜率之和": ["直线与圆锥曲线联立与韦达定理"],
    "等差数列": ["等差数列的定义与通项公式", "等差数列的前 n 项和公式"],
    "等比数列": ["等比数列的定义与通项公式", "等比数列的前 n 项和公式"],
    "数列通项公式": ["数列的概念与通项公式"],
    "前n项和": ["数列的前 n 项和与通项的关系（Sₙ 与 aₙ）"],
    "数列求和": ["公式法与分组求和", "求和方法的选择与综合"],
    "错位相减法": ["错位相减法"], "裂项相消法": ["裂项相消法"],
    "分组求和": ["公式法与分组求和"],
    "递推数列": ["由递推关系求通项（构造等差、等比）"],
    "数列不等式": ["数列与不等式（放缩证明）"], "数列放缩": ["数列与不等式（放缩证明）"],
    "导数": ["导数的概念与导函数"], "导数运算": ["导数的四则运算法则"],
    "导数切线问题": ["切线问题（在点处、过点、公切线）", "导数的几何意义与切线方程"],
    "切线方程": ["导数的几何意义与切线方程"],
    "公切线": ["切线问题（在点处、过点、公切线）"],
    "导数单调性": ["导数与单调性的关系", "求函数的单调区间"],
    "导数极值": ["极值的概念与求法"], "导数最值": ["函数的最大值与最小值"],
    "导数恒成立": ["恒成立与能成立问题的导数处理初步"],
    "导数零点": ["利用导数研究函数的零点与方程的根"],
    "导数隐零点": ["利用导数研究函数的零点与方程的根", "含参导数综合大题的结构"],
    "极值点偏移": ["极值点偏移意识 *"],
    "导数构造": ["构造函数证明不等式"], "构造函数": ["构造函数证明不等式"],
    "导数证明不等式": ["构造函数证明不等式"],
    "切线放缩": ["构造函数证明不等式"],
    "排列组合": ["排列、组合的辨析（有序与无序）", "排列组合综合应用题"],
    "二项式定理": ["二项式定理与通项公式", "求特定项与特定项的系数"],
    "计数原理": ["分类加法计数原理", "分步乘法计数原理"],
    "概率计算": ["概率的基本性质"], "列联表": ["分类变量与列联表"],
    "不等式证明": ["基本不等式求最值的综合应用"],
    "绝对值不等式": ["不等式的性质体系"],
    "三视图": ["柱、锥、台的表面积与体积"],
    "参数方程": ["直线方程的五种形式"], "极坐标": [],
    "程序框图": [], "赋值法": ["赋值法求系数和"],
    "二项式系数": ["二项式系数的性质与最大值"],
    "函数模型": ["函数模型的拟合与选择"],
    "圆弧长度": ["扇形的弧长与面积公式"],
    "线性规划": [], "散点图": ["成对数据与散点图"],
    "三角函数概念": ["三角函数的定义（单位圆与终边上点）"],
    "函数": ["函数的定义与三要素"], "数列": ["数列的概念与通项公式"],
    "概率统计": ["统计与概率结合的综合问题"],
    "三角函数": ["三角函数性质的综合应用（含参）"],
    "解析几何": ["直线与圆锥曲线联立与韦达定理"],
    "不等式": ["不等式的性质体系"],
    "常用逻辑用语": ["充分条件、必要条件与充要条件的概念"],
    "空间位置关系": ["直线与平面、平面与平面的位置关系"],
    "向量加法": ["向量的加法与减法（三角形法则、平行四边形法则）"],
    "算法": [],
}

# ---- 人工核定 overrides (逐题看过题干/解析; add=补标签, drop=删误打) ----
OVERRIDES = {
    # 异面直线夹角: 题干写"直线X与Y所成角"且两线异面, 规则难以自动判异面
    "2022-ZJ-MATH-08": {"add": ["异面直线夹角", "异面直线", "线面角", "二面角"]},
    "2022-I-MATH-09": {"add": ["异面直线夹角", "异面直线", "线面角", "线线垂直"]},
    "2025-I-MATH-17": {"add": ["异面直线夹角", "异面直线", "外接球", "线面垂直"]},
    "mock-2022-xicheng-math-g2-13": {"add": ["异面直线夹角", "异面直线", "空间距离"]},
    "mock-2022-xicheng-math-g2-17": {"add": ["异面直线夹角", "异面直线", "二面角", "空间向量"]},
    # 导数隐零点: 导函数方程为超越方程, 靠零点存在性+设而不求 (逐题核解析)
    "2026-II-MATH-19": {"add": ["导数隐零点", "导数零点"]},
    "2022-YB-MATH-21": {"add": ["导数隐零点", "导数零点"]},
    "2023-JB-W-MATH-20": {"add": ["导数隐零点", "三角恒等变换"]},
    "2022-ZJ-MATH-22": {"add": ["导数切线问题"]},
    "2021-I-MATH-22": {"add": ["极值点偏移", "导数构造"], "drop": ["解析几何"]},
    "2022-BJ-MATH-20": {"drop": ["解析几何"]},
    "2022-JB-MATH-21": {"add": ["极值点偏移", "导数零点"]},
    "2025-II-MATH-18": {"add": ["导数零点"]},
    "2021-I-MATH-16": {"add": ["计数原理", "递推数列"]},
    "2022-I-MATH-04": {"add": ["函数模型", "指数函数"]},
    "2023-SJS-MOCK-MATH-10": {"drop": ["椭圆动点", "抛物线动点"]},
    "2023-JB-W-MATH-23": {"drop": ["导数"], "add": ["绝对值不等式", "不等式证明"]},
    "2024-II-MATH-05": {"add": ["轨迹方程", "椭圆", "圆锥曲线"]},
    "mock-2023-pinggu-math-g2-18": {"drop": ["椭圆动点"]},
}
# 旧粗标签中与题面不符时丢弃 (规则未支持则不保留)
BROAD = {"解析几何", "综合", "函数", "三角函数", "概率统计", "统计", "概率",
         "圆锥曲线", "立体几何", "数列", "导数", "不等式", "证明", "计数"}


def has(text, *pats):
    return any(re.search(p, text) for p in pats)


def tag_question(q, orig_tags):
    stem = q.get("stem") or ""
    opts = " ".join(q.get("options") or [])
    ana = q.get("analysis") or ""
    t = stem + " " + opts + " " + ana          # 全文 (题干+选项+解析)
    s = stem + " " + opts                       # 题面
    tags, pts = [], []

    def add(tag):
        if tag not in tags:
            tags.append(tag)
        for p in POINTS.get(tag, []):
            if p not in pts:
                pts.append(p)

    conic = has(s, r"椭圆|双曲线|抛物线") or has(t, r"圆锥曲线") or \
        has(s, r"\|MF_1\|\s*[-+]\s*\|MF_2\||距离等于[^。；]{0,30}距离|轨迹为|动点.*轨迹")
    solid = has(s, r"棱柱|棱锥|棱台|四面体|正方体|长方体|圆柱|圆锥|圆台|球面|球心|"
                   r"平面\s*\$?[A-Z]|二面角|线面|异面|直三棱|正三棱|四棱|三棱|五面体|三视图|多面体")
    deriv = has(s, r"导数|边际|f'\(|f′|R'\(|C'\(") or \
        (has(s, r"切线") and has(s, r"f\(x\)|曲线\s*\$?y|函数")) or \
        (has(ana, r"导数|f'\(|f′|g'\(") and
         has(s, r"\\ln|e\^|极值|极大|极小|恒成立|证明|最大值|最小值|零点|讨论.*单调") and
         not (has(s, r"\\sin\s*\(?\\omega|sin\(ω|f\(x\)=.*\\sin") and
              not has(s, r"讨论|证明|极值|零点|恒成立")))
    seq = has(s, r"数列|等差|等比|\{a_n\}|\{b_n\}|a_\{?n|前\s*\$?n\$?\s*项和|S_n|Sₙ")

    # 集合与逻辑
    if has(s, r"集合|\\cap|\\cup|∩|∪|⊆|⊂|补集|子集"):
        add("集合")
        if has(t, r"∩|\\cap|交集"): add("交集")
        if has(t, r"∪|\\cup|并集"): add("并集")
        if has(t, r"补集|∁|\\complement"): add("补集")
        if has(t, r"子集|真子集|\\subseteq|⊆"): add("子集")
        if has(s, r"集合") and has(t, r"∩|∪|\\cap|\\cup|补集|交集|并集"): add("集合运算")
        if has(s, r"集合") and has(s, r"含参|参数|a 的取值|a的取值|m 的取值|取值范围"): add("集合含参")
    if has(s, r"充分|必要条件|充要"): add("充分必要条件")
    if has(s, r"全称|存在量词|∀|∃|\\forall|\\exists"): add("全称量词")
    if has(s, r"命题.*否定|否定.*命题"): add("命题的否定")

    # 不等式
    if has(t, r"基本不等式|均值不等式|算术平均|几何平均|\\dfrac\{a\+b\}\{2\}|\(a\+b\)/2"):
        add("基本不等式"); add("均值不等式")
    if has(s, r"一元二次不等式|二次不等式"): add("一元二次不等式")
    if has(s, r"比较.*大小|大小关系") and not conic: add("比较大小")
    if has(s, r"a\s*=.*b\s*=.*c\s*=") and has(opts, r"<|>"): add("比较大小")
    if has(s, r"\|x[^|]{0,12}\|.*\|x|绝对值"): add("绝对值不等式")
    if has(s, r"证明") and has(s, r"\\le|\\ge|≤|≥") and not deriv and not seq:
        add("不等式证明")
    if has(t, r"柯西不等式"): add("不等式证明"); add("基本不等式")
    if has(s, r"二次函数"): add("二次函数")

    # 函数与指数对数
    if has(s, r"定义域"): add("函数定义域")
    if has(s, r"值域"): add("函数值域")
    if has(s, r"奇函数|偶函数|奇偶|f\(-x\)"): add("函数奇偶性")
    if has(s, r"中心对称|轴对称|对称中心|关于.*对称") and not conic and not solid:
        add("函数对称性")
    if has(s, r"分段函数|\\begin\{cases\}.*f\(x\)|f\(x\)\s*=\s*\\begin"): add("分段函数")
    if has(s, r"零点") and not deriv: add("函数零点")
    if has(s, r"零点.*个数|个数.*零点|几个零点|恰有.*零点|有且仅有.*零点"):
        add("函数零点"); add("零点个数")
    if has(s, r"二分法"): add("二分法")
    if has(s, r"指数函数|指数型"): add("指数函数")
    if has(s, r"对数函数|对数型"): add("对数函数")
    if has(s, r"幂函数"): add("幂函数")
    if has(s, r"\\log|log_|ln|lg") and not deriv and not has(s, r"f\(x\)"):
        add("对数运算")
    if has(s, r"图象|图像") and has(s, r"函数|f\(x\)|sin|cos") and not conic:
        add("函数图象")
    if has(s, r"新定义|定义.*运算|定义一种"): add("新定义")
    if has(s, r"单调") and not deriv and not has(s, r"sin|cos|三角"):
        add("函数单调性")
    if has(s, r"最大值|最小值") and has(s, r"函数|f\(x\)") and not deriv and not conic:
        add("函数最值")

    if has(s, r"\\lg|\\ln|lg|ln") and has(s, r"声压|丰富度|状态|模型|实际"):
        add("对数运算"); add("函数模型")
    if has(s, r"\d\^a\s*=|log_") and has(s, r"\\log|log_"):
        add("对数运算"); add("指数运算")
    if has(s, r"约束条件|线性规划|可行域"): add("线性规划")
    if has(s, r"散点图|相关性系数|线性相关"): add("散点图"); add("相关系数")
    if has(s, r"选修.*门|选.*门课|每类.*至少选"): add("排列组合"); add("计数原理")
    if has(s, r"x\^2\+y\^2-xy=1|x²\+y²-xy=1"):
        add("基本不等式"); add("均值不等式"); add("函数最值")

    # 三角
    trig = has(s, r"\\sin|\\cos|\\tan|sin\s*x|cos\s*x|sinx|cosx|三角函数|sin\(ω|cos\(ω|"
                   r"(sin|cos|tan)[αβθ]|终边")
    if trig and not has(s, r"\\triangle|三角形|△"):
        if has(t, r"sin\(.*\+|cos\(.*\+|两角和|和差|二倍角|倍角|辅助角|"
                  r"sin\s*2|cos\s*2|sin2|cos2|化简.*sin|sin.*cos.*=|恒等"):
            add("三角恒等变换")
        if has(t, r"二倍角|sin\s*2|cos\s*2|sin2|cos2"): add("二倍角公式")
        if has(t, r"辅助角|a\\sin|Asin|A\\sin|R\\sin|\\sqrt\{.*\}\\sin\(|化为.*sin\("):
            add("辅助角公式")
        if has(s, r"诱导|sin\(π|sin\(\\pi|cos\(π|cos\(-|sin\(-"): add("诱导公式")
        if has(t, r"同角|sin\^2.*cos\^2|sin².*cos²|sin\^2x\+cos"): add("同角三角函数")
        if has(s, r"图象|图像|周期|单调|最大值|最小值|对称轴|对称中心|Asin|A\\sin|ω|φ|交点"):
            add("三角函数图象"); add("三角函数性质")
        if has(s, r"周期"): add("函数周期性")
    if has(s, r"终边"): add("三角函数概念"); add("同角三角函数")
    if trig and has(s, r"sin[αβθ]|cos[αβθ]|tan[αβθ]"): add("同角三角函数")
    if has(s, r"弧度|扇形"): add("弧度制")
    if has(s, r"扇形"): add("扇形")

    # 解三角形
    if has(s, r"\\triangle|三角形|△ABC|△") and has(s, r"sin|cos|边|角|面积|周长"):
        if has(t, r"正弦定理|\\dfrac\{a\}\{\\sin|a/sin|sin\s*A.*=.*sin\s*B|边角互化"):
            add("正弦定理")
        if has(t, r"余弦定理|a\^2\+b\^2-c\^2|a²\+b²|cos\s*C\s*=|余弦"):
            add("余弦定理")
        if "正弦定理" in tags or "余弦定理" in tags or has(s, r"解三角形"):
            add("解三角形")
        if has(s, r"面积") and "解三角形" in tags: add("三角形面积")
        if has(t, r"边角互化"): add("边角互化")
        if "解三角形" in tags and has(s, r"最大值|最小值|取值范围|范围"):
            add("解三角形最值")
        if "解三角形" in tags and has(t, r"sin\(A\+B\)|cos\(A-B\)|sin2|cos2|"
                                       r"sin\(A-C\)|辅助角|二倍角|和差|恒等"):
            add("三角恒等变换")

    # 平面向量
    if has(s, r"向量|\\overrightarrow|⃗") and not solid:
        add("平面向量")
        if has(t, r"数量积|\\cdot|·|点积"): add("数量积")
        if has(s, r"夹角"): add("向量夹角")
        if has(s, r"模|\\\|\\overrightarrow|\|\\vec|\|.*-.*\|\s*="): add("向量模")
        if has(s, r"垂直|⊥"): add("向量垂直")
        if has(t, r"共线|平行.*向量|λ.*向量|基底"): add("向量共线")
        if has(s, r"基底|基向量|记.*overrightarrow|\\vec\{m\}"): add("向量基底")
        if has(t, r"投影"): add("投影向量")

    # 复数
    if has(s, r"复数|虚数|共轭|z\s*=.*i|\\bar\{z\}|虚部|实部|\(\d+[+-]\d*i\)|\(\d+i\)"):
        add("复数")
        if has(t, r"共轭"): add("共轭复数")
        if has(s, r"模|\|z\||\|.*z.*\||\\bar"): add("复数模")
        if has(s, r"复平面|对应点|象限"): add("复平面")
        if has(t, r"乘|除|\(.*i\)|i\^|i²|\\bar\{z\}|z\\bar|\(1[+-].*i\)|i\(1-z\)|"
                  r"z[^。；]{0,12}=\s*1\+i|虚部|实部"):
            add("复数运算")

    # 立体几何
    if solid:
        add("立体几何")
        if has(t, r"线面平行|∥\s*平面|\\parallel\s*平面|平行.*平面|平面.*平行") and \
           not has(s, r"面面平行"): add("线面平行")
        if has(t, r"面面平行|平面[^。；，]{0,18}(∥|\\parallel)[^。；，]{0,8}平面"): add("面面平行")
        if has(t, r"线面垂直|⊥\s*(平面|底面)|\\perp\s*(平面|底面)|垂直.*平面"): add("线面垂直")
        if has(t, r"面面垂直|平面[^。；，]{0,18}(⊥|\\perp)[^。；，]{0,8}平面|"
                  r"平面[^。；，]{0,18}垂直[^。；，]{0,8}平面"): add("面面垂直")
        if has(s, r"异面"): add("异面直线")
        if has(s, r"异面.*(夹角|所成角|所成的角)|(夹角|所成角).*异面"):
            add("异面直线夹角")
        if has(t, r"线面角|与平面[^。；]{0,24}所成角|与平面[^。；]{0,24}所成的角|"
                  r"与[^。；]{0,12}平面所成"): add("线面角")
        if has(s, r"二面角"): add("二面角")
        if has(t, r"点.*到平面.*距离|到平面.*的距离|点面距离"): add("点到平面距离")
        if has(t, r"空间距离|异面.*距离|直线.*到平面.*距离"): add("空间距离")
        if has(s, r"体积"): add("体积")
        if has(s, r"三视图"): add("三视图")
        if has(s, r"表面积|侧面积"): add("表面积")
        if has(t, r"外接球"): add("外接球")
        if has(t, r"内切球"): add("内切球")
        if has(s, r"截面|球面[^。；]{0,20}相交"): add("截面")
        if has(s, r"折叠|翻折"): add("折叠问题")
        if has(t, r"空间向量|法向量|方向向量|建系|坐标系.*[xyz]|建立.*坐标系"):
            add("空间向量")
        if has(t, r"法向量"): add("法向量")
        if has(t, r"线线垂直|两直线.*垂直|直线.*⊥.*直线") and not has(t, r"⊥\s*平面"):
            add("线线垂直")

    # 统计与概率
    if has(s, r"分层抽样|分层随机"): add("分层抽样")
    if has(s, r"频率分布直方图|直方图"): add("频率分布直方图")
    if has(s, r"百分位数"): add("百分位数")
    if has(s, r"平均数|平均值") and not has(s, r"期望"): add("平均数")
    if has(s, r"中位数"): add("中位数")
    if has(s, r"方差") and not has(s, r"分布列|随机变量|二项|超几何"): add("方差")
    if has(s, r"标准差"): add("标准差")
    if has(s, r"概率") and has(s, r"古典概型|摸球|骰子|随机|任选|抽取|选取|投篮|命中"):
        add("古典概型")
    if has(s, r"概率|命中率"): add("概率计算")
    if has(s, r"命中率|投篮"): add("独立事件")
    if has(s, r"几何概型"): add("几何概型")
    if has(s, r"相互独立|独立事件"): add("独立事件")
    if has(s, r"条件概率|P\([A-Z]\|[A-Z]\)|P\(B\|A\)"): add("条件概率")
    if has(s, r"全概率"): add("全概率公式")
    if has(s, r"二项分布"): add("二项分布")
    if has(s, r"超几何"): add("超几何分布")
    if has(s, r"正态分布|N\(.*σ|3σ"): add("正态分布")
    if has(s, r"分布列"): add("分布列")
    if has(s, r"期望|E\(X\)|E\(ξ\)"): add("数学期望")
    if has(s, r"分布列|随机变量") and has(s, r"期望|方差"): add("分布列")
    if has(t, r"回归|最小二乘"): add("线性回归")
    if has(t, r"相关系数|相关指数"): add("相关系数")
    if has(s, r"独立性检验|列联表|χ|卡方|病例组|卫生习惯|K\^2|\\chi"):
        add("独立性检验"); add("列联表")

    # 直线与圆
    if has(s, r"直线.*方程|方程.*直线|倾斜角|斜率") and not conic and not deriv:
        add("直线方程")
    if has(s, r"斜率|倾斜角") and not conic: add("斜率")
    if has(t, r"点到直线.*距离|点.*到直线.*距离") and not solid:
        add("点到直线距离")
    circle = has(s, r"(?<!椭)圆\s*\$?[A-Z]\s*[:：]|圆的方程|⊙|圆心|单位圆|"
                    r"(?<!椭)圆\s*\$?\(|圆上|与圆|圆内|圆外|圆弧") and not solid
    if circle:
        add("圆的方程")
        if has(s, r"直线|相切|相交|相离|对称轴"): add("直线与圆")
        if has(s, r"圆弧"): add("圆弧长度")
        if has(s, r"切线"): add("圆的切线")
        if has(s, r"两圆|圆与圆|公共弦"): add("圆与圆")
        if has(t, r"公共弦"): add("公共弦")
    if has(t, r"弦长"): add("弦长")

    # 圆锥曲线
    if conic:
        add("圆锥曲线")
        for name in ("椭圆", "双曲线", "抛物线"):
            if name in s: add(name)
        if has(s, r"\|MF_1\|\s*-\s*\|MF_2\|"): add("双曲线")
        if has(s, r"\|MF_1\|\s*\+\s*\|MF_2\|"): add("椭圆")
        if has(s, r"距离等于[^。；]{0,30}距离") and not has(s, r"椭圆|双曲线"):
            add("抛物线")
        if has(s, r"离心率"):
            add("离心率"); add("圆锥曲线离心率")
        if has(s, r"渐近线"): add("渐近线")
        if has(s, r"焦点"): add("焦点")
        if has(s, r"准线"): add("准线")
        if has(t, r"焦点三角形"): add("焦点三角形")
        if has(s, r"轨迹"): add("轨迹方程")
        line_conic = has(s, r"直线[^。；]{0,40}(交于|相交|交点)|交于[^。；]{0,10}两点|"
                            r"直线\s*\$?l|过点[^。；]{0,20}直线|斜率为")
        if line_conic:
            add("直线与圆锥曲线")
            for name in ("椭圆", "双曲线", "抛物线"):
                if name in s: add("直线与" + name)
            if has(t, r"韦达|联立|消去|判别式|Δ|\\\\Delta"): add("韦达定理")
        if has(t, r"弦长|\|AB\||\|MN\||\|PQ\|") and line_conic:
            add("弦长")
        if has(t, r"中点弦|点差法|弦.*中点|中点.*弦"): add("中点弦")
        if has(t, r"点差法"): add("点差法")
        if has(s, r"定点") and not has(s, r"两个定点|两定点|A、B 为.*定点|定点 A|定点A"):
            add("定点问题"); add("圆锥曲线定点问题")
        if has(s, r"定值") and not has(s, r"距离之比为定值|比为定值"):
            add("定值问题")
        if has(s, r"最大值|最小值|取值范围|范围") and line_conic:
            add("范围与最值")
        # 动点: 曲线上动点/任意点参与最值定值面积等 (非仅求方程的定点)
        for name in ("椭圆", "双曲线", "抛物线"):
            if (name in s or name in tags) and has(s, r"动点|上任意一点|上任一点|"
                                   r"上一点|上异于|点\s*\$?[PMN][^。；]{0,20}在[^。；]{0,10}(上|C|E)|"
                                   r"[PMN][^。；]{0,14}为[^。；]{0,8}上|"
                                   r"设\s*\$?[PMN]\(x|上的点|上任取|上取一点"):
                if has(s, r"最大值|最小值|范围|面积|定值|动点|任意一点|周长"):
                    add(name + "动点")
        if has(t, r"斜率之积|斜率.*乘积|k_1k_2|k1k2"): add("斜率之积")
        if has(t, r"斜率之和|斜率.*之和|k_1\+k_2|k1\+k2"): add("斜率之和")
        if has(s, r"面积") and line_conic: add("三角形面积")

    # 数列
    if seq:
        if has(s, r"等差"): add("等差数列")
        if has(s, r"等比"): add("等比数列")
        if has(s, r"通项"): add("数列通项公式")
        if has(s, r"前\s*\$?n\$?\s*项和|前n项和|S_n|Sₙ"): add("前n项和")
        if has(t, r"错位相减"): add("错位相减法")
        if has(t, r"裂项"): add("裂项相消法")
        if has(t, r"分组求和"): add("分组求和")
        if has(s, r"递推|a_\{n\+1\}|a_\{?n\+1"): add("递推数列")
        if has(s, r"求和|前\s*\$?n\$?\s*项和|前n项和"):
            add("数列求和")
        if "错位相减法" in tags or "裂项相消法" in tags or "分组求和" in tags:
            add("数列求和")
        if has(s, r"证明") and has(s, r"<|≤|\\le|\\dfrac\{1\}"):
            add("数列不等式")
        if has(t, r"放缩"): add("数列放缩")

    # 导数
    if deriv:
        add("导数")
        if has(s, r"切线"):
            add("导数切线问题"); add("切线方程")
            if has(s, r"公切线|也是.*切线|两条切线|共同切线"): add("公切线")
        if has(s, r"单调"): add("导数单调性")
        if has(t, r"极值|极大值|极小值"): add("导数极值")
        if has(s, r"最大值|最小值"): add("导数最值")
        if has(s, r"恒成立|对任意|任意.*都有|≥0|\\ge\s*0|≤|\\le") and \
           has(s, r"恒成立|对任意|任意|取值范围"):
            add("导数恒成立"); add("恒成立问题")
        if has(s, r"零点"):
            add("导数零点"); add("函数零点")
        if has(s, r"证明|求证") and has(s, r"<|>|≤|≥|\\le|\\ge"):
            add("导数证明不等式"); add("导数构造")
        if has(t, r"构造函数|构造.*函数|令\s*\$?[ghF]\(x\)|设\s*\$?[gh]\(x\)"):
            add("导数构造"); add("构造函数")
        if has(t, r"极值点偏移"): add("极值点偏移")
        if has(t, r"e\^x\s*\\ge|e\^x≥|eˣ≥|\\\\ln x\s*\\le|ln x≤|切线放缩|"
                  r"e\^x\s*>\s*x\+1|ln\(1\+x\)\s*<"):
            add("切线放缩")
        if trig or has(s, r"\\sin|\\cos|sinx|cosx|sin x|cos x"):
            add("三角恒等变换")
        if seq: add("数列不等式")
        # 隐零点 (规则部分): 解析中设零点 x0 使导函数=0 且方程含超越项
        if has(ana, r"(设|存在|记)[^。；]{0,24}(x_0|x₀|t_0)[^。；]{0,40}"
                    r"['′]\(x_0\)\s*=\s*0|['′]\(x₀\)=0") or \
           has(ana, r"隐零点"):
            add("导数隐零点"); add("导数零点")

    # 计数
    if has(s, r"排列|组合|选派|排队|站成|分组|分配") and \
       has(s, r"种|方法|排列|组合"):
        add("排列组合"); add("计数原理")
    if has(s, r"二项式|展开式|展开|\(x\+|\(1\+x\)\^|\(a\+b\)\^|\(2x-1\)\^"):
        if has(s, r"二项|展开|系数|a_0\+a_2"): add("二项式定理")
    if "二项式定理" in tags:
        if has(s, r"系数"): add("二项式系数")
        if has(t, r"赋值|令\s*x\s*=\s*1|令x=1|a_0\+a_2\+a_4"): add("赋值法")
    if has(s, r"\(x-1\)\^\d|多项式.*展开|多项式.*=a_0"): add("二项式定理")
    if has(s, r"选出\s*\d+\s*人|选择方法|选派|安排到"): add("排列组合"); add("计数原理")
    if has(s, r"参数方程"): add("参数方程")
    if has(s, r"极坐标"): add("极坐标")
    if has(s, r"程序框图"): add("程序框图"); add("算法")
    if "相关系数" in tags and q.get("type") == "解答": add("线性回归")
    if has(s, r"向量") and has(s, r"之和|平行四边形|合成"): add("向量加法")
    if solid and len(tags) < 2: add("空间位置关系")
    if has(s, r"棱锥的高|放入.*正方体|球面.*相交"):
        add("空间距离")
    if has(s, r"\|x-a\||\|x\s*-"): add("绝对值不等式")

    # 保留旧的具体标签 (非粗标签), 补其 checkpoint 映射
    for ot in orig_tags:
        if ot not in BROAD and ot not in tags and len(ot) >= 2:
            # 旧标签明显与新判定冲突时丢弃
            if ot in ("解析几何",) and not conic: continue
            if "导数" in ot and not deriv and "切线" not in s: continue
            tags.append(ot)
            for p in POINTS.get(ot, []):
                if p not in pts: pts.append(p)
    # 主考点兜底: 仍不足时按题面大类补
    if len(tags) < 2:
        for cand, pat in [("函数单调性", r"单调"), ("函数最值", r"最[大小]值"),
                          ("解三角形", r"三角形"), ("立体几何", r"平面|棱"),
                          ("圆锥曲线", r"椭圆|双曲线|抛物线"), ("数列求和", r"数列"),
                          ("导数", r"f\(x\)"), ("集合", r"集合")]:
            if has(s, pat) and cand not in tags:
                add(cand)
            if len(tags) >= 2: break
    # 伴随主考点: 保证小题>=2 / 解答>=3, 且宽口径搜索可召回
    if any(x in tags for x in ("独立事件", "古典概型", "条件概率", "二项分布",
                               "超几何分布", "正态分布", "数学期望", "分布列")):
        add("概率计算")
    if any("导数" in x for x in tags): add("导数")
    if "充分必要条件" in tags: add("常用逻辑用语")
    if "集合" in tags and q.get("type") == "解答": add("新定义")
    target = 3 if q.get("type") == "解答" else 2
    MAIN = [("函数", ("函数", "导数", "指数", "对数", "幂函数", "分段")),
            ("数列", ("数列", "等差", "等比", "递推", "前n项和", "错位", "裂项")),
            ("概率统计", ("概率", "分布", "期望", "回归", "相关", "抽样", "直方图",
                          "百分位", "平均数", "中位数", "方差", "独立", "列联")),
            ("三角函数", ("三角", "正弦", "余弦", "诱导", "二倍角", "辅助角", "弧度")),
            ("解析几何", ("椭圆", "双曲线", "抛物线", "圆锥", "直线", "圆", "弦长",
                          "离心率", "轨迹", "斜率", "参数方程", "极坐标")),
            ("立体几何", ("立体", "线面", "面面", "二面角", "异面", "体积", "表面积",
                          "外接球", "空间")),
            ("不等式", ("不等式", "基本不等式", "均值")),
            ("集合", ("集合", "子集", "交集", "并集", "补集")),
            ("平面向量", ("向量", "数量积")),
            ("复数", ("复数", "共轭")),
            ("计数原理", ("排列", "组合", "二项式", "计数"))]
    for main_tag, keys in MAIN:
        if len(tags) >= target: break
        if any(any(k in x for k in keys) for x in tags) and main_tag not in tags:
            add(main_tag)
    if len(tags) < target and tags:
        add("函数") if has(s, r"f\(x\)|函数") else None
    ov = OVERRIDES.get(q.get("id"), {})
    for dtag in ov.get("drop", []):
        if dtag in tags: tags.remove(dtag)
    for atag in ov.get("add", []):
        add(atag)
    return tags, pts


def orig_tags_map(path):
    out = subprocess.run(["git", "-C", ROOT, "show", f"origin/main:{path}"],
                         capture_output=True, text=True)
    if out.returncode != 0:
        return {}
    try:
        data = json.loads(out.stdout)
    except Exception:
        return {}
    return {q["id"]: q.get("tags") or [] for q in data.get("questions", [])}


def main():
    dry = "--dry-run" in sys.argv
    catalog = json.load(open(os.path.join(ROOT, "shared-data/review-catalog.json"),
                             encoding="utf-8"))
    valid_points = {p["name"] for m in catalog["modules"] if m["subject"] == "math"
                    for p in m["points"]}
    bad = sorted({p for ps in POINTS.values() for p in ps if p not in valid_points})
    if bad:
        print("POINTS 中非 catalog 原文名:", bad); sys.exit(1)

    stats = collections.Counter(); tag_counter = collections.Counter()
    examples = collections.defaultdict(list)
    changed_files = []
    for d in DIRS:
        kind = "真题" if "papers-structured" in d else "模拟"
        for fn in sorted(os.listdir(os.path.join(ROOT, d))):
            if not fn.endswith(".json") or fn == "index.json":
                continue
            path = f"{d}/{fn}"
            data = json.load(open(os.path.join(ROOT, path), encoding="utf-8"))
            math_qs = [q for q in data.get("questions", []) if q.get("subject") == "数学"]
            if not math_qs:
                continue
            omap = orig_tags_map(path)
            for q in math_qs:
                tags, pts = tag_question(q, omap.get(q["id"], q.get("tags") or []))
                q["tags"] = tags
                q["checkpointTags"] = pts
                stats[kind] += 1; stats["tags_total"] += len(tags)
                stats["pts_total"] += len(pts)
                if pts: stats["pts_covered"] += 1
                if q.get("type") == "解答":
                    stats["解答"] += 1
                    if len(tags) < 3: stats["解答<3tags"] += 1
                elif len(tags) < 2:
                    stats["小题<2tags"] += 1
                tag_counter.update(tags)
                for key in ("导数隐零点", "异面直线夹角", "椭圆动点", "弦长",
                            "导数切线问题", "数列求和", "圆锥曲线离心率"):
                    if key in tags and len(examples[key]) < 6:
                        examples[key].append((kind, q["id"], q.get("type"), tags))
            changed_files.append(path)
            if not dry:
                raw = open(os.path.join(ROOT, path), encoding="utf-8").read()
                if raw.startswith("{\n"):
                    indent = len(raw.split("\n")[1]) - len(raw.split("\n")[1].lstrip())
                    text = json.dumps(data, ensure_ascii=False, indent=indent or 2)
                else:
                    text = json.dumps(data, ensure_ascii=False)
                if raw.endswith("\n"):
                    text += "\n"
                # 保持原文件格式风格; 三镜像写同一文本保证 md5 一致
                for mirror in MIRRORS:
                    if mirror[0] == d:
                        for mdir in mirror:
                            with open(os.path.join(ROOT, mdir, fn), "w",
                                      encoding="utf-8") as fh:
                                fh.write(text)
    n = stats["真题"] + stats["模拟"]
    print(f"数学回填 {n} 题 (真题{stats['真题']} 模拟{stats['模拟']}), 文件 {len(changed_files)}")
    print(f"平均 tags/题 {stats['tags_total']/n:.2f}, 平均 checkpointTags/题 "
          f"{stats['pts_total']/n:.2f}, checkpointTags 覆盖 {stats['pts_covered']}/{n} "
          f"({stats['pts_covered']/n:.1%})")
    print(f"解答 {stats['解答']} 题中 <3tags: {stats['解答<3tags']}; "
          f"小题 <2tags: {stats['小题<2tags']}")
    print("标签频次 top50:", tag_counter.most_common(50))
    print("不同标签数:", len(tag_counter))
    for k, exs in examples.items():
        print(f"\n[{k}] 共 {tag_counter[k]} 题, 例:")
        for e in exs: print("  ", e)
    if dry:
        print("\n(dry-run, 未写文件)")


if __name__ == "__main__":
    main()
