import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root
    property string uiLang: "ru"
    function tr(ru, en) { return root.uiLang === "en" ? en : ru }
    Process { id: langProc; command: ["cat", Quickshell.env("HOME") + "/.config/quickshell/ui_lang"]; running: true; stdout: StdioCollector { onStreamFinished: { var v = this.text.trim(); if (v === "en" || v === "ru") root.uiLang = v } } }
    property var wifiList: []
    property string selectedSsid: ""
    property bool scanning: true

    Process {
        id: scanProc
        command: ["sh", "-c", "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan no 2>/dev/null | head -n 10"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                var res = []
                var seen = {}
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split(":")
                    if (p.length >= 4 && p[3] !== "" && !seen[p[3]]) {
                        seen[p[3]] = true
                        res.push({ active: p[0] === "*", signal: p[1], secure: p[2] !== "", ssid: p[3] })
                    }
                }
                root.wifiList = res
                root.scanning = false
            }
        }
    }

    Timer {
        id: rescanTimer
        interval: 1500
        onTriggered: scanProc.running = true
    }

    Component.onCompleted: {
        Quickshell.execDetached(["sh", "-c", "nmcli device wifi rescan 2>/dev/null"])
        rescanTimer.start()
    }

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: root.selectedSsid !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

        Rectangle {
            id: card
            anchors.top: parent.top; anchors.right: parent.right
            anchors.topMargin: 50; anchors.rightMargin: 12
            width: 300; height: 320; radius: 24
            color: "#f723201f"; border.color: "#2effb4ab"; border.width: 1

            property bool openAnim: false
            Component.onCompleted: openAnim = true
            transformOrigin: Item.TopRight
            scale: openAnim ? 1.0 : 0.85
            opacity: openAnim ? 1.0 : 0.0
            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent; anchors.margins: 16; spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "  Wi-Fi"
                        color: "#f4a29f"
                        font.family: "sans-serif"
                        font.pixelSize: 15
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }

                    Rectangle {
                        width: 34; height: 34; radius: 17
                        color: refArea.containsMouse ? "#3a343b" : "#2e292f"
                        border.color: "#2effb4ab"; border.width: 1
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "↻"
                            color: "#f4a29f"
                            font.family: "sans-serif"
                            font.pixelSize: 18
                            font.bold: true
                        }
                        MouseArea {
                            id: refArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.scanning = true
                                root.wifiList = []
                                Quickshell.execDetached(["sh", "-c", "nmcli device wifi rescan 2>/dev/null"])
                                rescanTimer.restart()
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 42; radius: 14; color: "#2e292f"; border.color: "#f4a29f"; border.width: 1
                    visible: root.selectedSsid !== ""
                    TextInput {
                        id: passInput
                        anchors.fill: parent; anchors.margins: 10; color: "#ede0e2"; font.family: "sans-serif"; font.pixelSize: 13
                        echoMode: TextInput.Password; clip: true
                        Keys.onEscapePressed: root.selectedSsid = ""
                        Keys.onReturnPressed: {
                            Quickshell.execDetached(["sh", "-c", "nmcli device wifi connect \x27" + root.selectedSsid + "\x27 password \x27" + passInput.text + "\x27 && notify-send \x27Wi-Fi\x27 \x27Подключено\x27"])
                            Qt.quit()
                        }
                        Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: root.tr("Пароль для ", "Password for ") + root.selectedSsid + "..."; color: "#9c8d90"; font.pixelSize: 12; visible: !passInput.text }
                    }
                }

                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    visible: root.scanning

                    Canvas {
                        id: hSpinner
                        width: 48; height: 48
                        anchors.centerIn: parent
                        property real angle: 0
                        onAngleChanged: requestPaint()

                        RotationAnimation on angle {
                            from: 0; to: 360
                            duration: 1100
                            loops: Animation.Infinite
                            running: root.scanning
                        }

                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            var dots = 12
                            var rOrbit = 16
                            for (var i = 0; i < dots; i++) {
                                var progress = i / dots
                                var a = (angle - i * (300 / dots)) * Math.PI / 180
                                var x = 24 + Math.cos(a) * rOrbit
                                var y = 24 + Math.sin(a) * rOrbit
                                var dotR = 3.2 * (1 - progress * 0.72)
                                ctx.beginPath()
                                ctx.fillStyle = Qt.rgba(1.0, 0.706, 0.671, 1.0 - progress * 0.88)
                                ctx.arc(x, y, dotR, 0, Math.PI * 2)
                                ctx.fill()
                            }
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                    visible: !root.scanning
                    model: root.wifiList
                    delegate: Rectangle {
                        required property var modelData
                        width: parent ? parent.width : 268; height: 44; radius: 14
                        color: modelData.active ? "#5c3f43" : (ma.containsMouse ? "#3a343b" : "#2e292f")
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                            Text { text: modelData.active ? "" : ""; color: modelData.active ? "#f4a29f" : "#9c8d90"; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
                            Text { Layout.fillWidth: true; text: modelData.ssid; color: "#ede0e2"; font.family: "sans-serif"; font.pixelSize: 13; elide: Text.ElideRight }
                            Text { text: modelData.signal + "%"; color: "#9c8d90"; font.family: "FiraCode Nerd Font"; font.pixelSize: 11 }
                        }
                        MouseArea {
                            id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.active) Qt.quit()
                                else {
                                    Quickshell.execDetached(["sh", "-c", "nmcli connection up \x27" + modelData.ssid + "\x27 && notify-send \x27Wi-Fi\x27 \x27Подключено\x27 || true"])
                                    if (modelData.secure) { root.selectedSsid = modelData.ssid; passInput.forceActiveFocus() }
                                    else Qt.quit()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
