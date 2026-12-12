#!/usr/bin/env python3
"""「见原卷」清零时按题干转述数据重绘的题图（教材级 SVG，白底黑线带标注）。

只重绘题干已给出完整数据/拓扑的题；数据不足者登记 NEW_UNABLE，
绝不编造曲线数据点。定性图在图内标注「示意」。
"""

def _svg(body, w=360, h=260):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d">'
            '<rect x="0" y="0" width="%d" height="%d" fill="#fff"/>%s</svg>'
            % (w, h, w, h, body))

def _t(x, y, s, size=13, anchor='middle', bold=False):
    s = str(s).replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;')
    return ('<text x="%s" y="%s" font-size="%s" text-anchor="%s"%s '
            'font-family="sans-serif">%s</text>'
            % (x, y, size, anchor, ' font-weight="bold"' if bold else '', s))

def _line(x1, y1, x2, y2, w=1.6, dash=''):
    return ('<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="#000" '
            'stroke-width="%s"%s/>' % (x1, y1, x2, y2, w,
                                       ' stroke-dasharray="5,4"' if dash else ''))

def _arrow(x1, y1, x2, y2, w=1.6):
    import math
    a = math.atan2(y2 - y1, x2 - x1)
    p = []
    for d in (2.7, -2.7):
        p.append('%s,%s' % (round(x2 + 9 * math.cos(a + d), 1),
                            round(y2 + 9 * math.sin(a + d), 1)))
    return (_line(x1, y1, x2, y2, w) +
            '<polygon points="%s,%s %s" fill="#000"/>' % (x2, y2, ' '.join(p)))

def _box(x, y, w, h, label, size=12):
    return ('<rect x="%s" y="%s" width="%s" height="%s" fill="#fff" '
            'stroke="#000" stroke-width="1.5"/>' % (x, y, w, h) +
            _t(x + w / 2, y + h / 2 + 4, label, size))

def _table(rows, col_w, title=None, row_h=30):
    w = sum(col_w) + 20
    h = row_h * len(rows) + (44 if title else 20)
    b = _t(w / 2, 24, title, 14, bold=True) if title else ''
    y0 = 36 if title else 10
    for i, row in enumerate(rows):
        x = 10
        for j, cell in enumerate(row):
            b += ('<rect x="%s" y="%s" width="%s" height="%s" fill="%s" '
                  'stroke="#000" stroke-width="1.2"/>'
                  % (x, y0 + i * row_h, col_w[j], row_h,
                     '#eee' if i == 0 else '#fff'))
            b += _t(x + col_w[j] / 2, y0 + i * row_h + row_h / 2 + 4,
                    cell, 11.5, bold=(i == 0))
            x += col_w[j]
    return _svg(b, w, h)

def _flow(steps, title=None):
    """横向流程框，steps=[(框文, 箭头标注)]，自动换行两排。"""
    per = 3
    rows = [steps[i:i + per] for i in range(0, len(steps), per)]
    b = _t(260, 26, title, 14, bold=True) if title else ''
    bw, bh, gap = 140, 44, 34
    for r, row in enumerate(rows):
        y = 48 + r * 92
        for i, (label, note) in enumerate(row):
            x = 16 + i * (bw + gap)
            lines = label.split('\n')
            b += ('<rect x="%s" y="%s" width="%s" height="%s" fill="#fff" '
                  'stroke="#000" stroke-width="1.5"/>' % (x, y, bw, bh))
            for k, ln in enumerate(lines):
                b += _t(x + bw / 2, y + bh / 2 + 4 + (k - (len(lines) - 1) / 2) * 15,
                        ln, 11.5)
            if i < len(row) - 1:
                b += _arrow(x + bw + 3, y + bh / 2, x + bw + gap - 3, y + bh / 2)
                if note:
                    b += _t(x + bw + gap / 2, y + bh / 2 - 8, note, 10)
        if r < len(rows) - 1:
            x = 16 + (len(row) - 1) * (bw + gap) + bw / 2
            b += _arrow(x, y + bh + 3, x, y + 89)
    return _svg(b, 520, 48 + len(rows) * 92)

