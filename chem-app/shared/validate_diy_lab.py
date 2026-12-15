#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""校验 diy-lab.json 契约：覆盖/粒子/揭晓/槽位/轨迹枚举/乱码/方程式汉字条件/唯一性/电化学方向。"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TRAJ = {"toCathode", "toAnode", "dissolve", "precipitate", "gasUp", "diffuse", "electronWire", "react"}
CJK = re.compile(r"[一-鿿]")


def main():
    src = json.load(open(os.path.join(HERE, "chem-data.json"), encoding="utf-8"))
    diy = json.load(open(os.path.join(HERE, "diy-lab.json"), encoding="utf-8"))
    errors = []
    exps = {e["id"]: e for e in src["experiments"]}
    cats = diy.get("categories", [])
    if diy.get("version") != 1:
        errors.append("version != 1")
    if len(cats) != 7:
        errors.append(f"categories={len(cats)} != 7")
    src_cats = {e["category"] for e in exps.values()}
    if {c["experimentCategory"] for c in cats} != src_cats:
        errors.append(f"category mismatch { {c['experimentCategory'] for c in cats} } vs {src_cats}")
    for c in cats:
        for k in ["id", "name", "icon", "tagline", "experimentCategory", "diyTitle", "diyIntro"]:
            if not c.get(k):
                errors.append(f"category {c.get('id')} missing {k}")
    cat_id = {c["experimentCategory"]: c["id"] for c in cats}
    got = diy.get("experiments", {})
    if set(got) != set(exps):
        errors.append(f"coverage missing={sorted(set(exps)-set(got))} extra={sorted(set(got)-set(exps))}")

    n_p = n_r = n_s = n_o = 0
    seen_qa = {}
    for eid, e in got.items():
        src_e = exps.get(eid, {})
        if e.get("categoryId") != cat_id.get(src_e.get("category")):
            errors.append(f"{eid} categoryId wrong")
        micro = e.get("micro", {})
        for k in ["title", "equation", "latticeLabel"]:
            if not micro.get(k):
                errors.append(f"{eid} micro missing {k}")
        if CJK.search(micro.get("equation", "")):
            errors.append(f"{eid} equation has CJK condition: {micro['equation']}")
        particles = micro.get("particles", [])
        n_p += len(particles)
        if len(particles) < 3:
            errors.append(f"{eid} particles={len(particles)} <3")
        labels = [p["label"] for p in particles]
        if len(set(labels)) != len(labels):
            # 同名粒子允许（如阳极Cu/阴极Cu）但须 from/to 不同
            sigs = [(p["label"], p["fromLabel"], p["toLabel"]) for p in particles]
            if len(set(sigs)) != len(sigs):
                errors.append(f"{eid} duplicate particle signature")
        for p in particles:
            for k in ["id", "label", "role", "colorHex", "charge", "fromLabel", "toLabel", "trajectory", "note"]:
                if k not in p or p[k] in ("", None):
                    if k != "charge":
                        errors.append(f"{eid} particle {p.get('label')} missing {k}")
            if p["trajectory"] not in TRAJ:
                errors.append(f"{eid} bad trajectory {p['trajectory']}")
            if "�" in json.dumps(p, ensure_ascii=False):
                errors.append(f"{eid} garbled particle {p['label']}")
            if not re.fullmatch(r"#[0-9A-Fa-f]{6}", p["colorHex"]):
                errors.append(f"{eid} bad colorHex {p['colorHex']}")
        if src_e.get("category") == "电化学":
            es = [p for p in particles if p["label"] == "e⁻"]
            if not es or any(p["trajectory"] != "electronWire" for p in es):
                errors.append(f"{eid} electro missing e⁻ electronWire")
            for p in particles:
                if p["charge"] > 0 and p["trajectory"] == "toAnode":
                    errors.append(f"{eid} cation {p['label']} -> toAnode")
                if p["charge"] < 0 and p["label"] != "e⁻" and p["trajectory"] == "toCathode":
                    errors.append(f"{eid} anion {p['label']} -> toCathode")
        reveal = e.get("reveal", [])
        n_r += len(reveal)
        if len(reveal) < 3:
            errors.append(f"{eid} reveal={len(reveal)} <3")
        for r in reveal:
            if not r.get("q") or not r.get("a"):
                errors.append(f"{eid} reveal empty")
            key = (r["q"], r["a"])
            if key in seen_qa:
                errors.append(f"duplicate reveal {key} in {eid} and {seen_qa[key]}")
            seen_qa[key] = eid
        d = e.get("diy", {})
        slots = d.get("slots", [])
        n_s += len(slots)
        if not 3 <= len(slots) <= 5:
            errors.append(f"{eid} slots={len(slots)} not in 3..5")
        for s in slots:
            opts = s.get("options", [])
            n_o += len(opts)
            if not 3 <= len(opts) <= 4:
                errors.append(f"{eid} slot {s['id']} options={len(opts)}")
            if sum(1 for o in opts if o["correct"]) != 1:
                errors.append(f"{eid} slot {s['id']} correct != 1")
            if len({o["label"] for o in opts}) != len(opts):
                errors.append(f"{eid} slot {s['id']} duplicate option labels")
            for o in opts:
                if not o.get("label") or not o.get("feedback"):
                    errors.append(f"{eid} slot {s['id']} empty option/feedback")
        conds = d.get("conditions", [])
        if not 1 <= len(conds) <= 3:
            errors.append(f"{eid} conditions={len(conds)}")
        for c in conds:
            if not (c["min"] <= c["defaultValue"] <= c["max"] and c["step"] > 0 and c["min"] < c["max"]):
                errors.append(f"{eid} bad condition {c}")
        if not d.get("successText") or not d.get("failHint"):
            errors.append(f"{eid} missing successText/failHint")
    if "�" in json.dumps(diy, ensure_ascii=False):
        errors.append("garbled char in diy-lab.json")

    print(f"experiments={len(got)}/{len(exps)} categories={len(cats)} particles={n_p} "
          f"reveal={n_r} slots={n_s} options={n_o}")
    if errors:
        print(f"FAIL ({len(errors)}):")
        for e in errors[:50]:
            print(" -", e)
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
