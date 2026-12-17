#!/usr/bin/env python3
"""物境 PhysX 线C 步骤3D演出审计：91/91 直达计数 + 数据完整 + 接线检查。

用法：python3 scripts/audit_physx_step3d.py
退出码 0=全过。闸门对应：Gate2 用户可见文字扫描（乱码/内部话术/占位
硬指标 0）、全量计数（91 实验 / 69 DIY / 步数）、DIY 选错 effect
演出覆盖（数据中每个 effect 在台面代码都有演出分支）。
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHARED = ROOT / "phys-app" / "shared"
IOS = ROOT / "phys-app" / "ios" / "PhysLab"

failures = []


def check(cond, msg):
    print(("PASS " if cond else "FAIL ") + msg)
    if not cond:
        failures.append(msg)


data = json.loads((SHARED / "phys-data.json").read_text())
steps_doc = json.loads((SHARED / "phys-steps.json").read_text())
diy = json.loads((SHARED / "phys-diy.json").read_text())
res_steps = json.loads((IOS / "Resources" / "phys-steps.json").read_text())

exp_ids = [e["id"] for e in data["experiments"]]
entries = steps_doc["experiments"]
exp_entries = [e for e in entries if e.get("source") == "experiment"]
diy_entries = [e for e in entries if e.get("source") == "diy"]
by_id = {e["experimentId"]: e for e in entries}

check(len(exp_ids) == 91, f"实验总数 91（实际 {len(exp_ids)}）")
check(len(exp_entries) == 91,
      f"步骤演出实验条目 91/91（实际 {len(exp_entries)}）")
missing = [i for i in exp_ids if i not in by_id]
check(not missing, f"91 实验 id 直达无缺失（缺 {missing}）")
check(len(diy_entries) == 69,
      f"DIY 步骤条目 69/69（实际 {len(diy_entries)}）")
diy_ids = [e["id"] for e in diy["experiments"]]
check(all(i in by_id for i in diy_ids), "69 DIY id 直达无缺失")

valid_actions = {a["id"] for a in steps_doc["actionLibrary"]}
total_steps = sum(len(e["steps"]) for e in entries)
exp_steps = sum(len(e["steps"]) for e in exp_entries)
check(steps_doc["stepCount"] == total_steps,
      f"stepCount 一致（{total_steps}，实验 {exp_steps} + DIY "
      f"{total_steps - exp_steps}）")
check(all(len(e["steps"]) >= 5 for e in exp_entries),
      "每实验步骤 >=5")
bad_action = [(e["experimentId"], s["action"]) for e in entries
              for s in e["steps"] if s["action"] not in valid_actions]
check(not bad_action, f"动作全部在动作库内（坏 {bad_action[:5]}）")
no_focus = [e["experimentId"] for e in exp_entries
            for s in e["steps"] if not s.get("focus")]
check(not no_focus, f"实验每步焦点器材非空（缺 {no_focus[:5]}）")
empty_text = [(e["experimentId"], s["title"]) for e in entries
              for s in e["steps"]
              if not s["title"].strip() or not s["description"].strip()]
check(not empty_text, f"步骤标题/描述非空（空 {empty_text[:5]}）")
check(all(2.5 <= s["duration"] <= 6 for e in entries for s in e["steps"]),
      "步骤时长在 2.5–6s")
# 每实验至少一步现象启动（release/ignite/observe）与一步测量/读数/作图
no_phenomenon = [e["experimentId"] for e in exp_entries
                 if not any(s["action"] in ("release", "ignite", "observe")
                            for s in e["steps"])]
check(not no_phenomenon, f"每实验有现象启动步（缺 {no_phenomenon}）")
no_read = [e["experimentId"] for e in exp_entries
           if not any(s["action"] in ("measure", "read", "graph")
                      for s in e["steps"])]
check(not no_read, f"每实验有测量/读数/作图步（缺 {no_read}）")

# Gate2：乱码/内部话术/占位硬指标 0（仅扫本线数据）
blob = json.dumps(steps_doc, ensure_ascii=False)
for token in ["�", "无手自动化", "图示见原卷", "TODO", "占位",
              "100.000", "3.00000", "JSON", "sceneKind ="]:
    check(token not in blob, f"Gate2 扫描无「{token}」")

# shared 与 Resources 同步
check(res_steps == steps_doc, "shared 与 Resources phys-steps.json 一致")

# DIY effect 演出覆盖：数据中每个错误 effect 在台面代码有分支
effects = sorted({o["effect"] for e in diy["experiments"]
                  for s in e["slots"] for o in s["options"]
                  if not o["correct"]})
diy_swift = (IOS / "PhysDiy.swift").read_text()
uncovered = [e for e in effects
             if f'"{e}"' not in diy_swift]
check(not uncovered,
      f"DIY 选错 effect 演出覆盖 {len(effects)}/{len(effects)}"
      f"（未覆盖 {uncovered}）")
wrong_total = sum(1 for e in diy["experiments"] for s in e["slots"]
                  for o in s["options"] if not o["correct"])
print(f"INFO DIY 69 实验 / "
      f"{sum(len(e['slots']) for e in diy['experiments'])} 槽位 / "
      f"{sum(len(s['options']) for e in diy['experiments'] for s in e['slots'])}"
      f" 选项 / {wrong_total} 个选错选项，effect 类 {effects}")

# Swift 接线
stage_swift = (IOS / "PhysStepStage.swift").read_text()
exp_swift = (IOS / "ExperimentsView.swift").read_text()
phys3d = (IOS / "Phys3D.swift").read_text()
check("PhysStepStageView(experimentId: experiment.id" in exp_swift,
      "实验详情按 id 直达步骤 3D 演出")
check("PhysStepsMatcher" not in
      (IOS / "PhysIntegration.swift").read_text(),
      "旧标题模糊匹配已删除")
for token in ["scrubTime", "stepOverlay", "cameraGoal",
              "continuousRendering", "integrateTicks"]:
    check(token in phys3d, f"Phys3D 引擎接口 {token}")
for token in ["拖进度", "上一步", "下一步", "重播", "参数联动",
              "autoSweepAdjustParam"]:
    check(token in stage_swift, f"播放器能力「{token}」")
actions_in_swift = set(re.findall(r'case "(\w+)":', stage_swift))
missing_rig = [a for a in valid_actions if a not in stage_swift]
check(not missing_rig, f"13 类动作 rig 编排齐全（缺 {missing_rig}）")
check("PhysStepStage.swift" in
      (ROOT / "phys-app/ios/gen_pbxproj.py").read_text(),
      "gen_pbxproj 注册 PhysStepStage.swift")
check("PhysStepStage.swift" in
      (ROOT / "phys-app/ios/PhysLab.xcodeproj/project.pbxproj").read_text(),
      "xcodeproj 含 PhysStepStage.swift")

print()
if failures:
    print(f"审计失败 {len(failures)} 项")
    sys.exit(1)
print(f"审计全过：实验 91/91、DIY 69/69、总步数 {total_steps}"
      f"（实验 {exp_steps} + DIY {total_steps - exp_steps}）")