REDRAWS = {}

# 1 菠菜色素层析 甲(正常,叶绿素a最宽) 乙(叶绿素<类胡萝卜素)
def _chromatography(panels, title):
    b = _t(180, 24, title, 14, bold=True)
    for pi, (name, bands) in enumerate(panels):
        x = 70 + pi * 150
        b += '<rect x="%s" y="44" width="72" height="178" fill="#fff" stroke="#000" stroke-width="1.5"/>' % x
        b += _t(x + 36, 242, name, 13, bold=True)
        for (lab, yy, hh, fill) in bands:
            b += ('<rect x="%s" y="%s" width="72" height="%s" fill="%s" '
                  'stroke="#000" stroke-width="0.8"/>' % (x, yy, hh, fill))
            b += _t(x + 82, yy + hh / 2 + 4, lab, 10.5, anchor='start')
        b += _line(x, 208, x + 72, 208, 1, dash=1)
        b += _t(x - 6, 212, '点样线', 10, anchor='end')
    return _svg(b)

REDRAWS['mock-2022-fangshan-bio-g1-12'] = _chromatography([
    ('甲（正常）', [('胡萝卜素', 58, 8, '#f5a623'), ('叶黄素', 84, 10, '#f8e71c'),
                    ('叶绿素a', 116, 26, '#2e7d32'), ('叶绿素b', 162, 16, '#8bc34a')]),
    ('乙', [('胡萝卜素', 58, 12, '#f5a623'), ('叶黄素', 86, 14, '#f8e71c'),
            ('叶绿素a', 122, 10, '#2e7d32'), ('叶绿素b', 152, 7, '#8bc34a')]),
], '叶绿体色素层析结果（示意）')

REDRAWS['mock-2024-haidian-bio-g1-17'] = _chromatography([
    ('滤纸层析', [('Ⅰ 胡萝卜素（变宽）', 58, 16, '#f5a623'),
                  ('Ⅱ 叶黄素', 92, 10, '#f8e71c'),
                  ('Ⅲ 叶绿素a（变窄）', 124, 9, '#2e7d32'),
                  ('Ⅳ 叶绿素b（变窄）', 154, 7, '#8bc34a')]),
], '高光强下色素层析结果（示意）')

# 2 物质的量-时间曲线 X 0.20->0.16, Y 0.10->0.08, Z 0->0.04, 15min 平衡
_b = _t(180, 24, '各物质的量随时间变化', 14, bold=True)
_b += _arrow(56, 222, 56, 44) + _arrow(56, 222, 332, 222)
_b += _t(40, 52, 'n/mol', 12) + _t(322, 242, 't/min', 12)
for v, yy in [(0.20, 62), (0.16, 94), (0.10, 142), (0.08, 158), (0.04, 190)]:
    _b += _line(50, yy, 56, yy, 1.2) + _t(46, yy + 4, '%.2f' % v, 10.5, anchor='end')
_b += _line(236, 222, 236, 228, 1.2) + _t(236, 242, '15', 11)
_b += _line(236, 222, 236, 62, 0.8, dash=1)
for pts, lab, lx, ly in [
        ('56,62 150,84 236,94 320,94', 'X', 326, 98),
        ('56,142 150,152 236,158 320,158', 'Y', 326, 162),
        ('56,222 150,202 236,190 320,190', 'Z', 326, 194)]:
    _b += '<polyline points="%s" fill="none" stroke="#000" stroke-width="1.8"/>' % pts
    _b += _t(lx, ly, lab, 13, bold=True)
REDRAWS['mock-2022-fengtai-chem-g1-21'] = _svg(_b)

