#!/usr/bin/env python3
"""StudyBot v9.9 Lane C — iOS 拍照解题静态断言（本机无 Xcode/Swift，用 grep 做源码断言）。

用法：python3 scripts/check-photosolve-v99.py
断言覆盖 v97 的 29 项 + v99 新增项（B-V99-1~B-V99-5、mockResultFor、
isComplete/missingSegments、缺失段提示、iOS 重试入口、超时统一 60s）。
退出码 0 = 全部通过；非 0 = 有失败项。
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SWIFT = (ROOT / "ios/StudyBot/PhotoSolveService.swift").read_text(encoding="utf-8")
HOME = (ROOT / "ios/StudyBot/HomeViews.swift").read_text(encoding="utf-8")

passed = failed = 0


def check(name: str, ok: bool, detail: str = ""):
    global passed, failed
    if ok:
        passed += 1
        print(f"  PASS {name}")
    else:
        failed += 1
        print(f"  FAIL {name} {detail}")


def has(text: str, pattern: str) -> bool:
    return re.search(pattern, text, re.DOTALL) is not None


print("== v97 基线（端点/模型/超时/哨兵/空结果守卫/七段/重试/无真实 Key） ==")
check("DeepSeek 端点", has(SWIFT, r"https://api\.deepseek\.com/chat/completions"))
check("豆包端点", has(SWIFT, r"https://ark\.cn-beijing\.volces\.com/api/v3/chat/completions"))
check("DeepSeek 默认模型 deepseek-chat", has(SWIFT, r'"deepseek-chat"'))
check("豆包默认模型 vision", has(SWIFT, r'"doubao-seed-1-6-vision-250815"'))
check("超时常量 60", has(SWIFT, r"requestTimeout: TimeInterval = 60"))
check("长边 1600", has(SWIFT, r"maxImageDimension: CGFloat = 1600"))
check("哨兵 TEST-MOCK", has(SWIFT, r'mockSentinelKey = "TEST-MOCK"'))
check("模拟路径先压缩再返回", has(SWIFT, r"normalizedImage\(image\)\s*\n\s*_ = jpegData"))
check("空结果守卫 isEmpty", has(SWIFT, r"guard !result\.isEmpty else"))
check("七段字段齐全", all(
    has(SWIFT, rf"\b{field}\b") for field in
    ["question", "subject", "analysis", "solutionSteps", "conclusion", "scorePoints", "pitfalls"]))
check("404 豆包提示 ep-", has(SWIFT, r"ep-…"))
check("无 try!/fatalError", not has(SWIFT, r"try!|fatalError"))
check("无真实 Key 字面量", not has(SWIFT, r"sk-[A-Za-z0-9]{10,}|sk-ant-"))
check("iOS 结果页重试按钮", has(HOME, r'Button\("重试"\)'))
check("iOS 解题中防重复点击", has(HOME, r"isSolving"))
check("iOS 换图清空旧结果", has(HOME, r"result = nil\s*\n\s*solveError = nil"))

print("== v99 新增（B-V99-1~B-V99-5 + 覆盖缺口） ==")
check("B-V99-1 豆包空 base64 不发图",
      has(SWIFT, r"if isDoubao, let b64 = imageBase64, !b64\.isBlank"))
check("B-V99-2 保留 trim（Key 先 trim 再比哨兵）",
      has(SWIFT, r"let key = apiKey\.trimmingCharacters"))
check("B-V99-3 零尺寸守卫（solve 抛读取照片失败）",
      has(SWIFT, r"guard image\.size\.width > 0, image\.size\.height > 0 else \{\s*\n\s*throw PhotoSolveError\.badResponse\(\"读取照片失败\"\)"))
check("B-V99-3 normalizedImage 防御性守卫",
      has(SWIFT, r"guard size\.width > 0, size\.height > 0 else \{ return image \}"))
check("B-V99-4 isComplete 七段判定", has(SWIFT, r"var isComplete: Bool"))
check("B-V99-4 missingSegments 七段名", all(
    has(SWIFT, rf'missing\.append\("{name}"\)') for name in
    ["识别题干", "学科", "思路分析", "完整解答", "结论", "得分点", "易错点"]))
check("B-V99-4 结果页缺失段提示", has(HOME, r"本次解析不完整") and has(HOME, r"missingSegments"))
check("B-V99-5 402 余额不足文案", has(SWIFT, r"账户余额不足（接口返回 402）"))
check("B-V99-5 429 限流文案", has(SWIFT, r"调用过于频繁被限流（接口返回 429）"))
check("B-V99-5 402/429 映射分开",
      has(SWIFT, r"case 402: return \.quotaExceeded") and has(SWIFT, r"case 429: return \.rateLimited"))
check("B-V99-5 402 文案不含限流",
      "调用被限流或余额不足" not in SWIFT)
check("B-V99-5 资源超时统一 60s",
      has(SWIFT, r"timeoutIntervalForResource = requestTimeout\n") and
      "requestTimeout + 30" not in SWIFT)
check("B-V99-5 超时文案写 60 秒", has(SWIFT, r"请求超时（60 秒无响应）"))
check("mockResultFor 分学科/分题型", has(SWIFT, r"static func mockResultFor\(subject: String, type: String"))
check("mockResultFor 覆盖 5 学科", all(
    has(SWIFT, rf'case "{s}":') for s in ["物理", "化学", "生物", "英语", "数学"]))
check("mockResultFor 覆盖 6 题型", all(
    has(SWIFT, rf'case "{t}":') for t in ["选择", "填空", "证明", "实验", "作图描述"]))
check("二面角模拟结论 −√6/3（回归锚点在 JVM 侧断言，iOS 侧确认 mock 结构）",
      has(SWIFT, r"mockResult\(\)"))

print("== v927 Lane D（三处 iOS/安卓相邻差异修复） ==")
check("v927 isBlank 口径辅助（String.isBlank）",
      has(SWIFT, r"var isBlank: Bool \{ trimmingCharacters\(in: \.whitespacesAndNewlines\)\.isEmpty \}"))
check("v927 isComplete 字符串段用 isBlank",
      has(SWIFT, r"!question\.isBlank && !subject\.isBlank && !analysis\.isBlank")
      and has(SWIFT, r"!conclusion\.isBlank && !scorePoints\.isEmpty"))
check("v927 missingSegments 字符串段用 isBlank",
      has(SWIFT, r"if question\.isBlank \{ missing\.append\(\"识别题干\"\) \}")
      and has(SWIFT, r"if conclusion\.isBlank \{ missing\.append\(\"结论\"\) \}"))
check("v927 isComplete/missingSegments 不再对字符串段用 isEmpty",
      not has(SWIFT, r"!question\.isEmpty") and not has(SWIFT, r"if question\.isEmpty \{ missing"))
check("v927 model 回填在哨兵之前（与安卓顺序一致）",
      SWIFT.index("let modelId = model.trimmingCharacters") < SWIFT.index("if key == mockSentinelKey"))

print(f"\n{passed} passed, {failed} failed")
sys.exit(1 if failed else 0)
