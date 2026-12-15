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
        top: Theme.barMargin
        left: Theme.barMargin
        right: Theme.barMargin
    }

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-bar"

    // Hover tooltip state
    property var tooltipTarget: null
    property var tooltipSource: null
    property bool tooltipReady: false
    readonly property string activeTooltipText: (tooltipSource && tooltipSource.tipText) ? String(tooltipSource.tipText) : ""

    Timer {
        id: tooltipDelay
        interval: 300
        repeat: false
        onTriggered: {
            if (barWindow.tooltipTarget && barWindow.activeTooltipText.trim().length > 0) {
                barWindow.tooltipReady = true
                barTooltip.anchor.updateAnchor()
            }
        }
    }

    function showTooltip(targetItem, sourceObj) {
        tooltipTarget = targetItem
        tooltipSource = sourceObj
        if (!sourceObj || !sourceObj.tipText || String(sourceObj.tipText).trim().length === 0) {
            hideTooltip(targetItem)
            return
        }
        if (tooltipReady)
            barTooltip.anchor.updateAnchor()
        else
            tooltipDelay.restart()
    }

    function hideTooltip(targetItem) {
        if (targetItem && tooltipTarget !== targetItem)
            return
        tooltipDelay.stop()
        tooltipReady = false
        tooltipTarget = null
        tooltipSource = null
    }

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

    // Hidden unwrapped text used to measure desired width cleanly without binding loops
    Text {
        id: tipMeasure
        visible: false
        textFormat: Text.PlainText
        text: barWindow.activeTooltipText
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    // Native anchored hover tooltip popup
    PopupWindow {
        id: barTooltip
        visible: barWindow.tooltipReady
                 && barWindow.tooltipTarget !== null
                 && barWindow.activeTooltipText.trim().length > 0
                 && !Services.powerMenuOpen
                 && !Services.gpuPopupOpen
                 && !Services.calendarPopupOpen
                 && !Services.controlCentreOpen
        color: "transparent"
        implicitWidth: Math.min(460, tipMeasure.implicitWidth + 22)
        implicitHeight: Math.max(26, tooltipTextItem.implicitHeight + 16)

        anchor {
            item: barWindow.tooltipTarget
            edges: Edges.Bottom
            gravity: Edges.Bottom
            margins.top: 6
            adjustment: PopupAdjustment.SlideX
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: Theme.panelBackground
            border.width: 1
            border.color: Theme.primary

            Text {
                id: tooltipTextItem
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.topMargin: 7
                anchors.bottomMargin: 7
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: barWindow.activeTooltipText
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }

    Rectangle {
        id: barRect
        anchors.fill: parent
        radius: Theme.radiusPill
        color: Theme.barBackground
        border.width: 1
        border.color: Theme.borderSubtle

        // === LEFT SECTION ===
        RowLayout {
            id: leftRow
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 6
            spacing: 6

            // Per-monitor open Hyprland workspaces inside rounded pill
            Rectangle {
                visible: barWindow.monitorWorkspaces.length > 0
                implicitWidth: wsRow.implicitWidth + 10
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: Theme.surfaceContainerHigh

                RowLayout {
                    id: wsRow
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: barWindow.monitorWorkspaces

                        delegate: Rectangle {
                            id: wsChip
                            required property var modelData
                            readonly property bool isActive: modelData.active || (barWindow.hyprMonitor && barWindow.hyprMonitor.activeWorkspace && barWindow.hyprMonitor.activeWorkspace.id === modelData.id)
                            readonly property bool isUrgent: modelData.urgent

                            implicitHeight: 20
                            implicitWidth: isActive ? Math.max(28, wsLabel.implicitWidth + 14) : Math.max(22, wsLabel.implicitWidth + 10)
                            radius: 6
                            color: {
                                if (isUrgent) return Theme.accentRed
                                if (isActive) return Theme.primary
                                if (wsMouse.containsMouse) return Theme.surfaceContainerHighest
                                return Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.10)
                            }

                            Behavior on implicitWidth { NumberAnimation { duration: 120 } }

                            Text {
                                id: wsLabel
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: modelData.name || String(modelData.id)
                                color: wsChip.isActive ? Theme.textOnPrimary : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: wsChip.isActive
                            }

                            MouseArea {
                                id: wsMouse
                                property string tipText: "Workspace " + (wsChip.modelData.name || wsChip.modelData.id) + "\nLeft-click: switch • Scroll: cycle"
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: barWindow.showTooltip(wsChip, this)
                                onExited: barWindow.hideTooltip(wsChip)
                                onClicked: Hyprland.dispatch("workspace " + wsChip.modelData.id)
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
            }

            // Hardware Telemetry Pill (CPU / GPU / RAM / Temp)
            Rectangle {
                implicitWidth: hwRow.implicitWidth + 16
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: Services.gpuPopupOpen ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                border.width: Services.gpuPopupOpen ? 1 : 0
                border.color: Theme.primary

                RowLayout {
                    id: hwRow
                    anchors.centerIn: parent
                    spacing: 10

                    // CPU
                    Text {
                        id: cpuTextItem
                        textFormat: Text.PlainText
                        text: "\uf2db " + Services.sparkBar(Services.cpuPercent) + " " + Services.pad2(Services.cpuPercent) + "%"
                        color: Theme.accentBlue
                        font.family: Theme.fontFamily
                        font.pixelSize: 12

                        MouseArea {
                            property string tipText: "CPU: " + Services.cpuPercent + "%\nLeft-click: Mission Center"
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: barWindow.showTooltip(cpuTextItem, this)
                            onExited: barWindow.hideTooltip(cpuTextItem)
                            onClicked: Services.execDetached(["missioncenter"])
                        }
                    }

                    // GPU
                    Text {
                        id: gpuTextItem
                        textFormat: Text.PlainText
                        text: Services.gpuText
                        color: Theme.accentRed
                        font.family: Theme.fontFamily
                        font.pixelSize: 12

                        MouseArea {
                            property string tipText: Services.gpuTooltip
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onEntered: barWindow.showTooltip(gpuTextItem, this)
                            onExited: barWindow.hideTooltip(gpuTextItem)
                            onClicked: mouse => {
                                barWindow.hideTooltip(gpuTextItem)
                                if (mouse.button === Qt.RightButton)
                                    Services.execDetached(["lact", "gui"])
                                else
                                    Services.toggleGpuPopup()
                            }
                        }
                    }

                    // Memory
                    Text {
                        id: memTextItem
                        textFormat: Text.PlainText
                        text: "\uf0c9 " + Services.sparkBar(Services.ramPercent) + " " + Services.pad2(Services.ramPercent) + "%"
                        color: Theme.accentGreen
                        font.family: Theme.fontFamily
                        font.pixelSize: 12

                        MouseArea {
                            property string tipText: "RAM: " + Services.ramUsedGiB.toFixed(1) + " / " + Services.ramTotalGiB.toFixed(1) + " GiB (" + Services.ramPercent + "%)\nLeft-click: Mission Center"
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: barWindow.showTooltip(memTextItem, this)
                            onExited: barWindow.hideTooltip(memTextItem)
                            onClicked: Services.execDetached(["missioncenter"])
                        }
                    }

                    // Temp
                    Text {
                        id: tempTextItem
                        textFormat: Text.PlainText
                        text: Services.tempText
                        color: barWindow.tempColour()
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: Services.tempClass === "critical"

                        MouseArea {
                            property string tipText: Services.tempTooltip
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: barWindow.showTooltip(tempTextItem, this)
                            onExited: barWindow.hideTooltip(tempTextItem)
                            onClicked: {
                                barWindow.hideTooltip(tempTextItem)
                                Services.toggleGpuPopup()
                            }
                        }
                    }
                }
            }
        }

        // === DEAD-CENTRE ACTIVE WINDOW TITLE ===
        Text {
            id: centreWindowTitle
            anchors.centerIn: parent
            textFormat: Text.PlainText
            width: Math.max(0, Math.min(implicitWidth, barRect.width - 2 * Math.max(leftRow.width + 6, rightRow.width + 6) - 24))
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: Hyprland.activeToplevel && Hyprland.activeToplevel.title ? Hyprland.activeToplevel.title : ""
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: 12

            MouseArea {
                property string tipText: centreWindowTitle.truncated ? centreWindowTitle.text : ""
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onEntered: barWindow.showTooltip(centreWindowTitle, this)
                onExited: barWindow.hideTooltip(centreWindowTitle)
            }
        }

        // === RIGHT SECTION ===
        RowLayout {
            id: rightRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 6
            spacing: 6

            // DP-1: Media Player Pill
            Rectangle {
                id: mprisPill
                visible: barWindow.isPrimary && Services.mediaText.length > 0
                implicitWidth: Math.min(320, mprisLbl.implicitWidth + 16)
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: mprisMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                Text {
                    id: mprisLbl
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    text: Services.mediaText
                    elide: Text.ElideRight
                    color: Theme.accentPurple
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                MouseArea {
                    id: mprisMouse
                    property string tipText: Services.mediaTooltip
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: barWindow.showTooltip(mprisPill, this)
                    onExited: barWindow.hideTooltip(mprisPill)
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

            // DP-1: Audio Visualiser Pill
            Rectangle {
                id: visPill
                visible: barWindow.isPrimary && Services.visualiserText.length > 0
                implicitWidth: visLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: visMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                Text {
                    id: visLbl
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: Services.visualiserText
                    color: Theme.accentPurple
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                MouseArea {
                    id: visMouse
                    property string tipText: Services.visualiserTooltip.length > 0 ? Services.visualiserTooltip : "Audio Visualiser\nLeft-click: play/pause"
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: barWindow.showTooltip(visPill, this)
                    onExited: barWindow.hideTooltip(visPill)
                    onClicked: Services.execDetached(["playerctl", "play-pause"])
                }
            }

            // DP-2: OBS / GPU Screen Recorder Replay Pill
            Rectangle {
                id: replayPill
                visible: !barWindow.isPrimary && Services.replayText.length > 0
                implicitWidth: replayLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: replayMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                Text {
                    id: replayLbl
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: Services.replayText
                    color: barWindow.replayColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: Services.replayClass === "saved"
                }

                MouseArea {
                    id: replayMouse
                    property string tipText: Services.replayTooltip
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: barWindow.showTooltip(replayPill, this)
                    onExited: barWindow.hideTooltip(replayPill)
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton)
                            Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "save"])
                        else
                            Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "toggle"])
                    }
                }
            }

            // Both monitors: ChatMix Pill
            Rectangle {
                id: chatmixPill
                visible: Services.chatmixText.length > 0
                implicitWidth: chatmixLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: chatmixMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                Text {
                    id: chatmixLbl
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: Services.chatmixText
                    color: barWindow.chatmixColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                MouseArea {
                    id: chatmixMouse
                    property string tipText: Services.chatmixTooltip
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: barWindow.showTooltip(chatmixPill, this)
                    onExited: barWindow.hideTooltip(chatmixPill)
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

            // Both monitors: Headset Battery Pill
            Rectangle {
                id: headsetPill
                visible: Services.headsetText.length > 0
                implicitWidth: headsetLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: headsetMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                Text {
                    id: headsetLbl
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: Services.headsetText
                    color: barWindow.headsetColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: Services.headsetClass === "charging-full" || Services.headsetClass === "critical"
                }

                MouseArea {
                    id: headsetMouse
                    property string tipText: Services.headsetTooltip
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onEntered: barWindow.showTooltip(headsetPill, this)
                    onExited: barWindow.hideTooltip(headsetPill)
                }
            }

            // Both monitors: Clock Pill (Click opens CalendarPopup)
            Rectangle {
                id: clockPill
                implicitWidth: clockLbl.implicitWidth + 16
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: Services.calendarPopupOpen ? Theme.surfaceContainerHighest : (clockMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh)
                border.width: Services.calendarPopupOpen ? 1 : 0
                border.color: Theme.primary

                Text {
                    id: clockLbl
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: barWindow.isPrimary
                          ? Qt.formatDateTime(clockSource.date, "HH:mm   dd/MM/yyyy")
                          : Qt.formatDateTime(clockSource.date, "HH:mm")
                    color: "#ffffff"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                MouseArea {
                    id: clockMouse
                    property string tipText: Qt.formatDateTime(clockSource.date, "dddd, dd MMMM yyyy  HH:mm") + "\nLeft-click: Calendar"
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: barWindow.showTooltip(clockPill, this)
                    onExited: barWindow.hideTooltip(clockPill)
                    onClicked: {
                        barWindow.hideTooltip(clockPill)
                        Services.toggleCalendarPopup()
                    }
                }
            }

            // DP-1: System Tray Pill (with Waybar's ignore-list)
            Rectangle {
                visible: barWindow.isPrimary && barWindow.visibleTrayItems.length > 0
                implicitWidth: trayRow.implicitWidth + 12
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: Theme.surfaceContainerHigh

                RowLayout {
                    id: trayRow
                    anchors.centerIn: parent
                    spacing: 8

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
                                property string tipText: {
                                    const item = trayItemDelegate.modelData
                                    if (!item) return ""
                                    if (item.tooltipTitle && item.tooltipTitle.length > 0)
                                        return item.tooltipTitle + (item.tooltipDescription ? ("\n" + item.tooltipDescription) : "")
                                    return item.title || item.id || ""
                                }
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onEntered: barWindow.showTooltip(trayItemDelegate, this)
                                onExited: barWindow.hideTooltip(trayItemDelegate)
                                onClicked: mouse => {
                                    barWindow.hideTooltip(trayItemDelegate)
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
            }

            // DP-1: Control Centre / Notifications Bell Pill
            Rectangle {
                id: bellPill
                visible: barWindow.isPrimary
                implicitWidth: bellRow.implicitWidth + 12
                implicitHeight: 26
                radius: Theme.radiusSmall
                color: Services.controlCentreOpen ? Theme.surfaceContainerHighest : (bellMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh)
                border.width: Services.controlCentreOpen ? 1 : 0
                border.color: Theme.primary

                RowLayout {
                    id: bellRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        textFormat: Text.PlainText
                        text: Services.dndEnabled ? "󰂛" : "󰂚"
                        color: Services.dndEnabled ? Theme.muted : (Services.notificationCount > 0 ? Theme.primary : Theme.textPrimary)
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }

                    Text {
                        textFormat: Text.PlainText
                        visible: Services.notificationCount > 0
                        text: String(Services.notificationCount)
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                MouseArea {
                    id: bellMouse
                    property string tipText: (Services.dndEnabled ? "Do Not Disturb: On" : ("Notifications: " + Services.notificationCount)) + "\nLeft-click: Control Centre • Right-click: Toggle DND"
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: barWindow.showTooltip(bellPill, this)
                    onExited: barWindow.hideTooltip(bellPill)
                    onClicked: mouse => {
                        barWindow.hideTooltip(bellPill)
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
