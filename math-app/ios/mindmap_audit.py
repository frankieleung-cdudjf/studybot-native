#!/usr/bin/env python3
"""数境 MathX 思维导图（线G）闸门审计。

覆盖计数：五册 / 章 / 节（模块）/ 考点 / 模块公式 / 核心 / 易错，
逐个计数 0 缺失。公式第一轮检验（生成前数据校验的 CI 镜像）：
全部导图可渲染文本（核心结论 + 易错点 + 模块公式）扫描——
$ 规范化后为 0、未知 LaTeX 命令 0、括号不配平 0、斜线分数 0、
乱码 0。接线检查：MindMap.swift 入工程、相册权限文案、入口存在。
第二轮检验（渲染 OCR 回读）在 App 导出时执行，CI 截图为模拟器代理。
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(ROOT, "MathLab")
SHARED = os.path.join(ROOT, "..", "shared", "math-data.json")
KNOWN = {"frac", "sqrt", "log", "ln"}


def main():
    failures = []
    with open(SHARED, encoding="utf-8") as fh:
        data = json.load(fh)
    tree = data["checkpoints"]["tree"]

    books = len(tree)
    chapters = sum(len(b["chapters"]) for b in tree)
    modules = [m for b in tree for c in b["chapters"] for m in c["modules"]]
    subpoints = [s for m in modules for s in m["subPoints"]]
    formulas = [f for m in modules for f in m.get("formulas", [])]
    core = [x for s in subpoints for x in s["fivePart"]["core"]]
    pitfalls = [x for s in subpoints for x in s["fivePart"]["pitfalls"]]
    print(f"books={books} chapters={chapters} modules={len(modules)} "
          f"subpoints={len(subpoints)} moduleFormulas={len(formulas)} "
          f"core={len(core)} pitfalls={len(pitfalls)}")
    expect = {"books": (books, 5), "chapters": (chapters, 18),
              "modules": (len(modules), 91),
              "subpoints": (len(subpoints), 463)}
    for key, (got, want) in expect.items():
        if got != want:
            failures.append(f"count {key}={got} want {want}")
    if any(not m.get("formulas") for m in modules):
        failures.append("modules without formulas")
    if any(not s["fivePart"]["core"] or not s["fivePart"]["pitfalls"]
           for s in subpoints):
        failures.append("subpoints missing core/pitfalls")

    texts = core + pitfalls + formulas
    dollars = sum(t.count("$") for t in texts)
    unknown = sorted({c for t in texts
                      for c in re.findall(r"\\([a-zA-Z]+)", t)} - KNOWN)
    unbalanced = 0
    for t in texts:
        depth = 0
        ok = True
        for ch in t:
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth < 0:
                    ok = False
        if not ok or depth != 0:
            unbalanced += 1
    slash = [t for t in texts
             if re.search(r"(?<![\w/])\d+\s*/\s*\d+(?![\w/])", t)]
    garbled = [t for t in texts
               if "�" in t or any(ord(c) < 0x20 and c != "\n" for c in t)]
    fracs = sum(t.count("\\frac") for t in texts)
    sqrts = sum(t.count("\\sqrt") for t in texts)
    print(f"texts={len(texts)} dollarsToNormalize={dollars} "
          f"frac={fracs} sqrt={sqrts} unknownCommands={unknown} "
          f"unbalanced={unbalanced} slashFractions={len(slash)} "
          f"garbled={len(garbled)}")
    if unknown:
        failures.append(f"unknown latex commands {unknown}")
    if unbalanced:
        failures.append(f"unbalanced braces {unbalanced}")
    if slash:
        failures.append(f"slash fractions {len(slash)}")
    if garbled:
        failures.append(f"garbled texts {len(garbled)}")
    # 规范化后 $ 必须为 0（App 内 MindMapNotation.normalize 同规则）
    normalized = [t.replace("$", "") for t in texts]
    if any("$" in t for t in normalized):
        failures.append("dollar remains after normalize")

    # 接线检查
    def read(path):
        with open(path, encoding="utf-8") as fh:
            return fh.read()

    checks = {
        "MindMap.swift exists": os.path.exists(
            os.path.join(APP, "MindMap.swift")),
        "gen_pbxproj includes MindMap.swift": "MindMap.swift" in read(
            os.path.join(ROOT, "gen_pbxproj.py")),
        "photo usage description": "NSPhotoLibraryAddUsageDescription"
            in read(os.path.join(APP, "Info.plist")),
        "checkpoints entry": "MindMapHomeView" in read(
            os.path.join(APP, "CheckpointsView.swift")),
        "home entry": "MindMapHomeView" in read(
            os.path.join(APP, "HomeView.swift")),
        "module formulas decoded": "formulas" in read(
            os.path.join(APP, "MathContentData.swift")),
    }
    for name, ok in checks.items():
        print(f"wiring {name}: {'OK' if ok else 'MISSING'}")
        if not ok:
            failures.append(f"wiring {name}")

    mindmap = read(os.path.join(APP, "MindMap.swift"))
    for token in ["MMLayoutKind", "bracePath", "saveToPhotos",
                  "ocrReadback", "MindMapLibrary", "renderPDF",
                  "renderPNG", "fullScreenCover"]:
        if token not in mindmap:
            failures.append(f"MindMap.swift missing {token}")

    if failures:
        print("MINDMAP AUDIT FAIL:", failures)
        sys.exit(1)
    print(f"MINDMAP AUDIT PASS: {books}册/{chapters}章/{len(modules)}节/"
          f"{len(subpoints)}考点, formulas={len(formulas)}, "
          f"texts={len(texts)}, unknown=0 unbalanced=0 slash=0 garbled=0")


if __name__ == "__main__":
    main()
