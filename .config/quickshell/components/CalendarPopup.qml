import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: calWindow

    required property var modelData
    screen: modelData

    visible: Services.calendarPopupOpen
    color: "transparent"
    implicitWidth: 320
    implicitHeight: calCol.implicitHeight + 28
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

    property int monthOffset: 0

    readonly property var today: new Date()
    readonly property var viewedMonthDate: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    readonly property var calendarCells: {
        const year = viewedMonthDate.getFullYear()
        const month = viewedMonthDate.getMonth()
        const firstDay = new Date(year, month, 1)
        // Monday-first grid: Mon=0 .. Sun=6
        const leadingDays = (firstDay.getDay() + 6) % 7
        const startDate = new Date(year, month, 1 - leadingDays)
        const cells = []
        for (let i = 0; i < 42; i++) {
            const d = new Date(startDate.getFullYear(), startDate.getMonth(), startDate.getDate() + i)
            cells.push({
                day: d.getDate(),
                inMonth: d.getMonth() === month,
                isToday: d.getDate() === today.getDate() && d.getMonth() === today.getMonth() && d.getFullYear() === today.getFullYear()
            })
        }
        return cells
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusCard
        color: Theme.panelBackground
        border.width: 1
        border.color: Theme.borderSubtle

        focus: calWindow.visible
        Keys.onEscapePressed: Services.calendarPopupOpen = false

        ColumnLayout {
            id: calCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 10

            // Header with Month Navigation
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 6
                    color: prevMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                    }
                    MouseArea {
                        id: prevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: calWindow.monthOffset -= 1
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.formatDate(calWindow.viewedMonthDate, "MMMM yyyy")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                }

                Rectangle {
                    visible: calWindow.monthOffset !== 0
                    implicitWidth: 46
                    implicitHeight: 24
                    radius: 6
                    color: todayMouse.containsMouse ? Theme.primary : Theme.cardBackground
                    Text {
                        anchors.centerIn: parent
                        text: "Today"
                        color: todayMouse.containsMouse ? Theme.textOnPrimary : Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                    MouseArea {
                        id: todayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: calWindow.monthOffset = 0
                    }
                }

                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 6
                    color: nextMouse.containsMouse ? Theme.hoverBackground : Theme.cardBackground
                    Text {
                        anchors.centerIn: parent
                        text: "›"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                    }
                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: calWindow.monthOffset += 1
                    }
                }
            }

            // Weekday Header (Mon-Sun)
            GridLayout {
                Layout.fillWidth: true
                columns: 7
                rowSpacing: 4
                columnSpacing: 4

                Repeater {
                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                    delegate: Text {
                        required property string modelData
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                    }
                }

                Repeater {
                    model: calWindow.calendarCells
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 30
                        radius: 6
                        color: modelData.isToday ? Theme.primary : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: String(modelData.day)
                            color: {
                                if (modelData.isToday) return Theme.textOnPrimary
                                if (modelData.inMonth) return Theme.textPrimary
                                return Theme.muted
                            }
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: modelData.isToday
                        }
                    }
                }
            }
        }
    }
}
