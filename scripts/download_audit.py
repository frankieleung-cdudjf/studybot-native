#!/usr/bin/env python3
"""题库下载入口审计：每条 papers-index 条目必须有下载路径。

路径三类（与双端 UI 一致）：
  local_pdf : 有结构化题级数据 -> 本地生成题目卷/答案卷 PDF 下载分享（不依赖直链）
  direct    : 无结构化但有 url 直链 -> 下载原卷
  source    : 两者皆无 -> 打开来源页（sourceUrl）；无来源页才算缺失
缺失 > 0 退出码 1。用法：python3 scripts/download_audit.py [--gate]
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import preview_audit as pa


def main():
    papers = pa.load("shared-data/papers-index.json")
    real_index = pa.load("shared-data/papers-structured/index.json")["papers"]
    mock_index = pa.load("shared-data/mock-papers/index.json")["papers"]
    real_avail = pa.structured_ids("papers-structured", real_index, "file")
    mock_avail = pa.structured_ids("mock-papers", mock_index, "structuredFile")
    mapping, _ = pa.build_mapping(papers, real_index, mock_index, real_avail, mock_avail)

    local = direct = source = 0
    missing = []
    for e in papers:
        if e["id"] in mapping:
            local += 1
        elif e.get("url"):
            direct += 1
        elif e.get("sourceUrl"):
            source += 1
            print(f"仅来源页: {e['id']} {e.get('filename','')} {e['sourceUrl']}")
        else:
            missing.append(e["id"])
    print(f"全部条目 {len(papers)}：本地生成PDF {local} / 直链下载 {direct} / 仅来源页 {source} / 无下载路径 {len(missing)}")
    for m in missing:
        print("缺失:", m)
    if "--gate" in sys.argv and missing:
        sys.exit(1)


if __name__ == "__main__":
    main()
