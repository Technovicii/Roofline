#!/usr/bin/env python3
"""Compare matched source/candidate gameplay captures, not an 'art score'.

Capture at the same state, camera and native window size. Pass rectangles in
pixels as name:x,y,width,height. Keep view/motion decisions grounded in the
original images; headless/llvmpipe measurements cannot predict Windows FPS.
Requires Pillow and NumPy only for this optional art QA utility.
"""
import argparse
from pathlib import Path
import json
import numpy as np
from PIL import Image


def rgba(path):
    with Image.open(path) as image:
        pixels = np.asarray(image.convert("RGBA"))
        if np.any(pixels[:, :, 3] != 255):
            raise ValueError(f"Expected an opaque gameplay capture: {path.name}")
        return pixels[:, :, :3]


def parse_region(value):
    try:
        name, coords = value.split(":", 1)
        box = tuple(int(part) for part in coords.split(","))
        if not name or len(box) != 4:
            raise ValueError
        return name, box
    except ValueError as exc:
        raise argparse.ArgumentTypeError("Use region:x,y,width,height") from exc


def levels(rgb):
    y = rgb @ np.array([0.2126, 0.7152, 0.0722])
    if min(y.shape) > 1:
        edge = (np.abs(np.diff(y, axis=0)).mean() + np.abs(np.diff(y, axis=1)).mean())/2
    else:
        edge = 0
    return {
        "brightness_percentiles_0_to_255": [round(float(v), 3) for v in np.percentile(y, (5, 25, 50, 75, 95))],
        "near_black_percent": round(float(np.mean(y < 10)*100), 3),
        "all_channels_near_white_percent": round(float(np.mean(np.all(rgb >= 248, axis=2))*100), 3),
        "mean_adjacent_pixel_contrast": round(float(edge), 3),
    }


def compare(base, candidate, regions):
    if base.shape != candidate.shape:
        raise ValueError("Capture resolutions differ. Compare the same viewport/crop before measuring.")
    h, w, _ = base.shape
    results = {}
    for name, (x, y, dx, dy) in regions or [("frame", (0,0,w,h))]:
        if name in results or x < 0 or y < 0 or dx < 1 or dy < 1 or x+dx > w or y+dy > h:
            raise ValueError(f"Invalid or duplicate region: {name}")
        a = base[y:y+dy, x:x+dx]
        b = candidate[y:y+dy, x:x+dx]
        larger = np.max(np.abs(a.astype(np.int16)-b.astype(np.int16)), axis=2)
        results[name] = {"pixels": dx*dy, "unchanged_percent": round(float(np.mean(larger==0)*100), 3),
                         "baseline": levels(a), "candidate": levels(b)}
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("--region", action="append", type=parse_region)
    args = parser.parse_args()
    print(json.dumps(compare(rgba(args.baseline), rgba(args.candidate), args.region), ensure_ascii=False))


if __name__ == "__main__":
    main()
