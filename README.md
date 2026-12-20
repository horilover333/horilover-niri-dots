
# horilover-niri-dots | v1.0.11 | vibecode project

Minimalist, pastel-pink **Material 3 Expressive** rice for **Niri** and **Quickshell** on Arch-based distros

Attention: there may be bugs!!!

## Wallpapers

https://github.com/horilover333/horilover-wallpapers/tree/main

## Video

https://github.com/user-attachments/assets/b3ac96b8-54e4-4433-84e0-75d315ee6ab6

## Screenshots

<img width="2560" height="1440" alt="Screenshot from 2026-12-18 22-08-46" src="https://github.com/user-attachments/assets/88e2220e-33b5-416f-9a2b-be70cf4b47af" />
<img width="2560" height="1440" alt="Screenshot from 2026-12-18 22-08-38" src="https://github.com/user-attachments/assets/2ae6cde1-3495-4619-84d7-982f3476a785" />
<img width="1108" height="737" alt="Screenshot from 2026-12-18 22-17-18" src="https://github.com/user-attachments/assets/c0dfc588-16f2-42b9-a0c5-da7618b353bc" />

## Features

- **Top Bar & Dynamic Island (Quickshell):** Workspaces, interactive keyboard layout switcher (`EN` / `RU`), animated media pill, weather, system stats, and quick settings popups.
- **Material 3 Notification Center & Custom Toasts:** Built-in notification daemon with themed toast banners, persistent `DND` toggle, and live notification counter.
- **Per-App PipeWire Audio Mixer:** Expandable stream mixer inside both the Notification Center (`Volume`) and top bar audio popup with smooth mouse-wheel control and smooth mute transitions (`0%`).
- **Built-in Material 3 Overlays (`M3Overlays`):**
  - **Wallpaper Carousel (`Super + Shift + W`):** Panoramic preview ribbon centered on your active wallpaper with live search, shuffle, and `awww` transitions.
  - **Application Launcher (`Super + Space`):** Fast M3 app launcher with desktop icons and instant search.
  - **Clipboard Manager (`Super + V`):** Visual `cliphist` history with search, per-item delete animations, and one-click wipe.
- **Lockscreen:** Quickshell lockscreen with Pixel Bubble / Pixel Doodle / Stacked clock presets.

## Hot keys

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

## Required Packages

### Official Arch / CachyOS Repositories (`pacman`)

* **Compositor, Terminal & Core Utilities:**
  * `niri` — Scrollable-tiling Wayland compositor
  * `kitty` — Default terminal emulator
  * `fuzzel` — Fallback application launcher
  * `hyprlock` — Wayland screen locker
  * `awww` — Animated wallpaper daemon
  * `gammastep` — Night Light color temperature controller
* **Audio, Media & Display Control:**
  * `wireplumber` — PipeWire session & policy manager
  * `libpulse` — PulseAudio compatibility library for audio mixers
  * `playerctl` — MPRIS media player controller & metadata fetcher
  * `brightnessctl` — Backlight brightness controller
* **Clipboard Management:**
  * `wl-clipboard` — Wayland clipboard utilities (`wl-copy`, `wl-paste`)
  * `cliphist` — Clipboard history manager for the `Super + V` overlay
* **Networking & Bluetooth:**
  * `networkmanager` — Wi-Fi and wired network manager
  * `bluez` & `bluez-utils` — Bluetooth protocol stack and CLI tools
* **Scripts & Graphics Processing:**
  * `python` — Backend helper scripts (weather, wallpaper scanner, clipboard, OTA)
  * `python-pillow` — Image processing library (avatars & thumbnails)
  * `librsvg` — SVG icon rendering library
  * `rsync` — Configuration file synchronization
* **Fonts:**
  * `ttf-jetbrains-mono-nerd` — Primary monospace font & UI Nerd Font icons
  * `ttf-firacode-nerd` — Secondary monospace font & glyphs
  * `ttf-nunito` & `ttf-comfortaa` — UI and lockscreen clock preset typefaces

### AUR (`paru` / `yay`)

* `quickshell-git` — Core desktop shell framework (top bar, notification center, launcher, wallpaper carousel, clipboard manager & lockscreen)

### Quick Manual Install

```bash
sudo pacman -S --needed niri kitty fuzzel hyprlock awww gammastep \
  wireplumber libpulse playerctl brightnessctl wl-clipboard cliphist \
  networkmanager bluez bluez-utils python python-pillow librsvg rsync \
  ttf-jetbrains-mono-nerd ttf-firacode-nerd ttf-nunito ttf-comfortaa

paru -S --needed quickshell-git
```

## Installation Guide

### Automatic Install (Recommended — Arch / CachyOS)

1. **Clone the repository:**
   ```bash
   git clone https://github.com/horilover333/horilover-niri-dots.git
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
