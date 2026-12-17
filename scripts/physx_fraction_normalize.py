#!/usr/bin/env python3
"""Normalize PhysX user-visible fractions to the ⁄ marker.

The iOS renderer turns ``分子⁄分母`` into a true horizontal fraction.
This module is deliberately conservative around scientific notation and
unit negative exponents (for example m·s⁻¹), while converting reciprocal
notation that was previously used as a substitute for fractions.
"""

from __future__ import annotations

import re
from collections import Counter
from typing import Any

VULGAR = {
    "½": (1, 2),
    "¼": (1, 4),
    "¾": (3, 4),
    "⅓": (1, 3),
    "⅔": (2, 3),
    "⅕": (1, 5),
    "⅖": (2, 5),
    "⅗": (3, 5),
    "⅘": (4, 5),
    "⅙": (1, 6),
    "⅛": (1, 8),
    "⅜": (3, 8),
    "⅝": (5, 8),
    "⅞": (7, 8),
}

# Longest first.  These are units, not algebraic division.
UNIT_SLASH = [
    ("m/s²", "m·s⁻²"),
    ("cm/s", "cm·s⁻¹"),
    ("km/h", "km·h⁻¹"),
    ("g/cm³", "g·cm⁻³"),
    ("mN/m", "mN·m⁻¹"),
    ("J/kg", "J·kg⁻¹"),
    ("Wb/s", "Wb·s⁻¹"),
    ("N/m", "N·m⁻¹"),
    ("V/m", "V·m⁻¹"),
    ("L/s", "L·s⁻¹"),
    ("r/s", "r·s⁻¹"),
    ("m/s", "m·s⁻¹"),
]

UNIT_TOKENS = {
    "m", "s", "kg", "g", "N", "J", "W", "Pa", "Hz", "C", "V", "A",
    "Ω", "F", "T", "Wb", "H", "K", "mol", "rad", "r", "km", "cm",
    "mm", "L", "h", "M", "I", "eV",
}

# Keys whose values are identifiers or machine-facing enums.  Their text is
# not rendered as prose and must not be rewritten by notation rules.
SKIP_KEYS = {
    "id", "bankId", "topicKey", "chapterId", "sceneKind", "kind", "key",
    "figure", "source", "focusArea", "type", "categoryId", "experimentId",
    "formulaIds", "color", "icon", "asset", "file", "url", "dimension",
    "sceneDetail",
}

SUPERSCRIPT_DIGITS = "⁰¹²³⁴⁵⁶⁷⁸⁹"
SUBSCRIPT_CHARS = "₀₁₂₃₄₅₆₇₈₉ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ"


UNIT_PAIRS = {
    # denominator -> tokens that may precede it in a genuine unit product
    "s": {"m", "cm", "km", "rad", "r", "A", "T", "J", "Wb", "L"},
    "m": {"N", "V", "Ω", "A", "mN"},
    "kg": {"J", "m"},
    "K": {"J", "mol"},
    "mol": {"J"},
    "C": {"N", "m"},
    "A": {"V", "N"},
    "V": {"C"},
    "h": {"km"},
    "cm": {"g"},
}


def _is_unit_context(text: str, dot_index: int, denominator: str) -> bool:
    """Return True only for recognizable unit products.

    Many symbols are ambiguous (L length/litre, T period/tesla, g
    gravity/gram, m mass/metre).  A generic "both sides are unit symbols"
    test would wrongly preserve algebraic reciprocals such as L·g⁻¹ and
    4π²L·T⁻², so preservation is limited to known unit-product pairs.
    """
    allowed = UNIT_PAIRS.get(denominator)
    if not allowed:
        return False
    before = text[:dot_index]
    match = re.search(
        r"([A-Za-zΩ]+)(?:⁻?[⁰¹²³⁴⁵⁶⁷⁸⁹]+)?$", before
    )
    if not match or match.group(1) not in allowed:
        return False
    prefix = before[: match.start()]
    if not prefix:
        return True
    last = prefix[-1]
    return (
        last in "0123456789"
        or last in SUPERSCRIPT_DIGITS
        or last in " ·（(=＝≈<>＜＞≤≥：:，,；;、"
    )


def _matching_paren(text: str, start: int) -> int | None:
    pairs = {"（": "）", "(": ")"}
    opening = text[start]
    closing = pairs.get(opening)
    if closing is None:
        return None
    depth = 0
    for index in range(start, len(text)):
        char = text[index]
        if char == opening:
            depth += 1
        elif char == closing:
            depth -= 1
            if depth == 0:
                return index
    return None


def _convert_parenthesized_reciprocals(text: str, counts: Counter) -> str:
    """Convert A·（B）⁻¹ forms, including balanced nested parentheses."""
    result: list[str] = []
    index = 0
    while index < len(text):
        if (
            text[index] == "·"
            and index + 1 < len(text)
            and text[index + 1] in "（("
        ):
            close = _matching_paren(text, index + 1)
            if (
                close is not None
                and close + 2 < len(text)
                and text[close + 1] == "⁻"
                and text[close + 2] in "¹²³"
            ):
                inner = text[index + 2 : close]
                # A denominator that already contains a fraction marker
                # would create a nested fraction the renderer cannot
                # parse unambiguously; leave it for manual rewriting.
                if "⁄" not in inner:
                    exp = text[close + 2]
                    result.append("⁄")
                    result.append(text[index + 1 : close + 1])
                    if exp != "¹":
                        result.append(exp)
                    counts["negative_exponent_fraction"] += 1
                    index = close + 3
                    continue
        result.append(text[index])
        index += 1
    return "".join(result)


