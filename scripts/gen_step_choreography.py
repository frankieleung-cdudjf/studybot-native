#!/usr/bin/env python3
"""化境 ChemX iOS 实验步骤全可视化动画编排表生成器（任务 I）。

输入: chem-app/ios/ChemLab/Resources/chem-data.json (111 实验 / 327 步)
      chem-app/ios/ChemLab/Experiment3D.swift   (逐实验 template/phenomenon/配色/主参数)
输出: chem-app/ios/ChemLab/Resources/step-choreography.json

每一步显式编排: 主动作 + 次动作(<=2) + 现象 + 演员器材 + 时长 + 方程式下标。
分类规则按步骤原文关键词有序匹配, 特殊实验走 OVERRIDES 手工订正;
生成后由 audit 段打印覆盖计数, 通用兜底(仅观察)逐条列出, 不藏缺口。
重跑: python3 scripts/gen_step_choreography.py [--check]
"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

def zh_punct(t):
    """用户可见解说半角标点转全角（文字扫描硬指标）。"""
    t = (t.replace(", ", "，").replace(",", "，")
         .replace("; ", "；").replace(";", "；"))
    return re.sub(r"\(([^()]*[一-鿿][^()]*)\)", r"（\1）", t)


ROOT = Path(__file__).resolve().parent.parent
CHEM = ROOT / "chem-app/ios/ChemLab"
DATA = CHEM / "Resources/chem-data.json"
OUT = CHEM / "Resources/step-choreography.json"

# 动作库: id -> (中文名, 默认时长s, 自动化演出方式, 说明)
ACTIONS = {
    "assembleCheck": ("组装装置·查气密性", 4.2, "roboticArm", "小型机械臂压紧导管/塞子接口, 导管口入水微热看气泡"),
    "weigh": ("天平称量", 4.0, "hoverTool", "悬浮药匙取样入称量纸, 天平读数自动趋稳"),
    "measureVolume": ("量筒量取·读数", 3.6, "selfActing", "容器自起倾倒至近刻度, 凹液面最低点自动读数"),
    "pourTube": ("试管自起倾倒", 4.4, "selfActing", "试管自起-抬升-倾斜-液柱成股-回正(液面反倾保持水平感), 源液面降目标液面升"),
    "pourBeaker": ("烧杯倾倒·玻璃棒引流", 4.4, "selfActing", "烧杯嘴贴玻璃棒, 液体沿棒流入接收器"),
    "dropperAdd": ("胶头滴管滴加", 4.2, "hoverTool", "滴管悬浮吸液-移液-逐滴下落-入液扩散变色"),
    "buretteTitrate": ("滴定管滴定·半滴", 5.0, "hoverTool", "滴定管悬浮定位, 活塞自旋微开液滴成串转半滴, 锥形瓶自摇"),
    "pipetteTransfer": ("移液管移取", 4.0, "hoverTool", "移液管悬浮吸液至刻度, 放液入锥形瓶尖嘴靠壁"),
    "addSolid": ("药匙加固体", 3.6, "hoverTool", "悬浮药匙舀取固体沿器壁送入, 轻抖落料"),
    "cutMetal": ("镊子取金属·小刀切取", 4.0, "roboticArm", "机械臂镊子夹取切块, 滤纸吸干表面煤油"),
    "stir": ("玻璃棒搅拌", 3.8, "selfActing", "玻璃棒自转圆周搅拌不碰壁, 液面旋涡"),
    "shake": ("振荡摇匀", 3.6, "selfActing", "试管/漏斗自起往复振荡, 液体翻滚混合"),
    "capInvertShake": ("盖塞倒转摇匀", 4.0, "selfActing", "容器自起倒转摇匀(塞子自锁), 液面翻转"),
    "igniteLamp": ("酒精灯规范点燃·悬浮点火", 4.2, "hoverIgniter", "先查灯芯与酒精量(1/4~2/3), 悬浮火柴划燃凑近灯芯点燃, 灯帽盖灭不用嘴吹"),
    "heatLamp": ("酒精灯加热", 4.6, "selfActing", "酒精灯自燃外焰加热, 气泡由少到多, 蒸汽上升; 熄灯用灯帽盖灭"),
    "waterBath": ("水浴加热", 4.4, "selfActing", "试管自降入热水浴, 温度计悬浮读数缓升, 现象渐显"),
    "evaporate": ("蒸发浓缩·结晶", 4.8, "selfActing", "蒸发皿自热, 玻璃棒自转搅拌, 液面降晶体析出, 余热烘干"),
    "filter": ("过滤", 4.8, "hoverTool", "漏斗悬浮定位一贴二低三靠, 滤液自流沿漏斗茎滴落, 滤渣留纸面"),
    "distill": ("蒸馏·冷凝收集", 5.2, "selfFlow", "全链自流转: 沸腾-蒸气上升-冷凝管凝结-馏分逐滴收集"),
    "extractionShake": ("萃取振荡·放气", 4.4, "hoverTool", "分液漏斗自起倒转振荡, 活塞自旋放气, 两相翻滚"),
    "separateLayers": ("分液·静置分层", 4.4, "hoverTool", "静置界面清晰, 活塞自旋开启下层放出, 上层上口自倒"),
    "gasGenerate": ("气体发生", 4.6, "selfFlow", "装置自流转产气, 气泡速率随参数, 导管气流"),
    "gasWashDry": ("洗气·干燥", 4.6, "selfFlow", "气体长进短出穿洗气液冒泡, 干燥管脱水"),
    "gasCollect": ("气体收集", 4.6, "selfFlow", "排空气/排水法收集, 瓶内气色渐满液面下降"),
    "tailGasAbsorb": ("尾气吸收", 4.2, "selfFlow", "尾气通入吸收液冒泡被吸收, 防倒吸"),
    "igniteTest": ("点燃检验·验满验纯", 4.0, "hoverIgniter", "悬浮燃着/带火星木条凑近瓶口, 火焰/复燃/熄灭"),
    "flameColor": ("焰色试验", 4.4, "hoverTool", "悬浮铂丝蘸液入外焰, 火焰染特征色, 钴玻璃滤光"),
    "electrolysis": ("通电电解", 5.0, "roboticArm", "机械臂合闸通电后撤离, 两极气泡/析出, 液面与气体收集"),
    "galvanicConnect": ("原电池接通", 4.6, "roboticArm", "机械臂接通导线, 电流表偏转, 电极溶解/析出/气泡"),
    "connectWire": ("连接导线·盐桥", 4.0, "roboticArm", "机械臂接导线端子/架盐桥, 电路闭合"),
    "insertElectrode": ("插入电极·金属片", 3.8, "roboticArm", "机械臂夹持电极/金属片斜插入液面下不接触"),
    "precipitateForm": ("沉淀生成", 4.4, "selfActing", "容器自演: 滴加后浑浊云团扩散, 沉淀颗粒沉降堆积"),
    "precipitateDissolve": ("沉淀溶解", 4.4, "selfActing", "加试剂后容器自振荡, 沉淀层变薄至消失液变澄清"),
    "colorObserve": ("变色观察·对比", 3.8, "selfActing", "容器自移与对照管并排, 液体颜色渐变/褪色对比"),
    "phPaper": ("pH 试纸测定", 4.0, "hoverTool", "悬浮玻璃棒蘸液点试纸中部, 显色与比色卡对照"),
    "phMeter": ("pH 计测定", 4.0, "hoverTool", "悬浮电极浸入溶液, 读数自动跳动后趋稳"),
    "thermometerRead": ("温度计测温", 3.8, "hoverTool", "温度计悬浮球部浸液不触壁, 液柱升降自动读数"),
    "lightBeam": ("激光丁达尔效应", 4.0, "hoverTool", "激光笔悬浮横照, 胶体中光亮通路显现"),
    "chromatography": ("纸层析展开", 4.8, "selfActing", "层析缸自演: 点样-入缸-展开剂爬升-色素带分离"),
    "crystallizeCool": ("冷却结晶", 4.6, "selfActing", "热饱和溶液自置静置冷却, 晶体在器壁/底部生长"),
    "grind": ("研钵研磨", 3.8, "hoverTool", "研杵悬浮圆周研磨, 颗粒变细粉"),
    "washRinse": ("洗涤·润洗", 3.8, "selfActing", "容器自起润洗器壁, 洗液并入目标容器"),
    "dryCool": ("干燥器冷却", 3.8, "hoverTool", "悬浮坩埚钳夹热坩埚入干燥器, 盖盖冷却"),
    "burnCombust": ("燃烧反应", 4.6, "hoverIgniter", "悬浮点火器点燃, 火焰/火花, 燃烧产物生成"),
    "buildModel": ("搭建分子/晶胞模型", 4.4, "hoverTool", "球棍悬浮逐件拼装, 模型自转数原子"),
    "spectrumRead": ("谱图识读", 4.2, "hoverTool", "悬浮指示光点沿谱峰移动, 峰位/峰面积高亮读数"),
    "calcPlot": ("计算·作图分析", 4.2, "hoverTool", "数据点逐个自动落图, 曲线拟合, 结论标注"),
    "observeCompare": ("观察对比", 3.6, "selfActing", "容器自移凑近观察位, 与对照并排"),
}

PHENOMENA = {
    "bubbles": "气泡生成上升", "precipitate": "沉淀生成沉降",
    "dissolve": "固体/沉淀溶解", "colorChange": "溶液变色",
    "colorFade": "颜色褪去", "flameColor": "焰色显现",
    "tempRise": "温度升高读数", "tempFall": "温度降低读数",
    "gasColor": "有色气体充满", "smoke": "白雾/烟生成",
    "crystals": "晶体析出生长", "mirror": "银镜形成",
    "layers": "液体分层界面", "turbidity": "溶液变浑浊",
    "beam": "丁达尔光路", "deposit": "电极析出镀层",
    "electrodeDissolve": "电极溶解变薄", "phShift": "pH 读数变化",
    "volumeRead": "体积/液面读数", "massRead": "质量读数趋稳",
    "tempRead": "温度读数", "spectrum": "谱峰高亮",
    "modelRotate": "模型旋转计数", "flame": "火焰燃烧",
    "sparks": "火花四溅", "steam": "蒸汽上升冷凝",
    "none": "无明显现象(对照)",
}

# 有序规则: (关键词元组, 主动作, 现象) —— 先命中先用, 顺序即优先级
RULES = [
    (("气密性", "组装装置", "检漏"), "assembleCheck", "bubbles"),
    (("焰色", "铂丝", "钴玻璃", "外焰灼烧"), "flameColor", "flameColor"),
    (("pH试纸", "试纸中部", "点在pH", "比色卡对比"), "phPaper", "colorChange"),
    (("pH计", "pH 计"), "phMeter", "phShift"),
    (("丁达尔", "激光笔", "激光"), "lightBeam", "beam"),
    (("层析", "点样", "展开剂", "色素带"), "chromatography", "layers"),
    (("银镜",), "waterBath", "mirror"),
    (("铝热", "镁条点燃", "火花"), "burnCombust", "sparks"),
    (("电解", "通电", "接通电源", "通直流电", "充氧点火"), "electrolysis", "bubbles"),
    (("电流表", "导线连接", "盐桥连接", "连接负载", "风扇转动"), "galvanicConnect", "deposit"),
    (("滴定", "半滴", "终点", "滴加标准", "趁热滴加", "碘液滴定", "硝酸银滴定"), "buretteTitrate", "colorChange"),
    (("移液管",), "pipetteTransfer", "volumeRead"),
    (("蒸馏", "冷凝", "馏分", "分馏"), "distill", "steam"),
    (("萃取",), "extractionShake", "layers"),
    (("分液", "静置分层", "下层液体", "上层从上口"), "separateLayers", "layers"),
    (("过滤", "滤纸", "引流", "漏斗茎"), "filter", "turbidity"),
    (("蒸发", "余热烘干", "余热"), "evaporate", "crystals"),
    (("尾气",), "tailGasAbsorb", "bubbles"),
    (("洗气", "干燥", "碱石灰", "浓硫酸干燥", "除杂"), "gasWashDry", "bubbles"),
    (("收集", "排空气", "排水法", "集气瓶"), "gasCollect", "gasColor"),
    (("验满", "验纯", "带火星", "燃着木条", "木条放瓶口", "点燃气泡", "点燃观察", "点燃前"), "igniteTest", "flame"),
    (("通入", "气体通", "导管通", "吹泡"), "gasGenerate", "bubbles"),
    (("产生气体", "产生气泡", "气泡产生", "冒气泡", "气体", "产气"), "gasGenerate", "bubbles"),
    (("研碎", "研磨", "研钵"), "grind", "none"),
    (("干燥器冷却", "冷却称量", "恒重", "重复加热冷却"), "dryCool", "massRead"),
    (("称量", "称取", "天平", "称重", "增重"), "weigh", "massRead"),
    (("量取", "量筒", "刻度线", "凹液面", "读数", "记初读数", "记末读数"), "measureVolume", "volumeRead"),
    (("研碎", "研磨", "研钵"), "grind", "none"),
    (("干燥器冷却", "冷却称量", "恒重"), "dryCool", "massRead"),
    (("冷却析出", "静置冷却", "冷却结晶", "析出晶体", "析出硝酸钾"), "crystallizeCool", "crystals"),
    (("洗涤", "润洗", "洗净", "碱洗", "水洗"), "washRinse", "colorFade"),
    (("倒转摇匀", "盖塞"), "capInvertShake", "colorChange"),
    (("振荡", "摇匀", "摇动", "边滴边摇"), "shake", "colorChange"),
    (("搅拌",), "stir", "dissolve"),
    (("滴加", "滴入", "逐滴", "胶头滴管", "长滴管", "滴管"), "dropperAdd", "colorChange"),
    (("镊子", "小刀切", "切取", "吸干煤油"), "cutMetal", "none"),
    (("药匙", "加固体", "固体各加", "加氯化钾固体", "加醋酸钠固体", "加催化剂", "加沸石", "碎瓷片", "加二氧化锰", "加大理石", "锌粒", "电石", "铁粉", "铝粉"), "addSolid", "bubbles"),
    (("插入", "浸入", "入硫酸", "入稀硫酸", "电极"), "insertElectrode", "bubbles"),
    (("水浴", "热水浴", "温热", "恒温"), "waterBath", "tempRise"),
    (("酒精灯", "加热", "灼烧", "微热", "煮沸", "升温", "喷灯"), "heatLamp", "steam"),
    (("点燃", "燃烧", "火焰"), "burnCombust", "flame"),
    (("温度", "测初温", "最高温度", "温度计"), "thermometerRead", "tempRead"),
    (("沉淀溶解", "恰好溶解", "沉淀消失", "沉淀加水溶解", "沉淀不溶解", "沉淀溶解平衡"), "precipitateDissolve", "dissolve"),
    (("观察颜色", "颜色变化", "变色", "颜色深浅", "颜色加深", "颜色变浅"), "colorObserve", "colorChange"),
    (("沉淀",), "precipitateForm", "precipitate"),
    (("溶解", "溶于", "互溶"), "stir", "dissolve"),
    (("转移", "沿玻璃棒", "倒入", "倾倒", "倒出"), "pourBeaker", "volumeRead"),
    (("加水", "加入", "加稀", "加浓", "加氢氧化钠", "加盐酸", "加硫酸", "加氨水", "加氯水", "加酚酞", "加碘水", "加溴水", "加硝酸银", "加氯化", "加碳酸", "加乙醇", "加乙醛", "加葡萄糖", "加样品", "加试剂", "混合", "配制", "配混合酸", "加石灰乳", "加氨水通"), "pourTube", "colorChange"),
    (("模型", "球棍", "晶胞", "碳骨架", "搭建"), "buildModel", "modelRotate"),
    (("谱图", "核磁", "红外", "质谱", "峰"), "spectrumRead", "spectrum"),
    (("沉淀溶解", "恰好溶解", "沉淀消失", "沉淀加水溶解", "沉淀不溶解"), "precipitateDissolve", "dissolve"),
    (("观察颜色", "颜色变化", "变色", "颜色深浅", "颜色加深", "颜色变浅"), "colorObserve", "colorChange"),
    (("打磨", "砂纸"), "cutMetal", "none"),
    (("光照",), "lightBeam", "bubbles"),
    (("分两份", "分三份", "分三份", "分成"), "pourTube", "colorChange"),
    (("放入有色布条", "放入干燥", "布条"), "insertElectrode", "colorFade"),
    (("测醋酸溶液pH", "测pH", "pH变化", "测光照前后pH"), "phPaper", "phShift"),
    (("稀释",), "pourTube", "phShift"),
    (("重结晶",), "crystallizeCool", "crystals"),
    (("推结构", "推断结构"), "buildModel", "modelRotate"),
    (("再通", "依次通过", "通过饱和"), "gasWashDry", "bubbles"),
    (("各加", "分别加", "分别投入", "加碘化钾", "加硫化钠", "加淀粉", "加铬酸钾",
      "加硫氰化钾", "加少量硫酸铜", "加液体与沸石", "石灰水检验", "淀粉检验",
      "检验氯离子", "检验铁离子", "加氟化钠"), "pourTube", "colorChange"),
    (("观察阴极", "观察两极", "两极变化", "两极气泡"), "electrolysis", "bubbles"),
    (("绘制", "监测浓度"), "calcPlot", "none"),
    (("记录水温", "水温变化"), "thermometerRead", "tempRead"),
    (("对比金刚石", "比较键角", "数钠氯", "数价层"), "buildModel", "modelRotate"),
    (("控制其他变量", "控制变量"), "calcPlot", "none"),
    (("计算", "作图", "分析", "讨论", "查键能", "查同族", "得出", "评价", "选择试剂", "数等效", "换算", "识别"), "calcPlot", "none"),
    (("观察", "对比", "比较", "记录", "监测", "检验", "判断"), "observeCompare", "none"),
]

# 现象订正关键词(在动作命中后按步骤+实验现象文本微调)
PHEN_RULES = [
    (("白色沉淀", "沉淀"), "precipitate"), (("气泡", "冒泡"), "bubbles"),
    (("变红", "变蓝", "变紫", "变黄", "变黑", "变橙", "血红色", "深蓝色", "砖红色", "颜色"), "colorChange"),
    (("褪色", "变浅", "消失"), "colorFade"), (("浑浊", "浊液"), "turbidity"),
    (("晶体", "析出"), "crystals"), (("分层", "油状", "油层"), "layers"),
    (("白雾", "烟"), "smoke"), (("银镜",), "mirror"),
    (("黄绿色", "红棕"), "gasColor"), (("温度升高", "升温", "放热"), "tempRise"),
    (("溶解",), "dissolve"),
]

# 手工订正: (expId, stepIndex) -> (主动作, 现象, [次动作])
OVERRIDES = {
    ("exp-0003", 2): ("observeCompare", "bubbles", ["stir"]),
    ("exp-0004", 1): ("igniteLamp", "flame", ["heatLamp"]),
    ("exp-0004", 2): ("observeCompare", "flame", ["heatLamp"]),
    ("exp-0005", 0): ("flameColor", "flameColor", ["igniteLamp"]),
    ("exp-0006", 2): ("heatLamp", "gasColor", ["igniteLamp", "gasGenerate"]),
    ("exp-0009", 1): ("heatLamp", "steam", ["igniteLamp", "gasGenerate"]),
    ("exp-0009", 3): ("igniteTest", "flame", ["gasCollect"]),
    ("exp-0014", 1): ("igniteTest", "sparks", ["burnCombust"]),
    ("exp-0017", 3): ("distill", "steam", ["igniteLamp", "heatLamp"]),
    ("exp-0027", 0): ("insertElectrode", "none", ["connectWire"]),
    ("exp-0027", 1): ("connectWire", "deposit", ["galvanicConnect"]),
    ("exp-0028", 1): ("connectWire", "deposit", ["galvanicConnect"]),
    ("exp-0029", 0): ("electrolysis", "deposit", ["insertElectrode", "connectWire"]),
    ("exp-0030", 1): ("electrolysis", "colorChange", ["gasCollect"]),
    ("exp-0040", 0): ("heatLamp", "colorChange", ["igniteLamp", "insertElectrode"]),
    ("exp-0058", 0): ("heatLamp", "bubbles", ["igniteLamp", "gasCollect"]),
    ("exp-0066", 0): ("heatLamp", "colorChange", ["igniteLamp", "dropperAdd"]),
    ("exp-0066", 1): ("lightBeam", "beam", ["observeCompare"]),
    ("exp-0084", 0): ("burnCombust", "tempRise", ["electrolysis"]),
    ("exp-0101", 0): ("galvanicConnect", "tempRead", ["gasGenerate", "connectWire"]),
    ("exp-0102", 1): ("electrolysis", "bubbles", ["phMeter"]),
    ("exp-0103", 0): ("burnCombust", "massRead", ["gasWashDry", "weigh"]),
}

# 次动作推断: 步骤含加热词且主动作非加热 -> 补点燃+加热; 含搅拌补搅拌等
SECONDARY = [
    (("酒精灯加热", "加热", "灼烧", "煮沸"), ["igniteLamp", "heatLamp"]),
    (("搅拌",), ["stir"]), (("振荡", "摇"), ["shake"]),
    (("过滤",), ["filter"]), (("滴加", "滴入"), ["dropperAdd"]),
    (("观察", "对比"), ["observeCompare"]),
]


def parse_configs():
    src = (CHEM / "Experiment3D.swift").read_text(encoding="utf-8")
    pat = re.compile(
        r'"(exp-\d+)": ExperimentSceneConfig\(template: "([^"]+)", '
        r'phenomenon: "([^"]+)", colorStart: (0x[0-9A-Fa-f]+), '
        r'colorEnd: (0x[0-9A-Fa-f]+), particleLabel: "([^"]*)", '
        r'paramName: "([^"]*)", paramUnit: "([^"]*)", '
        r'paramMin: ([\d.]+), paramMax: ([\d.]+), paramDefault: ([\d.]+)\)')
    out = {}
    for m in pat.findall(src):
        out[m[0]] = dict(template=m[1], phenomenon=m[2],
                         colorStart=int(m[3], 16), colorEnd=int(m[4], 16),
                         particleLabel=m[5], paramName=m[6], paramUnit=m[7],
                         paramMin=float(m[8]), paramMax=float(m[9]),
                         paramDefault=float(m[10]))
    return out


def classify(exp, idx, text):
    if (exp["id"], idx) in OVERRIDES:
        a, p, sec = OVERRIDES[(exp["id"], idx)]
        return a, p, sec
    action, phen = "observeCompare", "none"
    for keys, a, p in RULES:
        if any(k in text for k in keys):
            action, phen = a, p
            break
    # 现象按步骤原文微调(仅当规则现象较泛)
    if phen in ("colorChange", "none", "bubbles"):
        for keys, p in PHEN_RULES:
            if any(k in text for k in keys):
                phen = p
                break
    if action == "observeCompare" and phen == "none" and (
            text.startswith(("加", "再加", "另取", "一份加", "另一份加", "各加", "分别加"))):
        action, phen = "pourTube", "colorChange"
    sec = []
    for keys, acts in SECONDARY:
        if any(k in text for k in keys):
            for a in acts:
                if a != action and a not in sec:
                    sec.append(a)
    return action, phen, sec[:2]


FORMULA_CN = {
    "HCl": "盐酸", "H₂SO₄": "硫酸", "HNO₃": "硝酸", "NaOH": "氢氧化钠",
    "KOH": "氢氧化钾", "NH₃": "氨", "Ca(OH)₂": "氢氧化钙", "BaCl₂": "氯化钡",
    "Na₂CO₃": "碳酸钠", "NaHCO₃": "碳酸氢钠", "CaCO₃": "碳酸钙",
    "AgNO₃": "硝酸银", "FeCl₃": "氯化铁", "FeCl₂": "氯化亚铁",
    "CuSO₄": "硫酸铜", "KMnO₄": "高锰酸钾", "H₂O₂": "双氧水",
    "CO₂": "二氧化碳", "SO₂": "二氧化硫", "Cl₂": "氯气", "O₂": "氧气",
    "H₂": "氢气", "Na": "钠", "Fe": "铁", "Cu": "铜", "Zn": "锌", "Al": "铝",
    "C₂H₅OH": "乙醇", "CH₃COOH": "乙酸", "KI": "碘化钾", "KSCN": "硫氰化钾",
    "NaCl": "氯化钠", "NH₄Cl": "氯化铵", "CaCl₂": "氯化钙", "MgCl₂": "氯化镁",
    "H₂S": "硫化氢", "NO₂": "二氧化氮", "Br₂": "溴", "I₂": "碘",
}


def equation_index(exp, text):
    """步骤与方程式对应: 现象词重叠 + 试剂中文名↔化学式互证打分;
    无证据返回 -1(不硬凑对应, 播放器改显实验总现象)。"""
    best, best_score = -1, 0
    for i, eq in enumerate(exp.get("equations", [])):
        note = eq.get("phenomenon", "")
        formula = eq.get("equation", "") + eq.get("ionic", "")
        score = sum(2 for w in ("沉淀", "气泡", "变红", "褪色", "浑浊", "晶体",
                                "气体", "溶解", "蓝色", "黄色", "黑色", "白色",
                                "复燃", "熄灭", "分层", "银镜")
                    if w in text and w in note)
        score += sum(3 for f, cn in FORMULA_CN.items()
                     if cn in text and f in formula)
        if score > best_score:
            best, best_score = i, score
    return best


def actor_for(exp, action, text):
    apps = exp.get("apparatus", [])
    want = {
        "weigh": ("天平",), "measureVolume": ("量筒", "容量瓶"),
        "dropperAdd": ("滴管",), "buretteTitrate": ("滴定管",),
        "filter": ("漏斗",), "distill": ("冷凝管", "蒸馏烧瓶"),
        "igniteLamp": ("酒精灯",), "heatLamp": ("酒精灯", "喷灯"),
        "phPaper": ("试纸",), "phMeter": ("pH计",),
        "thermometerRead": ("温度计",), "flameColor": ("铂丝", "酒精灯"),
        "electrolysis": ("电源", "电解槽", "电极"),
        "galvanicConnect": ("电流表", "导线"),
        "gasCollect": ("集气瓶",), "evaporate": ("蒸发皿",),
        "stir": ("玻璃棒",), "cutMetal": ("镊子", "小刀"),
    }.get(action, ())
    for w in want:
        for a in apps:
            if w in a:
                return a
    for a in apps:
        if a and a[:2] in text:
            return a
    return apps[0] if apps else "主反应器"


def main():
    check_only = "--check" in sys.argv
    data = json.loads(DATA.read_text(encoding="utf-8"))
    exps = data["experiments"]
    configs = parse_configs()
    assert len(exps) == 111, len(exps)
    assert len(configs) == 111, len(configs)

    out_exps, action_use, phen_use, generic = [], Counter(), Counter(), []
    total_steps = eq_mapped = 0
    for exp in exps:
        cfg = configs[exp["id"]]
        steps = []
        for i, text in enumerate(exp["steps"]):
            action, phen, sec = classify(exp, i, text)
            name, dur, automation, desc = ACTIONS[action]
            eq_idx = equation_index(exp, text)
            if eq_idx >= 0:
                eq_mapped += 1
            action_use[action] += 1
            phen_use[phen] += 1
            if action == "observeCompare":
                generic.append(f"{exp['id']}#{i+1} {exp['name']}: {text}")
            steps.append({
                "index": i, "text": zh_punct(text), "action": action,
                "actionName": name, "secondary": sec,
                "phenomenon": phen, "phenomenonName": zh_punct(PHENOMENA[phen]),
                "actor": zh_punct(actor_for(exp, action, text)),
                "automation": automation, "duration": dur, "caption": zh_punct(desc),
                "equationIndex": eq_idx,
            })
            total_steps += 1
        out_exps.append({
            "id": exp["id"], "name": exp["name"], "category": exp["category"],
            "template": cfg["template"], "scenePhenomenon": cfg["phenomenon"],
            "colorStart": cfg["colorStart"], "colorEnd": cfg["colorEnd"],
            "paramName": cfg["paramName"], "paramUnit": cfg["paramUnit"],
            "paramMin": cfg["paramMin"], "paramMax": cfg["paramMax"],
            "paramDefault": cfg["paramDefault"],
            "totalDuration": round(sum(s["duration"] for s in steps), 1),
            "steps": steps,
        })

    doc = {
        "version": 2,
        "generatedBy": "scripts/gen_step_choreography.py",
        "experimentCount": len(out_exps), "stepCount": total_steps,
        "actionLibrary": [
            {"id": k, "name": v[0], "duration": v[1], "automation": v[2],
             "caption": zh_punct(v[3]), "usedSteps": action_use.get(k, 0)}
            for k, v in ACTIONS.items()],
        "experiments": out_exps,
    }
    print(f"experiments={len(out_exps)} steps={total_steps} "
          f"actionsUsed={len([k for k,v in action_use.items() if v])}/{len(ACTIONS)} "
          f"phenomenaUsed={len(phen_use)} equationMappedSteps={eq_mapped}")
    print("action use:", dict(action_use.most_common()))
    print("phenomenon use:", dict(phen_use.most_common()))
    print(f"generic observeCompare steps={len(generic)}")
    for g in generic:
        print("  GENERIC", g)
    if check_only:
        old = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() else None
        print("check:", "MATCH" if old == doc else "DIFFERS (rerun without --check)")
        return 0 if old == doc else 1
    OUT.write_text(json.dumps(doc, ensure_ascii=False, indent=1), encoding="utf-8")
    print("wrote", OUT, OUT.stat().st_size, "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
