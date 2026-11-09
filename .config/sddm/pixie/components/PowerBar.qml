/**
 * SDDM Glass PowerBar Component (Matched to Hyprland / Waybar Matugen Theme)
 */
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: powerBarRoot
    height: 40
    width: powerRow.implicitWidth + 24
    radius: 20
    color: Qt.rgba(0.055, 0.078, 0.082, 0.82)
    border.width: 1
    border.color: Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.30)

    property color textColor: "#dde4e4"
    property color accentColor: "#80d4d8"
    property string fontFamily: "JetBrainsMono Nerd Font"

    RowLayout {
        id: powerRow
        anchors.centerIn: parent
        spacing: 8

        // Keyboard Layout (only shown if multiple layouts are configured)
        Rectangle {
            visible: typeof keyboard !== "undefined" && keyboard.layouts && keyboard.layouts.length > 1
            Layout.preferredHeight: 28
            Layout.preferredWidth: kbText.implicitWidth + 16
            radius: 14
            color: kbMouse.containsMouse ? Qt.rgba(powerBarRoot.accentColor.r, powerBarRoot.accentColor.g, powerBarRoot.accentColor.b, 0.18) : "transparent"

            Text {
                id: kbText
                anchors.centerIn: parent
                text: (typeof keyboard !== "undefined" && keyboard.layouts && keyboard.layouts[keyboard.currentLayout]) ? keyboard.layouts[keyboard.currentLayout].shortName : "GB"
                color: kbMouse.containsMouse ? powerBarRoot.accentColor : powerBarRoot.textColor
                font.family: powerBarRoot.fontFamily
                font.pixelSize: 12
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
            }

            MouseArea {
                id: kbMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (typeof keyboard !== "undefined" && keyboard.layouts.length > 0) {
                        keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
                    }
                }
            }
        }

        // Suspend
        Rectangle {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: 15
            color: suspendMouse.containsMouse ? Qt.rgba(powerBarRoot.accentColor.r, powerBarRoot.accentColor.g, powerBarRoot.accentColor.b, 0.20) : "transparent"
            scale: suspendMouse.pressed ? 0.92 : 1.0
            Behavior on scale { NumberAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: "󰤄"
                color: suspendMouse.containsMouse ? powerBarRoot.accentColor : powerBarRoot.textColor
                font.family: powerBarRoot.fontFamily
                font.pixelSize: 16
            }

            MouseArea {
                id: suspendMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.suspend()
            }
        }

        // Reboot
        Rectangle {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: 15
            color: rebootMouse.containsMouse ? Qt.rgba(powerBarRoot.accentColor.r, powerBarRoot.accentColor.g, powerBarRoot.accentColor.b, 0.20) : "transparent"
            scale: rebootMouse.pressed ? 0.92 : 1.0
            Behavior on scale { NumberAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: "󰑐"
                color: rebootMouse.containsMouse ? powerBarRoot.accentColor : powerBarRoot.textColor
                font.family: powerBarRoot.fontFamily
                font.pixelSize: 16
            }

            MouseArea {
                id: rebootMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.reboot()
            }
        }

        // Power Off
        Rectangle {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: 15
            color: powerMouse.containsMouse ? Qt.rgba(1.0, 0.37, 0.34, 0.22) : "transparent"
            scale: powerMouse.pressed ? 0.92 : 1.0
            Behavior on scale { NumberAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: "󰐥"
                color: powerMouse.containsMouse ? "#ff5f57" : powerBarRoot.textColor
                font.family: powerBarRoot.fontFamily
                font.pixelSize: 16
            }

            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sddm.powerOff()
            }
        }
    }
}
