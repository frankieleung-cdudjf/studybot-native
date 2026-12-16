#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""化境 ChemX 单质专项校验（任务E）。

校验：单质扩前 25 / 扩后 61 与新增 36 清单、九大分组计数、每条字段完整
（物性/化性/制备/检验/保存/用途/易错点）、反应圈方程式守恒+条件规范
（△/催化剂写式、等号后无汉字注释）、离子适用性二选一、同素异形体互链
双向一致、搜索别名含化学式与中文名、物质中心索引无孤儿、三副本 MD5 一致、
用户可见文字无占位/乱码/JSON 外露/内部话术。
用法：python3 chem-app/shared/validate_singles.py，退出码 0=通过。
"""
import hashlib
import json
import os
import re
import sys
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from chem_enrichment import check_equation, HAN  # noqa: E402

BASELINE_25 = ["氢气", "氧气", "氮气", "氯气", "溴", "碘", "硫", "磷（白磷）",
               "磷（红磷）", "碳（金刚石）", "碳（石墨）", "硅", "钠", "镁", "铝",
               "铁", "铜", "锌", "银", "钾", "钙", "汞", "氟气", "氦气", "臭氧"]
NEW_36 = ["锂", "铷", "铯", "铍", "锶", "钡", "钛", "钒", "铬", "锰", "钴", "镍",
          "镉", "金", "铂", "钨", "钼", "镓", "锡", "铅", "铋", "硼", "锗", "砷",
          "锑", "碲", "硫（单斜硫）", "磷（黑磷）", "碳（富勒烯 C₆₀）",
          "碳（石墨烯）", "碳（无定形碳）", "硒", "氖气", "氩气", "氪气", "氙气"]
GROUPS = {"碱金属": 5, "碱土金属": 5, "过渡金属": 16, "主族金属": 5, "类金属": 6,
          "非金属气体": 4, "卤素单质": 4, "非金属固体": 11, "稀有气体": 5}
BANNED_TEXT = ["按特征反应检验（见", "见外观描述", "工业冶炼/分离提纯得", "（见性质与用途）",
               "�", "TODO", "待补充", "占位", "内部", "话术", "{", "}", '"id"',
               "cmp-", "rxn-", "null", "undefined"]


def main():
    paths = [os.path.join(HERE, "chem-data.json"),
             os.path.join(HERE, "../ios/ChemLab/Resources/chem-data.json"),
             os.path.join(HERE, "../android/app/src/main/assets/chem-data.json")]
    errors = []

    def err(m):
        errors.append(m)

    md5s = {hashlib.md5(open(p, "rb").read()).hexdigest() for p in paths}
    if len(md5s) != 1:
        err(f"三副本 MD5 不一致 {md5s}")
    data = json.load(open(paths[0], encoding="utf-8"))
    singles = [c for c in data["compounds"] if c["category"] == "单质"]
    names = [c["name"] for c in singles]
    print(f"单质扩前 {len(BASELINE_25)} 条 → 扩后 {len(singles)} 条"
          f"（化合物 {len(data['compounds'])} 条）")
    print("新增清单：", "、".join(n for n in names if n in NEW_36))
    if len(singles) != 61:
        err(f"单质计数 {len(singles)} != 61")
    for n in BASELINE_25 + NEW_36:
        if n not in names:
            err(f"缺单质 {n}")
    if len(set(names)) != len(names):
        err("单质名称重复")
    groups = Counter(c.get("subgroup", "") for c in singles)
    print("分组计数：", dict(groups))
    if dict(groups) != GROUPS:
        err(f"分组计数不符 {dict(groups)} != {GROUPS}")

    points = {p["name"] for ch in data["knowledge"] for p in ch["points"]}
    center = data["substanceCenter"]
    by_id = {c["id"]: c for c in data["compounds"]}
    total_eq = 0
    for c in singles:
        for f in ("appearance", "properties", "uses", "hazards", "preparation",
                  "test", "storage", "subgroup"):
            if not str(c.get(f, "")).strip():
                err(f"{c['name']} 字段 {f} 为空")
        if len(c["examPoints"]) < 3:
            err(f"{c['name']} 易错点/考点少于 3 条")
        if len(c["chemicalPoints"]) < 2:
            err(f"{c['name']} chemicalPoints 少于 2 条")
        phys = c["physical"]
        for f in ("state", "color", "odor", "solubility", "meltingPoint",
                  "boilingPoint", "density"):
            if not str(phys.get(f, "")).strip():
                err(f"{c['name']} physical.{f} 为空")
        details = c["reactionDetails"]
        total_eq += len(details)
        if len(details) < 3 and not c["noTypicalReactionNote"].strip():
            err(f"{c['name']} 反应圈少于 3 条且无说明")
        if c["relatedReactions"] != [d["equation"] for d in details]:
            err(f"{c['name']} relatedReactions 与 reactionDetails 不一致")
        for d in details:
            for eq in (d["equation"], d["ionic"]):
                if not eq:
                    continue
                if HAN.search(eq):
                    err(f"{c['name']} 方程式含汉字 {eq}")
                ok, why = check_equation(eq)
                if not ok:
                    err(f"{c['name']} 方程式不守恒 {eq}: {why}")
            if "加热" in d["cond"]:
                err(f"{c['name']} cond 用汉字加热（须 △）{d['equation']}")
            if d["ionicApplicable"] and not d["ionic"]:
                err(f"{c['name']} 离子适用但 ionic 为空 {d['equation']}")
            if not d["ionicApplicable"] and (d["ionic"] or not d["ionicNote"].strip()):
                err(f"{c['name']} 离子不适用须 ionic 空且注明原因 {d['equation']}")
        aliases = c["searchAliases"]
        plain = c["formula"].translate(str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789"))
        norm = lambda t: t.replace("（", "(").replace("）", ")")  # noqa: E731
        if norm(c["name"]) not in [norm(a) for a in aliases] or plain not in aliases:
            err(f"{c['name']} searchAliases 缺中文名或化学式 {aliases}")
        if not c["examTags"] or not set(c["examTags"]) <= points:
            err(f"{c['name']} examTags 未挂 372 考点 {c['examTags']}")
        if c["id"] not in center:
            err(f"{c['name']} 物质中心索引缺失（孤儿）")
        for other_id in c.get("allotropeIds", []):
            other = by_id.get(other_id)
            if not other or c["id"] not in other.get("allotropeIds", []):
                err(f"{c['name']} 同素异形体互链不对称 → {other_id}")
        visible = " ".join(
            [str(c[k]) for k in ("name", "appearance", "properties", "uses",
                                 "hazards", "preparation", "test", "storage")]
            + c["examPoints"] + c["chemicalPoints"])
        for banned in BANNED_TEXT:
            if banned in visible:
                err(f"{c['name']} 用户可见文字含禁用词 {banned!r}")
    print(f"单质反应圈方程式共 {total_eq} 条")
    if errors:
        print(f"失败 {len(errors)} 项：")
        for e in errors[:40]:
            print(" -", e)
        return 1
    print("单质专项校验全部通过")
    return 0


if __name__ == "__main__":
    sys.exit(main())