# 3 乙烯转化关系
REDRAWS['mock-2022-fengtai-chem-g1-29'] = _flow([
    ('乙烯', '① HCl'), ('A', ''), ('聚乙烯', ''),
    ('乙烯', '②'), ('B', '④ Cu/△'), ('CH₃CHO', ''),
    ('CH₃COOH', '⑤ 与B'), ('C', ''), ('ClCH₂CH₂Cl', '⑥'),
    ('CH₂=CHCl', '⑦'), ('聚氯乙烯', ''),
], '乙烯转化关系（③: 乙烯→ClCH₂CH₂Cl）')

# 4/5/10/16/22 数据表
REDRAWS['2022-HD-MOCK-BIO-07'] = _table([
    ['性染色体', '未做手术', '手术摘除原基后'],
    ['XY', '雄性', '雌性'], ['XX', '雌性', '雌性'],
], [130, 130, 170], '家兔胚胎手术实验结果')
REDRAWS['2022-HD-MOCK-CHEM-08'] = _table([
    ['催化剂', 'BaO', 'CaO', 'Al₂O₃', 'ZnO', 'CuO'],
    ['金属电负性', '0.9', '1.0', '1.5', '1.6', '1.9'],
    ['肉桂醛转化率', '80.79%', '78.27%', '74.21%', '76.46%', '75.34%'],
    ['苯甲醛选择性', '71.93%', '60.51%', '54.83%', '48.57%', '41.71%'],
], [130, 82, 82, 82, 82, 82], '金属氧化物催化实验数据')
REDRAWS['mock-2024-daxing-chem-g1-5'] = _table([
    ['选项', '物质', '用途'],
    ['A', '纯碱 Na₂CO₃', '食用碱'], ['B', '84消毒液（NaClO）', '杀灭细菌'],
    ['C', '烧碱 NaOH', '治疗胃酸过多'], ['D', '铁红 Fe₂O₃', '红色颜料'],
], [70, 200, 180], '物质用途表')
REDRAWS['mock-2024-haidian-bio-g1-12'] = _table([
    ['编号', '物质', '检测试剂', '预期结果'],
    ['①', '蔗糖', '斐林试剂', '砖红色'], ['②', '脂肪', '苏丹Ⅲ', '橘黄色'],
    ['③', '蛋白质', '双缩脲试剂', '紫色'],
], [70, 110, 140, 130], '物质检测试剂与预期结果')
REDRAWS['2025-HD-MOCK-BIO-06'] = _table([
    ['组别', '柱头＋花粉', '滴加', '萌发'],
    ['1', '拟南芥＋拟南芥', '无', '萌发'],
    ['2', '拟南芥＋远缘物种', '无', '不萌发'],
    ['3', '拟南芥＋拟南芥＋远缘', '无', '均萌发'],
    ['4', '拟南芥＋远缘物种', 'R肽', '萌发'],
], [60, 230, 80, 90], '花粉蒙导效应实验')

# 6 斜坡小汽车受力
_b = _t(180, 24, '斜坡上静止小汽车受力（示意）', 14, bold=True)
_b += '<polygon points="40,222 320,110 320,222" fill="#fff" stroke="#000" stroke-width="1.6"/>'
for i in range(8):
    _b += _line(56 + i * 34, 222, 46 + i * 34, 232, 1)
_b += ('<g transform="rotate(-21.8 190 150)"><rect x="128" y="122" width="124" '
       'height="34" fill="#fff" stroke="#000" stroke-width="1.8"/>'
       '<path d="M152 122 L172 100 L216 100 L234 122" fill="#fff" stroke="#000" '
       'stroke-width="1.8"/><circle cx="156" cy="160" r="13" fill="#fff" '
       'stroke="#000" stroke-width="1.8"/><circle cx="226" cy="160" r="13" '
       'fill="#fff" stroke="#000" stroke-width="1.8"/></g>')
_b += _arrow(190, 138, 190, 202) + _t(204, 196, 'G', 14, bold=True)
_b += _arrow(190, 138, 152, 76) + _t(140, 72, '支持力 N', 12)
_b += _arrow(214, 158, 272, 134) + _t(292, 130, '静摩擦力 f', 12)
REDRAWS['mock-2022-pinggu-physics-g1-4'] = _svg(_b)

