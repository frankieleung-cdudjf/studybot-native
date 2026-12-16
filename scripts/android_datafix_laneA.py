#!/usr/bin/env python3
"""线A 数据清洗（安卓资产 + shared-data 同步）。--apply 才落盘，默认 dry-run 计数+样例。"""
import json, os, re, sys, collections, copy
ROOT = os.path.expanduser("~/workspace/studybot-android-datafix")
BASES = [os.path.join(ROOT, "android/app/src/main/assets"), os.path.join(ROOT, "shared-data")]
APPLY = "--apply" in sys.argv
stats = collections.Counter()
samples = collections.defaultdict(list)

def note(kind, msg):
    stats[kind] += 1
    if len(samples[kind]) < 12:
        samples[kind].append(msg)

# 题干/选项/答案内部备注括号：整段括号内含内部标记才移除，原文存 internalNote
INTERNAL_MARK = re.compile(
    r"原页|原卷[^）)]*(?:缺失|未入库|未刊|脱落|截断|误印|文本层|公开页)|未入库|自制参考|双路复算|"
    r"按题意(?:复原|转述)|据官方答案[^）)]*(?:还原|反推)|预览缺失|图片缺失|图缺失|概念图缺失|模式图缺失|"
    r"分值推定|仅收录可文本核对|图示未转录|离子符号文本层缺失|来源文本层|文本层缺失|"
    r"原答案填空文本截断|初始含量数值预览缺失|装置图在公开页缺失|公式图片缺失|试剂公式图片缺失")
PAREN = re.compile(r"（([^（）]{2,120})）|\[([^\[\]]{2,120})\]|［([^［］]{2,120})］")

def clean_internal_paren(text, where):
    if not text:
        return text, []
    removed = []
    def repl(m):
        inner = m.group(1) or m.group(2) or m.group(3) or ""
        # [图：...] 是图示数据转述，保留；含内部标记才删
        if re.match(r"^(图|表)[：:（(]", inner) or inner.startswith("图示") or inner.strip() == "选项图缺失":
            return m.group(0)
        if INTERNAL_MARK.search(inner):
            removed.append(m.group(0))
            note(f"internal_paren_{where}", m.group(0)[:120])
            return ""
        return m.group(0)
    out = PAREN.sub(repl, text)
    out = re.sub(r"\s+([，。；：])", r"\1", out)
    out = re.sub(r"。。+", "。", out)
    return out.strip(), removed


INTERNAL_SENTENCE = [
    re.compile(r"（本小题仅入[^。]*?未入库）"),
    re.compile(r"（题干中[^。]*?未入库。）"),
    re.compile(r"（本题[^。]*?未入库；）"),
    re.compile(r"（来源：高考英语应用文范文合集.*?推定明示）"),
    re.compile(r"(?:(?<=[。；：\n])|^)(?:（\d+）)+[^。；\n]{0,50}?(?:本小问未入库|小问未入库|未刊，未入库|需作图未入库)(?:（见解析）)?。"),
]

def clean_internal_sentence(text, where):
    removed = []
    out = text
    for pat in INTERNAL_SENTENCE:
        def repl(m):
            removed.append(m.group(0))
            note(f"internal_sentence_{where}", m.group(0)[:120])
            return ""
        out = pat.sub(repl, out)
    return out.strip(), removed

KEYWORD_CAPTION = re.compile(r"<text\b[^>]*>[^<]*·[^<]*</text>")

def clean_figure(fig, where):
    if not fig:
        return fig
    # 关键词串图注：<text>匀强磁场 · 电阻 · 电源 · 圆环</text> 整段移除（图本身保留）
    def repl(m):
        inner = re.sub(r"<[^>]+>", "", m.group(0))
        # 只删纯关键词串（中文词+·分隔，无数字/等号/单位读数）
        vocab = {"匀强磁场","匀强电场","电阻","电源","导线","粒子","圆弧","线框","导轨","金属杆","极板","电容器","线圈","小球","弹簧","轨道","地面","细绳","轻绳","物块","传感器","磁铁","气球","滑雪","火箭","斜面","圆筒","棱镜","波源","玻璃管","水银","滑块","遮光条","桌面","圆环","油滴","金属板","恒星","地球","太阳","月球","探测器","圆弧轨道","活塞","橡皮塞","刻度管","着色液","振针","永久磁铁"}
        parts = [x.strip() for x in inner.strip().split("·")]
        if re.fullmatch(r"[\u4e00-\u9fff]{2,8}(?:\s*·\s*[\u4e00-\u9fff]{1,8}){2,}", inner.strip()) or (len(parts) >= 2 and all(x in vocab for x in parts)):
            note(f"keyword_caption_{where}", inner.strip())
            return ""
        return m.group(0)
    return KEYWORD_CAPTION.sub(repl, fig)

OCR_TAILS = [
    # (file, qid, old_tail_regex, replacement)
    ("papers-structured/2025-jiangsu-physics.json", "2025-jiangsu-physics-q05",
     r"\s*i i i i O O t O t O t t A B C D\s*$", ""),
    ("papers-structured/2026-zhejiang-physics.json", "2026-zhejiang-physics-q08",
     r"\s*θ θ 30° 30° 0 t 0 t A B θ θ 30° 30° 0 t 0 t C D\s*$", ""),
    ("papers-structured/2026-zhejiang-physics.json", "2026-zhejiang-physics-q10",
     r"水的密度为 1000 kg/m，忽略水的重力势能变化及其它散热。则（\s*3）\s*充电电路 甲 乙\s*$",
     "水的密度为 1000 kg/m³，忽略水的重力势能变化及其它散热。则（　）"),
    ("papers-structured/2026-zhejiang-physics.json", "2026-zhejiang-physics-q13",
     r"\s*则（） n En /eV ∞ 0 6 −0\.38 5 −0\.54 4 −0\.85 3 −1\.51 2 −3\.40 U d O θ L 灯 丝 U0 冷氢原子 1 −13\.6 甲 乙\s*$",
     "则（　）氢原子能级：n=∞ 时 E=0；n=6 时 −0.38 eV；n=5 时 −0.54 eV；n=4 时 −0.85 eV；n=3 时 −1.51 eV；n=2 时 −3.40 eV；n=1 时 −13.6 eV。"),
]
# 错配通用图：选项图缺失题的题干图与题干无关（通用电路/圆环），不显示错图
WRONG_FIGURE_QIDS = {"2026-zhejiang-physics-q08", "2025-henan-physics-q05"}

