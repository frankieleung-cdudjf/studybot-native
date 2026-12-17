#!/usr/bin/env python3
"""Apply the PhysX line-D content audit to the five shared JSON files.

The audit was performed question by question before this script was
written.  This script records the resulting repairs reproducibly:
original replacements for mismatched questions, topic retagging,
stem/option/analysis repairs, source/internal wording cleanup,
hand-specified figure replacement, and fraction normalization.
"""

from __future__ import annotations

import json
import re
import shutil
from collections import Counter
from pathlib import Path

from physx_figures import build_figures, build_original_figures
from physx_fraction_normalize import normalize_document

ROOT = Path(__file__).resolve().parents[1]
SHARED = ROOT / "phys-app" / "shared"
IOS_RESOURCES = ROOT / "phys-app" / "ios" / "PhysLab" / "Resources"
FILES = [
    "phys-data",
    "phys-examples",
    "phys-exam-analysis",
    "phys-diy",
    "phys-steps",
]
ORIGINAL_SOURCE = "原创题（PhysX内容线自创）"


def load(name: str):
    return json.loads((SHARED / f"{name}.json").read_text(encoding="utf-8"))


def save(name: str, document) -> None:
    indent = 2 if name == "phys-data" else 1
    text = json.dumps(document, ensure_ascii=False, indent=indent) + "\n"
    (SHARED / f"{name}.json").write_text(text, encoding="utf-8")
    (IOS_RESOURCES / f"{name}.json").write_text(text, encoding="utf-8")


def replace_example(examples, index, stem, options, answer, analysis,
                    difficulty=None):
    example = examples[index]
    example["stem"] = stem
    example["options"] = options
    example["answer"] = answer
    example["analysis"] = analysis
    example["source"] = ORIGINAL_SOURCE
    example["bankId"] = f"original-{example['topicKey']}-{index:03d}"
    if difficulty is not None:
        example["difficulty"] = difficulty


