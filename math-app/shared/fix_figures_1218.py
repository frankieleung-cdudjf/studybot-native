#!/usr/bin/env python3
"""数境 MathX 作图整改（2026-12-18 补充）：按做题习惯作图。

- 统计 19 考点原为占位文字「统计图」，逐个重绘真图（抽样/直方图/茎叶/
  百分位/数字特征/流程等），坐标轴、刻度、字母标注齐全。
- 长方体顶点字母纠正：C₁/D₁ 原标在下底后排顶点处，改为 C/D，
  上底后排补 C₁/D₁；隐藏棱 AD、DC、DD₁ 虚线（虚实分明）。
- 解三角形图补 A、B、C 角弧与角标，边 a/b/c 与对角对应，斜线改 ⁄。
- 圆锥/空间/角度/计数重复图逐考点加专属标注与标记，不再一图多用。
- 全量标签防重叠：估算文字包围盒（中文全宽），重叠标签自动错开，
  越界标签钳回画布，文字加白色描边光晕压线可读。
运行顺序：fix_bank_1218.py 之后运行本脚本；三处数据同步。
"""
import collections
import json
import math
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
PATHS = [ROOT / "math-app/shared/math-data.json",
         ROOT / "math-app/ios/MathLab/Resources/math-data.json",
         ROOT / "math-app/android/app/src/main/assets/math-data.json"]
INK, BLUE, GREY, RED, FILL = "#1a2333", "#2456a6", "#66707f", "#b3261e", "#e3ebf7"


def T(x, y, s, size=11.5, fill=INK, anchor="middle", weight=""):
    w = f' font-weight="{weight}"' if weight else ""
    return (f'<text x="{x}" y="{y}" text-anchor="{anchor}" '
            f'font-size="{size}" fill="{fill}"{w}>{s}</text>')


def L(x1, y1, x2, y2, stroke=INK, w=1.3, dash=""):
    d = f' stroke-dasharray="{dash}"' if dash else ""
    return (f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" '
            f'stroke="{stroke}" stroke-width="{w}"{d}/>')


def C(cx, cy, r, fill="none", stroke=INK, w=1.3):
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="{w}"/>')


def R(x, y, w, h, fill=FILL, stroke=BLUE):
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="1.3"/>')


def arrow(x1, y1, x2, y2, stroke=INK):
    ang = math.atan2(y2 - y1, x2 - x1)
    p = []
    for da in (2.7, -2.7):
        p.append(f"{x2 + 8 * math.cos(ang + da):.1f},"
                 f"{y2 + 8 * math.sin(ang + da):.1f}")
    return (L(x1, y1, x2, y2, stroke, 1.4)
            + f'<polygon points="{x2},{y2} {p[0]} {p[1]}" fill="{stroke}"/>')


def axes(x0=46, y0=146, x1=296, y1=26, xlabel="", ylabel=""):
    s = arrow(x0, y0, x1, y0) + arrow(x0, y0, x0, y1)
    s += T(x0 - 8, y0 + 14, "O", 11)
    if xlabel:
        s += T(x1 - 4, y0 + 16, xlabel, 11, GREY, "end")
    if ylabel:
        s += T(x0 + 4, y1 - 6, ylabel, 11, GREY, "start")
    return s


