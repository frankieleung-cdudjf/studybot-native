#!/usr/bin/env python3
"""生成 chem-questions.json：iOS BuiltinQuestions（Questions.swift）34 题
+ 安卓 BuiltinQuestions（Questions.kt）19 题，去重后写入 shared 与安卓 assets 两份（字节一致）。
iOS 侧题源仍为 Swift 内置表（本文件即其导出），故 iOS Resources 不另放一份未注册文件。
分数斜杠写法（1/8 等）转 \\frac{}{} 横杠分数，供安卓 ChemText 手写式渲染。
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SWIFT = ROOT / "chem-app/ios/ChemLab/Questions.swift"
KOTLIN = ROOT / "chem-app/android/app/src/main/java/com/tifen/chem/Questions.kt"
OUTS = [
    ROOT / "chem-app/shared/chem-questions.json",
    ROOT / "chem-app/android/app/src/main/assets/chem-questions.json",
]

STR = r'"(?:[^"\\]|\\.)*"'


def unq(s: str) -> str:
    return json.loads(s)


def frac_fix(text: str) -> str:
    # 1/8、1/2O2 一类斜杠分数 -> \frac{1}{8}（仅纯数字/数字）
    return re.sub(r"(?<![\d/])(\d+)/(\d+)(?![\d/])", r"\\frac{\1}{\2}", text)


def parse_swift() -> list[dict]:
    src = SWIFT.read_text(encoding="utf-8")
    body = src[src.index("static let all"):]
    body = body[: body.index("\n    ]\n}")]
    out = []
    # 按 choice(/solve( 切分每题
    parts = re.split(r"(?=\b(?:choice|solve)\(\")", body)
    for part in parts:
        m = re.match(r'(choice|solve)\(("(?:[^"\\]|\\.)*")', part.strip())
        if not m:
            continue
        kind, qid = m.group(1), unq(m.group(2))
        strings = [unq(s) for s in re.findall(STR, part)]
        # strings[0]=id；其后按出现顺序：stem、[options/steps...]、(analysis|answer)、
        # substances/tags/checkpoints 三组。用 kwargs 位置切分尾部三组。
        tail = part[part.index("substances:"):] if "substances:" in part else ""
        groups = {}
        for name in ("substances", "tags", "checkpoints"):
            gm = re.search(name + r":\s*\[([^\]]*)\]", tail)
            groups[name] = [unq(s) for s in re.findall(STR, gm.group(1))] if gm else []
        tail_count = sum(len(v) for v in groups.values())
        core = strings[1: len(strings) - tail_count] if tail_count else strings[1:]
        stem = core[0]
        if kind == "choice":
            options, analysis = core[1:-1], core[-1]
            idx_m = re.search(r"\],\s*(\d+),", part)
            answer_index = int(idx_m.group(1))
            out.append({
                "id": qid, "kind": "选择题", "stem": frac_fix(stem),
                "options": [frac_fix(o) for o in options],
                "answerIndex": answer_index,
                "answer": "ABCD"[answer_index],
                "analysis": frac_fix(analysis), "steps": [],
                **groups, "difficulty": 2, "source": "精选例题",
            })
        else:
            steps, answer = core[1:-1], core[-1]
            out.append({
                "id": qid, "kind": "解答题", "stem": frac_fix(stem),
                "options": [], "answerIndex": -1, "answer": frac_fix(answer),
                "analysis": "", "steps": [frac_fix(s) for s in steps],
                **groups, "difficulty": 3, "source": "精选例题",
            })
    return out


def parse_kotlin() -> list[dict]:
    src = KOTLIN.read_text(encoding="utf-8")
    body = src[src.index("object BuiltinQuestions"):src.index("fun matchedQuestions")]
    out = []
    parts = re.split(r"(?=ChemQuestion\(\")", body)
    for part in parts:
        m = re.match(r'ChemQuestion\(("(?:[^"\\]|\\.)*"),\s*(true|false),', part.strip())
        if not m:
            continue
        qid, is_choice = unq(m.group(1)), m.group(2) == "true"
        strings = [unq(s) for s in re.findall(STR, part)]
        tags_m = re.search(r"tags\s*=\s*listOf\(([^)]*)\)", part, re.S)
        tags = [unq(s) for s in re.findall(STR, tags_m.group(1))] if tags_m else []
        core = strings[1: len(strings) - len(tags)] if tags else strings[1:]
        if is_choice:
            stem, options = core[0], core[1:5]
            answer, analysis = core[5], core[6]
            out.append({
                "id": qid, "kind": "选择题", "stem": frac_fix(stem),
                "options": [frac_fix(o) for o in options],
                "answerIndex": "ABCD".index(answer), "answer": answer,
                "analysis": frac_fix(analysis), "steps": [],
                "substances": [], "tags": tags, "checkpoints": [],
                "difficulty": 0, "source": "精选例题",
            })
        else:
            stem = core[0]
            # 命名参数 answer/explanation/steps 顺序固定（见 Questions.kt）
            ans_m = re.search(r'answer\s*=\s*("(?:[^"\\]|\\.)*")', part)
            exp_m = re.search(r'explanation\s*=\s*("(?:[^"\\]|\\.)*")', part)
            steps_m = re.search(r"steps\s*=\s*listOf\((.*?)\)\s*,\s*tags", part, re.S)
            steps = [unq(s) for s in re.findall(STR, steps_m.group(1))] if steps_m else []
            out.append({
                "id": qid, "kind": "解答题", "stem": frac_fix(stem),
                "options": [], "answerIndex": -1,
                "answer": frac_fix(unq(ans_m.group(1))) if ans_m else "",
                "analysis": frac_fix(unq(exp_m.group(1))) if exp_m else "",
                "steps": [frac_fix(s) for s in steps],
                "substances": [], "tags": tags, "checkpoints": [],
                "difficulty": 0, "source": "精选例题",
            })
    return out


def main() -> int:
    ios_q, android_q = parse_swift(), parse_kotlin()
    merged, seen = [], set()
    for q in ios_q + android_q:
        if q["id"] in seen:
            continue
        seen.add(q["id"])
        merged.append(q)
    # 校验：选择题选项/答案下标、解答题步骤、题干非空
    for q in merged:
        assert q["stem"].strip(), q["id"]
        if q["kind"] == "选择题":
            assert len(q["options"]) == 4, (q["id"], q["options"])
            assert 0 <= q["answerIndex"] < 4, q["id"]
            assert q["analysis"].strip(), q["id"]
        else:
            assert q["steps"] and q["answer"].strip(), q["id"]
    payload = {"version": 1, "questions": merged}
    text = json.dumps(payload, ensure_ascii=False, indent=1) + "\n"
    for out in OUTS:
        out.write_text(text, encoding="utf-8")
        print(out.relative_to(ROOT), len(text.encode()))
    print(f"iOS {len(ios_q)} + 安卓内置 {len(android_q)} -> 合并 {len(merged)}"
          f"（选择 {sum(q['kind'] == '选择题' for q in merged)}"
          f" / 解答 {sum(q['kind'] == '解答题' for q in merged)}）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