def apply_original_replacements(examples) -> int:
    replacements = [
        (37,
         "如图所示，用细线悬挂小球组成单摆，摆长 L=1.00 m。将小球拉离平衡位置一个小角度后由静止释放，测得它完成 30 次全振动所用的时间为 60 s，取 π²≈9.87。下列说法正确的是（）",
         ["单摆周期为 0.50 s", "当地重力加速度约为 9.87 m·s⁻²",
          "摆长变为原来的 4 倍时，周期变为原来的 4 倍",
          "换用质量更大的小球，周期明显增大"],
         "B",
         "周期 T=60⁄30 s=2.0 s，A 错误。由 T=2π√(L⁄g) 得 g=4π²L⁄T²≈9.87 m·s⁻²，B 正确。周期与摆长平方根成正比，摆长变为 4 倍时周期变为 2 倍，C 错误。小摆角下周期与摆球质量无关，D 错误。故选 B。",
         1),
        (48,
         "如图所示，热敏电阻 Rₜ 的阻值随温度升高而减小，它与定值电阻 R₀ 串联后接在恒定电源两端，电压表测 R₀ 两端电压。当环境温度升高时，下列说法正确的是（）",
         ["电路中的电流减小", "R₀ 两端电压减小", "Rₜ 两端电压减小",
          "Rₜ 消耗的功率一定增大"],
         "C",
         "温度升高时 Rₜ 减小，总电阻减小，电流增大，A 错误。R₀ 两端电压 U₀=IR₀ 增大，B 错误。电源电压恒定，Rₜ 两端电压 Uₜ=E−U₀ 减小，C 正确。Rₜ 的功率同时受电流增大和阻值减小影响，不能断定一定增大，D 错误。故选 C。",
         1),
        (49,
         "如图所示，水平传送带以 4 m·s⁻¹ 的速度匀速运动。质量为 2 kg 的物块以零初速度轻放在传送带左端，物块与传送带间的动摩擦因数为 0.20，取 g=10 m·s⁻²，传送带足够长。物块从放上到与传送带共速的过程中，下列说法正确的是（）",
         ["物块加速度大小为 4 m·s⁻²", "物块加速时间为 2 s",
          "物块对地位移为 8 m", "物块相对传送带滑动的距离为 8 m"],
         "B",
         "滑动摩擦力使物块加速，a=μg=2 m·s⁻²，A 错误。共速时间 t=v⁄a=2 s，B 正确。物块对地位移 x=(1⁄2)at²=4 m，C 错误。传送带位移为 vt=8 m，相对滑动距离为 8 m−4 m=4 m，D 错误。故选 B。",
         2),
        (54,
         "如图所示，质量为 0.50 kg 的小球系在长为 0.50 m 的轻绳一端，在竖直平面内做圆周运动。小球通过最高点时速度大小为 3.0 m·s⁻¹，取 g=10 m·s⁻²。下列说法正确的是（）",
         ["最高点绳的拉力为 4.0 N", "最高点绳的拉力为 14 N",
          "小球通过最高点的最小速度为 0", "小球在最高点只受重力"],
         "B",
         "最高点由重力和绳拉力共同提供向心力：mg+T=mv²⁄R。代入数据得 5+T=0.50×9⁄0.50=9，解得 T=14 N，B 正确、A 错误。绳模型最高点最小速度为 √(gR)，不是 0，C 错误。此时绳有拉力，D 错误。故选 B。",
         2),
        (60,
         "如图所示，质量为 0.40 kg 的小球固定在长为 0.50 m 的轻杆一端，在竖直平面内做圆周运动。小球通过最高点时速度大小为 1.0 m·s⁻¹，取 g=10 m·s⁻²。下列说法正确的是（）",
         ["杆对小球的作用力方向向下，大小为 3.2 N",
          "杆对小球的作用力方向向上，大小为 3.2 N",
          "杆对小球的作用力为零",
          "小球不可能以该速度通过最高点"],
         "B",
         "最高点所需向心力为 mv²⁄R=0.40×1⁄0.50 N=0.80 N，小于重力 mg=4.0 N。因此轻杆必须向上支撑小球，支持力大小为 4.0 N−0.80 N=3.2 N。杆模型最高点速度可以小于 √(gR)，甚至为零。故选 B。",
         2),
        (64,
         "如图所示，质量分别为 m 和 2m 的两颗恒星组成双星系统，两星中心相距 3L。两星绕共同质心做匀速圆周运动，不考虑其他天体影响。下列说法正确的是（）",
         ["两星的轨道半径均为 1.5L", "质量为 m 的恒星轨道半径为 2L",
          "质量为 2m 的恒星线速度较大", "两星的角速度之比为 2∶1"],
         "B",
         "质心位置满足 mr₁=2mr₂，且 r₁+r₂=3L，解得质量为 m 的恒星轨道半径 r₁=2L，质量为 2m 的恒星轨道半径 r₂=L，A 错误、B 正确。双星角速度和周期相同，D 错误。由 v=ωr 可知质量为 m 的恒星线速度较大，C 错误。故选 B。",
         2),
        (67,
         "如图所示，卫星先在半径为 r 的圆轨道上运行，随后进入近地点半径为 r、远地点半径为 2r 的椭圆转移轨道。下列说法正确的是（）",
         ["转移轨道周期小于半径为 r 的圆轨道周期",
          "卫星在转移轨道近地点的速度小于原圆轨道速度",
          "卫星在转移轨道远地点的速度小于半径为 2r 的圆轨道速度",
          "卫星在转移轨道上机械能守恒，因此速率处处不变"],
         "C",
         "转移轨道半长轴为 1.5r，大于 r，周期大于原圆轨道周期，A 错误。进入转移轨道需在近地点加速，近地点速度大于原圆轨道速度，B 错误。远地点速度小于半径为 2r 的圆轨道速度，还需再次加速才能进入该圆轨道，C 正确。椭圆轨道上动能与引力势能相互转化，速率变化，D 错误。故选 C。",
         2),
        (82,
         "如图所示，物块静止在倾角为 37° 的固定斜面上，物块与斜面间的动摩擦因数为 0.50，最大静摩擦力等于滑动摩擦力。取 g=10 m·s⁻²，sin37°=0.60，cos37°=0.80。释放物块后，下列说法正确的是（）",
         ["物块保持静止", "物块沿斜面向下加速，加速度大小为 2 m·s⁻²",
          "物块受到的摩擦力方向沿斜面向下",
          "物块加速度大小为 6 m·s⁻²"],
         "B",
         "重力沿斜面分力为 mg sin37°=0.60mg，最大静摩擦力为 μmg cos37°=0.40mg，前者较大，物块下滑，A 错误。滑动摩擦力沿斜面向上，C 错误。由 mg sin37°−μmg cos37°=ma 得 a=10×(0.60−0.40) m·s⁻²=2 m·s⁻²，B 正确、D 错误。故选 B。",
         2),
        (91,
         "如图所示，劲度系数为 200 N·m⁻¹ 的轻弹簧一端固定，另一端连接物块。弹簧伸长量为 0.10 m 时，下列说法正确的是（）",
         ["弹簧弹力大小为 2.0 N", "弹簧弹性势能为 1.0 J",
          "弹簧弹力大小为 2000 N", "弹簧弹性势能为 10 J"],
         "B",
         "由胡克定律 F=kx=200×0.10 N=20 N，A、C 错误。弹性势能 Eₚ=(1⁄2)kx²=(1⁄2)×200×0.10² J=1.0 J，B 正确、D 错误。故选 B。",
         1),
        (119,
         "如图所示，质量为 2 kg 的物块放在水平地面上，物块与地面间的静摩擦因数为 0.40、动摩擦因数为 0.30，取 g=10 m·s⁻²。用水平推力推物块，下列说法正确的是（）",
         ["推力为 5 N 时，物块所受静摩擦力为 8 N",
          "推力为 5 N 时，物块保持静止，静摩擦力为 5 N",
          "推力为 10 N 时，物块所受滑动摩擦力为 10 N",
          "推力为 10 N 时，物块加速度大小为 5 m·s⁻²"],
         "B",
         "最大静摩擦力为 μₛmg=8 N。推力为 5 N 时物块静止，静摩擦力与推力等大，为 5 N，A 错误、B 正确。推力为 10 N 时物块滑动，滑动摩擦力为 μₖmg=6 N，C 错误。加速度 a=(10−6)⁄2 m·s⁻²=2 m·s⁻²，D 错误。故选 B。",
         2),
        (121,
         "如图所示，质量为 m 的小球用轻绳悬挂，水平力 F 作用在小球上并缓慢增大，小球在每一位置都可视为平衡，绳与竖直方向夹角为 θ。下列说法正确的是（）",
         ["θ 保持不变", "绳的拉力保持不变", "tanθ=F⁄(mg)",
          "绳的拉力等于 mg"],
         "C",
         "小球受重力 mg、水平力 F 和绳拉力 T，三力平衡。水平方向 T sinθ=F，竖直方向 T cosθ=mg，两式相除得 tanθ=F⁄(mg)，C 正确。F 增大时 θ 和 T 都增大，A、B、D 错误。故选 C。",
         2),
        (130,
         "如图所示，质量为 60 kg 的人站在电梯内的体重计上，取 g=10 m·s⁻²。下列说法正确的是（）",
         ["电梯以 2 m·s⁻² 加速上升时，体重计示数为 480 N",
          "电梯以 2 m·s⁻² 加速上升时，体重计示数为 720 N",
          "电梯匀速上升时，体重计示数为 720 N",
          "电梯自由下落时，体重计示数为 600 N"],
         "B",
         "加速上升时由 N−mg=ma 得 N=m(g+a)=60×12 N=720 N，A 错误、B 正确。匀速上升时 N=mg=600 N，C 错误。自由下落时 N=0，D 错误。故选 B。",
         1),
        (147,
         "如图所示，质量为 1000 kg 的汽车以恒定功率 60 kW 在水平路面启动，行驶阻力恒为 2000 N。下列说法正确的是（）",
         ["汽车最大速度为 20 m·s⁻¹",
          "汽车速度为 10 m·s⁻¹ 时，牵引力为 6000 N",
          "汽车速度为 10 m·s⁻¹ 时，加速度为 6 m·s⁻²",
          "汽车启动过程中加速度保持不变"],
         "B",
         "最大速度时牵引力等于阻力，vₘ=P⁄f=60000⁄2000 m·s⁻¹=30 m·s⁻¹，A 错误。速度为 10 m·s⁻¹ 时牵引力 F=P⁄v=6000 N，B 正确。加速度 a=(F−f)⁄m=4 m·s⁻²，C 错误。速度增大时牵引力减小，加速度减小，D 错误。故选 B。",
         2),
        (158,
         "如图所示，用打点计时器和纸带验证机械能守恒定律。重物带动纸带自由下落，纸带上相邻计数点的时间间隔为 T，B、C、D 为连续计数点，BC、CD 间距离分别为 x₁、x₂。下列说法正确的是（）",
         ["C 点速度大小为 (x₁+x₂)⁄T",
          "C 点速度大小为 (x₁+x₂)⁄(2T)",
          "实验中必须测出重物质量才能验证机械能守恒",
          "由于阻力存在，重物动能增加量通常大于重力势能减少量"],
         "B",
         "C 点瞬时速度近似等于 B、D 两点间的平均速度，vC=(x₁+x₂)⁄(2T)，A 错误、B 正确。机械能守恒表达式两边质量可约去，不必测质量，C 错误。阻力做负功，动能增加量通常小于重力势能减少量，D 错误。故选 B。",
         2),
        (173,
         "如图所示为一弹簧振子的位移—时间图像，振幅为 10 cm，周期为 0.40 s，t=0 时振子位于正最大位移处。下列说法正确的是（）",
         ["振子振动方程为 x=10sin5πt（cm）",
          "t=0.10 s 时振子速度为零",
          "t=0.20 s 时振子位于负最大位移处",
          "振子频率为 0.40 Hz"],
         "C",
         "角频率 ω=2π⁄T=5π rad·s⁻¹，初相位对应余弦函数，振动方程为 x=10cos5πt（cm），A 错误。t=0.10 s 为四分之一周期，振子过平衡位置，速度最大，B 错误。t=0.20 s 为半周期，振子位于负最大位移处，C 正确。频率 f=1⁄T=2.5 Hz，D 错误。故选 C。",
         1),
        (222,
         "如图所示，电荷量为 q、质量为 m 的带电粒子以速度 v 垂直射入磁感应强度为 B 的匀强磁场，不计重力。下列说法正确的是（）",
         ["粒子做匀加速直线运动", "粒子轨道半径为 mv⁄(qB)",
          "粒子动能不断增大", "粒子运动周期与速度 v 成正比"],
         "B",
         "洛伦兹力始终垂直于速度，只改变速度方向，不改变速率和动能，粒子做匀速圆周运动，A、C 错误。由 qvB=mv²⁄r 得 r=mv⁄(qB)，B 正确。周期 T=2πm⁄(qB)，与速度无关，D 错误。故选 B。",
         2),
        (224,
         "如图所示，带电粒子垂直射入宽度为 d 的有界匀强磁场，粒子在磁场中的轨道半径为 2d，并从磁场另一侧射出，不计重力。粒子速度方向偏转的角度为（）",
         ["15°", "30°", "45°", "60°"],
         "B",
         "粒子在磁场中做圆周运动，入射点与出射点沿入射方向的距离为磁场宽度 d。由几何关系 sinθ=d⁄r=d⁄(2d)=1⁄2，得速度偏转角 θ=30°。故选 B。",
         2),
        (271,
         "关于热力学第二定律，下列说法正确的是（）",
         ["热量可以自发地从低温物体传到高温物体",
          "热机效率可以达到 100%",
          "一切与热现象有关的宏观自然过程都具有方向性",
          "气体向真空自由膨胀时，熵保持不变"],
         "C",
         "热量不能自发地从低温物体传到高温物体，A 错误。热机必须向低温热源放出部分热量，效率不可能达到 100%，B 错误。一切与热现象有关的宏观自然过程都具有方向性，C 正确。气体自由膨胀是不可逆过程，熵增大，D 错误。故选 C。",
         1),
    ]
    for item in replacements:
        replace_example(examples, *item)
    return len(replacements)


