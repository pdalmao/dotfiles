#!/usr/bin/env bash
# =============================================================================
# Automated PC Backup Service -> /run/media/pda/HDD/pda-desktop
# =============================================================================
set -uo pipefail

BACKUP_ROOT="/run/media/pda/HDD/pda-desktop"
HOME_DEST="${BACKUP_ROOT}/home"
STATE_DEST="${BACKUP_ROOT}/system-state"
SNAP_ROOT="${BACKUP_ROOT}/snapshots"
TIMESTAMP="$(date +%Y-%m-%d_%H-%M-%S)"
SNAP_DEST="${SNAP_ROOT}/${TIMESTAMP}"
LOG_FILE="${BACKUP_ROOT}/backup.log"
RETENTION_DAYS=14

notify_user() {
    local urgency="$1"
    local title="$2"
    local body="$3"
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -u "$urgency" -a "PC Backup" -i drive-harddisk "$title" "$body" 2>/dev/null || true
    fi
}

echo "=================================================================="
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Starting backup to ${BACKUP_ROOT}"
echo "=================================================================="

# Trigger systemd automount on /run/media/pda/HDD and verify access
if ! ls /run/media/pda/HDD >/dev/null 2>&1; then
    notify_user critical "Backup Failed" "Network drive /run/media/pda/HDD is unreachable."
    echo "ERROR: Network drive /run/media/pda/HDD is unreachable." >&2
    exit 1
fi

mkdir -p "$HOME_DEST" "$STATE_DEST" "$SNAP_ROOT" || {
    notify_user critical "Backup Failed" "Could not create backup directories in ${BACKUP_ROOT}."
    exit 1
}

# Rotate backup.log if it grows past 5 MiB
if [ -f "$LOG_FILE" ] && [ "$(stat -c%s "$LOG_FILE" 2>/dev/null || echo 0)" -gt 5242880 ]; then
    tail -n 500 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv -f "${LOG_FILE}.tmp" "$LOG_FILE"
fi

# 1. Export package lists & symlink manifest
echo ":: Saving package lists and symlink manifest..."
pacman -Qqe > "${STATE_DEST}/pkglist-all-explicit.txt" 2>/dev/null || true
pacman -Qqen > "${STATE_DEST}/pkglist-native.txt" 2>/dev/null || true
pacman -Qqem > "${STATE_DEST}/pkglist-aur.txt" 2>/dev/null || true
if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app --columns=application > "${STATE_DEST}/flatpak-apps.txt" 2>/dev/null || true
fi

find /home/pda -maxdepth 3 -type l -printf '%P -> %l\n' > "${STATE_DEST}/home-symlinks.txt" 2>/dev/null || true

# 2. Archive ~/dotfiles (preserving all Linux symlinks, permissions & git history)
echo ":: Archiving ~/dotfiles with full POSIX permissions and symlinks..."
tar --zstd -cf "${STATE_DEST}/dotfiles.tar.zst" -C /home/pda dotfiles 2>/dev/null || true
cp -f /home/pda/dotfiles/.config/hypr/scripts/restore-pc.sh "${BACKUP_ROOT}/restore-pc.sh" 2>/dev/null || true

# 3. Archive readable /etc system configurations
echo ":: Archiving /etc system configuration files..."
tar --zstd -cf "${STATE_DEST}/etc-configs.tar.zst" \
    --ignore-failed-read \
    -C / \
    etc/fstab \
    etc/hostname \
    etc/hosts \
    etc/locale.conf \
    etc/vconsole.conf \
    etc/mkinitcpio.conf \
    etc/pacman.conf \
    etc/updatedb.conf \
    etc/lact/config.yaml \
    etc/environment \
    etc/systemd/system \
    etc/udev/rules.d \
    2>/dev/null || true

# 4. Incremental rsync of /home/pda to NAS (SMB-safe flags + 14-day version history)
echo ":: Running incremental rsync of /home/pda to ${HOME_DEST}..."

