#!/usr/bin/env python3
"""安卓 parity 数据校验：三份一致 + 计数 + 字段完整。用法：python3 chem-app/shared/validate_parity.py"""
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "chem-app/android/app/src/main/assets"
SHARED = ROOT / "chem-app/shared"
IOS_RES = ROOT / "chem-app/ios/ChemLab/Resources"


def md5(p: Path) -> str:
    return hashlib.md5(p.read_bytes()).hexdigest()


def load(p: Path):
    return json.loads(p.read_text(encoding="utf-8"))


def main() -> int:
    errors = []

    def check(cond, msg):
        print(("OK  " if cond else "FAIL") + " " + msg)
        if not cond:
            errors.append(msg)

    # 三份一致：shared / iOS Resources / 安卓 assets
    for name in ("diy-lab.json", "exam-analysis.json", "chem-data.json"):
        hashes = {md5(SHARED / name), md5(IOS_RES / name), md5(ASSETS / name)}
        check(len(hashes) == 1, f"{name} 三份字节一致 {hashes}")
    # 例题两份一致（iOS 题源为 Questions.swift 内置表，shared 为其导出）
    check(md5(SHARED / "chem-questions.json") == md5(ASSETS / "chem-questions.json"),
          "chem-questions.json shared/安卓 assets 两份一致")

    chem = load(SHARED / "chem-data.json")
    exp_ids = {e["id"] for e in chem["experiments"]}

    exam = load(ASSETS / "exam-analysis.json")
    total = sum(len(v) for v in exam.values())
    check(set(exam) == exp_ids and len(exam) == 111, f"考场解析覆盖实验 {len(exam)}/111")
    check(total == 703, f"考场解析总条数 {total}（期望 703）")
    check(min(len(v) for v in exam.values()) >= 6,
          f"每实验最少 {min(len(v) for v in exam.values())} 条（≥6）")
    five = all(all(item.get(k, "").strip() for k in
                   ("type", "question", "answer", "principle", "pitfall", "variant"))
               for v in exam.values() for item in v)
    check(five, "考场解析五段（问题/回答/原理/易错点/变式）字段全非空")

    diy = load(ASSETS / "diy-lab.json")
    exps = diy["experiments"]
    slots = sum(len(e["diy"]["slots"]) for e in exps.values())
    options = sum(len(s["options"]) for e in exps.values() for s in e["diy"]["slots"])
    particles = sum(len(e["micro"]["particles"]) for e in exps.values())
    reveals = sum(len(e["reveal"]) for e in exps.values())
    conditions = sum(len(e["diy"]["conditions"]) for e in exps.values())
    check(len(diy["categories"]) == 7, f"DIY 大类 {len(diy['categories'])}（期望 7）")
    check(set(exps) == exp_ids and len(exps) == 111, f"DIY 覆盖实验 {len(exps)}/111")
    check(slots == 381, f"DIY 槽位 {slots}（期望 381）")
    check(options == 1415, f"DIY 选项 {options}（期望 1415）")
    check(particles == 556, f"DIY 微观粒子 {particles}（期望 556）")
    check(reveals == 432, f"DIY 点一下揭晓 {reveals}（期望 432）")
    print(f"     DIY 条件滑杆 {conditions} 个")
    one_correct = all(
        sum(1 for o in s["options"] if o["correct"]) == 1
        for e in exps.values() for s in e["diy"]["slots"])
    check(one_correct, "DIY 每槽恰有 1 个正确选项")
    feedback = all(o.get("feedback", "").strip()
                   for e in exps.values() for s in e["diy"]["slots"]
                   for o in s["options"])
    check(feedback, "DIY 每选项都有后果/纠错反馈文案")

    questions = load(ASSETS / "chem-questions.json")["questions"]
    choice = [q for q in questions if q["kind"] == "选择题"]
    solve = [q for q in questions if q["kind"] == "解答题"]
    check(len(questions) == 53, f"例题总数 {len(questions)}（iOS 34 + 安卓精选 19）")
    print(f"     选择 {len(choice)} / 解答 {len(solve)}")
    check(len({q["id"] for q in questions}) == len(questions), "例题 id 无重复")
    check(all(len(q["options"]) == 4 and 0 <= q["answerIndex"] < 4
              and q["analysis"].strip() for q in choice),
          "选择题 4 选项/答案下标/解析完整")
    check(all(q["steps"] and q["answer"].strip() for q in solve),
          "解答题分步解答/答案完整")

    print("结果：" + ("全部通过" if not errors else f"{len(errors)} 项失败"))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
