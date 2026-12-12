#!/usr/bin/env python3
"""斜杠分数审计闸门：渲染层不得再产出 (a)/(b) 式斜杠分数。

数据层仍可含 1/2 等写法，双端 RichMathText/LatexText 在节点层自动转
上下结构，plain 转上标⁄下标；本闸门守渲染代码与 prompt 契约不回退。
"""
import pathlib, sys
root = pathlib.Path(__file__).resolve().parent.parent
checks = [
    ("ios/StudyBot/MathFormula.swift", ["RichMathText", "cases", "⁄"]),
    ("android/app/src/main/java/com/tifen/review/ui/Latex.kt", ["Cases", "⁄", "FlowRow"]),
    ("ios/StudyBot/PhotoSolveService.swift", ["frac", "禁斜杠"]),
    ("android/app/src/main/java/com/tifen/review/data/PhotoSolveProtocol.kt", ["frac", "斜杠"]),
]
bad = []
for rel, needles in checks:
    text = (root / rel).read_text(encoding="utf-8")
    for n in needles:
        if n not in text:
            bad.append(f"{rel} 缺 {n}")
    if '")/("' in text:
        bad.append(f"{rel} 仍有 (a)/(b) 斜杠分数渲染")
if bad:
    print("FAIL"); [print(" ", b) for b in bad]; sys.exit(1)
print("slash fraction audit PASS: 双端富排版+cases+prompt禁斜杠, (a)/(b) 渲染 0")