def _convert_token_reciprocals(text: str, counts: Counter) -> str:
    """Convert A·B⁻¹ / A·2B⁻² while preserving unit negative exponents."""
    token = (
        r"(?:Δ)?[A-Za-zα-ωΑ-ΩλμπωφθρσντγδεζηικξοπρστυφχψΩ]+"
        r"(?:[" + SUBSCRIPT_CHARS + r"]+|[0-9]+)?"
        r"(?:′|')?"
        r"(?:[额总线上下浮非洛合月地轴顶测乙甲])?"
    )
    pattern = re.compile(
        r"·((?:[0-9]+(?:\.[0-9]+)?)?" + token +
        r"|[0-9]+(?:\.[0-9]+)?)⁻([¹²³])"
    )

    def repl(match: re.Match[str]) -> str:
        denominator, exp = match.groups()
        if _is_unit_context(text, match.start(), denominator):
            counts["unit_negative_exponent_preserved"] += 1
            return match.group(0)
        counts["negative_exponent_fraction"] += 1
        # Coefficient denominators need parentheses so a following factor
        # is not swallowed into the denominator: U₀⁄（2r）q.
        if re.match(r"^[0-9]+(?:\.[0-9]+)?[A-Za-zα-ωΑ-ΩΔ]", denominator):
            if exp == "¹":
                return f"⁄（{denominator}）"
            return f"⁄（{denominator}{exp}）"
        if exp == "¹":
            return f"⁄{denominator}"
        return f"⁄{denominator}{exp}"

    return pattern.sub(repl, text)


def _convert_standalone_reciprocals(text: str, counts: Counter) -> str:
    """Convert a small set of unambiguous standalone reciprocals."""
    replacements = [
        (r"a-m⁻¹", "a-1⁄m"),
        (r"R-I⁻¹", "R-1⁄I"),
        (r"R-U⁻¹", "R-1⁄U"),
        (r"([=＝（(])（([^（）()]{1,40})）⁻¹", r"\g<1>1⁄（\g<2>）"),
        (r"([=＝（(])\(([^（）()]{1,40})\)⁻¹", r"\g<1>1⁄(\g<2>)"),
        (r"（√2）⁻¹\s*倍", "（1⁄√2）倍"),
        (r"\(√2\)⁻¹\s*倍", "(1⁄√2)倍"),
        (r"(?<![A-Za-z0-9·])m⁻¹(?=\s*成正比)", "1⁄m"),
    ]
    for pattern, replacement in replacements:
        text, n = re.subn(pattern, replacement, text)
        counts["standalone_reciprocal_fraction"] += n
    return text


def normalize_text(text: str, counts: Counter | None = None) -> str:
    if counts is None:
        counts = Counter()
    original = text

    # Damaged decimal reciprocals: ·0⁻¹.4 means ⁄0.4; ·19⁻¹.6 means ⁄19.6.
    text, n = re.subn(r"·([0-9]+)⁻¹\.([0-9]+)", r"⁄\g<1>.\g<2>", text)
    counts["damaged_decimal_reciprocal"] += n

    # A subscript written after the negative exponent belongs to the
    # denominator: B⁻¹₁ -> B₁⁻¹, R⁻¹总 -> R总⁻¹, P⁻¹额 -> P额⁻¹.
    text, n = re.subn(
        r"([A-Za-zα-ωΑ-Ω])⁻([¹²³])([" + SUBSCRIPT_CHARS + r"]+)",
        r"\g<1>\g<3>⁻\g<2>",
        text,
    )
    counts["subscript_after_exponent"] += n
    # Only known one-character physical subscripts may move before the
    # exponent; ordinary prose after a unit (m·s⁻¹恒定) must not move.
    text, n = re.subn(
        r"([A-Za-zα-ωΑ-Ω])⁻([¹²³])([额总线上下浮非洛合月地轴顶测乙甲])",
        r"\g<1>\g<3>⁻\g<2>",
        text,
    )
    counts["subscript_after_exponent"] += n

    # Vulgar fractions.  Parentheses prevent the renderer from expanding
    # the denominator into following factors.
    for char, (num, den) in VULGAR.items():
        n = text.count(char)
        if n:
            text = text.replace(char, f"({num}⁄{den})")
            counts["vulgar_fraction"] += n

    # Unit slashes before algebraic slashes.
    for old, new in UNIT_SLASH:
        n = text.count(old)
        if n:
            text = text.replace(old, new)
            counts["unit_slash"] += n

    # Non-fraction slash in camera hints and similar prose.
    text, n = re.subn(r"自转/自滑", "自转、自滑", text)
    counts["non_fraction_slash"] += n

    # Remaining slashes in user-visible prose are algebraic fractions.
    n = text.count("/")
    if n:
        text = text.replace("/", "⁄")
        counts["slash_fraction"] += n

    text = _convert_standalone_reciprocals(text, counts)
    text = _convert_parenthesized_reciprocals(text, counts)
    text = _convert_token_reciprocals(text, counts)

    # A second parenthesized pass catches nested forms exposed by the
    # token pass, e.g. A·（B·C⁻¹）⁻¹ after the inner conversion.
    text = _convert_parenthesized_reciprocals(text, counts)

    if text != original:
        counts["strings_changed"] += 1
    return text


def normalize_value(value: Any, counts: Counter, key: str | None = None) -> Any:
    if isinstance(value, str):
        if key in SKIP_KEYS:
            return value
        return normalize_text(value, counts)
    if isinstance(value, list):
        return [normalize_value(item, counts, key=None) for item in value]
    if isinstance(value, dict):
        return {
            k: normalize_value(v, counts, key=k)
            for k, v in value.items()
        }
    return value


def normalize_document(document: Any) -> tuple[Any, Counter]:
    counts: Counter = Counter()
    return normalize_value(document, counts), counts
