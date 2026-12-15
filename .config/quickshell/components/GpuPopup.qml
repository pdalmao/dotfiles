import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: gpuWindow

    required property var modelData
    screen: modelData

    visible: Services.gpuPopupOpen
    color: "transparent"
    implicitWidth: 360
    implicitHeight: contentCol.implicitHeight + 28
    focusable: true

    anchors {
        top: true
        right: true
    }

    margins {
        top: Theme.barHeight + Theme.barMargin + Theme.popupGap
        right: Theme.barMargin
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-popup"
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: gpuWindow.visible
        Keys.onEscapePressed: Services.gpuPopupOpen = false

        ColumnLayout {
            id: contentCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "󰢮  GPU & System Telemetry"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 6
                    color: closeMouse.containsMouse ? Theme.hoverBackground : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.gpuPopupOpen = false
                    }
                }
            }

            // CPU & RAM Quick Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: procRow.implicitHeight + 16
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                RowLayout {
                    id: procRow
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: "CPU Load"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                        Text {
                            text: Services.cpuPercent + "%"
                            color: Theme.accentBlue
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                            font.bold: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: "Memory"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                        Text {
                            text: Services.ramUsedGiB.toFixed(1) + " / " + Services.ramTotalGiB.toFixed(1) + " GiB"
                            color: Theme.accentYellow
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                        }
                    }
                }
            }

            // GPU Details Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: gpuDetailsCol.implicitHeight + 16
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                ColumnLayout {
                    id: gpuDetailsCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 4

                    Text {
                        text: "Graphics Card (" + (Services.gpuText || "0%") + ")"
                        color: Theme.accentOrange
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Repeater {
                        model: Services.gpuDetails
                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData
                            wrapMode: Text.WordWrap
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }
                }
            }

            // Temperature Sensors Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: tempDetailsCol.implicitHeight + 16
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                ColumnLayout {
                    id: tempDetailsCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 4

                    Text {
                        text: "Thermals (" + Services.tempText + ")"
                        color: Theme.accentGreen
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Repeater {
                        model: Services.tempDetails
                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData
                            wrapMode: Text.WordWrap
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }
                }
            }

            // Footer Action
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                radius: Theme.radiusSmall
                color: mcMouse.containsMouse ? Theme.primary : Theme.surfaceContainerHighest

                Text {
                    anchors.centerIn: parent
                    text: "Open Mission Center"
                    color: mcMouse.containsMouse ? Theme.textOnPrimary : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                MouseArea {
                    id: mcMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Services.gpuPopupOpen = false
                        Services.execDetached(["missioncenter"])
                    }
                }
            }
        }
    }
}
