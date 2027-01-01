"""Shows what fills the browser build, and warns about waste. tools/build.sh runs it after every export.

  python3 tools/size_report.py [builds/web/index.pck] [lines]
Zipped is what players download. GPU is what a picture takes in graphics memory, with its small copies.
"""
import collections
import hashlib
import pathlib
import re
import struct
import sys
import zlib

MB = 1_000_000
# A single file above these gets a warning, not an error. Music is long, so it may be larger.
ZIPPED_LIMIT, MUSIC_LIMIT, GPU_LIMIT = 1.0 * MB, 1.5 * MB, 12 * MB


def read_pack(path):
    """Every file in a Godot 4 pack: name and bytes."""
    data = path.read_bytes()
    magic, version = struct.unpack_from("<4sI", data)
    if magic != b"GDPC" or version < 2:
        sys.exit(f"{path} is not a Godot 4 pack")
    flags, base = struct.unpack_from("<IQ", data, 20)
    at = struct.unpack_from("<Q", data, 32)[0] if version >= 3 else 96
    count = struct.unpack_from("<I", data, at)[0]
    at += 4
    for _ in range(count):
        length = struct.unpack_from("<I", data, at)[0]
        name = data[at + 4:at + 4 + length].rstrip(b"\0").decode()
        at += 4 + length
        offset, size = struct.unpack_from("<QQ", data, at)
        at += 36
        offset += base if flags & 2 else 0
        yield name, data[offset:offset + size]


def gpu_bytes(name, data):
    """Pictures only, kept uncompressed by our import settings: four bytes a pixel, and a third more for the smaller copies."""
    if name.endswith(".ctex") and data[:4] == b"GST2":
        width, height = struct.unpack_from("<II", data, 8)
        return width * height * 4 * 4 // 3
    if name.endswith(".ctexarray") and data[:4] == b"GSTL":
        layers = struct.unpack_from("<I", data, 8)[0]
        width, height = struct.unpack_from("<HH", data, 40)
        return width * height * layers * 4 * 4 // 3
    return 0


pack = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "builds/web/index.pck")
lines = int(sys.argv[2]) if len(sys.argv) > 2 else 12
rows, same = [], collections.defaultdict(list)
for name, data in read_pack(pack):
    shown = re.sub(r"-[0-9a-f]{32}(?=\.)", "", name.replace(".godot/imported/", ""))
    rows.append((len(zlib.compress(data, 6)), gpu_bytes(name, data), shown))
    if len(data) > 2000:
        same[hashlib.sha256(data).digest()].append((shown, len(data)))
rows.sort(reverse=True)

print(f"{'zipped MB':>10} {'GPU MB':>7}")
for zipped, gpu, name in rows[:lines]:
    print(f"{zipped / MB:10.2f} {gpu / MB or 0:7.1f}  {name}")
print(f"{sum(r[0] for r in rows) / MB:10.2f} {sum(r[1] for r in rows) / MB:7.1f}  all {len(rows)} game files (the engine adds about 10 MB)")
for zipped, gpu, name in rows:
    limit = MUSIC_LIMIT if name.endswith((".oggvorbisstr", ".mp3str")) else ZIPPED_LIMIT
    if zipped > limit:
        print(f"HEAVY  {name}: {zipped / MB:.1f} MB zipped")
    if gpu > GPU_LIMIT:
        print(f"HEAVY  {name}: {gpu / MB:.0f} MB of graphics memory")
for copies in same.values():
    if len(copies) > 1:
        print(f"COPIES {' = '.join(c[0] for c in copies)}: {copies[0][1] * (len(copies) - 1) / MB:.2f} MB wasted")
