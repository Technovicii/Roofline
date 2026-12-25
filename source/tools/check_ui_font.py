#!/usr/bin/env python3
"""Check that the release UI font covers Chinese characters used in game/."""
from pathlib import Path
import argparse
from fontTools.ttLib import TTFont

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("project", type=Path, nargs="?", default=Path(__file__).resolve().parents[1])
args = parser.parse_args()
root = args.project
owners = {}

def han(code):
    return 0x3400 <= code <= 0x4DBF or 0x4E00 <= code <= 0x9FFF or 0xF900 <= code <= 0xFAFF

for path in sorted((root / "game").rglob("*.gd")):
    for line_no, line in enumerate(path.read_text("utf-8").splitlines(), 1):
        for c in {x for x in line if han(ord(x))}:
            owners.setdefault(c, (path.relative_to(root), line_no))
if not owners:
    parser.error(f"no Chinese game material in {root}")
with TTFont(root / "assets/ui-font.otf", lazy=True) as font:
    table = font.getBestCmap()
    for c in sorted(x for x in owners if ord(x) not in table):
        path, line = owners[c]
        print(f"missing U+{ord(c):04X} {c}: {path}:{line}")
    missing = sum(ord(c) not in table for c in owners)
    print(f"UI_FONT {len(owners)-missing}/{len(owners)} Chinese characters; {len(table)} bundled mapped glyphs")
    raise SystemExit(bool(missing))
