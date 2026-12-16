#!/usr/bin/env python3
"""任务H DIY 实验台覆盖审计：7 大类 / 111 实验逐类适配计数。

口径与 iOS DiyBench3D.swift 的分类器一一对应（改分类先改两处）：
- 选项实物化：apparatus（逐件建模仪器）/ reagent（试剂瓶）/
  electrode（电极板）/ wire（导线盐桥）/ card（流程·安全卡）/
  generic（通用器材盒兜底）
- 条件联动：temperature / concentration / voltage / ph / volume /
  time / spacing / generic
- 后果视觉：smoke / bubbles / precipitate / colorChange / none
  （按错误选项 feedback+label 关键词，兜底看 phenomenon——本脚本
  无 phenomenon 表时兜底 colorChange，计数仅作量级参考并注明）
用法：python3 scripts/diy_bench_audit.py [--json]
"""
import json, sys, collections, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIY = ROOT / "chem-app/ios/ChemLab/Resources/diy-lab.json"
CHEM = ROOT / "chem-app/ios/ChemLab/Resources/chem-data.json"

APPARATUS_KEYS = ["滴定管","容量瓶","蒸馏烧瓶","圆底烧瓶","烧瓶","锥形瓶","冷凝管",
    "分液漏斗","漏斗","集气瓶","干燥器","试管","U形管","燃烧管","吸收管","量气管",
    "烧杯","水槽","层析缸","酒精灯","喷灯","铁架台","天平","秒表","计算器","坩埚",
    "蒸发皿","温度计","密度计","pH计","电流表","电压表","量热计","电解器","演示器",
    "蓄电池","发生器","搅拌器","滴管","移液管","量筒","毛细管","注射器","电解槽",
    "电源","充电器","风扇","水浴","研钵","镊子","小刀","玻璃棒","搅拌棒","坩埚钳",
    "砂纸","泥三角","沸石","碎瓷片","钴玻璃","启普发生器","试纸","滤纸","木条",
    "棉花","纱布","气球","晶胞","球棍","模型","导管","洗气瓶","平衡球","蒸馏装置","激光笔","数据表","资料","图表","卡片","图像"]
REAGENT_KEYS = ["盐酸","硫酸","硝酸","氢氧化钠","氢氧化钙","石灰水","食盐水","氯化钠",
    "硫酸铜","氯化铁","醋酸","硝酸银","碳酸钠","石蕊","酚酞","甲基橙","蒸馏水",
    "溶液","试剂","乙醇","乙酸","氨水","双氧水","过氧化氢","高锰酸钾","碘","溴",
    "淀粉","氯水","纯水","葡萄糖","蔗糖","油脂","植物油","琼脂","干燥剂","催化剂","大理石",
    "电石","锌粒","铝片","镁条","铁钉","铜片","锌片","铁片"]
ELECTRODE_KEYS = ["电极","锌片","铜片","铁片","铜板","粗铜","纯铜","石墨","铂丝",
    "铁丝","铜丝","锌棒","铜棒","铁棒","锌块","铜块","石墨块","塑料片","塑料板",
    "钛","铁板","多孔","待镀","阴极","阳极","负极","正极"]
WIRE_KEYS = ["导线","盐桥","连接","接电源","接正极","接负极","短接","交换膜","隔膜","滤纸条"]
CARD_SLOT_KEYS = ["操作顺序","安全","后处理","对照","观察","判断","检验","接法",
    "设置","处理","安排","环境","要求","密度","周期"]
CARD_LABEL_KEYS = ["→","先","后","直接","对着","倒回","倒入","拿取","闻","加热到",
    "放置","只做","同时改变","打磨","久泡","油污","适中","超大","无电流"]

def classify_option(slot_label, label):
    if any(k in slot_label for k in ("操作顺序", "安全")):
        return "card"
    if any(k in label for k in ELECTRODE_KEYS) and not any(
            k in label for k in ("溶液", "入硫酸", "入槽")):
        # 电极材料/接法类：纯材料名走电极板，带溶液配对走试剂瓶+电极组合卡
        if len(label) <= 12:
            return "electrode"
    if any(k in label for k in WIRE_KEYS) and len(label) <= 22:
        return "wire"
    if any(k in label for k in APPARATUS_KEYS):
        return "apparatus"
    if any(k in label for k in REAGENT_KEYS):
        return "reagent"
    if any(k in slot_label for k in CARD_SLOT_KEYS) or \
       any(k in label for k in CARD_LABEL_KEYS) or len(label) > 16:
        return "card"
    return "generic"

