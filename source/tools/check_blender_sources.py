"""Check an extracted asset directory with Blender, not with regular Python.

blender -b --factory-startup --disable-autoexec -t 2 --python-exit-code 2 \
  --python tools/check_blender_sources.py -- assets
"""
import bpy
from pathlib import Path
import sys

root = Path(sys.argv[sys.argv.index("--") + 1]).resolve(strict=True)
blends = sorted(root.rglob("*.blend"))
if not blends:
    raise SystemExit("No Blender sources to verify")
errors = []
file_count = 0
packed_count = 0

for model in blends:
    bpy.ops.wm.open_mainfile(filepath=str(model), load_ui=False, use_scripts=False)

    def packaged(raw, library=None):
        candidate = Path(bpy.path.abspath(raw, library=library)).resolve()
        return candidate.is_file() and candidate.is_relative_to(root)

    if not any(obj.type in {"MESH", "CURVE", "SURFACE", "FONT"} for obj in bpy.data.objects):
        errors.append((model.relative_to(root), "visible authored object", "(no supported objects)"))
    for library in bpy.data.libraries:
        if library.filepath and not library.packed_file:
            raw = library.filepath
            # A nested external library's // base is its parent's location.
            parent = getattr(library, "parent", None)
            if not packaged(raw, parent):
                errors.append((model.relative_to(root), "linked Blender library", raw))
    for image in bpy.data.images:
        if image.source != "FILE" or not image.filepath:
            continue
        if image.packed_file is not None:
            packed_count += 1
            continue
        file_count += 1
        if not packaged(image.filepath, image.library):
            errors.append((model.relative_to(root), "external image", image.filepath))

for model, kind, raw in errors:
    print(f"Unresolved {kind} from {model}: {raw}")
print(f"BLENDER_SOURCES models={len(blends)} referenced_images={file_count} packed_images={packed_count} errors={len(errors)}")
if errors:
    raise RuntimeError("Editable Blender sources still require out-of-package media")