EXCLUDE_ARGS=(
    --exclude='.cache/'
    --exclude='.local/share/Trash/'
    --exclude='.local/share/Steam/steamapps/'
    --exclude='.local/share/Steam/ubuntu12_32/'
    --exclude='.local/share/Steam/ubuntu12_64/'
    --exclude='.local/share/Steam/package/'
    --exclude='.local/share/Steam/logs/'
    --exclude='.local/share/Steam/appcache/'
    --exclude='.local/share/Steam/depotcache/'
    --exclude='.local/share/Steam/config/htmlcache/'
    --exclude='.local/share/Steam/compatibilitytools.d/'
    --exclude='.local/share/Steam/steamrt64/'
    --exclude='.local/share/Steam/steamrt32/'
    --exclude='.local/share/Steam/steamui/'
    --exclude='.local/share/Steam/linux32/'
    --exclude='.local/share/Steam/linux64/'
    --exclude='.local/share/lutris/runners/'
    --exclude='.local/share/lutris/runtime/'
    --exclude='.local/share/umu/'
    --exclude='.local/share/flatpak/'
    --exclude='.local/share/Euro Truck Simulator 2/mod/'
    --exclude='.local/share/Euro Truck Simulator 2/cache/'
    --exclude='.local/share/DaVinciResolve/logs/'
    --exclude='.local/bin/agy*'
    --exclude='.var/'
    --exclude='.cargo/registry/'
    --exclude='.cargo/git/'
    --exclude='go/pkg/mod/'
    --exclude='.bun/install/cache/'
    --exclude='.npm/'
    --exclude='.gemini/antigravity-cli/brain/'
    --exclude='.wine/drive_c/windows/'
    --exclude='.wine/drive_c/Program Files/'
    --exclude='.wine/drive_c/Program Files (x86)/'
    --exclude='*/Cache/*'
    --exclude='*/Code Cache/*'
    --exclude='*/GPUCache/*'
    --exclude='*/ShaderCache/*'
    --exclude='*/DawnCache/*'
    --exclude='*/GrShaderCache/*'
    --exclude='*/Service Worker/CacheStorage/*'
    --exclude='*/Crashpad/*'
    --exclude='*/node_modules/'
    --exclude='.config/r2modmanPlus-local/'
    --exclude='.config/discord/GPUPersistentCache/'
    --exclude='.config/discord/logs/'
    --exclude='.config/discord/component_crx_cache/'
    --exclude='.tarball-installations/'
    --exclude='.zen/*/storage/default/https*'
    --exclude='.zen/*/cache2/'
    --exclude='.mozilla/firefox/*/storage/default/https*'
    --exclude='.mozilla/firefox/*/cache2/'
    --exclude='Videos/CacheClip/'
)

rsync -rt \
    --stats \
    --info=nonreg0 \
    --no-links \
    --chmod=Du+rwx \
    --modify-window=2 \
    --delete \
    --backup \
    --backup-dir="${SNAP_DEST}" \
    "${EXCLUDE_ARGS[@]}" \
    /home/pda/ "${HOME_DEST}/" | tee -a "$LOG_FILE"

RSYNC_EXIT=${PIPESTATUS[0]}

# Remove snapshot folder if no files were overwritten/deleted in this run
if [ -d "$SNAP_DEST" ] && [ -z "$(ls -A "$SNAP_DEST" 2>/dev/null)" ]; then
    rmdir "$SNAP_DEST" 2>/dev/null || true
fi

# 5. Prune old snapshots (> RETENTION_DAYS)
echo ":: Pruning snapshots older than ${RETENTION_DAYS} days..."
find "$SNAP_ROOT" -mindepth 1 -maxdepth 1 -type d -mtime +"$RETENTION_DAYS" -exec rm -rf {} + 2>/dev/null || true

# Record completion timestamp
date '+%Y-%m-%d %H:%M:%S' > "${BACKUP_ROOT}/LAST_BACKUP.txt"

# rsync exit code 0 = success, 23/24 = partial transfer due to vanished temp files or locked sockets
if [ "$RSYNC_EXIT" -eq 0 ] || [ "$RSYNC_EXIT" -eq 23 ] || [ "$RSYNC_EXIT" -eq 24 ]; then
    echo "✔ Backup completed successfully at $(date '+%Y-%m-%d %H:%M:%S')." | tee -a "$LOG_FILE"
    notify_user low "Backup Complete" "PC backed up to /run/media/pda/HDD/pda-desktop"
    exit 0
else
    echo "✖ Backup finished with rsync exit code ${RSYNC_EXIT}." | tee -a "$LOG_FILE"
    notify_user critical "Backup Error" "Backup exited with code ${RSYNC_EXIT}. Check ${LOG_FILE}."
    exit "$RSYNC_EXIT"
fi
