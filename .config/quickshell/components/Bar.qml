import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import ".."

PanelWindow {
    id: barWindow

    required property var modelData
    screen: modelData

    readonly property var hyprMonitor: Hyprland.monitorFor(modelData)
    readonly property bool isPrimary: modelData && modelData.name === Services.primaryMonitor
    readonly property bool barVisible: !Services.powerMenuOpen

    visible: barVisible
    color: "transparent"
    implicitHeight: Theme.barHeight

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: 0
        left: 0
        right: 0
    }

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-bar"

    SystemClock {
        id: clockSource
        precision: SystemClock.Minutes
    }

    readonly property var monitorWorkspaces: {
        const list = Hyprland.workspaces.values
        if (!list || !modelData)
            return []
        const monName = modelData.name
        const filtered = []
        for (let i = 0; i < list.length; i++) {
            const ws = list[i]
            if (ws && ws.id > 0 && ws.monitor && ws.monitor.name === monName)
                filtered.push(ws)
        }
        filtered.sort((a, b) => a.id - b.id)
        return filtered
    }

    readonly property var visibleTrayItems: {
        const list = SystemTray.items.values
        if (!list)
            return []
        const ignored = ["spotifast", "discord", "steam", "vicinae"]
        const out = []
        for (let i = 0; i < list.length; i++) {
            const it = list[i]
            if (!it)
                continue
            const idLower = (it.id || "").toLowerCase()
            const titleLower = (it.title || "").toLowerCase()
            if (ignored.indexOf(idLower) !== -1 || ignored.indexOf(titleLower) !== -1)
                continue
            out.push(it)
        }
        return out
    }

    function tempColour() {
        if (Services.tempClass === "critical") return Theme.accentRed
        if (Services.tempClass === "warning") return Theme.accentOrange
        return Theme.accentYellow
    }

    function chatmixColour() {
        if (Services.chatmixClass === "balanced") return "#ffffff"
        if (Services.chatmixClass === "game-focus") return Theme.accentYellow
        if (Services.chatmixClass === "chat-focus") return Theme.accentBlue
        if (Services.chatmixClass === "offline") return Theme.muted
        return "#abb2bf"
    }

    function headsetColour() {
        const cls = Services.headsetClass
        if (cls === "charging") return Theme.accentBlue
        if (cls === "low") return Theme.accentYellow
        if (cls === "critical") return Theme.accentRed
        if (cls === "offline") return Theme.muted
        return Theme.accentGreen
    }

    function replayColour() {
        const cls = Services.replayClass
        if (cls === "active") return Theme.accentRed
        if (cls === "saved") return Theme.accentGreen
        if (cls === "inactive") return Theme.accentYellow
        if (cls === "offline") return "#5c6370"
        return Theme.muted
    }

    Rectangle {
        id: barRect
        anchors.fill: parent
        color: Theme.barBackground

        // === LEFT SECTION ===
        RowLayout {
            id: leftRow
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: 4

            // Per-monitor open Hyprland workspaces (matches Waybar hyprland/workspaces)
            RowLayout {
                Layout.fillHeight: true
                spacing: 0

                Repeater {
                    model: barWindow.monitorWorkspaces

                    delegate: Rectangle {
                        id: wsRect
                        required property var modelData
                        readonly property bool isActive: modelData.active || (barWindow.hyprMonitor && barWindow.hyprMonitor.activeWorkspace && barWindow.hyprMonitor.activeWorkspace.id === modelData.id)
                        readonly property bool isUrgent: modelData.urgent

                        Layout.fillHeight: true
                        implicitWidth: wsLabel.implicitWidth + 14
                        color: {
                            if (isUrgent) return Theme.errorContainer
                            if (isActive) return Theme.surfaceContainer
                            if (wsMouse.containsMouse) return Theme.surfaceContainerHigh
                            return "transparent"
                        }

                        // 2px bottom underline on active workspace
                        Rectangle {
                            visible: wsRect.isActive
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 2
                            color: Theme.primary
                        }

                        Text {
                            id: wsLabel
                            anchors.centerIn: parent
                            text: modelData.name || String(modelData.id)
                            color: wsRect.isUrgent ? Theme.accentRed : (wsRect.isActive ? "#ffffff" : Theme.outline)
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hyprland.dispatch("workspace " + wsRect.modelData.id)
                            onWheel: wheel => {
                                if (wheel.angleDelta.y > 0)
                                    Hyprland.dispatch("workspace e-1")
                                else if (wheel.angleDelta.y < 0)
                                    Hyprland.dispatch("workspace e+1")
                            }
                        }
                    }
                }
            }

            // CPU
            Item {
                Layout.fillHeight: true
                implicitWidth: cpuLbl.implicitWidth + 16
                Text {
                    id: cpuLbl
                    anchors.centerIn: parent
                    text: "\uf2db " + Services.sparkBar(Services.cpuPercent) + " " + Services.pad2(Services.cpuPercent) + "%"
                    color: Theme.accentBlue
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.execDetached(["missioncenter"])
                }
            }

            // GPU
            Item {
                Layout.fillHeight: true
                implicitWidth: gpuLbl.implicitWidth + 16
                Text {
                    id: gpuLbl
                    anchors.centerIn: parent
                    text: Services.gpuText
                    color: Theme.accentRed
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            Services.execDetached(["lact", "gui"])
                        else
                            Services.toggleGpuPopup()
                    }
                }
            }

            // Memory
            Item {
                Layout.fillHeight: true
                implicitWidth: memLbl.implicitWidth + 16
                Text {
                    id: memLbl
                    anchors.centerIn: parent
                    text: "\uf0c9 " + Services.sparkBar(Services.ramPercent) + " " + Services.pad2(Services.ramPercent) + "%"
                    color: Theme.accentGreen
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.execDetached(["missioncenter"])
                }
            }

            // Temp
            Item {
                Layout.fillHeight: true
                implicitWidth: tempLbl.implicitWidth + 16
                Text {
                    id: tempLbl
                    anchors.centerIn: parent
                    text: Services.tempText
                    color: barWindow.tempColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: Services.tempClass === "critical"
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.toggleGpuPopup()
                }
            }
        }

        // === DEAD-CENTRE SECTION ===
        Text {
            id: centreWindowTitle
            anchors.centerIn: parent
            width: Math.max(0, Math.min(implicitWidth, barRect.width - 2 * Math.max(leftRow.width, rightRow.width) - 24))
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: Hyprland.activeToplevel && Hyprland.activeToplevel.title ? Hyprland.activeToplevel.title : ""
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: 13
        }

        // === RIGHT SECTION ===
        RowLayout {
            id: rightRow
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.rightMargin: 4
            spacing: 4

            // DP-1: Media Player (purple, exact Waybar click binds)
            Item {
                visible: barWindow.isPrimary && Services.mediaText.length > 0
                Layout.fillHeight: true
                implicitWidth: Math.min(340, mprisLbl.implicitWidth + 20)
                Text {
                    id: mprisLbl
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    text: Services.mediaText
                    elide: Text.ElideRight
                    color: Theme.accentPurple
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.MiddleButton)
                            Services.execDetached(["playerctl", "previous"])
                        else if (mouse.button === Qt.RightButton)
                            Services.execDetached(["playerctl", "next"])
                        else
                            Services.execDetached(["playerctl", "play-pause"])
                    }
                }
            }

            // DP-1: Audio Visualiser (purple, click toggles play-pause)
            Item {
                visible: barWindow.isPrimary && Services.visualiserText.length > 0
                Layout.fillHeight: true
                implicitWidth: visLbl.implicitWidth + 12
                Text {
                    id: visLbl
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 2
                    text: Services.visualiserText
                    color: Theme.accentPurple
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.execDetached(["playerctl", "play-pause"])
                }
            }

            // DP-2: OBS / GPU Screen Recorder Replay indicator
            Item {
                visible: !barWindow.isPrimary && Services.replayText.length > 0
                Layout.fillHeight: true
                implicitWidth: replayLbl.implicitWidth + 16
                Text {
                    id: replayLbl
                    anchors.centerIn: parent
                    text: Services.replayText
                    color: barWindow.replayColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: Services.replayClass === "saved"
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "save"])
                        else
                            Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "toggle"])
                    }
                }
            }

            // Both monitors: ChatMix
            Item {
                visible: Services.chatmixText.length > 0
                Layout.fillHeight: true
                implicitWidth: chatmixLbl.implicitWidth + 20
                Text {
                    id: chatmixLbl
                    anchors.centerIn: parent
                    text: Services.chatmixText
                    color: barWindow.chatmixColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            Services.execDetached(["pavucontrol"])
                        else
                            Services.execDetached([Services.home + "/.config/waybar/chatmix.sh", "reset"])
                    }
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0)
                            Services.execDetached([Services.home + "/.config/waybar/chatmix.sh", "game"])
                        else if (wheel.angleDelta.y < 0)
                            Services.execDetached([Services.home + "/.config/waybar/chatmix.sh", "chat"])
                    }
                }
            }

            // Both monitors: Headset Battery (when connected)
            Item {
                visible: Services.headsetText.length > 0
                Layout.fillHeight: true
                implicitWidth: headsetLbl.implicitWidth + 20
                Text {
                    id: headsetLbl
                    anchors.centerIn: parent
                    text: Services.headsetText
                    color: barWindow.headsetColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: Services.headsetClass === "charging-full" || Services.headsetClass === "critical"
                }
            }

            // Both monitors: Clock (DP-1: HH:mm   dd/MM/yyyy, DP-2: HH:mm; click toggles CalendarPopup)
            Item {
                Layout.fillHeight: true
                implicitWidth: clockLbl.implicitWidth + 20
                Text {
                    id: clockLbl
                    anchors.centerIn: parent
                    text: barWindow.isPrimary
                          ? Qt.formatDateTime(clockSource.date, "HH:mm   dd/MM/yyyy")
                          : Qt.formatDateTime(clockSource.date, "HH:mm")
                    color: "#ffffff"
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.toggleCalendarPopup()
                }
            }

            // DP-1: System Tray (with Waybar's ignore-list)
            RowLayout {
                visible: barWindow.isPrimary && barWindow.visibleTrayItems.length > 0
                Layout.fillHeight: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                spacing: 10

                Repeater {
                    model: barWindow.visibleTrayItems

                    delegate: Item {
                        id: trayItemDelegate
                        required property var modelData
                        implicitWidth: 16
                        implicitHeight: 16

                        Image {
                            anchors.fill: parent
                            source: trayItemDelegate.modelData.icon
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }

                        QsMenuAnchor {
                            id: trayMenuAnchor
                            menu: trayItemDelegate.modelData.menu
                            anchor.item: trayItemDelegate
                            anchor.edges: Edges.Bottom
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    if (trayItemDelegate.modelData.hasMenu)
                                        trayMenuAnchor.open()
                                    else
                                        trayItemDelegate.modelData.secondaryActivate()
                                } else if (mouse.button === Qt.MiddleButton) {
                                    trayItemDelegate.modelData.secondaryActivate()
                                } else {
                                    trayItemDelegate.modelData.activate()
                                }
                            }
                        }
                    }
                }
            }

            // DP-1: Compact Control Centre / Notifications bell toggle
            Item {
                visible: barWindow.isPrimary
                Layout.fillHeight: true
                implicitWidth: bellRow.implicitWidth + 14
                RowLayout {
                    id: bellRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: Services.dndEnabled ? "󰂛" : "󰂚"
                        color: Services.dndEnabled ? Theme.muted : (Services.notificationCount > 0 ? Theme.primary : Theme.textPrimary)
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                    Text {
                        visible: Services.notificationCount > 0
                        text: String(Services.notificationCount)
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            Services.toggleDnd()
                        else
                            Services.toggleControlCentre()
                    }
                }
            }
        }
    }
}
