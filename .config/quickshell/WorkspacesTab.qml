import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: wsRoot

    component MonitorRow: Column {
        property string outName: "DP-2"
        property string titleText: "DP-2"
        spacing: 6

        Row {
            spacing: 8
            Text { text: "\uf108"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
            Text { text: titleText; color: "#d4d4d8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
        }

        Row {
            spacing: 10
            Repeater {
                model: 5
                Rectangle {
                    property int idx: index + 1
                    property bool isActive: (StateStore.activeWsByOutput[outName] || 1) === idx
                    property var appList: StateStore.winsByWs[outName + ":" + idx] || []

                    width: 102; height: 82; radius: 13
                    color: isActive ? StateStore.pillActive : (wsHover.containsMouse ? StateStore.pillActive : StateStore.surfaceCard)
                    border.width: isActive ? 2 : 1
                    border.color: isActive ? StateStore.accent : StateStore.pillActive
                    Behavior on color { ColorAnimation { duration: 130 } }

                    // Бейдж с номером стола
                    Rectangle {
                        x: 8; y: 8; width: 22; height: 22; radius: 11
                        color: isActive ? StateStore.accent : StateStore.pillActive
                        Text {
                            anchors.centerIn: parent; text: idx
                            color: isActive ? "#18181b" : "#e4e4e7"
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true
                        }
                    }

                    // Количество окон справа сверху
                    Text {
                        anchors.right: parent.right; anchors.top: parent.top
                        anchors.rightMargin: 9; anchors.topMargin: 11
                        text: appList.length > 0 ? (appList.length + StateStore.tr(" окн.", " win.")) : StateStore.tr("пусто", "empty")
                        color: appList.length > 0 ? StateStore.accent : "#71717a"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                    }

                    // Названия запущенных приложений на этом столе
                    Column {
                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                        anchors.margins: 8; spacing: 2
                        Text {
                            width: parent.width
                            text: appList.length > 0 ? appList.slice(0, 2).join(", ") : "—"
                            color: appList.length > 0 ? "#f4f4f5" : "#52525b"
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: appList.length > 0
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: appList.length > 2
                            text: "+" + (appList.length - 2) + StateStore.tr(" ещё", " more")
                            color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9
                        }
                    }

                    MouseArea {
                        id: wsHover
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["sh", "-c", "niri msg action focus-monitor " + outName + " && niri msg action focus-workspace " + String(idx)])
                        }
                    }
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 14

        MonitorRow {
            outName: "DP-2"
            titleText: "ASUS XG27ACS (DP-2)"
        }

        MonitorRow {
            outName: "HDMI-A-1"
            titleText: "Acer K222HQL (HDMI-A-1)"
        }
    }
}