def append_molecular_originals(examples) -> int:
    additions = [
        {
            "id": "phys-ex-molecular-theory-original-01",
            "topicKey": "molecular-theory",
            "topicTitle": "分子动理论",
            "stem": "如图所示，在油膜法测分子直径实验中，将体积为 V 的纯油酸滴在水面上，形成面积为 S 的单分子油膜。下列说法正确的是（）",
            "options": [
                "油酸分子直径约为 V⁄S",
                "油酸分子直径约为 S⁄V",
                "油膜面积越大，测得的分子直径一定越大",
                "实验中不需要把油酸稀释成酒精溶液",
            ],
            "answer": "A",
            "analysis": "把单分子油膜看作厚度等于分子直径的薄层，由 V=Sd 得 d=V⁄S，A 正确、B 错误。面积由油酸体积和分子大小共同决定，不能只凭面积判断直径，C 错误。稀释是为了使一滴溶液中纯油酸体积足够小，便于形成单分子层，D 错误。故选 A。",
            "figure": None,
            "source": ORIGINAL_SOURCE,
            "bankId": "original-molecular-oil-film",
            "difficulty": 1,
        },
        {
            "id": "phys-ex-molecular-theory-original-02",
            "topicKey": "molecular-theory",
            "topicTitle": "分子动理论",
            "stem": "如图所示，在显微镜下观察悬浮在水中的花粉颗粒，可以看到花粉颗粒做无规则运动。下列说法正确的是（）",
            "options": [
                "花粉颗粒的运动就是水分子的运动",
                "温度越高，布朗运动通常越明显",
                "花粉颗粒越大，布朗运动通常越明显",
                "布朗运动说明花粉颗粒分子在做无规则运动",
            ],
            "answer": "B",
            "analysis": "布朗运动是悬浮颗粒在液体分子撞击下表现出的无规则运动，不是液体分子本身的运动轨迹，A 错误。温度越高，液体分子热运动越剧烈，布朗运动越明显，B 正确。颗粒越大，受到的撞击越趋于平衡，布朗运动越不明显，C 错误。布朗运动反映的是液体分子的无规则热运动，D 错误。故选 B。",
            "figure": None,
            "source": ORIGINAL_SOURCE,
            "bankId": "original-molecular-brownian",
            "difficulty": 1,
        },
    ]
    existing = {example["id"]: example for example in examples}
    added = 0
    for addition in additions:
        if addition["id"] in existing:
            existing[addition["id"]].update(addition)
        else:
            examples.append(addition)
            added += 1
    return added


def retag_examples(examples) -> int:
    changes = [
        (205, "resistance-measurement", "电阻测量与电学实验"),
        (211, "electromagnetic-induction", "电磁感应"),
        (262, "ideal-gas", "理想气体与气体实验定律"),
        (263, "ideal-gas", "理想气体与气体实验定律"),
    ]
    for index, topic_key, topic_title in changes:
        examples[index]["topicKey"] = topic_key
        examples[index]["topicTitle"] = topic_title
    return len(changes)


