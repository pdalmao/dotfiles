#!/usr/bin/env bash
# Interactive cleanup of unused packages, replaced desktop stack, and unused Flatpaks.
# Kept intentionally:
#   - llama-cpp / ggml-hip / ROCm stack (Qwen3.6-35B local inference)
#   - obs-studio, obs-cmd, obs-pipewire-audio-capture-bin
#   - vlc, vlc-plugins-all, gparted, thefuck
#   - Flatpaks: Prism Launcher & Dolphin Emulator
#   - Active dotfiles runtime deps (wf-recorder, waypaper, alacritty, python-pywalfox, deno, playerctl, imagemagick)
set -euo pipefail

echo ":: Ensuring dotfiles runtime dependencies stay marked explicitly installed..."
KEEP_EXPLICIT=(
    playerctl
    imagemagick
    brightnessctl
    nm-connection-editor
)
TO_KEEP_EXPLICIT=()
for pkg in "${KEEP_EXPLICIT[@]}"; do
    if pacman -Qq "$pkg" >/dev/null 2>&1; then
        TO_KEEP_EXPLICIT+=("$pkg")
    fi
done
if (( ${#TO_KEEP_EXPLICIT[@]} > 0 )); then
    sudo pacman -D --asexplicit "${TO_KEEP_EXPLICIT[@]}"
fi

CANDIDATE_PKGS=(
    # 1. Leftovers, unused kernels/bootloader/AUR/shell tools
    linux-headers
    linux-cachyos-eac             # Comment out if you boot the EAC kernel for Easy Anti-Cheat v2 games
    cachyos-eac-signing-key
    systemd-boot-cachyos-signed
    os-prober
    yay
    octopi
    pacseek
    cachyos-packageinstaller
    cachyos-hello
    cachyos-zsh-config
    cachyos-micro-settings
    micro

    # 2. Replaced desktop stack (Quickshell + Vicinae replaced Waybar/SwayNC/Mako/Rofi/Wlogout/etc.)
    cachyos-hyprland-settings
    waybar-git
    swaync
    mako
    rofi
    rofi-emoji
    cliphist
    wofi
    bemenu
    bemenu-wayland
    wlogout
    wob
    swaybg
    swaylock-effects-git
    swaylock-fancy-git
    polkit-kde-agent
    cachyos-wallpapers
    cachyos-nord-gtk-theme-git
    kvantum
    kvantum-theme-nordic-git
    capitaine-cursors
    awesome-terminal-fonts

    # 3. Unused hardware, filesystems, networking, legacy X11 & overlapping CJK fonts
    blueman
    bluez-hid2hci
    xpadneo-dkms
    dmraid
    lvm2
    xfsprogs
    jfsutils
    f2fs-tools
    nilfs-utils
    fsarchiver
    nfs-utils
    iwd
    dhclient
    netctl
    xl2tpd
    modemmanager
    usb_modeswitch
    ntp
    minicom
    s-nail
    xf86-video-amdgpu
    xorg-xinit
    xorg-xdpyinfo
    xorg-xhost
    xorg-xkill
    adobe-source-han-sans-cn-fonts
    adobe-source-han-sans-jp-fonts
    adobe-source-han-sans-kr-fonts
    opendesktop-fonts

    # 4. Optional apps (llama-cpp/ggml-hip, obs-studio, vlc, gparted & thefuck are kept)
    jdk-openjdk
    kdenlive
    r2modman-bin
    balena-etcher-bin
    rust                          # Comment out if you build Rust AUR packages from source
    go                            # Comment out if you build Go AUR packages from source
    bun
    audacity
    filezilla
    qdirstat-bin
    lutris
    openrgb
    gde-creator-bin
    pokemon-colorscripts-git
    tty-clock
    figlet
    epr-git
    smassh-bin
    python-shodan
    htop
    glances
    new-lg4ff-dkms-git            # Comment out if you still use a Logitech steering wheel
)

# Only remove Plymouth packages once the 'plymouth' hook is removed from /etc/mkinitcpio.conf
if rg -q '^\s*HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf 2>/dev/null; then
    echo ":: Skipping plymouth & cachyos-plymouth-bootanimation (the 'plymouth' hook is still present in /etc/mkinitcpio.conf)."
    echo "   Remove 'plymouth' from /etc/mkinitcpio.conf & 'splash' from /etc/default/limine, run 'sudo limine-mkinitcpio', then re-run this script."
else
    CANDIDATE_PKGS+=(plymouth cachyos-plymouth-bootanimation)
fi

TO_REMOVE=()
for pkg in "${CANDIDATE_PKGS[@]}"; do
    if pacman -Qq "$pkg" >/dev/null 2>&1; then
        TO_REMOVE+=("$pkg")
    fi
done

if (( ${#TO_REMOVE[@]} > 0 )); then
    echo ":: Removing ${#TO_REMOVE[@]} unused pacman/AUR packages (interactive confirmation)..."
    sudo pacman -Rns "${TO_REMOVE[@]}"
else
    echo ":: No matching unused pacman/AUR packages found."
fi

if command -v flatpak >/dev/null 2>&1; then
    # Kept Flatpaks: org.prismlauncher.PrismLauncher, org.DolphinEmu.dolphin-emu
    FLATPAK_REMOVE=(
        io.github.berarma.Oversteer   # Comment out if you still use a Logitech steering wheel
        org.ladybird.Ladybird
        com.github.PintaProject.Pinta
        com.github.wwmm.easyeffects
    )
    TO_REMOVE_FLATPAK=()
    for app in "${FLATPAK_REMOVE[@]}"; do
        if flatpak info "$app" >/dev/null 2>&1; then
            TO_REMOVE_FLATPAK+=("$app")
        fi
    done

    if (( ${#TO_REMOVE_FLATPAK[@]} > 0 )); then
        echo ":: Removing ${#TO_REMOVE_FLATPAK[@]} unused Flatpak apps..."
        flatpak uninstall "${TO_REMOVE_FLATPAK[@]}"
    else
        echo ":: No matching unused Flatpak apps found."
    fi

    echo ":: Pruning unused Flatpak runtimes..."
    flatpak uninstall --unused
fi

echo ":: Cleanup complete."