def process_paper(rel, data):
    changed = False
    paper = data.get("paper") or {}
    # province 年份重复：2027高考模拟（二）/2027年高考... -> 去年份前缀（标题由 year 拼）
    prov = paper.get("province") or ""
    year = paper.get("year")
    if year and prov.startswith(str(year)):
        rest = prov[len(str(year)):]
        if rest.startswith("年"):
            rest = rest[1:]
        # 只处理 rest 以高考/人教版等非地名开头者，避免误伤地名
        if rest and not rest[0].isdigit():
            note("province_year_dup", f"{rel} {prov} -> {rest}")
            paper["province"] = rest
            changed = True
    for q in data.get("questions", []):
        qid = q.get("id", "")
        internal = []
        # source dict -> name 字符串，原文存 internalSource（此前整套卷解码失败）
        if isinstance(q.get("source"), dict):
            src = q["source"]
            q["internalSource"] = src
            q["source"] = src.get("name", "")
            note("source_dict", f"{rel} {qid} -> {q['source'][:60]}")
            changed = True
        # 选项图缺失：补 matchExcluded（演练/匹配/作答排除，数据保留可查）
        opts = q.get("options") or []
        if any("选项图缺失" in (o or "") for o in opts):
            if not q.get("matchExcluded"):
                q["matchExcluded"] = True
                note("option_missing_matchExcluded_added", f"{rel} {qid}")
                changed = True
            else:
                note("option_missing_already_excluded", f"{rel} {qid}")
            if qid in WRONG_FIGURE_QIDS and q.get("figure"):
                internal.append("原题图为通用占位图与题干错配，已移除显示（线A 2026-12-16）")
                q["figure"] = ""
                if "figureSvg" in q:
                    q["figureSvg"] = ""
                note("wrong_generic_figure_removed", f"{rel} {qid}")
                changed = True
        # OCR 残字尾
        for frel, fqid, pat, repl in OCR_TAILS:
            if rel == frel and qid == fqid:
                new_stem, n = re.subn(pat, repl, q.get("stem") or "")
                if n:
                    note("ocr_tail_cleaned", f"{rel} {qid}: ...{(q.get('stem') or '')[-80:]}")
                    q["stem"] = new_stem
                    changed = True
                else:
                    note("ocr_tail_NOT_FOUND", f"{rel} {qid}")
        # 题干/选项/答案内部备注括号
        for field in ("stem", "answer"):
            if isinstance(q.get(field), str):
                new, removed = clean_internal_paren(q[field], field)
                new2, removed2 = clean_internal_sentence(new, field)
                new, removed = new2, removed + removed2
                if removed:
                    q[field] = new
                    internal.extend(removed)
                    changed = True
        if isinstance(q.get("options"), list):
            new_opts = []
            for o in q["options"]:
                if isinstance(o, str):
                    new, removed = clean_internal_paren(o, "options")
                    new_opts.append(new)
                    if removed:
                        internal.extend(removed)
                        changed = True
                else:
                    new_opts.append(o)
            q["options"] = new_opts
        # 关键词串图注
        for field in ("figure", "figureSvg"):
            if isinstance(q.get(field), str) and q[field]:
                new = clean_figure(q[field], field)
                if new != q[field]:
                    q[field] = new
                    changed = True
        if internal:
            prev = q.get("internalNote") or ""
            q["internalNote"] = (prev + "；" if prev else "") + "；".join(internal)
    return changed

def main():
    changed_files = []
    for base in BASES:
        for sub in ("mock-papers", "papers-structured"):
            d = os.path.join(base, sub)
            for f in sorted(os.listdir(d)):
                if not f.endswith(".json") or f == "index.json":
                    continue
                path = os.path.join(d, f)
                raw = open(path, encoding="utf-8").read()
                data = json.loads(raw)
                # 每份副本独立计数会翻倍：只在第一份（assets）计数，shared 只落盘
                if base != BASES[0]:
                    # 静默处理 shared（不计数）
                    saved_stats, saved_samples = dict(stats), {k: list(v) for k, v in samples.items()}
                    changed = process_paper(f"{sub}/{f}", data)
                    stats.clear(); stats.update(saved_stats)
                    samples.clear(); samples.update(saved_samples)
                else:
                    changed = process_paper(f"{sub}/{f}", data)
                if changed:
                    changed_files.append(os.path.relpath(path, ROOT))
                    if APPLY:
                        out = json.dumps(data, ensure_ascii=False, indent=1)
                        if raw.endswith("\n"):
                            out += "\n"
                        open(path, "w", encoding="utf-8").write(out)
    print("APPLY" if APPLY else "DRY-RUN")
    for k in sorted(stats):
        print(f"{k}: {stats[k]}")
        for s in samples[k][:8]:
            print("   ", s)
    print(f"changed_files(both copies): {len(changed_files)}")
    for f in changed_files[:40]:
        print("  ", f)

if __name__ == "__main__":
    main()
