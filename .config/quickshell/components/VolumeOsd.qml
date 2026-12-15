import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: osdWindow

    required property var modelData
    screen: modelData

    visible: Services.osdVisible && !Services.powerMenuOpen
    color: "transparent"
    implicitWidth: 260
    implicitHeight: 54

    anchors {
        bottom: true
    }

    margins {
        bottom: 64
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            Text {
                text: Services.volumeMuted ? "󰖁" : (Services.volumePercent > 65 ? "󰕾" : (Services.volumePercent > 25 ? "󰖀" : "󰕿"))
                color: Services.volumeMuted ? Theme.muted : Theme.accentBlue
                font.family: Theme.fontFamily
                font.pixelSize: 18
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 8
                radius: 4
                color: Theme.surfaceContainerHighest

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Services.volumeMuted ? 0 : Math.max(0, Math.min(1, Services.volumePercent / 100)) * parent.width
                    radius: 4
                    color: Services.volumeMuted ? Theme.muted : Theme.primary

                    Behavior on width { NumberAnimation { duration: 90 } }
                }
            }

            Text {
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: Services.volumeMuted ? "Mute" : (Services.volumePercent + "%")
                color: Services.volumeMuted ? Theme.muted : Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.bold: true
            }
        }
    }
}
