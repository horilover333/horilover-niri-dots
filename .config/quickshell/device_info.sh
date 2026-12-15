#!/usr/bin/env bash
lscpu | awk -F: "/Model name/ {gsub(/^ +| +$/, \"\", \$2); print \$2; exit}"
lspci | grep -iE "vga|3d" | sed -E "s/.*: //; s/ \(rev.*//" | head -n 1
free -h | awk "/Mem:/ {print \$3 \" / \" \$2}"
uname -r
uptime -p | sed "s/up //"
df -h / | awk "NR==2 {gsub(/%/,\"\",\$5); print \$3 \" / \" \$2 \"|\" (\$5/100)}"
IP=$(hostname -I | awk "{print \$1}"); echo "${IP:-Offline}"
cat $HOME/.config/quickshell/current_theme 2>/dev/null || echo m3
cat $HOME/.config/quickshell/current_color 2>/dev/null || echo "#ffb4ab"
powerprofilesctl get 2>/dev/null || echo balanced
