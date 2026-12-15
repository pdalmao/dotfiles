import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: galleryWindow

    required property var modelData
    screen: modelData

    visible: Services.galleryPopupOpen
    color: "transparent"
    implicitWidth: 520
    implicitHeight: 540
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

    property string activeTab: "clips"
    readonly property var currentItems: activeTab === "clips" ? Services.galleryClips : Services.galleryShots

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: galleryWindow.visible
        Keys.onEscapePressed: Services.galleryPopupOpen = false

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    textFormat: Text.PlainText
                    text: "󰄀  Clips & Screenshots"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: openDirLbl.implicitWidth + 12
                    implicitHeight: 24
                    radius: 6
                    color: openDirMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text {
                        id: openDirLbl
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: "Folder"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: openDirMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const dir = galleryWindow.activeTab === "clips"
                                ? "/run/media/pda/HDD/videos/obs"
                                : (Services.home + "/Pictures/screenshots")
                            Services.execDetached(["xdg-open", dir])
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 6
                    color: refMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text { anchors.centerIn: parent; text: "↻"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 13 }
                    MouseArea {
                        id: refMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.refreshGallery()
                    }
                }

                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 6
                    color: gCloseMouse.containsMouse ? Theme.hoverBackground : "transparent"
                    Text { anchors.centerIn: parent; text: "✕"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    MouseArea {
                        id: gCloseMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.galleryPopupOpen = false
                    }
                }
            }

            // Tabs
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: Theme.radiusSmall
                    color: galleryWindow.activeTab === "clips" ? Theme.primary : Theme.cardBackground
                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: "Replay Clips (" + Services.galleryClips.length + ")"
                        color: galleryWindow.activeTab === "clips" ? Theme.textOnPrimary : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: galleryWindow.activeTab === "clips"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: galleryWindow.activeTab = "clips"
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: Theme.radiusSmall
                    color: galleryWindow.activeTab === "shots" ? Theme.primary : Theme.cardBackground
                    Text {
                        anchors.centerIn: parent
                        textFormat: Text.PlainText
                        text: "Screenshots & GIFs (" + Services.galleryShots.length + ")"
                        color: galleryWindow.activeTab === "shots" ? Theme.textOnPrimary : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: galleryWindow.activeTab === "shots"
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: galleryWindow.activeTab = "shots"
                    }
                }
            }

            // Lazy-loaded Thumbnail Grid
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: Services.galleryPopupOpen

                sourceComponent: Item {
                    anchors.fill: parent

                    Text {
                        anchors.centerIn: parent
                        visible: Services.galleryLoading && galleryWindow.currentItems.length === 0
                        textFormat: Text.PlainText
                        text: "Loading thumbnails…"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !Services.galleryLoading && galleryWindow.currentItems.length === 0
                        textFormat: Text.PlainText
                        text: galleryWindow.activeTab === "clips" ? "No replay clips found" : "No screenshots or GIFs found"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    GridView {
                        anchors.fill: parent
                        clip: true
                        cellWidth: Math.floor(width / 2)
                        cellHeight: 176
                        model: galleryWindow.currentItems

                        delegate: Item {
                            required property var modelData
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 4
                                radius: Theme.radiusSmall
                                color: Theme.cardBackground
                                border.width: 1
                                border.color: Theme.borderSubtle

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: 5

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
                                            sourceSize.width: 240
                                        }

                                        Rectangle {
                                            visible: modelData.isGif || modelData.isVideo
                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.margins: 4
                                            implicitWidth: badgeTxt.implicitWidth + 8
                                            implicitHeight: 16
                                            radius: 4
                                            color: Qt.rgba(0, 0, 0, 0.72)
                                            Text {
                                                id: badgeTxt
                                                anchors.centerIn: parent
                                                textFormat: Text.PlainText
                                                text: modelData.isGif ? "GIF" : "MP4"
                                                color: "#ffffff"
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                                font.bold: true
                                            }
                                        }

                                        Rectangle {
                                            anchors.bottom: parent.bottom
                                            anchors.right: parent.right
                                            anchors.margins: 4
                                            implicitWidth: sizeTxt.implicitWidth + 8
                                            implicitHeight: 16
                                            radius: 4
                                            color: Qt.rgba(0, 0, 0, 0.72)
                                            Text {
                                                id: sizeTxt
                                                anchors.centerIn: parent
                                                textFormat: Text.PlainText
                                                text: modelData.size || ""
                                                color: Theme.textPrimary
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 9
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: Services.execDetached(["xdg-open", modelData.path])
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        textFormat: Text.PlainText
                                        text: modelData.name || ""
                                        elide: Text.ElideMiddle
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 22
                                            radius: 5
                                            color: openBtnMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHighest
                                            Text { anchors.centerIn: parent; text: "Open"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                            MouseArea {
                                                id: openBtnMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Services.execDetached(["xdg-open", modelData.path])
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 22
                                            radius: 5
                                            color: copyBtnMouse.containsMouse ? Theme.hoverBackground : Theme.surfaceContainerHighest
                                            Text { anchors.centerIn: parent; text: modelData.isVideo ? "Path" : "Copy"; color: Theme.accentBlue; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                            MouseArea {
                                                id: copyBtnMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Services.copyFileToClipboard(modelData.path, modelData.isVideo)
                                            }
                                        }

                                        Rectangle {
                                            visible: !modelData.isVideo
                                            Layout.fillWidth: true
                                            implicitHeight: 22
                                            radius: 5
                                            color: upBtnMouse.containsMouse ? Theme.primary : Theme.surfaceContainerHighest
                                            Text { anchors.centerIn: parent; text: "Upload"; color: upBtnMouse.containsMouse ? Theme.textOnPrimary : Theme.accentGreen; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                            MouseArea {
                                                id: upBtnMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Services.uploadMediaFile(modelData.path)
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 24
                                            implicitHeight: 22
                                            radius: 5
                                            color: delBtnMouse.containsMouse ? Theme.urgentRedBg : Theme.surfaceContainerHighest
                                            Text { anchors.centerIn: parent; text: "🗑"; color: Theme.accentRed; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                            MouseArea {
                                                id: delBtnMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Services.trashFile(modelData.path)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
