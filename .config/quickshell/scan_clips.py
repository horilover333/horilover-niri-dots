#!/usr/bin/env python3
import json, subprocess

items = []
try:
    out = subprocess.check_output(["cliphist", "list"], text=True, stderr=subprocess.DEVNULL)
    for line in out.splitlines()[:60]:
        if "	" not in line:
            continue
        cid, prev = line.split("	", 1)
        prev = prev.strip()
        is_img = prev.startswith("[[ binary data")
        items.append({"clipId": cid, "preview": prev, "isImage": is_img})
except Exception:
    pass

print(json.dumps(items, ensure_ascii=False))
