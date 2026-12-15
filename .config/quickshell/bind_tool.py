#!/usr/bin/env python3
import sys, re, subprocess

import os
LANG = open("$HOME/.config/quickshell/ui_lang").read().strip() if os.path.exists("$HOME/.config/quickshell/ui_lang") else "ru"
CFG = "$HOME/.config/niri/config.kdl"

ACTIONS = [
    ("launcher", "App Launcher" if LANG == "en" else "Меню запуска приложений", 'spawn "fuzzel"'),
    ("clip", "Clipboard History" if LANG == "en" else "История буфера обмена", 'spawn "sh" "-c" "cliphist list | fuzzel --dmenu --placeholder="Выбор обоев..." | cliphist decode | wl-copy"'),
    ("lock", "Lock Screen" if LANG == "en" else "Экран блокировки", 'spawn "$HOME/.config/hypr/lock.sh"'),
    ("max", "Maximize / Restore Window" if LANG == "en" else "Развернуть / вернуть окно", "maximize-column"),
    ("term", "Open Kitty Terminal" if LANG == "en" else "Открыть терминал Kitty", 'spawn "kitty"'),
    ("shot", "Area Screenshot" if LANG == "en" else "Скриншот области", "screenshot"),
]

def get_binds():
    txt = open(CFG).read()
    m = re.search(r'binds\s*\{(.*?)\n\}', txt, re.S)
    body = m.group(1) if m else ""
    res = []
    for aid, desc, act in ACTIONS:
        found = "Not set" if LANG == "en" else "Не задано"
        for line in body.splitlines():
            s = line.strip()
            if s.startswith("//") or not s: continue
            if act in s and "{" in s:
                found = s.split("{")[0].strip()
                break
        res.append(f"{aid}|{desc}|{found}")
    return "\n".join(res)

def set_bind(aid, new_key):
    txt = open(CFG).read()
    act = dict((a[0], a[2]) for a in ACTIONS).get(aid)
    if not act: return
    lines = txt.splitlines()
    in_binds = False
    replaced = False
    new_lines = []
    for line in lines:
        s = line.strip()
        if s.startswith("binds") and "{" in s:
            in_binds = True
            new_lines.append(line)
            if not replaced:
                pass
            continue
        if in_binds and s == "}":
            if not replaced:
                new_lines.append(f"    {new_key} {{ {act}; }}")
                replaced = True
            in_binds = False
            new_lines.append(line)
            continue
        if in_binds and not s.startswith("//") and act in s and "{" in s:
            if not replaced:
                new_lines.append(f"    {new_key} {{ {act}; }}")
                replaced = True
            continue
        new_lines.append(line)
    open(CFG, "w").write("\n".join(new_lines) + "\n")
    subprocess.run(["niri", "validate"], check=False)

def add_custom(new_key, cmd_str):
    txt = open(CFG).read()
    parts = [f'"{p}"' for p in cmd_str.strip().split()]
    if not parts: return
    act = f"spawn {' '.join(parts)}"
    txt = txt.replace("binds {", f"binds {{\n    {new_key} {{ {act}; }}", 1)
    open(CFG, "w").write(txt)
    subprocess.run(["niri", "validate"], check=False)

if len(sys.argv) > 1:
    if sys.argv[1] == "get":
        print(get_binds())
    elif sys.argv[1] == "set" and len(sys.argv) >= 4:
        set_bind(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == "add" and len(sys.argv) >= 4:
        add_custom(sys.argv[2], sys.argv[3])

