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
    focusable: false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-recorder"
    exclusionMode: ExclusionMode.Ignore

    // Only the toolbar card captures mouse input; the capture region stays 100% click-through
    mask: Region {
        item: toolbarCard
    }

    readonly property int barWidth: Math.max(258, barRow.implicitWidth + 20)
    readonly property int barHeight: 38

    readonly property int targetX: {
        const rawX = Services.gifX + Math.round((Services.gifW - barWidth) / 2)
        const monW = modelData ? modelData.width : 1920
        const maxX = Math.max(8, monW - barWidth - 8)
        return Math.max(8, Math.min(maxX, rawX))
    }

    readonly property int targetY: {
        const below = Services.gifY + Services.gifH + 8
        const monH = modelData ? modelData.height : 1080
        if (below + barHeight + 8 <= monH)
            return below
        const above = Services.gifY - barHeight - 8
        const minTop = Theme.barHeight + Theme.barMargin + 4
        if (above >= minTop)
            return above
        return Math.max(minTop, monH - barHeight - 8)
    }

    property real pulseOpacity: 1.0
    SequentialAnimation on pulseOpacity {
        running: recBar.visible && Services.gifStatus === "recording"
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 0.25; duration: 600 }
        NumberAnimation { from: 0.25; to: 1.0; duration: 600 }
    }

    onVisibleChanged: {
        if (visible)
            frameCanvas.requestPaint()
    }

    Connections {
        target: Services
        function onGifXChanged() { frameCanvas.requestPaint() }
        function onGifYChanged() { frameCanvas.requestPaint() }
        function onGifWChanged() { frameCanvas.requestPaint() }
        function onGifHChanged() { frameCanvas.requestPaint() }
        function onGifStatusChanged() { frameCanvas.requestPaint() }
    }

    function fmtElapsed(sec) {
        const sTotal = Math.max(0, Math.floor(sec))
        const m = Math.floor(sTotal / 60)
        const s = sTotal % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    // ShareX-style dashed border drawn outside the captured region
    Canvas {
        id: frameCanvas
        x: Math.max(0, Services.gifX - 4)
        y: Math.max(0, Services.gifY - 4)
        width: Math.max(10, Services.gifW + 8)
        height: Math.max(10, Services.gifH + 8)

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)

            const strokeCol = Services.gifStatus === "recording" ? String(Theme.accentRed) : String(Theme.accentYellow)
            const x0 = 2
            const y0 = 2
            const rw = Math.max(2, width - 4)
            const rh = Math.max(2, height - 4)

            ctx.save()
            ctx.strokeStyle = strokeCol
            ctx.lineWidth = 2
            ctx.setLineDash([8, 5])
            ctx.strokeRect(x0, y0, rw, rh)

            // Crisp solid corner brackets
            ctx.setLineDash([])
            ctx.lineWidth = 3
            const c = Math.min(14, rw / 3, rh / 3)
            ctx.beginPath()
            // Top-left
            ctx.moveTo(x0, y0 + c); ctx.lineTo(x0, y0); ctx.lineTo(x0 + c, y0)
            // Top-right
            ctx.moveTo(x0 + rw - c, y0); ctx.lineTo(x0 + rw, y0); ctx.lineTo(x0 + rw, y0 + c)
            // Bottom-left
            ctx.moveTo(x0, y0 + rh - c); ctx.lineTo(x0, y0 + rh); ctx.lineTo(x0 + c, y0 + rh)
            // Bottom-right
            ctx.moveTo(x0 + rw - c, y0 + rh); ctx.lineTo(x0 + rw, y0 + rh); ctx.lineTo(x0 + rw, y0 + rh - c)
            ctx.stroke()
            ctx.restore()
        }
    }

    Rectangle {
        id: toolbarCard
        x: recBar.targetX
        y: recBar.targetY
        width: recBar.barWidth
        height: recBar.barHeight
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
