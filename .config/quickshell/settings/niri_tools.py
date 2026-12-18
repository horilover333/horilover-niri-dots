import json, os, re, shutil, subprocess, sys
from datetime import datetime
from pathlib import Path

CFG = Path.home() / ".config/niri/config.kdl"
ENV = {**os.environ, "LC_ALL": "C"}

def read_all():
    txt = CFG.read_text() if CFG.exists() else ""
    rate = re.search(r"repeat-rate\s+(\d+)", txt)
    delay = re.search(r"repeat-delay\s+(\d+)", txt)
    opt = re.search(r"options\s+\x22([^\x22]*)\x22", txt)
    starts = re.findall(r"spawn-at-startup\s+(.+)", txt)
    binds = []
    # Собираем весь текст из config.kdl и всех подключённых include-файлов (включая keybinds.kdl)
    sources = [txt]
    for inc in re.findall(r"include\s+\x22([^\x22]+)\x22", txt):
        inc_p = CFG.parent / inc
        if inc_p.exists(): sources.append(inc_p.read_text())
    if (CFG.parent / "keybinds.kdl").exists():
        sources.append((CFG.parent / "keybinds.kdl").read_text())

    for src in sources:
        for m in re.finditer(r"(?m)^\s*binds\s*\{", src):
            bstart = m.end() - 1
            depth, bend = 0, bstart
            for i in range(bstart, len(src)):
                if src[i] == "{": depth += 1
                elif src[i] == "}":
                    depth -= 1
                    if depth == 0: bend = i; break
            for line in src[bstart+1:bend].splitlines():
                st = re.sub(r"//.*$", "", line).strip()
                if st and "{" in st:
                    k, act = st.split("{", 1)
                    clean_k = k.strip().split()[0]
                    binds.append({"key": clean_k, "raw_key": k.strip(), "action": act.rstrip("}").strip()})
            if binds: break
    kb_p = CFG.parent / "keybinds.kdl"
    kb_txt = kb_p.read_text() if kb_p.exists() else txt
    cur_mod = "Super"
    if "Alt+Return" in kb_txt and "Mod+Return" not in kb_txt: cur_mod = "Alt"
    elif "Ctrl+Return" in kb_txt and "Mod+Return" not in kb_txt: cur_mod = "Ctrl"
    return {
        "rate": int(rate.group(1)) if rate else 35,
        "delay": int(delay.group(1)) if delay else 250,
        "toggle": opt.group(1) if opt else "grp:alt_shift_toggle", "mod_key": cur_mod,
        "autostart": [x.strip() for x in starts],
        "binds": binds[:60]
    }

def backup():
    dst = Path.home() / "niri-backups" / datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
    dst.mkdir(parents=True, exist_ok=True)
    if CFG.parent.exists(): shutil.copytree(CFG.parent, dst / "niri", dirs_exist_ok=True)
    qs = Path.home() / ".config/quickshell"
    if qs.exists(): shutil.copytree(qs, dst / "quickshell", dirs_exist_ok=True)
    print(str(dst))

