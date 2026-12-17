#!/usr/bin/env python3
"""SVG 作图回读审计：图注文字框重叠、越出画布、角度/字母标签。

估算每个 <text> 的包围盒（中文全宽、ASCII 0.55 倍字号、上下标 tspan
按 dy 偏移），同图两两求交；重叠面积超过较小框 25% 记为重叠。
同时检查文字框越出 viewBox。结果写入 FORMULA-AUDIT-REPORT.md 附录
由主审计脚本引用；本脚本独立运行打印汇总。
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def text_width(s, size):
    w = 0.0
    for ch in s:
        if ord(ch) >= 0x1100:
            w += size
        elif ch in "ilj.,:;'|":
            w += size * 0.3
        elif ch in "mwMW":
            w += size * 0.85
        else:
            w += size * 0.55
    return w


def parse_texts(svg):
    texts = []
    for m in re.finditer(r"<text\b([^>]*)>(.*?)</text>", svg, re.S):
        attrs, inner = m.group(1), m.group(2)
        def attr(name, default=None):
            mm = re.search(rf'\b{name}="([^"]*)"', attrs)
            return mm.group(1) if mm else default
        try:
            x = float(attr("x", "0"))
            y = float(attr("y", "0"))
        except ValueError:
            continue
        size = float(attr("font-size", "13") or 13)
        anchor = attr("text-anchor", "start")
        # tspan 下标 dy 偏移计入高度
        dys = [float(v) for v in re.findall(r'dy="(-?[\d.]+)"', inner)]
        plain = re.sub(r"<[^>]+>", "", inner)
        plain = plain.replace("&lt;", "<").replace("&gt;", ">") \
                     .replace("&amp;", "&")
        if not plain.strip():
            continue
        w = text_width(plain, size)
        if anchor == "middle":
            x0 = x - w / 2
        elif anchor == "end":
            x0 = x - w
        else:
            x0 = x
        top = y - size * 0.85 + min([0] + dys)
        bottom = y + size * 0.25 + max([0] + dys)
        texts.append({"text": plain, "x0": x0, "x1": x0 + w,
                      "y0": top, "y1": bottom, "size": size})
    return texts


def audit_svg(svg):
    vb = re.search(r'viewBox="([\d.\- ]+)"', svg)
    bounds = None
    if vb:
        parts = [float(v) for v in vb.group(1).split()]
        if len(parts) == 4:
            bounds = (parts[0], parts[1],
                      parts[0] + parts[2], parts[1] + parts[3])
    texts = parse_texts(svg)
    overlaps = []
    for i in range(len(texts)):
        for j in range(i + 1, len(texts)):
            a, b = texts[i], texts[j]
            ix = min(a["x1"], b["x1"]) - max(a["x0"], b["x0"])
            iy = min(a["y1"], b["y1"]) - max(a["y0"], b["y0"])
            if ix <= 0 or iy <= 0:
                continue
            area = ix * iy
            smaller = min((a["x1"] - a["x0"]) * (a["y1"] - a["y0"]),
                          (b["x1"] - b["x0"]) * (b["y1"] - b["y0"]))
            if smaller > 0 and area / smaller > 0.25:
                overlaps.append((a["text"], b["text"],
                                 round(area / smaller, 2)))
    out = []
    if bounds:
        for t in texts:
            if (t["x0"] < bounds[0] - 1 or t["x1"] > bounds[2] + 1
                    or t["y0"] < bounds[1] - 1 or t["y1"] > bounds[3] + 1):
                out.append(t["text"])
    return texts, overlaps, out


def main():
    data = json.loads((ROOT / "math-app/shared/math-data.json")
                      .read_text(encoding="utf-8"))
    svgs = []

    def walk(o, ctx=""):
        if isinstance(o, dict):
            title = o.get("title") or o.get("name") or ctx
            for k, v in o.items():
                if k in ("svg", "figureSvg") and isinstance(v, str):
                    svgs.append((title, v))
                else:
                    walk(v, title)
        elif isinstance(o, list):
            for v in o:
                walk(v, ctx)
    walk(data)
    seen = set()
    uniq = []
    for title, svg in svgs:
        if svg not in seen:
            seen.add(svg)
            uniq.append((title, svg))
    svgs = uniq
    total_texts = total_overlap = total_out = 0
    examples = []
    for idx, (title, svg) in enumerate(svgs):
        texts, overlaps, out = audit_svg(svg)
        total_texts += len(texts)
        total_overlap += len(overlaps)
        total_out += len(out)
        for a, b, ratio in overlaps[:3]:
            if len(examples) < 80:
                examples.append(f"{title}: 「{a}」×「{b}」重叠{ratio}")
        for t in out[:2]:
            if len(examples) < 80:
                examples.append(f"{title}: 「{t}」越出画布")
    print(f"SVG 图 {len(svgs)} 张，图注 {total_texts} 个，"
          f"重叠 {total_overlap} 对，越界 {total_out} 个")
    for e in examples:
        print(" ", e)
    return 0


if __name__ == "__main__":
    sys.exit(main())
