#!/usr/bin/env python3
"""Check Windows-extraction compatibility of every archived file name."""
import re
import sys
import unicodedata
from zipfile import ZipFile

_INVALID = re.compile(r'[<>:"\\|?*\x00-\x1f]')
_DEVICE = re.compile(r'(?:CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[1-9¹²³]|LPT[1-9¹²³])', re.I)


def verify_windows_paths(names):
    inspected = {}
    longest = (0, "")
    for name in names:
        if not name or name.startswith("/") or name.endswith("/"):
            raise ValueError(f"Expected a relative file path: {name!r}")
        parts = name.split("/")
        for part in parts:
            if (not part or part.endswith((".", " ")) or _INVALID.search(part)
                    or _DEVICE.fullmatch(part.split(".", 1)[0].rstrip(" "))):
                raise ValueError(f"Windows can't extract the path {name!r}")
            if len(part.encode("utf-16-le")) // 2 > 255:
                raise ValueError(f"Windows path component exceeds 255 UTF-16 units: {name!r}")
        full = len(name.encode("utf-16-le")) // 2
        longest = max(longest, (full, name))
        for end in range(1, len(parts) + 1):
            prefix = "/".join(parts[:end])
            is_file = end == len(parts)
            key = unicodedata.normalize("NFC", prefix).casefold()
            prior = inspected.setdefault(key, (prefix, is_file))
            if prior != (prefix, is_file):
                raise ValueError(f"Windows paths conflict: {prior[0]!r} and {prefix!r}")
    return longest


if __name__ == "__main__":
    with ZipFile(sys.argv[1]) as z:
        names = [info.filename for info in z.infolist() if not info.is_dir()]
        if len(names) != len(set(names)):
            raise ValueError("The archive contains duplicate file entries")
        length, name = verify_windows_paths(names)
        print(f"Windows extraction paths verified: {len(names)} files; max relative UTF-16 length {length}: {name}")