def repair_examples(examples) -> int:
    """Repair truncated, ambiguous, or off-topic composite questions."""
    repairs = 0

    def set_fields(index, **fields):
        nonlocal repairs
        examples[index].update(fields)
        repairs += 1

    set_fields(
        7,
        stem="自行车发电机的线圈电阻为 2 Ω。车轮以某一转速 n 转动时，标有“12 V，6 W”的灯泡 L₁ 恰能正常发光。将 L₁ 更换为标有“24 V，6 W”的灯泡 L₂，车轮转速仍为 n。i. L₂ 两端的电压____。A. 大于 12 V B. 等于 12 V C. 小于 12 V。ii. L₂ 消耗的功率____。A. 大于 6 W B. 等于 6 W C. 小于 6 W",
        analysis="L₁ 的电阻 R₁=U₁²⁄P₁=24 Ω。L₁ 正常发光时发电机电动势有效值 E=12 V+6⁄12×2 V=13 V。L₂ 的电阻 R₂=24²⁄6 Ω=96 Ω，大于 R₁，分得的电压大于 12 V，i 选 A；但该电压小于 L₂ 的额定电压 24 V，故实际功率小于 6 W，ii 选 C。",
    )
    set_fields(
        18,
        stem="利用图示装置验证机械能守恒定律。打点计时器固定在铁架台上，使重物带动纸带从静止开始自由下落。某次实验得到一条纸带，部分计数点如图所示，相邻点间的时间间隔为 t，测得 B、C 点间距离为 x₁，C、D 点间距离为 x₂，则 C 点的速度大小为____，图中所示的纸带____与重物相连（选填“左端”或“右端”）。将点 E 对应重物所在的高度取为 0，测量纸带上各点到点 E 间的距离，由此获得各点对应重物所在的高度 h 和速度大小 v，绘制出 v²⁄2–h 图像。在误差允许范围内视为机械能守恒，则图中直线斜率表示的物理量是____。",
        answer="（x₁+x₂）⁄（2t），左端，−g",
        analysis="C 点速度近似等于 B、D 两点间的平均速度，vC=(x₁+x₂)⁄(2t)。纸带点距从左到右逐渐增大，说明左端先打点，纸带左端与重物相连。设 E 点速度为 v₀，由机械能守恒得 v²⁄2=v₀²⁄2−gh，所以 v²⁄2–h 图像斜率表示 −g。",
    )
    set_fields(
        20,
        stem="如图所示，打点计时器固定在铁架台上，使重物带动纸带从静止开始自由下落，利用此装置验证机械能守恒定律。①对于该实验，下列操作中对减小实验误差有利的是____。A. 重物选用质量和密度较大的金属锤 B. 两限位孔在同一竖直面内上下对正 C. 精确测量出重物的质量 D. 用手托稳重物，接通电源后撒手释放重物。②某实验小组将打点计时器接到 50 Hz 的交流电源上，得到一条完整的纸带。纸带上 O 点为打出的第一个点，重物下落高度应从纸带上计时点间的距离直接测出。利用下列测量值能完成验证机械能守恒定律的选项有____。A. OA、AD 和 EG 的长度 B. OC、BC 和 CD 的长度 C. BD、CF 和 EG 的长度 D. AC、BD 和 EG 的长度",
        answer="①AB；②BC",
        analysis="选用质量和密度较大的重物可减小阻力影响，两限位孔上下对正可减小摩擦，A、B 有利；验证式中质量可约去，不必精确测质量，C 无必要；释放前应让重物靠近打点计时器并保持纸带竖直，D 操作不规范。验证机械能守恒需要同时求出某点速度和对应下落高度，B、C 中的长度组合可以完成，A、D 不能同时给出所需量。故①选 AB，②选 BC。",
    )
    set_fields(
        22,
        stem="“探究加速度与力、质量的关系”实验：图甲是教材方案，小车在水平木板上由托盘砝码牵引；图乙是拓展方案：(i) 挂上托盘和砝码，改变木板倾角，使质量为 M 的小车拖着纸带沿木板匀速下滑；(ii) 取下托盘和砝码，测出其总质量为 m，让小车沿木板下滑，测出加速度 a；(iii) 改变砝码质量和木板倾角，多次测量，作 a-F 关系图。①纸带计数点 a、b、c、d、e、f 间均有四个点未画出，c、e 间距离对应 30.70 cm 与 38.10 cm 刻度，则打 d 点时小车速度 vd=____ m·s⁻¹（两位有效数字）。②需要满足条件 M≫m 的方案是____（选填“甲”“乙”或“甲和乙”）；在作 a-F 图像时，把 mg 作为 F 值的是____。",
        answer="①0.19 m·s⁻¹；②甲；甲和乙",
        analysis="相邻计数点时间间隔为 0.1 s，d 点速度 vd=(38.10−30.70)×10⁻²⁄(4×0.1) m·s⁻¹≈0.19 m·s⁻¹。甲方案用托盘和砝码重力近似绳拉力，需要 M≫m；乙方案由匀速条件确定等效合力，不需要该条件。两方案作 a-F 图像时都把 mg 作为 F 值。",
    )
    set_fields(
        41,
        stem="如图所示，用伏安法测量待测电阻 Rx 的阻值，M、N 间电压为 U₀ 并保持不变。选用三种不同规格的滑动变阻器，最大阻值分别是 R₁=5 Ω、R₂=20 Ω、R₃=200 Ω。从左向右移动滑片 P，研究待测电阻 Rx 两端的电压 U 与滑片滑动距离 L 的关系，获得相应的 U-L 数据结果。判断在使用图示电路测量 Rx 阻值的实验中，选择哪一种规格的滑动变阻器最合适，并简要说明理由。",
        answer="滑动变阻器 R₁ 最合适；使用 R₁ 时待测电阻两端电压随滑片移动近似线性变化，便于调节和读数。",
        analysis="比较三种滑动变阻器对应的 U-L 关系，R₁ 对应的电压随滑片移动变化最均匀，调节时电压增量便于控制；R₂、R₃ 对应的变化过陡或过缓，不便于精确调节。因此选择最大阻值为 5 Ω 的 R₁。",
    )
    set_fields(
        76,
        stem="如图所示，在水平桌面上放置一斜面，在桌边水平放置一块高度可调的木板。让钢球从斜面上同一位置由静止滚下，越过桌边后做平抛运动。当木板离桌面的竖直距离为 h 时，钢球在木板上的落点离桌边的水平距离为 x，则（）",
        options=[
            "钢球平抛初速度为 x√(g⁄(2h))",
            "钢球在空中飞行时间为 √(2h⁄g)",
            "增大 h，钢球撞击木板的速度方向不变",
            "减小 h，钢球落点离桌边的水平距离不变",
        ],
        answer="B",
        analysis="竖直方向 h=(1⁄2)gt²，得飞行时间 t=√(2h⁄g)，B 正确。水平方向 x=v₀t，得 v₀=x⁄t=x√(g⁄(2h))，A 错误。撞击时竖直分速度随 h 增大而增大，速度方向改变，C 错误。初速度不变时减小 h 会使飞行时间和水平距离减小，D 错误。故选 B。",
    )
    set_fields(
        86,
        options=[
            "vₓ-x 图为倾斜直线",
            "vₓ-x 图为水平直线",
            "vᵧ-y 图为二次曲线",
            "vᵧ-y 图为线性减小",
        ],
        analysis="物块沿光滑斜面向上做匀减速运动。水平方向满足 vₓ²=vₓ₀²+2aₓx，vₓ 随 x 按二次规律变化，不是倾斜直线，也不是水平直线，A、B 错误。竖直方向满足 vᵧ²=vᵧ₀²−2gy，vᵧ-y 图为二次曲线，C 正确、D 错误。故选 C。",
    )
    set_fields(
        142,
        options=[
            "GMm(k−1)⁄(2R)",
            "GMm(1−k)⁄(2kR)",
            "GMm(k−1)⁄R",
            "GMm(1−k)⁄(kR)",
        ],
        analysis="卫星圆轨道动能 Eₖ=GMm⁄(2r)。初态 r=R，末态 r=kR，由动能定理，合力做功 W=Eₖ₂−Eₖ₁=GMm⁄(2kR)−GMm⁄(2R)=GMm(1−k)⁄(2kR)。故选 B。",
    )
    set_fields(
        144,
        options=[
            "r=(a+b)⁄2",
            "r=(a+b)⁄2+R",
            "M=4π²r³⁄(GT²)",
            "M=4π²R³⁄(GT²)",
        ],
        analysis="甲的椭圆轨道半长轴为 ((a+R)+(b+R))⁄2=(a+b)⁄2+R。乙的圆轨道周期与甲相同，由开普勒第三定律，圆轨道半径 r 等于椭圆半长轴，故 r=(a+b)⁄2+R，A 错误、B 正确。对乙由 GMm⁄r²=m(4π²⁄T²)r 得 M=4π²r³⁄(GT²)，C 正确、D 错误。故选 BC。",
    )
    set_fields(
        139,
        stem="我国研制的“天问二号”探测器，任务是对伴地小行星及彗星交会等进行多目标探测。某同学提出探究方案，通过释放卫星绕小行星进行圆周运动，可测得小行星半径 R 和质量 M。为探测某自转周期为 T₀ 的小行星，卫星先在其同步轨道上运行，测得距离小行星表面高度为 h，接下来变轨到小行星表面附近绕其做匀速圆周运动，测得周期为 T₁。已知引力常量为 G，不考虑其他天体对卫星的引力，可根据以上物理量得到 R=a²∕³h⁄(b²∕³−a²∕³)，M=4π²R³⁄(Gc²)。下列选项正确的是（）",
        analysis="同步轨道半径为 R+h、周期为 T₀，表面附近轨道半径为 R、周期为 T₁。由万有引力提供向心力得 (R+h)³⁄R³=T₀²⁄T₁²，即 R+h=(T₀⁄T₁)²∕³R，解得 R=T₁²∕³h⁄(T₀²∕³−T₁²∕³)，故 a 为 T₁、b 为 T₀。再由 M=4π²R³⁄(GT₁²) 得 c 为 T₁。故选 A。",
    )
    set_fields(
        162,
        options=["ab⁄gb", "ab⁄bd", "ab⁄fh", "ab⁄hi"],
        analysis="小球速率不变，在拐点处速度方向转过 90°，动量变化量大小为 √2mv，合力冲量与动量大小之比为 √2。设正方形边长为 L，则 ab=L⁄√2，gb=L⁄2，所以 ab⁄gb=√2。故选 A。",
    )
    set_fields(
        172,
        stem="弹簧振子沿 x 轴做简谐运动，零时刻向右经过 A 点，2 s 后第一次到达 B 点。A、B 两点关于平衡位置对称，经过 A、B 时速度大小相等，2 s 内路程为 0.4 m。求周期与振幅。",
    )
    set_fields(
        176,
        answer="（1）λ₁=0.5 m，λ₂=1 m；（2）2 μm，−√2⁄2 μm；（3）1⁄340 s",
        analysis="（1）由波形图读得 λ₁=0.5 m，λ₂=1 m。（2）x=0 处两列波均处于波峰，叠加位移为 1 μm+1 μm=2 μm；x=0.375 m 处两列波的位移分别为 0 和 −√2⁄2 μm，叠加位移为 −√2⁄2 μm。（3）T₁=λ₁⁄v=1⁄680 s，T₂=λ₂⁄v=1⁄340 s=2T₁，叠加后的周期为 1⁄340 s。",
    )
    set_fields(
        181,
        stem="沙漠中的蝎子能感受来自地面震动的纵波和横波。某波源同时产生纵波与横波，已知纵波速度大于横波速度，频率相同，则纵波波长____横波波长（填“大于”“小于”或“等于”）。若波源震动后，蝎子感知到纵波与横波的振动间隔为 Δt，纵波速度为 v₁，横波速度为 v₂，则波源与蝎子的距离为____。",
    )
    set_fields(
        182,
        stem="静电场可以用电场线和等势面形象描述。a. 根据电场强度定义和库仑定律推导出点电荷 Q 的场强表达式；b. 点电荷电场线和等势面分布如图所示，等势面 S₁、S₂ 到点电荷的距离分别为 r₁、r₂，电场线疏密反映场强大小，计算 S₁、S₂ 上单位面积通过的电场线条数之比 N₁⁄N₂。",
        answer="a. E=kQ⁄r²；b. N₁⁄N₂=r₂²⁄r₁²",
        analysis="点电荷场强由库仑定律和场强定义得 E=kQ⁄r²。单位面积通过的电场线条数与场强成正比，所以 N₁⁄N₂=E₁⁄E₂=(kQ⁄r₁²)⁄(kQ⁄r₂²)=r₂²⁄r₁²。",
    )
    set_fields(
        196,
        options=[
            "极板间电势差减小",
            "电容器的电容增大",
            "极板间电场强度增大",
            "电容器储存能量增大",
        ],
        analysis="保持电荷量 Q 不变。极板间距 d 增大时，由 C=εS⁄(4πkd) 知电容减小；由 U=Q⁄C 知极板间电势差增大，A、B 错误。场强 E=U⁄d=4πkQ⁄(εS)，与 d 无关，C 错误。移动极板需克服电场力做功，电容器储存能量增大，D 正确。故选 D。",
    )
    set_fields(
        263,
        stem="如图所示，在平台上固定安装一个内壁光滑的绝热汽缸，缸内被绝热活塞封闭有一定质量的理想气体。活塞处于位置 1 时被锁定，抽气后气体处于状态 A；解除锁定，活塞移至位置 2 处时再次被锁定；接着用电阻丝为气体加热，直至气体达到状态 B。已知状态 A 时压强 pA=9×10⁵ Pa、体积 VA=20 L、温度 TA=300 K，状态 B 时压强 pB=1.5×10⁵ Pa、体积 VB=18 L。（1）求状态 B 时的温度 TB；（2）从状态 A 到状态 B，气体内能增加 ΔU=2.2×10³ J，电阻丝为气体提供的热量 Q=1.8×10³ J，求外界对气体做的功 W；（3）气体处于状态 B 时，让平台匀速上升，则气体的内能____（选填“增大”“减小”或“不变”）；相对于汽缸，向上运动的分子数目____（选填“明显大于”“明显小于”或“近似等于”）向下运动的分子数目。",
        analysis="（1）由理想气体状态方程 pAVA⁄TA=pBVB⁄TB，得 TB=pBVBTA⁄(pAVA)=45 K。（2）由热力学第一定律 ΔU=W+Q，得 W=ΔU−Q=400 J。（3）平台匀速上升是宏观机械运动，不改变气体温度，内能不变；分子无规则热运动各向同性，向上与向下运动的分子数目近似相等。",
    )
    set_fields(
        273,
        stem="如图所示，竖直汽缸内用质量为 m、横截面积为 S 的活塞封闭一定量理想气体，活塞上方有竖直向下的外力 F，大气压强为 p₀。缓慢加热气体，使其热力学温度变为原来的两倍，同时调节外力 F 使气体体积减小。下列说法正确的是（）",
        options=[
            "外力 F 保持不变",
            "外力 F 增大",
            "气体对外界做正功",
            "气体压强变为原来的两倍",
        ],
        analysis="温度变为原来的 2 倍而体积减小，由 pV⁄T 为常量可知压强增大到原来的 2 倍以上，D 错误。活塞平衡时 pS=p₀S+mg+F，p 增大而 p₀、m、g 不变，所以外力 F 增大，A 错误、B 正确。体积减小，外界对气体做正功，气体对外界做负功，C 错误。故选 B。",
    )
    set_fields(
        282,
        stem="玻尔氢原子能级示意图如图所示。处于 n=3 能级的原子向低能级跃迁，会产生三种频率为 ν₃₁、ν₃₂、ν₂₁ 的光，下标数字表示相应的能级。已知普朗克常量为 h，光速为 c。下列说法正确的是（）",
        options=[
            "频率为 ν₃₁ 的光，其动量为 (E₃−E₁)⁄(hc)",
            "频率为 ν₃₁ 和 ν₂₁ 的两种光分别射入同一光电效应装置，均产生光电子，其最大初动能之差为 hν₃₂",
            "频率为 ν₃₁ 和 ν₂₁ 的两种光分别射入双缝间距为 d、双缝到屏距离为 L 的干涉装置，产生的干涉条纹间距之差为 Lc⁄(dν₃₂)",
            "若原子由 n=3 跃迁至 n=4 能级，入射光的频率 ν′₃₄＞(E₄−E₃)⁄h",
        ],
        analysis="hν₃₁=E₃−E₁，光子动量 p=h⁄λ=hν₃₁⁄c=(E₃−E₁)⁄c，A 错误。两种光照射同一金属时最大初动能之差为 hν₃₁−hν₂₁=hν₃₂，B 正确。条纹间距 Δx=Lλ⁄d=Lc⁄(dν)，两种光的间距之差不是 Lc⁄(dν₃₂)，C 错误。由 n=3 跃迁至 n=4 需吸收光子，频率应等于 (E₄−E₃)⁄h，D 错误。故选 B。",
    )
    set_fields(
        285,
        stem="氢原子从 n=4、6 的能级向 n=2 的能级跃迁时分别发出光 P、Q。甲图为棱镜色散装置，乙图为玻璃棒导光，丙图为干涉条纹，丁图为光电效应最大初动能与入射光频率的关系。则（）",
    )
    set_fields(
        290,
        stem="已知某放射性物质的核反应方程为 ¹⁷₉F→¹⁷₈O+⁰₁e+⁰₀νe，该物质的半衰期为 110 min。下列说法正确的是（）",
        options=[
            "该物质是 ¹⁷₈O",
            "该反应是核聚变",
            "1 g 该物质经过 110 min 后剩余 0.5 g",
            "⁰₀νe 可以在磁场中偏转",
        ],
        analysis="反应物为 ¹⁷₉F，A 错误。该过程是 β⁺ 衰变，不是核聚变，B 错误。110 min 为一个半衰期，1 g 该物质剩余 0.5 g，C 正确。中微子不带电，不能在磁场中偏转，D 错误。故选 C。",
    )
    return repairs


