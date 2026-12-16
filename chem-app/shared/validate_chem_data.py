#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""《化境ChemX》chem-data.json 全量校验(v2 数据层)。

用法: python3 validate_chem_data.py [chem-data.json 路径]
校验:计数/字段向后兼容/全部方程式原子守恒+电荷守恒/方程式无汉字条件标注
(条件只在 cond,加热=△)/尾随括号注释清零/化合物反应覆盖/实验方程式覆盖/
离子方程式全覆盖(353反应+1707化合物明细+173实验方程式:适用者离子式非空
且守恒,不适用者 ionicNote 必填原因)/课本方程式3D映射(353条 sceneId/
sceneType/priority/parametric 参数化场景齐全)/搜索别名与物质中心/
考点标签挂372考点/topics schema/三副本 MD5 一致。
退出码 0=全部通过,1=有失败项。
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

OLD_FIELDS = {
    "compounds": ["id", "name", "formula", "english", "category", "molarMass", "appearance",
                  "properties", "uses", "hazards", "examPoints", "relatedReactions"],
    "experiments": ["id", "name", "category", "level", "purpose", "principle", "apparatus",
                    "steps", "phenomena", "conclusion", "errors", "safety", "examPoints"],
    "reactions": ["id", "category", "type", "equation", "condition", "description", "examPoints"],
    "formulas": ["id", "category", "name", "expression", "variables", "note", "example"],
    "elements": ["z", "symbol", "name", "english", "mass", "group", "period", "category",
                 "electronConfig", "properties"],
}
COND_BANNED = ["加热", "高温高压催化剂"]  # cond 中不得用汉字写加热(须△)


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "chem-data.json")
    data = json.load(open(path, encoding="utf-8"))
    errors, stats = [], Counter()

    def err(msg):
        errors.append(msg)

    # 计数
    expect = {"compounds": 378, "experiments": 111, "reactions": 353,
              "formulas": 112, "elements": 118}
    for k, n in expect.items():
        if len(data.get(k, [])) != n:
            err(f"{k} 计数 {len(data.get(k, []))} != {n}")
    points = [p for ch in data["knowledge"] for p in ch["points"]]
    if len(points) != 372:
        err(f"knowledge 考点 {len(points)} != 372")
    point_names = {p["name"] for p in points}

    # 旧字段向后兼容(前缀)
    for table, fields in OLD_FIELDS.items():
        for x in data[table]:
            if list(x.keys())[:len(fields)] != fields:
                err(f"{table} {x.get('id')} 旧字段顺序/缺失")

    def check_eq(eq, cond, where):
        stats["equations_total"] += 1
        if HAN.search(eq):
            stats["han_in_equation"] += 1
            err(f"{where} 方程式含汉字条件标注: {eq}")
        if re.search(r"\([^)]*[\u4e00-\u9fff][^)]*\)\s*$", eq):
            stats["trailing_han_paren"] += 1
            err(f"{where} 方程式尾随括号注释: {eq}")
        ok, why = check_equation(eq)
        if not ok:
            err(f"{where} 方程式不守恒 {eq}: {why}")
        if cond:
            stats["with_cond"] += 1
            if "△" in cond:
                stats["cond_with_triangle"] += 1
            for banned in COND_BANNED:
                if banned in cond:
                    err(f"{where} cond 含禁用汉字条件 {banned}: {cond}")

    def check_ionic(entry, where, prefix):
        """离子式全覆盖:适用/不适用二选一且字段齐全,计数进 stats。"""
        if not isinstance(entry.get("ionicApplicable"), bool):
            err(f"{where} 缺 ionicApplicable(bool)")
            return
        if not isinstance(entry.get("ionicNote"), str):
            err(f"{where} 缺 ionicNote")
            return
        if entry["ionicApplicable"]:
            stats[f"{prefix}_ionic_applicable"] += 1
            if not entry.get("ionic"):
                err(f"{where} ionicApplicable=true 但 ionic 为空")
            else:
                check_eq(entry["ionic"], "", where + " ionic")
                if not re.search(r"[⁺⁻]", entry["ionic"]):
                    err(f"{where} 离子方程式无电荷物种: {entry['ionic']}")
        else:
            stats[f"{prefix}_ionic_not_applicable"] += 1
            if entry.get("ionic"):
                err(f"{where} ionicApplicable=false 但 ionic 非空")
            if not entry["ionicNote"].strip():
                err(f"{where} 不适用离子方程式但 ionicNote 原因为空")

    compound_ids = {c["id"] for c in data["compounds"]}
    experiment_ids = {e["id"] for e in data["experiments"]}

    # 反应表
    for r in data["reactions"]:
        check_eq(r["equation"], r.get("cond", ""), r["id"])
        check_ionic(r, r["id"], "reactions")
        if r.get("ionic"):
            stats["reactions_ionic"] += 1
        if r["condition"] != r.get("cond", ""):
            err(f"{r['id']} condition 与 cond 不一致")
        if not r.get("coefficients") or not r.get("moleRatio"):
            err(f"{r['id']} 缺系数/物质的量比")
        ent = r.get("enthalpy", {})
        if ent.get("type") not in ("放热", "吸热", "未知"):
            err(f"{r['id']} enthalpy.type 不合法")
        if ent.get("deltaH") is not None:
            stats["reactions_deltaH_value"] += 1
        if not r.get("phenomenon"):
            err(f"{r['id']} 缺现象")
        m3d = r.get("model3d") or {}
        if not m3d:
            err(f"{r['id']} 缺 model3d 关联")
        else:
            if m3d.get("experimentIds"):
                stats["reactions_3d_experiment"] += 1
            if not set(m3d.get("experimentIds", [])) <= experiment_ids:
                err(f"{r['id']} model3d.experimentIds 含无效实验 id")
            if not set(m3d.get("compoundIds", [])) <= compound_ids:
                err(f"{r['id']} model3d.compoundIds 含无效化合物 id")
            scene_type = m3d.get("sceneType")
            if scene_type not in ("experiment", "particle", "molecule", "apparatus"):
                err(f"{r['id']} model3d.sceneType 不合法 {scene_type}")
            else:
                stats[f"reactions_3d_scene_{scene_type}"] += 1
            if not m3d.get("sceneId"):
                err(f"{r['id']} model3d.sceneId 为空")
            elif scene_type == "experiment" and m3d["sceneId"] not in experiment_ids:
                err(f"{r['id']} experiment 场景 sceneId 非实验 id {m3d['sceneId']}")
            elif scene_type != "experiment" and not m3d["sceneId"].startswith(
                    f"param-{scene_type}-"):
                err(f"{r['id']} 参数化场景 sceneId 不规范 {m3d['sceneId']}")
            priority = m3d.get("priority")
            if priority not in ("high", "medium", "low"):
                err(f"{r['id']} model3d.priority 不合法 {priority}")
            else:
                stats[f"reactions_3d_priority_{priority}"] += 1
            if not m3d.get("priorityReason"):
                err(f"{r['id']} model3d.priorityReason 为空")
            param = m3d.get("parametric") or {}
            for f in ("apparatus", "medium", "condition", "particles",
                      "molecules", "phenomenon", "steps"):
                if f not in param:
                    err(f"{r['id']} model3d.parametric 缺 {f}")
            if not param.get("apparatus"):
                err(f"{r['id']} parametric.apparatus 为空")
            if not param.get("particles") and not param.get("molecules"):
                err(f"{r['id']} parametric 粒子/分子清单均为空")
            if len(param.get("steps", [])) < 2:
                err(f"{r['id']} parametric.steps 少于2步")
            for particle in param.get("particles", []):
                if particle.get("role") not in ("reactant", "product") or \
                        not particle.get("formula"):
                    err(f"{r['id']} parametric.particles 条目不合法 {particle}")
                    break
        if not r.get("examTags") or not set(r["examTags"]) <= point_names:
            err(f"{r['id']} examTags 未挂372考点: {r.get('examTags')}")

    # 化合物
    for c in data["compounds"]:
        for f in ("physical", "chemicalPoints", "preparation", "test", "storage",
                  "reactionDetails", "searchAliases", "examTags", "centerReactionIds"):
            if f not in c:
                err(f"{c['id']} {c['name']} 缺字段 {f}")
        phys = c.get("physical", {})
        for f in ("state", "color", "odor", "solubility", "meltingPoint", "boilingPoint", "density"):
            if not phys.get(f):
                err(f"{c['id']} physical.{f} 为空")
        if phys.get("meltingPoint") not in (None, "—"):
            stats["physical_mp_known"] += 1
        if phys.get("density") not in (None, "—"):
            stats["physical_density_known"] += 1
        details = c.get("reactionDetails", [])
        stats["compound_reaction_details"] += len(details)
        if len(details) >= 3:
            stats["compounds_ge3_reactions"] += 1
        elif not c.get("noTypicalReactionNote"):
            err(f"{c['id']} {c['name']} 反应<3 且无说明")
        if c["relatedReactions"] != [d["equation"] for d in details]:
            err(f"{c['id']} relatedReactions 与 reactionDetails 不一致")
        for d in details:
            check_eq(d["equation"], d.get("cond", ""), c["id"])
            check_ionic(d, c["id"], "compound_details")
        if len(c.get("searchAliases", [])) < 3:
            err(f"{c['id']} searchAliases 过少")
        if not c.get("examTags") or not set(c["examTags"]) <= point_names:
            err(f"{c['id']} examTags 未挂372考点")

    # 实验
    for ex in data["experiments"]:
        eqs = ex.get("equations", [])
        if eqs:
            stats["experiments_with_equations"] += 1
        elif not ex.get("equationsNote"):
            err(f"{ex['id']} 无方程式且无说明")
        stats["experiment_equations"] += len(eqs)
        for e in eqs:
            check_eq(e["equation"], e.get("cond", ""), ex["id"])
            check_ionic(e, ex["id"], "experiment_equations")
            if e.get("ionic"):
                stats["experiment_ionic"] += 1
            if not e.get("phenomenon"):
                err(f"{ex['id']} 方程式缺现象对应")
        if not ex.get("examTags") or not set(ex["examTags"]) <= point_names:
            err(f"{ex['id']} examTags 未挂372考点")

    # 元素分区与递变数据
    for el in data["elements"]:
        for f in ("block", "groupCategory", "colorZone", "metallicity",
                  "electronegativity", "atomicRadiusPm", "firstIonizationEnergyKJ", "redoxTrend"):
            if f not in el:
                err(f"element {el['symbol']} 缺 {f}")
        if el.get("block") not in ("s区", "p区", "d区", "ds区", "f区"):
            err(f"element {el['symbol']} block 不合法 {el.get('block')}")
        if el.get("electronegativity") is not None:
            stats["elements_electronegativity_known"] += 1
        if el.get("atomicRadiusPm") is not None:
            stats["elements_radius_known"] += 1
        if el.get("firstIonizationEnergyKJ") is not None:
            stats["elements_ionization_known"] += 1

    # 物质中心索引
    center = data.get("substanceCenter", {})
    if len(center) != 378:
        err(f"substanceCenter 条目 {len(center)} != 378")
    stats["center_with_reactions"] = sum(
        1 for v in center.values()
        if v.get("asReactant") or v.get("asProduct")
        or v.get("detailAsReactant") or v.get("detailAsProduct"))

    # topics schema
    topics = data.get("topics", [])
    if len(topics) != 5:
        err(f"topics {len(topics)} != 5")
    for t in topics:
        for sec in t["sections"]:
            for card in sec["cards"]:
                stats["topic_cards"] += 1
                for f in ("id", "title", "body", "bullets", "equations", "table", "example"):
                    if f not in card:
                        err(f"topic card {card.get('id')} 缺 {f}")
                for e in card["equations"]:
                    check_eq(e["equation"], e.get("cond", ""), card["id"])
    valence = next((t for t in topics if t["id"] == "topic-valence"), None)
    if valence:
        rows = valence["sections"][1]["cards"][0]["table"]["rows"]
        if len(rows) != 36:
            err(f"价电子表 {len(rows)} 行 != 36")

    # 三副本 MD5
    md5s = {}
    for rel in ("chem-data.json", "../android/app/src/main/assets/chem-data.json",
                "../ios/ChemLab/Resources/chem-data.json"):
        p = os.path.normpath(os.path.join(HERE, rel))
        if os.path.exists(p):
            md5s[rel] = hashlib.md5(open(p, "rb").read()).hexdigest()
    if len(set(md5s.values())) > 1:
        err(f"三副本 MD5 不一致: {md5s}")

    # 离子式覆盖率汇总(诚实计数:适用+不适用=总数)
    for prefix, total in (("reactions", 353), ("compound_details", 1707),
                          ("experiment_equations", 173)):
        applicable = stats[f"{prefix}_ionic_applicable"]
        not_applicable = stats[f"{prefix}_ionic_not_applicable"]
        if applicable + not_applicable != total:
            err(f"{prefix} 离子覆盖计数 {applicable}+{not_applicable} != {total}")
        stats[f"{prefix}_ionic_coverage_pct"] = round(applicable * 100 / total, 1)
    if stats["reactions_3d_scene_experiment"] + \
            stats["reactions_3d_scene_particle"] + \
            stats["reactions_3d_scene_molecule"] + \
            stats["reactions_3d_scene_apparatus"] != 353:
        err("reactions 3D 场景类型计数 != 353")

    print("=== chem-data.json 校验报告 ===")
    for k in sorted(stats):
        print(f"{k}: {stats[k]}")
    print(f"MD5: {md5s}")
    if errors:
        print(f"失败 {len(errors)} 项:")
        for e in errors[:50]:
            print(" -", e)
        return 1
    print("全部校验通过")
    return 0


if __name__ == "__main__":
    sys.exit(main())
