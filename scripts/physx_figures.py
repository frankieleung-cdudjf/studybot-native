#!/usr/bin/env python3
"""Hand-specified SVG figures for the PhysX content audit.

Every figure below is drawn from the corresponding question stem.  The
helpers only provide textbook-style primitives; the geometry and labels
for each question are specified explicitly in ``build_figures``.
"""

from __future__ import annotations

import math
from html import escape


class Svg:
    def __init__(self) -> None:
        self.parts: list[str] = [
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 260">',
            '<rect x="0" y="0" width="360" height="260" fill="#fff"/>',
        ]

    def add(self, value: str) -> "Svg":
        self.parts.append(value)
        return self

    def line(self, x1, y1, x2, y2, color="#111", width=1.8, dash=None):
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        return self.add(
            f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" '
            f'stroke="{color}" stroke-width="{width}"{dash_attr}/>'
        )

    def arrow(self, x1, y1, x2, y2, color="#111", width=1.8, dash=None):
        self.line(x1, y1, x2, y2, color, width, dash)
        angle = math.atan2(y2 - y1, x2 - x1)
        size = 9
        for delta in (2.65, -2.65):
            self.line(
                x2,
                y2,
                x2 + size * math.cos(angle + delta),
                y2 + size * math.sin(angle + delta),
                color,
                width,
            )
        return self

    def rect(self, x, y, w, h, fill="none", color="#111", width=1.8, dash=None):
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        return self.add(
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" '
            f'stroke="{color}" stroke-width="{width}"{dash_attr}/>'
        )

    def circle(self, cx, cy, r, fill="none", color="#111", width=1.8, dash=None):
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        return self.add(
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}" '
            f'stroke="{color}" stroke-width="{width}"{dash_attr}/>'
        )

    def ellipse(self, cx, cy, rx, ry, fill="none", color="#111", width=1.8, dash=None):
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        return self.add(
            f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" '
            f'stroke="{color}" stroke-width="{width}"{dash_attr}/>'
        )

    def poly(self, points, fill="none", color="#111", width=1.8, dash=None):
        pts = " ".join(f"{x},{y}" for x, y in points)
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        return self.add(
            f'<polygon points="{pts}" fill="{fill}" stroke="{color}" '
            f'stroke-width="{width}"{dash_attr}/>'
        )

    def path(self, points, color="#111", width=1.8, dash=None, fill="none"):
        if not points:
            return self
        d = f"M {points[0][0]} {points[0][1]} " + " ".join(
            f"L {x} {y}" for x, y in points[1:]
        )
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        return self.add(
            f'<path d="{d}" fill="{fill}" stroke="{color}" '
            f'stroke-width="{width}"{dash_attr}/>'
        )

    def arc(self, cx, cy, r, start_deg, end_deg, color="#111", width=1.8, dash=None):
        points = []
        steps = max(12, int(abs(end_deg - start_deg) / 4))
        for i in range(steps + 1):
            a = math.radians(start_deg + (end_deg - start_deg) * i / steps)
            points.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        return self.path(points, color, width, dash)

    def text(self, x, y, value, size=14, anchor="middle", color="#111", weight=None):
        weight_attr = f' font-weight="{weight}"' if weight else ""
        return self.add(
            f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" '
            f'fill="{color}"{weight_attr}>{escape(str(value))}</text>'
        )

    def ground(self, x1, x2, y):
        self.line(x1, y, x2, y, width=2.2)
        x = x1 + 6
        while x < x2:
            self.line(x, y, x - 7, y + 9, width=1.2)
            x += 18
        return self

    def axes(self, x, y, w=250, h=170, xlabel="x", ylabel="y"):
        self.arrow(x, y, x + w, y)
        self.arrow(x, y, x, y - h)
        self.text(x + w + 12, y + 5, xlabel)
        self.text(x - 12, y - h - 4, ylabel)
        self.text(x - 12, y + 18, "O")
        return self

    def spring(self, x1, y1, x2, y2, coils=7, amp=8):
        dx, dy = x2 - x1, y2 - y1
        length = math.hypot(dx, dy) or 1
        ux, uy = dx / length, dy / length
        px, py = -uy, ux
        points = [(x1, y1)]
        for i in range(1, coils * 2):
            t = i / (coils * 2)
            offset = amp if i % 2 else -amp
            points.append(
                (x1 + dx * t + px * offset, y1 + dy * t + py * offset)
            )
        points.append((x2, y2))
        return self.path(points)

    def resistor(self, x, y, w=54, h=20, label=None):
        self.rect(x, y - h / 2, w, h, fill="#fff")
        if label:
            self.text(x + w / 2, y - h / 2 - 6, label)
        return self

    def battery(self, x, y, vertical=False, label=None):
        if vertical:
            self.line(x - 18, y, x + 18, y, width=2.4)
            self.line(x - 8, y + 10, x + 8, y + 10, width=4)
            if label:
                self.text(x + 28, y + 8, label, anchor="start")
        else:
            self.line(x, y - 18, x, y + 18, width=2.4)
            self.line(x + 10, y - 8, x + 10, y + 8, width=4)
            if label:
                self.text(x + 5, y - 26, label)
        return self

    def lamp(self, x, y, r=17, label=None):
        self.circle(x, y, r, fill="#fff")
        self.line(x - r * 0.7, y - r * 0.7, x + r * 0.7, y + r * 0.7, width=1.3)
        self.line(x - r * 0.7, y + r * 0.7, x + r * 0.7, y - r * 0.7, width=1.3)
        if label:
            self.text(x, y - r - 7, label)
        return self

    def meter(self, x, y, label, r=20):
        self.circle(x, y, r, fill="#fff")
        self.text(x, y + 6, label, size=17)
        return self

    def coil(self, x, y, w=76, h=34, turns=5, label=None):
        points = []
        for i in range(turns * 16 + 1):
            t = i / (turns * 16)
            points.append((x + w * t, y + (h / 2) * math.sin(t * turns * 2 * math.pi)))
        self.path(points)
        if label:
            self.text(x + w / 2, y - h / 2 - 8, label)
        return self

    def field_crosses(self, x1, y1, x2, y2, nx=4, ny=3, color="#2563eb"):
        for i in range(nx):
            for j in range(ny):
                x = x1 + (x2 - x1) * (i + 0.5) / nx
                y = y1 + (y2 - y1) * (j + 0.5) / ny
                self.line(x - 5, y - 5, x + 5, y + 5, color, 1.4)
                self.line(x - 5, y + 5, x + 5, y - 5, color, 1.4)
        return self

    def field_dots(self, x1, y1, x2, y2, nx=4, ny=3, color="#dc2626"):
        for i in range(nx):
            for j in range(ny):
                x = x1 + (x2 - x1) * (i + 0.5) / nx
                y = y1 + (y2 - y1) * (j + 0.5) / ny
                self.circle(x, y, 3, fill=color, color=color)
        return self

    def sine(self, x, y, w, amp, periods=1, phase=0, color="#111", width=2):
        points = []
        for i in range(161):
            t = i / 160
            points.append(
                (x + w * t, y - amp * math.sin(2 * math.pi * periods * t + phase))
            )
        return self.path(points, color, width)

    def finish(self) -> str:
        return "".join(self.parts + ["</svg>"])


def _generator(s: Svg, labels=True):
    s.field_dots(55, 45, 145, 95, 3, 2)
    s.text(72, 38, "B")
    s.poly([(125, 62), (245, 88), (245, 178), (125, 152)], fill="#eff6ff")
    s.line(185, 38, 185, 205, dash="6 5")
    for x, y, label in [(118, 58, "A"), (252, 88, "B"), (252, 184, "C"), (118, 158, "D")]:
        s.text(x, y, label)
    s.text(196, 34, "O")
    s.text(196, 220, "O′")
    if labels:
        s.arrow(270, 82, 300, 112, "#dc2626")
        s.text(310, 88, "ω", color="#dc2626")