SOURCE_REPLACEMENTS = [
    ("小红书公开帖", "公开模拟题"),
    ("小红书19批", "公开模拟题"),
    ("小红书", "公开模拟题"),
    ("夜雨聆风学习网", "公开学习资料"),
    ("夜雨聆风全文", "公开资料"),
    ("夜雨聆风", "公开资料"),
    ("DOC985", "公开学习资料"),
    ("titleROC LaTeX 源码", "公开试卷"),
    ("titleROC学生卷", "公开试卷"),
    ("titleROC", "公开试卷"),
    ("本地试卷PDF", "公开试卷"),
    ("高考直通车公开网页全文", "公开模拟题"),
    ("公开网页全文", "公开资料"),
    ("21世纪教育网", "公开学习资料"),
    ("多练网", "公开学习资料"),
    ("zizzs公开全卷PDF", "公开试卷"),
    ("zizzs", "公开试卷"),
    ("dx13教材89", "教材习题"),
    ("dx13", "教材习题"),
    ("北京高考在线（gaokzx）", "公开模拟题"),
    ("gaokzx", "公开模拟题"),
    ("自理综抽离", "理综物理部分"),
    ("解析版", "公开资料"),
    ("教师版", "公开资料"),
    ("学生卷", "公开试卷"),
    ("参考答案自制复算", "参考答案"),
    ("含官方参考答案解析", "含参考答案"),
    ("无答案，参考答案", "参考答案"),
]


