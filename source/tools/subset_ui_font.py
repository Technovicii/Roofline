"""Subset upstream Noto Sans CJK SC and rename the derivative. Requires FontTools."""
import sys
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parents[1]
out=root/"assets/ui-font.otf"
characters = {chr(n) for n in range(0x20, 0x7f)}
# Retain every published code point (including punctuation in authored scene
# labels and presets), not just the text visible in the current scripts.
if out.is_file():
    with TTFont(out, lazy=True) as old:
        characters.update(map(chr, old.getBestCmap()))
language_files=list((root / "game").rglob("*.gd"))
screenplay=root/"docs/WINDCARVED-SCRIPT.md"
if screenplay.is_file(): language_files.append(screenplay)
for file in language_files:
    characters.update(c for c in file.read_text("utf8") if ord(c) >= 32 and not c.isspace())
characters.update("　，。、！？；：上下左右零一二三四五六七八九十东西南北←↑→↓−…◈●◆■▲·×–—")
f = TTFont(sys.argv[1], fontNumber=int(sys.argv[2])) if len(sys.argv) > 2 else TTFont(sys.argv[1])
opts = subset.Options()
opts.name_IDs = ["*"]
opts.name_legacy = True
opts.name_languages = ["*"]
s = subset.Subsetter(options=opts)
s.populate(text="".join(sorted(characters)))
s.subset(f)
labels = {1:"Roofline Interface",2:"Regular",3:"Roofline Interface V2",4:"Roofline Interface Regular",
          6:"RooflineInterface-Regular",16:"Roofline Interface",17:"Regular",18:"Roofline Interface Regular"}
for n in f["name"].names:
    if n.nameID in labels:
        n.string = labels[n.nameID].encode(n.getEncoding())
if "CFF " in f:
    cff = f["CFF "].cff
    cff.fontNames[0] = "RooflineInterface-Regular"
    cff.topDictIndex[0].FullName = "Roofline Interface Regular"
    cff.topDictIndex[0].FamilyName = "Roofline Interface"
temporary=out.with_suffix(".temp-font")
f.save(temporary)
missing = sorted(characters - set(map(chr, f.getBestCmap())))
print("Subset glyphs:", len(f.getBestCmap()), "not in licensed source:", " ".join(missing))
temporary.replace(out)