def classify_condition(label, unit):
    if "温度" in label or unit == "℃": return "temperature"
    if "电压" in label or unit == "V": return "voltage"
    if "酸碱" in label or unit == "pH": return "ph"
    if "浓度" in label or "mol" in unit or unit == "%": return "concentration"
    if "用量" in label or "体积" in label or unit == "mL": return "volume"
    if "时间" in label or unit in ("min", "d", "s"): return "time"
    if "间距" in label or "长度" in label or unit == "cm": return "spacing"
    if "流量" in label or "质量" in label: return "volume"
    if "密度" in label: return "concentration"
    if "电阻" in label: return "voltage"
    return "generic"

def classify_consequence(label, feedback):
    t = label + feedback
    if any(k in t for k in ("冒烟","烟雾","燃烧","爆炸","飞溅","喷出","倒吸","破裂","炸裂")):
        return "smoke"
    if any(k in t for k in ("气泡","冒气","气体逸出","产生气体","放出气体")):
        return "bubbles"
    if any(k in t for k in ("沉淀","浑浊","析出","晶体","结晶")):
        return "precipitate"
    if any(k in t for k in ("无明显","不反应","无反应","没有现象","无现象","不通电","无电流","不导电","绝缘")):
        return "none"
    if any(k in t for k in ("变色","颜色","褪色","变红","变蓝","变紫","变黄","变黑","锈")):
        return "colorChange"
    return "fallback(colorChange/phenomenon)"

def main():
    diy = json.loads(DIY.read_text(encoding="utf-8"))
    chem = json.loads(CHEM.read_text(encoding="utf-8"))
    names = {e["id"]: e["name"] for e in chem["experiments"]}
    cats = {c["id"]: c["name"] for c in diy["categories"]}
    per_cat = collections.defaultdict(lambda: collections.Counter())
    opt_kind, cond_kind, cons_kind = (collections.Counter() for _ in range(3))
    card_only, generic_opts = [], []
    totals = collections.Counter()
    for eid, v in sorted(diy["experiments"].items()):
        cat = v["categoryId"]; c = per_cat[cat]
        c["experiments"] += 1; totals["experiments"] += 1
        kinds_here = set()
        for s in v["diy"]["slots"]:
            c["slots"] += 1; totals["slots"] += 1
            for o in s["options"]:
                k = classify_option(s["label"], o["label"])
                opt_kind[k] += 1; c["options"] += 1; totals["options"] += 1
                kinds_here.add(k)
                if k == "generic":
                    generic_opts.append(f"{eid} {names.get(eid,'')} [{s['label']}] {o['label']}")
                if not o["correct"]:
                    cons_kind[classify_consequence(o["label"], o.get("feedback",""))] += 1
        for cond in v["diy"]["conditions"]:
            cond_kind[classify_condition(cond["label"], cond.get("unit",""))] += 1
            c["conditions"] += 1; totals["conditions"] += 1
        c["particles"] += len((v.get("micro") or {}).get("particles", []))
        c["reveal"] += len(v.get("reveal", []))
        totals["particles"] += len((v.get("micro") or {}).get("particles", []))
        totals["reveal"] += len(v.get("reveal", []))
        if kinds_here <= {"card", "generic"}:
            card_only.append(f"{eid} {names.get(eid,'')}（{cats.get(cat,cat)}）")
    out = {
        "categories": {cats.get(k, k): dict(v) for k, v in per_cat.items()},
        "totals": dict(totals),
        "option_kinds": dict(opt_kind),
        "condition_kinds": dict(cond_kind),
        "consequence_kinds_wrong_options": dict(cons_kind),
        "card_only_experiments": card_only,
        "generic_options": generic_opts,
    }
    if "--json" in sys.argv:
        print(json.dumps(out, ensure_ascii=False, indent=1)); return
    print("== 逐类计数 ==")
    for k, v in out["categories"].items():
        print(k, dict(v))
    print("== 总计 ==", dict(totals))
    print("== 选项实物化 ==", dict(opt_kind))
    print("== 条件联动 ==", dict(cond_kind))
    print("== 错误选项后果（关键词口径）==", dict(cons_kind))
    print(f"== 无专属实物场景（选项全为卡/通用盒）{len(card_only)} 个 ==")
    for x in card_only: print(" -", x)
    print(f"== generic 兜底选项 {len(generic_opts)} 个 ==")
    for x in generic_opts: print(" -", x)

if __name__ == "__main__":
    main()