# 7 原电池装置 CoCl2 / 酸性KMnO4 / 盐桥 / 电压表
_b = _t(180, 24, '实验Ⅲ装置（示意）', 14, bold=True)
for x, lab in [(52, '0.1 mol/L\nCoCl₂溶液'), (218, '酸性\nKMnO₄溶液')]:
    _b += ('<path d="M%s 108 L%s 216 L%s 216 L%s 108" fill="#fff" stroke="#000" '
           'stroke-width="1.6"/>' % (x, x + 8, x + 82, x + 90))
    _b += _line(x + 4, 160, x + 86, 160, 1)
    _b += _line(x + 45, 84, x + 45, 196, 3)
    for k, ln in enumerate(lab.split('\n')):
        _b += _t(x + 45, 234 + k * 15, ln, 11)
_b += ('<path d="M118 150 L118 92 L242 92 L242 150" fill="none" stroke="#000" '
       'stroke-width="1.6"/>')
_b += _t(180, 84, '盐桥', 12)
_b += _line(97, 84, 97, 58) + _line(263, 84, 263, 58)
_b += _line(97, 58, 158, 58) + _line(202, 58, 263, 58)
_b += '<circle cx="180" cy="58" r="21" fill="#fff" stroke="#000" stroke-width="1.6"/>'
_b += _t(180, 63, 'V', 15, bold=True)
REDRAWS['mock-2022-xicheng-chem2-19'] = _svg(_b)

# 8 粗盐提纯流程
REDRAWS['mock-2023-35zhong-chem-g1-28'] = _flow([
    ('粗盐溶于水', '操作a'), ('溶液A', '试剂Ⅰ'), ('加试剂Ⅰ', '过量NaOH'),
    ('加过量NaOH溶液', '试剂Ⅱ'), ('加试剂Ⅱ', '操作b'), ('溶液B', '试剂Ⅲ'),
    ('加试剂Ⅲ', '操作c'), ('精盐', ''),
], '粗盐制精盐流程')

# 9 光催化分解水原理
_b = _t(180, 24, '复合光催化剂分解水原理（示意）', 14, bold=True)
_b += _box(36, 70, 128, 64, 'C₃N₄ 表面')
_b += _box(216, 70, 128, 64, 'CQDs 处')
_b += _arrow(164, 102, 216, 102)
_b += _t(190, 92, 'H₂O₂', 12)
_b += _t(100, 156, '反应Ⅰ: H₂O → H₂ + H₂O₂', 12)
_b += _t(280, 156, '反应Ⅱ: H₂O₂ → O₂ + H₂O', 12)
_b += _arrow(76, 70, 60, 44) + _t(48, 40, 'H₂↑', 13)
_b += _arrow(304, 70, 320, 44) + _t(330, 40, 'O₂↑', 13)
_b += _t(180, 196, '太阳光照射', 12)
for x in (80, 140, 220, 280):
    _b += _arrow(x, 182, x - 14, 140, 1.1)
REDRAWS['mock-2024-daxing-chem-g1-1'] = _svg(_b)

# 11/12 原子结构示意图
def _atom(cx, cy, z, shells, label):
    b = ''
    for i, _n in enumerate(shells):
        b += ('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#000" '
              'stroke-width="1.2"/>' % (cx, cy, 24 + i * 20))
        b += _t(cx + 24 + i * 20, cy - 4, str(shells[i]), 11)
    b += '<circle cx="%s" cy="%s" r="17" fill="#fff" stroke="#000" stroke-width="1.4"/>' % (cx, cy)
    b += _t(cx, cy + 4, '+%s' % z, 11.5, bold=True)
    b += _t(cx, cy + 24 + len(shells) * 20 + 14, label, 12)
    return b

