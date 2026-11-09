/**
 * Nordic Glass SDDM Theme (Matched to Hyprlock, Waybar & Rofi Matugen Palette)
 */
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import "components"

Rectangle {
    id: container
    width: 1920
    height: 1080
    color: config.backgroundColor ? config.backgroundColor : "#0e1415"

    property int userIndex: 0
    property int sessionIndex: 0
    property bool isLoggingIn: false
    property bool isError: false

    // Matugen Palette Properties (loaded from theme.conf)
    readonly property color accentColor: config.accentColor ? config.accentColor : "#80d4d8"
    readonly property color onAccentColor: config.onAccentColor ? config.onAccentColor : "#003739"
    readonly property color surfaceColor: config.surfaceColor ? config.surfaceColor : "#1a2121"
    readonly property color surfaceHighColor: config.surfaceHighColor ? config.surfaceHighColor : "#252b2b"
    readonly property color textColor: config.textColor ? config.textColor : "#dde4e4"
    readonly property color subtextColor: config.subtextColor ? config.subtextColor : "#bec8c9"
    readonly property color outlineColor: config.outlineColor ? config.outlineColor : "#899393"
    readonly property color errorColor: config.errorColor ? config.errorColor : "#ff5f57"
    readonly property string mainFont: config.fontFamily ? config.fontFamily : "JetBrainsMono Nerd Font"

    property string currentTimeStr: Qt.formatTime(new Date(), "HH:mm")
    property string currentDateStr: formatUkDate(new Date())

    function formatUkDate(d) {
        var days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        var months = ["January", "February", "March", "April", "May", "June",
                      "July", "August", "September", "October", "November", "December"];
        var dayNum = d.getDate();
        var suffix = "th";
        if (dayNum < 4 || dayNum > 20) {
            if (dayNum % 10 === 1) suffix = "st";
            else if (dayNum % 10 === 2) suffix = "nd";
            else if (dayNum % 10 === 3) suffix = "rd";
        }
        var paddedDay = (dayNum < 10 ? "0" : "") + dayNum + suffix;
        return days[d.getDay()] + ", " + paddedDay + " of " + months[d.getMonth()] + " " + d.getFullYear();
    }

    function cleanName(name) {
        if (!name) return "";
        var s = name.toString();
        if (s.endsWith("/")) s = s.substring(0, s.length - 1);
        if (s.indexOf("/") !== -1) s = s.substring(s.lastIndexOf("/") + 1);
        if (s.indexOf(".desktop") !== -1) s = s.substring(0, s.indexOf(".desktop"));
        s = s.replace(/[-_]/g, " ");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    function currentUserName() {
        if (typeof userModel !== "undefined" && userModel.count > 0) {
            var idx = Math.max(0, Math.min(container.userIndex, userModel.count - 1));
            var mIdx = userModel.index(idx, 0);
            var edit = userModel.data(mIdx, Qt.EditRole);
            var nr = userModel.data(mIdx, Qt.UserRole + 1);
            var disp = userModel.data(mIdx, Qt.DisplayRole);
            var u = edit ? edit.toString() : (nr ? nr.toString() : (disp ? disp.toString() : ""));
            if (u) return u;
        }
        return sddm.lastUser ? sddm.lastUser : "pda";
    }

    function doLogin() {
        if (isLoggingIn) return;
        var user = currentUserName();
        if (!user) return;

        container.isLoggingIn = true;
        container.isError = false;
        var pass = passwordField.text;
        var sess = container.sessionIndex;
        if (typeof sessionModel !== "undefined") {
            if (sess < 0 || sess >= sessionModel.count) sess = 0;
        } else {
            sess = 0;
        }

        sddm.login(user.trim(), pass, sess);
        loginTimeout.start();
    }

    Component.onCompleted: {
        if (typeof userModel !== "undefined" && userModel.lastIndex >= 0) userIndex = userModel.lastIndex;
        if (typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0) sessionIndex = sessionModel.lastIndex;
        passwordField.forceActiveFocus();
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date();
            container.currentTimeStr = Qt.formatTime(now, "HH:mm");
            container.currentDateStr = container.formatUkDate(now);
        }
    }

    Timer {
        id: loginTimeout
        interval: 5000
        onTriggered: container.isLoggingIn = false
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            container.isLoggingIn = false;
            loginTimeout.stop();
            container.isError = true;
            shakeAnimation.start();
            passwordField.text = "";
            passwordField.forceActiveFocus();
        }
        function onLoginSucceeded() {
            loginTimeout.stop();
        }
    }

    // -------------------------------------------------------------------------
    // Wallpaper Background (Pre-blurred + Subtle Atmospheric Scrim)
    // -------------------------------------------------------------------------
    Image {
        id: rawWallpaper
        source: config.rawBackground ? config.rawBackground : "assets/background.jpg"
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        visible: blurredWallpaper.status !== Image.Ready
    }

    MultiEffect {
        anchors.fill: rawWallpaper
        source: rawWallpaper
        visible: blurredWallpaper.status !== Image.Ready
        blurEnabled: true
        blur: 0.85
        blurMax: 48
        autoPaddingEnabled: false
    }

    Image {
        id: blurredWallpaper
        source: config.background ? config.background : "assets/blurred_wallpaper.png"
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
    }

    // Dark atmospheric tint matching hyprlock brightness = 0.65
    Rectangle {
        anchors.fill: parent
        color: "#090f10"
        opacity: 0.38
    }

    // -------------------------------------------------------------------------
    // Central Clock & Date (Twin Layout with hyprlock.conf)
    // -------------------------------------------------------------------------
    Text {
        id: clockLabel
        text: container.currentTimeStr
        color: "#f2f7f7"
        font.family: container.mainFont
        font.pixelSize: 96
        font.weight: Font.Bold
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -180
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#aa000000"
            shadowBlur: 0.6
            shadowVerticalOffset: 3
        }
    }

    Text {
        id: dateLabel
        text: container.currentDateStr
        color: container.accentColor
        font.family: container.mainFont
        font.pixelSize: 20
        font.weight: Font.Medium
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -95
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#99000000"
            shadowBlur: 0.4
            shadowVerticalOffset: 2
        }
    }

    // -------------------------------------------------------------------------
    // User Avatar & Pill Password Field (Matches hyprlock.conf 320x50 Pill)
    // -------------------------------------------------------------------------
    Item {
        id: authCluster
        width: 340
        height: 150
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 20

        // Compact User Chip (Avatar + Username)
        Rectangle {
            id: userChip
            height: 36
            width: userChipRow.implicitWidth + 20
            radius: 18
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            color: userMouse.containsMouse ? Qt.rgba(0.14, 0.17, 0.17, 0.85) : Qt.rgba(0.055, 0.078, 0.082, 0.68)
            border.width: 1
            border.color: userMouse.containsMouse ? Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.50) : Qt.rgba(1, 1, 1, 0.12)

            RowLayout {
                id: userChipRow
                anchors.centerIn: parent
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: 11
                    color: Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.22)
                    border.width: 1
                    border.color: container.accentColor

                    Text {
                        anchors.centerIn: parent
                        text: "󰀄"
                        color: container.accentColor
                        font.family: container.mainFont
                        font.pixelSize: 12
                    }
                }

                Text {
                    text: container.currentUserName() + ((typeof userModel !== "undefined" && userModel.count > 1) ? " ▾" : "")
                    color: container.textColor
                    font.family: container.mainFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
            }

            MouseArea {
                id: userMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: typeof userModel !== "undefined" && userModel.count > 1
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: userPopup.open()
            }
        }

        // Sleek Pill Input Field (320x50, matching hyprlock.conf)
        Rectangle {
            id: passwordPill
            width: 320
            height: 50
            radius: 25
            x: (parent.width - width) / 2
            y: 50
            color: Qt.rgba(0.055, 0.078, 0.082, 0.82)
            border.width: 2
            border.color: container.isError
                ? container.errorColor
                : (passwordField.activeFocus
                    ? container.accentColor
                    : Qt.rgba(1, 1, 1, 0.22))

            Behavior on border.color { ColorAnimation { duration: 180 } }

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#88000000"
                shadowBlur: 0.5
                shadowVerticalOffset: 3
            }

            SequentialAnimation {
                id: shakeAnimation
                loops: 2
                PropertyAnimation { target: passwordPill; property: "x"; from: 10; to: 0; duration: 45; easing.type: Easing.InOutQuad }
                PropertyAnimation { target: passwordPill; property: "x"; from: 0; to: 20; duration: 45; easing.type: Easing.InOutQuad }
                PropertyAnimation { target: passwordPill; property: "x"; from: 20; to: 10; duration: 45; easing.type: Easing.InOutQuad }
            }

            TextField {
                id: passwordField
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 46
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                echoMode: TextInput.Password
                passwordCharacter: "●"
                color: "#ffffff"
                font.family: container.mainFont
                font.pixelSize: 15
                focus: true
                enabled: !container.isLoggingIn
                selectionColor: container.accentColor
                selectedTextColor: container.onAccentColor

                background: Item {}

                Text {
                    anchors.centerIn: parent
                    visible: passwordField.text.length === 0
                    text: container.isError ? "󰌾  Authentication failed" : "󰌾  Enter password"
                    color: container.isError ? container.errorColor : Qt.rgba(1, 1, 1, 0.42)
                    font.family: container.mainFont
                    font.pixelSize: 13
                    font.italic: container.isError
                }

                onTextChanged: {
                    if (passwordField.text.length > 0 && container.isError) {
                        container.isError = false;
                    }
                }

                onAccepted: container.doLogin()
            }

            // Inline Pill Submit Button
            Rectangle {
                id: submitBtn
                width: 36
                height: 36
                radius: 18
                anchors.right: parent.right
                anchors.rightMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                color: passwordField.text.length > 0
                    ? (submitMouse.containsMouse ? Qt.lighter(container.accentColor, 1.1) : container.accentColor)
                    : Qt.rgba(1, 1, 1, 0.08)

                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text: container.isLoggingIn ? "󰔟" : "→"
                    color: passwordField.text.length > 0 ? container.onAccentColor : Qt.rgba(1, 1, 1, 0.45)
                    font.family: container.mainFont
                    font.pixelSize: 16
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: submitMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: container.doLogin()
                }
            }
        }

        // Caps Lock / Num Lock subtle status hint
        Text {
            anchors.top: passwordPill.bottom
            anchors.topMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            visible: typeof keyboard !== "undefined" && keyboard.capsLock
            text: "󰪛  Caps Lock is on"
            color: container.accentColor
            font.family: container.mainFont
            font.pixelSize: 12
        }
    }

    // -------------------------------------------------------------------------
    // Bottom Glass Bar: Session Selector Pill & Power Controls Pill
    // -------------------------------------------------------------------------
    RowLayout {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14

        // Session Selector Pill
        Rectangle {
            id: sessionPill
            Layout.preferredHeight: 40
            Layout.preferredWidth: sessionRow.implicitWidth + 28
            radius: 20
            color: (sessionMouse.containsMouse || sessionPopup.opened)
                ? Qt.rgba(0.14, 0.17, 0.17, 0.90)
                : Qt.rgba(0.055, 0.078, 0.082, 0.82)
            border.width: 1
            border.color: (sessionMouse.containsMouse || sessionPopup.opened)
                ? container.accentColor
                : Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.30)

            RowLayout {
                id: sessionRow
                anchors.centerIn: parent
                spacing: 8

                Text {
                    text: "󰟀"
                    color: container.accentColor
                    font.family: container.mainFont
                    font.pixelSize: 15
                }

                Text {
                    text: {
                        if (typeof sessionModel !== "undefined" && sessionModel.count > 0) {
                            var idx = Math.max(0, Math.min(container.sessionIndex, sessionModel.count - 1));
                            var mIdx = sessionModel.index(idx, 0);
                            var n = sessionModel.data(mIdx, Qt.UserRole + 4);
                            var f = sessionModel.data(mIdx, Qt.UserRole + 2);
                            var d = sessionModel.data(mIdx, Qt.DisplayRole);
                            var finalName = n ? n.toString() : (f ? f.toString() : (d ? d.toString() : "Hyprland"));
                            return container.cleanName(finalName) + (sessionModel.count > 1 ? " ▾" : "");
                        }
                        return "Hyprland";
                    }
                    color: container.textColor
                    font.family: container.mainFont
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
            }

            MouseArea {
                id: sessionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sessionPopup.open()
            }
        }

        // Power Controls Pill
        PowerBar {
            textColor: container.textColor
            accentColor: container.accentColor
            fontFamily: container.mainFont
        }
    }

    // -------------------------------------------------------------------------
    // Glass Session Selector Popup (Matched to Rofi Glass Aesthetic)
    // -------------------------------------------------------------------------
    Popup {
        id: sessionPopup
        width: 250
        height: (typeof sessionModel !== "undefined") ? Math.min(240, sessionModel.count * 44 + 20) : 100
        x: (parent.width - width) / 2
        y: parent.height - height - 90
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: passwordField.forceActiveFocus()

        background: Rectangle {
            color: Qt.rgba(0.055, 0.078, 0.082, 0.94)
            radius: 16
            border.width: 2
            border.color: container.accentColor
        }

        ListView {
            id: sessionList
            anchors.fill: parent
            anchors.margins: 10
            model: (typeof sessionModel !== "undefined") ? sessionModel : null
            spacing: 4
            clip: true
            currentIndex: container.sessionIndex

            delegate: ItemDelegate {
                width: ListView.view.width
                height: 38
                property bool isCurrent: index === container.sessionIndex

                background: Rectangle {
                    radius: 10
                    color: isCurrent
                        ? Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.18)
                        : (hovered ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                    border.width: 1
                    border.color: isCurrent
                        ? Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.45)
                        : "transparent"
                }

                contentItem: RowLayout {
                    spacing: 10
                    Text {
                        Layout.leftMargin: 10
                        text: "󰟀"
                        color: parent.parent.isCurrent ? container.accentColor : container.subtextColor
                        font.family: container.mainFont
                        font.pixelSize: 14
                    }
                    Text {
                        Layout.fillWidth: true
                        text: {
                            var n_val = sessionModel.data(sessionModel.index(index, 0), Qt.UserRole + 4);
                            var f_val = sessionModel.data(sessionModel.index(index, 0), Qt.UserRole + 2);
                            return container.cleanName(n_val ? n_val : f_val);
                        }
                        color: parent.parent.isCurrent ? container.accentColor : container.textColor
                        font.family: container.mainFont
                        font.pixelSize: 13
                        font.weight: parent.parent.isCurrent ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }
                }

                onClicked: {
                    container.sessionIndex = index;
                    sessionPopup.close();
                }
            }
        }
    }

    // Glass User Selector Popup (if multiple users exist)
    Popup {
        id: userPopup
        width: 240
        height: (typeof userModel !== "undefined") ? Math.min(220, userModel.count * 44 + 20) : 100
        x: (parent.width - width) / 2
        y: (parent.height - height) / 2 - 40
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        onClosed: passwordField.forceActiveFocus()

        background: Rectangle {
            color: Qt.rgba(0.055, 0.078, 0.082, 0.94)
            radius: 16
            border.width: 2
            border.color: container.accentColor
        }

        ListView {
            anchors.fill: parent
            anchors.margins: 10
            model: (typeof userModel !== "undefined") ? userModel : null
            spacing: 4
            clip: true
            currentIndex: container.userIndex

            delegate: ItemDelegate {
                width: ListView.view.width
                height: 38
                property bool isCurrent: index === container.userIndex

                background: Rectangle {
                    radius: 10
                    color: isCurrent
                        ? Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.18)
                        : (hovered ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                    border.width: 1
                    border.color: isCurrent
                        ? Qt.rgba(container.accentColor.r, container.accentColor.g, container.accentColor.b, 0.45)
                        : "transparent"
                }

                contentItem: Text {
                    leftPadding: 12
                    text: {
                        var mIdx = userModel.index(index, 0);
                        var d = userModel.data(mIdx, Qt.DisplayRole);
                        var n_r = userModel.data(mIdx, Qt.UserRole + 1);
                        var e = userModel.data(mIdx, Qt.EditRole);
                        return container.cleanName(d ? d : (n_r ? n_r : e));
                    }
                    color: parent.isCurrent ? container.accentColor : container.textColor
                    font.family: container.mainFont
                    font.pixelSize: 13
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: {
                    container.userIndex = index;
                    userPopup.close();
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: passwordField.forceActiveFocus()
    }
}
