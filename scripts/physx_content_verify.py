#!/usr/bin/env python3
"""Hard-indicator verification for the PhysX content audit."""

from __future__ import annotations

import hashlib
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SHARED = ROOT / "phys-app" / "shared"
IOS = ROOT / "phys-app" / "ios" / "PhysLab" / "Resources"
FILES = [
    "phys-data",
    "phys-examples",
    "phys-exam-analysis",
    "phys-diy",
    "phys-steps",
]
SKIP_KEYS = {"id", "bankId", "topicKey", "chapterId", "sceneKind", "figure"}


def strings(value, path="", key=None):
    if isinstance(value, str):
        if key not in SKIP_KEYS:
            yield path, value
    elif isinstance(value, list):
        for index, item in enumerate(value):
            yield from strings(item, f"{path}[{index}]")
    elif isinstance(value, dict):
        for child_key, item in value.items():
            yield from strings(item, f"{path}/{child_key}", child_key)


def main() -> int:
    errors: list[str] = []
    counts = Counter()
    documents = {}
    for name in FILES:
        shared_bytes = (SHARED / f"{name}.json").read_bytes()
        ios_bytes = (IOS / f"{name}.json").read_bytes()
        counts[f"{name}_bytes"] = len(shared_bytes)
        if shared_bytes != ios_bytes:
            errors.append(f"{name}: shared/iOS copies differ")
        documents[name] = json.loads(shared_bytes)

    examples_doc = documents["phys-examples"]
    examples = examples_doc["examples"]
    counts["examples"] = len(examples)
    counts["topics"] = len(examples_doc["topics"])
    counts["figures"] = sum(bool(example["figure"]) for example in examples)
    counts["unique_figures"] = len(
        {example["figure"] for example in examples if example["figure"]}
    )
    counts["original_examples"] = sum(
        example["source"].startswith("原创题") for example in examples
    )
    topic_counts = Counter(example["topicKey"] for example in examples)
    counts["topic_min"] = min(topic_counts.values())
    counts["topic_max"] = max(topic_counts.values())
    for topic in examples_doc["topics"]:
        if topic["count"] != topic_counts[topic["topicKey"]]:
            errors.append(f"topic count mismatch: {topic['topicKey']}")
    if len({example["id"] for example in examples}) != len(examples):
        errors.append("duplicate example id")
    if len({example["bankId"] for example in examples}) != len(examples):
        errors.append("duplicate example bankId")
    figure_hashes = Counter(
        hashlib.sha256(example["figure"].encode()).hexdigest()
        for example in examples
        if example["figure"]
    )
    counts["duplicate_figure_groups"] = sum(
        1 for value in figure_hashes.values() if value > 1
    )
    counts["duplicate_figure_copies"] = sum(
        value - 1 for value in figure_hashes.values() if value > 1
    )

    data = documents["phys-data"]
    counts["checkpoints"] = len(data["checkpoints"])
    counts["formulas"] = len(data["formulas"])
    counts["experiments"] = len(data["experiments"])
    counts["models"] = len(data["models"])
    formula_ids = {formula["id"] for formula in data["formulas"]}
    for checkpoint in data["checkpoints"]:
        for field in ("title", "core", "derivation", "pitfalls", "gaokao"):
            if not checkpoint[field].strip():
                errors.append(f"empty checkpoint {checkpoint['id']}.{field}")
        for formula_id in checkpoint["formulaIds"]:
            if formula_id not in formula_ids:
                errors.append(f"dangling formulaId {formula_id}")
    if len({checkpoint["title"] for checkpoint in data["checkpoints"]}) != 372:
        errors.append("checkpoint titles are not unique")
    if len({formula["name"] for formula in data["formulas"]}) != 158:
        errors.append("formula names are not unique")

    exam = documents["phys-exam-analysis"]
    counts["exam_entries"] = len(exam["entries"])
    exam_topic_counts = Counter(entry["topicKey"] for entry in exam["entries"])
    counts["exam_topic_min"] = min(exam_topic_counts.values())
    counts["exam_topic_max"] = max(exam_topic_counts.values())
    for entry in exam["entries"]:
        for field in ("question", "answer", "principle", "pitfall", "variant"):
            if not entry[field].strip():
                errors.append(f"empty exam entry {entry['id']}.{field}")

    forbidden = {
        "placeholder": r"图示见原卷|见原卷|TODO|待补|占位|图示缺失",
        "internal_wording": (
            r"小红书|夜雨聆风|DOC985|titleROC|本地试卷|公开网页|高考直通车|"
            r"解析版|教师版|学生卷|自理综|21世纪教育网|多练网|zizzs|dx13|"
            r"官方答案|官方参考答案|原答案|独立复算|独立求解|双验|figs·|"
            r"图按解析|参考答案自制|内部备注|内部话术"
        ),
        "score_decimal": r"(?<![0-9.])100\.000(?![0-9])|(?<![0-9.])3\.00000(?![0-9])",
        "vulgar_fraction": r"[½¼¾⅓⅔⅕⅖⅗⅘⅙⅛⅜⅝⅞]",
        "slash_fraction": r"/",
        "replacement_char": "\ufffd",
        "math_italic": r"[\U0001D400-\U0001D7FF]",
        "underscore_variable": r"[A-Za-z]_[A-Za-z0-9\u4e00-\u9fff]",
        "damaged_year": r"\d{4}·\d{4}⁻¹",
        "raw_json": r'\{"|"\w+"\s*:',
    }
    for name, document in documents.items():
        for path, text in strings(document):
            counts["visible_strings"] += 1
            counts["fraction_markers"] += text.count("⁄")
            for label, pattern in forbidden.items():
                if re.search(pattern, text):
                    counts[f"forbidden_{label}"] += 1
                    errors.append(f"{name}{path}: {label}: {text[:160]!r}")

    # Algebraic reciprocal notation should be gone.  Remaining negative
    # exponents must be scientific notation, unit products, dimensions,
    # or the exponent in 2ⁿ⁻¹.
    allowed_negative = re.compile(
        r"10⁻|m·s⁻|km·s⁻|rad·s⁻|r·s⁻|N·m⁻|V·m⁻|kg·m·s⁻|m²·s⁻|"
        r"J·K⁻|J·mol⁻|mol⁻¹|N·m²·|C²·N⁻|N·A⁻|V·A⁻|C·V⁻|N·C⁻|"
        r"J·kg⁻|g·cm⁻|Wb·s⁻|L·s⁻|A·s⁻|T·s⁻|km·h⁻|Ω·m⁻|mN·m⁻|"
        r"J·s⁻|s⁻¹|m⁻³|2ⁿ⁻¹|L·T⁻|M·L|M⁻¹·L⁻|M·T⁻|T⁻¹|T⁻²|T⁻³"
    )
    for name, document in documents.items():
        for path, text in strings(document):
            for match in re.finditer(r"⁻[¹²³⁴⁵⁶⁷⁸⁹⁰]+", text):
                context = text[max(0, match.start() - 28):match.end() + 18]
                if not allowed_negative.search(context):
                    counts["forbidden_algebraic_reciprocal"] += 1
                    errors.append(
                        f"{name}{path}: algebraic reciprocal: {context!r}"
                    )

    for key in sorted(counts):
        print(f"{key}={counts[key]}")
    print(f"errors={len(errors)}")
    for error in errors[:200]:
        print(f"ERROR {error}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
