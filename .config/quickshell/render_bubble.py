import sys, os, colorsys, subprocess
from datetime import datetime

hx = (sys.argv[1] if len(sys.argv) > 1 else "#ffb4ab").lstrip("#")
if len(hx) != 6: hx = "ffb4ab"
r, g, b = [int(hx[i:i+2], 16)/255.0 for i in (0, 2, 4)]
h, s, v = colorsys.rgb_to_hsv(r, g, b)

def to_hex(H, S, V):
    rr, gg, bb = colorsys.hsv_to_rgb(H % 1.0, max(0, min(1, S)), max(0, min(1, V)))
    return "#{:02x}{:02x}{:02x}".format(int(rr*255), int(gg*255), int(bb*255))

cols = [
    to_hex(h - 0.04, min(0.95, s * 1.45), 0.78),
    to_hex(h + 0.02, max(0.15, s * 0.35), 0.98),
    to_hex(h + 0.04, max(0.22, s * 0.48), 0.95),
    to_hex(h - 0.02, min(0.75, s * 1.05), 0.72),
]
stroke_col = to_hex(h - 0.05, min(0.90, s * 1.3), 0.24)

now = datetime.now().strftime("%H%M")
names = ["h1", "h2", "m1", "m2"]

for i, ch in enumerate(now):
    svg_p = f"/tmp/lock_{names[i]}.svg"
    png_p = f"/tmp/lock_{names[i]}.png"
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="240" height="240" viewBox="0 0 240 240"><text x="120" y="188" text-anchor="middle" font-family="Nunito, Comfortaa, sans-serif" font-weight="900" font-size="185" fill="{cols[i]}" stroke="{stroke_col}" stroke-width="28" stroke-linejoin="round" stroke-linecap="round" paint-order="stroke fill">{ch}</text><text x="120" y="188" text-anchor="middle" font-family="Nunito, Comfortaa, sans-serif" font-weight="900" font-size="185" fill="{cols[i]}" stroke="#ffffff" stroke-opacity="0.35" stroke-width="6" stroke-linejoin="round" paint-order="stroke fill">{ch}</text></svg>'
    open(svg_p, "w").write(svg)
    subprocess.run(["rsvg-convert", "-o", png_p, svg_p], check=True)
