import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    id: ccScope

    required property var modelData

    // Transparent click-catcher across all screens so clicking anywhere outside closes Control Centre
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            required property var modelData
            screen: modelData

            visible: Services.controlCentreOpen && !Services.powerMenuOpen
            color: "transparent"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-backdrop"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPressed: Services.controlCentreOpen = false
            }
        }
    }

    PanelWindow {
        id: ccWindow

        screen: ccScope.modelData

        visible: Services.controlCentreOpen && !Services.powerMenuOpen
    color: "transparent"
    implicitWidth: 400
    focusable: true

    anchors {
        top: true
        right: true
        bottom: true
    }

    margins {
        top: Theme.barHeight + Theme.barMargin + Theme.popupGap
        right: Theme.barMargin
        bottom: Theme.barMargin
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-control"
    exclusionMode: ExclusionMode.Ignore

    component QuickTile: Rectangle {
        property string icon: ""
        property string label: ""
        property bool active: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 48
        radius: Theme.radiusSmall
        color: active ? Theme.primary : (tileMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground)

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10

            Text {
                text: icon
                color: active ? Theme.textOnPrimary : Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 16
            }

            Text {
                Layout.fillWidth: true
                text: label
                elide: Text.ElideRight
                color: active ? Theme.textOnPrimary : Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.bold: active
            }
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: ccWindow.visible
        Keys.onEscapePressed: Services.controlCentreOpen = false

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // Title Header
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "Control Centre"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 6
                    color: ccCloseMouse.containsMouse ? Theme.hoverBackground : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: ccCloseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.controlCentreOpen = false
                    }
                }
            }

            // Quick Actions 2x2 Grid
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                QuickTile {
                    icon: Services.dndEnabled ? "󰂛" : "󰂚"
                    label: "Do Not Disturb"
                    active: Services.dndEnabled
                    onClicked: Services.toggleDnd()
                }

                QuickTile {
                    icon: "󰌵"
                    label: "Night Light"
                    active: Services.nightLightActive
                    onClicked: Services.setQuickAction("nightlight", !Services.nightLightActive)
                }

                QuickTile {
                    icon: "󰊗"
                    label: "Game Mode"
                    active: Services.gameModeActive
                    onClicked: Services.setQuickAction("gamemode", !Services.gameModeActive)
                }

                QuickTile {
                    icon: "󰓅"
                    label: "Performance"
                    active: Services.performancePower
                    onClicked: Services.setQuickAction("power", !Services.performancePower)
                }
            }

            // Utility Shortcut Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.radiusSmall
                    color: btMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "󰂯"; color: Theme.accentBlue; font.family: Theme.fontFamily; font.pixelSize: 14 }
                        Text { text: "Bluetooth"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    }
                    MouseArea {
                        id: btMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Services.controlCentreOpen = false
                            Services.execDetached(["blueman-manager"])
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.radiusSmall
                    color: audioMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "󰕾"; color: Theme.accentPurple; font.family: Theme.fontFamily; font.pixelSize: 14 }
                        Text { text: "Audio Mixer"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    }
                    MouseArea {
                        id: audioMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Services.controlCentreOpen = false
                            Services.execDetached(["pavucontrol"])
                        }
                    }
                }
            }

            // Extra Quickshell Drawers (Tweaks, Clips Gallery, Wallpapers)
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        { id: "tweaks", icon: "⚙", label: "Tweaks", colour: Theme.accentOrange },
                        { id: "gallery", icon: "󰄀", label: "Clips", colour: Theme.accentGreen },
                        { id: "wall", icon: "󰸉", label: "Walls", colour: Theme.primary }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: Theme.radiusSmall
                        color: ccExtraMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: modelData.icon; color: modelData.colour; font.family: Theme.fontFamily; font.pixelSize: 13 }
                            Text { text: modelData.label; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 11 }
                        }
                        MouseArea {
                            id: ccExtraMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.id === "tweaks") Services.toggleTweaksPopup()
                                else if (modelData.id === "gallery") Services.toggleGalleryPopup()
                                else Services.toggleWallpaperPopup()
                            }
                        }
                    }
                }
            }

            // Interactive Volume Slider Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    Text {
                        text: Services.volumeMuted ? "󰖁" : "󰕾"
                        color: Services.volumeMuted ? Theme.muted : Theme.accentBlue
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.toggleMute()
                        }
                    }

                    Slider {
                        id: ccVolSlider
                        Layout.fillWidth: true
                        from: 0
                        to: 100
                        stepSize: 1
                        value: Services.volumePercent
                        onMoved: {
                            const pct = Math.round(value)
                            Services.volumePercent = pct
                            Services.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"])
                        }
                    }

                    Text {
                        text: Services.volumePercent + "%"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            // MPRIS Media Card (when player is active)
            Rectangle {
                visible: Services.activePlayer !== null
                Layout.fillWidth: true
                implicitHeight: 74
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    Rectangle {
                        implicitWidth: 52
                        implicitHeight: 52
                        radius: 8
                        clip: true
                        color: Theme.surfaceContainerHighest

                        Image {
                            anchors.fill: parent
                            source: Services.activePlayer ? Services.activePlayer.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            visible: source.toString().length > 0
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !Services.activePlayer || !Services.activePlayer.trackArtUrl
                            text: "󰎈"
                            color: Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: 20
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: Services.activePlayer ? (Services.activePlayer.trackTitle || "Unknown Track") : ""
                            elide: Text.ElideRight
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Services.activePlayer ? (Services.activePlayer.trackArtist || "") : ""
                            elide: Text.ElideRight
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    RowLayout {
                        spacing: 4

                        Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 6
                            color: prevMediaMouse.containsMouse ? Theme.hoverBackground : "transparent"
                            Text { anchors.centerIn: parent; text: "󰒮"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 14 }
                            MouseArea {
                                id: prevMediaMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (Services.activePlayer) Services.activePlayer.previous()
                            }
                        }

                        Rectangle {
                            implicitWidth: 32
                            implicitHeight: 32
                            radius: 8
                            color: Theme.primary
                            Text {
                                anchors.centerIn: parent
                                text: (Services.activePlayer && Services.activePlayer.isPlaying) ? "󰏤" : "󰐊"
                                color: Theme.textOnPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (Services.activePlayer) Services.activePlayer.togglePlaying()
                            }
                        }

                        Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 6
                            color: nextMediaMouse.containsMouse ? Theme.hoverBackground : "transparent"
                            Text { anchors.centerIn: parent; text: "󰒭"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 14 }
                            MouseArea {
                                id: nextMediaMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (Services.activePlayer) Services.activePlayer.next()
                            }
                        }
                    }
                }
            }

            // Notifications Header + Clear All
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "Notifications (" + Services.notificationCount + ")"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    visible: Services.notificationCount > 0
                    implicitWidth: clearLbl.implicitWidth + 14
                    implicitHeight: 24
                    radius: 6
                    color: clearMouse.containsMouse ? Theme.urgentRedBg : Theme.cardBackground

                    Text {
                        id: clearLbl
                        anchors.centerIn: parent
                        text: "Clear All"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.clearAllNotifications()
                    }
                }
            }

            // Scrollable Notification History
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: Services.notificationModel

                Text {
                    anchors.centerIn: parent
                    visible: Services.notificationCount === 0
                    text: "All caught up"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }

                delegate: Rectangle {
                    id: notifCard
                    required property var modelData
                    readonly property var visibleActions: {
                        if (!modelData || !modelData.actions)
                            return []
                        const out = []
                        for (let i = 0; i < modelData.actions.length; i++) {
                            const a = modelData.actions[i]
                            if (a && a.text && a.text.trim().length > 0)
                                out.push(a)
                        }
                        return out
                    }
                    readonly property var defaultAction: {
                        if (!modelData || !modelData.actions)
                            return null
                        for (let i = 0; i < modelData.actions.length; i++) {
                            const a = modelData.actions[i]
                            if (a && a.identifier === "default")
                                return a
                        }
                        return null
                    }
                    width: ListView.view.width
                    implicitHeight: notifCardCol.implicitHeight + 18
                    radius: Theme.radiusSmall
                    color: Theme.cardBackground
                    border.width: 1
                    border.color: modelData.urgency === 2 ? Theme.accentRed : Theme.borderSubtle

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: notifCard.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (notifCard.defaultAction) {
                                notifCard.defaultAction.invoke()
                                Services.controlCentreOpen = false
                            }
                        }
                    }

                    ColumnLayout {
                        id: notifCardCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 9
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: notifCard.modelData.appName || "Notification"
                                elide: Text.ElideRight
                                color: Theme.primary
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                            }

                            Rectangle {
                                implicitWidth: 20
                                implicitHeight: 20
                                radius: 5
                                color: dismissMouse.containsMouse ? Theme.urgentRedBg : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "✕"
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    id: dismissMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: notifCard.modelData.dismiss()
                                }
                            }
                        }

                        Text {
                            visible: text.length > 0
                            Layout.fillWidth: true
                            text: notifCard.modelData.summary || ""
                            wrapMode: Text.WordWrap
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Text {
                            visible: text.length > 0
                            Layout.fillWidth: true
                            text: notifCard.modelData.body || ""
                            wrapMode: Text.WordWrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        RowLayout {
                            visible: notifCard.visibleActions.length > 0
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: notifCard.visibleActions
                                delegate: Rectangle {
                                    required property var modelData
                                    implicitWidth: actTxt.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: 6
                                    color: actMouse.containsMouse ? Theme.primary : Theme.surfaceContainerHighest

                                    Text {
                                        id: actTxt
                                        anchors.centerIn: parent
                                        text: modelData.text
                                        color: actMouse.containsMouse ? Theme.textOnPrimary : Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                    }

                                    MouseArea {
                                        id: actMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: modelData.invoke()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    }
}