def net_scan(rescan=False):
    wifi, bt = [], []
    wifi_on, bt_on = False, False
    try:
        st = subprocess.check_output(["nmcli", "radio", "wifi"], text=True, env=ENV, stderr=subprocess.DEVNULL).strip()
        wifi_on = (st == "enabled")
        if wifi_on:
            cmd_w = ["nmcli", "-t", "-f", "ACTIVE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"]
            if rescan: cmd_w += ["--rescan", "yes"]
            out = subprocess.check_output(cmd_w, text=True, env=ENV, stderr=subprocess.DEVNULL)
            seen = set()
            for l in out.splitlines():
                parts = l.split(":")
                if len(parts) >= 3 and parts[1] and parts[1] not in seen:
                    seen.add(parts[1])
                    wifi.append({"active": parts[0] == "yes", "ssid": parts[1], "sig": int(parts[2] or 0), "sec": parts[3] if len(parts) > 3 else ""})
    except Exception: pass
    try:
        sh = subprocess.check_output(["bluetoothctl", "show"], text=True, env=ENV, stderr=subprocess.DEVNULL)
        bt_on = ("Powered: yes" in sh)
        if bt_on:
            if rescan:
                subprocess.run(["bluetoothctl", "--timeout", "3", "scan", "on"], env=ENV, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            out = subprocess.check_output(["bluetoothctl", "devices"], text=True, env=ENV, stderr=subprocess.DEVNULL)
            for l in out.splitlines():
                parts = l.split(" ", 2)
                if len(parts) == 3 and not parts[2].replace("-", ":").count(":") == 5:
                    info = subprocess.check_output(["bluetoothctl", "info", parts[1]], text=True, env=ENV, stderr=subprocess.DEVNULL)
                    bt.append({"mac": parts[1], "name": parts[2], "conn": "Connected: yes" in info})
    except Exception: pass
    print(json.dumps({"wifi_on": wifi_on, "bt_on": bt_on, "wifi": wifi[:12], "bt": bt[:12]}))

cmd = sys.argv[1] if len(sys.argv) > 1 else "read"
if cmd == "read": print(json.dumps(read_all()))
elif cmd == "backup": backup()
elif cmd == "net": net_scan("--rescan" in sys.argv)
elif cmd == "add_start" and len(sys.argv) > 2:
    CFG.write_text(CFG.read_text() + f"\nspawn-at-startup \x22{sys.argv[2]}\x22\n")
elif cmd == "del_start" and len(sys.argv) > 2:
    lines = [l for l in CFG.read_text().splitlines() if sys.argv[2] not in l]
    CFG.write_text("\n".join(lines) + "\n")
elif cmd == "add_bind" and len(sys.argv) > 3:
    kb = CFG.parent / "keybinds.kdl"
    target = kb if kb.exists() else CFG
    txt = target.read_text()
    act = sys.argv[3].strip()
    if not act.endswith(";"):
        if act.startswith(("spawn ", "close-window", "fullscreen-window", "focus-", "move-", "switch-focus", "quit")):
            act = act + ";"
        else:
            act = f"spawn \x22{act}\x22;"
    new_line = f"    {sys.argv[2]} {{ {act} }}\n"
    m = re.search(r"(?m)^\s*binds\s*\{", txt)
    if m:
        txt = txt[:m.end()] + "\n" + new_line + txt[m.end():]
        target.write_text(txt)
elif cmd == "edit_bind" and len(sys.argv) > 4:
    kb = CFG.parent / "keybinds.kdl"
    target = kb if kb.exists() else CFG
    old_k, new_k, new_act = sys.argv[2], sys.argv[3], sys.argv[4].strip()
    if not new_act.endswith(";"):
        if new_act.startswith(("spawn ", "close-window", "fullscreen-window", "focus-", "move-", "switch-focus", "quit", "show-hotkey")):
            new_act = new_act + ";"
        else:
            new_act = f"spawn \x22{new_act}\x22;"
    out_lines = []
    replaced = False
    for l in target.read_text().splitlines():
        st = l.strip()
        if not replaced and st.startswith(old_k + " ") and "{" in st:
            prefix = st.split("{", 1)[0].strip()
            flags = " ".join(prefix.split()[1:])
            head = f"{new_k} {flags}".strip()
            out_lines.append(f"    {head} {{ {new_act} }}")
            replaced = True
        else:
            out_lines.append(l)
    target.write_text("\n".join(out_lines) + "\n")
elif cmd == "del_bind" and len(sys.argv) > 2:
    kb = CFG.parent / "keybinds.kdl"
    target = kb if kb.exists() else CFG
    lines = [l for l in target.read_text().splitlines() if not l.strip().startswith(sys.argv[2] + " ")]
    target.write_text("\n".join(lines) + "\n")
elif cmd == "set_mod" and len(sys.argv) > 2:
    kb = CFG.parent / "keybinds.kdl"
    target = kb if kb.exists() else CFG
    m_map = {"Super": "Mod", "Alt": "Alt", "Ctrl": "Ctrl"}
    new_m = m_map.get(sys.argv[2], "Mod")
    out = []
    for l in target.read_text().splitlines():
        st = l.lstrip()
        if st.startswith(("Mod+", "Alt+", "Ctrl+")):
            l = re.sub(r"^(\s*)(Mod|Alt|Ctrl)\+", rf"\1{new_m}+", l, count=1)
        out.append(l)
    target.write_text("\n".join(out) + "\n")
elif cmd == "kbd" and len(sys.argv) > 4:
    txt = CFG.read_text()
    txt = re.sub(r"repeat-rate\s+\d+", f"repeat-rate {sys.argv[2]}", txt)
    txt = re.sub(r"repeat-delay\s+\d+", f"repeat-delay {sys.argv[3]}", txt)
    txt = re.sub(r"options\s+\x22[^\x22]*\x22", f"options \x22{sys.argv[4]}\x22", txt)
    CFG.write_text(txt)
