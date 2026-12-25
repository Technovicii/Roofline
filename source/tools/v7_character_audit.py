"""Read-only ROOFLINE V7 character catalog audit. Requires Python 3 + NumPy.
Run from anywhere: python tools/v7_character_audit.py [--baseline /path/to/V6.4]
Optional --json prints a machine-readable report on stdout, not a game asset.
This is a checker for these specific Blender outputs, not a general glTF loader.
"""
import argparse
import json
from pathlib import Path
import struct
import numpy as np

SETS = {
    "beta3/runner": "KITE07",
    "v6/skins": "ferry foundry school summit",
    "v6/people": "aqi boss father florist gubo linran mother shenheng worker xuyao zhou",
    "v64/workers": "Bao Deng Fang Guo He Jiang Lu Man Meng Qin Qing Ruan Su Tao Xie Yi",
    "v7/wardens": "gannet",
}


def read(path):
    with path.open("rb") as stream:
        magic, version, length, size, chunk = struct.unpack("<4s3I4s", stream.read(20))
        if (magic, version, chunk) != (b"glTF", 2, b"JSON") or length != path.stat().st_size:
            raise ValueError(f"{path}: invalid GLB header")
        data = json.loads(stream.read(size))
        size, chunk = struct.unpack("<I4s", stream.read(8))
        binary = stream.read(size)
        if chunk != b"BIN\0" or len(binary) != size:
            raise ValueError(f"{path}: expected a self-contained binary GLB")

    def attr(idx):
        acc = data["accessors"][idx]
        view = data["bufferViews"][acc["bufferView"]]
        if "sparse" in acc or view["buffer"] != 0:
            raise ValueError(f"{path}: sparse/external data not supported")
        kind = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[acc["componentType"]])
        n = {"VEC2": 2, "VEC3": 3, "VEC4": 4, "SCALAR": 1}[acc["type"]]
        stride = view.get("byteStride", kind.itemsize * n)
        offset = acc.get("byteOffset", 0) + view.get("byteOffset", 0)
        return np.ndarray((acc["count"], n), kind, binary, offset, (stride, kind.itemsize))

    tris = verts = zero = micro = bad = 0
    for mesh in data["meshes"]:
        for primitive in mesh["primitives"]:
            if primitive.get("mode", 4) != 4:
                raise ValueError(f"{path}: non-triangle geometry")
            v = attr(primitive["attributes"]["POSITION"]).astype("d")
            n = attr(primitive["attributes"]["NORMAL"]).astype("d")
            indices = attr(primitive["indices"]).reshape((-1, 3))
            if (v.shape != n.shape or not np.isfinite(v).all() or not np.isfinite(n).all()
                    or indices.dtype.kind != "u" or np.max(indices) >= len(v)):
                raise ValueError(f"{path}: nonfinite/malformed buffers or out-of-range indices")
            p = v[indices]
            # Cross product is twice triangle area (in local GLB units).
            a = np.linalg.norm(np.cross(p[:, 1]-p[:, 0], p[:, 2]-p[:, 0]), axis=1)
            tris += len(indices)
            verts += len(v)
            zero += int(np.count_nonzero(a <= 1e-15))
            micro += int(np.count_nonzero(a <= 1e-11))
            bad += int(np.count_nonzero(np.linalg.norm(n, axis=1) < .5))
    trans = sum(m.get("alphaMode", "OPAQUE") != "OPAQUE" for m in data.get("materials", []))
    nodes = {}
    for node in data["nodes"]:
        name = node["name"]
        if name in nodes:
            raise ValueError(f"{path}: duplicate node name: {name}")
        nodes[name] = {k: node[k] for k in ("translation", "rotation", "scale", "matrix") if k in node}
        nodes[name]["children"] = sorted(data["nodes"][i]["name"] for i in node.get("children", []))
    return dict(triangles=tris, vertices=verts, zero_area=zero, micro=micro,
                bad_normal=bad, nonopaque=trans), nodes


def run():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, help="V6.4 project root containing assets/")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()
    project = Path(__file__).resolve().parents[1]
    results = {}
    errors = 0
    for folder, catalog in SETS.items():
        for name in catalog.split():
            asset = Path("assets") / folder / (name+".glb")
            stats, nodes = read(project/asset)
            if args.baseline and name != "gannet":
                old, original = read(args.baseline/asset)
                stats.update(old_triangles=old["triangles"], old_zero_area=old["zero_area"],
                             matching_nodes=(nodes == original))
                errors += int(nodes != original)
            errors += int(any(stats[k] for k in ("zero_area", "bad_normal", "nonopaque")))
            results[name] = stats
            if not args.json:
                print(f"{name:11s} {stats['triangles']:6d} tris  "
                      f"degenerate {stats['zero_area']}  bad normals {stats['bad_normal']}  "
                      f"transparent {stats['nonopaque']}  nodes {stats.get('matching_nodes','n/a')}")
    if args.json:
        print(json.dumps(results, indent=2))
    else:
        print(f"V7 CHARACTER: {len(results)} catalog files; errors {errors}")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(run())
