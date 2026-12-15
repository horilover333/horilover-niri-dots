#!/usr/bin/env bash
MODE="$1"
CFG="$HOME/.config/quickshell"
CUR_THEME=$(cat "$CFG/current_theme" 2>/dev/null || echo "m3")
CUR_COLOR=$(cat "$CFG/current_color" 2>/dev/null || echo "#d0bcff")

if [[ "$MODE" == "m3" || "$MODE" == "glass" || "$MODE" == "stock" ]]; then
    CUR_THEME="$MODE"
    echo "$CUR_THEME" > "$CFG/current_theme"
elif [[ "$MODE" == "auto" ]]; then
    WALL=$(awww query 2>/dev/null | grep -oP "image: \K.*" | head -n 1)
    [ -z "$WALL" ] && WALL=$(swww query 2>/dev/null | grep -oP "image: \K.*" | head -n 1)
    if [ -n "$WALL" ] && [ -f "$WALL" ]; then
        CUR_COLOR=$(python3 -c "from PIL import Image; import colorsys; im=Image.open(\x27$WALL\x27).convert(\x27RGB\x27).resize((64,64)); p=[q for q in im.getdata() if 30<sum(q)/3<230] or list(im.getdata()); r,g,b=[sum(q[i] for q in p)/len(p)/255.0 for i in (0,1,2)]; h,s,v=colorsys.rgb_to_hsv(r,g,b); nr,ng,nb=colorsys.hsv_to_rgb(h,max(0.32,min(0.55,s*1.1)),0.96); print(\x27#{:02x}{:02x}{:02x}\x27.format(int(nr*255),int(ng*255),int(nb*255)))" 2>/dev/null || echo "#d0bcff")
        CUR_THEME="m3"
        echo "$CUR_THEME" > "$CFG/current_theme"
    fi
elif [[ "$MODE" == \#* ]]; then
    CUR_COLOR="$MODE"
fi

echo "$CUR_COLOR" > "$CFG/current_color"
python3 "$CFG/apply_theme.py" "$CUR_THEME" "$CUR_COLOR"

killall -9 waybar mako 2>/dev/null
pkill -9 -f "qs$" 2>/dev/null
nohup waybar >/dev/null 2>&1 &
nohup qs >/dev/null 2>&1 &
nohup mako >/dev/null 2>&1 &