_b = _t(260, 24, '化学用语图示', 14, bold=True)
_b += _atom(88, 108, 12, [2, 8, 2], 'A. Mg原子结构示意图')
_b += _t(262, 84, 'C. N₂电子式', 12)
_b += _t(262, 122, '∶N⋮⋮N∶', 20)
_b += _t(430, 84, 'D. NaCl形成过程', 12)
_b += _t(430, 122, 'Na· + ·Cl∶ → Na⁺[∶Cl∶]⁻', 15)
REDRAWS['mock-2024-daxing-chem-g1-6'] = _svg(_b, 520, 220)
_b = _t(180, 24, 'W 原子结构示意图', 14, bold=True)
_b += _atom(180, 118, 35, [2, 8, 18, 7], '核电荷数 +35，电子层 2、8、18、7')
REDRAWS['mock-2024-daxing-chem-g1-16'] = _svg(_b)

# 13 频率分布直方图
_groups = [(380, 0.00025), (460, 0.00225), (540, 0.005), (620, 0.00375),
           (700, 0.001), (780, 0.00025)]
_b = _t(210, 24, '阅读速度频率分布直方图', 14, bold=True)
_b += _arrow(56, 216, 56, 44) + _arrow(56, 216, 398, 216)
_b += _t(30, 52, '频率/组距', 11) + _t(392, 238, '字/分钟', 11)
for v in (0.001, 0.002, 0.003, 0.004, 0.005):
    yy = 216 - v * 32000
    _b += _line(50, yy, 56, yy, 1.1) + _t(46, yy + 4, '%.3f' % v, 9.5, anchor='end')
for i, (lo, dens) in enumerate(_groups):
    x = 66 + i * 54
    hh = dens * 32000
    _b += ('<rect x="%s" y="%s" width="54" height="%s" fill="#fff" '
           'stroke="#000" stroke-width="1.4"/>' % (x, 216 - hh, hh))
    _b += _t(x, 234, str(lo), 10.5)
_b += _t(390, 234, '860', 10.5)
REDRAWS['mock-2024-dongcheng-math-17'] = _svg(_b, 420, 252)

# 14 酶活性-温度曲线（定性，题干转述）
_b = _t(180, 24, '甲、乙酶活性与温度（示意）', 14, bold=True)
_b += _arrow(52, 218, 52, 44) + _arrow(52, 218, 330, 218)
_b += _t(36, 52, '酶活性', 11.5) + _t(316, 240, '温度/℃', 11.5)
for v, x in [(20, 112), (50, 202), (80, 292)]:
    _b += _line(x, 218, x, 224, 1.1) + _t(x, 238, str(v), 11)
_b += ('<path d="M62 208 Q140 84 202 66 Q264 84 292 218" fill="none" '
       'stroke="#000" stroke-width="1.9"/>')
_b += ('<path d="M62 214 Q140 122 202 104 Q264 122 292 218" fill="none" '
       'stroke="#000" stroke-width="1.5" stroke-dasharray="6,4"/>')
_b += _t(150, 66, '甲', 13, bold=True) + _t(150, 112, '乙', 13, bold=True)
_b += _line(202, 218, 202, 66, 0.8, dash=1)
REDRAWS['mock-2024-haidian-bio-g1-8'] = _svg(_b)

# 15 有丝分裂后期（植物细胞，8条染色体移向两极）
_b = _t(180, 24, '有丝分裂某一时期（示意）', 14, bold=True)
_b += ('<rect x="62" y="48" width="236" height="176" rx="26" fill="#fff" '
       'stroke="#000" stroke-width="2.2"/>')
_b += ('<rect x="74" y="60" width="212" height="152" rx="20" fill="none" '
       'stroke="#000" stroke-width="1"/>')
import math as _m
for cx, cy, ang in [(112, 96, 30), (152, 84, -20), (196, 84, 50), (240, 96, -40),
                    (112, 176, -30), (152, 188, 20), (196, 188, -50), (240, 176, 40)]:
    dx, dy = 13 * _m.cos(_m.radians(ang)), 13 * _m.sin(_m.radians(ang))
    _b += _line(cx - dx, cy - dy, cx + dx, cy + dy, 4)
    _b += '<circle cx="%s" cy="%s" r="3.2" fill="#fff" stroke="#000"/>' % (cx, cy)
