# -*- coding: utf-8 -*-
"""线C 讲解课时 DSL：L(id, 示意图, [步骤...])，S(标题, 正文, 公式, 高亮, 联动读数)。
正文每步讲清：这一步在干什么、用了什么定理、得到什么。
公式用 \\frac{}{} 横杠分数与 \\sqrt{} 根式，渲染端经净化后
分数横线只覆盖分子分母、根号覆盖全被开方数；禁用斜杠分数。
live 为参数联动模板，{a}{b}{c}{d} 替换为详情页当前参数值
（与参数 Dock 同一状态源，集成时自动兼容）。"""


def S(title, body, formula="", hl=None, live=""):
    return {"title": title, "body": body, "formula": formula,
            "highlight": hl or [], "live": live}


def L(lid, diagram, steps):
    return {"id": lid, "diagram": diagram, "steps": steps}
