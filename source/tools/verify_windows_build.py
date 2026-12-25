"""Validate Windows x64 game packaging and optionally extract its Godot data."""
import argparse
import hashlib
import os
from pathlib import Path
import struct
import tempfile

def at(handle, offset, length):
    if offset < 0:
        raise ValueError("Negative executable offset")
    handle.seek(offset)
    data = handle.read(length)
    if len(data)!=length: raise ValueError("Truncated executable")
    return data

def require(ok, name):
    if not ok: raise ValueError(name)

def directory(handle, start, size):
    # Godot 4.5.1 unencrypted standard export (PACK_FORMAT_VERSION_V3).
    # Format reference:
    # https://raw.githubusercontent.com/godotengine/godot/4.5.1-stable/core/io/file_access_pack.cpp
    _, version, major, minor, _, flags, base, index = struct.unpack(
        "<4sIIIIIQQ", at(handle, start, 40))
    require((version, major, minor, flags) == (3, 4, 5, 2),
            "Not the expected unencrypted Godot 4.5 pack format")
    require(40 <= base <= index <= size-4, "Invalid packed file/directory boundary")
    count, = struct.unpack("<I", at(handle, start+index, 4))
    cursor = index+4
    require(0 < count <= (size-cursor)//41, "Invalid packed resource count")
    names = set()
    entries = []
    for _ in range(count):
        require(cursor+4 <= size, "Truncated packed directory")
        path_len, = struct.unpack("<I", at(handle, start+cursor, 4))
        cursor += 4
        require(0 < path_len <= min(16384, size-cursor-36), "Invalid packed resource path length")
        path = at(handle, start+cursor, path_len).rstrip(b"\0").decode("utf-8")
        cursor += path_len
        require(bool(path) and "\0" not in path and path not in names, "Invalid or duplicate packed resource path")
        names.add(path)
        off, length, expected, file_flags = struct.unpack("<QQ16sI", at(handle, start+cursor, 36))
        cursor += 36
        require(file_flags == 0 and off+length <= index-base, f"Invalid packed resource extent: {path}")
        entries.append((off, length, expected, path))
    require({"project.binary", "main.tscn.remap"} <= names, "Missing project or main-scene resource")
    # The embedded directory records a checksum per source item. Verify all
    # compiled resources, including those not eagerly loaded by a menu boot.
    for off, length, expected, path in sorted(entries):
        handle.seek(start+base+off)
        digest = hashlib.md5(usedforsecurity=False)
        while length:
            chunk = handle.read(min(length, 1024*1024))
            require(bool(chunk), f"Truncated packed resource: {path}")
            digest.update(chunk)
            length -= len(chunk)
        require(digest.digest() == expected, f"Packed resource checksum mismatch: {path}")
    return count

p=argparse.ArgumentParser(description=__doc__)
p.add_argument("executable", type=Path)
p.add_argument("--extract", type=Path)
args=p.parse_args()
if args.extract and args.extract.resolve()==args.executable.resolve():
    p.error("Extraction must not overwrite executable")
with args.executable.open("rb") as handle:
    length=os.fstat(handle.fileno()).st_size
    require(at(handle,0,2)==b"MZ","Missing DOS header")
    pe,=struct.unpack("<I",at(handle,60,4))
    require(at(handle,pe,4)==b"PE\0\0","Missing PE signature")
    machine, sections, _, _, _, opt_size, _=struct.unpack("<HHIIIHH",at(handle,pe+4,20))
    require(machine==0x8664 and opt_size>=70 and 0<sections<96,"Not PE32+ x64")
    opt=pe+24
    require(struct.unpack("<H",at(handle,opt,2))[0]==0x020B,"Not PE32+")
    require(struct.unpack("<H",at(handle,opt+68,2))[0]==2,"Not a graphical Windows executable")
    size,end=struct.unpack("<Q4s",at(handle,length-12,12))
    start=length-size-12
    require(size>=40 and start>=opt+opt_size+sections*40 and end==b"GDPC" and at(handle,start,4)==b"GDPC","Missing embedded Godot pack")
    hits=[]
    for i in range(sections):
        name, _, _, on_disk, offset=struct.unpack_from("<8sIIII",at(handle,opt+opt_size+i*40,40))
        if name.rstrip(b"\0")==b"pck": hits.append((offset,on_disk))
    require(len(hits)==1 and hits[0][0]<=start<hits[0][0]+8 and hits[0][0]+hits[0][1]==length,"Invalid PCK PE section")
    resources = directory(handle, start, size)
    if args.extract:
        fd,tmp=tempfile.mkstemp(dir=args.extract.parent,prefix=args.extract.name+"-",suffix=".partial")
        try:
            with os.fdopen(fd,"wb") as out:
                off=start
                while off<length-12:
                    block=at(handle,off,min(1024*1024,length-12-off))
                    out.write(block)
                    off+=len(block)
            os.replace(tmp,args.extract)
        finally:
            if os.path.exists(tmp): os.unlink(tmp)
    handle.seek(0)
    h=hashlib.sha256()
    for block in iter(lambda:handle.read(1024*1024),b""): h.update(block)
print(f"{args.executable.name}: Windows x64 GUI, embedded pack {size:,} bytes, {resources:,} resources checked")
print(f"SHA256: {h.hexdigest()}")
