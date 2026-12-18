#!/usr/bin/env python3
import json, subprocess

try:
    win = json.loads(subprocess.check_output(["niri", "msg", "-j", "focused-window"], text=True, stderr=subprocess.DEVNULL))
    if not win:
        print("0")
        raise SystemExit(0)
    if win.get("is_fullscreen") is True:
        print("1")
        raise SystemExit(0)
    w_size = win.get("layout", {}).get("window_size") or []
    outs = json.loads(subprocess.check_output(["niri", "msg", "-j", "outputs"], text=True, stderr=subprocess.DEVNULL))
    for o in outs.values():
        logical = o.get("logical") or {}
        if w_size and logical.get("width") == w_size[0] and logical.get("height") == w_size[1]:
            print("1")
            raise SystemExit(0)
except SystemExit:
    raise
except Exception:
    pass
print("0")
