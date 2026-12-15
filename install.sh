#!/usr/bin/env bash
# =============================================================================
# Dotfiles Bootstrap, Package Installer & Symlink Manager
# =============================================================================
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_PACKAGES=false

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Options:
  --packages    Install required Arch/CachyOS repo and AUR packages first
  -h, --help    Show this help message and exit
EOF
}

for arg in "$@"; do
    case "$arg" in
        --packages)
            INSTALL_PACKAGES=true
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            usage >&2
            exit 1
            ;;
    esac
done

link_item() {
    local src="$1"
    local dst="$2"

    mkdir -p "$(dirname "$dst")"

    # Skip if destination already resolves cleanly to the same source path
    if [ -e "$dst" ] && [ "$(realpath -m "$dst")" = "$(realpath -m "$src")" ]; then
        return 0
    fi

    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        echo "   Backing up existing $dst -> ${dst}.bak"
        mv "$dst" "${dst}.bak"
    fi
    ln -sfn "$src" "$dst"
}

if [ "$INSTALL_PACKAGES" = true ]; then
    echo ":: Installing official repository packages..."
    REPO_PKGS=(
        hyprland hyprlock hypridle hyprpaper hyprpicker xdg-desktop-portal-hyprland
        rofi kitty swaync mako matugen waypaper wlogout
        grim slurp wl-clipboard cliphist libnotify
        fish atuin yazi git-delta fastfetch
        blueman pavucontrol playerctl brightnessctl
        jq python gcc libpulse wayland fontconfig pipewire obs-studio breeze-cursors
        gpu-screen-recorder
    )
    sudo pacman -S --needed "${REPO_PKGS[@]}"

    AUR_PKGS=(
        vicinae-bin waybar-git hyprshade grimblast-git
        obs-cmd obs-pipewire-audio-capture-bin
        oh-my-posh-bin ttf-google-sans-code-nf linuxmix-git
    )
    AUR_HELPER=""
    if command -v paru >/dev/null 2>&1; then
        AUR_HELPER="paru"
    elif command -v yay >/dev/null 2>&1; then
        AUR_HELPER="yay"
    fi

    if [ -n "$AUR_HELPER" ]; then
        echo ":: Installing AUR packages with $AUR_HELPER..."
        "$AUR_HELPER" -S --needed "${AUR_PKGS[@]}"
    else
        echo ":: Warning: neither paru nor yay found. Install AUR packages manually:"
        echo "   ${AUR_PKGS[*]}"
    fi
fi

echo ":: Linking ~/.config directories..."
mkdir -p "$HOME/.config" "$HOME/.local/lib"

for dir in hypr waybar rofi kitty mako swaync vicinae matugen wlogout waypaper fastfetch ohmyposh zshrc bashrc fish fontconfig drift quickshell; do
    link_item "$DOTFILES_DIR/.config/$dir" "$HOME/.config/$dir"
done

echo ":: Linking systemd user units..."
for unit in pc-backup.service pc-backup.timer linuxmix.service.d/override.conf hyprshade-daylight.service hyprshade-daylight.timer; do
    link_item "$DOTFILES_DIR/.config/systemd/user/$unit" "$HOME/.config/systemd/user/$unit"
done
systemctl --user daemon-reload 2>/dev/null || true

echo ":: Linking user D-Bus notification override (swaync priority over mako)..."
link_item "$DOTFILES_DIR/.local/share/dbus-1/services/org.freedesktop.Notifications.service" \
    "$HOME/.local/share/dbus-1/services/org.freedesktop.Notifications.service"

echo ":: Linking home dotfiles..."
for file in .zshrc .bashrc .gtkrc-2.0 .Xresources; do
    link_item "$DOTFILES_DIR/$file" "$HOME/$file"
done

echo ":: Building native C shims and Waybar modules..."
link_item "$DOTFILES_DIR/.local/lib/hyprpicker_notransform.c" "$HOME/.local/lib/hyprpicker_notransform.c"
if command -v gcc >/dev/null 2>&1; then
    gcc -shared -fPIC -O2 "$HOME/.local/lib/hyprpicker_notransform.c" \
        -o "$HOME/.local/lib/libhyprpicker_notransform.so" -ldl -lwayland-client
    echo "   Compiled ~/.local/lib/libhyprpicker_notransform.so"

    gcc -O2 "$DOTFILES_DIR/.config/waybar/chatmix.c" \
        -o "$DOTFILES_DIR/.config/waybar/chatmix" -lpulse -lm
    gcc -O2 "$DOTFILES_DIR/.config/waybar/visualiser.c" \
        -o "$DOTFILES_DIR/.config/waybar/visualiser" -lpulse -lm
    echo "   Compiled Waybar native binaries (chatmix & visualiser)"
else
    echo "   Warning: gcc not found; skipped compiling native C binaries."
fi

if command -v fc-cache >/dev/null 2>&1; then
    echo ":: Refreshing font cache..."
    fc-cache -f >/dev/null 2>&1 || true
fi

if command -v delta >/dev/null 2>&1; then
    echo ":: Configuring git-delta defaults..."
    git config --global core.pager delta
    git config --global interactive.diffFilter "delta --color-only"
    git config --global delta.navigate true
    git config --global delta.side-by-side true
    git config --global merge.conflictStyle zdiff3
fi

mkdir -p "$HOME/.config/secrets"
chmod 700 "$HOME/.config/secrets"
if [ ! -f "$HOME/.config/secrets/screenshot.env" ]; then
    echo ":: Note: upload screenshots require ~/.config/secrets/screenshot.env:"
    echo "   printf 'API_AUTH_TOKEN=\"YOUR_TOKEN_HERE\"\\n' > ~/.config/secrets/screenshot.env && chmod 600 ~/.config/secrets/screenshot.env"
fi

echo ":: Note: optional SDDM theme & monitor configs live in ~/dotfiles/.config/sddm/pixie and ~/dotfiles/system/sddm (requires sudo to install)."
echo ":: Done! All dotfiles are linked."
