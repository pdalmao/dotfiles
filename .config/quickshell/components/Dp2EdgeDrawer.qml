import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."

Scope {
    id: dp2Scope

    required property var modelData

    function fmtClock(sec) {
        const sTotal = Math.max(0, Math.floor(sec))
        const m = Math.floor(sTotal / 60)
        const s = sTotal % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    // Subtle right-edge pull handle on DP-2 (does not reserve workspace space)
    PanelWindow {
        id: edgeHandle
        screen: dp2Scope.modelData
        visible: !Services.dp2DrawerOpen && !Services.powerMenuOpen
        color: "transparent"
        implicitWidth: 12
        implicitHeight: 92

        anchors {
            right: true
        }

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-popup"
        exclusionMode: ExclusionMode.Ignore

        Timer {
            id: hoverOpenTimer
            interval: 280
            repeat: false
            onTriggered: Services.toggleDp2Drawer()
        }

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: handleMouse.containsMouse ? 10 : 6
            radius: 5
            color: {
                if (Services.standupPhase === "stand" || Services.postureBannerVisible) return Theme.accentGreen
                if (Services.backupInfo && Services.backupInfo.result && Services.backupInfo.result !== "success" && Services.backupInfo.result !== "unknown")
                    return Theme.accentRed
                return handleMouse.containsMouse ? Theme.primary : Theme.borderSubtle
            }
            opacity: handleMouse.containsMouse || Services.postureBannerVisible ? 0.95 : 0.65

            Behavior on width { NumberAnimation { duration: 100 } }
        }

        MouseArea {
            id: handleMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: hoverOpenTimer.restart()
            onExited: hoverOpenTimer.stop()
            onClicked: {
                hoverOpenTimer.stop()
                Services.toggleDp2Drawer()
            }
        }
    }

    // Transparent click-catcher across all screens so clicking anywhere outside closes the Utility Hub
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            required property var modelData
            screen: modelData

            visible: Services.dp2DrawerOpen && !Services.powerMenuOpen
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
                onPressed: Services.dp2DrawerOpen = false
            }
        }
    }

    // Slide-out Utility Hub on vertical DP-2
    PanelWindow {
        id: edgeDrawer
        screen: dp2Scope.modelData
        visible: Services.dp2DrawerOpen && !Services.powerMenuOpen
        color: "transparent"
        implicitWidth: 338
        focusable: true

        anchors {
            top: true
            bottom: true
            right: true
        }

        margins {
            top: Theme.barHeight + Theme.barMargin + Theme.popupGap
            bottom: Theme.barMargin
            right: Theme.barMargin
        }

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-control"
        exclusionMode: ExclusionMode.Ignore

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusCard
            color: Theme.panelBackground
            border.width: 1
            border.color: Theme.borderSubtle

            focus: edgeDrawer.visible
            Keys.onEscapePressed: Services.dp2DrawerOpen = false

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        textFormat: Text.PlainText
                        text: "DP-2 Utility Hub"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: 6
                        color: closeHubMouse.containsMouse ? Theme.hoverBackground : "transparent"
                        Text { anchors.centerIn: parent; text: "✕"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        MouseArea {
                            id: closeHubMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.dp2DrawerOpen = false
                        }
                    }
                }

                // 1. Alternating Sit / Stand Posture Timer
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: standupCol.implicitHeight + 16
                    radius: Theme.radiusSmall
                    color: Theme.cardBackground
                    border.width: Services.standupPhase === "stand" ? 1 : 0
                    border.color: Theme.accentGreen

                    ColumnLayout {
                        id: standupCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 8
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                textFormat: Text.PlainText
                                text: Services.standupPhase === "stand"
                                      ? (Services.standupRunning ? "󰖌 Standing (Auto)" : "󰖌 Standing (Paused)")
                                      : (Services.standupRunning ? "󰔟 Sitting (Auto)" : "󰔟 Sitting (Paused)")
                                color: Services.standupPhase === "stand" ? Theme.accentGreen : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                textFormat: Text.PlainText
                                text: dp2Scope.fmtClock(Services.standupRemainingSec)
                                color: !Services.standupRunning ? Theme.textSecondary : (Services.standupPhase === "stand" ? Theme.accentGreen : Theme.primary)
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                font.bold: true
                            }
                        }

                        // Progress bar
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 5
                            radius: 3
                            color: Theme.surfaceContainerHighest

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                radius: 3
                                width: Services.standupActiveDurationSec > 0
                                       ? (Services.standupRemainingSec / Services.standupActiveDurationSec) * parent.width
                                       : 0
                                color: Services.standupPhase === "stand" ? Theme.accentGreen : Theme.primary
                            }
                        }

                        // Sitting preset row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                Layout.preferredWidth: 34
                                textFormat: Text.PlainText
                                text: "Sit"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }

                            Repeater {
                                model: [20, 30, 45, 60]
                                delegate: Rectangle {
                                    required property int modelData
                                    readonly property bool selected: Services.standupSitMinutes === modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 22
                                    radius: 5
                                    color: selected ? Theme.primary : Theme.surfaceContainerHighest
                                    Text {
                                        anchors.centerIn: parent
                                        textFormat: Text.PlainText
                                        text: modelData + "m"
                                        color: selected ? Theme.textOnPrimary : Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Services.standupSetSitMinutes(modelData)
                                    }
                                }
                            }
                        }

                        // Standing preset row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                Layout.preferredWidth: 34
                                textFormat: Text.PlainText
                                text: "Stand"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }

                            Repeater {
                                model: [15, 20, 30, 45]
                                delegate: Rectangle {
                                    required property int modelData
                                    readonly property bool selected: Services.standupStandMinutes === modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 22
                                    radius: 5
                                    color: selected ? Theme.accentGreen : Theme.surfaceContainerHighest
                                    Text {
                                        anchors.centerIn: parent
                                        textFormat: Text.PlainText
                                        text: modelData + "m"
                                        color: selected ? "#111111" : Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Services.standupSetStandMinutes(modelData)
                                    }
                                }
                            }
                        }

                        // Rotating stretch cue + optional 20s timer
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                textFormat: Text.PlainText
                                text: "󰛐 " + Services.currentStretchText
                                elide: Text.ElideRight
                                color: Services.stretchTimerActive ? Theme.accentGreen : Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: 10

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.skipStretch()
                                }
                            }

                            Rectangle {
                                implicitWidth: 36
                                implicitHeight: 20
                                radius: 5
                                color: Services.stretchTimerActive ? Theme.accentGreen : Theme.surfaceContainerHighest
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: Services.stretchTimerActive ? (Services.stretchRemainingSec + "s") : "20s"
                                    color: Services.stretchTimerActive ? "#111111" : Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.bold: Services.stretchTimerActive
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.toggleStretchCountdown()
                                }
                            }
                        }

                        // Start / Pause / Switch / Reset buttons
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 26
                                radius: 6
                                color: Services.standupRunning ? Theme.accentYellow : Theme.primary
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: Services.standupRunning ? "Pause" : "Start"
                                    color: Services.standupRunning ? "#111111" : Theme.textOnPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.standupToggle()
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 26
                                radius: 6
                                color: Theme.surfaceContainerHighest
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: Services.standupPhase === "stand" ? "Sit Now" : "Stand Now"
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.standupSwitchPhase(false)
                                }
                            }

                            Rectangle {
                                implicitWidth: 52
                                implicitHeight: 26
                                radius: 6
                                color: Theme.surfaceContainerHighest
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: "Reset"
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.standupReset()
                                }
                            }
                        }
                    }
                }

                // 2. Persistent Scratchpad
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.radiusSmall
                    color: Theme.cardBackground

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                textFormat: Text.PlainText
                                text: "󰠮 Scratchpad"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: Services.scratchpadDirty ? "Saving…" : "Saved"
                                color: Services.scratchpadDirty ? Theme.accentYellow : Theme.accentGreen
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                implicitWidth: 42
                                implicitHeight: 20
                                radius: 4
                                color: Theme.surfaceContainerHighest
                                Text { anchors.centerIn: parent; text: "Copy"; color: Theme.accentBlue; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.execDetached(["bash", "-c", "printf '%s' \"$1\" | wl-copy", "--", Services.scratchpadText])
                                }
                            }
                            Rectangle {
                                implicitWidth: 44
                                implicitHeight: 20
                                radius: 4
                                color: Theme.surfaceContainerHighest
                                Text { anchors.centerIn: parent; text: "Clear"; color: Theme.accentRed; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        scratchArea.text = ""
                                        Services.updateScratchpad("")
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 6
                            color: Theme.surfaceContainerHighest
                            border.width: 1
                            border.color: scratchArea.activeFocus ? Theme.primary : Theme.borderSubtle

                            ScrollView {
                                anchors.fill: parent
                                anchors.margins: 4

                                TextArea {
                                    id: scratchArea
                                    placeholderText: "Jot down quick notes, commands, todos…"
                                    placeholderTextColor: Theme.muted
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    wrapMode: TextEdit.Wrap
                                    background: Item {}
                                    Component.onCompleted: text = Services.scratchpadText
                                    Connections {
                                        target: Services
                                        function onScratchpadTextChanged() {
                                            if (!scratchArea.activeFocus && scratchArea.text !== Services.scratchpadText)
                                                scratchArea.text = Services.scratchpadText
                                        }
                                    }
                                    onTextChanged: {
                                        if (text !== Services.scratchpadText)
                                            Services.updateScratchpad(text)
                                    }
                                }
                            }
                        }
                    }
                }

                // 3. System Statuses (pc-backup & pacman updates)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: statusCol.implicitHeight + 16
                    radius: Theme.radiusSmall
                    color: Theme.cardBackground

                    ColumnLayout {
                        id: statusCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 8
                        spacing: 6

                        // Backup row
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                textFormat: Text.PlainText
                                text: "󰁯 Backup: " + (Services.backupInfo.result || "unknown")
                                color: (Services.backupInfo.result === "success") ? Theme.accentGreen : ((Services.backupInfo.result === "unknown") ? Theme.textPrimary : Theme.accentRed)
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                implicitWidth: 56
                                implicitHeight: 20
                                radius: 4
                                color: Theme.surfaceContainerHighest
                                Text { anchors.centerIn: parent; text: "Run Now"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.runBackupNow()
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: "Last: " + (Services.backupInfo.lastRun || "Unknown")
                            elide: Text.ElideRight
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.borderSubtle }

                        // Updates row
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                textFormat: Text.PlainText
                                text: Services.updatesLoading
                                      ? "󰏗 Checking updates…"
                                      : ("󰏗 Updates: " + Services.updatesCount + " pending")
                                color: Services.updatesCount > 0 ? Theme.accentYellow : Theme.accentGreen
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: Services.updatesCount > 0
                                implicitWidth: 50
                                implicitHeight: 20
                                radius: 4
                                color: Theme.primary
                                Text { anchors.centerIn: parent; text: "Update"; color: Theme.textOnPrimary; font.family: Theme.fontFamily; font.pixelSize: 10; font.bold: true }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Services.dp2DrawerOpen = false
                                        Services.execDetached([Services.home + "/.config/quickshell/scripts/updater.sh"])
                                    }
                                }
                            }
                            Rectangle {
                                implicitWidth: 22
                                implicitHeight: 20
                                radius: 4
                                color: Theme.surfaceContainerHighest
                                Text { anchors.centerIn: parent; text: "↻"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 11 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.refreshUpdates()
                                }
                            }
                        }

                        Text {
                            visible: Services.updatesCount > 0
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: Services.updatesPackages.slice(0, 4).join("\n") + (Services.updatesCount > 4 ? ("\n+ " + (Services.updatesCount - 4) + " more") : "")
                            elide: Text.ElideRight
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }

                // 4. Quick Launch Row (Tweaks, Clips, Walls)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: [
                            { id: "tweaks", label: "⚙ Tweaks" },
                            { id: "gallery", label: "󰄀 Clips" },
                            { id: "wall", label: "󰸉 Walls" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: Theme.radiusSmall
                            color: hubQMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                            Text {
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: modelData.label
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                            MouseArea {
                                id: hubQMouse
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
            }
        }
    }
}
