#!/usr/bin/env python3
import json, re, subprocess, sys, time
from pathlib import Path

NIRI_CFG = Path.home() / ".config/niri/config.kdl"

def get_outputs():
    try:
        raw = subprocess.check_output(["niri", "msg", "-j", "outputs"], text=True)
        data = json.loads(raw)
    except Exception as e:
        return {"error": str(e), "outputs": []}

    result = []
    for name, info in data.items():
        modes = []
        seen = set()
        for m in info.get("modes", []):
            w, h = m.get("width", 0), m.get("height", 0)
            if w < 1280:
                continue
            rr_exact = m.get("refresh_rate", 0) / 1000.0
            rr_int = round(rr_exact)
            rr_str = f"{rr_exact:.3f}"
            dedup_key = f"{w}x{h}@{rr_int}"
            if dedup_key not in seen:
                seen.add(dedup_key)
                modes.append({"id": f"{w}x{h}@{rr_str}", "w": w, "h": h, "hz": str(rr_int), "preferred": bool(m.get("is_preferred", False))})

        cur_idx = info.get("current_mode")
        cur_mode = ""
        if cur_idx is not None and 0 <= cur_idx < len(info.get("modes", [])):
            cm = info["modes"][cur_idx]
            rr_exact = cm.get("refresh_rate", 0) / 1000.0
            cur_mode = f"{cm.get('width')}x{cm.get('height')}@{rr_exact:.3f}"

        logical = info.get("logical") or {}
        result.append({
            "name": name,
            "make": info.get("make", ""),
            "model": info.get("model", ""),
            "active": info.get("current_mode") is not None,
            "currentMode": cur_mode,
            "modes": modes,
            "scale": logical.get("scale", 1.0),
            "transform": logical.get("transform", "Normal"),
            "x": logical.get("x", 0),
            "y": logical.get("y", 0),
            "width": logical.get("width", 1920),
            "height": logical.get("height", 1080),
            "vrr": info.get("vrr_enabled", False),
            "vrrSupported": info.get("vrr_supported", False),
        })

    result.sort(key=lambda o: (o["x"], o["y"], o["name"]))
    return {"outputs": result}

def persist_kdl(output_name, mode=None, scale=None, transform=None, vrr=None, pos=None):
    if not NIRI_CFG.exists():
        return
    NL = chr(10)
    Q = chr(34)
    text = NIRI_CFG.read_text()
    pattern = re.compile(r"(output\s+" + Q + re.escape(output_name) + Q + r"\s*\{)(.*?)(" + NL + r"\})", re.DOTALL)
    m = pattern.search(text)
    block = m.group(2) if m else ""

    def set_prop(blk, key, val_line):
        lines = blk.splitlines()
        out_lines = []
        replaced = False
        for ln in lines:
            if ln.strip().startswith(key + " ") or ln.strip() == key:
                if not replaced:
                    out_lines.append("    " + val_line)
                    replaced = True
            else:
                out_lines.append(ln)
        if not replaced:
            out_lines.append("    " + val_line)
        return NL.join(out_lines)

    if mode:
        block = set_prop(block, "mode", "mode " + Q + mode + Q)
    if scale is not None:
        block = set_prop(block, "scale", f"scale {scale:g}")
    if transform:
        kdl_tr = {"Normal": "normal", "90": "90", "180": "180", "270": "270", "Flipped": "flipped"}.get(transform, transform.lower())
        block = set_prop(block, "transform", "transform " + Q + kdl_tr + Q)
    if vrr is not None:
        if vrr:
            block = set_prop(block, "variable-refresh-rate", "variable-refresh-rate")
        else:
            block = NL.join([ln for ln in block.splitlines() if ln.strip() != "variable-refresh-rate"])
    if pos is not None:
        block = set_prop(block, "position", f"position x={pos[0]} y={pos[1]}")

    if not block.startswith(NL):
        block = NL + block
    new_section = "output " + Q + output_name + Q + " {" + block + NL + "}"
    if m:
        text = text[:m.start()] + new_section + text[m.end():]
    else:
        text = text.rstrip() + NL + NL + new_section + NL
    NIRI_CFG.write_text(text)

def main():
    if len(sys.argv) < 2 or sys.argv[1] == "get":
        print(json.dumps(get_outputs(), ensure_ascii=False))
        return

    cmd = sys.argv[1]
    if cmd == "night":
        temp = int(sys.argv[2])
        subprocess.run(["pkill", "-x", "gammastep"], check=False)
        subprocess.run(["pkill", "-x", "wlsunset"], check=False)
        if temp < 6500:
            subprocess.Popen(["gammastep", "-O", str(temp)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        print(json.dumps(get_outputs(), ensure_ascii=False))
        return

    out = sys.argv[2]
    if cmd == "mode":
        val = sys.argv[3]
        subprocess.run(["niri", "msg", "output", out, "mode", val], check=False)
        persist_kdl(out, mode=val)
        time.sleep(0.25)
    elif cmd == "scale":
        val = float(sys.argv[3])
        subprocess.run(["niri", "msg", "output", out, "scale", f"{val:g}"], check=False)
        persist_kdl(out, scale=val)
    elif cmd == "transform":
        val = sys.argv[3]
        subprocess.run(["niri", "msg", "output", out, "transform", val.lower()], check=False)
        persist_kdl(out, transform=val)
    elif cmd == "vrr":
        enable = sys.argv[3] == "1"
        subprocess.run(["niri", "msg", "output", out, "vrr", "on" if enable else "off"], check=False)
        persist_kdl(out, vrr=enable)
    elif cmd == "layout":
        o1, x1, y1, o2, x2, y2 = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5], int(sys.argv[6]), int(sys.argv[7])
        subprocess.run(["niri", "msg", "output", o1, "position", "set", str(x1), str(y1)], check=False)
        subprocess.run(["niri", "msg", "output", o2, "position", "set", str(x2), str(y2)], check=False)
        persist_kdl(o1, pos=(x1, y1))
        persist_kdl(o2, pos=(x2, y2))
    elif cmd == "pos":
        x, y = int(sys.argv[3]), int(sys.argv[4])
        subprocess.run(["niri", "msg", "output", out, "position", "set", str(x), str(y)], check=False)
        persist_kdl(out, pos=(x, y))

    print(json.dumps(get_outputs(), ensure_ascii=False))

if __name__ == "__main__":
    main()