def clean_source(source: str) -> str:
    original = source
    source = re.sub(r"(\d{4})·(\d{4})⁻¹学年度", r"\1-\2学年度", source)
    source = re.sub(r"(\d{4})·(\d{4})⁻¹学年", r"\1-\2学年", source)
    for old, new in SOURCE_REPLACEMENTS:
        source = source.replace(old, new)
    source = re.sub(r"2024-hunan-student\.pdf（公开试卷）", "2024年湖南卷物理", source)
    source = re.sub(r"2024-fujian-student\.pdf（公开试卷）", "2024年福建卷物理", source)
    source = source.replace(".pdf", "")
    source = source.replace("真题库·", "真题·").replace("模拟题库·", "模拟题·")
    source = re.sub(r"（公开资料，公开资料）", "（公开资料）", source)
    source = re.sub(r"（公开试卷）", "", source)
    source = re.sub(r"\s+", " ", source).strip()
    return source


def clean_bank_id(bank_id: str) -> str:
    cleaned = bank_id
    cleaned = re.sub(r"xhs19", "public", cleaned, flags=re.I)
    cleaned = re.sub(r"xhs29", "public", cleaned, flags=re.I)
    cleaned = re.sub(r"DOC985", "public", cleaned, flags=re.I)
    cleaned = re.sub(r"dx13", "textbook", cleaned, flags=re.I)
    return cleaned