def dots_grid(x0, y0, cols, rows, dx=22, dy=22, hi=(), r=5):
    s = ""
    for i in range(cols * rows):
        cx, cy = x0 + (i % cols) * dx, y0 + (i // cols) * dy
        if i in hi:
            s += C(cx, cy, r + 2.5, "#f6d8d5", RED, 1.6)
        s += C(cx, cy, r, BLUE if i in hi else "#c9d6ea", INK, 0.9)
    return s


def histogram(heights, labels, marks=(), ylabel="频率/组距"):
    s = axes(ylabel=ylabel)
    bw = 240 / len(heights)
    for i, h in enumerate(heights):
        x = 52 + i * bw
        s += R(x + 1, 146 - h, bw - 2, h)
        s += T(x + bw / 2, 160, labels[i], 10.5, GREY)
    for x, lab, col in marks:
        s += L(x, 146, x, 44, col, 1.6, "4 3") + T(x, 36, lab, 11, col)
    return s


def stat_figure(sp_id):
    """19 个统计考点逐个真图，viewBox 320x176，标签不重叠。"""
    body = ""
    if sp_id == "cp-246-1":
        body = (dots_grid(36, 44, 5, 3, hi=set(range(15)))
                + T(80, 132, "全面调查：人人查", 11.5)
                + dots_grid(196, 44, 5, 3, hi={2, 7, 11})
                + T(240, 132, "抽样调查：查样本", 11.5)
                + T(160, 162, "总体大或带破坏性时用抽样", 11, GREY))
    elif sp_id == "cp-246-2":
        body = (dots_grid(70, 40, 8, 3, 26, 26, hi={3, 10, 17, 21})
                + T(160, 140, "简单随机抽样：每个个体入样机会均等", 11.5)
                + T(160, 162, "抽签法 / 随机数法，红圈为入样个体", 11, GREY))
    elif sp_id == "cp-246-3":
        for i, (lab, hi) in enumerate([("第一层", {1, 5}), ("第二层", {0, 4}),
                                       ("第三层", {2})]):
            y = 34 + i * 40
            body += R(36, y - 16, 248, 34, "#f2f6fc", GREY)
            body += T(66, y + 4, lab, 11.5)
            body += dots_grid(112, y, 6, 1, 26, 26, hi=hi, r=4.5)
        body += T(160, 166, "分层抽样：层内抽样，各层按比例分配", 11.5)
    elif sp_id == "cp-246-4":
        for i, (lab, total, take) in enumerate(
                [("甲层 600人", 150, 30), ("乙层 300人", 75, 15),
                 ("丙层 100人", 25, 5)]):
            y = 44 + i * 38
            body += T(74, y + 4, lab, 11, INK, "end")
            body += R(82, y - 11, total, 20, "#c9d6ea", BLUE)
            body += R(82, y - 11, take * 2, 20, "#f6d8d5", RED)
            body += T(246, y + 4, f"抽 {take} 人", 11, RED, "start")
        body += T(160, 166, "按层人数比例分配样本量，再加权估计总体", 11.5)
    elif sp_id == "cp-246-5":
        body = (R(112, 18, 96, 30, "#fff", INK) + T(160, 38, "总体结构？", 12)
                + arrow(140, 48, 84, 78) + arrow(180, 48, 236, 78)
                + R(28, 80, 112, 32) + T(84, 94, "差异明显", 11)
                + T(84, 108, "分层抽样", 11.5, BLUE)
                + R(180, 80, 112, 32) + T(236, 94, "差异不大", 11)
                + T(236, 108, "简单随机抽样", 11.5, BLUE)
                + T(160, 142, "先看总体结构与代表性，再选抽样方法", 11.5)
                + T(160, 164, "抽样方法选择与辨析", 11, GREY))
    elif sp_id == "cp-247-1":
        body = histogram([34, 62, 92, 70, 40],
                         ["0~10", "10~20", "20~30", "30~40", "40~50"])
        body += T(196, 52, "小矩形面积", 11, RED)
        body += T(196, 68, "= 该组频率", 11, RED)
    elif sp_id == "cp-247-2":
        body = histogram([30, 58, 90, 68, 38],
                         ["0~10", "10~20", "20~30", "30~40", "40~50"],
                         marks=[(172, "众数", RED), (196, "中位数", BLUE),
                                (220, "平均数", "#1c7c4d")])
    elif sp_id == "cp-247-3":
        body = T(160, 30, "茎叶图（茎为十位，叶为个位）", 12)
        for i, (stem, leaf) in enumerate(
                [("1", "2 5 8"), ("2", "0 3 3 7"), ("3", "1 4 9"),
                 ("4", "2 6")]):
            y = 58 + i * 26
            body += T(118, y, stem, 13, BLUE)
            body += L(132, y - 12, 132, y + 6, GREY, 1.2)
            body += T(146, y, leaf, 13, INK, "start")
        body += T(160, 168, "数据全部保留，不损失原始信息", 11, GREY)
    elif sp_id in ("cp-247-4", "cp-247-5"):
        body = arrow(30, 96, 298, 96)
        for i in range(13):
            x = 44 + i * 20
            body += C(x, 96, 4.5, BLUE, INK, 0.9)
        for x, lab in [(104, "25%"), (164, "50% 中位数"), (224, "75%")]:
            body += L(x, 96, x, 62, RED, 1.5, "4 3") + T(x, 52, lab, 11, RED)
        body += T(160, 130, "数据由小到大排序，百分位数定位置", 11.5)
        body += T(160, 156, "用样本百分位数估计总体分布位置"
                  if sp_id == "cp-247-5" else "第 p 百分位数：p% 的数据不大于它",
                  11, GREY)
    elif sp_id == "cp-248-1":
        body = arrow(36, 110, 298, 110)
        for x in [80, 110, 130, 130, 130, 160, 190, 230]:
            body += C(x, 110, 5, BLUE, INK, 0.9)
        for x, lab, col in [(130, "众数", RED), (145, "中位数", BLUE),
                            (172, "平均数", "#1c7c4d")]:
            body += L(x, 110, x, 66, col, 1.5, "4 3") + T(x, 56, lab, 11, col)
        body += T(160, 142, "众数看频数最高，中位数看位置，平均数看总和", 11.5)
    elif sp_id == "cp-248-2":
        body = T(52, 52, "甲", 12, BLUE)
        for x in [120, 145, 160, 175, 200]:
            body += C(x, 48, 5, BLUE, INK, 0.9)
        body += L(160, 30, 160, 66, RED, 1.5, "4 3") + T(160, 22, "平均数相同", 11, RED)
        body += T(52, 112, "乙", 12, BLUE)
        for x in [70, 110, 160, 210, 250]:
            body += C(x, 108, 5, "#f6d8d5", RED, 1.2)
        body += L(160, 90, 160, 126, RED, 1.5, "4 3")
        body += T(160, 152, "乙更分散：方差、标准差更大，稳定性更差", 11.5)
    elif sp_id == "cp-248-3":
        body = arrow(36, 56, 298, 56) + T(52, 40, "原数据 x", 11, GREY, "start")
        for x, lab in [(90, "1"), (150, "2"), (210, "3")]:
            body += C(x, 56, 5, BLUE, INK, 0.9) + T(x, 76, lab, 11)
            body += arrow(x, 84, x + 30, 118, RED)
        body += arrow(36, 132, 298, 132) + T(52, 116, "y = 2x + 1", 11, RED, "start")
        for x, lab in [(120, "3"), (180, "5"), (240, "7")]:
            body += C(x, 132, 5, "#f6d8d5", RED, 1.2) + T(x, 154, lab, 11)
        body += T(160, 170, "平均数变为 2x̄+1，方差变为 4 倍", 11.5)
    elif sp_id == "cp-248-4":
        for i, (lab, xs, col) in enumerate(
                [("甲组", [110, 135, 155, 175, 195], BLUE),
                 ("乙组", [70, 120, 155, 195, 245], RED)]):
            y = 58 + i * 52
            body += T(46, y + 4, lab, 12, col)
            body += arrow(66, y, 298, y, GREY)
            for x in xs:
                body += C(x, y, 5, col, INK, 0.9)
            body += L(155, y - 18, 155, y + 18, INK, 1.4, "4 3")
        body += T(155, 30, "平均数相同", 11, INK)
        body += T(160, 158, "比水平看平均数，比稳定性看方差", 11.5)
    elif sp_id == "cp-248-5":
        body = (R(36, 44, 104, 56) + T(88, 68, "甲组 n₁=30", 11.5)
                + T(88, 90, "平均数 80", 11.5, BLUE)
                + R(180, 44, 104, 56, "#f6d8d5", RED)
                + T(232, 68, "乙组 n₂=20", 11.5)
                + T(232, 90, "平均数 70", 11.5, RED)
                + arrow(88, 104, 150, 128) + arrow(232, 104, 172, 128)
                + T(160, 150, "合并平均数按样本量加权：(30·80+20·70)/50=76"
                    .replace("/", "⁄"), 11.5))
    elif sp_id == "cp-249-1":
        for i, h in enumerate([34, 58, 44]):
            body += R(36 + i * 26, 116 - h, 20, h)
        body += T(62, 136, "条形图", 11)
        pts = "126,104 152,72 178,88 204,52"
        body += (f'<polyline points="{pts}" fill="none" stroke="{BLUE}" '
                 'stroke-width="2"/>')
        body += T(165, 136, "折线图", 11)
        body += C(258, 82, 34, FILL, BLUE, 1.4)
        body += (f'<path d="M258 82 L258 48 A34 34 0 0 1 287 99 Z" '
                 f'fill="#f6d8d5" stroke="{RED}" stroke-width="1.3"/>')
        body += T(258, 136, "扇形图", 11)
        body += T(160, 162, "先认图表类型与要素，再读数下结论", 11.5)
    elif sp_id == "cp-249-2":
        steps = ["提出问题", "抽样收集", "整理数据", "分析特征", "推断结论"]
        for i, s in enumerate(steps[:3]):
            x = 22 + i * 102
            body += R(x, 34, 84, 34, "#fff", BLUE) + T(x + 42, 56, s, 11.5)
            if i < 2:
                body += arrow(x + 86, 51, x + 100, 51)
        for i, s in enumerate(steps[3:]):
            x = 74 + i * 102
            body += R(x, 104, 84, 34, "#fff", BLUE) + T(x + 42, 126, s, 11.5)
            if i == 0:
                body += arrow(x + 86, 121, x + 100, 121)
        body += arrow(268, 70, 218, 102)
        body += T(160, 164, "统计案例完整流程，结论注明把握程度", 11, GREY)
    elif sp_id == "cp-249-3":
        body += axes(30, 146, 148, 30, ylabel="纵轴从 90 起")
        body += R(56, 146 - 78, 26, 78, "#f6d8d5", RED)
        body += R(98, 146 - 96, 26, 96, "#f6d8d5", RED)
        body += T(69, 160, "甲 95", 10.5) + T(111, 160, "乙 100", 10.5)
        body += axes(176, 146, 302, 30, ylabel="纵轴从 0 起")
        body += R(202, 146 - 76, 26, 76)
        body += R(244, 146 - 80, 26, 80)
        body += T(215, 160, "甲 95", 10.5) + T(257, 160, "乙 100", 10.5)
        body += T(160, 172, "纵轴起点不为 0，条高差距被夸大", 11, RED)
    elif sp_id == "cp-249-4":
        body = axes(ylabel="频率")
        body += L(46, 86, 296, 86, RED, 1.6, "5 4")
        body += T(252, 76, "概率 0.5", 11, RED)
        pts = [(70, 58), (105, 108), (140, 72), (175, 98), (210, 82),
               (245, 90), (280, 86)]
        body += ('<polyline points="' + " ".join(f"{x},{y}" for x, y in pts)
                 + f'" fill="none" stroke="{BLUE}" stroke-width="2"/>')
        for x, y in pts:
            body += C(x, y, 4, BLUE, INK, 0.9)
        body += T(160, 164, "试验次数越多，频率越稳定于概率", 11.5)
    return (f'<svg viewBox="0 0 320 176" class="w-full">{body}</svg>')



TEXT_RE = re.compile(r"<text([^>]*)>(.*?)</text>", re.S)


def text_width(s, fs):
    w = 0.0
    for ch in re.sub(r"<[^>]+>", "", s):
        if ord(ch) >= 0x2E80:
            w += fs
        elif ch in "₁₂₃₄₅₆₇₈₉₀":
            w += fs * 0.55
        elif ch == " ":
            w += fs * 0.32
        else:
            w += fs * 0.58
    return w


def label_boxes(svg):
    boxes = []
    for m in TEXT_RE.finditer(svg):
        attrs, content = m.group(1), m.group(2)
        xm = re.search(r'x="([\d.-]+)"', attrs)
        ym = re.search(r'y="([\d.-]+)"', attrs)
        if not xm or not ym:
            continue
        fsm = re.search(r'font-size="([\d.]+)"', attrs)
        fs = float(fsm.group(1)) if fsm else 12.0
        anchor = ("middle" if 'text-anchor="middle"' in attrs else
                  "end" if 'text-anchor="end"' in attrs else "start")
        x, y = float(xm.group(1)), float(ym.group(1))
        w = text_width(content, fs)
        x0 = x - w / 2 if anchor == "middle" else x - w if anchor == "end" else x
        boxes.append({"m": m, "x": x, "y": y, "fs": fs, "w": w,
                      "x0": x0, "y0": y - fs, "x1": x0 + w, "y1": y,
                      "text": re.sub(r"<[^>]+>", "", content)})
    return boxes


def deoverlap(svg):
    """标签包围盒重叠则逐个错开（优先上下），并钳回 viewBox。"""
    vm = re.search(r'viewBox="([\d.\s-]+)"', svg)
    if not vm:
        return svg, 0
    vx, vy, vw, vh = [float(v) for v in vm.group(1).split()]
    boxes = label_boxes(svg)
    for b in boxes:
        if b["w"] > vw - 4:
            scale = (vw - 4) / b["w"]
            b["fs"] = round(b["fs"] * scale, 1)
            b["w"] *= scale
            b["x0"] = b["x"] - b["w"] / 2 if b["x0"] < b["x"] else b["x"]
            b["x1"] = b["x0"] + b["w"]
            b["y0"] = b["y"] - b["fs"]
    moved = 0
    for _ in range(60):
        changed = False
        for i, b in enumerate(boxes):
            # 钳回画布
            dx = dy = 0.0
            if b["x0"] < vx + 1:
                dx = vx + 1 - b["x0"]
            elif b["x1"] > vx + vw - 1:
                dx = vx + vw - 1 - b["x1"]
            if b["y0"] < vy + 1:
                dy = vy + 1 - b["y0"]
            elif b["y1"] > vy + vh - 1:
                dy = vy + vh - 1 - b["y1"]
            if dx or dy:
                b["x"] += dx; b["y"] += dy
                b["x0"] += dx; b["x1"] += dx; b["y0"] += dy; b["y1"] += dy
                changed = True; moved += 1
            for a in boxes[:i]:
                ox = min(a["x1"], b["x1"]) - max(a["x0"], b["x0"])
                oy = min(a["y1"], b["y1"]) - max(a["y0"], b["y0"])
                if ox > 1 and oy > 1:
                    # 沿重叠较小的方向把后一个标签推开
                    if oy <= ox:
                        step = oy + 1.5
                        if b["y"] + step <= vy + vh - 1:
                            b["y"] += step; b["y0"] += step; b["y1"] += step
                        else:
                            b["y"] -= step; b["y0"] -= step; b["y1"] -= step
                    else:
                        step = ox + 1.5
                        if b["x1"] + step <= vx + vw - 1:
                            b["x"] += step; b["x0"] += step; b["x1"] += step
                        else:
                            b["x"] -= step; b["x0"] -= step; b["x1"] -= step
                    changed = True; moved += 1
        if not changed:
            break
    # 仍重叠则扩高画布，把最靠下的标签下移一行
    for _ in range(3):
        bad = [b for i, b in enumerate(boxes) for a in boxes[:i]
               if min(a["x1"], b["x1"]) - max(a["x0"], b["x0"]) > 1
               and min(a["y1"], b["y1"]) - max(a["y0"], b["y0"]) > 1]
        if not bad:
            break
        vh += 24
        svg = re.sub(r'viewBox="[\d.\s-]+"',
                     f'viewBox="{vx:g} {vy:g} {vw:g} {vh:g}"', svg, count=1)
        for b in bad:
            dy = (vy + vh - 4) - b["y"]
            b["y"] += dy; b["y0"] += dy; b["y1"] += dy
            moved += 1
    # 写回坐标 + 白色光晕（压线可读，做题图习惯）
    out, last = [], 0
    for b in boxes:
        m = b["m"]
        out.append(svg[last:m.start()])
        tag = m.group(0)
        tag = re.sub(r'x="[\d.-]+"', f'x="{b["x"]:.1f}"', tag, count=1)
        if 'font-size="' in tag:
            tag = re.sub(r'font-size="[\d.]+"',
                         f'font-size="{b["fs"]}"', tag, count=1)
        tag = re.sub(r'y="[\d.-]+"', f'y="{b["y"]:.1f}"', tag, count=1)
        if "paint-order" not in tag:
            tag = tag.replace("<text", '<text paint-order="stroke" '
                              'stroke="#ffffff" stroke-width="2.6" '
                              'stroke-linejoin="round"', 1)
        out.append(tag)
        last = m.end()
    out.append(svg[last:])
    return "".join(out), moved


def fix_cube(svg):
    """长方体顶点字母纠正 + 隐藏棱虚线。"""
    if "C₁" not in svg or 'x="238" y="148"' not in svg:
        return svg
    svg = svg.replace('x="238" y="148" text-anchor="middle" '
                      'font-size="11.5" fill="#1a2333">C₁<',
                      'x="238" y="148" text-anchor="middle" '
                      'font-size="11.5" fill="#1a2333">C<')
    svg = svg.replace('x="122" y="148" text-anchor="middle" '
                      'font-size="11.5" fill="#1a2333">D₁<',
                      'x="112" y="148" text-anchor="middle" '
                      'font-size="11.5" fill="#1a2333">D<')
    add = (T(238, 40, "C₁", 11.5) + T(122, 40, "D₁", 11.5)
           + L(134, 136, 226, 136, GREY, 1.1, "4 3")
           + L(134, 44, 134, 136, GREY, 1.1, "4 3"))
    return svg.replace("</svg>", add + "</svg>")


def angle_arc(cx, cy, r, a1, a2, label, lx, ly):
    x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
    x2, y2 = cx + r * math.cos(a2), cy + r * math.sin(a2)
    sweep = 1 if a2 > a1 else 0
    return (f'<path d="M{x1:.1f} {y1:.1f} A{r} {r} 0 0 {sweep} '
            f'{x2:.1f} {y2:.1f}" fill="none" stroke="{RED}" '
            f'stroke-width="1.5"/>' + T(lx, ly, label, 11.5, RED))


def fix_triangle(svg):
    """解三角形：A(55,145) B(270,145) C(125,40) 补角弧角标。"""
    if 'x1="55" y1="145" x2="270" y2="145"' not in svg:
        return svg
    svg = svg.replace("a/sinA = b/sinB = c/sinC = 2R",
                      "a⁄sinA = b⁄sinB = c⁄sinC = 2R")
    svg = svg.replace(">a = 2RsinA<", ">a<")
    add = ""
    # 角 A：AB 向右、AC 向右上
    add += angle_arc(55, 145, 26, -math.atan2(105, 70), 0, "A", 92, 136)
    # 角 B：BA 向左、BC 向左上
    add += angle_arc(270, 145, 26, math.pi, math.pi + math.atan2(105, 145),
                     "B", 232, 136)
    # 角 C：CA 向左下、CB 向右下
    add += angle_arc(125, 40, 24, math.atan2(105, -70), math.atan2(105, 145),
                     "C", 125, 82)
    return svg.replace("</svg>", add + "</svg>")


# 重复图逐考点专属标注（替换底部泛化说明，内容与考点对应）
ANNOT = {
    "cp-224-1": "单位圆：sin α=MP，cos α=OM，tan α=AT",
    "cp-227-1": "两终边点距离给出 cos(α−β)，和差公式由此推出",
    "cp-224-3": "点 (cos α，sin α) 在单位圆上：sin²α+cos²α=1",
    "cp-225-1": "诱导公式：奇变偶不变，符号看象限（α 看作锐角）",
    "cp-265-5": "直线与椭圆：联立消元，Δ 判相交/相切/相离",
    "cp-265-6": "弦长 |AB|=√(1+k²)|x₁−x₂|，中点弦用点差法",
    "cp-269-1": "直线与圆锥曲线：联立、韦达、弦长三步走",
    "cp-269-4": "定值问题：韦达代入后参数恰好消去",
    "cp-269-6": "探索性问题：假设存在，列方程后检验范围",
    "cp-266-1": "双曲线定义：||PF₁|−|PF₂||=2a（0<2a<2c）",
    "cp-266-2": "几何性质：范围、对称、顶点、渐近线、离心率",
    "cp-266-3": "由渐近线定 a∶b，再过一点定方程",
    "cp-266-4": "离心率与渐近线：e²=1+(b⁄a)²，斜率定 e",
    "cp-266-5": "直线与双曲线：Δ 与渐近线方向共同判断",
    "cp-266-6": "对照椭圆：双曲线 e>1 且有渐近线",
    "cp-267-1": "抛物线定义：|PF| 等于 P 到准线 l 的距离",
    "cp-267-2": "几何性质：顶点 O、轴为 x 轴、焦点 F、准线 l",
    "cp-267-3": "焦半径 |PF|=x₀+p⁄2，等于到准线距离",
    "cp-267-4": "直线与抛物线：联立消元，Δ 判位置关系",
    "cp-269-2": "定点问题：含参直线/曲线恒过定点",
    "cp-269-3": "定点问题：分离参数，令系数为零求定点",
    "cp-255-5": "空间向量综合：基底分解或建系坐标运算",
    "cp-257-1": "向量证平行：方向向量共线、法向量垂直",
    "cp-257-2": "向量证垂直：数量积为零、法向量平行",
    "cp-257-4": "规范建系：A 为原点，AB、AD、AA₁ 为三轴",
    "cp-258-1": "异面直线角：方向向量夹角取锐角，θ∈(0°，90°]",
    "cp-259-4": "探索性问题：棱上设动点 P，参数表示坐标",
    "cp-281-2": "组合 C(8,3)=8·7·6⁄(3·2·1)=56，无序选取",
    "cp-281-6": "排列与组合辨析：有序用 A，无序用 C",
}


def annotate(svg, sp_id):
    note = ANNOT.get(sp_id)
    if not note:
        return svg
    # 替换最后一个底部说明文字（y 最大者），无则追加
    boxes = label_boxes(svg)
    bottom = [b for b in boxes if b["y"] > 150]
    if bottom:
        b = max(bottom, key=lambda z: z["y"])
        m = b["m"]
        tag = re.sub(r">.*?</text>", f">{note}</text>", m.group(0),
                     flags=re.S)
        return svg[:m.start()] + tag + svg[m.end():]
    vm = re.search(r'viewBox="([\d.\s-]+)"', svg)
    vh = float(vm.group(1).split()[3]) if vm else 190
    return svg.replace("</svg>", T(160, vh - 6, note, 10.5, GREY) + "</svg>")


def main():
    d = json.loads(PATHS[0].read_text(encoding="utf-8"))
    subs = [sp for b in d["checkpoints"]["tree"] for ch in b["chapters"]
            for m in ch["modules"] for sp in m["subPoints"]]
    stats = collections.Counter()
    for sp in subs:
        diag = sp["fivePart"]["diagram"]
        if diag["kind"] == "statFig":
            diag["svg"] = stat_figure(sp["id"])
            stats["stat_redrawn"] += 1
        diag["svg"] = fix_cube(diag["svg"])
        if diag["kind"] == "triFig":
            diag["svg"] = fix_triangle(diag["svg"])
        diag["svg"] = annotate(diag["svg"], sp["id"])
        diag["svg"] = diag["svg"].replace("a/sinA", "a⁄sinA")
        diag["svg"], moved = deoverlap(diag["svg"])
        stats["diagram_labels_moved"] += moved
    for e in d["examples"]:
        if e.get("figureSvg"):
            e["figureSvg"] = fix_cube(e["figureSvg"])
            e["figureSvg"], moved = deoverlap(e["figureSvg"])
            stats["example_labels_moved"] += moved
    raw = json.dumps(d, ensure_ascii=False, indent=1)
    for path in PATHS:
        path.write_text(raw, encoding="utf-8")
    # 复核：重叠与越界
    def audit(svg):
        boxes = label_boxes(svg)
        vm = re.search(r'viewBox="([\d.\s-]+)"', svg)
        vx, vy, vw, vh = [float(v) for v in vm.group(1).split()]
        bad = 0
        for i, b in enumerate(boxes):
            if b["x0"] < vx or b["y0"] < vy or b["x1"] > vx + vw \
                    or b["y1"] > vy + vh:
                bad += 1
            for a in boxes[:i]:
                if min(a["x1"], b["x1"]) - max(a["x0"], b["x0"]) > 1 and \
                        min(a["y1"], b["y1"]) - max(a["y0"], b["y0"]) > 1:
                    bad += 1
        return bad
    stats["diagram_bad_after"] = sum(
        1 for sp in subs if audit(sp["fivePart"]["diagram"]["svg"]))
    stats["example_bad_after"] = sum(
        1 for e in d["examples"]
        if e.get("figureSvg") and audit(e["figureSvg"]))
    import hashlib
    stats["distinct_diagrams"] = len({
        hashlib.md5(sp["fivePart"]["diagram"]["svg"].encode()).hexdigest()
        for sp in subs})
    print(json.dumps(dict(stats), ensure_ascii=False))


if __name__ == "__main__":
    main()
