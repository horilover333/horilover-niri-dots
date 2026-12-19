#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config_backup_$(date +%Y%m%d_%H%M%S)"

PINK="[38;2;245;169;184m"
LAV="[38;2;216;180;248m"
TEXT="[38;2;244;244;245m"
MUTED="[38;2;161;161;170m"
GREEN="[38;2;166;227;161m"
YELLOW="[38;2;249;226;175m"
BOLD="[1m"
RESET="[0m"

step() { echo -e "
${PINK}${BOLD}  [$1/9]${RESET} ${TEXT}${BOLD}$2${RESET}"; }
info() { echo -e "${MUTED}   |${RESET} ${TEXT}$1${RESET}"; }
ok()   { echo -e "${MUTED}   +--${RESET} ${GREEN}[OK]${RESET} ${TEXT}$1${RESET}"; }
warn() { echo -e "${MUTED}   +--${RESET} ${YELLOW}[SKIP]${RESET} ${MUTED}$1${RESET}"; }

clear
echo -e "${PINK}${BOLD}"
cat << "EOF"
  ╔═════════════════════════════════════════════════════════════════════╗
  ║                                                                     ║
  ║        █  █  ███  ███  █ █     ███  █   █ ████ ███  ███  █ █        ║
  ║        █  █ █   █ █  █ █ █    █   █ █   █ █    █  █ █  █ █ █        ║
  ║        ████ █   █ ███  █ █    █   █  █ █  ███  ███  ███  █ █        ║
  ║        █  █ █   █ █  █ █ █    █   █  █ █  █    █  █ █  █            ║
  ║        █  █  ███  █  █ █ ████  ███    █   ████ █  █ █  █ █ █        ║
  ║                                                                     ║
  ║                   horilover-niri-dots  //  v1.0.11                  ║
  ║                                                                     ║
  ╚═════════════════════════════════════════════════════════════════════╝
EOF
echo -e "${RESET}"

# [1/9] Environment check
step 1 "Checking system environment"
if [[ $EUID -eq 0 ]]; then
    echo -e "${YELLOW}   Do not run this script as root. Run as your regular user.${RESET}"
    exit 1
fi
info "User: $USER | Target: $HOME/.config"
ok "Environment ready"

# [2/9] Core packages
step 2 "Core packages & Wayland utilities"
echo -ne "${MUTED}   |${RESET} ${TEXT}Install required packages via pacman? [Y/n]: ${RESET}"
read -r install_pkgs
if [[ ! "$install_pkgs" =~ ^[Nn]$ ]]; then
    info "Installing niri, fuzzel, kitty, hyprlock, wireplumber, pipewire tools..."
    sudo pacman -S --needed --noconfirm         niri fuzzel kitty hyprlock awww gammastep         wireplumber libpulse playerctl brightnessctl wl-clipboard cliphist         networkmanager bluez bluez-utils         python python-pillow librsvg rsync
    ok "Core packages installed"
else
    warn "Core package installation skipped"
fi

# [3/9] Fonts
step 3 "Nerd Fonts & UI typefaces"
if [[ ! "$install_pkgs" =~ ^[Nn]$ ]]; then
    info "Installing JetBrainsMono Nerd, FiraCode Nerd, Nunito, Comfortaa..."
    sudo pacman -S --needed --noconfirm         ttf-jetbrains-mono-nerd ttf-firacode-nerd ttf-nunito ttf-comfortaa
    fc-cache -f >/dev/null 2>&1 || true
    ok "Fonts installed and font cache updated"
else
    warn "Font installation skipped"
fi

# [4/9] Quickshell from AUR
step 4 "Quickshell compositor shell (AUR)"
if command -v qs >/dev/null 2>&1; then
    ok "Quickshell is already installed ($(qs --version 2>/dev/null || echo detected))"
elif [[ ! "$install_pkgs" =~ ^[Nn]$ ]]; then
    if command -v paru >/dev/null 2>&1; then
        info "Installing quickshell-git via paru..."
        paru -S --needed --noconfirm quickshell-git
        ok "Quickshell installed via paru"
    elif command -v yay >/dev/null 2>&1; then
        info "Installing quickshell-git via yay..."
        yay -S --needed --noconfirm quickshell-git
        ok "Quickshell installed via yay"
    else
        warn "Neither paru nor yay found. Install quickshell-git manually from AUR."
    fi
else
    warn "Quickshell installation skipped"
fi

# [5/9] Backup existing configuration
step 5 "Backing up existing configuration"
mkdir -p "$BACKUP_DIR"
backed_up=0
for cfg in quickshell waybar niri fuzzel hypr kitty mako; do
    if [ -d "$HOME/.config/$cfg" ]; then
        cp -r "$HOME/.config/$cfg" "$BACKUP_DIR/"
        backed_up=$((backed_up + 1))
    fi
done
if [ "$backed_up" -gt 0 ]; then
    ok "Backed up $backed_up directories to $BACKUP_DIR"
else
    rmdir "$BACKUP_DIR" 2>/dev/null || true
    ok "No existing configs found, clean install"
fi

# [6/9] Deploying dotfiles
step 6 "Deploying dotfiles to ~/.config"
mkdir -p "$HOME/.config" "$HOME/Pictures/wallpapers"
cp -rf "$REPO_DIR/.config/"* "$HOME/.config/"
find "$HOME/.config/quickshell" "$HOME/.config/niri" -type f \( -name "*.qml" -o -name "*.py" -o -name "*.sh" -o -name "*.kdl" -o -name "*.json" \) -exec sed -i "s|/home/infinityx|$HOME|g" {} + 2>/dev/null || true
rm -f "$HOME/.config/quickshell/dnd.state" "$HOME/.config/quickshell/lang.state" "$HOME/.config/quickshell/weather.json" 2>/dev/null || true
sed -i "s/\"weatherCity\": *\"[^\"]*\"/\"weatherCity\": \"\"/g" "$HOME/.config/quickshell/settings.json" 2>/dev/null || true
if [ -d "$REPO_DIR/wallpapers" ]; then
    cp -rn "$REPO_DIR/wallpapers/"* "$HOME/Pictures/wallpapers/" 2>/dev/null || true
fi
ok "Configuration files copied"

# [7/9] Permissions
step 7 "Setting executable permissions on helper scripts"
find "$HOME/.config/quickshell" -type f \( -name "*.sh" -o -name "*.py" \) -exec chmod +x {} + 2>/dev/null || true
chmod +x "$HOME/.config/niri/autostart.sh" 2>/dev/null || true
ok "Permissions updated"

# [8/9] Systemd services
step 8 "Configuring systemd user units & audio/bluetooth services"
mkdir -p "$HOME/.config/systemd/user"
cat > "$HOME/.config/systemd/user/quickshell.service" << "EOF"
[Unit]
Description=Quickshell Persistent Bar & Notification Center
After=graphical-session.target

[Service]
ExecStart=/usr/bin/qs -p %h/.config/quickshell
Restart=on-failure
RestartSec=1

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user mask --now mako.service 2>/dev/null || true
pkill -x mako 2>/dev/null || true
cat > "$HOME/.config/systemd/user/cliphist.service" << "EOF"
[Unit]
Description=Cliphist Wayland Watcher
After=graphical-session.target

[Service]
ExecStart=/usr/bin/wl-paste --watch /usr/bin/cliphist store
Restart=always
RestartSec=1

[Install]
WantedBy=default.target
EOF
systemctl --user daemon-reload
systemctl --user enable quickshell.service cliphist.service >/dev/null 2>&1 || true
sudo systemctl enable --now bluetooth.service >/dev/null 2>&1 || true
ok "quickshell.service enabled, stock mako masked"

# [9/9] Theme initialization & launch
step 9 "Initializing Material 3 theme & reloading shell"
"$HOME/.config/quickshell/set_theme.sh" m3 2>/dev/null || true
"$HOME/.config/quickshell/update_lock.sh" 2>/dev/null || true
if pgrep -x niri >/dev/null 2>&1; then
    systemctl --user reset-failed quickshell.service 2>/dev/null || true
    systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP 2>/dev/null || true
    systemctl --user restart quickshell.service cliphist.service 2>/dev/null || true
    ok "Quickshell restarted inside active Niri session"
else
    ok "Theme initialized"
fi

echo -e "
${LAV}${BOLD}"
cat << "EOF"
  ╔═════════════════════════════════════════════════════════════════════╗
  ║                                                                     ║
  ║  Installation complete.                                             ║
  ║  Log out and select Niri in your display manager (or reload Niri).  ║
  ║                                                                     ║
  ╚═════════════════════════════════════════════════════════════════════╝
EOF
echo -e "${RESET}"
