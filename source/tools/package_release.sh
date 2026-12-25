#!/usr/bin/env bash
# Linux/macOS build helper. The Windows x64 export templates must already be installed.
set -euo pipefail
if [[ -z ${ROOFLINE_PACKAGE_SOURCE:-} ]]; then
  # Freeze implementing shell text before opening any asynchronous work. An
  # edit to this script while Godot exports must not change its later checks.
  fixed_root="$(cd -- "$(dirname "$0")/.."; pwd -P)"
  export ROOFLINE_PACKAGE_SOURCE="$fixed_root"
  exec bash -c "$(cat "$fixed_root/tools/package_release.sh")" _ "$@"
fi
cd -- "$ROOFLINE_PACKAGE_SOURCE"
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
project="$stage/bundle/source"
# Validate the revision being exported, not the live checkout. Keep a private
# copy of the name checker outside source/ while the archive walk drains it.
python3 "$project/tools/check_ui_font.py" "$project"
cp -- "$project/tools/check_windows_release_paths.py" "$stage/validation/"
for path in README.md START-HERE.txt THIRD_PARTY_NOTICES.md GODOT-LICENSE.txt; do
  cp -a -- "$project/$path" "$stage/bundle/"
done
# Keep README links valid both at ZIP root and inside the standalone source.
mkdir -p "$stage/bundle/docs"
for guide in escape.md V51-CHASE.md V64-DISTRICTS.md V64-CONTROLS.md V64-VALIDATION.md V64-DESIGN.md V64-STATION.md V64-VISTA.md V7-VISUAL-AUDIT.md V7-ART-DIRECTION.md V7-VALIDATION.md V7-CHANGELOG.md; do
  [[ ! -f "$project/docs/$guide" ]] || cp -a -- "$project/docs/$guide" "$stage/bundle/docs/"
done
# The convenient root copy of a guide may link to an asset under source/.
# Only repair links that resolve in the complete staged source, not arbitrary
# external links or paths. The Godot project's copy remains unmodified.
python3 - "$stage/bundle" <<'PY'
from pathlib import Path
import os
import re
import sys

root = Path(sys.argv[1]).resolve()
for guide in (root / "docs").glob("*.md"):
    old = guide.read_text(encoding="utf-8")
    def locate(match):
        link = match.group(1)
        filename, sep, fragment = link.partition("#")
        if not filename or ":" in filename or filename.startswith("/"):
            return match.group(0)
        if (guide.parent / filename).exists():
            return match.group(0)
        alternative = (root / "source/docs" / filename).resolve()
        if not alternative.is_relative_to(root / "source") or not alternative.is_file():
            return match.group(0)
        return "](" + os.path.relpath(alternative, guide.parent) + sep + fragment + ")"
    new = re.sub(r"\]\(([^()\s]+)\)", locate, old)
    if old != new:
        guide.write_text(new, encoding="utf-8")
PY
# Blender backups are not source assets and must not leak into the ZIP.
find "$stage/bundle/source/assets" -type f \( -name '*.blend1' -o -name '*.blend2' \) -delete

if [[ ${ROOFLINE_SHARED_TEXTURES:-0} == 1 ]]; then
  # Packaging-only: keep the normal editable checkout intact, and validate
  # this separate built project so a duplicate stream cannot change art.
  touch "$stage/bundle/.roofline-disposable-stage"
  python3 "$project/tools/share_district_textures.py" "$project"
  rm -- "$stage/bundle/.roofline-disposable-stage"
fi