def build_figures() -> dict[int, str]:
    figures: dict[int, str] = {}

    def put(index: int, svg: Svg) -> None:
        figures[index] = svg.finish()

    # 0, 1, 3–6: electromagnetic induction / generators.
    s = Svg(); _generator(s); s.text(180, 242, "矩形线圈 ABCD 绕 OO′ 转动"); put(0, s)
    s = Svg(); _generator(s); s.text(180, 242, "图示位置：AB 边电流 B→A"); put(1, s)
    s = Svg(); _generator(s, labels=False)
    s.line(245, 133, 305, 133); s.line(305, 133, 305, 205); s.line(125, 133, 65, 133); s.line(65, 133, 65, 205); s.line(65, 205, 305, 205)
    s.resistor(158, 205, 54, 20, "R"); s.text(312, 128, "K"); s.text(54, 128, "L"); s.text(180, 242, "t=0：线圈位于中性面"); put(3, s)
    s = Svg(); s.line(92, 35, 92, 220, width=2.4); s.text(92, 28, "P"); s.text(92, 240, "Q")
    s.arrow(92, 205, 92, 150, "#dc2626"); s.text(68, 180, "i", color="#dc2626")
    s.rect(165, 78, 105, 92, fill="#eff6ff"); s.text(218, 70, "导线框 R")
    for y in (92, 124, 156): s.arrow(112, y, 148, y, "#2563eb", 1.4)
    s.text(130, 62, "B", color="#2563eb"); s.axes(42, 238, 95, 58, "t", "i"); s.sine(48, 210, 82, 24, 1, color="#dc2626"); put(4, s)
    s = Svg(); s.circle(132, 128, 78, fill="#fef3c7", color="#92400e", width=2.4); s.circle(132, 128, 8, fill="#111")
    s.line(132, 128, 190, 82, "#92400e", 2.2); s.text(202, 76, "M"); s.text(132, 154, "N")
    s.arrow(82, 62, 118, 48, "#dc2626"); s.text(72, 58, "ω", color="#dc2626"); s.text(132, 232, "铜盘发电机")
    s.line(190, 82, 292, 82); s.line(292, 82, 292, 190); s.line(132, 128, 132, 190); s.line(132, 190, 292, 190); s.resistor(190, 190, 54, 20, "R")
    s.text(42, 110, "B→", color="#2563eb"); put(5, s)
    s = Svg(); _generator(s); s.line(185, 62, 245, 88, dash="4 4"); s.text(180, 242, "ab 距转轴 OO′ 为 L⁄4"); put(6, s)

    # 10, 12, 15: composite fields.
    s = Svg(); s.rect(42, 92, 72, 76, fill="#fef3c7"); s.text(78, 82, "加速电场"); s.text(78, 136, "U")
    s.rect(132, 82, 92, 96, fill="#eff6ff"); s.text(178, 72, "速度选择器"); s.text(178, 124, "E↑  B₁⊙")
    s.rect(242, 52, 96, 156, fill="#fee2e2"); s.text(290, 42, "偏转磁场 B₂⊙")
    s.line(52, 130, 318, 130, dash="6 5"); s.text(226, 122, "O"); s.text(330, 122, "O′")
    s.path([(78, 130), (178, 130), (252, 130), (292, 92), (318, 130)], "#dc2626", 2.2)
    s.path([(178, 154), (242, 166), (282, 150), (318, 130)], "#7c3aed", 2.2)
    s.text(104, 116, "M、N"); s.text(318, 154, "探测器"); put(10, s)
    s = Svg(); s.axes(55, 218, 280, 190, "x", "y"); s.rect(150, 58, 128, 128, fill="#dbeafe")
    s.text(150, 48, "N"); s.text(278, 48, "P"); s.text(286, 190, "Q"); s.text(142, 190, "O")
    s.text(214, 112, "磁屏蔽区"); s.text(214, 136, "B₂⊗"); s.text(104, 92, "B₁⊗"); s.text(306, 92, "B₁⊗")
    s.path([(72, 150), (112, 186), (150, 186), (190, 150), (214, 92), (190, 58), (150, 58)], "#dc2626", 2.2)
    s.circle(150, 186, 4, fill="#dc2626", color="#dc2626"); s.text(150, 208, "ON 中点"); put(12, s)
    s = Svg(); s.axes(180, 150, 150, 122, "x", "y"); s.line(180, 150, 62, 28, dash="6 5")
    s.text(92, 62, "区域Ⅰ B₁⊙"); s.text(262, 92, "区域Ⅲ 12B⊗"); s.text(240, 218, "区域Ⅱ 5B⊗")
    s.rect(38, 76, 62, 48, fill="#eff6ff"); s.text(69, 68, "速度选择器")
    s.path([(100, 92), (140, 92), (180, 116), (180, 150), (214, 184), (248, 150), (228, 116), (206, 150), (240, 184), (274, 150)], "#dc2626", 2.2)
    s.text(112, 84, "(−h,h)"); s.text(274, 142, "P"); put(15, s)

    # 16–20, 22: ticker timer / mechanics experiments.
    s = Svg(); s.ground(35, 325, 190); s.rect(92, 142, 78, 42, fill="#dbeafe"); s.text(131, 168, "小车")
    s.circle(108, 192, 10); s.circle(156, 192, 10); s.rect(38, 128, 42, 34, fill="#fef3c7"); s.text(59, 120, "打点计时器")
    s.line(80, 150, 92, 150); s.line(170, 156, 286, 156); s.circle(292, 156, 16); s.line(292, 172, 292, 218); s.rect(276, 218, 32, 24, fill="#fee2e2"); s.text(292, 252, "槽码")
    s.line(70, 226, 310, 226); 
    for i in range(9): s.circle(82+i*26, 226, 3, fill="#111")
    s.text(190, 216, "纸带计数点 S₁…S₈"); put(16, s)
    s = Svg(); s.line(42, 196, 300, 132, width=2.4); s.poly([(42,196),(300,196),(300,132)], fill="#f3f4f6")
    s.rect(150, 112, 76, 38, fill="#dbeafe"); s.text(188, 136, "小车＋薄板"); s.circle(168, 156, 9); s.circle(210, 146, 9)
    s.rect(48, 142, 48, 32, fill="#fef3c7"); s.text(72, 134, "打点计时器"); s.line(96, 154, 150, 132)
    s.circle(306, 130, 15); s.line(306, 145, 306, 198); s.rect(290, 198, 32, 24, fill="#fee2e2"); s.text(306, 240, "钩码")
    s.text(188, 222, "垫块调节倾角平衡阻力"); put(17, s)
    s = Svg(); s.line(92, 28, 92, 218, width=2.4); s.line(92, 42, 188, 42); s.rect(158, 42, 58, 30, fill="#fef3c7"); s.text(187, 34, "打点计时器")
    s.line(187, 72, 187, 168); s.rect(168, 168, 38, 42, fill="#fee2e2"); s.text(187, 194, "重物")
    for i,y in enumerate([82,98,118,142,170]): s.circle(187,y,3,fill="#111"); s.text(205,y+4,"BCDE"[i-1] if i else "A",anchor="start")
    s.text(187, 238, "纸带竖直下落"); s.axes(238, 214, 92, 120, "h", "v²⁄2"); s.line(246, 112, 322, 196, "#dc2626", 2.2); put(18, s)
    s = Svg(); s.line(42, 196, 318, 92, width=2.4); s.poly([(42,196),(318,196),(318,92)], fill="#f3f4f6")
    s.rect(196, 92, 62, 36, fill="#dbeafe"); s.text(227, 115, "物块"); s.rect(48, 138, 50, 32, fill="#fef3c7"); s.text(73, 130, "打点计时器")
    s.line(98, 150, 196, 112); s.line(58, 226, 316, 226)
    for x,label in [(70,"A"),(116,"B"),(172,"C"),(238,"D"),(306,"E")]: s.circle(x,226,3,fill="#111"); s.text(x,214,label)
    s.text(190, 250, "纸带点距逐渐增大"); put(19, s)
    s = Svg(); s.line(92, 28, 92, 218, width=2.4); s.line(92, 42, 196, 42); s.rect(164, 42, 62, 30, fill="#fef3c7"); s.text(195, 34, "打点计时器")
    s.line(195, 72, 195, 166); s.rect(175, 166, 40, 44, fill="#fee2e2"); s.text(195, 194, "重物")
    for y,label in [(82,"O"),(104,"A"),(132,"B"),(164,"C"),(202,"D")]: s.circle(195,y,3,fill="#111"); s.text(214,y+4,label,anchor="start")
    s.text(195, 240, "验证机械能守恒：纸带与重物"); put(20, s)
    s = Svg(); s.ground(35, 325, 190); s.rect(96, 142, 76, 42, fill="#dbeafe"); s.text(134, 168, "小车 M")
    s.circle(112, 192, 10); s.circle(158, 192, 10); s.rect(38, 128, 44, 34, fill="#fef3c7"); s.text(60, 120, "打点计时器")
    s.line(82, 150, 96, 150); s.line(172, 156, 286, 156); s.circle(292, 156, 16); s.line(292, 172, 292, 216); s.rect(274, 216, 36, 24, fill="#fee2e2"); s.text(292, 252, "托盘＋砝码 m")
    s.text(180, 78, "甲：水平木板方案"); s.line(58, 104, 190, 82, dash="5 4"); s.text(248, 76, "乙：倾斜木板方案"); put(22, s)

    # 26, 27: mechanical-energy experiments.
    s = Svg(); s.line(80, 30, 80, 220, width=2.4); s.line(80, 42, 190, 42); s.circle(190, 42, 5, fill="#111")
    s.line(190, 42, 132, 126); s.circle(132, 138, 17, fill="#dbeafe"); s.text(132, 144, "小球")
    s.line(190, 42, 190, 138, dash="5 4"); s.circle(190, 138, 17, fill="none", dash="5 4")
    s.rect(238, 116, 54, 44, fill="#fef3c7"); s.text(265, 108, "光电门"); s.line(207, 138, 238, 138, "#dc2626", 2)
    s.text(112, 92, "h"); s.text(190, 184, "平衡位置"); s.text(265, 184, "挡光时间 Δt"); put(26, s)
    s = Svg(); s.line(92, 28, 92, 218, width=2.4); s.line(92, 42, 190, 42); s.rect(158, 42, 62, 30, fill="#fef3c7"); s.text(189, 34, "打点计时器")
    s.line(189, 72, 189, 170); s.rect(168, 170, 42, 42, fill="#fee2e2"); s.text(189, 196, "重物")
    for y,label in [(82,"O"),(112,"A"),(140,"B"),(170,"C"),(204,"D")]: s.circle(189,y,3,fill="#111"); s.text(208,y+4,label,anchor="start")
    s.line(238, 82, 238, 170); s.line(230, 82, 246, 82); s.line(230, 170, 246, 170); s.text(266, 130, "OC=27.90 cm", anchor="start"); put(27, s)

    # 31, 34, 35, 37: pendulum.
    s = Svg(); s.axes(48, 214, 132, 150, "t", "v"); s.sine(54, 140, 120, 58, 1.5, phase=math.pi/2, color="#2563eb")
    s.text(114, 52, "v-t 图像"); s.line(238, 38, 238, 196, width=2.4); s.line(238, 52, 292, 52); s.line(292, 52, 292, 154)
    s.circle(292, 168, 17, fill="#dbeafe"); s.text(292, 174, "摆球")
    for y,label in [(132,"a"),(168,"b"),(198,"c")]: s.line(278,y,306,y,dash="4 4"); s.text(316,y+5,label)
    s.text(238, 224, "刻度尺 0 线对悬点"); put(31, s)
    s = Svg(); s.line(62, 196, 298, 60, width=2.6); s.text(286, 48, "斜杆 30°")
    s.circle(118, 164, 5, fill="#111"); s.circle(238, 96, 5, fill="#111"); s.text(104, 158, "A"); s.text(250, 88, "B")
    s.line(118, 164, 178, 196); s.line(238, 96, 178, 196); s.circle(178, 208, 16, fill="#dbeafe"); s.text(178, 214, "小球")
    s.line(178, 124, 178, 196, dash="5 4"); s.text(192, 142, "等效摆长", anchor="start"); s.ground(42, 326, 238); put(34, s)
    s = Svg(); s.axes(52, 132, 276, 104, "t", "x"); s.sine(58, 132, 264, 72, 1.25, phase=math.pi/2, color="#2563eb")
    for x,y,label in [(58,60,"t=0"),(124,132,"A"),(190,204,"B"),(256,132,"C")]: s.circle(x,y,4,fill="#dc2626",color="#dc2626"); s.text(x,y-12,label)
    s.line(58, 226, 190, 226); s.line(58,220,58,232); s.line(190,220,190,232); s.text(124,246,"T=0.8π s"); put(35, s)
    s = Svg(); s.line(70, 42, 290, 42, width=2.4); s.circle(180, 42, 5, fill="#111"); s.text(180, 30, "O")
    s.line(180, 42, 180, 178, dash="5 4"); s.line(180, 42, 116, 160); s.circle(108, 174, 18, fill="#dbeafe"); s.text(108, 180, "m")
    s.arc(180, 42, 72, 90, 122, "#dc2626"); s.text(146, 112, "小摆角", color="#dc2626")
    s.line(214, 42, 214, 178); s.line(206,42,222,42); s.line(206,178,222,178); s.text(238,116,"L=1.00 m",anchor="start")
    s.text(180, 232, "30 次全振动用时 60 s"); put(37, s)

    # 39, 41: resistance / electrical experiments (truncated to topic).
    s = Svg(); s.rect(42, 62, 92, 58, fill="#fef3c7"); s.text(88, 54, "多用电表 ×1k"); s.arc(88, 104, 34, 180, 360); s.line(88,104,112,82,"#dc2626",2.2); s.text(88,138,"示数 8.0")
    s.rect(196, 72, 92, 64, fill="#e5e7eb"); s.text(242, 64, "导电水泥块"); s.text(242, 108, "长 a · 宽 b · 高 c")
    s.line(134, 92, 196, 92); s.line(134, 112, 196, 112)
    s.axes(58, 232, 118, 58, "F", "ρ"); s.path([(66,184),(104,198),(142,214),(172,226)], "#2563eb", 2.2)
    s.text(252, 176, "伏安法：分压接法"); s.text(252, 204, "报警器并联 R₂"); put(39, s)
    s = Svg(); s.battery(62, 196, label="E"); s.line(72,196,132,196); s.resistor(132,196,58,20,"Rx"); s.line(190,196,292,196)
    s.line(292,196,292,76); s.line(292,76,238,76); s.line(150,76,238,76); s.line(150,76,150,196)
    s.meter(196,76,"V",19); s.meter(292,136,"A",19)
    s.line(62,196,62,76); s.line(62,76,150,76); s.line(104,76,128,58); s.text(104,50,"滑片 P"); s.text(180,232,"伏安法测 Rx：M、N 间电压 U₀ 恒定")
    s.text(52,66,"M"); s.text(302,66,"N"); put(41, s)

    # 48, 49: original sensor and conveyor questions.
    s = Svg(); s.battery(58, 196, label="E"); s.line(68,196,128,196); s.resistor(128,196,58,20,"R₀"); s.line(186,196,262,196)
    s.rect(262,186,54,20,fill="#fee2e2"); s.text(289,178,"Rₜ 热敏"); s.line(316,196,316,76); s.line(58,196,58,76); s.line(58,76,316,76)
    s.line(128,196,128,128); s.line(186,196,186,128); s.line(128,128,186,128); s.meter(157,128,"V",19)
    s.axes(238,116,86,72,"温度","Rₜ"); s.path([(246,58),(276,72),(306,96),(322,110)],"#dc2626",2.2); put(48, s)
    s = Svg(); s.rect(54, 132, 252, 34, fill="#e5e7eb"); s.circle(72,149,24); s.circle(288,149,24)
    s.arrow(112,118,196,118,"#2563eb",2.4); s.text(154,104,"传送带 v=4 m·s⁻¹",color="#2563eb")
    s.rect(82,88,52,40,fill="#dbeafe"); s.text(108,113,"物块"); s.arrow(108,76,154,76,"#dc2626",2.2); s.text(132,64,"摩擦力",color="#dc2626")
    s.ground(38,330,196); s.text(180,232,"物块初速度为 0，μ=0.20"); put(49, s)

    # 52–56, 60: conveyor and vertical circle.
    s = Svg(); s.line(58, 54, 168, 150, width=2.6); s.text(72, 46, "轨道 AB 37°"); s.text(52,70,"A"); s.text(174,146,"B")
    s.rect(176,150,138,28,fill="#e5e7eb"); s.circle(194,164,18); s.circle(296,164,18); s.text(245,142,"传送带逆时针")
    s.arrow(286,126,222,126,"#2563eb",2.2); s.ground(42,330,224); s.line(314,178,314,224,dash="5 4"); s.text(314,240,"D")
    s.path([(168,150),(196,158),(252,158),(314,164),(338,202)],"#dc2626",2.2); put(52, s)
    s = Svg(); s.line(76, 58, 292, 184, width=8, color="#9ca3af"); s.circle(76,58,22); s.circle(292,184,22)
    s.rect(104,42,54,36,fill="#dbeafe"); s.text(131,65,"包裹"); s.arrow(166,58,220,88,"#dc2626",2.4); s.text(214,66,"v₂=1.6",color="#dc2626")
    s.arrow(238,132,292,164,"#2563eb",2.2); s.text(258,126,"带速 v₁=0.6",color="#2563eb")
    s.line(76,214,292,214,dash="5 4"); s.text(184,236,"倾角 α=37°，轴距 L=3.95 m"); put(53, s)
    s = Svg(); s.circle(180,128,82,dash="5 4"); s.circle(180,128,5,fill="#111"); s.text(194,124,"O")
    s.line(180,128,180,46); s.circle(180,46,17,fill="#dbeafe"); s.text(180,52,"m"); s.arrow(206,46,258,46,"#dc2626",2.4); s.text(266,42,"v=3",color="#dc2626")
    s.arrow(180,72,180,104,"#2563eb",2.2); s.text(150,92,"mg+T",color="#2563eb"); s.text(180,238,"绳模型：R=0.50 m，最高点"); put(54, s)
    s = Svg(); s.ground(38,330,224); s.circle(112,74,5,fill="#111"); s.circle(226,74,5,fill="#111"); s.text(112,60,"M"); s.text(226,60,"N")
    s.line(112,74,112,224,dash="5 4"); s.circle(112,224,15,fill="#dbeafe"); s.text(112,230,"m")
    s.path([(112,224),(176,196),(226,128),(196,74),(150,104),(112,150)],"#dc2626",2.2)
    s.line(112,74,112,150); s.circle(112,150,13,fill="#fee2e2"); s.text(150,238,"绳绕过 N、M 后在 M 正下方断裂"); put(56, s)
    s = Svg(); s.circle(180,128,82,dash="5 4"); s.circle(180,128,5,fill="#111"); s.line(180,128,180,46,width=4)
    s.circle(180,46,17,fill="#dbeafe"); s.text(180,52,"m"); s.arrow(206,46,252,46,"#dc2626",2.4); s.text(260,42,"v",color="#dc2626")
    s.arrow(154,66,154,98,"#2563eb",2.2); s.text(126,86,"mg",color="#2563eb"); s.arrow(206,92,206,62,"#059669",2.2); s.text(232,82,"杆力",color="#059669")
    s.text(180,238,"杆模型：最高点可由杆支撑"); put(60, s)

    # 64, 67: double star and orbit transfer.
    s = Svg(); s.circle(180,128,5,fill="#111"); s.text(180,112,"质心 O"); s.circle(180,128,58,dash="5 4"); s.circle(180,128,116,dash="5 4")
    s.circle(64,128,22,fill="#dbeafe"); s.text(64,134,"m"); s.circle(238,128,28,fill="#fee2e2"); s.text(238,134,"2m")
    s.line(64,190,180,190); s.line(180,190,238,190); s.text(122,210,"2L"); s.text(209,210,"L")
    s.arrow(64,92,64,52,"#dc2626",2.2); s.arrow(238,92,238,64,"#2563eb",2.2); s.text(180,242,"双星：同周期、同角速度"); put(64, s)
    s = Svg(); s.circle(150,132,34,fill="#dbeafe"); s.text(150,138,"地球"); s.circle(150,132,62,dash="5 4"); s.circle(150,132,118,dash="5 4")
    s.ellipse(178,132,90,62,color="#dc2626",width=2.2,dash="7 5")
    s.circle(212,132,8,fill="#111"); s.circle(268,132,8,fill="#dc2626",color="#dc2626")
    s.text(212,112,"近地点 r"); s.text(286,112,"远地点 2r"); s.arrow(212,104,244,86,"#dc2626"); s.text(180,242,"霍曼转移椭圆轨道"); put(67, s)

    # 70, 72, 76–83: collision, projectile, incline.
    s = Svg(); s.ground(35,330,202); s.poly([(62,202),(62,118),(104,118),(104,176),(292,176),(292,202)],fill="#e5e7eb")
    s.text(178,194,"L 形滑板 A"); s.rect(132,138,42,34,fill="#dbeafe"); s.text(153,160,"C"); s.arrow(104,126,150,126,"#dc2626",2.2); s.text(126,112,"v₀",color="#dc2626")
    s.rect(210,138,42,34,fill="#fee2e2"); s.text(231,160,"B"); s.spring(252,155,292,155,6,7); s.text(272,132,"k")
    s.line(174,226,210,226); s.text(192,246,"滑行 s₀ 后碰撞"); put(70, s)
    s = Svg(); s.arc(118,176,92,180,270,width=3); s.text(42,72,"A"); s.text(118,198,"B")
    s.ground(118,330,176); s.circle(118,176,13,fill="#dbeafe"); s.text(118,182,"m")
    s.rect(224,142,42,34,fill="#fee2e2"); s.text(245,164,"M"); s.text(245,132,"C"); s.text(306,164,"D")
    s.line(266,214,306,214); s.text(286,236,"x=0.20 m"); s.text(118,58,"R=0.45 m"); put(72, s)
    s = Svg(); s.poly([(42,176),(150,92),(150,176)],fill="#e5e7eb"); s.circle(112,112,13,fill="#dbeafe")
    s.line(150,176,326,176,width=2.4); s.line(150,92,326,92,dash="5 4"); s.rect(238,176,72,16,fill="#fef3c7"); s.text(274,212,"可调木板")
    s.path([(150,92),(196,104),(238,132),(274,176)],"#dc2626",2.2); s.circle(274,176,6,fill="#dc2626",color="#dc2626")
    s.line(326,92,326,176); s.text(338,138,"h"); s.line(150,226,274,226); s.text(212,246,"x"); put(76, s)
    s = Svg(); s.ground(38,330,224)
    pts=[(62,62),(118,82),(174,126),(230,194)]
    for x,y in pts: s.circle(x,y,15,fill="#dbeafe")
    s.path(pts,"#dc2626",2,dash="6 5"); s.line(62,62,118,82,"#111",1.4); s.line(174,126,230,194,"#111",1.4)
    s.text(90,58,"s₁"); s.text(214,146,"s₂"); s.text(180,248,"频闪照片：相邻影像间隔 0.2 s"); put(77, s)
    s = Svg(); s.circle(58,62,7,fill="#111"); s.text(58,46,"O")
    s.path([(58,62),(142,72),(214,104)],"#2563eb",2.2); s.path([(58,62),(154,96),(252,166)],"#dc2626",2.2)
    s.circle(214,104,13,fill="#dbeafe"); s.text(214,110,"M"); s.circle(252,166,13,fill="#fee2e2"); s.text(252,172,"N")
    s.text(180,232,"两颗鸟食平抛轨迹"); put(79, s)
    s = Svg(); s.line(62,52,62,196,dash="5 4"); s.line(238,124,238,196,dash="5 4"); s.ground(38,330,196)
    s.path([(62,52),(132,66),(196,112),(238,196)],"#2563eb",2.2); s.path([(238,124),(282,140),(318,196)],"#dc2626",2.2)
    s.circle(62,52,12,fill="#dbeafe"); s.text(62,58,"A"); s.circle(238,124,12,fill="#fee2e2"); s.text(238,130,"B")
    s.text(42,124,"2l"); s.text(220,164,"l"); s.line(62,224,196,224); s.text(129,244,"A 水平位移 l"); put(80, s)
    s = Svg(); s.poly([(48,210),(322,210),(322,72)],fill="#f3f4f6"); s.line(48,210,322,72,width=2.6)
    s.circle(92,82,14,fill="#dbeafe"); s.arrow(110,82,168,82,"#dc2626",2.4); s.text(142,66,"v",color="#dc2626")
    s.path([(92,82),(154,92),(216,124),(268,166)],"#2563eb",2.2); s.circle(268,166,7,fill="#2563eb",color="#2563eb")
    s.text(286,226,"斜面倾角 θ"); put(81, s)
    s = Svg(); s.poly([(48,210),(322,210),(322,72)],fill="#f3f4f6"); s.line(48,210,322,72,width=2.6)
    s.rect(176,112,54,38,fill="#dbeafe"); s.text(203,136,"m"); s.arrow(203,150,203,196,"#2563eb",2.2); s.text(222,188,"mg",color="#2563eb")
    s.arrow(196,124,240,102,"#dc2626",2.2); s.text(262,98,"摩擦力沿斜面向上",color="#dc2626",size=12)
    s.text(286,226,"θ=37°，μ=0.50"); put(82, s)
    s = Svg(); s.poly([(42,214),(326,214),(326,66)],fill="#f3f4f6"); s.line(42,214,326,66,width=2.6)
    s.rect(150,124,72,42,fill="#dbeafe"); s.text(186,150,"小车"); s.rect(168,92,42,32,fill="#fee2e2"); s.text(189,113,"物块")
    s.line(222,132,306,82); s.circle(312,76,16,fill="#fef3c7"); s.text(312,82,"电动机",size=11)
    s.text(180,242,"斜面 30°，轻绳与斜面平行"); put(83, s)

    # 88–92: springs and connected bodies.
    s = Svg(); s.line(52,214,326,214,width=2.4); s.line(52,214,196,86,width=2.4); s.text(52,234,"O"); s.text(196,72,"N 30°")
    s.line(196,42,196,214,dash="5 4"); s.circle(196,42,5,fill="#111"); s.text(196,30,"P"); s.circle(196,104,5,fill="#111"); s.text(214,100,"Q")
    s.line(196,42,150,128); s.line(196,104,150,128); s.circle(142,140,16,fill="#dbeafe"); s.text(142,146,"A")
    s.circle(238,198,16,fill="#fee2e2"); s.text(238,204,"B 3m"); s.text(292,190,"OM",anchor="start"); put(88, s)
    s = Svg(); s.line(42,48,326,48,width=2.4); s.circle(132,48,5,fill="#111"); s.text(132,34,"O")
    s.line(132,48,132,132,dash="5 4"); s.circle(132,132,6,fill="#111"); s.text(150,128,"P")
    s.line(132,48,132,132); s.line(132,132,238,196); s.rect(202,196,76,34,fill="#dbeafe"); s.text(240,218,"A"); s.rect(218,162,46,34,fill="#fee2e2"); s.text(241,184,"B")
    s.ground(42,330,230); s.text(180,254,"弹性绳经光滑钉 P 斜拉 A"); put(89, s)
    s = Svg(); s.ground(35,330,202); s.rect(62,158,76,38,fill="#dbeafe"); s.text(100,182,"甲＋木板")
    s.rect(226,158,76,38,fill="#fee2e2"); s.text(264,182,"乙＋木板"); s.line(138,166,226,166,width=3)
    s.text(182,150,"弹性绳"); s.arrow(302,176,338,176,"#dc2626",2.4); s.text(320,156,"F",color="#dc2626")
    s.line(138,224,226,224); s.text(182,244,"连接点间距 d＜原长 l"); put(90, s)
    s = Svg(); s.line(62,54,62,206,width=2.4); s.spring(62,104,168,104,8,10); s.rect(168,78,58,52,fill="#dbeafe"); s.text(197,109,"物块")
    s.ground(42,330,206); s.line(62,226,168,226); s.text(115,246,"伸长量 x=0.10 m")
    s.arrow(226,104,282,104,"#dc2626",2.4); s.text(286,96,"F",color="#dc2626"); s.text(180,42,"轻弹簧 k=200 N·m⁻¹"); put(91, s)
    s = Svg(); s.ground(35,330,196); s.rect(82,146,58,42,fill="#dbeafe"); s.text(111,172,"A  m"); s.rect(216,132,76,56,fill="#fee2e2"); s.text(254,164,"B  2m")
    s.line(140,162,216,162,width=2.4); s.text(178,148,"轻绳"); s.arrow(82,162,42,162,"#dc2626",2.4); s.text(42,142,"F",color="#dc2626")
    s.text(180,232,"A、B 与地面动摩擦因数均为 μ"); put(92, s)

    # 98, 101, 113: graphs and free fall.
    s = Svg(); s.axes(52,214,122,150,"t","x"); s.path([(58,214),(92,150),(122,104),(152,104),(174,132)],"#2563eb",2.4)
    for x,label in [(92,"t₁"),(132,"t₂"),(168,"t₃")]: s.line(x,214,x,196,dash="4 4"); s.text(x,234,label)
    s.text(112,42,"x-t 图像")
    s.axes(218,214,104,150,"t","v"); s.path([(224,214),(258,116),(288,116),(318,214)],"#dc2626",2.4); s.text(270,42,"v-t 图像（A）"); put(98, s)
    s = Svg(); s.axes(42,214,126,150,"t/s","x/m"); s.line(48,214,158,82,"#2563eb",2.4); s.circle(103,148,4,fill="#dc2626",color="#dc2626"); s.text(103,132,"(1,1)")
    s.text(104,42,"甲 x-t")
    s.axes(214,214,112,150,"t/s","vᵧ"); s.line(220,214,316,82,"#dc2626",2.4); s.circle(268,148,4,fill="#2563eb",color="#2563eb"); s.text(268,132,"(1,1)")
    s.text(270,42,"乙 vᵧ-t"); put(101, s)
    s = Svg(); s.line(150,36,150,224,width=3); s.line(210,36,210,224,width=3); s.rect(154,150,52,42,fill="#dbeafe"); s.text(180,176,"实验舱")
    s.arrow(180,140,180,78,"#dc2626",2.6); s.text(224,104,"竖直上抛",color="#dc2626",anchor="start")
    s.text(132,196,"A",anchor="end"); s.text(132,72,"B",anchor="end"); s.line(142,188,218,188,dash="5 4"); s.line(142,64,218,64,dash="5 4")
    s.text(180,248,"A 处速度 20 m·s⁻¹"); put(113, s)

    # 117–125, 130: friction, equilibrium, Newton laws.
    s = Svg(); s.ground(35,330,196); s.rect(72,154,190,36,fill="#e5e7eb"); s.text(167,178,"长木板 m₁")
    s.rect(92,112,62,42,fill="#dbeafe"); s.text(123,138,"物块 m₂"); s.arrow(154,132,226,132,"#dc2626",2.4); s.text(196,116,"F",color="#dc2626")
    s.axes(52,244,104,42,"t","F"); s.path([(58,240),(92,222),(126,208),(152,208)],"#dc2626",2)
    s.axes(206,244,104,42,"t","a₁"); s.path([(212,240),(246,240),(278,216),(308,216)],"#2563eb",2); put(117, s)
    s = Svg(); s.poly([(42,214),(326,214),(326,66)],fill="#f3f4f6"); s.line(42,214,326,66,width=2.6)
    s.rect(150,126,82,44,fill="#e5e7eb"); s.text(191,154,"B  2m"); s.rect(166,92,54,34,fill="#dbeafe"); s.text(193,114,"A  m")
    s.circle(292,76,16,fill="#fef3c7"); s.line(220,104,282,84); s.line(232,140,284,92)
    s.text(180,242,"木板倾角 45°，A、B 刚好要滑动"); put(118, s)
    s = Svg(); s.ground(35,330,196); s.rect(92,142,76,48,fill="#dbeafe"); s.text(130,170,"物块 m")
    s.arrow(168,164,244,164,"#dc2626",2.6); s.text(210,146,"推力 F",color="#dc2626")
    s.arrow(130,190,76,190,"#2563eb",2.4); s.text(82,216,"摩擦力 f",color="#2563eb")
    s.arrow(130,142,130,92,"#059669",2.2); s.text(148,108,"N",color="#059669",anchor="start")
    s.arrow(154,142,154,190,"#7c3aed",2.2); s.text(172,174,"mg",color="#7c3aed",anchor="start"); put(119, s)
    s = Svg(); s.ground(35,330,202); s.rect(62,166,150,30,fill="#fef3c7"); s.text(137,186,"橡胶板")
    s.rect(132,122,58,44,fill="#dbeafe"); s.text(161,149,"物块"); s.line(190,142,258,142); s.rect(258,118,48,48,fill="#fee2e2"); s.text(282,146,"小车")
    s.axes(52,248,118,44,"t/s","F/N"); s.path([(58,244),(88,228),(108,210),(132,210),(166,210)],"#dc2626",2)
    s.text(250,232,"F-t 数据"); put(120, s)
    s = Svg(); s.line(70,42,290,42,width=2.4); s.circle(180,42,5,fill="#111"); s.line(180,42,238,142); s.circle(246,158,20,fill="#dbeafe"); s.text(246,164,"m")
    s.arrow(246,158,312,158,"#dc2626",2.4); s.text(302,140,"F",color="#dc2626")
    s.arrow(246,178,246,224,"#2563eb",2.2); s.text(264,208,"mg",color="#2563eb",anchor="start")
    s.line(180,42,180,158,dash="5 4"); s.arc(180,42,58,90,58,"#059669"); s.text(214,104,"θ",color="#059669")
    s.text(180,248,"缓慢增大水平力 F，动态平衡"); put(121, s)
    s = Svg(); s.circle(126,104,42,fill="#dbeafe"); s.circle(226,104,42,fill="#fee2e2"); s.text(126,110,"氦气球"); s.text(226,110,"氦气球")
    s.line(126,146,176,214); s.line(226,146,176,214); s.circle(176,214,7,fill="#111"); s.text(176,238,"手")
    s.arrow(284,104,330,104,"#dc2626",2.4); s.text(306,86,"运动方向",color="#dc2626")
    s.line(84,196,268,196,dash="5 4"); s.text(176,188,"两绳平面与水平面夹角 θ"); put(122, s)
    s = Svg(); s.ground(35,330,196); s.rect(72,146,72,44,fill="#dbeafe"); s.text(108,172,"A  M")
    s.line(144,158,214,158); s.line(306,158,306,196); s.text(306,140,"墙")
    s.line(72,158,150,82); s.circle(158,76,16,fill="#fef3c7"); s.line(158,92,158,128); s.spring(158,128,158,176,6,8)
    s.rect(138,176,40,34,fill="#fee2e2"); s.text(158,198,"B  m"); s.text(232,226,"B 下降到最低点时 A 对桌面压力为零"); put(123, s)
    s = Svg(); s.ellipse(180,196,142,24,fill="#bfdbfe"); s.line(52,188,308,188,"#2563eb",2.4)
    s.line(76,188,284,188,"#92400e",7); s.circle(180,132,17,fill="#fef3c7"); s.text(180,138,"选手")
    s.line(180,149,180,188); s.line(132,116,228,164,"#92400e",4); s.text(238,112,"划杆",anchor="start")
    s.arrow(238,188,180,188,"#dc2626",2.2); s.text(210,172,"减速",color="#dc2626"); put(125, s)
    s = Svg(); s.rect(92,54,176,164,fill="#eff6ff"); s.line(92,86,268,86); s.line(92,218,268,218)
    s.circle(180,116,18,fill="#fef3c7"); s.text(180,122,"人"); s.line(180,134,180,176); s.rect(142,176,76,18,fill="#e5e7eb"); s.text(180,190,"体重计")
    s.arrow(292,176,292,104,"#dc2626",2.6); s.text(306,136,"a↑",color="#dc2626",anchor="start")
    s.text(180,242,"电梯加速上升：支持力大于重力"); put(130, s)

    # 135, 140, 147, 148, 150, 155, 156, 158, 162.
    s = Svg(); s.path([(52,72),(112,142),(180,176),(248,142),(308,72)],"#111",3)
    s.circle(180,150,16,fill="#dbeafe"); s.text(180,156,"m"); s.line(180,150,180,92,dash="5 4")
    s.arrow(196,150,252,150,"#dc2626",2.4); s.text(258,142,"v",color="#dc2626",anchor="start")
    s.arrow(180,166,180,214,"#2563eb",2.2); s.text(198,198,"mg",color="#2563eb",anchor="start")
    s.arrow(166,138,126,92,"#059669",2.2); s.text(104,92,"N",color="#059669")
    s.text(180,242,"冰坑内壁：轨道半径 R=0.4 m，切面夹角 45°"); put(135, s)
    s = Svg(); s.circle(150,132,30,fill="#fef3c7"); s.text(150,138,"太阳"); s.circle(150,132,72,dash="5 4")
    s.ellipse(190,132,112,66,color="#dc2626",width=2.2)
    s.circle(222,132,10,fill="#2563eb",color="#2563eb"); s.text(222,112,"地球 / P")
    s.circle(302,132,10,fill="#dc2626",color="#dc2626"); s.text(302,112,"Q")
    s.line(150,132,222,132,dash="4 4"); s.text(186,150,"r₁"); s.line(150,176,302,176,dash="4 4"); s.text(226,196,"r₂")
    s.text(180,238,"地球圆轨道与彗星椭圆轨道"); put(140, s)
    s = Svg(); s.ground(35,330,202); s.rect(72,150,112,42,fill="#dbeafe"); s.circle(98,198,16); s.circle(158,198,16); s.text(128,176,"汽车 m")
    s.arrow(184,168,262,168,"#dc2626",2.6); s.text(226,150,"牵引力 F",color="#dc2626")
    s.arrow(72,184,38,184,"#2563eb",2.2); s.text(48,164,"f",color="#2563eb")
    s.text(180,78,"恒定功率 P=60 kW"); s.text(180,106,"阻力 f=2000 N"); s.text(180,238,"机车以恒定功率启动"); put(147, s)
    s = Svg(); s.line(70,42,290,42,width=2.4); s.circle(180,42,5,fill="#111"); s.text(180,30,"O")
    s.line(180,42,112,142); s.circle(104,158,17,fill="#dbeafe"); s.text(104,164,"m")
    s.line(180,42,180,158,dash="5 4"); s.arc(180,42,62,90,127,"#dc2626"); s.text(142,104,"37°",color="#dc2626")
    s.path([(180,158),(238,166),(292,202)],"#2563eb",2.2,dash="6 5"); s.ground(38,330,216)
    s.line(316,42,316,216); s.text(330,132,"h"); s.text(180,244,"摆长 L=1 m，最低点细线断裂后平抛"); put(148, s)
    s = Svg(); s.axes(58,214,260,168,"x/m","F/N")
    for x,label in [(58,"0"),(142,"1"),(226,"2"),(310,"3")]: s.line(x,214,x,204); s.text(x,234,label)
    for y,label in [(214,"0"),(158,"2"),(102,"4")]: s.line(58,y,68,y); s.text(42,y+5,label)
    s.path([(58,102),(226,158),(310,158)],"#dc2626",2.6)
    s.path([(58,214),(58,102),(226,158),(310,158),(310,214)],"#2563eb",1.4,fill="#dbeafe")
    s.text(190,82,"F-x 图线下面积 = 8 J"); put(150, s)
    s = Svg(); s.line(52,42,308,42,width=2.4); s.line(112,42,112,158,dash="5 4"); s.line(112,42,64,132)
    s.circle(58,148,20,fill="#dbeafe"); s.text(58,154,"A"); s.line(224,42,224,158); s.circle(224,178,20,fill="#fee2e2"); s.text(224,184,"B")
    s.text(112,30,"悬点距球心 L"); s.text(224,30,"4L⁄5")
    s.arc(112,42,58,90,130,"#dc2626"); s.text(82,104,"60°",color="#dc2626")
    s.text(180,238,"A 释放后与静止的 B 弹性正碰"); put(155, s)
    s = Svg(); s.ground(35,330,196); s.rect(142,164,76,32,fill="#fee2e2"); s.text(180,186,"MN 段 μ₁")
    s.rect(54,140,52,42,fill="#dbeafe"); s.text(80,166,"Ⅰ"); s.arrow(106,154,142,154,"#dc2626",2.2); s.text(124,140,"v₀",color="#dc2626")
    s.rect(252,140,52,42,fill="#dbeafe"); s.text(278,166,"Ⅱ"); s.arrow(304,154,330,154,"#dc2626",2.2)
    s.text(180,92,"MN 外 μ₂，μ₁＞μ₂"); s.text(180,232,"两次以相同 v₀ 向右滑动"); put(156, s)
    s = Svg(); s.line(92,28,92,218,width=2.4); s.line(92,42,192,42); s.rect(160,42,62,30,fill="#fef3c7"); s.text(191,34,"打点计时器")
    s.line(191,72,191,168); s.rect(170,168,42,42,fill="#fee2e2"); s.text(191,194,"重物")
    for y,label in [(84,"O"),(116,"A"),(146,"B"),(178,"C")]: s.circle(191,y,3,fill="#111"); s.text(210,y+4,label,anchor="start")
    s.line(248,116,248,178); s.text(276,150,"h",anchor="start")
    s.text(180,242,"比较 mgh 与 mv²⁄2"); put(158, s)
    s = Svg(); s.rect(92,52,176,156,fill="#eff6ff"); 
    for x,y,label in [(92,52,"f"),(268,52,"g"),(268,208,"h"),(92,208,"i"),(180,52,"a"),(268,130,"b"),(180,208,"c"),(92,130,"d")]:
        s.circle(x,y,4,fill="#111"); s.text(x+(14 if x<268 else -14),y-8,label)
    s.path([(92,130),(180,52),(268,130),(180,208),(92,130)],"#dc2626",2,dash="6 5")
    s.arrow(150,82,196,66,"#dc2626",2.2); s.text(180,242,"小球沿正方形线框 fghi 匀速运行"); put(162, s)

    # 171, 173, 175, 176: vibration and waves.
    s = Svg(); s.axes(48,150,286,112,"x","y")
    pts=[]
    for i in range(121):
        x=58+252*i/120; y=150-62*math.sin(2*math.pi*i/60)
        pts.append((x,y))
    s.path(pts,"#2563eb",2.4)
    for i in range(7):
        x=58+i*42; y=150-62*math.sin(2*math.pi*i/3)
        s.circle(x,y,5,fill="#111"); s.text(x,226,f"P{i}")
    s.text(180,42,"t=3T⁄4 时波刚传到 P₆"); s.text(180,248,"相邻质点间距 a，λ=8a"); put(171, s)
    s = Svg(); s.axes(52,140,276,104,"t/s","x/cm"); s.sine(58,140,264,72,1,phase=math.pi/2,color="#2563eb")
    for x,label in [(58,"0"),(124,"0.1"),(190,"0.2"),(256,"0.3"),(322,"0.4")]: s.line(x,140,x,150); s.text(x,168,label)
    s.text(42,72,"10"); s.text(38,216,"−10"); s.circle(124,140,5,fill="#dc2626",color="#dc2626")
    s.text(180,238,"简谐运动 x-t 图像：A=10 cm，T=0.40 s"); put(173, s)
    s = Svg(); s.rect(52,92,256,76,fill="#eff6ff"); s.line(52,92,308,92,width=2.6); s.line(52,168,308,168,width=2.6)
    s.rect(76,104,22,52,fill="#fee2e2"); s.text(87,96,"活塞")
    for x,label in [(118,"a"),(146,"b"),(252,"c")]: s.line(x,92,x,168,dash="5 4"); s.text(x,190,label)
    for x in range(126,300,22): s.line(x,112,x+10,112,"#2563eb",1.6); s.line(x,148,x+10,148,"#2563eb",1.6)
    s.text(180,222,"活塞在 a、b 间振动，管内形成纵波"); s.text(132,76,"ab=1 cm"); put(175, s)
    s = Svg(); s.axes(48,104,286,72,"x/m","y甲/μm"); s.sine(54,104,270,42,2,color="#2563eb")
    s.text(42,66,"1"); s.text(38,146,"−1"); s.text(180,34,"甲：λ₁=0.5 m")
    s.axes(48,222,286,58,"x/m","y乙/μm"); s.sine(54,222,270,34,1,color="#dc2626")
    s.text(180,154,"乙：λ₂=1 m"); s.line(256,62,256,236,dash="5 4"); s.text(256,250,"x=0.375 m"); put(176, s)

    # 183, 185, 187, 188, 191: electric fields and potential.
    s = Svg(); s.rect(62,48,236,164,fill="#eff6ff",dash="7 5"); s.text(180,38,"纳米柱体区域")
    for y in (82,112,142,172): s.path([(78,y),(142,y-18),(218,y-18),(282,y)],"#2563eb",1.8)
    for x in (112,152,192,232): s.arrow(x,190,x,66,"#2563eb",1.3)
    s.circle(112,150,6,fill="#dc2626",color="#dc2626"); s.text(96,146,"a")
    s.circle(196,104,6,fill="#dc2626",color="#dc2626"); s.text(196,90,"b")
    s.circle(264,150,6,fill="#dc2626",color="#dc2626"); s.text(282,146,"c")
    s.arrow(82,132,282,132,"#111",2.2); s.text(180,238,"电子束沿中轴线通过交变电场区"); put(183, s)
    s = Svg(); s.line(62,58,298,42,width=4); s.line(62,202,298,218,width=4); s.text(180,30,"不平行极板")
    for x in (104,154,204,254): s.path([(x,58),(x-12,116),(x-4,196)],"#2563eb",1.8)
    for y in (92,126,160): s.path([(76,y),(150,y-14),(238,y-8),(292,y+8)],"#dc2626",1.6,dash="6 5")
    s.circle(118,96,6,fill="#111"); s.text(102,92,"M"); s.circle(218,104,6,fill="#111"); s.text(218,90,"N"); s.circle(210,176,6,fill="#111"); s.text(228,180,"P")
    s.text(180,244,"实线电场线，虚线等势面"); put(185, s)
    s = Svg(); s.line(62,48,298,48,width=4); s.line(62,212,298,212,width=4); s.text(180,34,"平行金属板")
    s.circle(180,130,48,fill="#fef3c7"); s.text(180,136,"细胞")
    for x in (92,132,228,268): s.path([(x,52),(x-14,104),(x,208)],"#2563eb",1.8)
    s.line(180,48,180,212,dash="6 5"); s.text(194,66,"y 轴")
    s.path([(72,196),(132,168),(196,150),(282,92)],"#dc2626",2.4)
    s.circle(132,168,6,fill="#dc2626",color="#dc2626"); s.text(118,188,"M")
    s.circle(226,132,6,fill="#dc2626",color="#dc2626"); s.text(242,128,"N")
    s.circle(134,132,6,fill="#7c3aed",color="#7c3aed"); s.text(118,128,"P")
    s.text(180,242,"虚线为 DNA 分子轨迹"); put(187, s)
    s = Svg(); s.circle(112,132,12,fill="#2563eb",color="#2563eb"); s.text(112,154,"负电荷")
    s.circle(252,132,12,fill="#2563eb",color="#2563eb"); s.text(252,154,"负电荷")
    for cx,r in [(112,42),(112,72),(252,42),(252,72)]: s.circle(cx,132,r,color="#2563eb",width=1.4)
    s.path([(58,196),(126,92),(196,72),(286,168)],"#dc2626",2.4)
    s.circle(196,72,6,fill="#dc2626",color="#dc2626"); s.text(196,56,"P")
    s.text(70,214,"M"); s.text(296,188,"N"); s.text(82,72,"A"); s.text(282,72,"B")
    s.text(180,242,"同种负电荷等势面与电子轨迹 MPN"); put(188, s)
    s = Svg()
    for x,label in [(72,"−2 V"),(132,"−1 V"),(218,"1 V"),(286,"2 V")]:
        s.path([(x,42),(x-24,104),(x,218)],"#2563eb",1.8); s.text(x,34,label)
    for x,y,label in [(72,150,"a"),(132,104,"b"),(218,150,"c"),(286,96,"d")]:
        s.circle(x,y,6,fill="#dc2626",color="#dc2626"); s.text(x+16,y-8,label)
    s.text(180,244,"非匀强电场等势线"); put(191, s)

    # 193–195, 198, 200: capacitor and charged particles.
    s = Svg(); s.circle(72,128,34,fill="#eff6ff"); s.text(72,122,"交流"); s.text(72,146,"20 V")
    s.line(106,104,150,104); s.line(106,152,150,152); s.coil(150,104,58,28,4); s.coil(150,152,58,28,4)
    s.text(179,82,"升压变压器"); s.line(208,104,268,104); s.line(208,152,268,152)
    s.line(238,92,238,116,width=3); s.line(250,92,250,116,width=3); s.text(244,82,"C")
    s.line(268,104,316,76); s.text(316,64,"开关 1/2"); s.rect(262,164,62,34,fill="#fee2e2"); s.text(293,186,"人体")
    s.text(180,238,"充电后开关由 1 掷向 2 放电"); put(193, s)
    s = Svg(); s.rect(42,54,276,142,fill="#eff6ff")
    s.text(180,82,"Q、U、I、Φ 四个电磁学量")
    s.text(96,122,"C=Q⁄U"); s.text(180,122,"R=U⁄I"); s.text(264,122,"L=Φ⁄I")
    s.rect(118,146,124,34,fill="#fee2e2"); s.text(180,168,"忆阻器 M=Φ⁄Q")
    s.text(180,228,"由两物理量之比定义元件属性"); put(194, s)
    s = Svg(); s.battery(62,196,label="E"); s.line(72,196,132,196); s.resistor(132,196,58,20,"R"); s.line(190,196,262,196)
    s.line(262,196,262,142); s.line(238,142,286,142,width=3); s.line(238,154,286,154,width=3); s.text(300,152,"C",anchor="start")
    s.line(262,142,262,76); s.line(58,196,58,76); s.line(58,76,262,76); s.line(118,76,146,56); s.text(112,48,"S")
    s.text(238,222,"a"); s.text(286,222,"b"); s.text(180,244,"直流电源、电阻与平行板电容器"); put(195, s)
    s = Svg(); s.rect(36,96,58,68,fill="#fef3c7"); s.text(65,86,"电子源"); s.rect(112,82,58,96,fill="#eff6ff"); s.text(141,72,"样品")
    s.arc(214,130,54,90,270,color="#2563eb",width=2.4); s.text(214,62,"磁场 B₀")
    s.line(214,76,286,76); s.line(214,184,286,184); s.text(250,66,"M"); s.text(250,204,"N")
    s.path([(94,130),(141,130),(196,92),(250,130),(322,164)],"#dc2626",2.4)
    s.line(322,72,322,196,width=3); s.text(322,222,"荧光屏"); s.text(180,244,"加速—样品—磁筛选—偏转电场"); put(198, s)
    s = Svg(); s.line(42,62,326,62,width=4); s.line(42,198,326,198,width=4); s.text(180,44,"平行金属板")
    s.line(42,130,326,130,dash="6 5"); s.text(52,118,"M"); s.text(312,118,"N")
    s.path([(62,130),(126,154),(190,130),(254,106),(318,130)],"#dc2626",2.4)
    s.arrow(62,130,112,130,"#dc2626",2.2); s.text(92,112,"v₀",color="#dc2626")
    s.axes(52,244,92,34,"t","E"); s.path([(58,242),(82,216),(106,242),(130,216)],"#2563eb",2)
    s.axes(206,244,92,34,"t","B"); s.path([(212,242),(236,242),(236,216),(260,216),(260,242),(292,242)],"#7c3aed",2)
    put(200, s)

    # 205, 210, 211, 212, 217: circuits, self-induction, Ampere force.
    s = Svg(); s.battery(54, 198, label="E"); s.line(64,198,118,198); s.line(118,198,118,150)
    s.rect(118,126,92,24,fill="#fef3c7"); s.text(164,118,"合金丝 50.00 cm")
    s.line(210,138,282,138); s.line(282,138,282,198); s.line(282,198,224,198); s.resistor(166,198,58,20,"滑动变阻器")
    s.line(118,198,166,198); s.meter(282,168,"A",19)
    s.line(118,150,118,82); s.line(118,82,282,82); s.line(282,82,282,119); s.text(200,70,"S₁ 合金丝支路 / S₂ 电阻箱支路")
    s.rect(226,224,92,24,fill="#eff6ff"); s.text(272,240,"电阻箱 3.2 Ω"); put(205, s)
    s = Svg(); s.battery(58, 198, label="E、r"); s.line(68,198,150,198); s.resistor(150,198,62,20,"R"); s.line(212,198,300,198)
    s.line(300,198,300,78); s.line(58,198,58,78); s.line(58,78,300,78); s.meter(180,78,"V",20); s.meter(300,138,"A",20)
    s.text(180,48,"图 B：电压表接电源两端")
    s.axes(226,244,96,58,"I/A","U/V"); s.line(232,192,316,238,"#dc2626",2.4); s.text(226,188,"4.5"); s.text(316,252,"2.5")
    s.text(112,244,"U-I 图像"); put(210, s)
    s = Svg(); s.battery(54, 198, label="电源"); s.line(64,198,118,198); s.lamp(140,198,18,"A"); s.line(158,198,300,198)
    s.line(300,198,300,82); s.line(54,198,54,82); s.line(54,82,300,82); s.line(104,82,132,60); s.text(98,52,"S")
    s.line(196,198,196,112); s.line(264,198,264,112); s.line(196,112,264,112); s.lamp(230,112,18,"B")
    s.coil(196,154,68,30,5,"L"); s.text(180,240,"B 与 L 并联，再与 A、电源、开关串联"); put(211, s)
    s = Svg(); s.circle(118,128,78,fill="#eff6ff"); s.circle(118,128,48,fill="#fff"); s.circle(118,128,12,fill="#fef3c7")
    s.path([(118,50),(196,128),(118,206),(40,128),(118,50)],fill="#bfdbfe",color="#2563eb")
    s.text(118,134,"z 轴"); s.text(118,34,"螺绕环 r₁=0.03 m，r₂=0.06 m")
    for r in (28,42,62,74): s.arc(118,128,r,20,330,"#2563eb",1.4)
    s.arrow(196,72,226,96,"#2563eb",2); s.text(238,82,"磁感线顺时针",color="#2563eb",anchor="start")
    s.rect(238,132,82,48,fill="#fee2e2"); s.text(279,152,"恒流源 I"); s.text(279,174,"n=30 匝")
    s.text(180,240,"深色半环为磁性材料，B′=2.5 T"); put(212, s)
    s = Svg(); s.line(180,36,180,76); s.poly([(180,76),(272,168),(180,238),(88,168)],fill="#eff6ff")
    s.line(88,168,272,168,dash="6 5"); s.rect(52,168,256,66,fill="#dbeafe",color="#2563eb")
    s.text(180,214,"匀强磁场 B(t)=0.3−0.1t"); s.text(180,58,"正方形金属框 l=0.40 m")
    s.text(180,158,"水平对角线"); s.arrow(180,238,180,252,"#dc2626",2); put(217, s)

    # 222–225, 229, 230, 234, 238: Lorentz force and AC.
    s = Svg(); s.rect(72,48,216,164,fill="#eff6ff"); s.field_crosses(82,58,278,202,5,4)
    s.text(180,38,"匀强磁场 B⊗")
    s.arc(180,130,62,180,360,"#dc2626",2.6); s.circle(118,130,9,fill="#dc2626",color="#dc2626"); s.text(96,126,"q")
    s.arrow(118,130,118,78,"#dc2626",2.4); s.text(92,92,"v",color="#dc2626")
    s.line(180,130,242,130,dash="5 4"); s.text(212,118,"r"); s.text(180,242,"带电粒子垂直进入磁场做匀速圆周运动"); put(222, s)
    s = Svg(); s.rect(42,82,58,96,fill="#fef3c7"); s.text(71,72,"加速电场 U₀")
    s.line(118,82,118,178,width=3); s.text(118,70,"M"); s.line(154,82,154,178,width=3); s.text(154,70,"N")
    s.line(118,196,154,196); s.text(136,216,"狭缝 L")
    s.rect(154,48,172,164,fill="#eff6ff"); s.field_crosses(164,58,316,202,4,4); s.text(240,38,"磁场 B⊗")
    s.arc(154,104,58,90,270,"#dc2626",2.2); s.arc(154,156,58,90,270,"#7c3aed",2.2)
    s.line(326,48,326,212,width=3); s.text(326,234,"底片"); put(223, s)
    s = Svg(); s.rect(62,62,236,136,fill="#eff6ff"); s.field_crosses(72,72,288,188,5,3); s.text(180,48,"有界磁场 B⊗，宽度 d")
    s.line(62,62,62,198,width=3); s.line(298,62,298,198,width=3)
    s.path([(42,176),(118,168),(196,132),(298,82)],"#dc2626",2.6)
    s.arrow(42,176,92,172,"#dc2626",2.2); s.text(66,158,"v",color="#dc2626")
    s.line(62,222,298,222); s.text(180,244,"轨道半径 r=2d，出射偏转角 30°"); put(224, s)
    s = Svg(); s.line(42,92,326,92,dash="7 5"); s.line(42,168,326,168,dash="7 5"); s.text(326,84,"b"); s.text(326,186,"a")
    s.field_dots(52,42,316,88,6,1); s.text(180,34,"上方磁场 ⊗")
    s.field_crosses(52,96,316,164,6,2); s.text(180,132,"两虚线间磁场 ⊙，间距 l")
    s.circle(96,168,7,fill="#dc2626",color="#dc2626"); s.text(82,190,"O")
    s.path([(96,168),(150,112),(214,92),(252,58),(286,92),(238,132),(172,168),(96,168)],"#dc2626",2.4)
    s.text(180,240,"粒子从 O 射入并最终从 O 射出"); put(225, s)
    s = Svg(); s.circle(180,128,86,fill="#eff6ff"); s.circle(180,128,62,color="#2563eb",dash="6 5")
    s.field_crosses(112,60,248,196,4,4); s.text(180,34,"圆环内磁场 B=kt，向下")
    s.arc(180,128,86,20,330,"#dc2626",2.6); s.arrow(252,82,226,62,"#dc2626",2.4)
    s.text(180,132,"感生电场 E"); s.text(180,242,"从上往下看 E 沿逆时针方向"); put(229, s)
    s = Svg(); s.rect(150,48,92,164,fill="#eff6ff"); s.field_dots(160,58,232,202,3,5); s.text(196,38,"磁场 ⊙")
    s.rect(72,92,72,72,fill="none",width=2.4); s.text(82,84,"a"); s.text(138,84,"b"); s.text(138,180,"c"); s.text(82,180,"d")
    s.arrow(92,212,188,212,"#dc2626",2.4); s.text(140,234,"线框向右匀速运动",color="#dc2626")
    s.axes(252,214,82,86,"t/s","ε/V"); s.path([(258,178),(282,178),(282,196),(306,196),(306,214),(330,214)],"#2563eb",2.2)
    s.text(282,168,"0.01"); s.text(318,232,"−0.01"); put(230, s)
    s = Svg(); s.axes(54,140,278,104,"t/s","i/A"); s.sine(60,140,266,76,1,phase=math.pi/2,color="#2563eb")
    for x,label in [(60,"0"),(126,"0.1"),(193,"0.2"),(260,"0.3"),(326,"0.4")]: s.line(x,140,x,150); s.text(x,168,label)
    s.text(38,70,"2"); s.text(34,216,"−2"); s.text(180,242,"i-t 图像：最大值 2 A，周期 0.4 s"); put(234, s)
    s = Svg(); s.circle(104,128,72,fill="#eff6ff"); s.path([(32,128),(104,56),(176,128),(104,128)],fill="#bfdbfe")
    s.text(104,48,"甲：上下反向"); s.line(104,128,158,84,width=3); s.circle(104,128,6,fill="#111"); s.text(104,222,"B₀，ω")
    s.circle(258,128,72,fill="#fef3c7")
    s.path([(258,56),(330,128),(258,128)],fill="#fde68a"); s.path([(186,128),(258,200),(258,128)],fill="#fde68a")
    s.line(258,128,312,84,width=3); s.circle(258,128,6,fill="#111"); s.text(258,48,"乙：象限交替反向"); s.text(258,222,"4B₀，2ω")
    s.text(180,248,"金属棒一端在圆心 O 绕行"); put(238, s)

    # 243–245, 249, 250: transformers and LC oscillation.
    s = Svg(); s.circle(58,128,30,fill="#fef3c7"); s.text(58,122,"发电机"); s.text(58,146,"100 kW")
    s.coil(112,104,48,26,4); s.coil(112,152,48,26,4); s.text(136,82,"升压")
    s.line(160,104,238,104); s.line(160,152,238,152); s.text(199,92,"输电线 R=8 Ω")
    s.coil(238,104,48,26,4); s.coil(238,152,48,26,4); s.text(262,82,"降压")
    s.rect(292,104,48,48,fill="#dbeafe"); s.text(316,132,"用户"); s.text(180,214,"U₁=250 V，U₄=220 V，线路损耗 5 kW"); put(243, s)
    s = Svg(); s.coil(62,96,58,30,4); s.coil(62,150,58,30,4); s.text(91,72,"变压器")
    s.line(120,96,196,96); s.line(120,150,196,150); s.resistor(150,96,46,18,"R")
    s.meter(142,150,"A₂",18); s.meter(196,72,"V₂",18); s.meter(268,150,"V₃",18)
    s.line(196,96,268,96); s.line(196,150,268,150); s.rect(268,104,54,92,fill="#dbeafe"); s.text(295,154,"住户用电器")
    s.meter(62,206,"A₁",18); s.text(180,244,"用电器增加时各电表示数变化"); put(244, s)
    s = Svg(); s.circle(58,128,30,fill="#fef3c7"); s.text(58,122,"小电站"); s.text(58,146,"100 kW")
    s.coil(112,104,48,26,4); s.coil(112,152,48,26,4); s.text(136,82,"升压")
    s.line(160,104,238,104); s.line(160,152,238,152); s.text(199,92,"10 kV 输电")
    s.coil(238,104,48,26,4); s.coil(238,152,48,26,4); s.text(262,82,"降压")
    s.rect(292,104,52,48,fill="#dbeafe"); s.text(318,126,"用户"); s.text(318,146,"220 V")
    s.text(180,214,"输出 400 V，用户得到 98 kW"); put(245, s)
    s = Svg(); s.line(72,78,150,78); s.line(72,178,150,178); s.line(110,62,110,94,width=3); s.line(122,62,122,94,width=3); s.text(116,50,"C")
    s.coil(196,78,72,32,5,"L"); s.line(150,78,196,78); s.line(268,78,300,78); s.line(300,78,300,178); s.line(72,178,300,178)
    s.line(150,178,196,178); s.line(150,78,196,112); s.text(142,66,"a"); s.text(204,126,"b"); s.text(180,140,"开关 S")
    s.axes(58,244,112,42,"t","i"); s.path([(64,242),(82,216),(100,242),(118,226),(136,242),(154,234)],"#dc2626",2)
    s.text(252,232,"电流衰减振荡"); put(249, s)
    s = Svg(); s.line(72,82,150,82); s.line(72,178,150,178); s.line(110,64,110,100,width=3); s.line(122,64,122,100,width=3); s.text(116,52,"C")
    s.coil(198,82,74,34,5,"L"); s.line(150,82,198,82); s.line(272,82,302,82); s.line(302,82,302,178); s.line(72,178,302,178)
    s.text(180,142,"LC 振荡回路"); s.text(180,226,"周期 T=2π√(LC)"); put(250, s)

    # 252, 254, 256, 257: optics.
    s = Svg(); s.line(42,92,326,92,width=3); s.text(180,78,"湖面"); s.rect(42,92,284,128,fill="#dbeafe",color="#2563eb")
    s.circle(180,196,9,fill="#f59e0b",color="#f59e0b"); s.text(180,220,"点光源 O")
    s.line(180,196,112,92,"#dc2626",2.4); s.line(180,196,248,92,"#dc2626",2.4); s.line(180,196,180,92,"#111",1.6,dash="5 4")
    s.line(112,92,76,52,"#dc2626",2); s.line(248,92,284,52,"#dc2626",2)
    s.text(112,82,"临界光线"); s.text(248,82,"临界光线"); s.text(180,244,"h=2√7 m，n=4⁄3"); put(252, s)
    s = Svg(); s.poly([(72,62),(150,62),(72,140)],fill="#dbeafe"); s.text(92,84,"棱镜 1")
    s.poly([(214,150),(292,150),(292,228)],fill="#fee2e2"); s.text(262,206,"棱镜 2")
    s.path([(38,86),(86,86),(126,126),(126,190),(292,190),(326,190)],"#dc2626",2.6)
    s.text(180,52,"两块等腰直角三棱镜潜望镜"); s.text(180,248,"斜边入射角 45°，n=√2"); put(254, s)
    s = Svg(); s.circle(52,128,18,fill="#fef3c7"); s.text(52,134,"光源")
    s.rect(92,72,18,112,fill="#bfdbfe"); s.text(101,60,"P₁")
    s.line(142,62,142,194,width=4); s.circle(142,104,5,fill="#fff"); s.circle(142,152,5,fill="#fff"); s.text(142,50,"S₁、S₂")
    s.rect(190,72,18,112,fill="#fecaca"); s.text(199,60,"P₂")
    s.line(292,52,292,204,width=3); s.text(292,40,"光屏")
    for y in (82,104,128,152,176): s.line(208,128,292,y,"#2563eb",1.3)
    s.line(52,128,292,128,dash="6 5"); s.text(180,232,"P₂ 绕 OO′ 轴转动 90°"); put(256, s)
    s = Svg(); s.axes(52,104,278,66,"位置","光强 a"); s.sine(58,92,266,34,7,color="#2563eb")
    s.axes(52,222,278,66,"位置","光强 b"); s.sine(58,210,266,34,4,color="#dc2626")
    s.text(180,28,"a 光条纹间距较小"); s.text(180,146,"b 光条纹间距较大"); put(257, s)

    # 270–274, 285: gases, thermodynamics, atomic structure.
    s = Svg(); s.line(62,188,298,92,width=3); s.line(62,224,298,128,width=3)
    s.poly([(92,176),(126,162),(150,196),(116,210)],fill="#dbeafe"); s.text(121,190,"活塞 m")
    s.spring(92,196,62,208,5,6); s.text(76,228,"弹簧")
    s.text(220,116,"理想气体"); s.text(252,84,"大气 p₀")
    s.line(62,238,298,238,dash="5 4"); s.text(180,254,"汽缸与水平面成 30°，弹簧长 2l⁄3"); put(270, s)
    s = Svg(); s.rect(72,72,92,132,fill="#dbeafe"); s.rect(72,150,92,54,fill="#60a5fa"); s.text(118,184,"水")
    s.text(118,112,"气体"); s.text(118,60,"水火箭容器")
    s.circle(196,104,24,fill="#fef3c7"); s.text(196,110,"B"); s.text(196,142,"气压计")
    s.line(164,92,196,92); s.line(118,204,118,232); s.text(132,230,"C 喷水口",anchor="start"); s.text(52,92,"A 充气口",anchor="end")
    s.axes(238,214,92,104,"V","p"); s.path([(248,122),(278,150),(316,196)],"#dc2626",2.4); s.path([(248,122),(286,168),(316,206)],"#2563eb",2,dash="6 5")
    s.text(248,112,"M"); s.text(316,188,"N"); put(272, s)
    s = Svg(); s.rect(66,76,92,116,fill="#dbeafe"); s.rect(66,76,92,24,fill="#e5e7eb"); s.text(112,92,"活塞")
    s.arrow(112,28,112,62,"#dc2626",2.6); s.text(132,44,"F 向下",color="#dc2626",anchor="start")
    for x,y in [(88,132),(122,122),(142,156),(96,172),(132,184)]: s.circle(x,y,5,fill="#2563eb",color="#2563eb")
    s.text(112,220,"封闭理想气体")
    s.text(248,104,"温度变为 2 倍"); s.text(248,136,"体积减小"); s.text(248,168,"判断 F、p、功")
    put(273, s)
    s = Svg(); s.axes(58,214,264,164,"T","V")
    s.line(58,214,190,82,"#2563eb",2.4); s.line(190,82,282,82,"#2563eb",2.4); s.line(282,82,282,150,"#dc2626",2.4)
    for x,y,label in [(112,160,"A"),(190,82,"B"),(282,150,"C")]: s.circle(x,y,6,fill="#dc2626",color="#dc2626"); s.text(x+16,y-8,label)
    s.text(180,242,"V-T 图像：A→B 等压，B→C 等温压缩"); put(274, s)
    s = Svg()
    s.text(52,34,"甲 棱镜色散"); s.poly([(28,112),(76,72),(76,152)],fill="#dbeafe"); s.line(8,112,28,112,"#111",2)
    s.line(76,96,116,72,"#2563eb",2); s.line(76,126,116,112,"#dc2626",2); s.text(122,72,"1"); s.text(122,116,"2")
    s.text(196,34,"乙 玻璃棒导光"); s.rect(150,82,92,34,fill="#bfdbfe"); s.path([(150,99),(178,88),(206,110),(234,92)],"#dc2626",2.2)
    s.text(52,176,"丙 干涉条纹")
    for i,x in enumerate(range(24,116,14)): s.line(x,196,x,238,"#111" if i%2 else "#2563eb",4)
    s.text(196,176,"丁 光电效应")
    s.axes(150,240,104,52,"ν","Ek"); s.line(160,232,246,196,"#dc2626",2.4); s.circle(196,218,5,fill="#111"); s.text(196,206,"1"); s.circle(228,204,5,fill="#111"); s.text(228,192,"2")
    s.text(180,254,"P：n=4→2；Q：n=6→2"); put(285, s)

    # 271: original thermodynamics-second-law question.
    s = Svg(); s.rect(54,58,76,58,fill="#fee2e2"); s.text(92,92,"高温热源")
    s.rect(142,96,76,58,fill="#dbeafe"); s.text(180,130,"热机")
    s.rect(230,58,76,58,fill="#bfdbfe"); s.text(268,92,"低温热源")
    s.arrow(130,88,142,108,"#dc2626",2.4); s.text(118,72,"Q₁",color="#dc2626")
    s.arrow(218,122,230,96,"#2563eb",2.4); s.text(238,132,"Q₂",color="#2563eb")
    s.arrow(180,154,180,204,"#059669",2.6); s.text(204,184,"W",color="#059669",anchor="start")
    s.text(180,240,"热机效率 η=W⁄Q₁＜1"); put(271, s)

    return figures


