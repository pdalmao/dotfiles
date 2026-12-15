#!/usr/bin/env bash
#  _      __     ____
# | | /| / /__ _/ / /__  ___ ____  ___ ____
# | |/ |/ / _ `/ / / _ \/ _ `/ _ \/ -_) __/
# |__/|__/\_,_/_/_/ .__/\_,_/ .__/\__/_/
#                /_/       /_/

_writeLog() {
    echo ":: $1"
}

use_cache=1
force_generate=0

cache_folder="$HOME/.cache/hyprland-dotfiles"
generatedversions="$cache_folder/wallpaper-generated"
mkdir -p "$cache_folder" "$generatedversions"

# Guard against recursive trigger when waypaper sets an effect-processed image
waypaperrunning="$cache_folder/waypaper-running"
if [[ -f "$waypaperrunning" ]]; then
    rm -f "$waypaperrunning"
    exit 0
fi

cachefile="$cache_folder/current_wallpaper"
wallpapereffect="$cache_folder/wallpaper-effect"
blurredwallpaper="$cache_folder/blurred_wallpaper.png"
squarewallpaper="$cache_folder/square_wallpaper.png"
rasifile="$cache_folder/current_wallpaper.rasi"
defaultwallpaper="$HOME/.config/hypr/assets/default.jpg"
blur="50x30"

# -----------------------------------------------------
# Get selected wallpaper
# -----------------------------------------------------
if [[ -z "${1:-}" ]]; then
    if [[ -f "$cachefile" ]]; then
        IFS= read -r wallpaper < "$cachefile"
    else
        wallpaper="$defaultwallpaper"
    fi
else
    wallpaper="$1"
fi

used_wallpaper="$wallpaper"
tmpwallpaper="$wallpaper"
_writeLog "Setting wallpaper with source image $wallpaper"

printf '%s\n' "$wallpaper" > "$cachefile"
_writeLog "Path of current wallpaper copied to $cachefile"

wallpaperfilename="$(basename "$wallpaper")"
_writeLog "Wallpaper Filename: $wallpaperfilename"

# -----------------------------------------------------
# Wallpaper Effects
# -----------------------------------------------------
effect="off"
if [[ -f "$wallpapereffect" ]]; then
    IFS= read -r effect < "$wallpapereffect"
fi

if [[ -n "$effect" && "$effect" != "off" && -f "$HOME/.config/hypr/effects/wallpaper/$effect" ]]; then
    used_wallpaper="$generatedversions/$effect-$wallpaperfilename"
    if [[ -f "$used_wallpaper" && "$force_generate" == "0" && "$use_cache" == "1" ]]; then
        _writeLog "Use cached wallpaper $effect-$wallpaperfilename"
    else
        _writeLog "Generate new cached wallpaper $effect-$wallpaperfilename with effect $effect"
        notify-send --replace-id=1 "Using wallpaper effect $effect..." "with image $wallpaperfilename" -h int:value:33
        # shellcheck source=/dev/null
        source "$HOME/.config/hypr/effects/wallpaper/$effect"
    fi
    _writeLog "Setting wallpaper with $used_wallpaper"
    touch "$waypaperrunning"
    waypaper --wallpaper "$used_wallpaper"
else
    effect="off"
    _writeLog "Wallpaper effect is set to off"
fi

# -----------------------------------------------------
# Detect Theme & Execute Matugen
# -----------------------------------------------------
SETTINGS_FILE="$HOME/.config/gtk-3.0/settings.ini"
THEME_PREF="1"
if [[ -f "$SETTINGS_FILE" ]]; then
    THEME_PREF=$(awk -F'=' '/^gtk-application-prefer-dark-theme[[:space:]]*=/ { gsub(/[[:space:]]/, "", $2); print $2 }' "$SETTINGS_FILE")
fi

_writeLog "Execute matugen with $used_wallpaper"
if [[ "${THEME_PREF:-1}" == "0" || "${THEME_PREF:-}" == "false" ]]; then
    matugen image "$used_wallpaper" -m "light" --source-color-index 0
else
    matugen image "$used_wallpaper" -m "dark" --source-color-index 0
fi

# -----------------------------------------------------
# Reload Waybar & Pywalfox
# -----------------------------------------------------
if [[ "$("$HOME/.config/hypr/scripts/shell-ctl.sh" backend 2>/dev/null || echo waybar)" != "quickshell" ]] && ! pgrep -x quickshell >/dev/null 2>&1; then
    sleep 1
    "$HOME/.config/waybar/launch.sh"
fi

if command -v pywalfox >/dev/null 2>&1; then
    pywalfox update
fi

# -----------------------------------------------------
# Create blurred wallpaper (single-pass resize + blur)
# -----------------------------------------------------
cached_blur="$generatedversions/blur-$blur-$effect-$wallpaperfilename.png"
if [[ -f "$cached_blur" && "$force_generate" == "0" && "$use_cache" == "1" ]]; then
    _writeLog "Use cached wallpaper blur-$blur-$effect-$wallpaperfilename"
    cp -f "$cached_blur" "$blurredwallpaper"
else
    _writeLog "Generate new cached wallpaper blur-$blur-$effect-$wallpaperfilename with blur $blur"
    if [[ "$blur" != "0x0" ]]; then
        magick "$used_wallpaper" -resize 75% -blur "$blur" "$blurredwallpaper"
    else
        magick "$used_wallpaper" -resize 75% "$blurredwallpaper"
    fi
    cp -f "$blurredwallpaper" "$cached_blur"
fi

# -----------------------------------------------------
# Create rasi file
# -----------------------------------------------------
printf '* { current-image: url("%s", height); }\n' "$blurredwallpaper" > "$rasifile"

# -----------------------------------------------------
# Create square wallpaper
# -----------------------------------------------------
cached_square="$generatedversions/square-$wallpaperfilename.png"
if [[ -f "$cached_square" && "$force_generate" == "0" && "$use_cache" == "1" ]]; then
    _writeLog "Use cached wallpaper square-$wallpaperfilename.png"
    cp -f "$cached_square" "$squarewallpaper"
else
    _writeLog "Generate new cached wallpaper square-$wallpaperfilename"
    magick "$tmpwallpaper" -gravity Center -extent 1:1 "$squarewallpaper"
    cp -f "$squarewallpaper" "$cached_square"
fi

# -----------------------------------------------------
# Sync active & blurred wallpaper to SDDM (pixie theme)
# -----------------------------------------------------
if [[ -w "/usr/share/sddm/themes/pixie/assets" ]]; then
    cp -f "$blurredwallpaper" "/usr/share/sddm/themes/pixie/assets/blurred_wallpaper.png"
    cp -f "$used_wallpaper" "/usr/share/sddm/themes/pixie/assets/background.jpg"
    chmod 644 "/usr/share/sddm/themes/pixie/assets/blurred_wallpaper.png" "/usr/share/sddm/themes/pixie/assets/background.jpg" 2>/dev/null || true
    _writeLog "Synced blurred wallpaper to SDDM theme"
fi
