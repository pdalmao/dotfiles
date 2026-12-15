import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: powerWindow

    required property var modelData
    screen: modelData

    visible: Services.powerMenuOpen
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell-power"
    exclusionMode: ExclusionMode.Ignore

    readonly property var powerActions: [
        { key: "lock", icon: "", label: "Lock", shortcut: "L", colour: Theme.accentBlue },
        { key: "exit", icon: "󰍃", label: "Log Out", shortcut: "E", colour: Theme.accentYellow },
        { key: "suspend", icon: "󰤄", label: "Suspend", shortcut: "U", colour: Theme.accentPurple },
        { key: "reboot", icon: "", label: "Restart", shortcut: "R", colour: Theme.accentOrange },
        { key: "shutdown", icon: "⏻", label: "Power Off", shortcut: "S", colour: Theme.accentRed }
    ]

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.58)

        focus: powerWindow.visible
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                Services.powerMenuOpen = false
            else if (event.key === Qt.Key_L)
                Services.runPowerAction("lock")
            else if (event.key === Qt.Key_E)
                Services.runPowerAction("exit")
            else if (event.key === Qt.Key_U)
                Services.runPowerAction("suspend")
            else if (event.key === Qt.Key_R)
                Services.runPowerAction("reboot")
            else if (event.key === Qt.Key_S)
                Services.runPowerAction("shutdown")
        }

        // Click backdrop to close
        MouseArea {
            anchors.fill: parent
            onClicked: Services.powerMenuOpen = false
        }

        Rectangle {
            anchors.centerIn: parent
            implicitWidth: menuCol.implicitWidth + 40
            implicitHeight: menuCol.implicitHeight + 36
            radius: Theme.radiusCard
            color: Theme.panelBackground
            border.width: 1
            border.color: Theme.borderSubtle

            // Absorb clicks inside the card
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: menuCol
                anchors.centerIn: parent
                spacing: 18

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Session & Power"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                }

                RowLayout {
                    spacing: 14

                    Repeater {
                        model: powerWindow.powerActions

                        delegate: Rectangle {
                            id: btnRect
                            required property var modelData
                            implicitWidth: 116
                            implicitHeight: 116
                            radius: Theme.radiusCard
                            color: btnMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                            border.width: btnMouse.containsMouse ? 2 : 1
                            border.color: btnMouse.containsMouse ? modelData.colour : Theme.borderSubtle

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: btnRect.modelData.icon
                                    color: btnRect.modelData.colour
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 28
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: btnRect.modelData.label
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "[" + btnRect.modelData.shortcut + "]"
                                    color: Theme.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }
                            }

                            MouseArea {
                                id: btnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.runPowerAction(btnRect.modelData.key)
                            }
                        }
                    }
                }
            }
        }
    }
}
