#!/usr/bin/env bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config_backup_$(date +%Y%m%d_%H%M%S)"

echo ""
echo "  HoriLover rice v1.0 (CachyOS + Niri)"
echo "  ----------------------------------"
echo ""

read -rp ":: Install required packages via pacman? [y/N]: " install_pkgs
if [[ "$install_pkgs" =~ ^[Yy]$ ]]; then
    sudo pacman -S --needed --noconfirm         niri waybar fuzzel kitty mako hyprlock         awww wireplumber playerctl brightnessctl bluez bluez-utils         python-pillow librsvg ttf-nunito ttf-comfortaa ttf-firacode-nerd
fi

echo ":: Backing up existing configs to $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR"
for cfg in quickshell waybar niri fuzzel hypr kitty mako; do
    if [ -d "$HOME/.config/$cfg" ]; then
        cp -r "$HOME/.config/$cfg" "$BACKUP_DIR/"
    fi
done

echo ":: Copying dotfiles..."
mkdir -p "$HOME/.config" "$HOME/Pictures/wallpapers"
cp -r "$REPO_DIR/.config/"* "$HOME/.config/"
chmod +x "$HOME/.config/quickshell/"*.sh "$HOME/.config/quickshell/"*.py 2>/dev/null || true
chmod +x "$HOME/.config/niri/autostart.sh" 2>/dev/null || true

echo ":: Initializing theme..."
"$HOME/.config/quickshell/set_theme.sh" m3 2>/dev/null || true
"$HOME/.config/quickshell/update_lock.sh" 2>/dev/null || true

echo ""
echo "Done! Log out and select Niri in your display manager (or reload Niri)."
