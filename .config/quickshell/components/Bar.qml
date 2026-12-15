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

    SystemClock {
        id: clockSource
        precision: SystemClock.Minutes
    }

    readonly property var workspaceIds: {
        const set = {}
        for (let i = 1; i <= 5; i++)
            set[i] = true
        const list = Hyprland.workspaces.values
        if (list) {
            for (let i = 0; i < list.length; i++) {
                const ws = list[i]
                if (ws && ws.id > 0)
                    set[ws.id] = true
            }
        }
        return Object.keys(set).map(Number).sort((a, b) => a - b)
    }

    function workspaceObj(wsId) {
        const list = Hyprland.workspaces.values
        if (!list)
            return null
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === wsId)
                return list[i]
        }
        return null
    }

    function colourForClass(cls, normalColour) {
        if (cls === "critical") return Theme.accentRed
        if (cls === "warning") return Theme.accentYellow
        if (cls === "low") return Theme.accentRed
        if (cls === "charging") return Theme.accentGreen
        return normalColour
    }

    function replayColour() {
        if (Services.replayClass === "saving") return Theme.accentGreen
        if (Services.replayClass === "paused") return Theme.accentYellow
        if (Services.replayClass === "off") return Theme.muted
        return Theme.accentRed
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusPill
        color: Theme.barBackground
        border.width: 1
        border.color: Theme.borderSubtle

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 6

            // === LEFT SECTION ===
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                // Arch App Menu button
                Rectangle {
                    implicitWidth: 30
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: archMouse.containsMouse ? Theme.hoverBackground : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰣇"
                        color: Theme.accentBlue
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: archMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                Services.execDetached([Services.home + "/.config/hypr/scripts/keybindings.sh"])
                            else
                                Services.launchAppMenu()
                        }
                    }
                }

                // Hyprland Workspaces
                Rectangle {
                    implicitWidth: wsRow.implicitWidth + 10
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: Theme.surfaceContainerHigh

                    RowLayout {
                        id: wsRow
                        anchors.centerIn: parent
                        spacing: 4

                        Repeater {
                            model: barWindow.workspaceIds

                            delegate: Rectangle {
                                required property int modelData
                                readonly property var ws: barWindow.workspaceObj(modelData)
                                readonly property bool focused: barWindow.hyprMonitor && barWindow.hyprMonitor.activeWorkspace && barWindow.hyprMonitor.activeWorkspace.id === modelData
                                readonly property bool occupied: ws !== null
                                readonly property bool urgent: ws ? ws.urgent : false

                                implicitWidth: focused ? 28 : 22
                                implicitHeight: 20
                                radius: 6
                                color: {
                                    if (urgent) return Theme.accentRed
                                    if (focused) return Theme.primary
                                    if (wsMouse.containsMouse) return Theme.surfaceContainerHighest
                                    return occupied ? Qt.rgba(Theme.textPrimary.r, Theme.textPrimary.g, Theme.textPrimary.b, 0.10) : "transparent"
                                }

                                Behavior on implicitWidth { NumberAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(modelData)
                                    color: focused ? Theme.textOnPrimary : (occupied ? Theme.textPrimary : Theme.muted)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.bold: focused
                                }

                                MouseArea {
                                    id: wsMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Hyprland.dispatch("workspace " + modelData)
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

                // Active Window Title
                Text {
                    visible: text.length > 0 && isPrimary
                    Layout.maximumWidth: 260
                    text: Hyprland.activeToplevel && Hyprland.activeToplevel.title ? Hyprland.activeToplevel.title : ""
                    elide: Text.ElideRight
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            Item { Layout.fillWidth: true }

            // === CENTRE SECTION ===
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 8

                // Replay Buffer Indicator
                Rectangle {
                    visible: Services.replayText.length > 0
                    implicitWidth: replayLabel.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: replayMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                    Text {
                        id: replayLabel
                        anchors.centerIn: parent
                        text: Services.replayText
                        color: barWindow.replayColour()
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }

                    MouseArea {
                        id: replayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton)
                                Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "save"])
                            else if (mouse.button === Qt.RightButton)
                                Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "status"])
                            else
                                Services.execDetached([Services.home + "/.config/hypr/scripts/replay-ctl.sh", "toggle"])
                        }
                    }
                }

                // Media Player Marquee Pill
                Rectangle {
                    visible: Services.mediaText.length > 0
                    implicitWidth: Math.min(260, mediaLabel.implicitWidth + 16)
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: mediaMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                    Text {
                        id: mediaLabel
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        text: Services.mediaText
                        elide: Text.ElideRight
                        color: Services.mediaClass === "Paused" ? Theme.muted : Theme.accentGreen
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: mediaMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton)
                                Services.execDetached(["playerctl", "next"])
                            else if (mouse.button === Qt.MiddleButton)
                                Services.toggleControlCentre()
                            else
                                Services.execDetached(["playerctl", "play-pause"])
                        }
                    }
                }

                // Audio Visualiser
                Rectangle {
                    visible: Services.visualiserText.length > 0
                    implicitWidth: visLabel.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: Theme.surfaceContainerHigh

                    Text {
                        id: visLabel
                        anchors.centerIn: parent
                        text: Services.visualiserText
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // === RIGHT SECTION ===
            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                // Headset Battery (when connected)
                Rectangle {
                    visible: Services.headsetText.length > 0
                    implicitWidth: headsetLabel.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: Theme.surfaceContainerHigh

                    Text {
                        id: headsetLabel
                        anchors.centerIn: parent
                        text: Services.headsetText
                        color: barWindow.colourForClass(Services.headsetClass, Theme.accentGreen)
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }

                // Chatmix Pill
                Rectangle {
                    visible: Services.chatmixText.length > 0
                    implicitWidth: chatmixLabel.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: chatmixMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                    Text {
                        id: chatmixLabel
                        anchors.centerIn: parent
                        text: Services.chatmixText
                        color: Theme.accentPurple
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: chatmixMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.execDetached(["pavucontrol"])
                    }
                }

                // Hardware Telemetry Pill (CPU / RAM / GPU / Temp)
                Rectangle {
                    implicitWidth: hwRow.implicitWidth + 14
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
                            text: " " + Services.cpuPercent + "%"
                            color: Services.cpuPercent >= 85 ? Theme.accentRed : Theme.accentBlue
                            font.family: Theme.fontFamily
                            font.pixelSize: 12

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.execDetached(["missioncenter"])
                            }
                        }

                        // RAM
                        Text {
                            text: " " + Services.ramPercent + "%"
                            color: Services.ramPercent >= 85 ? Theme.accentRed : Theme.accentYellow
                            font.family: Theme.fontFamily
                            font.pixelSize: 12

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.execDetached(["missioncenter"])
                            }
                        }

                        // GPU
                        Text {
                            text: "󰢮 " + (Services.gpuText.length > 0 ? Services.gpuText : "0%")
                            color: barWindow.colourForClass(Services.gpuClass, Theme.accentOrange)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton)
                                        Services.execDetached(["missioncenter"])
                                    else
                                        Services.toggleGpuPopup()
                                }
                            }
                        }

                        // Temp
                        Text {
                            text: " " + Services.tempText
                            color: barWindow.colourForClass(Services.tempClass, Theme.accentGreen)
                            font.family: Theme.fontFamily
                            font.pixelSize: 12

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.toggleGpuPopup()
                            }
                        }
                    }
                }

                // Volume Pill
                Rectangle {
                    implicitWidth: volLabel.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: volMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh

                    Text {
                        id: volLabel
                        anchors.centerIn: parent
                        text: Services.volumeMuted ? "󰖁 Muted" : ("󰕾 " + Services.volumePercent + "%")
                        color: Services.volumeMuted ? Theme.muted : Theme.accentBlue
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: volMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.LeftButton)
                                Services.execDetached(["pavucontrol"])
                            else
                                Services.toggleMute()
                        }
                        onWheel: wheel => {
                            if (wheel.angleDelta.y > 0)
                                Services.adjustVolume(2)
                            else if (wheel.angleDelta.y < 0)
                                Services.adjustVolume(-2)
                        }
                    }
                }

                // System Tray (Primary monitor only)
                Rectangle {
                    visible: isPrimary && SystemTray.items.values && SystemTray.items.values.length > 0
                    implicitWidth: trayRow.implicitWidth + 10
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: Theme.surfaceContainerHigh

                    RowLayout {
                        id: trayRow
                        anchors.centerIn: parent
                        spacing: 6

                        Repeater {
                            model: SystemTray.items

                            delegate: Item {
                                id: trayItemDelegate
                                required property var modelData
                                implicitWidth: 18
                                implicitHeight: 18

                                Image {
                                    anchors.centerIn: parent
                                    width: 16
                                    height: 16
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
                }

                // Clock Pill (Click opens Month Calendar)
                Rectangle {
                    implicitWidth: clockLabel.implicitWidth + 14
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: Services.calendarPopupOpen ? Theme.surfaceContainerHighest : (clockMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh)
                    border.width: Services.calendarPopupOpen ? 1 : 0
                    border.color: Theme.primary

                    Text {
                        id: clockLabel
                        anchors.centerIn: parent
                        text: Qt.formatDateTime(clockSource.date, "ddd dd MMM  HH:mm")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: clockMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.toggleCalendarPopup()
                    }
                }

                // Notifications / Control Centre Toggle
                Rectangle {
                    implicitWidth: bellRow.implicitWidth + 12
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: Services.controlCentreOpen ? Theme.surfaceContainerHighest : (bellMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHigh)
                    border.width: Services.controlCentreOpen ? 1 : 0
                    border.color: Theme.primary

                    RowLayout {
                        id: bellRow
                        anchors.centerIn: parent
                        spacing: 5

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
                        id: bellMouse
                        anchors.fill: parent
                        hoverEnabled: true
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

                // Power Menu Button
                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 26
                    radius: Theme.radiusSmall
                    color: powerMouse.containsMouse ? Theme.urgentRedBg : Theme.surfaceContainerHigh

                    Text {
                        anchors.centerIn: parent
                        text: "⏻"
                        color: Theme.accentRed
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }

                    MouseArea {
                        id: powerMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.togglePowerMenu()
                    }
                }
            }
        }
    }
}
