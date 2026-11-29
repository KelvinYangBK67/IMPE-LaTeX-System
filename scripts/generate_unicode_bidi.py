#!/usr/bin/env python3
"""Generate IMPE's XeTeX bidi-class data from Unicode 18.0.0 UCD."""

from __future__ import annotations

import argparse
import re
import sys
import urllib.request
from pathlib import Path

VERSION = "18.0.0"
SOURCE_URL = (
    "https://www.unicode.org/Public/18.0.0/ucd/extracted/"
    "DerivedBidiClass.txt"
)
ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "scripts" / "data" / "DerivedBidiClass-18.0.0.txt"
BLOCKS_FILE = ROOT / "catalog" / "fonts" / "impe-unicode-blocks.generated.tex"
OUTPUT_FILE = ROOT / "catalog" / "fonts" / "impe-unicode-bidi.generated.tex"

CLASS_MAP = {
    "L": "L", "R": "R", "AL": "AL", "EN": "EN", "ES": "ES",
    "ET": "ET", "AN": "AN", "CS": "CS", "NSM": "NSM", "BN": "BN",
    "B": "B", "S": "S", "WS": "WS", "ON": "ON", "LRO": "LRO",
    "RLO": "RLO", "LRE": "LRE", "RLE": "RLE", "PDF": "PDF",
    "LRI": "LRI", "RLI": "RLI", "FSI": "FSI", "PDI": "PDI",
    "Left_To_Right": "L", "Right_To_Left": "R",
    "Arabic_Letter": "AL", "European_Number": "EN",
    "European_Separator": "ES", "European_Terminator": "ET",
    "Arabic_Number": "AN", "Common_Separator": "CS",
    "Nonspacing_Mark": "NSM", "Boundary_Neutral": "BN",
    "Paragraph_Separator": "B", "Segment_Separator": "S",
    "White_Space": "WS", "Other_Neutral": "ON",
    "Left_To_Right_Embedding": "LRE", "Left_To_Right_Override": "LRO",
    "Right_To_Left_Embedding": "RLE", "Right_To_Left_Override": "RLO",
    "Pop_Directional_Format": "PDF", "Left_To_Right_Isolate": "LRI",
    "Right_To_Left_Isolate": "RLI", "First_Strong_Isolate": "FSI",
    "Pop_Directional_Isolate": "PDI",
}
CLASSES = tuple(sorted(set(CLASS_MAP.values())))
CLASS_IDS = {name: index + 1 for index, name in enumerate(CLASSES)}
STRONG = {"L", "R", "AL"}


def parse_range(value: str) -> tuple[int, int]:
    parts = value.split("..")
    start = int(parts[0], 16)
    return start, int(parts[-1], 16)


def merge_ranges(ranges: list[tuple[int, int]]) -> list[tuple[int, int]]:
    result: list[list[int]] = []
    for start, end in sorted(ranges):
        if result and start <= result[-1][1] + 1:
            result[-1][1] = max(result[-1][1], end)
        else:
            result.append([start, end])
    return [(start, end) for start, end in result]


def parse_ucd(source: str) -> tuple[bytearray, list[tuple[int, int]]]:
    if f"DerivedBidiClass-{VERSION}.txt" not in source[:300]:
        raise ValueError(f"Expected DerivedBidiClass-{VERSION}.txt")
    values = bytearray([CLASS_IDS["L"]]) * 0x110000
    missing: list[tuple[int, int, str]] = []
    explicit: list[tuple[int, int, str]] = []

    for line in source.splitlines():
        match = re.match(
            r"^\s*#\s*@missing:\s*([0-9A-F]{4,6}(?:\.\.[0-9A-F]{4,6})?)"
            r"\s*;\s*(\w+)",
            line,
        )
        if match:
            start, end = parse_range(match.group(1))
            class_name = CLASS_MAP.get(match.group(2))
            if class_name is None:
                raise ValueError(f"Unknown @missing Bidi_Class: {match.group(2)}")
            missing.append((start, end, class_name))
            continue

        body = line.split("#", 1)[0].strip()
        match = re.match(
            r"^([0-9A-F]{4,6}(?:\.\.[0-9A-F]{4,6})?)\s*;\s*(\w+)",
            body,
        )
        if match:
            start, end = parse_range(match.group(1))
            class_name = CLASS_MAP.get(match.group(2))
            if class_name is None:
                raise ValueError(f"Unknown Bidi_Class: {match.group(2)}")
            explicit.append((start, end, class_name))

    rtl_defaults: list[tuple[int, int]] = []
    for start, end, class_name in missing:
        values[start:end + 1] = bytes([CLASS_IDS[class_name]]) * (end - start + 1)
        if class_name in {"R", "AL"}:
            rtl_defaults.append((start, end))

    for start, end, class_name in explicit:
        values[start:end + 1] = bytes([CLASS_IDS[class_name]]) * (end - start + 1)

    return values, rtl_defaults


