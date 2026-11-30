#!/usr/bin/env bash
# =============================================================================
# Dotfiles Bootstrap & Symlink Installer
# =============================================================================
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo ":: Linking ~/.config directories..."
mkdir -p "$HOME/.config" "$HOME/.local/lib"

for dir in hypr waybar rofi kitty mako swaync vicinae matugen wlogout waypaper fastfetch ohmyposh zshrc bashrc fish fontconfig; do
    target="$HOME/.config/$dir"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "   Backing up existing $target -> ${target}.bak"
        mv "$target" "${target}.bak"
    fi
    ln -sfn "$DOTFILES_DIR/.config/$dir" "$target"
done

echo ":: Linking home dotfiles..."
for file in .zshrc .bashrc .gtkrc-2.0 .Xresources; do
    target="$HOME/$file"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "   Backing up existing $target -> ${target}.bak"
        mv "$target" "${target}.bak"
    fi
    ln -sfn "$DOTFILES_DIR/$file" "$target"
done

echo ":: Building libhyprpicker_notransform.so shim..."
ln -sfn "$DOTFILES_DIR/.local/lib/hyprpicker_notransform.c" "$HOME/.local/lib/hyprpicker_notransform.c"
if command -v gcc >/dev/null 2>&1; then
    gcc -shared -fPIC -O2 "$HOME/.local/lib/hyprpicker_notransform.c" \
        -o "$HOME/.local/lib/libhyprpicker_notransform.so" -ldl -lwayland-client
    echo "   Compiled ~/.local/lib/libhyprpicker_notransform.so"

    gcc -O2 "$DOTFILES_DIR/.config/waybar/chatmix.c" \
        -o "$DOTFILES_DIR/.config/waybar/chatmix" -lpulse -lm
    gcc -O2 "$DOTFILES_DIR/.config/waybar/visualiser.c" \
        -o "$DOTFILES_DIR/.config/waybar/visualiser" -lpulse -lm
    echo "   Compiled Waybar native binaries (chatmix & visualiser)"
fi

echo ":: Done! All dotfiles are linked."
