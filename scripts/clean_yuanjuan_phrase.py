#!/usr/bin/env python3
"""「见原卷」文案清零 + 图随题走（2026-12-13 Victoria 追加）。

口径:
- 题干/选项/答案/解析/answerNote/papers-index note 中
  「见原卷/原卷图/见原图/图见原卷」类文案全部清除；
  括号内转述的图/表数据保留（改题头为「图示数据：/表数据：」），不丢数据。
- 有 figure 的题: 图随题走（双端匹配/预览/PDF 已渲染 figure），只清文案。
- 无 figure 且已登记 unable 的题: 写入 figureNote 缺图说明（双端+PDF 显示），
  原因取 figure-packs/*-unable.json，不再让学生翻套卷找图。
- 无 figure 未登记的非英语题: 按题干数据重绘 SVG（yuanjuan_redraws.py），
  无法忠实重绘的登记 unable + figureNote。
- 英语「见原卷短文」: 短文未收录，写入 figureNote 缺短文说明，保留短文标题/概要。

用法:
  python3 scripts/clean_yuanjuan_phrase.py            # 全库清理+补图+三镜像同步
  python3 scripts/clean_yuanjuan_phrase.py --gate [files...]
      # 入库闸门: 任一题字段含「见原卷」类文案 -> 退出码 1 拦截；
      # 无文件参数时扫三镜像全部数据 JSON。
"""
import json, glob, re, sys, os, collections

ROOT = os.path.join(os.path.dirname(__file__), '..')
TREES = ['shared-data', 'android/app/src/main/assets', 'ios/StudyBot/Resources']
PHRASE = re.compile(r'见原卷|原卷图(?![片面])|见原图')
sys.path.insert(0, os.path.dirname(__file__))
try:
    from yuanjuan_redraws import REDRAWS, NEW_UNABLE
except ImportError:
    REDRAWS, NEW_UNABLE = {}, {}

fallback_samples = []

def clean_text(s):
    if not isinstance(s, str) or not PHRASE.search(s):
        return s
    orig = s
    # 1) 括号内转述数据保留，只换题头
    s = s.replace('（程序框图见原卷：', '（程序框图：')
    s = re.sub(r'（([^（）]{0,20}?)见原卷表：',
               lambda m: '（%s：' % m.group(1) if m.group(1).endswith('数据')
               else '（%s数据：' % (m.group(1) or '表'), s)
    s = re.sub(r'（([^（）]{0,20}?)(?:见原卷图|图见原卷图?|见原卷)：',
               lambda m: '（%s：' % m.group(1) if m.group(1).endswith('数据')
               else '（%s数据：' % (m.group(1) or '图示'), s)
    s = re.sub(r'（([^（）]{0,20}?)表见原卷：', r'（\1表数据：', s)
    s = re.sub(r'见原卷图\s*\d+：', '图示数据：', s)
    s = re.sub(r'见原卷图([A-D])$', r'图\1（见题图）', s)
    # 英语短文标题/概要保留
    s = re.sub(r'见原卷(完形短文|语法填空短文|第二节短文|短文)([A-D]?)：', r'\1\2：', s)
    # 括号内分号后有数据: （见原卷图；各组频率…）->（图示数据：各组频率…）
    s = re.sub(r'（[^（）]*?(?:见原卷图?|图见原卷图?)；', '（图示数据：', s)
    # 2) 括号内逗号后有数据: （见原卷图，CO2电子式正确）->（CO2电子式正确）
    s = re.sub(r'（[^（）]*?(?:见原卷图?|图见原卷图?|见原图)，([^（）]+)）', r'（\1）', s)
    #    括号内逗号前有内容: （多选，见原卷图）->（多选）
    s = re.sub(r'（([^（）]+)，(?:见原卷图?|图见原卷图?|见原图)）', r'（\1）', s)
    # 3) 纯指向括号整体删除: （见原卷图）（装置图见原卷A）（见原卷短文）等
    s = re.sub(r'（[^（）]{0,26}?(?:见原卷图?|图见原卷图?|原卷图|见原图)[^（）]{0,14}?）', '', s)
    # 4) 非括号指向语改写
    repl = [
        ('图题题干后标注“见原卷图”。', ''),
        ('图示见原卷图', '图示已转述'),
        ('见原卷图，未转录', '图示未转录'),
        ('见原卷图：', '如下：'), ('见原卷图（', '如下（'),
        ('据原卷图', '据题图'), ('加见原卷短文转录', '加短文标题转录'),
        ('取得原卷图后', '取得题图后'), ('按原卷图人工', '按题图人工'),
        ('图见原卷数据文字转述：', '图示数据：'),
        ('并标注见原卷图', '并已转述'), ('标注“见原卷图”', '标注题图'),
        ('题图见原卷图', '题图已转述'), ('含原卷图', '含题图'),
        ('按原卷图', '按题图'), ('以原卷图为准', '以题图为准'),
        ('为原卷图、', '为题图、'), ('渲染原卷图', '渲染题图'),
        ('见原卷表（', '如下表（'), ('图见原卷：', '图示数据：'),
        ('结构见原卷图', '结构如下图'), ('曲线见原卷图', '曲线如下图'),
        ('流程见原卷图', '流程如下图'), ('变化见原卷图', '变化如下图'),
        ('关系见原卷图', '关系如下图'), ('图象见原卷图', '图象如下图'),
        ('图像见原卷图', '图像如下图'),
        ('公式与图示见原卷', '公式与图示已转述'),
        ('短文见原卷', '短文未收录'),
        ('示意图见原卷', '示意图如下'),
        ('见原卷流程图', '的流程图如下'),
        ('如原卷图所示', '如图所示'),
        ('原卷图所示', '图所示'),
        ('按原卷图装置', '按下图装置'),
        ('详见原卷答案', '详见解析'),
        ('见原卷答案', '见解析'),
        ('原卷图未刊', '图未刊'),
        ('已按原卷图更正', '已更正'),
        ('按原卷图更正', '更正'),
        ('原卷图依赖', '题图依赖'),
        ('依赖原卷图', '依赖题图'),
        ('为原卷图中', '为图中'),
        ('见原卷图', ''), ('图见原卷', ''), ('原卷图', '题图'),
        ('见原卷', ''), ('见原图', ''),
    ]
    for a, b in repl:
        if a in s:
            if a in ('见原卷图', '图见原卷', '原卷图', '见原卷', '见原图') and len(fallback_samples) < 40:
                i = s.find(a)
                fallback_samples.append(s[max(0, i - 30):i + 30])
            s = s.replace(a, b)
    s = s.replace('。。', '。').replace('，，', '，').replace('（ ）（', '（ ）（')
    s = re.sub(r'[ \t]+([，。；）])', r'\1', s)
    return s

