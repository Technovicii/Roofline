#!/usr/bin/env python3
"""Exercise one release ZIP's actual Windows game data in local Godot.

Uses only the archived harness and embedded pack, not the live project.
Run with GODOT=/path/to/godot and optionally ROOFLINE_EXPORT_TESTS or
ROOFLINE_ACCEPT_LOG_DIR; this does not natively execute the Windows binary.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import tempfile
from zipfile import ZipFile

from check_windows_release_paths import verify_windows_paths

ALWAYS = {
    "Roofline.exe",
    "SHA256SUMS.txt",
    "source/tools/accept_exported.sh",
    "source/tools/verify_windows_build.py",
}
SCRIPT = re.compile(r"source/tests/[a-zA-Z0-9_]+[.]gd")


def accept_with_jobs(work, jobs):
    harness = work/"source/tools/accept_exported.sh"
    command = ["bash", str(harness), str(work/"Roofline.exe")]
    base_environment = os.environ.copy()
    log_dir = base_environment.get("ROOFLINE_ACCEPT_LOG_DIR")
    if log_dir:
        base_environment["ROOFLINE_ACCEPT_LOG_DIR"] = str(Path(log_dir).resolve())
    if jobs == 1:
        return subprocess.run(command, env=base_environment).returncode
    if base_environment.get("ROOFLINE_NATIVE_ACCEPT", "0") != "0":
        raise ValueError("Run graphics validation serially; --jobs is headless-only.")
    if "ROOFLINE_ACCEPT_SHARD" not in harness.read_text(encoding="utf-8"):
        raise ValueError("This archive predates partitioned validation. Omit --jobs.")
    if not log_dir:
        raise ValueError("Set ROOFLINE_ACCEPT_LOG_DIR for parallel logs you can inspect.")
    logs = Path(log_dir).resolve()
    logs.mkdir(parents=True, exist_ok=True)

    def shard(index):
        env = base_environment.copy()
        env["ROOFLINE_ACCEPT_SHARD"] = f"{index}/{jobs}"
        env["ROOFLINE_ACCEPT_LOG_DIR"] = str(logs/f"shard-{index:02d}")
        result = logs/f"shard-{index:02d}.txt"
        with result.open("w", encoding="utf-8") as combined:
            rc = subprocess.run(command, env=env, stdout=combined, stderr=subprocess.STDOUT).returncode
        with result.open(encoding="utf-8", errors="replace") as combined:
            highlights = [line.strip() for line in combined
                          if line.startswith(("Exported V6.4", "Headless/native acceptance plan",
                                              "Missing acceptance script"))]
        return index, rc, result, highlights

    with ThreadPoolExecutor(max_workers=jobs) as pool:
        results = list(pool.map(shard, range(1,jobs+1)))
    for index, rc, result, highlights in results:
        print(f"Shard {index}/{jobs}: exit {rc}; report {result}", flush=True)
        for line in highlights:
            print(line, flush=True)
    return int(any(rc != 0 for _, rc, _, _ in results))


def run(archive, jobs=1):
    with tempfile.TemporaryDirectory(prefix="roofline-exact-release-") as tmp:
        work = Path(tmp)
        with ZipFile(archive) as z:
            names = [member.filename for member in z.infolist() if not member.is_dir()]
            if len(names) != len(set(names)):
                raise ValueError("Duplicate file entries in the release archive")
            verify_windows_paths(names)
            missing = ALWAYS - set(names)
            if missing:
                raise ValueError(f"Missing archive files: {sorted(missing)}")
            for name in names:
                if name not in ALWAYS and not SCRIPT.fullmatch(name):
                    continue
                # No archive symlinks or unrecognized names are materialized.
                output = work.joinpath(*PurePosixPath(name).parts)
                output.parent.mkdir(parents=True, exist_ok=True)
                with z.open(name) as source, output.open("wb") as target:
                    shutil.copyfileobj(source, target, length=1024 * 1024)
        sums = (work / "SHA256SUMS.txt").read_text(encoding="ascii")
        if not re.fullmatch(r"[0-9a-f]{64}  Roofline[.]exe\n?", sums):
            raise ValueError("Invalid archive SHA256SUMS.txt")
        subprocess.run(["sha256sum", "--check", "--strict", "SHA256SUMS.txt"],
                       cwd=work, check=True)
        return accept_with_jobs(work, jobs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--jobs", type=int, choices=range(1,9), default=1,
                        help="Headless independent groups; requires ROOFLINE_ACCEPT_LOG_DIR.")
    args = parser.parse_args()
    raise SystemExit(run(args.archive.resolve(strict=True), args.jobs))
