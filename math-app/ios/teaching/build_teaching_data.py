#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""线C 讲解数据生成：著录源（diagrams.py + lessons_*.py）→
teaching-data.json（iOS Resources 与 shared 各一份，内容一致）。
改讲解内容改著录源后重跑本脚本，再跑 teaching_audit.py。"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from diagrams import DIAGRAMS
import lessons_catalog
import lessons_solid
import lessons_conic_trig
import lessons_function
import lessons_mustknow

LESSONS = (lessons_catalog.LESSONS + lessons_solid.LESSONS
           + lessons_conic_trig.LESSONS + lessons_function.LESSONS
           + lessons_mustknow.LESSONS)


def build():
    ids = [l["id"] for l in LESSONS]
    assert len(ids) == len(set(ids)), "课时 id 重复"
    data = {
        "schemaVersion": 1,
        "kind": "mathx-teaching",
        "diagrams": DIAGRAMS,
        "lessons": {l["id"]: {"diagram": l["diagram"], "steps": l["steps"]}
                    for l in LESSONS},
    }
    text = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    targets = [
        os.path.join(HERE, "..", "MathLab", "Resources", "teaching-data.json"),
        os.path.join(HERE, "..", "..", "shared", "teaching-data.json"),
    ]
    for path in targets:
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        print("wrote", os.path.normpath(path), len(text.encode()), "bytes")
    steps = sum(len(l["steps"]) for l in LESSONS)
    print(f"lessons={len(LESSONS)} steps={steps} diagrams={len(DIAGRAMS)}")


if __name__ == "__main__":
    build()
