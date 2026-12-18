#!/usr/bin/env python3
import subprocess
from pathlib import Path

cur = ""
try:
    o = subprocess.check_output(["awww", "query"], text=True, stderr=subprocess.DEVNULL)
    if "image:" in o:
        cur = o.split("image:", 1)[1].splitlines()[0].strip()
except Exception:
    pass

if cur:
    print(f"CURRENT	{cur}")

d = Path.home() / "Pictures/wallpapers"
exts = {".jpg", ".jpeg", ".png", ".webp"}
if d.exists():
    for f in sorted(d.iterdir(), key=lambda x: x.name.lower()):
        if f.is_file() and f.suffix.lower() in exts:
            print(f"{f.name}	{f}")