INTERNAL_PATTERNS = [
    (r"与原答案双验一致。", ""),
    (r"与原参考答案双验一致。", ""),
    (r"独立求解与原答案册双验一致。", ""),
    (r"独立求解与原答案一致：", ""),
    (r"独立求解与原答案一致。", ""),
    (r"独立复算一致。", ""),
    (r"原答案一致，独立复算一致。", ""),
    (r"原答案一致。", ""),
    (r"，与原答案一致", ""),
    (r"（与原答案一致）", ""),
    (r"官方参考答案如上。复算：", ""),
    (r"官方参考答案", "参考答案"),
    (r"官方答案", "参考答案"),
    (r"（轨迹图见教师版答案解析。）", "（轨迹如图所示。）"),
    (r"（教师版解析中[^）]*）", ""),
    (r"\(图按解析所述疏密关系重绘\)", ""),
    (r"（图按解析所述疏密关系重绘）", ""),
    (r"注：本题只涉及[^。]*。", ""),
    (r"（\s*figs·[^）]*）", ""),
    (r"figs·[^\s，。；）]+", ""),
    (r"原答案一致[，。]?", ""),
    (r"独立复算一致[，。]?", ""),
    (r"独立求解：", ""),
    (r"独立求解", ""),
]


def clean_internal_text(text: str) -> str:
    for pattern, replacement in INTERNAL_PATTERNS:
        text = re.sub(pattern, replacement, text)
    replacements = {
        "M_月": "M月", "r_月": "r月", "g_月": "g月", "v_月": "v月",
        "T_月": "T月", "v_地": "v地", "T_地": "T地", "g_地": "g地",
        "r_地": "r地", "I_安": "I安", "I_弹": "I弹", "F_浮": "F浮",
        "W_合": "W合", "W_非": "W非", "F_洛": "F洛",
        "B_上": "B上", "B_下": "B下", "r_上": "r上", "r_下": "r下",
        "cos60⁻¹°": "cos60°", "cos30⁻¹°": "cos30°",
        "10−2 s": "10⁻² s", "10−5 F": "10⁻⁵ F",
        "I0 = 103 A": "I₀=10³ A", "B = 4.6×10−3 T": "B=4.6×10⁻³ T",
        "𝑅 = 𝑛𝑅0": "R=nR₀", "𝑃 = 𝐼 2 𝑅 = 𝐼 2 𝑛𝑅0": "P=I²R=I²nR₀",
        "𝑃 = 102 × 30 × 0.01 = 30𝑊": "P=10²×30×0.01 W=30 W",
        "8.000×10³Ω": "8.0×10³ Ω",
    }
    for old, new in replacements.items():
        text = text.replace(old, new)
    text = re.sub(r"([A-Za-z])_([月地上下浮非洛合乙甲])", r"\g<1>\g<2>", text)
    text = re.sub(r"\s+([，。；：、）])", r"\1", text)
    text = re.sub(r"([（])\s+", r"\1", text)
    return text.strip()


def clean_examples(examples) -> Counter:
    counts = Counter()
    for example in examples:
        for field in ("stem", "answer", "analysis"):
            old = example[field]
            new = clean_internal_text(old)
            if new != old:
                counts[f"{field}_internal_cleaned"] += 1
            example[field] = new
        example["options"] = [clean_internal_text(option) for option in example["options"]]
        old_source = example["source"]
        example["source"] = clean_source(old_source)
        if example["source"] != old_source:
            counts["source_cleaned"] += 1
        old_bank = example["bankId"]
        example["bankId"] = clean_bank_id(old_bank)
        if example["bankId"] != old_bank:
            counts["bank_id_cleaned"] += 1
    return counts


