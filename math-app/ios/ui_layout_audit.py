#!/usr/bin/env python3
"""数境 MathX UI 布局闸门（线A 2026-12-18）：底部 Tab 遮挡 / 顶部空白 /
册序 / AX 大字体。静态审计，任一硬指标不为 0 即退出码 1。
真机截图仍是最终验收，本脚本只保证代码层全覆盖不回退。"""
import pathlib, re, sys
APP = pathlib.Path(__file__).parent / "MathLab"
files = {p.name: p.read_text() for p in APP.glob("*.swift")}
all_src = "\n".join(files.values())
fails = []

# 1) 底部避让：默认值 >= 88，且每个带 ScrollView 的页面文件都有调用
m = re.search(r"func bottomTabClearance\(_ height: CGFloat = (\d+)\)", files["Theme.swift"])
clearance = int(m.group(1)) if m else 0
calls = all_src.count(".bottomTabClearance()")
print(f"bottomTabClearance default={clearance}pt callSites={calls}")
if clearance < 88: fails.append(f"clearance {clearance} < 88")
# ParamControls 是贴舞台的参数 Dock 组件（内部限高滚动），
# 底部避让由宿主页面负责，不在此列；其余页面文件全查。
for name, src in files.items():
    if name == "ParamControls.swift":
        continue
    if "ScrollView {" in src and ".bottomTabClearance()" not in src:
        fails.append(f"{name}: ScrollView without bottomTabClearance")

# 2) 顶部空白：每个 navigationTitle 必须紧跟 inline 显示模式
titles = re.findall(r"\.navigationTitle\([^\n]*\n\s*\.navigationBarTitleDisplayMode\(\.inline\)", all_src)
total_titles = all_src.count(".navigationTitle(")
print(f"navigationTitle total={total_titles} inline={len(titles)}")
if len(titles) != total_titles:
    fails.append(f"large-title pages remain: {total_titles - len(titles)}")

# 3) 册序：规范表顺序正确，且无中文字典序排册/分类/分组
order = ["必修第一册", "必修第二册", "选择性必修第一册",
         "选择性必修第二册", "选择性必修第三册"]
cp = files["CheckpointsView.swift"]
pos = [cp.find(f'"{b}"') for b in order]
print(f"bookOrder positions={pos}")
if pos != sorted(pos) or -1 in pos: fails.append("bookOrder table wrong/missing")
for pat in [r"Set\(MathContentStore\.modules\.map \{ \$0\.book \}\)\.sorted",
            r"Set\(allQuestions\.map \{ \$0\.category \}\)\.sorted",
            r"Set\(hits\.map \{ \$0\.type \}\)\.sorted"]:
    if re.search(pat, all_src): fails.append(f"lexicographic sort remains: {pat}")

# 4) AX 大字体：首页 hero 自适应存在
home = files["HomeView.swift"]
for needle in ["isAccessibilitySize", "AnyLayout(VStackLayout", "dynamicTypeSize"]:
    if needle not in home: fails.append(f"HomeView missing {needle}")
print("home AX adaptive:", "isAccessibilitySize" in home)

# 5) 不变量：外观三档 + 60fps 封顶未动
if "preferredColorScheme(store.colorScheme)" not in files["MathLabApp.swift"]:
    fails.append("appearance three-way wiring missing")
if "min(max(fpsCap, 30), 60)" not in files["DataStore.swift"]:
    fails.append("60fps cap missing")

if fails:
    print("FAIL:"); [print(" -", f) for f in fails]; sys.exit(1)
print("UI LAYOUT AUDIT PASS (hard fails = 0)")