if [[ -n ${ROOFLINE_PREVIEW_DIR:-} && -d "$ROOFLINE_PREVIEW_DIR" ]]; then
  mkdir -p "$stage/bundle/screenshots"
  for shot in "$ROOFLINE_PREVIEW_DIR"/*.jpg; do
    [[ ! -f "$shot" ]] || cp -- "$shot" "$stage/bundle/screenshots/"
  done
fi
# One-click safe profile; leave persisted user preferences untouched.
printf '%s\r\n' '@echo off' 'cd /d "%~dp0"' 'start "" "%~dp0Roofline.exe" -- --low-spec' > "$stage/bundle/Roofline-LowSpec.bat"
exe="$stage/bundle/Roofline.exe"
if [[ ${ROOFLINE_CHECK_BLENDER_SOURCES:-0} == 1 ]]; then
  # With --disable-autoexec no script embedded in a .blend is run.
  "${BLENDER:-blender}" -b --factory-startup --disable-autoexec -t 2 --python-exit-code 2 \
      --python "$project/tools/check_blender_sources.py" -- "$project/assets" \
      2>&1 | tee "$stage/validation/blender-source.log"
  grep -q 'BLENDER_SOURCES .* errors=0' "$stage/validation/blender-source.log"
fi
"$godot" --headless --editor --path "$project" --import 2>&1 | tee "$stage/validation/import.log"
! grep -E 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$stage/validation/import.log" || exit 1
"$godot" --headless --path "$project" --export-release 'Windows Desktop' "$exe" 2>&1 | tee "$stage/validation/export.log"
! grep -E 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$stage/validation/export.log" || exit 1
python3 "$project/tools/verify_windows_build.py" "$exe"
# Godot can read the embedded pack straight from the exported PE. On Linux
# this reads the data, it never attempts to execute the Windows binary.
mkdir -p "$stage/validation/boot-profile/"{data,config,cache}
XDG_DATA_HOME="$stage/validation/boot-profile/data" \
XDG_CONFIG_HOME="$stage/validation/boot-profile/config" \
XDG_CACHE_HOME="$stage/validation/boot-profile/cache" \
  "$godot" --headless --path "$stage/validation" --main-pack "$exe" --quit-after 30 2>&1 | tee "$stage/validation/installed.log"
! grep -E 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$stage/validation/installed.log" || exit 1
# The engine's private build-stage editor cache is not an input to the ZIP.
if [[ -d "$project/.godot" && ! -L "$project/.godot" ]]; then
  find "$project/.godot" -depth -delete
fi
if [[ ${ROOFLINE_KEEP_EXTRACTED_DATA:-0} == 1 ]]; then
  python3 "$project/tools/verify_windows_build.py" "$exe" --extract "$dest/Verified-Windows-Data.pck"
fi
(
  cd "$stage/bundle"
  sha256sum Roofline.exe > SHA256SUMS.txt
  PYTHONPATH="$stage/validation${PYTHONPATH:+:$PYTHONPATH}" python3 - "$dest/Roofline-V7-Beta-Windows-and-Source.zip" <<'PY'
from pathlib import Path
import hashlib
import sys
import zipfile
import tempfile
import os

archive = Path(sys.argv[1])
# Validate in a sibling scratch directory, then atomically replace the
# destination. Independent export jobs never reuse or erase a partial file.
scratch = tempfile.TemporaryDirectory(prefix=".roofline-package-", dir=archive.parent)
temporary = Path(scratch.name) / "checked.zip"
required = {
    "Roofline.exe", "source/project.godot", "README.md", "START-HERE.txt", "SHA256SUMS.txt",
    "docs/V64-CONTROLS.md", "docs/V64-DISTRICTS.md", "docs/V64-VALIDATION.md", "docs/V64-DESIGN.md", "docs/V64-STATION.md",
    "source/assets/v63/market/source/market.blend",
    "source/assets/v64/flight/source/swallow.blend",
    "source/assets/v64/harbor/source/quay.blend",
    "source/assets/v64/station/source/StationRing.blend",
    "source/assets/v64/post/source/Yanhui-paper.blend",
    "source/assets/v64/post/source/Yanhui-carry.blend",
    "source/assets/v64/ambience/harbor.ogg",
    "source/assets/v64/places/west-timber.ogg",
    "source/assets/v64/places/seven-berth.ogg",
    "source/assets/v64/places/service-vent.ogg",
    "source/assets/v64/places/salt-rill.ogg",
    "source/assets/v64/places/pump-beat.ogg",
    "source/assets/v64/places/rain-eaves.ogg",
    "source/assets/v64/portraits/cover-run.jpg",
    "source/assets/v64/portraits/market.jpg",
    "source/assets/v64/portraits/harbor.jpg",
    "source/assets/v64/portraits/station.jpg",
    "source/assets/v64/response/market.wav",
    "source/assets/v64/response/harbor.wav",
    "source/assets/v64/response/station.wav",
}
def digest(stream):
    sha = hashlib.sha256()
    for chunk in iter(lambda: stream.read(1024*1024), b""):
        sha.update(chunk)
    return sha.digest()

with zipfile.ZipFile(temporary, "w", zipfile.ZIP_DEFLATED, compresslevel=8) as z:
    paths = sorted(Path.cwd().rglob("*"), key=lambda p: (not p.is_relative_to(Path.cwd() / "source"), p.as_posix()))
    for p in paths:
        rel = p.relative_to(Path.cwd())
        if p.is_symlink():
            raise ValueError(f"Refusing a symlink in the release tree: {rel}")
        if p.is_file() and not any(part in {".godot", ".git", "__pycache__"} for part in rel.parts):
            z.write(p, rel.as_posix())
            # Each source item here is a private build-stage copy. Having
            # archived it successfully, release only that copy to keep the
            # simultaneous source+ZIP working set below the cloud quota.
            if rel.parts[0] == "source":
                p.unlink()
with zipfile.ZipFile(temporary) as z:
    assert z.testzip() is None
    names = z.namelist()
    from check_windows_release_paths import verify_windows_paths
    assert len(names) == len(set(names)), "Duplicate ZIP entries"
    longest, label = verify_windows_paths(names)
    print(f"Windows extraction paths checked: {len(names)} files, longest relative {longest} UTF-16 units ({label})")
    missing = required - set(names)
    assert not missing, f"Missing packaged files: {sorted(missing)}"
    with z.open("Roofline.exe") as inside, Path("Roofline.exe").open("rb") as outside:
        assert digest(inside) == digest(outside)
    # README and user guides are duplicated at ZIP root for double-click
    # players. Relative Markdown links must work in both views.
    import posixpath
    import re
    names = set(z.namelist())
    for name in ["README.md", "source/README.md"] + sorted(f for f in names if f.endswith(".md") and f.startswith(("docs/V64-", "source/docs/V64-"))):
        for link in re.findall(r"\]\(([^()\s]+)\)", z.read(name).decode("utf-8")):
            if "://" in link or link.startswith("#"): continue
            target = posixpath.normpath(posixpath.join(posixpath.dirname(name), link.split("#", 1)[0]))
            assert target in names, f"Missing link from {name}: {link}"
with temporary.open("rb") as reviewed:
    os.fsync(reviewed.fileno())
temporary.replace(archive)
scratch.cleanup()
print(archive, archive.stat().st_size)
PY
)
