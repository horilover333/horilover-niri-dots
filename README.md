# horilover-niri-dots (v1.0.11)

Minimalist, pastel-pink **Material 3 Expressive** rice for **Niri** and **Quickshell** on Arch / CachyOS.

## Features

- **Top Bar & Dynamic Island (Quickshell):** Workspaces, interactive keyboard layout switcher (`EN` / `RU`), animated media pill, weather, system stats, and quick settings popups.
- **Material 3 Notification Center & Custom Toasts:** Built-in notification daemon with themed toast banners, persistent `DND` toggle, and live notification counter.
- **Per-App PipeWire Audio Mixer:** Expandable stream mixer inside both the Notification Center (`Volume`) and top bar audio popup with smooth mouse-wheel control and smooth mute transitions (`0%`).
- **Built-in Material 3 Overlays (`M3Overlays`):**
  - **Wallpaper Carousel (`Super + Shift + W`):** Panoramic preview ribbon centered on your active wallpaper with live search, shuffle, and `awww` transitions.
  - **Application Launcher (`Super + Space`):** Fast M3 app launcher with desktop icons and instant search.
  - **Clipboard Manager (`Super + V`):** Visual `cliphist` history with search, per-item delete animations, and one-click wipe.
- **Lockscreen:** Quickshell lockscreen with Pixel Bubble / Pixel Doodle / Stacked clock presets.

## Keybindings

| Shortcut | Action |
| :--- | :--- |
| `Super + Space` | Open Material 3 Application Launcher |
| `Super + Shift + W` | Open Material 3 Wallpaper Carousel |
| `Super + V` | Open Material 3 Clipboard History (`cliphist`) |
| `Super + Return` | Open Terminal (`kitty`) |
| `Super + O` | Toggle Niri Overview |
| `Super + Q` | Close focused window |
| `Super + Shift + F` | Toggle fullscreen |
| `Super + Shift + E` | Exit Niri session |

## Installation Guide

### Automatic Install (Recommended — Arch / CachyOS)

1. **Clone the repository:**
   ```bash
   git clone https://github.com
   cd horilover-niri-dots
   ```

2. **Run the 9-step installer:**
   ```bash
   chmod +x install.sh
   ./install.sh
   ```
   The installer will automatically install dependencies (`pacman` + AUR `quickshell-git`), back up your existing `~/.config` folders, copy the dotfiles, set executable permissions, configure `quickshell.service` & `cliphist.service`, mask conflicting `mako.service`, and initialize the Material 3 palette.

3. **Add your wallpapers:**
   Put your `.jpg` / `.png` / `.webp` wallpapers into `~/Pictures/wallpapers` and press `Super + Shift + W`.

4. **Start Niri:**
   Log out of your current session and select **Niri** in your display manager (GDM / SDDM / Ly).

### Manual Dependencies

If you prefer installing packages manually:

```bash
sudo pacman -S --needed niri fuzzel kitty hyprlock awww gammastep   wireplumber libpulse playerctl brightnessctl wl-clipboard cliphist   networkmanager bluez bluez-utils python python-pillow librsvg rsync   ttf-jetbrains-mono-nerd ttf-firacode-nerd ttf-nunito ttf-comfortaa

paru -S --needed quickshell-git
```
