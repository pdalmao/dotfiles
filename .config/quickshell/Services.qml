pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Services.Mpris

QtObject {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string primaryMonitor: "DP-1"
    readonly property string secondaryMonitor: "DP-2"

    // Shared popup / overlay state
    property bool controlCentreOpen: false
    property bool gpuPopupOpen: false
    property bool calendarPopupOpen: false
    property bool trayDrawerOpen: false
    property bool powerMenuOpen: false
    property bool mediaPopupOpen: false
    property bool galleryPopupOpen: false
    property bool wallpaperPopupOpen: false
    property bool tweaksPopupOpen: false
    property bool dp2DrawerOpen: false

    // Selected player override for MediaPopup
    property string selectedMediaDbus: ""

    // On-demand drawer payloads
    property var galleryShots: []
    property var galleryClips: []
    property bool galleryLoading: false

    property var wallpaperItems: []
    property string wallpaperCurrent: ""
    property string wallpaperDir: ""
    property bool wallpaperLoading: false

    property var tweaksFeatures: ({})
    property string tweaksShader: ""
    property bool tweaksHdr: false

    property var backupInfo: ({
        activeState: "unknown",
        result: "unknown",
        lastRun: "Unknown",
        timerActive: true,
        nextRun: "Unknown"
    })
    property int updatesCount: 0
    property var updatesPackages: []
    property bool updatesLoading: false

    // Alternating Sit / Stand posture timer (DP-2 Edge Drawer — automatic by default)
    readonly property string standupConfigPath: home + "/.local/share/quickshell/standup-config.json"
    property int standupSitMinutes: 30
    property int standupStandMinutes: 30
    property string standupPhase: "sit" // "sit" or "stand"
    readonly property int standupActiveDurationSec: (standupPhase === "stand" ? standupStandMinutes : standupSitMinutes) * 60
    property int standupRemainingSec: 1800
    property bool standupRunning: true
    property bool standupUserPaused: false
    property bool postureBannerVisible: false
    property string postureBannerPhase: "stand"
    property string postureBannerSubtitle: ""
    readonly property var standStretches: [
        "Roll shoulders back & open chest (20s)",
        "Reach overhead & gentle side bend (20s)",
        "Calf raises × 15 & shake out legs",
        "Hip flexor & quad stretch (20s)",
        "Clasp hands behind back & stretch chest (20s)",
        "Slow neck tilt left & right (20s)"
    ]
    readonly property var sitStretches: [
        "Wrist & forearm flexor stretch (20s)",
        "20-20-20 eye rest: look 20 ft away (20s)",
        "Seated spinal twist left & right (20s)",
        "Drop shoulders & relax jaw (20s)",
        "Ankle circles × 10 each side",
        "Finger spread & hand shake-out (20s)"
    ]
    property int standStretchIndex: 0
    property int sitStretchIndex: 0
    property string currentStretchText: standStretches[0]
    property string postureBannerStretch: ""
    property bool stretchTimerActive: false
    property int stretchRemainingSec: 20

    // Persistent scratchpad (DP-2 Edge Drawer)
    readonly property string scratchpadPath: home + "/.local/share/quickshell/scratchpad.txt"
    property string scratchpadText: ""
    property bool scratchpadDirty: false

    // Volume & OSD state
    property int volumePercent: 50
    property bool volumeMuted: false
    property bool volumeInitialised: false
    property bool osdVisible: false

    // ShareX-style GIF recorder overlay state
    property bool gifActive: false
    property string gifMonitor: ""
    property int gifX: 0
    property int gifY: 0
    property int gifW: 0
    property int gifH: 0
    property string gifStatus: "recording"
    property real gifElapsedBaseMs: 0
    property real gifStartedAtMs: 0
    property int gifDisplaySeconds: 0

    // System telemetry (/proc)
    property int cpuPercent: 0
    property int ramPercent: 0
    property real ramUsedGiB: 0.0
    property real ramTotalGiB: 0.0
    property real _prevTotal: 0
    property real _prevIdle: 0

    // Script-backed telemetry (single shared instance across both monitors)
    property string gpuText: "0%"
    property string gpuTooltip: ""
    property string gpuClass: "normal"
    property var gpuDetails: []

    property string tempText: "--°C"
    property string tempTooltip: ""
    property string tempClass: "normal"
    property var tempDetails: []

    property string replayText: ""
    property string replayTooltip: ""
    property string replayClass: ""

    property string mediaText: ""
    property string mediaTooltip: ""
    property string mediaClass: ""
    property string mediaAlt: ""
    property string mediaPlayer: ""

    property string visualiserText: ""
    property string visualiserTooltip: ""

    property string chatmixText: ""
    property string chatmixTooltip: ""
    property string chatmixClass: ""

    property string headsetText: ""
    property string headsetTooltip: ""
    property string headsetClass: ""
    property string headsetPercent: ""
    property string _headsetSysfsDir: ""
    property string _headsetRawStatus: ""
    property string _headsetRawCap: ""
    property bool _headsetNotifiedFull: false

    // Quick Action states (synced with swaync-action.sh)
    property bool dndEnabled: false
    property bool nightLightActive: false
    property bool gameModeActive: false
    property bool performancePower: false

    // Notifications & toast queue
    property var toastItems: []
    readonly property var notificationModel: notifServer.trackedNotifications
    readonly property int notificationCount: notifServer.trackedNotifications ? notifServer.trackedNotifications.values.length : 0

    // Active MPRIS player (respects manual switcher selection, else currently playing, else bar player)
    readonly property var activePlayer: {
        const list = Mpris.players.values
        if (!list || list.length === 0)
            return null
        if (root.selectedMediaDbus.length > 0) {
            for (let i = 0; i < list.length; i++) {
                if (list[i].dbusName === root.selectedMediaDbus)
                    return list[i]
            }
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying)
                return list[i]
        }
        const preferred = root.mediaAlt ? root.mediaAlt.toLowerCase() : ""
        if (preferred.length > 0) {
            for (let i = 0; i < list.length; i++) {
                const pl = list[i]
                const d = (pl.desktopEntry || "").toLowerCase()
                const id = (pl.identity || "").toLowerCase()
                const db = (pl.dbusName || "").toLowerCase()
                if (d === preferred || id.indexOf(preferred) !== -1 || db.indexOf(preferred) !== -1)
                    return pl
            }
        }
        return list[0]
    }

    function safeJsonParse(raw) {
        if (!raw)
            return null
        const trimmed = raw.trim()
        if (trimmed.length === 0)
            return null
        try {
            return JSON.parse(trimmed)
        } catch (e) {
            return null
        }
    }

    function decodeMediaText(raw) {
        if (!raw)
            return ""
        return String(raw)
            .replace(/<\/?i>/gi, "")
            .replace(/&amp;/g, "&")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"")
            .replace(/&#x27;|&#39;|&apos;/g, "'")
    }

    function sparkBar(pct) {
        const glyphs = [" ", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
        const idx = Math.max(0, Math.min(glyphs.length - 1, Math.round((pct / 100) * (glyphs.length - 1))))
        return glyphs[idx]
    }

    function pad2(n) {
        return n < 10 ? (" " + n) : String(n)
    }

    function execDetached(cmd) {
        Quickshell.execDetached(cmd)
    }

    function mediaControl(action) {
        if (mediaPlayer.length > 0)
            execDetached(["playerctl", "-p", mediaPlayer, action])
        else
            execDetached(["playerctl", action])
    }

    function launchAppMenu() {
        execDetached(["bash", "-c", "if command -v vicinae >/dev/null 2>&1; then vicinae toggle; else pkill -x rofi || rofi -show drun; fi"])
    }

    function closeAllPopups(exceptName) {
        if (exceptName !== "control") controlCentreOpen = false
        if (exceptName !== "gpu") gpuPopupOpen = false
        if (exceptName !== "calendar") calendarPopupOpen = false
        if (exceptName !== "tray") trayDrawerOpen = false
        if (exceptName !== "power") powerMenuOpen = false
        if (exceptName !== "media") mediaPopupOpen = false
        if (exceptName !== "gallery") galleryPopupOpen = false
        if (exceptName !== "wallpaper") wallpaperPopupOpen = false
        if (exceptName !== "tweaks") tweaksPopupOpen = false
    }

    function toggleMediaPopup() {
        const next = !mediaPopupOpen
        closeAllPopups("media")
        mediaPopupOpen = next
    }

    function toggleGalleryPopup() {
        const next = !galleryPopupOpen
        closeAllPopups("gallery")
        galleryPopupOpen = next
        if (next)
            refreshGallery()
    }

    function toggleWallpaperPopup() {
        const next = !wallpaperPopupOpen
        closeAllPopups("wallpaper")
        wallpaperPopupOpen = next
        if (next)
            refreshWallpapers()
    }

    function toggleTweaksPopup() {
        const next = !tweaksPopupOpen
        closeAllPopups("tweaks")
        tweaksPopupOpen = next
        if (next)
            refreshTweaks()
    }

    function toggleDp2Drawer() {
        dp2DrawerOpen = !dp2DrawerOpen
        if (dp2DrawerOpen) {
            refreshBackupStatus()
            if (!updatesLoading && updatesPackages.length === 0)
                refreshUpdates()
        }
    }

    function selectMediaPlayer(playerObj) {
        selectedMediaDbus = playerObj && playerObj.dbusName ? String(playerObj.dbusName) : ""
    }

    function refreshGallery() {
        galleryLoading = true
        if (!galleryProc.running)
            galleryProc.running = true
    }

    function refreshWallpapers() {
        wallpaperLoading = true
        if (!wallpaperProc.running)
            wallpaperProc.running = true
    }

    function refreshTweaks() {
        if (!tweaksProc.running)
            tweaksProc.running = true
    }

    function refreshBackupStatus() {
        if (!backupProc.running)
            backupProc.running = true
    }

    function refreshUpdates() {
        updatesLoading = true
        if (!updatesProc.running)
            updatesProc.running = true
    }

    function applyWallpaper(path) {
        if (!path)
            return
        wallpaperCurrent = path
        execDetached(["waypaper", "--wallpaper", path])
    }

    function copyFileToClipboard(path, isVideo) {
        if (!path)
            return
        if (isVideo)
            execDetached(["bash", "-c", "printf '%s' \"$1\" | wl-copy", "--", path])
        else
            execDetached(["bash", "-c", "mime=$(file --brief --mime-type \"$1\" 2>/dev/null); wl-copy --type \"${mime:-image/png}\" < \"$1\"", "--", path])
    }

    function uploadMediaFile(path) {
        if (!path)
            return
        execDetached([home + "/.config/hypr/scripts/screenshot.sh", "--upload-file", path])
    }

    function trashFile(path) {
        if (!path)
            return
        execDetached(["gio", "trash", path])
        galleryRefreshTimer.restart()
    }

    function setFeatureToggle(alias, value) {
        execDetached([home + "/.config/hypr/scripts/toggle-features.sh", alias, value])
        tweaksRefreshTimer.restart()
    }

    function setHdrEnabled(enabled) {
        const cm = enabled ? "hdr" : "srgb"
        execDetached(["hyprctl", "keyword", "monitor", "DP-1,3440x1440@165.0,-3440x900,1,bitdepth,10,cm," + cm])
        tweaksHdr = enabled
        tweaksRefreshTimer.restart()
    }

    function setShader(name) {
        if (name === "off" || !name) {
            execDetached(["hyprshade", "off"])
            tweaksShader = ""
            nightLightActive = false
        } else {
            execDetached(["hyprshade", "on", name])
            tweaksShader = name
            nightLightActive = (name === "blue-light-filter")
        }
        actionVerifyTimer.restart()
        tweaksRefreshTimer.restart()
    }

    function runBackupNow() {
        execDetached(["systemctl", "--user", "start", "--no-block", "pc-backup.service"])
        backupRefreshTimer.restart()
    }

    function _saveStandupConfig() {
        const payload = JSON.stringify({
            sitMinutes: standupSitMinutes,
            standMinutes: standupStandMinutes
        })
        execDetached([
            "python3", "-c",
            "import pathlib, sys; p = pathlib.Path(sys.argv[1]); p.parent.mkdir(parents=True, exist_ok=True); p.write_text(sys.argv[2], encoding='utf-8')",
            standupConfigPath,
            payload
        ])
    }

    function standupSetSitMinutes(mins) {
        standupSitMinutes = mins
        _saveStandupConfig()
        if (standupPhase === "sit") {
            standupRemainingSec = mins * 60
            standupUserPaused = false
            standupRunning = true
        }
    }

    function standupSetStandMinutes(mins) {
        standupStandMinutes = mins
        _saveStandupConfig()
        if (standupPhase === "stand") {
            standupRemainingSec = mins * 60
            standupUserPaused = false
            standupRunning = true
        }
    }

    function nextStretchFor(phase) {
        if (phase === "stand") {
            const txt = standStretches[standStretchIndex % standStretches.length]
            standStretchIndex += 1
            currentStretchText = txt
            return txt
        }
        const txt = sitStretches[sitStretchIndex % sitStretches.length]
        sitStretchIndex += 1
        currentStretchText = txt
        return txt
    }

    function showPostureAlert(nextPhase) {
        postureBannerPhase = nextPhase
        postureBannerSubtitle = (nextPhase === "stand")
            ? (standupStandMinutes + "m standing")
            : (standupSitMinutes + "m sitting")
        postureBannerStretch = nextStretchFor(nextPhase)
        postureBannerVisible = true
        postureBannerTimer.restart()
        if (!dndEnabled && !gameModeActive)
            execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/complete.oga"])
    }

    function toggleStretchCountdown() {
        if (stretchTimerActive) {
            stretchTimerActive = false
            stretchRemainingSec = 20
        } else {
            stretchRemainingSec = 20
            stretchTimerActive = true
        }
    }

    function skipStretch() {
        nextStretchFor(standupPhase)
    }

    function standupSwitchPhase(notifyUser) {
        standupPhase = (standupPhase === "sit") ? "stand" : "sit"
        standupRemainingSec = standupActiveDurationSec
        standupRunning = !standupUserPaused
        if (notifyUser) {
            showPostureAlert(standupPhase)
        } else {
            currentStretchText = (standupPhase === "stand")
                ? standStretches[standStretchIndex % standStretches.length]
                : sitStretches[sitStretchIndex % sitStretches.length]
        }
    }

    function standupToggle() {
        if (standupRemainingSec <= 0)
            standupRemainingSec = standupActiveDurationSec
        standupRunning = !standupRunning
        standupUserPaused = !standupRunning
    }

    function standupReset() {
        standupUserPaused = false
        standupRemainingSec = standupActiveDurationSec
        standupRunning = true
    }

    function standupPauseForIdle() {
        standupRunning = false
    }

    function standupResetOnResume() {
        if (standupUserPaused)
            return
        standupPhase = "sit"
        standupRemainingSec = standupSitMinutes * 60
        standupRunning = true
    }

    function updateScratchpad(txt) {
        scratchpadText = txt
        scratchpadDirty = true
        scratchpadSaveTimer.restart()
    }

    function toggleTrayDrawer() {
        const next = !trayDrawerOpen
        closeAllPopups("tray")
        trayDrawerOpen = next
    }

    function toggleControlCentre() {
        const next = !controlCentreOpen
        closeAllPopups("control")
        controlCentreOpen = next
        if (next)
            refreshQuickActions()
    }

    function toggleGpuPopup() {
        const next = !gpuPopupOpen
        closeAllPopups("gpu")
        gpuPopupOpen = next
    }

    function toggleCalendarPopup() {
        const next = !calendarPopupOpen
        closeAllPopups("calendar")
        calendarPopupOpen = next
    }

    function togglePowerMenu() {
        const next = !powerMenuOpen
        closeAllPopups("power")
        powerMenuOpen = next
    }

    function toggleDnd(forceState) {
        if (forceState === undefined)
            dndEnabled = !dndEnabled
        else
            dndEnabled = !!forceState
        if (dndEnabled)
            toastItems = []
    }

    function _updateHeadsetFromSysfs() {
        const status = _headsetRawStatus.trim()
        const capStr = _headsetRawCap.trim()

        if (!_headsetSysfsDir || status === "" || status === "Unknown" || capStr === "") {
            _headsetNotifiedFull = false
            headsetText = " off"
            headsetClass = "offline"
            headsetPercent = ""
            headsetTooltip = _headsetSysfsDir
                ? ("SteelSeries Arctis Nova 7: Turned Off / Standby (last: " + (capStr || "0") + "%)")
                : "SteelSeries Arctis Nova 7: Disconnected"
            return
        }

        const cap = Number(capStr)
        if (isNaN(cap))
            return

        let tierIcon = ""
        let tierClass = "critical"
        if (cap >= 90) {
            tierIcon = ""
            tierClass = "full"
        } else if (cap >= 70) {
            tierIcon = ""
            tierClass = "high"
        } else if (cap >= 45) {
            tierIcon = ""
            tierClass = "medium"
        } else if (cap >= 15) {
            tierIcon = ""
            tierClass = "low"
        }

        if (status === "Charging" || status === "Full") {
            headsetText = " "
            headsetPercent = cap + "%"
            if (status === "Full" || cap >= 90) {
                headsetClass = "charging-full"
                headsetTooltip = "SteelSeries Arctis Nova 7: Fully Charged (" + cap + "%) - Ready to unplug!"
                if (!_headsetNotifiedFull) {
                    _headsetNotifiedFull = true
                    execDetached([
                        "notify-send", "-u", "normal",
                        "-a", "SteelSeries Arctis Nova 7",
                        "-i", "audio-headset",
                        "Headset Fully Charged",
                        "Battery reached 100% — ready to unplug!"
                    ])
                }
            } else {
                _headsetNotifiedFull = false
                headsetClass = "charging"
                headsetTooltip = "SteelSeries Arctis Nova 7: Charging (" + cap + "% - " + tierClass + ")"
            }
        } else {
            _headsetNotifiedFull = false
            headsetText = " " + tierIcon
            headsetClass = tierClass
            headsetPercent = cap + "%"
            headsetTooltip = "SteelSeries Arctis Nova 7: " + cap + "% (" + status + ")"
        }
    }

    function _pollHeadset() {
        if (_headsetSysfsDir !== "") {
            headsetStatusFile.reload()
            headsetCapFile.reload()
        } else if (!headsetDiscoverProc.running) {
            headsetDiscoverProc.running = true
        }
    }

    function refreshHeadset() {
        headsetDebounceTimer.restart()
    }

    function showVolumeOsd() {
        if (gameModeActive)
            return
        osdVisible = true
        osdHideTimer.restart()
        refreshHeadset()
    }

    function setGameModeState(enabled) {
        gameModeActive = !!enabled
        if (gameModeActive) {
            osdVisible = false
            osdHideTimer.stop()
        }
    }

    function updateGifRecorder(jsonStr) {
        const p = safeJsonParse(jsonStr)
        if (!p)
            return
        if (!p.active) {
            gifActive = false
            gifStatus = "paused"
            gifElapsedBaseMs = 0
            gifDisplaySeconds = 0
            return
        }
        gifMonitor = p.monitor !== undefined ? String(p.monitor) : primaryMonitor
        gifX = p.x !== undefined ? Number(p.x) : 0
        gifY = p.y !== undefined ? Number(p.y) : 0
        gifW = p.w !== undefined ? Number(p.w) : 300
        gifH = p.h !== undefined ? Number(p.h) : 200
        gifStatus = p.status !== undefined ? String(p.status) : "recording"
        gifElapsedBaseMs = p.elapsedMs !== undefined ? Number(p.elapsedMs) : 0
        gifStartedAtMs = Date.now()
        gifDisplaySeconds = Math.floor(gifElapsedBaseMs / 1000)
        gifActive = true
    }

    function gifTogglePause() {
        execDetached([home + "/.config/hypr/scripts/screenshot.sh", "--gif-toggle-pause"])
    }

    function gifStop() {
        execDetached([home + "/.config/hypr/scripts/screenshot.sh", "--gif-stop"])
    }

    function gifAbort() {
        execDetached([home + "/.config/hypr/scripts/screenshot.sh", "--gif-abort"])
    }

    function adjustVolume(deltaPercent) {
        if (deltaPercent > 0) {
            execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", deltaPercent + "%+"])
        } else if (deltaPercent < 0) {
            execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.abs(deltaPercent) + "%-"])
        }
        volumeTimer.restart()
        showVolumeOsd()
    }

    function toggleMute() {
        execDetached(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])
        volumeTimer.restart()
        showVolumeOsd()
    }

    function refreshVolume() {
        if (!volProc.running)
            volProc.running = true
    }

    function refreshQuickActions() {
        if (!nightLightQuery.running) nightLightQuery.running = true
        if (!gameModeQuery.running) gameModeQuery.running = true
        if (!powerQuery.running) powerQuery.running = true
    }

    function setQuickAction(action, enabled) {
        const stateStr = enabled ? "true" : "false"
        execDetached(["env", "SWAYNC_TOGGLE_STATE=" + stateStr, home + "/.config/hypr/scripts/swaync-action.sh", action])
        if (action === "nightlight") nightLightActive = enabled
        else if (action === "gamemode") gameModeActive = enabled
        else if (action === "power") performancePower = enabled
        actionVerifyTimer.restart()
    }

    function runPowerAction(action) {
        powerMenuOpen = false
        execDetached([home + "/.config/hypr/scripts/power.sh", action])
    }

    function pushToast(notification) {
        const now = Date.now()
        const isCritical = notification.urgency === NotificationUrgency.Critical
        const expireAt = isCritical ? (now + 86400000) : (now + 5500)
        const item = {
            uid: notification.id,
            notif: notification,
            expireAt: expireAt,
            critical: isCritical
        }
        const filtered = toastItems.filter(t => t.uid !== notification.id)
        filtered.unshift(item)
        toastItems = filtered.slice(0, 5)
    }

    function removeToast(uid) {
        toastItems = toastItems.filter(t => t.uid !== uid)
    }

    function clearAllNotifications() {
        toastItems = []
        if (!notifServer.trackedNotifications)
            return
        const items = notifServer.trackedNotifications.values.slice()
        for (let i = 0; i < items.length; i++) {
            items[i].dismiss()
        }
    }

    function _parseStat(raw) {
        if (!raw)
            return
        const firstLine = raw.split("\n")[0]
        if (!firstLine || !firstLine.startsWith("cpu "))
            return
        const parts = firstLine.trim().split(/\s+/).slice(1).map(Number)
        if (parts.length < 4)
            return
        const idle = parts[3] + (parts[4] || 0)
        let total = 0
        for (let i = 0; i < parts.length; i++)
            total += (parts[i] || 0)
        if (_prevTotal > 0 && total > _prevTotal) {
            const dTotal = total - _prevTotal
            const dIdle = idle - _prevIdle
            cpuPercent = Math.max(0, Math.min(100, Math.round(100 * (dTotal - dIdle) / dTotal)))
        }
        _prevTotal = total
        _prevIdle = idle
    }

    function _parseMeminfo(raw) {
        if (!raw)
            return
        const totalMatch = raw.match(/MemTotal:\s+(\d+)\s+kB/)
        const availMatch = raw.match(/MemAvailable:\s+(\d+)\s+kB/)
        if (!totalMatch || !availMatch)
            return
        const totalKb = Number(totalMatch[1])
        const availKb = Number(availMatch[1])
        if (totalKb <= 0)
            return
        const usedKb = Math.max(0, totalKb - availKb)
        ramPercent = Math.round((usedKb * 100) / totalKb)
        ramUsedGiB = Math.round((usedKb / 1048576) * 10) / 10
        ramTotalGiB = Math.round((totalKb / 1048576) * 10) / 10
    }

    // Notification server
    property NotificationServer _notifServer: NotificationServer {
        id: notifServer
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true
            notification.closed.connect(() => root.removeToast(notification.id))
            if (!root.dndEnabled)
                root.pushToast(notification)
        }
    }

    property Timer _toastExpiryTimer: Timer {
        interval: 500
        repeat: true
        running: root.toastItems.length > 0
        onTriggered: {
            const now = Date.now()
            const remaining = root.toastItems.filter(t => t.critical || t.expireAt > now)
            if (remaining.length !== root.toastItems.length)
                root.toastItems = remaining
        }
    }

    property Timer _osdHideTimer: Timer {
        id: osdHideTimer
        interval: 1800
        repeat: false
        onTriggered: root.osdVisible = false
    }

    property Timer _volumeTimer: Timer {
        id: volumeTimer
        interval: 60
        repeat: false
        onTriggered: root.refreshVolume()
    }

    property Timer _actionVerifyTimer: Timer {
        id: actionVerifyTimer
        interval: 400
        repeat: false
        onTriggered: root.refreshQuickActions()
    }

    // Fast /proc CPU & RAM readers
    property FileView _procStatFile: FileView {
        id: procStatFile
        path: "/proc/stat"
        onLoaded: root._parseStat(text())
    }

    property FileView _procMemFile: FileView {
        id: procMemFile
        path: "/proc/meminfo"
        onLoaded: root._parseMeminfo(text())
    }

    property Timer _procTimer: Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            procStatFile.reload()
            procMemFile.reload()
        }
    }

    // Polled & event-driven headset battery telemetry (direct sysfs FileView with one-shot path discovery)
    property Timer _headsetTimer: Timer {
        interval: root.headsetClass === "offline" ? 15000 : 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root._pollHeadset()
    }

    property Timer _headsetDebounceTimer: Timer {
        id: headsetDebounceTimer
        interval: 150
        repeat: false
        onTriggered: root._pollHeadset()
    }

    property Process _gpuProc: Process {
        id: gpuProc
        command: [root.home + "/.config/waybar/gpu-usage.py"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const p = root.safeJsonParse(line)
                if (p) {
                    root.gpuText = p.text !== undefined ? String(p.text) : ""
                    root.gpuTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                    root.gpuClass = p.class !== undefined ? String(p.class) : "normal"
                    root.gpuDetails = root.gpuTooltip ? root.gpuTooltip.split("\n").filter(l => l.trim().length > 0) : []
                }
            }
        }
        onExited: gpuRestartTimer.restart()
    }

    property Timer _gpuRestartTimer: Timer {
        id: gpuRestartTimer
        interval: 3000
        repeat: false
        onTriggered: gpuProc.running = true
    }

    property Process _tempProc: Process {
        id: tempProc
        command: [root.home + "/.config/waybar/temp-monitor.py"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const p = root.safeJsonParse(line)
                if (p) {
                    root.tempText = p.text !== undefined ? String(p.text) : "--°C"
                    root.tempTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                    root.tempClass = p.class !== undefined ? String(p.class) : "normal"
                    root.tempDetails = root.tempTooltip ? root.tempTooltip.split("\n").filter(l => l.trim().length > 0) : []
                }
            }
        }
        onExited: tempRestartTimer.restart()
    }

    property Timer _tempRestartTimer: Timer {
        id: tempRestartTimer
        interval: 3000
        repeat: false
        onTriggered: tempProc.running = true
    }

    property Process _headsetDiscoverProc: Process {
        id: headsetDiscoverProc
        command: ["sh", "-c", "for d in /sys/class/power_supply/steelseries_headset_battery_*; do [ -r \"$d/capacity\" ] && printf '%s\\n' \"$d\" && exit 0; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.trim()
                root._headsetSysfsDir = found
                if (found !== "") {
                    headsetStatusFile.reload()
                    headsetCapFile.reload()
                } else {
                    root._headsetRawStatus = ""
                    root._headsetRawCap = ""
                    root._updateHeadsetFromSysfs()
                }
            }
        }
    }

    property FileView _headsetStatusFile: FileView {
        id: headsetStatusFile
        path: root._headsetSysfsDir !== "" ? (root._headsetSysfsDir + "/status") : ""
        onLoaded: {
            root._headsetRawStatus = text()
            root._updateHeadsetFromSysfs()
        }
        onLoadFailed: {
            if (root._headsetSysfsDir !== "") {
                root._headsetSysfsDir = ""
                root._headsetRawStatus = ""
                root._headsetRawCap = ""
                root._updateHeadsetFromSysfs()
            }
        }
    }

    property FileView _headsetCapFile: FileView {
        id: headsetCapFile
        path: root._headsetSysfsDir !== "" ? (root._headsetSysfsDir + "/capacity") : ""
        onLoaded: {
            root._headsetRawCap = text()
            root._updateHeadsetFromSysfs()
        }
        onLoadFailed: {
            if (root._headsetSysfsDir !== "") {
                root._headsetSysfsDir = ""
                root._headsetRawStatus = ""
                root._headsetRawCap = ""
                root._updateHeadsetFromSysfs()
            }
        }
    }

    // Event-driven PipeWire volume reader
    property Process _volProc: Process {
        id: volProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/Volume:\s*([0-9.]+)/)
                if (m) {
                    const nextVol = Math.round(Number(m[1]) * 100)
                    const nextMute = text.indexOf("[MUTED]") !== -1
                    const changed = (nextVol !== root.volumePercent) || (nextMute !== root.volumeMuted)
                    root.volumePercent = nextVol
                    root.volumeMuted = nextMute
                    if (root.volumeInitialised && changed)
                        root.showVolumeOsd()
                    root.volumeInitialised = true
                }
            }
        }
    }

    property Process _pactlSubProc: Process {
        id: pactlSubProc
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (!line)
                    return
                if (line.indexOf("on sink") !== -1 || line.indexOf("on server") !== -1) {
                    volumeTimer.restart()
                    root.refreshHeadset()
                } else if (line.indexOf("on card") !== -1) {
                    root.refreshHeadset()
                }
            }
        }
        onExited: pactlRestartTimer.restart()
    }

    property Timer _pactlRestartTimer: Timer {
        id: pactlRestartTimer
        interval: 3000
        repeat: false
        onTriggered: pactlSubProc.running = true
    }

    // Long-lived shared streaming telemetry processes (1 instance shared across both monitors)
    property Process _replayProc: Process {
        id: replayProc
        command: [root.home + "/.config/waybar/obs-replay.py"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const p = root.safeJsonParse(line)
                if (p) {
                    root.replayText = p.text !== undefined ? String(p.text) : ""
                    root.replayTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                    root.replayClass = p.class !== undefined ? String(p.class) : ""
                }
            }
        }
        onExited: replayRestartTimer.restart()
    }

    property Timer _replayRestartTimer: Timer {
        id: replayRestartTimer
        interval: 3000
        repeat: false
        onTriggered: replayProc.running = true
    }

    property Process _mediaProc: Process {
        id: mediaProc
        command: [root.home + "/.config/waybar/mediaplayer.py"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const p = root.safeJsonParse(line)
                if (p) {
                    root.mediaText = p.text !== undefined ? root.decodeMediaText(p.text) : ""
                    root.mediaTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                    root.mediaClass = Array.isArray(p.class) ? p.class.join(" ") : (p.class !== undefined ? String(p.class) : "")
                    root.mediaAlt = p.alt !== undefined ? String(p.alt) : ""
                    root.mediaPlayer = p.player !== undefined ? String(p.player) : ""
                }
            }
        }
        onExited: mediaRestartTimer.restart()
    }

    property Timer _mediaRestartTimer: Timer {
        id: mediaRestartTimer
        interval: 3000
        repeat: false
        onTriggered: mediaProc.running = true
    }

    property Process _visProc: Process {
        id: visProc
        command: [root.home + "/.config/waybar/visualiser"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const p = root.safeJsonParse(line)
                if (p) {
                    root.visualiserText = p.text !== undefined ? String(p.text) : ""
                    root.visualiserTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                }
            }
        }
        onExited: visRestartTimer.restart()
    }

    property Timer _visRestartTimer: Timer {
        id: visRestartTimer
        interval: 3000
        repeat: false
        onTriggered: visProc.running = true
    }

    property Process _chatmixProc: Process {
        id: chatmixProc
        command: [root.home + "/.config/waybar/chatmix"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const p = root.safeJsonParse(line)
                if (p) {
                    root.chatmixText = p.text !== undefined ? String(p.text) : ""
                    root.chatmixTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                    root.chatmixClass = p.class !== undefined ? String(p.class) : ""
                }
            }
        }
        onExited: chatmixRestartTimer.restart()
    }

    property Timer _chatmixRestartTimer: Timer {
        id: chatmixRestartTimer
        interval: 3000
        repeat: false
        onTriggered: chatmixProc.running = true
    }

    // Quick Action state readers
    property Process _nightLightQuery: Process {
        id: nightLightQuery
        command: [root.home + "/.config/hypr/scripts/swaync-action.sh", "nightlight-state"]
        stdout: StdioCollector {
            onStreamFinished: root.nightLightActive = (text.trim() === "true")
        }
    }

    property Process _gameModeQuery: Process {
        id: gameModeQuery
        command: [root.home + "/.config/hypr/scripts/swaync-action.sh", "gamemode-state"]
        stdout: StdioCollector {
            onStreamFinished: root.setGameModeState(text.trim() === "true")
        }
    }

    property Process _powerQuery: Process {
        id: powerQuery
        command: [root.home + "/.config/hypr/scripts/swaync-action.sh", "power-state"]
        stdout: StdioCollector {
            onStreamFinished: root.performancePower = (text.trim() === "true")
        }
    }

    property Timer _gifElapsedTimer: Timer {
        interval: 250
        repeat: true
        running: root.gifActive && root.gifStatus === "recording"
        onTriggered: {
            const totalMs = root.gifElapsedBaseMs + Math.max(0, Date.now() - root.gifStartedAtMs)
            root.gifDisplaySeconds = Math.floor(totalMs / 1000)
        }
    }

    // On-demand script runners (0 idle cost when closed)
    property Process _galleryProc: Process {
        id: galleryProc
        command: [root.home + "/.config/quickshell/scripts/gallery-list.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.galleryLoading = false
                const p = root.safeJsonParse(text)
                if (p) {
                    root.galleryShots = Array.isArray(p.shots) ? p.shots : []
                    root.galleryClips = Array.isArray(p.clips) ? p.clips : []
                }
            }
        }
    }

    property Process _wallpaperProc: Process {
        id: wallpaperProc
        command: [root.home + "/.config/quickshell/scripts/wallpaper-list.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.wallpaperLoading = false
                const p = root.safeJsonParse(text)
                if (p) {
                    root.wallpaperCurrent = p.current ? String(p.current) : ""
                    root.wallpaperDir = p.dir ? String(p.dir) : ""
                    root.wallpaperItems = Array.isArray(p.items) ? p.items : []
                }
            }
        }
    }

    property Process _tweaksProc: Process {
        id: tweaksProc
        command: [root.home + "/.config/quickshell/scripts/system-status.py", "--tweaks"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = root.safeJsonParse(text)
                if (p) {
                    root.tweaksFeatures = p.features || ({})
                    root.tweaksShader = p.shader ? String(p.shader) : ""
                    root.tweaksHdr = !!p.dp1Hdr
                }
            }
        }
    }

    property Process _backupProc: Process {
        id: backupProc
        command: [root.home + "/.config/quickshell/scripts/system-status.py", "--backup"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = root.safeJsonParse(text)
                if (p)
                    root.backupInfo = p
            }
        }
    }

    property Process _updatesProc: Process {
        id: updatesProc
        command: [root.home + "/.config/quickshell/scripts/system-status.py", "--updates"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.updatesLoading = false
                const p = root.safeJsonParse(text)
                if (p) {
                    root.updatesCount = p.count !== undefined ? Number(p.count) : 0
                    root.updatesPackages = Array.isArray(p.packages) ? p.packages : []
                }
            }
        }
    }

    property Timer _galleryRefreshTimer: Timer {
        id: galleryRefreshTimer
        interval: 400
        repeat: false
        onTriggered: root.refreshGallery()
    }

    property Timer _tweaksRefreshTimer: Timer {
        id: tweaksRefreshTimer
        interval: 450
        repeat: false
        onTriggered: root.refreshTweaks()
    }

    property Timer _backupRefreshTimer: Timer {
        id: backupRefreshTimer
        interval: 1200
        repeat: false
        onTriggered: root.refreshBackupStatus()
    }

    // Periodic low-frequency check (every 30 mins) for DP-2 backup & pacman badge
    property Timer _statusSlowTimer: Timer {
        interval: 1800000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            root.refreshBackupStatus()
            root.refreshUpdates()
        }
    }

    // Alternating Sit / Stand posture countdown timer
    property Timer _standupTimer: Timer {
        interval: 1000
        repeat: true
        running: root.standupRunning
        onTriggered: {
            if (root.standupRemainingSec > 1) {
                root.standupRemainingSec -= 1
            } else {
                root.standupSwitchPhase(true)
            }
        }
    }

    property Timer _postureBannerTimer: Timer {
        id: postureBannerTimer
        interval: 9000
        repeat: false
        onTriggered: root.postureBannerVisible = false
    }

    property Timer _stretchCountdownTimer: Timer {
        interval: 1000
        repeat: true
        running: root.stretchTimerActive
        onTriggered: {
            if (root.stretchRemainingSec > 1) {
                root.stretchRemainingSec -= 1
            } else {
                root.stretchTimerActive = false
                root.stretchRemainingSec = 20
                root.nextStretchFor(root.standupPhase)
                if (!root.dndEnabled && !root.gameModeActive)
                    root.execDetached(["paplay", "/usr/share/sounds/freedesktop/stereo/complete.oga"])
            }
        }
    }

    property FileView _standupConfigFile: FileView {
        path: root.standupConfigPath
        onLoaded: {
            const p = root.safeJsonParse(text())
            if (!p)
                return
            const sitM = Number(p.sitMinutes)
            const standM = Number(p.standMinutes)
            if (!isNaN(sitM) && sitM >= 5 && sitM <= 180)
                root.standupSitMinutes = sitM
            if (!isNaN(standM) && standM >= 5 && standM <= 180)
                root.standupStandMinutes = standM
            if (root.standupPhase === "sit" && root.standupRemainingSec === 1800)
                root.standupRemainingSec = root.standupSitMinutes * 60
        }
    }

    // Scratchpad persistence
    property FileView _scratchpadFile: FileView {
        path: root.scratchpadPath
        onLoaded: root.scratchpadText = text()
    }

    property Timer _scratchpadSaveTimer: Timer {
        id: scratchpadSaveTimer
        interval: 800
        repeat: false
        onTriggered: {
            root.execDetached([
                "python3", "-c",
                "import pathlib, sys; p = pathlib.Path(sys.argv[1]); p.parent.mkdir(parents=True, exist_ok=True); p.write_text(sys.argv[2], encoding='utf-8')",
                root.scratchpadPath,
                root.scratchpadText
            ])
            root.scratchpadDirty = false
        }
    }

    Component.onCompleted: {
        if (!gameModeQuery.running)
            gameModeQuery.running = true
    }
}
