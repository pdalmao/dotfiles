# pdalmao's Hyprland Dotfiles

Standalone **Hyprland (Lua)** desktop configuration for **CachyOS / Arch Linux** (AMD Ryzen 7 9800X3D + Radeon RX 9070 XT, dual monitors `DP-1` ultrawide + `DP-2` vertical).

---

## Stack Overview

| Component | Tool | Config Path |
| :--- | :--- | :--- |
| **Compositor** | Hyprland (Native Lua API) | [`.config/hypr/`](.config/hypr/) |
| **Status Bar** | Waybar + native ChatMix / Audio Visualiser / OBS Replay pill | [`.config/waybar/`](.config/waybar/) |
| **App Launcher & Clipboard** | Vicinae (Rofi fallback via `hypr-features`) | [`.config/vicinae/`](.config/vicinae/), [`.config/rofi/`](.config/rofi/) |
| **Notifications** | SwayNC (Windows-style drawer + Mako fallback) | [`.config/swaync/`](.config/swaync/), [`.config/mako/`](.config/mako/) |
| **Terminal** | Kitty (`OneDark` + Matugen + drop-down terminal) | [`.config/kitty/`](.config/kitty/) |
| **Wallpaper & Theming** | Waypaper + Hyprpaper + Matugen | [`.config/waypaper/`](.config/waypaper/), [`.config/matugen/`](.config/matugen/) |
| **Lock, Idle & Screensaver** | Hyprlock + Hypridle + Drift | [`.config/hypr/hyprlock.conf`](.config/hypr/hyprlock.conf), [`.config/drift/`](.config/drift/) |
| **Logout Menu** | Wlogout | [`.config/wlogout/`](.config/wlogout/) |
| **Shell & CLI Tools** | Fish (+ Atuin & Yazi) / Zsh / Bash + Oh-My-Posh + Fastfetch | [`.config/fish/`](.config/fish/), [`.config/ohmyposh/`](.config/ohmyposh/), [`.config/fastfetch/`](.config/fastfetch/) |

---

## Repository Structure

```text
~/dotfiles/
├── .config/
│   ├── hypr/
│   │   ├── hyprland.lua                # Main Hyprland Lua entry point
│   │   ├── colors.lua                  # Matugen-generated Lua palette
│   │   ├── hyprlock.conf               # Lock screen
│   │   ├── hypridle.conf               # Idle daemon (Lua DPMS integration)
│   │   ├── conf/                       # Modular Lua configuration
│   │   │   ├── features.lua            # Reversible UI & workflow feature flags
│   │   │   ├── monitor.lua             # DP-1 (3440x1440@165Hz) & DP-2 (vertical transform=1)
│   │   │   ├── environment.lua         # Wayland/Qt/GTK/Ozone env vars
│   │   │   ├── cursor.lua              # Hardware cursor & BreezeX theme
│   │   │   ├── keyboard.lua            # Input & gb_accents layout
│   │   │   ├── autostart.lua           # DBus sync, Vicinae, SwayNC/Mako & startup apps
│   │   │   ├── window.lua              # Gaps, borders, magnetic snap & tearing
│   │   │   ├── decoration.lua          # Acrylic blur, glow, wobble & popup dimming
│   │   │   ├── animation.lua           # Spring curves & End-4 Beziers
│   │   │   ├── layout.lua              # Dwindle & scrolling layout options
│   │   │   ├── workspace.lua           # Workspace pinning (Workspace 4 scrolling layout)
│   │   │   ├── windowrule.lua          # Rules for games, MSFS, Little Zen, Vicinae & Game Mode
│   │   │   ├── misc.lua                # Misc, fullscreen VRR, XWayland & Direct Scanout
│   │   │   ├── keybinding.lua          # Keybindings & Game Mode toggle
│   │   │   └── custom.lua              # Bitwarden popout handler & custom overrides
│   │   └── scripts/                    # Helper scripts
│   │       ├── toggle-features.sh      # `hypr-features` reversible UI/workflow toggles
│   │       ├── notify-ctl.sh           # SwayNC / Mako switcher & DND controller
│   │       ├── swaync-action.sh        # Quick Action tile backend for SwayNC
│   │       ├── screenshot.sh           # Instant/area capture + image & link upload
│   │       ├── keybindings.sh          # Executable Rofi keybindings command palette
│   │       └── ...                     # Wallpaper, hyprshade, power, backup & GPU scripts
│   ├── waybar/                         # Dual-monitor config, styles, `obs-replay.py`, `chatmix.c`, `visualiser.c`
│   ├── vicinae/                        # Vicinae settings (floating mode, focus & tray config)
│   ├── swaync/                         # Windows-style Control Center layout & styles
│   ├── rofi/                           # Rofi menus, palette & fallback cliphist config
│   ├── kitty/                          # Main terminal & `quick-access-terminal.conf`
│   ├── mako/                           # Fallback notification daemon config
│   ├── matugen/                        # Material You templates (Hyprland, Waybar, SwayNC, Kitty, Mako)
│   ├── fish/                           # Fast Fish startup, `hypr-features`, Atuin & Yazi (`y`)
│   ├── fontconfig/                     # Windows game emoji fallback (`45-windows-game-emoji.conf`)
│   ├── drift/                          # Dual-monitor screensaver configuration
│   ├── systemd/user/                   # `pc-backup.{service,timer}` & LinuxMix service override
│   ├── sddm/                           # Custom Pixie SDDM theme
│   └── wlogout/, waypaper/, fastfetch/, ohmyposh/, zshrc/, bashrc/
├── .local/lib/
│   └── hyprpicker_notransform.c        # LD_PRELOAD shim fixing rotated monitor stretch in hyprpicker
├── system/sddm/                        # Optional Xorg SDDM monitor & Xsetup files
├── .zshrc
├── .bashrc
└── install.sh                          # Bootstrap, package installer, symlink & build script
```

