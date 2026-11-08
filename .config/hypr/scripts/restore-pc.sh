#!/usr/bin/env bash
# =============================================================================
# Full PC Restore Utility (from /run/media/pda/HDD/pda-desktop)
# =============================================================================
set -euo pipefail

BACKUP_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ ! -d "${BACKUP_ROOT}/system-state" ] && [ -d "/run/media/pda/HDD/pda-desktop/system-state" ]; then
    BACKUP_ROOT="/run/media/pda/HDD/pda-desktop"
fi

HOME_SRC="${BACKUP_ROOT}/home"
STATE_SRC="${BACKUP_ROOT}/system-state"
TARGET_HOME="${HOME:-/home/pda}"

echo "=================================================================="
echo "  PC Restore Utility"
echo "  Source: ${BACKUP_ROOT}"
echo "  Target: ${TARGET_HOME}"
echo "=================================================================="

if [ ! -d "$HOME_SRC" ] || [ ! -d "$STATE_SRC" ]; then
    echo "ERROR: Backup directories not found in ${BACKUP_ROOT}" >&2
    exit 1
fi

read -rp "1) Restore all home directory files from ${HOME_SRC} to ${TARGET_HOME}? [y/N] " ans
if [[ "$ans" =~ ^[Yy]$ ]]; then
    echo ":: Syncing home directory files..."
    rsync -rtv --modify-window=2 "${HOME_SRC}/" "${TARGET_HOME}/"

    if [ -f "${STATE_SRC}/dotfiles.tar.zst" ]; then
        echo ":: Restoring ~/dotfiles with exact Linux permissions & symlinks..."
        tar --zstd -xf "${STATE_SRC}/dotfiles.tar.zst" -C "${TARGET_HOME}"
    fi

    if [ -f "${STATE_SRC}/home-symlinks.txt" ]; then
        echo ":: Recreating home directory symlinks..."
        while IFS= read -r line; do
            link_rel="${line%% -> *}"
            target="${line#* -> }"
            if [ -n "$link_rel" ] && [ -n "$target" ]; then
                link_path="${TARGET_HOME}/${link_rel}"
                mkdir -p "$(dirname "$link_path")"
                rm -rf "$link_path"
                ln -s "$target" "$link_path" 2>/dev/null || true
            fi
        done < "${STATE_SRC}/home-symlinks.txt"
    fi

    echo ":: Fixing strict permissions on ~/.ssh, ~/.gnupg, and executable scripts..."
    [ -d "${TARGET_HOME}/.ssh" ] && chmod 700 "${TARGET_HOME}/.ssh" && chmod 600 "${TARGET_HOME}/.ssh"/* 2>/dev/null || true
    [ -d "${TARGET_HOME}/.ssh" ] && chmod 644 "${TARGET_HOME}/.ssh"/*.pub 2>/dev/null || true
    [ -d "${TARGET_HOME}/.gnupg" ] && chmod 700 "${TARGET_HOME}/.gnupg" && find "${TARGET_HOME}/.gnupg" -type f -exec chmod 600 {} + 2>/dev/null || true
    [ -f "${TARGET_HOME}/.smbcreds" ] && chmod 600 "${TARGET_HOME}/.smbcreds" || true
    [ -f "${TARGET_HOME}/.git-credentials" ] && chmod 600 "${TARGET_HOME}/.git-credentials" || true
    [ -d "${TARGET_HOME}/.local/bin" ] && chmod -R u+rwX "${TARGET_HOME}/.local/bin" || true
    [ -d "${TARGET_HOME}/.tarball-installations" ] && chmod -R u+rwX "${TARGET_HOME}/.tarball-installations" || true
    [ -d "${TARGET_HOME}/dotfiles/.config/hypr/scripts" ] && chmod +x "${TARGET_HOME}/dotfiles/.config/hypr/scripts"/*.sh 2>/dev/null || true
    [ -d "${TARGET_HOME}/dotfiles/.config/waybar" ] && chmod +x "${TARGET_HOME}/dotfiles/.config/waybar"/*.sh 2>/dev/null || true
    echo "✔ Home directory, dotfiles, symlinks, and permissions restored."
fi

read -rp "2) Reinstall all official & AUR packages from saved package lists? [y/N] " ans_pkg
if [[ "$ans_pkg" =~ ^[Yy]$ ]]; then
    if [ -f "${STATE_SRC}/pkglist-native.txt" ]; then
        echo ":: Installing official repository packages..."
        sudo pacman -S --needed - < "${STATE_SRC}/pkglist-native.txt"
    fi
    if [ -f "${STATE_SRC}/pkglist-aur.txt" ] && command -v paru >/dev/null 2>&1; then
        echo ":: Installing AUR packages via paru..."
        paru -S --needed - < "${STATE_SRC}/pkglist-aur.txt"
    fi
    if [ -f "${STATE_SRC}/flatpak-apps.txt" ] && command -v flatpak >/dev/null 2>&1; then
        echo ":: Installing Flatpak applications..."
        xargs -a "${STATE_SRC}/flatpak-apps.txt" -r flatpak install -y flathub
    fi
    echo "✔ Packages restored."
fi

echo "=================================================================="
echo "✔ Restore complete! Note: System /etc configs are archived in:"
echo "  ${STATE_SRC}/etc-configs.tar.zst"
echo "=================================================================="
