//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "components"

ShellRoot {
    id: root

    readonly property var primaryScreen: {
        const list = Quickshell.screens
        if (!list || list.length === 0)
            return null
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === Services.primaryMonitor)
                return list[i]
        }
        return list[0]
    }

    readonly property var primaryModel: primaryScreen ? [primaryScreen] : []

    readonly property var secondaryScreen: {
        const list = Quickshell.screens
        if (!list)
            return null
        for (let i = 0; i < list.length; i++) {
            if (list[i].name === Services.secondaryMonitor)
                return list[i]
        }
        return null
    }

    readonly property var secondaryModel: secondaryScreen ? [secondaryScreen] : []

    // Multi-monitor Status Bars (DP-1 & DP-2) sharing 1 telemetry backend
    Variants {
        model: Quickshell.screens
        delegate: Bar {}
    }

    // Primary-monitor Popups, Control Centre, Toasts, Power Menu, and Volume OSD
    Variants {
        model: root.primaryModel
        delegate: GpuPopup {}
    }

    Variants {
        model: root.primaryModel
        delegate: CalendarPopup {}
    }

    Variants {
        model: root.primaryModel
        delegate: TrayDrawer {}
    }

    Variants {
        model: root.primaryModel
        delegate: MediaPopup {}
    }

    Variants {
        model: root.primaryModel
        delegate: GalleryPopup {}
    }

    Variants {
        model: root.primaryModel
        delegate: WallpaperPopup {}
    }

    Variants {
        model: root.primaryModel
        delegate: TweaksPopup {}
    }

    Variants {
        model: root.secondaryModel
        delegate: Dp2EdgeDrawer {}
    }

    Variants {
        model: root.primaryModel
        delegate: ControlCentre {}
    }

    Variants {
        model: root.primaryModel
        delegate: NotificationToasts {}
    }

    Variants {
        model: root.primaryModel
        delegate: PowerMenu {}
    }

    Variants {
        model: root.primaryModel
        delegate: VolumeOsd {}
    }

    Variants {
        model: root.primaryModel
        delegate: PostureBanner {}
    }

    Variants {
        model: Quickshell.screens
        delegate: GifRecorderBar {}
    }

    IpcHandler {
        target: "shell"

        function toggleControlCentre() {
            Services.toggleControlCentre()
        }

        function togglePowerMenu() {
            Services.togglePowerMenu()
        }

        function toggleCalendar() {
            Services.toggleCalendarPopup()
        }

        function toggleTrayDrawer() {
            Services.toggleTrayDrawer()
        }

        function toggleGpuPopup() {
            Services.toggleGpuPopup()
        }

        function setDnd(state: string) {
            if (state === "on" || state === "true")
                Services.toggleDnd(true)
            else if (state === "off" || state === "false")
                Services.toggleDnd(false)
            else
                Services.toggleDnd()
        }

        function getDnd(): string {
            return Services.dndEnabled ? "true" : "false"
        }

        function triggerVolumeOsd() {
            Services.refreshVolume()
            Services.showVolumeOsd()
        }

        function updateGifRecorder(payload: string) {
            Services.updateGifRecorder(payload)
        }

        function toggleMediaPopup() {
            Services.toggleMediaPopup()
        }

        function toggleGallery() {
            Services.toggleGalleryPopup()
        }

        function toggleWallpapers() {
            Services.toggleWallpaperPopup()
        }

        function toggleTweaks() {
            Services.toggleTweaksPopup()
        }

        function toggleDp2Drawer() {
            Services.toggleDp2Drawer()
        }

        function refreshUpdates() {
            Services.refreshUpdates()
        }

        function pauseStandup() {
            Services.standupPauseForIdle()
        }

        function resetStandup() {
            Services.standupResetOnResume()
        }

        function setGameMode(state: string) {
            Services.setGameModeState(state === "on" || state === "true")
        }

        function testPosture(phase: string) {
            Services.showPostureAlert(phase === "sit" ? "sit" : "stand")
        }
    }
}
