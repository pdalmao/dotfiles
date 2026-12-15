import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: toastsWindow

    required property var modelData
    screen: modelData

    visible: Services.toastItems.length > 0 && !Services.controlCentreOpen && !Services.powerMenuOpen
    color: "transparent"
    implicitWidth: 370
    implicitHeight: Math.max(1, toastsCol.implicitHeight)

    anchors {
        top: true
        right: true
    }

    margins {
        top: Theme.barHeight + Theme.barMargin + Theme.popupGap
        right: Theme.barMargin
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-toast"
    exclusionMode: ExclusionMode.Ignore

    ColumnLayout {
        id: toastsCol
        width: parent.width
        spacing: 8

        Repeater {
            model: Services.toastItems

            delegate: Rectangle {
                id: toastCard
                required property var modelData
                readonly property var notif: modelData.notif
                readonly property bool isCritical: modelData.critical
                readonly property var visibleActions: {
                    if (!notif || !notif.actions)
                        return []
                    const out = []
                    for (let i = 0; i < notif.actions.length; i++) {
                        const a = notif.actions[i]
                        if (a && a.text && a.text.trim().length > 0)
                            out.push(a)
                    }
                    return out
                }
                readonly property var defaultAction: {
                    if (!notif || !notif.actions)
                        return null
                    for (let i = 0; i < notif.actions.length; i++) {
                        const a = notif.actions[i]
                        if (a && a.identifier === "default")
                            return a
                    }
                    return null
                }

                Layout.fillWidth: true
                implicitHeight: toastInner.implicitHeight + 20
                radius: Theme.radiusCard
                color: isCritical ? Theme.urgentRedBg : Theme.panelBackground
                border.width: 1
                border.color: isCritical ? Theme.accentRed : Theme.borderSubtle

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (toastCard.defaultAction)
                            toastCard.defaultAction.invoke()
                        Services.removeToast(toastCard.modelData.uid)
                    }
                }

                ColumnLayout {
                    id: toastInner
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            Layout.fillWidth: true
                            text: toastCard.notif ? (toastCard.notif.appName || "Notification") : "Notification"
                            elide: Text.ElideRight
                            color: toastCard.isCritical ? Theme.accentRed : Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Rectangle {
                            implicitWidth: 20
                            implicitHeight: 20
                            radius: 5
                            color: closeToastMouse.containsMouse ? Theme.urgentRedBg : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                            }

                            MouseArea {
                                id: closeToastMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (toastCard.notif)
                                        toastCard.notif.dismiss()
                                    Services.removeToast(toastCard.modelData.uid)
                                }
                            }
                        }
                    }

                    Text {
                        visible: text.length > 0
                        Layout.fillWidth: true
                        text: toastCard.notif ? (toastCard.notif.summary || "") : ""
                        wrapMode: Text.WordWrap
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Text {
                        visible: text.length > 0
                        Layout.fillWidth: true
                        text: toastCard.notif ? (toastCard.notif.body || "") : ""
                        wrapMode: Text.WordWrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    RowLayout {
                        visible: toastCard.visibleActions.length > 0
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: toastCard.visibleActions
                            delegate: Rectangle {
                                required property var modelData
                                implicitWidth: toastActText.implicitWidth + 14
                                implicitHeight: 24
                                radius: 6
                                color: toastActMouse.containsMouse ? Theme.primary : Theme.surfaceContainerHighest

                                Text {
                                    id: toastActText
                                    anchors.centerIn: parent
                                    text: modelData.text
                                    color: toastActMouse.containsMouse ? Theme.textOnPrimary : Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }

                                MouseArea {
                                    id: toastActMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        modelData.invoke()
                                        Services.removeToast(toastCard.modelData.uid)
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
