#!/usr/bin/env python3
import sys, json, subprocess, re

import os
LANG = open("$HOME/.config/quickshell/ui_lang").read().strip() if os.path.exists("$HOME/.config/quickshell/ui_lang") else "ru"
CFG = "$HOME/.config/niri/config.kdl"

def get_outputs():
    try:
        out = subprocess.check_output(["niri", "msg", "-j", "outputs"], text=True)
        data = json.loads(out)
        res = []
        for name, info in data.items():
            cur = info.get("current_mode")
            modes = info.get("modes", [])
            exact_cur = "1920x1080@60.000"
            if cur is not None and cur < len(modes):
                m = modes[cur]
                exact_cur = f"{m['width']}x{m['height']}@{m['refresh_rate']/1000:.3f}"
            uniq_modes = []
            seen = set()
            for m in modes:
                mw, mh = m["width"], m["height"]
                mhz_exact = f"{m['refresh_rate']/1000:.3f}"
                mhz_round = round(m["refresh_rate"] / 1000)
                short_key = f"{mw}x{mh}@{mhz_round}"
                if short_key not in seen:
                    seen.add(short_key)
                    uniq_modes.append(f"{mw}x{mh}@{mhz_exact}")
            log = info.get("logical", {})
            px, py, lw = log.get("x", 0), log.get("y", 0), log.get("width", 1920)
            res.append(f"{name}|{exact_cur}|{px}|{py}|{lw}|{",".join(uniq_modes[:12])}")
        return chr(10).join(res)
    except Exception:
        return ""

def set_output_pos(name, side):
    out = json.loads(subprocess.check_output(["niri", "msg", "-j", "outputs"], text=True))
    main_w = 2560
    sel_w = 1920
    for k, v in out.items():
        if k != name:
            main_w = v.get("logical", {}).get("width", 2560)
        else:
            sel_w = v.get("logical", {}).get("width", 1920)
    x = -sel_w if side == "left" else (main_w if side == "right" else 0)
    y = 0
    subprocess.run(["niri", "msg", "output", name, "position", "set", str(x), str(y)], check=False)
    txt = open(CFG).read()
    block_re = re.compile(rf"output\s+\"{re.escape(name)}\"\s*\{{(.*?)\}}", re.S)
    m = block_re.search(txt)
    if m:
        inner = m.group(1)
        if "position " in inner:
            inner = re.sub(r"position\s+x=-?\d+\s+y=-?\d+", f"position x={x} y={y}", inner)
        else:
            inner += chr(10) + f"    position x={x} y={y}" + chr(10)
        txt = txt[:m.start(1)] + inner + txt[m.end(1):]
    else:
        txt += chr(10) + f"output \"{name}\" {{" + chr(10) + f"    position x={x} y={y}" + chr(10) + "}" + chr(10)
    open(CFG, "w").write(txt)

def set_output_mode(name, mode):
    subprocess.run(["niri", "msg", "output", name, "mode", mode], check=False)
    txt = open(CFG).read()
    block_re = re.compile(rf"output\s+\"{re.escape(name)}\"\s*\{{(.*?)\}}", re.S)
    m = block_re.search(txt)
    if m:
        inner = m.group(1)
        if "mode " in inner:
            inner = re.sub(r"mode\s+\"[^\"]+\"", f"mode \"{mode}\"", inner)
        else:
            inner += chr(10) + f"    mode \"{mode}\"" + chr(10)
        txt = txt[:m.start(1)] + inner + txt[m.end(1):]
    else:
        txt += chr(10) + f"output \"{name}\" {{" + chr(10) + f"    mode \"{mode}\"" + chr(10) + "}" + chr(10)
    open(CFG, "w").write(txt)

