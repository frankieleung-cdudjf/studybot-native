#!/usr/bin/env python3
"""试卷预览可用性审计（只读 shared-data，不改任何数据）。

背景：真机点「在线预览」显示「该试卷没有在线地址」——papers-index 中大量
模拟卷条目没有直链 url，但其题级结构化数据已随包内置。修复后预览分三类：
  structured : 有结构化题级数据 -> 本地整卷预览（题目/答案分离切换）
  url_only   : 无结构化但有在线直链 -> 在线预览原卷
  neither    : 两者皆无 -> 明确中文提示 + 来源页引导（不假装能预览）

条目 -> 结构化套卷的映射规则（与 iOS Stores.swift / Android Repository.kt
的运行时映射逐条一致，改一处须同步三处）：
  1. 真题：papers-structured/index.json 的 paperIndexIds
  2. 模拟卷：条目 id 去掉 -paper/-answer 后缀 == mock-papers/index.json 的 id
  3. 模拟卷：条目 filename 与 mock 索引 paperFile/answerFile.filename 唯一精确匹配
  4. 模拟卷：条目 sourceUrl 与 mock 索引 paperFile/answerFile.sourceUrl 唯一精确匹配
仅当结构化文件存在且 questions 非空才算 structured。

用法：python3 scripts/preview_audit.py [--json]
"""
import collections
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def load(rel):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def structured_ids(subdir, entries, file_key):
    ids = set()
    for e in entries:
        f = e.get(file_key)
        if not f:
            continue
        p = ROOT / "shared-data" / subdir / f
        if p.exists():
            data = json.loads(p.read_text(encoding="utf-8"))
            if data.get("questions"):
                ids.add(e["id"])
    return ids


def build_mapping(papers, real_index, mock_index, real_avail, mock_avail):
    mapping = {}
    how = collections.Counter()
    for e in real_index:
        if e["id"] in real_avail:
            for pid in e.get("paperIndexIds") or []:
                mapping[pid] = e["id"]
                how["real-paperIndexIds"] += 1
    by_filename = collections.defaultdict(set)
    by_source = collections.defaultdict(set)
    for e in mock_index:
        if e["id"] not in mock_avail:
            continue
        for key in ("paperFile", "answerFile"):
            pf = e.get(key) or {}
            if pf.get("filename"):
                by_filename[pf["filename"]].add(e["id"])
            if pf.get("sourceUrl"):
                by_source[pf["sourceUrl"]].add(e["id"])
    for e in papers:
        if e["id"] in mapping or e.get("examType") != "mock":
            continue
        cand = re.sub(r"-(paper|answer)$", "", e["id"])
        if cand in mock_avail:
            mapping[e["id"]] = cand
            how["mock-id-strip"] += 1
        elif len(by_filename.get(e["filename"], ())) == 1:
            mapping[e["id"]] = next(iter(by_filename[e["filename"]]))
            how["mock-filename-unique"] += 1
        elif e.get("sourceUrl") and len(by_source.get(e["sourceUrl"], ())) == 1:
            mapping[e["id"]] = next(iter(by_source[e["sourceUrl"]]))
            how["mock-sourceUrl-unique"] += 1
    return mapping, how


def main():
    papers = load("shared-data/papers-index.json")
    real_index = load("shared-data/papers-structured/index.json")["papers"]
    mock_index = load("shared-data/mock-papers/index.json")["papers"]
    real_avail = structured_ids("papers-structured", real_index, "file")
    mock_avail = structured_ids("mock-papers", mock_index, "structuredFile")
    mapping, how = build_mapping(papers, real_index, mock_index, real_avail, mock_avail)

    def cls(e):
        if e["id"] in mapping:
            return "structured"
        return "url_only" if e.get("url") else "neither"

    groups = [
        ("全部条目", papers),
        ("真题", [e for e in papers if e.get("examType") != "mock"]),
        ("真题-试卷", [e for e in papers if e.get("examType") != "mock" and e["kind"] == "paper"]),
        ("真题-答案", [e for e in papers if e.get("examType") != "mock" and e["kind"] == "answer"]),
        ("模拟卷", [e for e in papers if e.get("examType") == "mock"]),
        ("模拟卷-试卷", [e for e in papers if e.get("examType") == "mock" and e["kind"] == "paper"]),
        ("模拟卷-答案", [e for e in papers if e.get("examType") == "mock" and e["kind"] == "answer"]),
    ]
    result = {"mappingHow": dict(how), "groups": {}, "neither": []}
    for label, sub in groups:
        c = collections.Counter(cls(e) for e in sub)
        before = sum(1 for e in sub if e.get("url"))  # 修复前：仅有直链才能在线预览
        after = len(sub) - c["neither"]
        result["groups"][label] = {
            "total": len(sub), "structured": c["structured"],
            "urlOnly": c["url_only"], "neither": c["neither"],
            "usableBefore": before, "usableAfter": after,
        }
        print(f"{label}: 共{len(sub)} 有结构化{c['structured']} 仅在线地址{c['url_only']} "
              f"两者皆无{c['neither']} | 可用率 {before}/{len(sub)}"
              f"({before / len(sub) * 100:.2f}%) -> {after}/{len(sub)}"
              f"({after / len(sub) * 100:.2f}%)")
    print("映射来源:", dict(how))
    reached = set(mapping.values())
    print(f"结构化套卷可达: 真题 {len(real_avail & reached)}/{len(real_avail)} "
          f"模拟卷 {len(mock_avail & reached)}/{len(mock_avail)}"
          f"（未被搜索条目引用的模拟结构化套 {len(mock_avail - reached)} 套，"
          "仍可经考点匹配/演练到达）")
    for e in papers:
        if cls(e) == "neither":
            result["neither"].append(
                {"id": e["id"], "filename": e["filename"], "sourceUrl": e.get("sourceUrl")})
            print(f"两者皆无: {e['id']} {e['filename']} 来源页={e.get('sourceUrl')}")
    if "--json" in sys.argv:
        print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
