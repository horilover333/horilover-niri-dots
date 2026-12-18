#!/usr/bin/env python3
import re, subprocess

log_path = "/tmp/qs_notifs.log"
open(log_path, "a").close()

p = subprocess.Popen(
    ["dbus-monitor", "--session", "--monitor", "type='method_call',interface='org.freedesktop.Notifications',member='Notify'"],
    stdout=subprocess.PIPE,
    text=True
)
strs = []
done = True
pat = re.compile(r'string "(.*)"')
for line in p.stdout:
    if "member=Notify" in line:
        strs = []
        done = False
    elif not done and 'string "' in line:
        m = pat.search(line)
        if m:
            strs.append(m.group(1))
        if len(strs) == 4:
            with open(log_path, "a", encoding="utf-8") as f:
                f.write(strs[0] + chr(9) + strs[2] + chr(9) + strs[3] + chr(10))
            done = True
