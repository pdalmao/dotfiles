# pdalmao's Hyprland Dotfiles

Standalone **Hyprland (Lua)** desktop configuration for **CachyOS / Arch Linux** (AMD Ryzen 7 9800X3D + Radeon RX 9070 XT).

---

## Stack Overview

| Component | Tool | Config Path |
| :--- | :--- | :--- |
| **Compositor** | Hyprland (Native Lua API) | [`.config/hypr/`](.config/hypr/) |
| **Status Bar** | Waybar | [`.config/waybar/`](.config/waybar/) |
| **App Launcher & Menus** | Rofi (Wayland) | [`.config/rofi/`](.config/rofi/) |
| **Notifications** | Mako (`layer=overlay`) | [`.config/mako/config`](.config/mako/config) |
| **Terminal** | Kitty (`OneDark` + Matugen) | [`.config/kitty/kitty.conf`](.config/kitty/kitty.conf) |
| **Wallpaper & Theming** | Waypaper + Hyprpaper + Matugen | [`.config/waypaper/`](.config/waypaper/), [`.config/matugen/`](.config/matugen/) |
| **Lock & Idle** | Hyprlock + Hypridle | [`.config/hypr/hyprlock.conf`](.config/hypr/hyprlock.conf), [`.config/hypr/hypridle.conf`](.config/hypr/hypridle.conf) |
| **Logout Menu** | Wlogout | [`.config/wlogout/`](.config/wlogout/) |
| **Shell & Prompt** | Zsh / Bash + Oh-My-Posh + Fastfetch | [`.config/zshrc/`](.config/zshrc/), [`.config/ohmyposh/`](.config/ohmyposh/), [`.config/fastfetch/`](.config/fastfetch/) |

---

## Repository Structure

```text
~/dotfiles/
├── .config/
│   ├── hypr/
│   │   ├── hyprland.lua          # Main Hyprland Lua entry point
│   │   ├── colors.lua            # Matugen-generated Lua palette
│   │   ├── hyprlock.conf         # Lock screen
│   │   ├── hypridle.conf         # Idle daemon
│   │   ├── conf/                 # Modular Lua configuration
│   │   │   ├── monitor.lua       # DP-1 (3440x1440@165Hz) & DP-2 (vertical transform=1)
│   │   │   ├── environment.lua   # Wayland/Qt/GTK/Ozone env vars
│   │   │   ├── cursor.lua        # Hardware cursor & BreezeX theme
│   │   │   ├── keyboard.lua      # Input & gb_accents layout
│   │   │   ├── autostart.lua     # DBus sync, daemons & startup apps
│   │   │   ├── window.lua        # Gaps, borders & tearing
│   │   │   ├── decoration.lua    # Blur, rounding & shadows
│   │   │   ├── animation.lua     # Bezier curves & animations
│   │   │   ├── layout.lua        # Dwindle & bind options
│   │   │   ├── workspace.lua     # Workspace rules
│   │   │   ├── windowrule.lua    # Layer & window rules
│   │   │   ├── misc.lua          # Misc, XWayland & Direct Scanout
│   │   │   ├── keybinding.lua    # Keybindings & Game Mode toggle
│   │   │   └── custom.lua        # User overrides
│   │   └── scripts/              # Screenshot, wallpaper, cliphist & GPU toggle scripts
│   ├── waybar/                   # Waybar config, stylesheet & theme switcher
│   ├── rofi/                     # Rofi menus & shared settings.rasi
│   ├── kitty/                    # Kitty terminal config & OneDark theme
│   ├── mako/                     # Mako overlay notification config
│   ├── matugen/                  # Material You color templates (including Lua template)
│   ├── wlogout/                  # Power menu layout & styles
│   ├── waypaper/                 # Wallpaper GUI settings
│   ├── fastfetch/                # Terminal system fetch
│   ├── ohmyposh/                 # Prompt theme (zen.toml)
│   ├── zshrc/                    # Modular Zsh config (00-init..30-autostart)
│   ├── bashrc/                   # Modular Bash config (00-init..30-autostart)
│   └── fish/                     # Fish shell config
├── .local/lib/
│   └── hyprpicker_notransform.c  # LD_PRELOAD shim fixing vertical monitor stretch in hyprpicker -r -z
├── .zshrc
├── .bashrc
└── install.sh                    # One-command symlink & build script
```

---

## Key Features & Custom Fixes

* **Vertical Monitor Screen-Freeze Fix (`hyprpicker_notransform.c`):**
  * Fixes `hyprpicker -r -z` stretching and inverting rotated (`transform = 1`) monitors during region screenshots by intercepting `wl_surface_set_buffer_transform` on `zwlr_layer_surface_v1` overlays.
* **Fullscreen Game Notifications (`mako`):**
  * Uses `layer=overlay` so notifications render cleanly over fullscreen Wayland/XWayland games.
* **Pure Lua Game Mode (`SUPER + ALT + G`):**
  * Toggles animations, blur, shadows, gaps, and rounding dynamically via Hyprland's Lua API and restores via `hl.dsp.reload_config()`.
* **GPU Optimization Toggle (`revert-gpu-opts`):**
  * Quickly switches hardware cursors (`no_hardware_cursors`) and fullscreen game direct scanout (`direct_scanout = 2`) on or off.

---

## Installation on a New Machine

```bash
git clone git@github.com:pdalmao/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

---

## Syncing Changes

Because `~/.config/*` and `~/.zshrc` are symlinked directly into `~/dotfiles`, any edits you make in `~/.config/` are immediately reflected in this repository. Run:

```bash
dotpush
```

from any terminal to stage, commit, and push all changes to GitHub.
