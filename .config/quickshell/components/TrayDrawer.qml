import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import ".."

PanelWindow {
    id: trayWindow

    required property var modelData
    screen: modelData

    readonly property int trayCount: (SystemTray.items && SystemTray.items.values) ? SystemTray.items.values.length : 0

    visible: Services.trayDrawerOpen
    color: "transparent"
    implicitWidth: Math.max(296, drawerCol.implicitWidth + 28)
    implicitHeight: drawerCol.implicitHeight + 28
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
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    textFormat: Text.PlainText
                    text: "Background Apps (" + trayWindow.trayCount + ")"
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
                        onClicked: Services.trayDrawerOpen = false
                    }
                }
            }

            // Empty state
            Text {
                visible: trayWindow.trayCount === 0
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
                Layout.bottomMargin: 12
                textFormat: Text.PlainText
                text: "No background tray apps"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            // 3-column grid of background tray apps
            GridLayout {
                visible: trayWindow.trayCount > 0
                columns: 3
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: SystemTray.items

                    delegate: Rectangle {
                        id: tileItem
                        required property var modelData

                        implicitWidth: 84
                        implicitHeight: 68
                        radius: Theme.radiusSmall
                        color: tileMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                        border.width: tileMouse.containsMouse ? 1 : 0
                        border.color: Theme.primary

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6

                            Item {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 24
                                implicitHeight: 24

                                Image {
                                    anchors.fill: parent
                                    source: tileItem.modelData ? tileItem.modelData.icon : ""
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: tileItem.modelData ? (tileItem.modelData.title || tileItem.modelData.id || "App") : "App"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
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

            // Footer hint
            Text {
                visible: trayWindow.trayCount > 0
                Layout.alignment: Qt.AlignHCenter
                textFormat: Text.PlainText
                text: "Left-click: open • Right-click: menu"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
    }
}
