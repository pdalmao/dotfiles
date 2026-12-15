import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: tweaksWindow

    required property var modelData
    screen: modelData

    visible: Services.tweaksPopupOpen
    color: "transparent"
    implicitWidth: 396
    implicitHeight: tweaksCol.implicitHeight + 28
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

    component FeatureChip: Rectangle {
        property string label: ""
        property string subtext: ""
        property bool active: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 46
        radius: Theme.radiusSmall
        color: active ? Theme.primary : (chipMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground)

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            spacing: 1

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: label
                elide: Text.ElideRight
                color: active ? Theme.textOnPrimary : Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                text: subtext
                elide: Text.ElideRight
                color: active ? Theme.textOnPrimary : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }

        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    function featBool(k) {
        return !!(Services.tweaksFeatures && Services.tweaksFeatures[k])
    }

    function featStr(k, defVal) {
        if (Services.tweaksFeatures && Services.tweaksFeatures[k] !== undefined)
            return String(Services.tweaksFeatures[k])
        return defVal
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: tweaksWindow.visible
        Keys.onEscapePressed: Services.tweaksPopupOpen = false

        ColumnLayout {
            id: tweaksCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true

                Text {
                    textFormat: Text.PlainText
                    text: "⚙  Desktop & Display Tweaks"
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
                    color: tCloseMouse.containsMouse ? Theme.hoverBackground : "transparent"
                    Text { anchors.centerIn: parent; text: "✕"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    MouseArea {
                        id: tCloseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.tweaksPopupOpen = false
                    }
                }
            }

            // Display HDR + Hyprshade Controls
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: dispCol.implicitHeight + 16
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                ColumnLayout {
                    id: dispCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 8
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: "DP-1 Colour Mode (10-bit)"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Rectangle {
                            implicitWidth: hdrLbl.implicitWidth + 14
                            implicitHeight: 24
                            radius: 6
                            color: Services.tweaksHdr ? Theme.accentOrange : Theme.surfaceContainerHighest
                            Text {
                                id: hdrLbl
                                anchors.centerIn: parent
                                textFormat: Text.PlainText
                                text: Services.tweaksHdr ? "HDR Active" : "sRGB"
                                color: Services.tweaksHdr ? "#111111" : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.setHdrEnabled(!Services.tweaksHdr)
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "off", label: "Shader Off" },
                                { id: "blue-light-filter", label: "Night Light" },
                                { id: "vibrance", label: "Vibrance" }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool selected: (modelData.id === "off" && Services.tweaksShader === "") || Services.tweaksShader === modelData.id
                                Layout.fillWidth: true
                                implicitHeight: 26
                                radius: 6
                                color: selected ? Theme.primary : Theme.surfaceContainerHighest
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: modelData.label
                                    color: selected ? Theme.textOnPrimary : Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    font.bold: selected
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.setShader(modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            // Hyprland Feature Toggles Grid (features.lua)
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 8
                columnSpacing: 8

                FeatureChip {
                    label: "Springs"
                    subtext: tweaksWindow.featBool("spring_animations") ? "Spring curves On" : "Off"
                    active: tweaksWindow.featBool("spring_animations")
                    onClicked: Services.setFeatureToggle("springs", tweaksWindow.featBool("spring_animations") ? "off" : "on")
                }

                FeatureChip {
                    label: "Blur Mode"
                    subtext: tweaksWindow.featStr("blur_variant", "kawase") === "acrylic" ? "Acrylic" : "Kawase"
                    active: tweaksWindow.featStr("blur_variant", "kawase") === "acrylic"
                    onClicked: Services.setFeatureToggle("blur", tweaksWindow.featStr("blur_variant", "kawase") === "acrylic" ? "kawase" : "acrylic")
                }

                FeatureChip {
                    label: "Window Glow"
                    subtext: tweaksWindow.featBool("window_glow") ? "Enabled" : "Off"
                    active: tweaksWindow.featBool("window_glow")
                    onClicked: Services.setFeatureToggle("glow", tweaksWindow.featBool("window_glow") ? "off" : "on")
                }

                FeatureChip {
                    label: "Window Wobble"
                    subtext: tweaksWindow.featBool("window_wobble") ? "Enabled" : "Off"
                    active: tweaksWindow.featBool("window_wobble")
                    onClicked: Services.setFeatureToggle("wobble", tweaksWindow.featBool("window_wobble") ? "off" : "on")
                }

                FeatureChip {
                    label: "Dim Popups"
                    subtext: tweaksWindow.featBool("dim_around_popups") ? "Enabled" : "Off"
                    active: tweaksWindow.featBool("dim_around_popups")
                    onClicked: Services.setFeatureToggle("dim", tweaksWindow.featBool("dim_around_popups") ? "off" : "on")
                }

                FeatureChip {
                    label: "WS4 Scrolling"
                    subtext: tweaksWindow.featBool("scrolling_ws4") ? "Tape Layout On" : "Normal"
                    active: tweaksWindow.featBool("scrolling_ws4")
                    onClicked: Services.setFeatureToggle("scroll4", tweaksWindow.featBool("scrolling_ws4") ? "off" : "on")
                }

                FeatureChip {
                    label: "Floating Snap"
                    subtext: tweaksWindow.featBool("floating_snap") ? "Magnetic Edges On" : "Off"
                    active: tweaksWindow.featBool("floating_snap")
                    onClicked: Services.setFeatureToggle("snap", tweaksWindow.featBool("floating_snap") ? "off" : "on")
                }

                FeatureChip {
                    label: "Replay Backend"
                    subtext: tweaksWindow.featStr("recorder", "gsr") === "gsr" ? "GPU Screen Rec" : "OBS Studio"
                    active: tweaksWindow.featStr("recorder", "gsr") === "gsr"
                    onClicked: Services.setFeatureToggle("recorder", tweaksWindow.featStr("recorder", "gsr") === "gsr" ? "obs" : "gsr")
                }

                FeatureChip {
                    Layout.columnSpan: 2
                    label: "Default Desktop Shell (Boot)"
                    subtext: tweaksWindow.featStr("shell", "waybar") === "quickshell" ? "Quickshell (all-in-one)" : "Waybar + SwayNC"
                    active: tweaksWindow.featStr("shell", "waybar") === "quickshell"
                    onClicked: Services.setFeatureToggle("shell", tweaksWindow.featStr("shell", "waybar") === "quickshell" ? "waybar" : "quickshell")
                }
            }
        }
    }
}
