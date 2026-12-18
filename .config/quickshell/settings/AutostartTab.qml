import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: asRoot
    required property var win
    spacing: 12
    property var items: []

    Process {
        id: asLoad; running: true
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "read"]
        stdout: StdioCollector { onStreamFinished: { try { asRoot.items = JSON.parse(text.trim()).autostart } catch (e) {} } }
    }

    Rectangle {
        Layout.fillWidth: true; height: 54; radius: 18; color: win.surfaceCard
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 8; spacing: 10
            TextInput {
                id: newCmd; Layout.fillWidth: true; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; clip: true
                Text { text: StateStore.tr("Добавить команду (например: waybar или telegram-desktop)...", "Add startup command..."); color: win.fgMuted; visible: !parent.text; font.pixelSize: 12 }
            }
            Rectangle {
                width: 110; height: 38; radius: 14; color: win.accent
                Text { anchors.centerIn: parent; text: StateStore.tr("Добавить", "Add"); color: win.fgOnAccent; font.pixelSize: 12; font.bold: true }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: if (newCmd.text.trim()) {
                        Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "add_start", newCmd.text.trim()])
                        newCmd.text = ""; asLoad.running = false; asLoad.running = true
                    }
                }
            }
        }
    }

    Repeater {
        model: asRoot.items
        Rectangle {
            Layout.fillWidth: true; height: 52; radius: 16; color: win.surfaceCard
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; spacing: 12
                Text { text: "\uf135"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 }
                Text { Layout.fillWidth: true; text: modelData; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; elide: Text.ElideRight }
                Rectangle {
                    width: 32; height: 32; radius: 10; color: win.surfaceHigh
                    Text { anchors.centerIn: parent; text: "\uf1f8"; color: "#ffb4ab"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "del_start", modelData])
                            asLoad.running = false; asLoad.running = true
                        }
                    }
                }
            }
        }
    }
}
