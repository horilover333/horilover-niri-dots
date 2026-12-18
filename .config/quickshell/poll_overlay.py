#!/usr/bin/env python3
import json, subprocess
from pathlib import Path

try:
    ov = subprocess.check_output(["niri", "msg", "-j", "overview-state"], text=True, stderr=subprocess.DEVNULL)
    if json.loads(ov).get("is_open", False):
        cmd_file = Path("/tmp/qs_overlay.cmd")
        if cmd_file.exists():
            cmd_file.write_text("")
        print("CLOSE_OVERVIEW|")
        raise SystemExit(0)
except SystemExit:
    raise
except Exception:
    pass

cmd_file = Path("/tmp/qs_overlay.cmd")
if not cmd_file.exists() or cmd_file.stat().st_size == 0:
    raise SystemExit(0)

cmd = cmd_file.read_text().strip()
cmd_file.write_text("")

out_name = ""
try:
    raw = subprocess.check_output(["niri", "msg", "-j", "focused-output"], text=True, stderr=subprocess.DEVNULL)
    out_name = json.loads(raw).get("name", "")
except Exception:
    pass

print(f"{cmd}|{out_name}")
