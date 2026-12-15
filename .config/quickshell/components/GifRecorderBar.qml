import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: recBar

    required property var modelData
    screen: modelData

    visible: Services.gifActive && modelData && modelData.name === Services.gifMonitor
    color: "transparent"
    implicitWidth: Math.max(258, barRow.implicitWidth + 20)
    implicitHeight: 38
    focusable: false

    readonly property int targetX: {
        const rawX = Services.gifX + Math.round((Services.gifW - implicitWidth) / 2)
        const monW = modelData ? modelData.width : 1920
        const maxX = Math.max(8, monW - implicitWidth - 8)
        return Math.max(8, Math.min(maxX, rawX))
    }

    readonly property int targetY: {
        const below = Services.gifY + Services.gifH + 6
        const monH = modelData ? modelData.height : 1080
        if (below + implicitHeight + 8 <= monH)
            return below
        const above = Services.gifY - implicitHeight - 6
        const minTop = Theme.barHeight + Theme.barMargin + 4
        if (above >= minTop)
            return above
        return Math.max(minTop, monH - implicitHeight - 8)
    }

    anchors {
        top: true
        left: true
    }

    margins {
        top: targetY
        left: targetX
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-popup"
    exclusionMode: ExclusionMode.Ignore

    property real pulseOpacity: 1.0
    SequentialAnimation on pulseOpacity {
        running: recBar.visible && Services.gifStatus === "recording"
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 0.25; duration: 600 }
        NumberAnimation { from: 0.25; to: 1.0; duration: 600 }
    }

    function fmtElapsed(sec) {
        const sTotal = Math.max(0, Math.floor(sec))
        const m = Math.floor(sTotal / 60)
        const s = sTotal % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusPill
        color: Theme.panelBackground
        border.width: 1
        border.color: Services.gifStatus === "recording" ? Theme.accentRed : Theme.accentYellow

        RowLayout {
            id: barRow
            anchors.centerIn: parent
            spacing: 8

            // Status Dot + Live Timer
            RowLayout {
                spacing: 6

                Rectangle {
                    implicitWidth: 9
                    implicitHeight: 9
                    radius: 5
                    color: Services.gifStatus === "recording" ? Theme.accentRed : Theme.accentYellow
                    opacity: Services.gifStatus === "recording" ? recBar.pulseOpacity : 1.0
                }

                Text {
                    textFormat: Text.PlainText
                    text: recBar.fmtElapsed(Services.gifDisplaySeconds)
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }
            }

            // Pause / Resume Button
            Rectangle {
                implicitWidth: pauseLbl.implicitWidth + 14
                implicitHeight: 24
                radius: Theme.radiusSmall
                color: pauseMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground

                Text {
                    id: pauseLbl
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: Services.gifStatus === "recording" ? "󰏤 Pause" : "󰐊 Resume"
                    color: Services.gifStatus === "recording" ? Theme.accentYellow : Theme.accentGreen
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: true
                }

                MouseArea {
                    id: pauseMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.gifTogglePause()
                }
            }

            // Stop & Upload Button
            Rectangle {
                implicitWidth: stopLbl.implicitWidth + 14
                implicitHeight: 24
                radius: Theme.radiusSmall
                color: stopMouse.containsMouse ? Theme.accentRed : Theme.primary

                Text {
                    id: stopLbl
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "󰓛 Stop"
                    color: stopMouse.containsMouse ? "#ffffff" : Theme.textOnPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: true
                }

                MouseArea {
                    id: stopMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.gifStop()
                }
            }

            // Abort Button
            Rectangle {
                implicitWidth: 24
                implicitHeight: 24
                radius: Theme.radiusSmall
                color: abortMouse.containsMouse ? Theme.urgentRedBg : Theme.cardBackground

                Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "✕"
                    color: abortMouse.containsMouse ? Theme.accentRed : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: true
                }

                MouseArea {
                    id: abortMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.gifAbort()
                }
            }
        }
    }
}
