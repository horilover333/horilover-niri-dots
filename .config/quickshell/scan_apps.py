#!/usr/bin/env python3
import configparser, os, re
from pathlib import Path

dirs = [Path("/usr/share/applications"), Path.home() / ".local/share/applications"]
seen = set()
apps = []

for d in dirs:
    if not d.exists(): continue
    for f in d.glob("*.desktop"):
        if f.name in seen: continue
        seen.add(f.name)
        cp = configparser.ConfigParser(interpolation=None)
        try:
            cp.read(f, encoding="utf-8")
            if "Desktop Entry" not in cp: continue
            de = cp["Desktop Entry"]
            if de.get("Type") != "Application": continue
            if de.getboolean("NoDisplay", False) or de.getboolean("Hidden", False): continue
            name = de.get("Name", "").strip()
            exe = de.get("Exec", "").strip()
            if not name or not exe: continue
            exe = re.sub(r"%[fFuUdDnNickvm]", "", exe).strip()
            comment = de.get("Comment", de.get("GenericName", "")).strip()
            icon = de.get("Icon", "").strip()
            apps.append((name, comment, icon, exe))
        except Exception:
            pass

apps.sort(key=lambda x: x[0].lower())
for a in apps:
    print(f"{a[0]}	{a[1]}	{a[2]}	{a[3]}")
