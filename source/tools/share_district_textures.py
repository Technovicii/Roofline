#!/usr/bin/env python3
"""Share only byte-identical district JPEGs in a *disposable* build copy."""

from collections import defaultdict
import hashlib
import json
import os
from pathlib import Path
import re
import struct
import sys

MODELS = (
    "assets/v63/market/market.glb",
    "assets/v63/market/market_ropeway.glb",
    "assets/v64/harbor/quay.glb",
    "assets/v64/station/StationRing.glb",
    "assets/v64/vista/harbor.glb",
    "assets/v64/vista/station.glb",
)


def read_glb(path):
    b = path.read_bytes()
    if struct.unpack_from("<4sII", b) != (b"glTF", 2, len(b)):
        raise ValueError(f"Nonstandard GLB header: {path}")
    j, flag = struct.unpack_from("<I4s", b, 12)
    size, flag2 = struct.unpack_from("<I4s", b, 20 + j)
    if flag != b"JSON" or flag2 != b"BIN\x00" or len(b) != 28 + j + size:
        raise ValueError(f"Nonstandard GLB payload: {path}")
    d = json.loads(b[20:20 + j])
    if len(d["buffers"]) != 1 or "uri" in d["buffers"][0]:
        raise ValueError(f"Expected one embedded binary buffer: {path}")
    data = b[28 + j:]
    return d, data


def encode_glb(document, data):
    document["buffers"][0]["byteLength"] = len(data)
    metadata = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode()
    metadata += b" " * (-len(metadata) % 4)
    payload = bytes(data) + b"\x00" * (-len(data) % 4)
    return (struct.pack("<4sIII4s", b"glTF", 2, 28 + len(metadata) + len(payload), len(metadata), b"JSON")
            + metadata + struct.pack("<I4s", len(payload), b"BIN\x00") + payload)


def append_data(out, chunk):
    out.extend(b"\x00" * (-len(out) % 4))
    start = len(out)
    out.extend(chunk)
    return start


def view_bytes(view, existing):
    start = view.get("byteOffset", 0)
    length = view["byteLength"]
    if view.get("buffer") != 0 or start < 0 or length <= 0 or start + length > len(existing):
        raise ValueError(f"Invalid GLB buffer view: {view}")
    return existing[start:start + length]


def used_views(item):
    if isinstance(item, dict):
        for key, value in item.items():
            if key == "bufferView":
                yield value
            elif key != "bufferViews":
                yield from used_views(value)
    elif isinstance(item, list):
        for value in item:
            yield from used_views(value)


def settings(path):
    sidecar = path.with_suffix(path.suffix + ".import")
    if not sidecar.is_file():
        return None
    contents = sidecar.read_text(encoding="utf-8")
    if "[params]" not in contents or 'importer="texture"' not in contents:
        return None
    value = contents.split("[params]", 1)[1].strip()
    # These are intended to stay as losslessly decoded images. Don't combine
    # an embedded lossless copy with a VRAM-compressed same-byte source.
    if "compress/mode=0" not in value.splitlines():
        return None
    return value


def referenced_elsewhere(project, old, allowed):
    """Unexpected secondary readers keep their original path and import."""
    basename = old.name.encode("utf-8")
    text_suffixes = {".gd", ".gdshader", ".tscn", ".tres", ".material", ".gltf", ".json", ".cfg"}
    for candidate in project.rglob("*"):
        rel = candidate.relative_to(project)
        if any(part in {".godot", ".git", "docs", "tests", "tools"} for part in rel.parts) or not candidate.is_file():
            continue
        if candidate in allowed:
            continue
        if candidate.suffix in text_suffixes:
            if basename in candidate.read_bytes():
                return True
        elif candidate.suffix == ".glb":
            with candidate.open("rb") as content:
                header = content.read(20)
                if len(header) == 20 and header[0:4] == b"glTF" and header[16:20] == b"JSON":
                    length = struct.unpack_from("<I", header, 12)[0]
                    if length > candidate.stat().st_size - len(header):
                        raise ValueError(f"Truncated GLB description: {rel}")
                    if basename in content.read(length):
                        return True
    return False


def main(stage):
    stage = stage.resolve(strict=True)
    if not (stage.parent / ".roofline-disposable-stage").is_file():
        raise ValueError("Refusing to alter a live checkout or hand-edited source.")
    if not stage.joinpath("project.godot").is_file():
        raise ValueError("No Godot project in disposable build stage.")
    models = {}
    buckets = defaultdict(list)
    for rel in MODELS:
        path = stage / rel
        if not path.is_file():
            continue
        d, b = read_glb(path)
        models[path] = (d, b)
        refs = list(used_views(d))
        for img in d.get("images", []):
            idx = img.get("bufferView", -1)
            name = img.get("name", "")
            if img.get("mimeType") != "image/jpeg" or not re.fullmatch("[a-z0-9_]+", name) or idx < 0 or refs.count(idx) != 1:
                continue
            old = path.with_name(path.stem + "_" + name + ".jpg")
            if not old.is_file() or not (params := settings(old)):
                continue
            bits = view_bytes(d["bufferViews"][idx], b)
            if bits != old.read_bytes():
                continue
            key = (hashlib.sha256(bits).hexdigest(), params)
            buckets[key].append((path, img, idx, old, bits))
    dropped = defaultdict(set)
    unique = 0
    target = stage / "assets/v64/shared_district"
    for (digest, params), copies in sorted(buckets.items()):
        if len(copies)<2 or len({entry[0] for entry in copies})<2:
            continue
        if any(referenced_elsewhere(stage, old, {path}) for path, _, _, old, _ in copies):
            continue
        target.mkdir(exist_ok=True)
        suffix = hashlib.sha256(params.encode()).hexdigest()[:8]
        img_path = target / f"{digest[:20]}-{suffix}.jpg"
        if img_path.exists():
            raise ValueError(f"Duplicate prepared texture: {img_path}")
        img_path.write_bytes(copies[0][4])
        key = "res://" + img_path.relative_to(stage).as_posix()
        cache = "res://.godot/imported/" + img_path.name + "-" + hashlib.md5(key.encode()).hexdigest() + ".ctex"
        img_path.with_suffix(".jpg.import").write_text(
            f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\npath="{cache}"\n'
            f'metadata={{\n"vram_texture": false\n}}\n\n[deps]\n\nsource_file="{key}"\n'
            f'dest_files=["{cache}"]\n\n[params]\n\n{params}\n', encoding="utf-8")
        for path, image, idx, old, _ in copies:
            image["uri"] = os.path.relpath(img_path, path.parent).replace("\\", "/")
            image.pop("bufferView")
            image.pop("mimeType")
            dropped[path].add(idx)
            old.unlink()
            old.with_suffix(".jpg.import").unlink()
        unique += 1
    for path, candidates in dropped.items():
        d, b = models[path]
        if candidates.intersection(used_views(d)):
            raise ValueError(f"Still referenced view in {path}")
        output = bytearray()
        nil = append_data(output, b"\x00"*4)
        for i, view in enumerate(d["bufferViews"]):
            if i in candidates:
                view.clear()
                view.update(buffer=0, byteOffset=nil, byteLength=4)
                continue
            payload = view_bytes(view,b)
            view["byteOffset"] = append_data(output,payload)
        path.write_bytes(encode_glb(d, output))
    print(f"Shared exact JPEGs: {sum(map(len,dropped.values()))} slots -> {unique} sources")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Specify the disposable stage Godot project.")
    main(Path(sys.argv[1]))
