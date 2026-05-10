#!/usr/bin/env python3
"""
Static render of the Truist Commercial Credit Memo template using Atlas mock data.

Reads:
    truist-credit-memo-agent/skills/commercial-credit-memo/assets/memo-template.html
    test/atlas-mock-data.json
    truist-credit-memo-agent/assets/truist-wordmark.svg

Writes:
    test/atlas-rendered.html  (open this in a browser)

The render is a simple {{slot}} substitution. The agent does the equivalent at
runtime, with each slot value derived from Salesforce + Boom + EDGAR + FRED data
plus synthesized prose. This script lets you visually QA the template, branding,
layout, and page breaks before going to Cowork.
"""

import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).parent.parent
TEMPLATE_PATH = ROOT / "truist-credit-memo-agent/skills/commercial-credit-memo/assets/memo-template.html"
DATA_PATH = ROOT / "test/atlas-mock-data.json"
LOGO_PATH = ROOT / "truist-credit-memo-agent/assets/truist-wordmark.svg"
OUTPUT_PATH = ROOT / "test/atlas-rendered.html"


def main() -> int:
    if not TEMPLATE_PATH.exists():
        print(f"ERROR: template not found at {TEMPLATE_PATH}", file=sys.stderr)
        return 1
    if not DATA_PATH.exists():
        print(f"ERROR: data file not found at {DATA_PATH}", file=sys.stderr)
        return 1
    if not LOGO_PATH.exists():
        print(f"ERROR: logo SVG not found at {LOGO_PATH}", file=sys.stderr)
        return 1

    template = TEMPLATE_PATH.read_text()
    data = json.loads(DATA_PATH.read_text())
    logo_svg = LOGO_PATH.read_text()

    # Inject the inline SVG for the logo slot
    data["TRUIST_LOGO_INLINE_SVG"] = logo_svg

    # Substitute all {{slot}} placeholders. Slots that don't appear in the data dict
    # are left as-is so they're visible in the rendered output (intentional — makes
    # missing data obvious).
    def replace_slot(match: re.Match) -> str:
        key = match.group(1).strip()
        if key in data and not key.startswith("_"):
            return str(data[key])
        return match.group(0)

    rendered = re.sub(r"\{\{\s*([A-Z_][A-Z0-9_]*)\s*\}\}", replace_slot, template)

    # Count unfilled slots (visual QA aid)
    unfilled = re.findall(r"\{\{[A-Z_][A-Z0-9_]*\}\}", rendered)
    unique_unfilled = sorted(set(unfilled))

    OUTPUT_PATH.write_text(rendered)

    print(f"Rendered: {OUTPUT_PATH.relative_to(ROOT)}")
    print(f"Open with: open {OUTPUT_PATH}")
    print(f"Slot counts: {len(data) - 1} filled, {len(unique_unfilled)} unfilled")
    if unique_unfilled:
        print("\nUnfilled slots (intentionally visible in render for QA):")
        for slot in unique_unfilled:
            print(f"  {slot}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