def build_original_figures() -> dict[str, str]:
    """Figures for appended original molecular-theory questions."""
    figures: dict[str, str] = {}

    s = Svg(); s.ellipse(180, 142, 132, 62, fill="#dbeafe", color="#2563eb", width=2.4)
    s.ellipse(180, 142, 92, 40, fill="#fef3c7", color="#f59e0b", width=2)
    s.text(180, 148, "油膜面积 S")
    s.line(62, 226, 298, 226); s.text(180, 248, "单分子油膜厚度 d=V⁄S")
    s.text(180, 52, "油酸酒精溶液在水面形成单分子层")
    figures["original-molecular-oil-film"] = s.finish()

    s = Svg(); s.circle(180, 128, 92, fill="#eff6ff", color="#2563eb", width=2.4)
    s.text(180, 34, "显微镜视野：水中的花粉颗粒")
    paths = [
        [(92, 92), (118, 78), (132, 104), (112, 126), (140, 142)],
        [(218, 82), (196, 108), (226, 126), (206, 154), (236, 168)],
        [(150, 188), (176, 168), (198, 190), (224, 176)],
    ]
    for points in paths:
        s.path(points, "#dc2626", 2, dash="5 4")
        s.circle(points[-1][0], points[-1][1], 13, fill="#fef3c7", color="#92400e")
    for x, y in [(104, 164), (164, 76), (252, 118), (128, 204), (238, 204)]:
        s.circle(x, y, 4, fill="#2563eb", color="#2563eb")
    s.text(180, 244, "无规则运动反映水分子热运动")
    figures["original-molecular-brownian"] = s.finish()
    return figures
