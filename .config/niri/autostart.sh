#!/bin/sh

export XCURSOR_THEME="Bibata-Modern-Classic"
export XCURSOR_SIZE=24
export XCURSOR_PATH="$HOME/.config/niri:$HOME/.icons:$HOME/.local/share/icons:/usr/share/icons"

export XDG_CURRENT_DESKTOP=niri
export XDG_SESSION_DESKTOP=niri
export XDG_SESSION_TYPE=wayland
export GTK_USE_PORTAL=1

dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP &
sh -c 'while ! busctl --user status org.gnome.Mutter.ScreenCast >/dev/null 2>&1; do sleep 0.2; done; pkill -f xdg-desktop-portal-gnome' &

awww-daemon &
sleep 0.4
if [ -s "$HOME/.cache/last_wallpaper" ]; then
    awww img "$HOME/.cache/last_wallpaper" --transition-type grow --transition-fps 180
else
    wallpaper=$(find "$HOME/Pictures/wallpapers" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print 2>/dev/null | head -n 1)
    [ -n "$wallpaper" ] && awww img "$wallpaper" --transition-type grow --transition-fps 180
fi

/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 &

sleep 0.3
mako >/dev/null 2>&1 &
