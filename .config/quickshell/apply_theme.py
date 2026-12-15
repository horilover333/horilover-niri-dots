import sys, re, colorsys, os

theme = sys.argv[1] if len(sys.argv) > 1 else "m3"
hex_c = (sys.argv[2] if len(sys.argv) > 2 else "#d0bcff").lstrip("#")
if len(hex_c) != 6: hex_c = "d0bcff"

r, g, b = [int(hex_c[i:i+2], 16)/255.0 for i in (0, 2, 4)]
h, s, v = colorsys.rgb_to_hsv(r, g, b)
def to_hex(H, S, V):
    rr, gg, bb = colorsys.hsv_to_rgb(H, max(0, min(1, S)), max(0, min(1, V)))
    return "#{:02x}{:02x}{:02x}".format(int(rr*255), int(gg*255), int(bb*255))

prim = "#" + hex_c
on_prim = to_hex(h, min(0.85, s * 1.4), 0.22)
cont = to_hex(h, min(0.45, s * 0.8), 0.36)
st = to_hex(h, min(0.18, s * 0.35), 0.14)[1:]
ct = to_hex(h, min(0.16, s * 0.30), 0.18)[1:]
ht = to_hex(h, min(0.16, s * 0.30), 0.23)[1:]

sr, sg, sb = [int(st[i:i+2], 16) for i in (0, 2, 4)]
pr, pg, pb = [int(hex_c[i:i+2], 16) for i in (0, 2, 4)]

if theme == "glass":
    surf, card, hov, out = "#eb141923", "#cc1e293b", "#992a354b", "#66ffffff"
    wb_bg, wb_txt, wb_brd = "rgba(20, 25, 35, 0.62)", "#f8fafc", "rgba(255, 255, 255, 0.35)"
elif theme == "stock":
    prim, on_prim, cont = "#e4e4e7", "#18181b", "#3f3f46"
    surf, card, hov, out = "#f51e1e1e", "#2a2a2a", "#383838", "#33ffffff"
    wb_bg, wb_txt, wb_brd = "rgba(30, 30, 30, 0.95)", "#f4f4f5", "rgba(255, 255, 255, 0.15)"
else:
    surf, card, hov, out = f"#f7{st}", f"#{ct}", f"#{ht}", f"#2e{hex_c}"
    wb_bg, wb_txt, wb_brd = f"rgba({sr}, {sg}, {sb}, 0.96)", "#ede0e2", f"rgba({pr}, {pg}, {pb}, 0.28)"

cfg = "$HOME/.config/quickshell"
for fn in ["shell.qml", "wifi.qml", "audio.qml"]:
    fp = os.path.join(cfg, fn)
    if os.path.exists(fp):
        txt = open(fp).read()
        txt = re.sub(r'property color m3Surface: "#[0-9a-fA-F]+"', f'property color m3Surface: "{surf}"', txt)
        txt = re.sub(r'property color m3Card: "#[0-9a-fA-F]+"', f'property color m3Card: "{card}"', txt)
        txt = re.sub(r'property color m3CardHover: "#[0-9a-fA-F]+"', f'property color m3CardHover: "{hov}"', txt)
        txt = re.sub(r'property color m3Primary: "#[0-9a-fA-F]+"', f'property color m3Primary: "{prim}"', txt)
        txt = re.sub(r'property color m3OnPrimary: "#[0-9a-fA-F]+"', f'property color m3OnPrimary: "{on_prim}"', txt)
        txt = re.sub(r'property color m3PrimaryContainer: "#[0-9a-fA-F]+"', f'property color m3PrimaryContainer: "{cont}"', txt)
        txt = re.sub(r'property color m3Outline: "#[0-9a-fA-F]+"', f'property color m3Outline: "{out}"', txt)
        txt = re.sub(r'color: "#(f7[0-9a-fA-F]{6}|99141923|eb141923|f51e1e1e)"', f'color: "{surf}"', txt)
        open(fp, "w").write(txt)

ap = os.path.join(cfg, "about.qml")
atxt = open(ap).read()
atxt = re.sub(r'property color accentCol: "#[0-9a-fA-F]+"', f'property color accentCol: "{prim}"', atxt)
atxt = re.sub(r'property color txtOnAccent: "#[0-9a-fA-F]+"', f'property color txtOnAccent: "{on_prim}"', atxt)
open(ap, "w").write(atxt)

css = chr(10).join([
    "* { border: none; font-family: 'FiraCode Nerd Font', sans-serif; font-size: 13px; font-weight: bold; }",
    "window#waybar { background: transparent; }",
    ".modules-right { background: " + wb_bg + "; color: " + wb_txt + "; border: 1px solid " + wb_brd + "; border-radius: 14px; padding: 2px 12px; margin-right: 10px; }",
    "#pulseaudio, #network, #cpu, #memory, #tray { padding: 0 8px; color: " + wb_txt + "; }",
    "#pulseaudio { color: " + prim + "; }"
])
open("$HOME/.config/waybar/style.css", "w").write(css)

nk = "$HOME/.config/niri/config.kdl"
if os.path.exists(nk):
    nt = re.sub(r'active-color "#[0-9a-fA-F]+"', f'active-color "{prim}"', open(nk).read())
    open(nk, "w").write(nt)

fz = "$HOME/.config/fuzzel/fuzzel.ini"
if os.path.exists(fz):
    ft = open(fz).read()
    ft = re.sub(r"^background=.*", f"background={surf[3:]}f5" if len(surf)==9 else f"background={surf[1:]}f5", ft, flags=re.M)
    ft = re.sub(r"^text=.*", "text=ede0e2ff", ft, flags=re.M)
    ft = re.sub(r"(?<=\[colors\]
)(?:.|
)*?^prompt=.*", f"prompt={hex_c}ff", ft, flags=re.M)
    ft = re.sub(r"^input=.*", "input=ede0e2ff", ft, flags=re.M)
    ft = re.sub(r"^match=.*", f"match={hex_c}ff", ft, flags=re.M)
    ft = re.sub(r"^selection=.*", f"selection={cont[1:]}ff", ft, flags=re.M)
    ft = re.sub(r"^selection-text=.*", "selection-text=ffffffff", ft, flags=re.M)
    ft = re.sub(r"^selection-match=.*", f"selection-match={hex_c}ff", ft, flags=re.M)
    ft = re.sub(r"^border=.*", f"border={hex_c}55", ft, flags=re.M)
    open(fz, "w").write(ft)

mk = "$HOME/.config/mako/config"
if os.path.exists(mk):
    mt = open(mk).read()
    bg_m = f"#{surf[3:]}f2" if len(surf)==9 else f"{surf}f2"
    mt = re.sub(r"^background-color=.*", f"background-color={bg_m}", mt, flags=re.M)
    mt = re.sub(r"^text-color=.*", "text-color=#ede0e2", mt, flags=re.M)
    mt = re.sub(r"^border-color=.*", f"border-color={prim}55", mt, flags=re.M)
    open(mk, "w").write(mt)