def unable_map():
    ids = {}
    for f in glob.glob(os.path.join(ROOT, 'shared-data/figure-packs/*-unable.json')):
        for item in json.load(open(f)):
            ids[item['id']] = item.get('reason', '')
    return ids

def clean_question(q, unable, stats):
    had_phrase = any(PHRASE.search(str(q.get(k, ''))) for k in
                     ('stem', 'analysis', 'answer')) or \
        any(PHRASE.search(o) for o in (q.get('options') or []))
    for k in ('stem', 'analysis', 'answer', 'source'):
        if isinstance(q.get(k), str):
            new = clean_text(q[k])
            if new != q[k]:
                stats['fields_cleaned'] += 1
                q[k] = new
    if q.get('options'):
        new_opts = []
        for o in q['options']:
            no = clean_text(o)
            if no != o:
                stats['fields_cleaned'] += 1
            # 选项只剩字母（原为纯选项图）: 明示选项图缺失，不留空选项
            m = re.match(r'^([A-D])[.．]\s*$', no.strip())
            if m:
                no = '%s. 图%s（选项图缺失）' % (m.group(1), m.group(1))
                stats['empty_option_fixed'] += 1
            new_opts.append(no)
        q['options'] = new_opts
    # figureSvg 别名字段归一: 双端只渲染 figure, 5 题只有 figureSvg 图不随题
    if q.get('figureSvg') and not q.get('figure'):
        q['figure'] = q['figureSvg']
        stats['figureSvg_normalized'] += 1
    # 补图: 题干数据完整者重绘
    if q['id'] in REDRAWS and not q.get('figure'):
        q['figure'] = REDRAWS[q['id']]
        stats['redrawn'] += 1
    # 缺图/缺短文说明随题走
    if q.get('subject') == '英语' and had_phrase:
        # 英语见原卷均为短文/图表依赖（扫描核实 813 题，短文未收录）
        if not q.get('figureNote'):
            q['figureNote'] = '缺材料说明：本题依赖的阅读/完形短文（或图表）未完整收录，题干仅保留设问与标题/概要，暂无法独立作答。'
            stats['english_note'] += 1
    elif not q.get('figure') and q['id'] in unable:
        note = '缺图说明：' + clean_text(unable[q['id']]).replace('原图', '题图') \
            + '。本题暂无配图，请结合题干文字作答。'
        if q.get('figureNote') != note:
            q['figureNote'] = note
            stats['figure_note'] += 1
    if had_phrase:
        stats['phrase_q'] += 1
        if q.get('figure'):
            stats['phrase_q_hasfig'] += 1

