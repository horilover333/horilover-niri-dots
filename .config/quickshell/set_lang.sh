#!/usr/bin/env bash
LANG_CODE="${1:-ru}"
echo "$LANG_CODE" > "$HOME/.config/quickshell/ui_lang"
if [ "$LANG_CODE" = "en" ]; then
    sed -i "s/^placeholder=.*/placeholder=Search apps.../" "$HOME/.config/fuzzel/fuzzel.ini" 2>/dev/null
    sed -i "s/Выбор обоев.../Pick wallpaper.../g" "$HOME/.local/bin/wallpaper-picker.sh" 2>/dev/null
else
    sed -i "s/^placeholder=.*/placeholder=Поиск приложений.../" "$HOME/.config/fuzzel/fuzzel.ini" 2>/dev/null
    sed -i "s/Pick wallpaper.../Выбор обоев.../g" "$HOME/.local/bin/wallpaper-picker.sh" 2>/dev/null
fi
"$HOME/.config/quickshell/update_lock.sh"
killall -9 qs 2>/dev/null; nohup qs >/dev/null 2>&1 &