---

## Key Features & Custom Fixes

* **Reversible Feature Flags (`hypr-features`):**
  * Toggle **spring animations**, **acrylic vs kawase blur**, **window glow**, **window wobble**, **popup dimming**, **Vicinae vs Rofi**, **SwayNC vs Mako**, **Workspace 4 scrolling layout**, and **magnetic floating snap** at any time (`hypr-features status` / `hypr-features revert-all`).
* **Vicinae Launcher & Side-Docked Clipboard History:**
  * `Super + Ctrl + Return` opens Vicinae centred with background dimming; `Super + V` opens Clipboard History docked cleanly to the top-right without dimming and stays focused while moving the mouse.
* **Windows-Style SwayNC Notification Drawer (`Super + N`):**
  * Full-height Control Center featuring notification history, auto-hiding media controls, and Quick Action tiles (**Do Not Disturb**, **Night Light**, **Game Mode**, **Bluetooth**), with automatic fallback/revert to Mako.
* **Gaming Workspace 3, MSFS 2024 & Opaque Game Mode:**
  * Steam games (`steam_app_*`, `gamescope`) and MSFS 2024 (`flightsimulator`) automatically open fullscreen on Workspace 3 (`DP-1`) and engage automatic **Game Mode + DND**, disabling blur/animations while forcing every open window opaque (`opaque` + `force_rgbx`).
* **Zen Browser Integration:**
  * Global **`Alt + L`** opens **Little Zen** centred as a floating spotlight/mini-browser from any workspace, and Bitwarden extension popouts automatically float cleanly at `480×630`.
* **Waybar Native C Modules & OBS Replay Indicator:**
  * Built-in `chatmix` (PulseAudio ChatMix dial controller), Game-channel-only `visualiser`, and a solid-red OBS Replay Buffer indicator (`obs-replay.py`) on `DP-2`.
* **Vertical Monitor Screen-Freeze Fix (`hyprpicker_notransform.c`):**
  * Intercepts `wl_surface_set_buffer_transform` so `hyprpicker -r -z` freezes rotated (`transform = 1`) displays cleanly during region screenshots.
* **Screenshot Upload Hygiene:**
  * Copies raw `image/png` to the clipboard before uploading and copying the shareable link (keeping both in Vicinae history with a single notification). Upload token stays private in `~/.config/secrets/screenshot.env`.

---

## Installation on a New Machine

1. **Full bootstrap (official + AUR packages, symlinks, native C builds, fonts & git-delta):**

```bash
git clone git@github.com:pdalmao/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh --packages
```

2. **Symlinks & native builds only (if packages are already installed):**

```bash
cd ~/dotfiles
./install.sh
```

3. **Add your private screenshot upload token:**

```bash
printf 'API_AUTH_TOKEN="YOUR_TOKEN_HERE"\n' > ~/.config/secrets/screenshot.env
chmod 600 ~/.config/secrets/screenshot.env
```

*(Optional: install [`.config/sddm/pixie`](.config/sddm/pixie) and [`system/sddm/`](system/sddm/) into `/usr/share/sddm` and `/etc/sddm.conf.d` with `sudo` if setting up SDDM from scratch.)*

---

## Syncing Changes

Because `~/.config/*` and home dotfiles are symlinked into `~/dotfiles`, edits take effect directly in the repository. Run:

```bash
dotpush
```

from any terminal to stage, commit, and push updates to GitHub.