def process_file(path, unable, stats, write=True, count=True):
    if not count:
        stats = collections.Counter()
    raw = open(path, encoding='utf-8').read()
    if not PHRASE.search(raw) and not any(i in raw for i in REDRAWS) \
            and '"figureNote"' in raw:
        pass  # 仍需给 unable 题补 figureNote，走全量处理
    d = json.loads(raw)
    before = json.dumps(d, ensure_ascii=False, sort_keys=True)
    if isinstance(d, dict):
        if isinstance(d.get('answerNote'), str):
            new = clean_text(d['answerNote'])
            if new != d['answerNote']:
                stats['answerNote_cleaned'] += 1
                d['answerNote'] = new
        for q in d.get('questions', []) or []:
            if isinstance(q, dict) and 'id' in q:
                clean_question(q, unable, stats)
        # papers-index 等条目 note
        for key in ('papers', 'entries', 'items'):
            for e in d.get(key, []) or []:
                if isinstance(e, dict) and isinstance(e.get('note'), str):
                    e['note'] = clean_text(e['note'])
        if isinstance(d.get('note'), str):
            d['note'] = clean_text(d['note'])
    elif isinstance(d, list):
        for q in d:
            if isinstance(q, dict) and 'id' in q and 'stem' in q:
                clean_question(q, unable, stats)
            elif isinstance(q, dict) and isinstance(q.get('note'), str):
                q['note'] = clean_text(q['note'])
            elif isinstance(q, dict) and isinstance(q.get('reason'), str):
                q['reason'] = clean_text(q['reason'])
    after = json.dumps(d, ensure_ascii=False, sort_keys=True)
    if write and after != before:
        out = json.dumps(d, ensure_ascii=False, indent=1)
        if raw.endswith('\n'):
            out += '\n'
        open(path, 'w', encoding='utf-8').write(out)
        stats['files_changed'] += 1
    return d

def clean_index(path, stats):
    raw = open(path, encoding='utf-8').read()
    if not PHRASE.search(raw):
        return
    d = json.loads(raw)
    def walk(x):
        if isinstance(x, str):
            return clean_text(x)
        if isinstance(x, list):
            return [walk(i) for i in x]
        if isinstance(x, dict):
            return {k: walk(v) for k, v in x.items()}
        return x
    d = walk(d)
    out = json.dumps(d, ensure_ascii=False, indent=1)
    if raw.endswith('\n'):
        out += '\n'
    open(path, 'w', encoding='utf-8').write(out)
    stats['index_files_cleaned'] += 1

def register_new_unable():
    """无法忠实重绘者登记进 figure-packs/*-unable.json（按科目文件）。"""
    added = 0
    by_file = collections.defaultdict(list)
    for qid, (subj_file, reason) in NEW_UNABLE.items():
        by_file[subj_file].append({'id': qid, 'reason': reason})
    for fname, items in by_file.items():
        path = os.path.join(ROOT, 'shared-data/figure-packs', fname)
        cur = json.load(open(path)) if os.path.exists(path) else []
        have = {x['id'] for x in cur}
        for it in items:
            if it['id'] not in have:
                cur.append(it)
                added += 1
        cur.sort(key=lambda x: x['id'])
        open(path, 'w', encoding='utf-8').write(
            json.dumps(cur, ensure_ascii=False, indent=1) + '\n')
    return added

def main():
    added = register_new_unable()
    unable = unable_map()
    stats = collections.Counter()
    stats['new_unable_registered'] = added
    for tree in TREES:
        for sub in ('mock-papers', 'papers-structured', 'questions'):
            for f in sorted(glob.glob(os.path.join(ROOT, tree, sub, '*.json'))):
                if os.path.basename(f) == 'index.json':
                    clean_index(f, stats if tree == 'shared-data'
                                else collections.Counter())
                    continue
                process_file(f, unable, stats, count=(tree == 'shared-data'))
        for name in ('papers-index.json',):
            p = os.path.join(ROOT, tree, name)
            if os.path.exists(p):
                # papers-index 结构可能是 list
                raw = open(p, encoding='utf-8').read()
                d = json.loads(raw)
                items = d if isinstance(d, list) else d.get('papers', [])
                changed = False
                for e in items:
                    if isinstance(e, dict) and isinstance(e.get('note'), str) \
                            and PHRASE.search(e['note']):
                        e['note'] = clean_text(e['note'])
                        changed = True
                        stats['index_note_cleaned'] += 1 if tree == 'shared-data' else 0
                if changed:
                    out = json.dumps(d, ensure_ascii=False, indent=1)
                    if raw.endswith('\n'):
                        out += '\n'
                    open(p, 'w', encoding='utf-8').write(out)
                    stats['files_changed'] += 1
    # figure-packs unable 原因文案清零（shared 独有）
    for f in glob.glob(os.path.join(ROOT, 'shared-data/figure-packs/*-unable.json')):
        process_file(f, unable, stats)
    print(dict(stats))
    print('fallback samples:')
    for s in fallback_samples:
        print(' ', repr(s))

def gate(paths):
    bad = []
    if not paths:
        for tree in TREES:
            paths += glob.glob(os.path.join(ROOT, tree, '**', '*.json'), recursive=True)
    for f in paths:
        try:
            raw = open(f, encoding='utf-8').read()
        except Exception:
            continue
        for m in PHRASE.finditer(raw):
            bad.append((f, raw[max(0, m.start() - 20):m.start() + 20]))
            if len(bad) > 20:
                break
    if bad:
        print('闸门拦截: %d 处「见原卷」类文案（图必须随题走，补 figure 或登记 unable+figureNote）' % len(bad))
        for f, ctx in bad[:20]:
            print(' ', f, repr(ctx))
        return 1
    print('闸门通过: 0 处「见原卷」类文案')
    return 0

if __name__ == '__main__':
    if '--gate' in sys.argv:
        sys.exit(gate([a for a in sys.argv[1:] if a != '--gate']))
    main()
