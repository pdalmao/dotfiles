import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: osdWindow

    required property var modelData
    screen: modelData

    visible: Services.osdVisible && !Services.powerMenuOpen && !Services.gameModeActive
    color: "transparent"
    implicitWidth: 280
    implicitHeight: osdCol.implicitHeight + 24

    anchors {
        bottom: true
    }

    margins {
        bottom: 64
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    exclusionMode: ExclusionMode.Ignore

    function headsetColour() {
        const cls = Services.headsetClass
        if (cls === "charging") return Theme.accentBlue
        if (cls === "low") return Theme.accentYellow
        if (cls === "critical") return Theme.accentRed
        if (cls === "offline") return Theme.muted
        return Theme.accentGreen
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: osdCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            // Volume Bar Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    textFormat: Text.PlainText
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
                    textFormat: Text.PlainText
                    Layout.preferredWidth: 44
                    horizontalAlignment: Text.AlignRight
                    text: Services.volumeMuted ? "Mute" : (Services.volumePercent + "%")
                    color: Services.volumeMuted ? Theme.muted : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }
            }

            // Headset Battery Row
            RowLayout {
                visible: Services.headsetText.length > 0
                Layout.fillWidth: true
                spacing: 8

                Text {
                    textFormat: Text.PlainText
                    text: Services.headsetClass === "offline"
                          ? "  Headset Off"
                          : (Services.headsetClass.indexOf("charging") === 0 ? "   Headset Charging" : "  Headset")
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Item { Layout.fillWidth: true }

                Text {
                    textFormat: Text.PlainText
                    text: Services.headsetClass === "offline"
                          ? "Off"
                          : ((Services.headsetPercent && Services.headsetPercent.length > 0) ? Services.headsetPercent : Services.headsetText)
                    color: osdWindow.headsetColour()
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.bold: Services.headsetClass === "charging-full" || Services.headsetClass === "critical"
                }
            }
        }
    }
}
