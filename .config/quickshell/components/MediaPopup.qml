import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import ".."

PanelWindow {
    id: mediaWindow

    required property var modelData
    screen: modelData

    visible: Services.mediaPopupOpen
    color: "transparent"
    implicitWidth: 380
    implicitHeight: mediaCol.implicitHeight + 28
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

    readonly property var playersList: Mpris.players.values ? Mpris.players.values : []
    readonly property var player: Services.activePlayer
    property real displayPos: player ? player.position : 0

    onVisibleChanged: {
        if (visible && player)
            displayPos = player.position
    }

    onPlayerChanged: {
        displayPos = player ? player.position : 0
    }

    Timer {
        interval: 500
        repeat: true
        running: mediaWindow.visible && mediaWindow.player !== null && mediaWindow.player.isPlaying
        onTriggered: {
            if (!seekSlider.pressed && mediaWindow.player)
                mediaWindow.displayPos = mediaWindow.player.position
        }
    }

    function fmtTime(secs) {
        if (!secs || secs < 0 || !isFinite(secs))
            return "0:00"
        const s = Math.floor(secs)
        const m = Math.floor(s / 60)
        const rem = s % 60
        return m + ":" + (rem < 10 ? "0" : "") + rem
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: mediaWindow.visible
        Keys.onEscapePressed: Services.mediaPopupOpen = false

        ColumnLayout {
            id: mediaCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            // Header + Close
            RowLayout {
                Layout.fillWidth: true

                Text {
                    textFormat: Text.PlainText
                    text: "󰎈  Media Player"
                    color: Theme.accentPurple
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
                        onClicked: Services.mediaPopupOpen = false
                    }
                }
            }

            // Player Switcher Tabs (shown when 1+ players exist)
            Flow {
                visible: mediaWindow.playersList.length > 0
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: mediaWindow.playersList

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool selected: mediaWindow.player && modelData && mediaWindow.player.dbusName === modelData.dbusName

                        implicitWidth: tabRow.implicitWidth + 16
                        implicitHeight: 26
                        radius: Theme.radiusSmall
                        color: selected ? Theme.primary : (tabMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground)

                        RowLayout {
                            id: tabRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                textFormat: Text.PlainText
                                text: modelData.isPlaying ? "󰐊" : "󰏤"
                                color: selected ? Theme.textOnPrimary : (modelData.isPlaying ? Theme.accentGreen : Theme.muted)
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }

                            Text {
                                textFormat: Text.PlainText
                                text: modelData.identity || modelData.desktopEntry || "Player"
                                color: selected ? Theme.textOnPrimary : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: selected
                            }
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.selectMediaPlayer(modelData)
                        }
                    }
                }
            }

            // Empty state
            Text {
                visible: mediaWindow.player === null
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 12
                Layout.bottomMargin: 12
                textFormat: Text.PlainText
                text: "No active media players"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            // Track Info Card
            Rectangle {
                visible: mediaWindow.player !== null
                Layout.fillWidth: true
                implicitHeight: 96
                radius: Theme.radiusSmall
                color: Theme.cardBackground

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 12

                    Rectangle {
                        implicitWidth: 74
                        implicitHeight: 74
                        radius: 8
                        clip: true
                        color: Theme.surfaceContainerHighest

                        Image {
                            anchors.fill: parent
                            source: mediaWindow.player ? mediaWindow.player.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: source.toString().length > 0
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !mediaWindow.player || !mediaWindow.player.trackArtUrl
                            text: "󰎈"
                            color: Theme.accentPurple
                            font.family: Theme.fontFamily
                            font.pixelSize: 26
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: mediaWindow.player ? (mediaWindow.player.trackTitle || "Unknown Track") : ""
                            elide: Text.ElideRight
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: mediaWindow.player ? (mediaWindow.player.trackArtist || "Unknown Artist") : ""
                            elide: Text.ElideRight
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        Text {
                            visible: text.length > 0
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: mediaWindow.player ? (mediaWindow.player.trackAlbum || "") : ""
                            elide: Text.ElideRight
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }
            }

            // Seek Slider & Timestamps
            ColumnLayout {
                visible: mediaWindow.player !== null
                Layout.fillWidth: true
                spacing: 2

                Slider {
                    id: seekSlider
                    Layout.fillWidth: true
                    enabled: mediaWindow.player !== null && mediaWindow.player.canSeek && mediaWindow.player.length > 0
                    from: 0
                    to: (mediaWindow.player && mediaWindow.player.length > 0) ? mediaWindow.player.length : 1
                    value: pressed ? value : Math.min(to, Math.max(0, mediaWindow.displayPos))
                    onMoved: {
                        if (mediaWindow.player && mediaWindow.player.canSeek) {
                            mediaWindow.player.position = value
                            mediaWindow.displayPos = value
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        textFormat: Text.PlainText
                        text: mediaWindow.fmtTime(seekSlider.pressed ? seekSlider.value : mediaWindow.displayPos)
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        textFormat: Text.PlainText
                        text: mediaWindow.player ? mediaWindow.fmtTime(mediaWindow.player.length) : "0:00"
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }
            }

            // Playback Controls
            RowLayout {
                visible: mediaWindow.player !== null
                Layout.alignment: Qt.AlignHCenter
                spacing: 14

                Rectangle {
                    implicitWidth: 36
                    implicitHeight: 32
                    radius: Theme.radiusSmall
                    color: prevBtnMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text { anchors.centerIn: parent; text: "󰒮"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 16 }
                    MouseArea {
                        id: prevBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (mediaWindow.player) mediaWindow.player.previous()
                    }
                }

                Rectangle {
                    implicitWidth: 48
                    implicitHeight: 36
                    radius: Theme.radiusSmall
                    color: Theme.primary
                    Text {
                        anchors.centerIn: parent
                        text: (mediaWindow.player && mediaWindow.player.isPlaying) ? "󰏤" : "󰐊"
                        color: Theme.textOnPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 18
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (mediaWindow.player) mediaWindow.player.togglePlaying()
                    }
                }

                Rectangle {
                    implicitWidth: 36
                    implicitHeight: 32
                    radius: Theme.radiusSmall
                    color: nextBtnMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text { anchors.centerIn: parent; text: "󰒭"; color: Theme.textPrimary; font.family: Theme.fontFamily; font.pixelSize: 16 }
                    MouseArea {
                        id: nextBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (mediaWindow.player) mediaWindow.player.next()
                    }
                }
            }
        }
    }
}
