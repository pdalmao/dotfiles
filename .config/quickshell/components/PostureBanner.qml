import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: bannerWindow

    required property var modelData
    screen: modelData

    visible: Services.postureBannerVisible && !Services.powerMenuOpen
    color: "transparent"
    focusable: false
    implicitWidth: Math.max(bannerTopRow.implicitWidth, stretchLine.implicitWidth) + 28
    implicitHeight: bannerCol.implicitHeight + 14

    anchors {
        top: true
        right: true
    }

    margins {
        top: Services.gameModeActive ? 14 : (Theme.barHeight + Theme.barMargin + Theme.popupGap)
        right: 14
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-posture"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    // 100% click-through so posture reminders never steal clicks or focus in games
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.panelBackground
        border.width: 1
        border.color: Services.postureBannerPhase === "stand" ? Theme.accentGreen : Theme.accentBlue
        opacity: (Services.gameModeActive || Services.dndEnabled) ? 0.68 : 0.92

        ColumnLayout {
            id: bannerCol
            anchors.centerIn: parent
            spacing: 2

            RowLayout {
                id: bannerTopRow
                spacing: 8

                Text {
                    textFormat: Text.PlainText
                    text: Services.postureBannerPhase === "stand" ? "󰖌" : "󰔟"
                    color: Services.postureBannerPhase === "stand" ? Theme.accentGreen : Theme.accentBlue
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }

                Text {
                    textFormat: Text.PlainText
                    text: Services.postureBannerPhase === "stand" ? "Time to stand up" : "Time to sit down"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                Text {
                    textFormat: Text.PlainText
                    visible: Services.postureBannerSubtitle.length > 0
                    text: Services.postureBannerSubtitle
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }

            Text {
                id: stretchLine
                visible: Services.postureBannerStretch.length > 0
                textFormat: Text.PlainText
                text: "󰛐 " + Services.postureBannerStretch
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
    }
}
