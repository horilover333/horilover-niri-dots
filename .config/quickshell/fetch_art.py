#!/usr/bin/env python3
import base64, shutil, subprocess, sys, urllib.request
from pathlib import Path

if len(sys.argv) < 2 or not sys.argv[1]:
    raise SystemExit(0)

u = sys.argv[1]
raw_p = Path("/tmp/qs_art_raw")
dst_p = Path("/tmp/qs_art.png")

try:
    if u.startswith("data:"):
        raw_p.write_bytes(base64.b64decode(u.split(",", 1)[1]))
    elif u.startswith("file://"):
        src = Path(u[7:])
        if src.exists():
            raw_p.write_bytes(src.read_bytes())
    elif u.startswith("http"):
        req = urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"})
        raw_p.write_bytes(urllib.request.urlopen(req, timeout=6).read())
    else:
        raise SystemExit(0)

    converted = False
    if shutil.which("ffmpeg"):
        r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw_p), "-frames:v", "1", str(dst_p)])
        converted = (r.returncode == 0 and dst_p.exists())
    if not converted and shutil.which("magick"):
        r = subprocess.run(["magick", str(raw_p), str(dst_p)])
        converted = (r.returncode == 0 and dst_p.exists())
    if not converted:
        from PIL import Image
        Image.open(raw_p).convert("RGBA").save(dst_p, "PNG")
        converted = True

    if converted:
        print("ok")
except Exception:
    pass
