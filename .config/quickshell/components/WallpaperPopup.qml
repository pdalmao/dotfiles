import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: wallWindow

    required property var modelData
    screen: modelData

    visible: Services.wallpaperPopupOpen
    color: "transparent"
    implicitWidth: 840
    implicitHeight: 380
    focusable: true

    anchors {
        bottom: true
    }

    margins {
        bottom: 24
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-popup"
    exclusionMode: ExclusionMode.Ignore

    property string searchQuery: ""

    readonly property var filteredWallpapers: {
        const list = Services.wallpaperItems || []
        const q = searchQuery.trim().toLowerCase()
        if (q.length === 0)
            return list
        const out = []
        for (let i = 0; i < list.length; i++) {
            const it = list[i]
            if (!it) continue
            const hay = ((it.name || "") + " " + (it.folder || "")).toLowerCase()
            if (hay.indexOf(q) !== -1)
                out.push(it)
        }
        return out
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: wallWindow.visible
        Keys.onEscapePressed: Services.wallpaperPopupOpen = false

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // Header + Search
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    textFormat: Text.PlainText
                    text: "󰸉  Wallpapers (" + wallWindow.filteredWallpapers.length + ")"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                }

                TextField {
                    id: searchInput
                    Layout.fillWidth: true
                    implicitHeight: 28
                    placeholderText: "Filter by name or subfolder…"
                    placeholderTextColor: Theme.textSecondary
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    text: wallWindow.searchQuery
                    onTextChanged: wallWindow.searchQuery = text
                    background: Rectangle {
                        radius: Theme.radiusSmall
                        color: Theme.cardBackground
                        border.width: 1
                        border.color: searchInput.activeFocus ? Theme.primary : Theme.borderSubtle
                    }
                }

                Rectangle {
                    implicitWidth: randLbl.implicitWidth + 14
                    implicitHeight: 28
                    radius: Theme.radiusSmall
                    color: randMouse.containsMouse ? Theme.primary : Theme.cardBackground
                    Text {
                        id: randLbl
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: " Random"
                        color: randMouse.containsMouse ? Theme.textOnPrimary : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: randMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const items = wallWindow.filteredWallpapers
                            if (items.length > 0) {
                                const pick = items[Math.floor(Math.random() * items.length)]
                                if (pick && pick.path)
                                    Services.applyWallpaper(pick.path)
                            }
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 6
                    color: wRefMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text { anchors.centerIn: parent; text: "↻"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 13 }
                    MouseArea {
                        id: wRefMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.refreshWallpapers()
                    }
                }

                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 6
                    color: wCloseMouse.containsMouse ? Theme.hoverBackground : "transparent"
                    Text { anchors.centerIn: parent; text: "✕"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    MouseArea {
                        id: wCloseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.wallpaperPopupOpen = false
                    }
                }
            }

            // Lazy-loaded Grid (uses 0 RAM when closed)
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: Services.wallpaperPopupOpen

                sourceComponent: Item {
                    anchors.fill: parent

                    Text {
                        anchors.centerIn: parent
                        visible: Services.wallpaperLoading && wallWindow.filteredWallpapers.length === 0
                        textFormat: Text.PlainText
                        text: "Scanning wallpapers…"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !Services.wallpaperLoading && wallWindow.filteredWallpapers.length === 0
                        textFormat: Text.PlainText
                        text: "No matching wallpapers"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    GridView {
                        anchors.fill: parent
                        clip: true
                        cellWidth: Math.floor(width / 4)
                        cellHeight: 142
                        model: wallWindow.filteredWallpapers

                        delegate: Item {
                            required property var modelData
                            readonly property bool isCurrent: Services.wallpaperCurrent === modelData.path
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 4
                                radius: Theme.radiusSmall
                                color: Theme.cardBackground
                                border.width: isCurrent ? 2 : 1
                                border.color: isCurrent ? Theme.primary : (wallTileMouse.containsMouse ? Theme.secondary : Theme.borderSubtle)

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 5
                                    spacing: 4

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: 6
                                        clip: true
                                        color: Theme.surfaceContainerHighest

                                        Image {
                                            anchors.fill: parent
                                            source: modelData.thumb || ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            sourceSize.width: 280
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        textFormat: Text.PlainText
                                        text: modelData.name || ""
                                        elide: Text.ElideMiddle
                                        color: isCurrent ? Theme.primary : Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        font.bold: isCurrent
                                    }
                                }

                                MouseArea {
                                    id: wallTileMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.applyWallpaper(modelData.path)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
