"""Check a portable Windows release and extract its exact embedded Godot data."""
import argparse
import hashlib
import struct
from pathlib import Path
p = argparse.ArgumentParser(description=__doc__)
p.add_argument("executable", type=Path)
p.add_argument("--extract", type=Path)
a = p.parse_args()
image = a.executable.read_bytes()
assert image[:2] == b"MZ"
pe = struct.unpack_from("<I", image, 0x3c)[0]
assert image[pe:pe+4] == b"PE\0\0"
machine, sections, _, _, _, opt_size, _ = struct.unpack_from("<HHIIIHH", image, pe+4)
assert machine == 0x8664, "Not Windows x64"
opt = pe + 24
assert struct.unpack_from("<H", image, opt)[0] == 0x020b
assert struct.unpack_from("<H", image, opt+68)[0] == 2, "Not Windows GUI subsystem"
assert image[-4:] == b"GDPC"
pack_size = struct.unpack_from("<Q", image, len(image)-12)[0]
start = len(image)-12-pack_size
assert image[start:start+4] == b"GDPC"
entries = []
for i in range(sections):
    name, _, _, on_disk, offset = struct.unpack_from("<8sIIII", image, opt+opt_size+i*40)
    if name.rstrip(b"\0") == b"pck":
        entries.append((offset, on_disk))
assert len(entries) == 1 and entries[0][0] <= start < entries[0][0]+entries[0][1]
if a.extract:
    a.extract.write_bytes(image[start:-12])
print(f"{a.executable.name}: Windows x64 GUI, embedded pack {pack_size:,} bytes")
print(f"SHA256: {hashlib.sha256(image).hexdigest()}")
