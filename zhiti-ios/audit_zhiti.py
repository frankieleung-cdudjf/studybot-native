#!/usr/bin/env python3
"""智题 2.1.0 审计：开关/主力分工/全屏横屏恢复/版本/模拟库，硬指标全过才出包。"""
import json, pathlib, sys
root = pathlib.Path(__file__).parent
src = {p.name: p.read_text() for p in (root / "ZhiTiBot").glob("*.swift")}
all_src = "\n".join(src.values())
checks = {
    "version 2.1.0": '"MARKETING_VERSION": "2.1.0"' in (root / "gen_pbxproj.py").read_text(),
    "mock-index in bundle list": "mock-index.json" in (root / "gen_pbxproj.py").read_text(),
    "platform switches": all(k in all_src for k in ["enabledSources", "setSource", "defaultSources"]),
    "bank switches": all(k in all_src for k in ["includeRealBank", "includeMockBank", "includeOffline"]),
    "type switches": all(k in all_src for k in ["showImages", "showFiles", "showVideos", "seniorOnly"]),
    "xhs douyin image-file only": "imageFileOnly" in all_src and "图片帖子" in all_src,
    "video only bili": 'it.isVideo' in all_src and 'source == "B站" && kind == "视频讲解"' in all_src,
    "fullscreen cover": "fullScreenCover" in all_src and "exitFullscreen" in all_src,
    "orientation restore portrait": all_src.count("OrientationLock.apply(.portrait)") >= 3,
    "junior filter": "isJuniorContent" in all_src,
    "title clean": "cleanDisplayTitle" in all_src,
    "json page blocked": "blockedDataPage" in all_src,
    "cover referer": "CoverImage" in all_src and "Referer" in all_src,
    "no paid bypass words": "绕过付费" not in all_src,
}
mock = json.loads((root / "ZhiTiBot/Resources/mock-index.json").read_text())
checks["mock papers >=1600"] = len(mock) >= 1600
checks["mock five subjects"] = {r["subject"] for r in mock} == {"数学", "英语", "物理", "化学", "生物"}
for name, ok in checks.items():
    print(("PASS " if ok else "FAIL ") + name)
print(f"mock={len(mock)}")
sys.exit(0 if all(checks.values()) else 1)
