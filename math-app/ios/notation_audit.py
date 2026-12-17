#!/usr/bin/env python3
"""数境 MathX 符号规范审计（线B 硬指标，CI 闸门）。

硬指标必须全为 0：
- $ 乱码外露（数据 + Swift 硬编码）
- 斜线分数（数据可见文本 + Swift 字面量 + SVG 图注，轴单位除外）
- √( 括号根式、＜＞全角不等号、f' ASCII 撇号
- 除法误转「、」残余（枚举的、除外）
- 内部话术外露（PBR/MSAA/fps/JSON/未注册/冒充/回退/真3D/专属场景…）
- 向量不超纲（叉乘/叉积/混合积/行列式字样）
- 小数弧度读数（fmt(...) rad）
- 展厅英文资产名直显（中文名映射须覆盖全部模型与环境）
同时校验 MathText 渲染器具备横杠分数/根号全覆盖/上下标/向量箭头，
角度读数走 fmtAngleRad（π 倍数横杠分数）。
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
FAIL = []


def check(name, hits):
    status = "OK " if not hits else "FAIL"
    print(f"[{status}] {name}: {len(hits)}")
    for h in hits[:15]:
        print(f"       {h}")
    if hits:
        FAIL.append(name)


SKIP_KEYS = {"id", "kind", "ref", "moduleId", "moduleRef", "topicRef",
             "checkpointRef", "type", "source", "icon", "paperId",
             "questionId", "checkpointTags", "aliases", "moduleId"}


def json_strings():
    out = []
    for rel in ("math-app/shared/math-data.json",
                "math-app/shared/function-expand.json",
                "math-app/shared/mustknow-a.json",
                "math-app/shared/mustknow-b.json"):
        data = json.load(open(os.path.join(ROOT, rel), encoding="utf-8"))

        def walk(o, k=""):
            if isinstance(o, dict):
                for kk, v in o.items():
                    walk(v, kk)
            elif isinstance(o, list):
                for v in o:
                    walk(v, k)
            elif isinstance(o, str):
                out.append((rel, k, o))
        walk(data)
    return out


def swift_literals():
    out = []
    for f in sorted(glob.glob(os.path.join(
            ROOT, "math-app/ios/MathLab/*.swift"))):
        s = open(f, encoding="utf-8").read()
        # 去掉注释行，避免注释里的内部词误报
        s = "\n".join(line for line in s.split("\n")
                      if not line.strip().startswith("//"))
        for m in re.finditer(r'"((?:\\.|[^"\\])*)"', s):
            out.append((os.path.basename(f), m.group(1)))
    return out


def main():
    js = json_strings()
    vis = [(f, k, s) for f, k, s in js
           if k not in SKIP_KEYS and k not in ("svg", "figureSvg")]
    svg_texts = []
    for f, k, s in js:
        if k in ("svg", "figureSvg"):
            svg_texts += re.findall(r"<text[^>]*>([^<]*)</text>", s)
    lits = swift_literals()
    vis_lits = [(f, t) for f, t in lits
                if re.search(r"[\u4e00-\u9fff]", t)]

    check("$ 乱码（数据）",
          [f"{k}: {s[:80]}" for f, k, s in js if "$" in s])
    check("$ 乱码（Swift 字面量）",
          [f"{f}: {t[:80]}" for f, t in vis_lits
           if re.search(r"(?<!\\)\$(?![0-9])",
                        re.sub(r"\\\([^)]*\)", "", t))])
    check("斜线分数（数据可见文本）",
          [f"{k}: {s[:80]}" for f, k, s in vis if "/" in s])
    check("斜线分数（Swift 字面量）",
          [f"{f}: {t[:80]}" for f, t in vis_lits
           if re.search(r"\d\s*/\s*\d|π\s*/|[a-zA-Zφθ]\s*/\s*[a-zA-Z0-9]",
                        re.sub(r"\\\([^)]*\)", "", t))
           and "帧/秒" not in t])
    check("斜线分数（SVG 图注，轴单位除外）",
          [t for t in svg_texts if "/" in t
           and t not in ("频率/组距", "t/h")])
    check("√( 括号根式（数据）",
          [f"{k}: {s[:80]}" for f, k, s in vis if "√(" in s])
    check("√( 括号根式（Swift）",
          [f"{f}: {t[:80]}" for f, t in vis_lits if "√(" in t])
    check("＜＞全角不等号（数据）",
          [f"{k}: {s[:80]}" for f, k, s in vis if "＜" in s or "＞" in s])
    check("f' ASCII 撇号（数据+Swift）",
          [f"{k}: {s[:80]}" for f, k, s in vis if "f'" in s]
          + [f"{f}: {t[:80]}" for f, t in vis_lits if "f'" in t])
    dunhao = re.compile(
        r"(\|[^|、]{1,40}\|)、(\([^、]{1,40}\)|√[0-9A-Za-z]+"
        r"|[0-9]+(?=[=，；：）]))"
        r"|(?<![0-9、=])(\d+)、(√[0-9A-Za-z]+(?![、等])"
        r"|\([^、]{1,40}\)(?=[=，；：）]))"
        r"|([0-9A-Za-z]+!)、")
    check("除法误转「、」残余",
          [f"{k}: {s[:100]}" for f, k, s in vis if dunhao.search(s)]
          + [f"{k}: {s[:100]}" for f, k, s in vis
             if re.search(r"\([A-Za-z][ᵢ0-9_]*、[A-Za-z]\)", s)])
    interp_bad = []
    for swift in sorted(glob.glob(os.path.join(ROOT, "math-app/ios/MathLab/*.swift"))):
        for line in open(swift, encoding="utf-8").read().split("\n"):
            i = 0
            while i < len(line):
                if line[i:i + 2] == "\\(":
                    depth, j = 1, i + 2
                    while j < len(line) and depth:
                        if line[j] == "(":
                            depth += 1
                        elif line[j] == ")":
                            depth -= 1
                        j += 1
                    if "−" in line[i + 2:j - 1]:
                        interp_bad.append(f"{os.path.basename(swift)}: {line[:80]}")
                    i = j
                else:
                    i += 1
    garble = [
        (r"\\frac\{[^{}]*\}\{\}", "空分母分数"),
        (r"(?<![A-Za-z0-9\\])\d\{[^{}]+\}", "数字花括号分数"),
        (r"[A-Za-z]\\frac\{[^{}]*\}\{[A-Za-z]\}\(",
         "函数比乱码"),
        (r"log\([abc]\)\s*[A-Za-z]", "对数底数括号"),
        (r"s\([xy]\)", "方差下标括号"),
    ]
    for pat, label in garble:
        check(f"公式乱码残余（{label}）",
              [f"{k}: {t[:80]}" for f, k, t in vis if re.search(pat, t)])
    check("插值内数学减号运算符（Swift 编译错误）", interp_bad)
    jargon = re.compile(
        r"PBR|MSAA|\bfps\b|JSON|未注册|冒充|回退|真 ?3D|专属场景"
        r"|math-data|逐件建模|占位|TODO|未实现|假 ?3D|程序化|着色器"
        r"|贴图|渲染端|源码记为")
    # 数据侧只查真正上屏字段（notationRules/figureStandard 等不展示）
    shown_keys = {"core", "derivation", "pitfalls", "formulas", "question",
                  "solution", "comment", "caption", "stem", "options",
                  "explanation", "answerSteps", "principle", "variant",
                  "subtitle", "title", "name", "note", "meaning",
                  "animationSteps", "readouts", "example", "steps",
                  "validation", "examAsks", "expression", "condition",
                  "inputs", "topicTitle", "moduleName", "chapter", "book"}
    check("内部话术外露（数据上屏字段）",
          [f"{k}: {s[:80]}" for f, k, s in vis
           if k in shown_keys and jargon.search(s)])
    check("内部话术外露（Swift 字面量）",
          [f"{f}: {t[:80]}" for f, t in vis_lits if jargon.search(t)])
    check("向量不超纲字样（叉乘/叉积/混合积/行列式）",
          [f"{k}: {s[:80]}" for f, k, s in vis
           if re.search(r"叉乘|叉积|混合积|行列式", s)]
          + [f"{f}: {t[:80]}" for f, t in vis_lits
             if re.search(r"叉乘|叉积|混合积|行列式", t)])
    # 例外：fn-radical 是内部 id；裸 "rad" 是数值直输解析后缀
    # （用户输入 0.79rad 时剥离），不上屏，不是读数。
    check("小数弧度读数 fmt(...) rad",
          [f"{f}: {t[:80]}" for f, t in lits if re.search(r"\brad\b", t)
           and "fn-radical" not in t and t != "rad"])

    # 渲染器与角度格式化能力
    mathtext = open(os.path.join(
        ROOT, "math-app/ios/MathLab/MathText.swift"), encoding="utf-8").read()
    for token in ("case frac", "case sqrt", "case sup", "case sub",
                  "case vec"):
        check(f"MathText 具备 {token}", [] if token in mathtext
              else [f"missing {token}"])
    theme = open(os.path.join(
        ROOT, "math-app/ios/MathLab/Theme.swift"), encoding="utf-8").read()
    check("fmtAngleRad π 倍数读数", [] if "func fmtAngleRad" in theme
          else ["missing fmtAngleRad"])

    # 展厅中文名覆盖
    assets = open(os.path.join(
        ROOT, "math-app/ios/MathLab/MathHDAssets.swift"),
        encoding="utf-8").read()
    stage = open(os.path.join(
        ROOT, "math-app/ios/MathLab/MathHDStage.swift"),
        encoding="utf-8").read()
    models = re.findall(r'"([a-z0-9_]+)"',
                        assets[assets.index("modelNames"):
                               assets.index("materialNames")])
    envs = re.findall(r'"([a-z0-9_]+)"',
                      assets[assets.index("environmentNames"):
                             assets.index("textureCache")])
    check("展厅模型中文名覆盖",
          [m for m in models if f'"{m}":' not in stage])
    check("展厅环境中文名覆盖",
          [e for e in envs if f'"{e}":' not in stage])
    check("展厅不直显英文资产名",
          ["Text(name)" ] if "Text(name)" in stage else [])

    print(f"\n扫描范围: 数据字符串 {len(js)}（可见 {len(vis)}）、"
          f"SVG 图注 {len(svg_texts)}、Swift 中文字面量 {len(vis_lits)}")
    if FAIL:
        print("NOTATION AUDIT FAIL:", ", ".join(FAIL))
        return 1
    print("NOTATION AUDIT PASS（硬指标全 0）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
