#!/usr/bin/env bash

# Получаем список доступных Wi-Fi сетей
networks=$(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan auto | awk -F: '
$4 != "" {
    icon = ($1 == "*") ? " " : " "
    lock = ($3 != "") ? " " : ""
    printf "%s %s (%s%%)%s\n", icon, $4, $2, lock
}')

# Показываем список в оформленном Material 3 fuzzel
chosen=$(echo -e "    Обновить список\n$networks" | fuzzel --dmenu --prompt="  " --placeholder="Выбор Wi-Fi..." --width=34 --lines=8)

[ -z "$chosen" ] && exit 0

if [[ "$chosen" == *"Обновить список"* ]]; then
    nmcli device wifi rescan
    exec "$0"
fi

# Извлекаем чистое имя сети (SSID)
ssid=$(echo "$chosen" | sed -E 's/^[] +//; s/ \([0-9]+%\).*$//')

# Пробуем подключиться к сохранённой сети или запрашиваем пароль
if nmcli connection show "$ssid" >/dev/null 2>&1; then
    nmcli connection up "$ssid" && notify-send "Wi-Fi" "Подключено к $ssid"
else
    pass=$(fuzzel --dmenu --password --prompt="  " --placeholder="Пароль для $ssid..." --width=30 --lines=0)
    [ -n "$pass" ] && nmcli device wifi connect "$ssid" password "$pass" && notify-send "Wi-Fi" "Подключено к $ssid"
fi
