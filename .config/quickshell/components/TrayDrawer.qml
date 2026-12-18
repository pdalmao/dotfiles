import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import ".."

Scope {
    id: trayScope

    required property var modelData

    // Transparent click-catcher across all screens so clicking anywhere outside closes the tray drawer
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            required property var modelData
            screen: modelData

            visible: Services.trayDrawerOpen && !Services.powerMenuOpen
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
                onPressed: Services.trayDrawerOpen = false
            }
        }
    }

    PanelWindow {
        id: trayWindow

        screen: trayScope.modelData

        readonly property int trayCount: (SystemTray.items && SystemTray.items.values) ? SystemTray.items.values.length : 0
        property string hoveredLabel: ""

        onVisibleChanged: {
            if (!visible)
                hoveredLabel = ""
        }

        visible: Services.trayDrawerOpen && !Services.powerMenuOpen
    color: "transparent"
    implicitWidth: 192
    implicitHeight: drawerCol.implicitHeight + 24
    focusable: true

    anchors {
        top: true
        right: true
    }

    margins {
        top: Theme.barHeight + Theme.barMargin + Theme.popupGap
        right: Theme.barMargin + 40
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

        focus: trayWindow.visible
        Keys.onEscapePressed: Services.trayDrawerOpen = false

        ColumnLayout {
            id: drawerCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            // Compact Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    textFormat: Text.PlainText
                    text: "Tray (" + trayWindow.trayCount + ")"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 20
                    implicitHeight: 20
                    radius: 5
                    color: closeMouse.containsMouse ? Theme.hoverBackground : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.trayDrawerOpen = false
                    }
                }
            }

            // Empty state
            Text {
                visible: trayWindow.trayCount === 0
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                textFormat: Text.PlainText
                text: "No tray apps"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            // Compact 4-column grid of 16x16 tray icons
            GridLayout {
                visible: trayWindow.trayCount > 0
                Layout.alignment: Qt.AlignHCenter
                columns: 4
                rowSpacing: 6
                columnSpacing: 6

                Repeater {
                    model: SystemTray.items

                    delegate: Rectangle {
                        id: tileItem
                        required property var modelData

                        implicitWidth: 34
                        implicitHeight: 34
                        radius: Theme.radiusSmall
                        color: tileMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                        border.width: 1
                        border.color: tileMouse.containsMouse ? Theme.primary : "transparent"

                        Image {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: tileItem.modelData ? tileItem.modelData.icon : ""
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }

                        QsMenuAnchor {
                            id: tileMenu
                            menu: tileItem.modelData ? tileItem.modelData.menu : null
                            anchor.item: tileItem
                            anchor.edges: Edges.Bottom
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onEntered: {
                                const it = tileItem.modelData
                                trayWindow.hoveredLabel = it ? (it.tooltipTitle || it.title || it.id || "App") : ""
                            }
                            onExited: trayWindow.hoveredLabel = ""
                            onClicked: mouse => {
                                const it = tileItem.modelData
                                if (!it)
                                    return
                                if (mouse.button === Qt.RightButton) {
                                    if (it.hasMenu)
                                        tileMenu.open()
                                    else
                                        it.secondaryActivate()
                                } else if (mouse.button === Qt.MiddleButton) {
                                    it.secondaryActivate()
                                } else {
                                    if (it.onlyMenu && it.hasMenu) {
                                        tileMenu.open()
                                    } else {
                                        it.activate()
                                        Services.trayDrawerOpen = false
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Single-line footer showing hovered app name or menu hint
            Text {
                visible: trayWindow.trayCount > 0
                Layout.fillWidth: true
                maximumLineCount: 1
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: trayWindow.hoveredLabel.length > 0 ? trayWindow.hoveredLabel : "Right-click for menu"
                color: trayWindow.hoveredLabel.length > 0 ? Theme.textPrimary : Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
    }
    }
}
