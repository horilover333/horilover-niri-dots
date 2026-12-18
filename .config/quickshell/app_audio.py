#!/usr/bin/env python3
import re, subprocess

try:
    out = subprocess.check_output(["pactl", "list", "sink-inputs"], text=True, stderr=subprocess.DEVNULL)
except Exception:
    out = ""

for blk in out.split("Sink Input #")[1:]:
    idx = blk.splitlines()[0].strip()
    m_vol = re.search(r"Volume:.*?(\d+)%", blk)
    m_app = re.search(r'application\.name = "(.*?)"', blk)
    m_med = re.search(r'media\.name = "(.*?)"', blk)
    name = m_app.group(1) if m_app else (m_med.group(1) if m_med else f"App #{idx}")
    vol = int(m_vol.group(1)) if m_vol else 100
    print(f"{idx}	{name}	{min(100, vol)}")
