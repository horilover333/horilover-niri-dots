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
    property int outVol: 50
    property bool outMuted: false
    property int inVol: 50
    property bool inMuted: false
    property var sinks: []

    Process {
        id: stateProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@; wpctl get-volume @DEFAULT_AUDIO_SOURCE@; wpctl status | awk '/Sinks:/,/Sources:/ {if ($0 ~ /[0-9]+\./) print $0}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                if (lines.length >= 1) {
                    var m1 = lines[0].match(/([0-9.]+)/)
                    if (m1) root.outVol = Math.round(parseFloat(m1[1]) * 100)
                    root.outMuted = lines[0].indexOf("MUTED") !== -1
                }
                if (lines.length >= 2) {
                    var m2 = lines[1].match(/([0-9.]+)/)
                    if (m2) root.inVol = Math.round(parseFloat(m2[1]) * 100)
                    root.inMuted = lines[1].indexOf("MUTED") !== -1
                }
                var list = []
                for (var i = 2; i < lines.length; i++) {
                    var clean = lines[i].replace(/[│├─└]/g, "").trim()
                    var isAct = clean.indexOf("*") === 0
                    clean = clean.replace(/^\*\s*/, "")
                    var sm = clean.match(/^(\d+)\.\s*(.+?)(?:\s*\[vol:.*\])?$/)
                    if (sm) list.push({ id: sm[1], name: sm[2], active: isAct })
                }
                root.sinks = list
            }
        }
    }
    Component.onCompleted: stateProc.running = true

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        WlrLayershell.layer: WlrLayer.Top
        color: "transparent"

        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

        Rectangle {
            anchors.top: parent.top; anchors.right: parent.right
            anchors.topMargin: 50; anchors.rightMargin: 12
            width: 310; height: 285; radius: 24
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
                anchors.fill: parent; anchors.margins: 16; spacing: 12

                Text { text: root.tr("  Звук", "  Sound"); color: "#f4a29f"; font.family: "sans-serif"; font.pixelSize: 15; font.bold: true }

                // Слайдер громкости вывода
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 16; color: "#2e292f"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                        Text {
                            text: root.outMuted ? "" : ""
                            color: root.outMuted ? "#9c8d90" : "#f4a29f"
                            font.family: "FiraCode Nerd Font"; font.pixelSize: 16
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); root.outMuted = !root.outMuted } }
                        }
                        Item {
                            Layout.fillWidth: true; height: 24
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 12; radius: 6; color: "#3a343b" }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.min(parent.width, parent.width * (root.outVol / 100)); height: 12; radius: 6; color: root.outMuted ? "#9c8d90" : "#f4a29f" }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                function updateVol(mx) {
                                    var v = Math.max(0, Math.min(100, Math.round((mx / width) * 100)))
                                    root.outVol = v; root.outMuted = false
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (v / 100).toFixed(2)])
                                }
                                onPressed: updateVol(mouse.x)
                                onPositionChanged: if (pressed) updateVol(mouse.x)
                            }
                        }
                        Text { text: root.outVol + "%"; color: "#ede0e2"; font.family: "FiraCode Nerd Font"; font.pixelSize: 12; Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight }
                    }
                }

                // Слайдер микрофона
                Rectangle {
                    Layout.fillWidth: true; height: 48; radius: 16; color: "#2e292f"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                        Text {
                            text: root.inMuted ? "" : ""
                            color: root.inMuted ? "#9c8d90" : "#f4a29f"
                            font.family: "FiraCode Nerd Font"; font.pixelSize: 16
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]); root.inMuted = !root.inMuted } }
                        }
                        Item {
                            Layout.fillWidth: true; height: 24
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 12; radius: 6; color: "#3a343b" }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.min(parent.width, parent.width * (root.inVol / 100)); height: 12; radius: 6; color: root.inMuted ? "#9c8d90" : "#f4a29f" }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                function updateMic(mx) {
                                    var v = Math.max(0, Math.min(100, Math.round((mx / width) * 100)))
                                    root.inVol = v; root.inMuted = false
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", (v / 100).toFixed(2)])
                                }
                                onPressed: updateMic(mouse.x)
                                onPositionChanged: if (pressed) updateMic(mouse.x)
                            }
                        }
                        Text { text: root.inVol + "%"; color: "#ede0e2"; font.family: "FiraCode Nerd Font"; font.pixelSize: 12; Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight }
                    }
                }

                // Список устройств вывода
                ListView {
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                    model: root.sinks
                    delegate: Rectangle {
                        required property var modelData
                        width: parent ? parent.width : 278; height: 40; radius: 13
                        color: modelData.active ? "#5c3f43" : (sa.containsMouse ? "#3a343b" : "#2e292f")
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                            Text { text: modelData.active ? "" : ""; color: modelData.active ? "#f4a29f" : "#9c8d90"; font.family: "FiraCode Nerd Font"; font.pixelSize: 12 }
                            Text { Layout.fillWidth: true; text: modelData.name; color: "#ede0e2"; font.family: "sans-serif"; font.pixelSize: 12; elide: Text.ElideRight }
                        }
                        MouseArea {
                            id: sa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["wpctl", "set-default", modelData.id])
                                stateProc.running = true
                            }
                        }
                    }
                }
            }
        }
    }
}