_b += _t(180, 140, '染色体已移向两极，共 8 条', 12)
REDRAWS['mock-2024-haidian-bio-g1-10'] = _svg(_b)

# 18 细胞周期扇形（比例示意）
_b = _t(180, 24, '细胞周期（比例示意）', 14, bold=True)
_cx, _cy, _r = 180, 140, 84
_segs = [('G₁期', -90, 70), ('S期', 70, 160), ('G₂期', 160, 215), ('M期', 215, 270)]
for lab, a1, a2 in _segs:
    x1, y1 = _cx + _r * _m.cos(_m.radians(a1)), _cy + _r * _m.sin(_m.radians(a1))
    x2, y2 = _cx + _r * _m.cos(_m.radians(a2)), _cy + _r * _m.sin(_m.radians(a2))
    large = 1 if a2 - a1 > 180 else 0
    _b += ('<path d="M%s %s L%.1f %.1f A%s %s 0 %s 1 %.1f %.1f Z" fill="#fff" '
           'stroke="#000" stroke-width="1.5"/>' % (_cx, _cy, x1, y1, _r, _r, large, x2, y2))
    am = _m.radians((a1 + a2) / 2)
    _b += _t(round(_cx + 54 * _m.cos(am)), round(_cy + 54 * _m.sin(am)) + 4, lab, 12.5)
_b += _t(180, 244, '分裂间期：G₁、S、G₂期；分裂期：M期', 12)
REDRAWS['mock-2024-haidian-bio-g1-22'] = _svg(_b)

# 19 CoCl2 平衡移动实验
REDRAWS['mock-2024-rdfz-chem-g2-13'] = _table([
    ['实验', '操作', '现象'],
    ['实验1', '红色CoCl₂溶液加热', '变蓝'],
    ['实验1', '降温', '变红'],
    ['实验2 ①', '红色CoCl₂溶液加浓盐酸', '变蓝'],
    ['实验2 ②', '均分一份加水', '变红'],
    ['实验2 ③', '均分一份加过量ZnCl₂(s)', '变红'],
], [90, 240, 110], '平衡移动探究实验')

# 20 合成氨造气流程
REDRAWS['mock-2024-rdfz-chem-g2-16'] = _flow([
    ('半水煤气\n(CO、H₂)', '预热450℃'), ('与水蒸气反应', '逐步降温'),
    ('水煤气\n(CO₂、H₂)', ''), ('净化', ''), ('合成', ''), ('分离', ''),
], '氨气生产过程（造气→净化→合成→分离）')

# 21 奇函数图象（x<0 题干转述，x>0 由奇函数对称）
_b = _t(180, 24, 'f(x) 图象（示意）', 14, bold=True)
_b += _arrow(36, 130, 330, 130) + _arrow(180, 232, 180, 36)
_b += _t(322, 122, 'x', 13) + _t(190, 44, 'y', 13)
for v, x in [(-1, 116), (1, 244)]:
    _b += _line(x, 124, x, 136, 1.2) + _t(x, 152, str(v), 12)
_b += _t(168, 148, 'O', 12)
_b += ('<path d="M52 62 Q96 84 116 130 Q142 182 172 214" fill="none" '
       'stroke="#000" stroke-width="1.9"/>')
_b += ('<path d="M308 198 Q264 176 244 130 Q218 78 188 46" fill="none" '
       'stroke="#000" stroke-width="1.9"/>')
REDRAWS['mock-2024-shunyi-math-g2down-8'] = _svg(_b)

