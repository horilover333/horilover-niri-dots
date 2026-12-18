import json, shutil, subprocess

cmd = ["checkupdates"] if shutil.which("checkupdates") else ["pacman", "-Qu"]
try:
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=15)
    lines = [x.strip() for x in r.stdout.splitlines() if x.strip()]
except Exception:
    lines = []

print(json.dumps({
    "count": len(lines),
    "items": lines[:12]
}))
