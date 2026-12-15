#!/usr/bin/env bash
WALL=$(awww query 2>/dev/null | grep -oE "image: [^ ]+" | head -n 1 | cut -d" " -f2-)
[ ! -s "$WALL" ] && WALL=$(cat "$HOME/.cache/last_wallpaper" 2>/dev/null)
[ ! -s "$WALL" ] && WALL=$(find "$HOME/Pictures/wallpapers" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.webp" \) | head -n 1)

MAIN_MON=$(cat "$HOME/.config/quickshell/lock_monitor" 2>/dev/null | tr -d "[:space:]")
CLOCK_STYLE=$(cat "$HOME/.config/quickshell/lock_clock_style" 2>/dev/null || echo "pixel_stack")
CLOCK_COLOR=$(cat "$HOME/.config/quickshell/lock_clock_color" 2>/dev/null || cat "$HOME/.config/quickshell/current_color" 2>/dev/null || echo "#ffb4ab")
THEME_STYLE=$(cat "$HOME/.config/quickshell/current_theme" 2>/dev/null || echo "m3")
UI_LANG=$(cat "$HOME/.config/quickshell/ui_lang" 2>/dev/null || echo "ru")

LOCK_TXT="Заблокировано"; PASS_TXT="Пароль..."; LOC_STR="ru_RU.UTF-8"
[ "$UI_LANG" = "en" ] && LOCK_TXT="Locked" && PASS_TXT="Password..." && LOC_STR="en_US.UTF-8"

HEX="${CLOCK_COLOR#\#}"
BLUR_PASSES=3; BLUR_SIZE=7; BRIGHT=0.62
[ "$THEME_STYLE" = "glass" ] && BLUR_PASSES=4 && BLUR_SIZE=10 && BRIGHT=0.72

cat > "$HOME/.config/hypr/hyprlock.conf" << EOF
general {
    disable_loading_bar = true
    hide_cursor = false
    grace = 0
}
background {
    monitor =
    path = $WALL
    blur_passes = $BLUR_PASSES
    blur_size = $BLUR_SIZE
    brightness = $BRIGHT
}
label {
    monitor = $MAIN_MON
    text = $LOCK_TXT
    color = rgba(245, 235, 235, 0.78)
    font_size = 14
    font_family = One Sans
    position = $([ "$CLOCK_STYLE" = "pixel_left" ] && echo "124, 315" || echo "0, 395")
    halign = $([ "$CLOCK_STYLE" = "pixel_left" ] && echo "left" || echo "center")
    valign = center
}
EOF

if [ "$CLOCK_STYLE" = "pixel_bubble" ]; then
python3 $HOME/.config/quickshell/render_bubble.py "$HEX"
cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
image {
    monitor = $MAIN_MON
    path = /tmp/lock_h1.png
    size = 165
    rounding = 0
    border_size = 0
    rotate = -6
    reload_time = 2
    reload_cmd = python3 $HOME/.config/quickshell/render_bubble.py $HEX
    position = -44, 290
    halign = center
    valign = center
}
image {
    monitor = $MAIN_MON
    path = /tmp/lock_h2.png
    size = 165
    rounding = 0
    border_size = 0
    rotate = 5
    reload_time = 2
    position = 40, 296
    halign = center
    valign = center
}
image {
    monitor = $MAIN_MON
    path = /tmp/lock_m1.png
    size = 165
    rounding = 0
    border_size = 0
    rotate = -8
    reload_time = 2
    position = -52, 168
    halign = center
    valign = center
}
image {
    monitor = $MAIN_MON
    path = /tmp/lock_m2.png
    size = 165
    rounding = 0
    border_size = 0
    rotate = 4
    reload_time = 2
    position = 38, 162
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%a, %d %b")"
    color = rgba(245, 235, 235, 0.92)
    font_size = 18
    font_family = One Sans
    position = 0, 46
    halign = center
    valign = center
}
EOF
elif [ "$CLOCK_STYLE" = "pixel_doodle" ]; then
C_COLS=$(python3 -c "import colorsys; hx=\x27$HEX\x27; r,g,b=[int(hx[i:i+2],16)/255.0 for i in (0,2,4)]; h,s,v=colorsys.rgb_to_hsv(r,g,b); f=lambda H,S,V: \x27{:02x}{:02x}{:02x}\x27.format(*[int(c*255) for c in colorsys.hsv_to_rgb(H%1.0,max(0,min(1,S)),max(0,min(1,V)))]); print(f\x27{f(h,min(0.85,s*1.25),0.82)}|{f(h,max(0.12,s*0.35),0.97)}|{f(h+0.03,max(0.10,s*0.22),0.95)}|{f(h-0.03,min(0.75,s*1.05),0.68)}\x27)")
IFS="|" read -r C1 C2 C3 C4 <<< "$C_COLS"
cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(date +%H | cut -c1)"
    color = rgb($C1)
    font_size = 138
    font_family = Comfortaa
    position = -44, 275
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(date +%H | cut -c2)"
    color = rgb($C2)
    font_size = 138
    font_family = Comfortaa
    position = 42, 282
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(date +%M | cut -c1)"
    color = rgb($C3)
    font_size = 138
    font_family = Comfortaa
    position = -42, 162
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(date +%M | cut -c2)"
    color = rgb($C4)
    font_size = 138
    font_family = Comfortaa
    position = 44, 155
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%a, %d %b")"
    color = rgba(245, 235, 235, 0.88)
    font_size = 18
    font_family = One Sans
    position = 0, 52
    halign = center
    valign = center
}
EOF
elif [ "$CLOCK_STYLE" = "pixel_double" ]; then
cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%H")"
    color = rgb($HEX)
    font_size = 132
    font_family = One Sans
    position = 0, 275
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%M")"
    color = rgba(255, 255, 255, 0.92)
    font_size = 132
    font_family = One Sans
    position = 0, 155
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%a, %d %b")"
    color = rgba(245, 235, 235, 0.85)
    font_size = 18
    font_family = One Sans
    position = 0, 45
    halign = center
    valign = center
}
EOF
elif [ "$CLOCK_STYLE" = "pixel_left" ]; then
cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%H:%M")"
    color = rgb($HEX)
    font_size = 112
    font_family = One Sans
    position = 120, 230
    halign = left
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%A, %d %B")"
    color = rgba(245, 235, 235, 0.85)
    font_size = 18
    font_family = One Sans
    position = 124, 145
    halign = left
    valign = center
}
EOF
elif [ "$CLOCK_STYLE" = "pixel_bold" ]; then
cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%H:%M")"
    color = rgb($HEX)
    font_size = 128
    font_family = FiraCode Nerd Font
    position = 0, 225
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%a, %d %b")"
    color = rgba(245, 235, 235, 0.85)
    font_size = 18
    font_family = One Sans
    position = 0, 125
    halign = center
    valign = center
}
EOF
else
cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%H:%M")"
    color = rgb($HEX)
    font_size = 108
    font_family = One Sans
    position = 0, 230
    halign = center
    valign = center
}
label {
    monitor = $MAIN_MON
    text = cmd[update:1000] echo "\$(LC_TIME=$LOC_STR date +"%a, %d %b")"
    color = rgba(245, 235, 235, 0.85)
    font_size = 18
    font_family = One Sans
    position = 0, 140
    halign = center
    valign = center
}
EOF
fi

cat >> "$HOME/.config/hypr/hyprlock.conf" << EOF
input-field {
    monitor = $MAIN_MON
    size = 270, 48
    outline_thickness = 2
    dots_size = 0.25
    dots_spacing = 0.25
    dots_center = true
    outer_color = rgb($HEX)
    inner_color = rgba(29, 25, 30, 0.82)
    font_color = rgb(245, 235, 235)
    fade_on_empty = false
    placeholder_text = <span foreground="##f5ebeb88">$PASS_TXT</span>
    rounding = 24
    check_color = rgb(168, 218, 181)
    fail_color = rgb(255, 138, 128)
    position = $([ "$CLOCK_STYLE" = "pixel_left" ] && echo "120, -240" || echo "0, -240")
    halign = $([ "$CLOCK_STYLE" = "pixel_left" ] && echo "left" || echo "center")
    valign = center
}
EOF
