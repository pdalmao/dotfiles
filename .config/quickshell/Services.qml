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

    // Quick Action states (synced with swaync-action.sh)
    property bool dndEnabled: false
    property bool nightLightActive: false
    property bool gameModeActive: false
    property bool performancePower: false

    // Notifications & toast queue
    property var toastItems: []
    readonly property var notificationModel: notifServer.trackedNotifications
    readonly property int notificationCount: notifServer.trackedNotifications ? notifServer.trackedNotifications.values.length : 0

    // Active MPRIS player (prefers currently playing, then active bar player)
    readonly property var activePlayer: {
        const list = Mpris.players.values
        if (!list || list.length === 0)
            return null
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

    function refreshHeadset() {
        headsetDebounceTimer.restart()
    }

    function showVolumeOsd() {
        osdVisible = true
        osdHideTimer.restart()
        refreshHeadset()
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

    // Polled & event-driven script telemetry (Headset battery)
    property Timer _headsetTimer: Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!headsetProc.running) headsetProc.running = true
        }
    }

    property Timer _headsetDebounceTimer: Timer {
        id: headsetDebounceTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (!headsetProc.running) headsetProc.running = true
        }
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

    property Process _headsetProc: Process {
        id: headsetProc
        command: [root.home + "/.config/waybar/headset-battery.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = root.safeJsonParse(text)
                if (p) {
                    root.headsetText = p.text !== undefined ? String(p.text) : ""
                    root.headsetTooltip = p.tooltip !== undefined ? String(p.tooltip) : ""
                    root.headsetClass = p.class !== undefined ? String(p.class) : ""
                    if (root.headsetClass === "offline") {
                        root.headsetPercent = ""
                    } else {
                        const pm = root.headsetTooltip.match(/(\d+%)/)
                        root.headsetPercent = pm ? pm[1] : ""
                    }
                } else {
                    root.headsetText = ""
                    root.headsetPercent = ""
                }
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
            onStreamFinished: root.gameModeActive = (text.trim() === "true")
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
}