def ranges_for(values: bytearray, predicate) -> list[tuple[int, int]]:
    result: list[tuple[int, int]] = []
    start: int | None = None
    for codepoint, class_id in enumerate(values):
        if predicate(CLASSES[class_id - 1], codepoint):
            if start is None:
                start = codepoint
        elif start is not None:
            result.append((start, codepoint - 1))
            start = None
    if start is not None:
        result.append((start, len(values) - 1))
    return result


def read_blocks(path: Path) -> list[tuple[str, int, int]]:
    text = path.read_text(encoding="utf-8")
    if "Unicode 18.0.0" not in text[:200]:
        raise ValueError("Unicode block registry must be generated from UCD 18.0.0")
    pattern = re.compile(
        r'^\\DeclareUnicodeBlock\{([^}]+)\}\{"([0-9A-Fa-f]+)\}\{"([0-9A-Fa-f]+)\}',
        re.MULTILINE,
    )
    blocks = [
        (name, int(start, 16), int(end, 16))
        for name, start, end in pattern.findall(text)
    ]
    if not blocks:
        raise ValueError(f"No Unicode blocks found in {path}")
    return blocks


def block_metadata(values: bytearray, blocks: list[tuple[str, int, int]]) -> list[str]:
    lines: list[str] = []
    for name, start, end in blocks:
        ltr_sample = rtl_sample = neutral_sample = None
        for codepoint in range(start, end + 1):
            bidi_class = CLASSES[values[codepoint] - 1]
            if bidi_class == "L" and ltr_sample is None:
                ltr_sample = codepoint
            elif bidi_class in {"R", "AL"} and rtl_sample is None:
                rtl_sample = codepoint
            elif bidi_class not in STRONG and neutral_sample is None:
                neutral_sample = codepoint
            if ltr_sample is not None and rtl_sample is not None and neutral_sample is not None:
                break

        if ltr_sample is not None and rtl_sample is not None:
            direction, sample_a, sample_b = "mixed", ltr_sample, rtl_sample
        elif rtl_sample is not None:
            direction, sample_a, sample_b = "rtl", rtl_sample, None
        elif ltr_sample is not None:
            direction, sample_a, sample_b = "ltr", ltr_sample, None
        else:
            direction, sample_a, sample_b = "neutral", neutral_sample, None

        def tex_sample(value: int | None) -> str:
            return "{}" if value is None else f'{{"{value:04X}}}'

        lines.append(
            rf"\__font_bidi_declare_unicode_block:nnnn "
            rf"{{{name}}}{{{direction}}}"
            rf"{tex_sample(sample_a)}{tex_sample(sample_b)}"
        )
    return lines


def tex_range(start: int, end: int) -> str:
    return f'{{"{start:04X}}} {{"{end:04X}}}'


def generate(source: str, blocks_path: Path) -> str:
    values, rtl_defaults = parse_ucd(source)
    rtl_ranges = merge_ranges(
        ranges_for(values, lambda cls, _cp: cls in {"R", "AL"})
    )
    neutral_ranges = merge_ranges(
        ranges_for(values, lambda cls, _cp: cls not in STRONG)
    )
    ltr_overrides = merge_ranges(
        ranges_for(
            values,
            lambda cls, cp: cls == "L"
            and any(start <= cp <= end for start, end in rtl_defaults),
        )
    )
    metadata = block_metadata(values, read_blocks(blocks_path))

    lines = [
        f"% Generated from Unicode {VERSION} UCD DerivedBidiClass.txt.",
        "% Run python scripts/generate_unicode_bidi.py to regenerate.",
        "% Class 0 is the UCD default L; explicit non-L classes are assigned below.",
        "% Block summaries are used only when a font router or external package assigns one XeTeX class to a whole block.",
        "",
        *metadata,
        "",
        "% Strong RTL characters: Bidi_Class R and AL, including @missing defaults.",
        *(
            rf"\__font_bidi_assign_rtl_range:nn {tex_range(start, end)}"
            for start, end in rtl_ranges
        ),
        "",
        "% Weak, neutral, and formatting characters remain neutral for run switching.",
        *(
            rf"\__font_bidi_assign_neutral_range:nn {tex_range(start, end)}"
            for start, end in neutral_ranges
        ),
        "",
        "% Explicit L overrides inside default RTL ranges.",
        *(
            rf"\__font_bidi_assign_ltr_range:nn {tex_range(start, end)}"
            for start, end in ltr_overrides
        ),
        "",
    ]
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--download", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    source_path = args.input
    if args.download or not source_path.exists():
        source_path.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(SOURCE_URL, timeout=30) as response:
            source = response.read().decode("utf-8")
        source_path.write_text(source, encoding="utf-8", newline="\n")
    else:
        source = source_path.read_text(encoding="utf-8")

    generated = generate(source, BLOCKS_FILE)
    if args.check:
        if not OUTPUT_FILE.exists() or OUTPUT_FILE.read_text(encoding="utf-8") != generated:
            print(f"Generated Unicode bidi data is stale: {OUTPUT_FILE}", file=sys.stderr)
            return 1
        print(f"Unicode {VERSION} bidi data is up to date.")
        return 0

    OUTPUT_FILE.write_text(generated, encoding="utf-8", newline="\n")
    print(f"Wrote {OUTPUT_FILE} ({len(generated.splitlines())} lines).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