def get_autostart():
    txt = open(CFG).read()
    builtins = [
        ("qs", "Top Bars & Dynamic Island (Quickshell)" if LANG == "en" else "Верхние панели и островок (Quickshell)", "spawn-at-startup \"qs\""),
        ("waybar", "Right System Bar (Waybar)" if LANG == "en" else "Системная панель справа (Waybar)", "spawn-at-startup \"waybar\""),
        ("mako", "Material 3 Notifications (Mako)" if LANG == "en" else "Уведомления Material 3 (Mako)", "spawn-at-startup \"mako\""),
        ("cliphist", "Clipboard History (Cliphist)" if LANG == "en" else "История буфера обмена (Cliphist)", "spawn-at-startup \"wl-paste\" \"--type\" \"text\" \"--watch\" \"cliphist\" \"store\""),
        ("awww", "Live Wallpaper Daemon (awww-daemon)" if LANG == "en" else "Движок живых обоев (awww-daemon)", "spawn-at-startup \"awww-daemon\"")
    ]
    res = []
    known_cmds = [b[2] for b in builtins]
    for aid, title, cmd in builtins:
        active = any(cmd in l.strip() and not l.strip().startswith("//") for l in txt.splitlines())
        res.append(f"{aid}|{title}|{1 if active else 0}|0")
    for idx, line in enumerate(txt.splitlines()):
        s = line.strip()
        clean = re.sub(r"^//\s*", "", s)
        if clean.startswith("spawn-at-startup ") and not any(k in clean for k in known_cmds):
            if "wl-paste" in clean or "nm-applet" in clean or "polkit" in clean:
                continue
            active = not s.startswith("//")
            label = clean.replace("spawn-at-startup ", "").replace("\"", "")
            res.append(f"custom:{idx}|{label}|{1 if active else 0}|1")
    return chr(10).join(res)

def toggle_autostart(aid):
    txt = open(CFG).read()
    lines = txt.splitlines()
    if aid.startswith("custom:"):
        idx = int(aid.split(":")[1])
        if 0 <= idx < len(lines):
            s = lines[idx].strip()
            lines[idx] = re.sub(r"^\s*//\s*", "", lines[idx]) if s.startswith("//") else "// " + lines[idx]
        open(CFG, "w").write(chr(10).join(lines) + chr(10))
        return
    mapping = {
        "qs": "spawn-at-startup \"qs\"",
        "waybar": "spawn-at-startup \"waybar\"",
        "mako": "spawn-at-startup \"mako\"",
        "cliphist": "spawn-at-startup \"wl-paste\" \"--type\" \"text\" \"--watch\" \"cliphist\" \"store\"",
        "awww": "spawn-at-startup \"awww-daemon\""
    }
    cmd = mapping.get(aid)
    if not cmd:
        return
    found = False
    for i, line in enumerate(lines):
        s = line.strip()
        if cmd in s:
            found = True
            lines[i] = re.sub(r"^\s*//\s*", "", line) if s.startswith("//") else "// " + line
    if not found:
        lines.append(cmd)
    open(CFG, "w").write(chr(10).join(lines) + chr(10))

def add_autostart(cmd_str):
    parts = [f"\"{x}\"" for x in cmd_str.strip().split()]
    if not parts:
        return
    line = "spawn-at-startup " + " ".join(parts)
    txt = open(CFG).read()
    if line not in txt:
        txt += chr(10) + line + chr(10)
        open(CFG, "w").write(txt)
    subprocess.run(["niri", "validate"], check=False)

def del_autostart(aid):
    if not aid.startswith("custom:"):
        return
    idx = int(aid.split(":")[1])
    lines = open(CFG).read().splitlines()
    if 0 <= idx < len(lines):
        lines.pop(idx)
        open(CFG, "w").write(chr(10).join(lines) + chr(10))

if len(sys.argv) > 1:
    c = sys.argv[1]
    if c == "outputs":
        print(get_outputs())
    elif c == "pos" and len(sys.argv) >= 4:
        set_output_pos(sys.argv[2], sys.argv[3])
    elif c == "mode" and len(sys.argv) >= 4:
        set_output_mode(sys.argv[2], sys.argv[3])
    elif c == "autostart":
        print(get_autostart())
    elif c == "toggle_as" and len(sys.argv) >= 3:
        toggle_autostart(sys.argv[2])
    elif c == "add_as" and len(sys.argv) >= 3:
        add_autostart(sys.argv[2])
    elif c == "del_as" and len(sys.argv) >= 3:
        del_autostart(sys.argv[2])
