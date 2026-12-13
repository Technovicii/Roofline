#!/usr/bin/env bash
# Linux/macOS build helper. The Windows x64 export templates must already be installed.
set -euo pipefail
cd "$(dirname "$0")/.."
src="$(pwd -P)"
dest=${1:-"$src/../release"}
mkdir -p "$dest"
dest="$(cd "$dest"; pwd -P)"
godot=${GODOT:-godot}
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/bundle/source" "$stage/validation"
# Explicit allowlist prevents credentials, imports, cache and prior builds escaping.
for path in project.godot main.tscn export_presets.cfg .gitignore .gitattributes README.md START-HERE.txt THIRD_PARTY_NOTICES.md GODOT-LICENSE.txt game assets tests docs tools; do
  cp -a -- "$src/$path" "$stage/bundle/source/"
done
for path in README.md START-HERE.txt THIRD_PARTY_NOTICES.md GODOT-LICENSE.txt; do
  cp -a -- "$src/$path" "$stage/bundle/"
done
# Keep README links valid both at ZIP root and inside the standalone source.
mkdir -p "$stage/bundle/docs"
for guide in escape.md V51-CHASE.md BETA-PACING.md BETA-CAMPAIGN.md V6-WINDCARVED.md WINDCARVED-SCRIPT.md WINDCARVED-PLAYER-GUIDE.md; do
  [[ ! -f "$src/docs/$guide" ]] || cp -a -- "$src/docs/$guide" "$stage/bundle/docs/"
done
# Blender backups are not source assets and must not leak into the ZIP.
find "$stage/bundle/source/assets" -type f \( -name '*.blend1' -o -name '*.blend2' \) -delete

if [[ -n ${ROOFLINE_PREVIEW_DIR:-} && -d "$ROOFLINE_PREVIEW_DIR" ]]; then
  mkdir -p "$stage/bundle/screenshots"
  for shot in "$ROOFLINE_PREVIEW_DIR"/*.jpg; do
    [[ ! -f "$shot" ]] || cp -- "$shot" "$stage/bundle/screenshots/"
  done
fi
# One-click safe profile; leave persisted user preferences untouched.
printf '%s\r\n' '@echo off' 'cd /d "%~dp0"' 'start "" "%~dp0Roofline.exe" -- --low-spec' > "$stage/bundle/Roofline-LowSpec.bat"
project="$stage/bundle/source"
exe="$stage/bundle/Roofline.exe"
"$godot" --headless --editor --path "$project" --import 2>&1 | tee "$stage/validation/import.log"
! grep -E 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$stage/validation/import.log" || exit 1
"$godot" --headless --path "$project" --export-release 'Windows Desktop' "$exe" 2>&1 | tee "$stage/validation/export.log"
! grep -E 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$stage/validation/export.log" || exit 1
python3 "$src/tools/verify_windows_build.py" "$exe" --extract "$stage/validation/Roofline.pck"
"$godot" --headless --path "$stage/validation" --main-pack "$stage/validation/Roofline.pck" --quit-after 30 2>&1 | tee "$stage/validation/installed.log"
! grep -E 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$stage/validation/installed.log" || exit 1
cp -- "$stage/validation/Roofline.pck" "$dest/Verified-Windows-Data.pck"
(
  cd "$stage/bundle"
  sha256sum Roofline.exe > SHA256SUMS.txt
  python3 - "$dest/Roofline-V6-Windows-and-Source.zip" <<'PY'
from pathlib import Path
import hashlib
import sys
import zipfile

archive = Path(sys.argv[1])
temporary = archive.with_suffix(".partial")
with zipfile.ZipFile(temporary, "w", zipfile.ZIP_DEFLATED, compresslevel=8) as z:
    for p in sorted(Path.cwd().rglob("*")):
        rel = p.relative_to(Path.cwd())
        if p.is_file() and not any(part in {".godot", ".git", "__pycache__"} for part in rel.parts):
            z.write(p, rel.as_posix())
with zipfile.ZipFile(temporary) as z:
    assert z.testzip() is None
    assert {"Roofline.exe", "source/project.godot", "README.md", "START-HERE.txt", "SHA256SUMS.txt"} <= set(z.namelist())
    assert hashlib.sha256(z.read("Roofline.exe")).digest() == hashlib.sha256(Path("Roofline.exe").read_bytes()).digest()
temporary.replace(archive)
print(archive, archive.stat().st_size)
PY
)