def apply_figures(examples) -> Counter:
    counts = Counter()
    figures = build_figures()
    for index, figure in figures.items():
        examples[index]["figure"] = figure
        counts["figures_redrawn_or_added"] += 1
    for index in (177, 179, 259):
        if examples[index]["figure"] is not None:
            examples[index]["figure"] = None
            counts["misleading_figures_removed"] += 1
    # Retained figures: normalize unit slashes and damaged labels in SVG text.
    figure_text_replacements = {
        "相邻点距 / cm：9.80": "纸带点距逐渐增大",
        "g=9.80m/s²": "g=9.80 m·s⁻²",
        "L=11.5m，m=10kg，v₀=5.0m/s，μ=0.10": "L=11.5 m，m=10 kg，v₀=5.0 m·s⁻¹，μ=0.10",
        "II / III": "II、III",
        "球上方数字为时刻 / s": "球上方数字为时刻（s）",
        "x/cm": "x·cm⁻¹",
        "F/N": "F·N⁻¹",
        "t/s": "t·s⁻¹",
        "x/m": "x·m⁻¹",
        "v/(m·s⁻¹)": "v·m⁻¹·s",
        "v=9 m/s": "v=9 m·s⁻¹",
        "地球 / P": "地球、P",
        "相邻点距 / cm：2.56，4.00，50.66，57.86": "B、P 点相邻点距（cm）",
        "相邻点距 / cm：1.00，0.1925，0.02，9.8": "OB=0.1925 m，点距向右增大",
        "m=1.00kg，g=9.8m/s²，质量为m": "m=1.00 kg，g=9.8 m·s⁻²",
        "y甲/μm": "y甲·μm⁻¹",
        "y乙/μm": "y乙·μm⁻¹",
        "开关 1/2": "开关 1、2",
        "S₁ 合金丝支路 / S₂ 电阻箱支路": "S₁ 合金丝支路、S₂ 电阻箱支路",
        "A=9×105，A=20，A=300，B=1.5×105": "状态 A：pA=9×10⁵ Pa，VA=20 L，TA=300 K",
    }
    for example in examples:
        if example["figure"]:
            figure = example["figure"]
            for old, new in figure_text_replacements.items():
                figure = figure.replace(old, new)
            # SVG text has no stacked-fraction layout; a visible slash is
            # clearer in figure labels than the tiny fraction-slash glyph.
            figure = figure.replace("⁄", "/")
            example["figure"] = figure
            counts["figure_text_normalized"] += 1
    original_figures = build_original_figures()
    for example in examples:
        if example["bankId"] in original_figures:
            example["figure"] = original_figures[example["bankId"]].replace("⁄", "/")
            counts["appended_original_figures"] += 1
    return counts


def update_topic_counts(document) -> None:
    counts = Counter(example["topicKey"] for example in document["examples"])
    for topic in document["topics"]:
        topic["count"] = counts[topic["topicKey"]]


def repair_phys_data(data) -> Counter:
    counts = Counter()
    checkpoints = data["checkpoints"]
    # 运动的合成与分解属于必修第二册抛体运动章。
    if checkpoints[10]["chapterId"] != "b2c1":
        checkpoints[10]["chapterId"] = "b2c1"
        counts["checkpoint_chapter_fixed"] += 1
    checkpoints[118]["derivation"] = "由 E＝－Δφ⁄Δx 与 E-x 图像面积表示电势差理解图像"
    checkpoints[128]["derivation"] = "电压表接在电源两端时，电压表分流使电流表示数小于干路电流，E 测量值偏小"
    counts["checkpoint_text_fixed"] += 2

    replacements = {
        "W_G": "WG", "X_C": "X容", "X_L": "X感", "U_c": "U遏",
        "U_H": "U霍", "m_p": "mₚ", "m_n": "mₙ", "k_B": "kB",
        "I_g": "Ig", "R_g": "Rg", "v_s": "v源",
    }

    def walk(value):
        if isinstance(value, str):
            new = value
            for old, replacement in replacements.items():
                new = new.replace(old, replacement)
            if new != value:
                counts["underscore_notation_fixed"] += 1
            return new
        if isinstance(value, list):
            return [walk(item) for item in value]
        if isinstance(value, dict):
            return {key: walk(item) for key, item in value.items()}
        return value

    repaired = walk(data)
    data.clear()
    data.update(repaired)

    formulas = data["formulas"]
    formulas[111]["expression"] = "Eₖ̄＝(1⁄2)mv̄²"
    formulas[111]["conditions"] = "温度是分子平均动能的标志，表达式为统计平均"
    formulas[133]["expression"] = "N＝N₀(1⁄2)ⁿ，n＝t⁄T"
    formulas[133]["variables"] = "N 剩余核数，N₀ 初始核数，T 半衰期，n 半衰期个数"
    counts["formula_text_fixed"] += 2
    data["meta"]["fractionNotation"] = (
        "用户可见文本中的分数用分数斜线 ⁄ 标记，渲染层排为横线分数，"
        "分子在上、分母在下；单位负指数与科学计数法保留原写法"
    )
    return counts


def repair_exam_analysis(document) -> Counter:
    counts = Counter()
    for entry in document["entries"]:
        for field in ("question", "answer", "principle", "pitfall", "variant"):
            old = entry[field]
            new = old.replace("。；", "。")
            new = new.replace(
                "m=m₀（½）的 t·T⁻¹ 次方",
                "m=m₀(1⁄2)ⁿ，n=t⁄T",
            )
            if new != old:
                counts["exam_text_cleaned"] += 1
            entry[field] = new
    return counts


def main() -> None:
    summary = Counter()
    documents = {name: load(name) for name in FILES}

    examples = documents["phys-examples"]["examples"]
    summary["original_replacements"] = apply_original_replacements(examples)
    summary["appended_originals"] = append_molecular_originals(examples)
    summary["retagged"] = retag_examples(examples)
    summary["example_repairs"] = repair_examples(examples)
    summary.update(clean_examples(examples))
    summary.update(apply_figures(examples))
    update_topic_counts(documents["phys-examples"])

    summary.update(repair_phys_data(documents["phys-data"]))
    summary.update(repair_exam_analysis(documents["phys-exam-analysis"]))

    for name in FILES:
        normalized, counts = normalize_document(documents[name])
        documents[name] = normalized
        for key, value in counts.items():
            summary[f"{name}:{key}"] += value
        save(name, documents[name])

    summary["examples_total"] = len(documents["phys-examples"]["examples"])
    summary["examples_with_figure"] = sum(
        bool(example["figure"])
        for example in documents["phys-examples"]["examples"]
    )
    summary["checkpoints_total"] = len(documents["phys-data"]["checkpoints"])
    summary["formulas_total"] = len(documents["phys-data"]["formulas"])
    summary["exam_entries_total"] = len(
        documents["phys-exam-analysis"]["entries"]
    )
    for key in sorted(summary):
        print(f"{key}={summary[key]}")


if __name__ == "__main__":
    main()