# 23/24 程序框图
def _flowchart(steps, title):
    b = _t(180, 24, title, 14, bold=True)
    y = 40
    for i, (kind, label) in enumerate(steps):
        if kind == 'io':
            b += ('<polygon points="118,%s 242,%s 228,%s 104,%s" fill="#fff" '
                  'stroke="#000" stroke-width="1.5"/>' % (y, y, y + 34, y + 34))
        elif kind == 'dec':
            b += ('<polygon points="180,%s 268,%s 180,%s 92,%s" fill="#fff" '
                  'stroke="#000" stroke-width="1.5"/>' % (y, y + 24, y + 48, y + 24))
            b += _t(180, y + 28, label, 11.5)
            b += _t(282, y + 28, '是', 11.5, anchor='start')
            b += _arrow(268, y + 24, 316, y + 24)
            b += _line(316, y + 24, 316, y + 96)
            b += _t(192, y + 62, '否', 11.5, anchor='start')
            y += 48
            b += _arrow(180, y, 180, y + 14)
            y += 14
            continue
        else:
            b += ('<rect x="104" y="%s" width="152" height="34" fill="#fff" '
                  'stroke="#000" stroke-width="1.5"/>' % y)
        b += _t(180, y + 21, label, 11.5)
        y += 34
        if i < len(steps) - 1:
            b += _arrow(180, y, 180, y + 14)
            y += 14
    return _svg(b, 360, y + 16)

REDRAWS['2022-YB-MATH-06'] = _flowchart([
    ('io', '输入 a=1，b=1，n=1'), ('proc', 'b=b+2a'), ('proc', 'a=b−a，n=n+1'),
    ('dec', '|b²/a²−2|<0.01？'), ('io', '输出 n'),
], '程序框图（否：返回 b=b+2a）')
REDRAWS['2023-JB-W-MATH-06'] = _flowchart([
    ('io', '输入 n=3，A=1，B=2，k=1'), ('dec', 'k≤n？'),
    ('proc', 'A=A+B，B=A+B，k=k+1'), ('io', '输出 B'),
], '程序框图（是：循环；否：输出 B）')

# 无法忠实重绘: 登记 unable（科目文件, 原因），不编造
NEW_UNABLE = {
    'mock-2022-fengtai-chem-g1-16': ('chemistry-unable.json',
        '催化反应历程示意图的步骤与中间体结构未在题干中转述，无法忠实重绘'),
    'mock-2022-fengtai-chem-g1-24': ('chemistry-unable.json',
        '各选项装置图细节未在题干中转述，选项文字已给出方案，无法忠实重绘装置图'),
    'mock-2022-fengtai-chem-10': ('chemistry-unable.json',
        '离子液体结构图未在题干中转述（仅给出名称），无法忠实重绘结构式'),
    'mock-2022-fengtai-chem-15': ('chemistry-unable.json',
        '甲烷平衡转化率-温度曲线的数据点与P1、P2标注位置未在题干中转述，工艺流程已在题干文字中给出，曲线无法忠实重绘'),
    'mock-2024-daxing-chem-g1-14': ('chemistry-unable.json',
        '各选项仪器装置图细节未在题干中转述，题干已转述各装置操作，无法忠实重绘装置图'),
    'mock-2024-rdfz-chem-g2-7': ('chemistry-unable.json',
        'MOFs多孔材料吸附原理示意图的结构未在题干中转述，无法忠实重绘'),
    'mock-2024-rdfz-chem-g2-17': ('chemistry-unable.json',
        '实验Ⅱ图例与实验Ⅲ虚线框作图位置未在题干中转述，无法忠实重绘'),
    '2025-HD-MOCK-PHYS-14': ('physics-unable.json',
        '双恒星吸收波长数据表的完整数值未在题干中转述（仅给出极值），无法忠实重绘数据表'),
    '2022-JB-MATH-05': ('math-unable.json',
        '四个选项图象的形状未在题干与解析中描述，无法重绘选项图'),
    '2025-heijiliao-chemistry-q19': ('chemistry-unable.json',
        '合成路线图与各物质结构式未在题干中转述（路线仅见解析文字），无法忠实重绘'),
}
