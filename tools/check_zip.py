"""Zips the web build and checks it against the jam's and itch.io's limits."""
import pathlib
import sys
import zipfile

source, target = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
MB = 1_000_000
ARCHIVES = {".zip", ".rar", ".7z", ".tar", ".gz", ".iso", ".dmg", ".img"}

with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as out:
    for path in sorted(p for p in source.rglob("*") if p.is_file()):
        out.write(path, path.relative_to(source))

files = zipfile.ZipFile(target).infolist()
size = target.stat().st_size
checks = {
    "index.html at the top": any(f.filename == "index.html" for f in files),
    "game data included": any(f.filename == "index.pck" and f.file_size for f in files),
    "under 100 MB (our target; the jam allows 512 MiB)": size < 100 * MB,
    "1,000 files or fewer (itch.io)": len(files) <= 1000,
    "under 500 MB unpacked (itch.io)": sum(f.file_size for f in files) < 500 * MB,
    "every file under 200 MB (itch.io)": all(f.file_size < 200 * MB for f in files),
    "paths of 240 characters or fewer (itch.io)": all(len(f.filename) <= 240 for f in files),
    "no nested archives (jam)": not any(pathlib.Path(f.filename).suffix.lower() in ARCHIVES for f in files),
    "no file expands over 200 times (jam)": all(f.file_size <= 200 * max(f.compress_size, 1) for f in files),
}
for name, passed in checks.items():
    print("ok  " if passed else "FAIL", name)
print(f"{target}: {size / MB:.1f} MB, {len(files)} files")
sys.exit(0 if all(checks.values()) else 1)
