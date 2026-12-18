import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: snRoot
    required property var win
    spacing: 12

    property string openPanel: ""
    property bool scanning: false
    property bool wifiOn: false
    property bool btOn: false
    property var wifiList: new Array()
    property var btList: new Array()

    function scanNet(forceRescan) {
        scanning = true
        netProc.running = false
        netProc.command = forceRescan
            ? ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "net", "--rescan"]
            : ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "net"]
        netProc.running = true
    }

    Component.onCompleted: scanNet(false)

    Process {
        id: netProc
        stdout: StdioCollector {
            onStreamFinished: {
                snRoot.scanning = false
                try {
                    const d = JSON.parse(text.trim())
                    snRoot.wifiOn = d.wifi_on; snRoot.btOn = d.bt_on
                    snRoot.wifiList = d.wifi; snRoot.btList = d.bt
                } catch (e) {}
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true; height: 108; radius: 22; color: win.surfaceCard
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 16; spacing: 8
            RowLayout {
                Text { text: "\uf028  " + StateStore.tr("Мастер-громкость PipeWire", "Master PipeWire Volume"); color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true }
                Item { Layout.fillWidth: true }
                Text { text: StateStore.volInt + "%"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true }
            }
            Rectangle {
                Layout.fillWidth: true; height: 36; radius: 18; color: win.surfaceHigh; clip: true
                Rectangle { height: parent.height; radius: 18; color: win.accent; width: Math.max(28, parent.width * Math.min(1.0, StateStore.volInt / 100.0)); Behavior on width { NumberAnimation { duration: 90 } } }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    function setV(mx) { const pct = Math.max(0, Math.min(100, Math.round((mx / width) * 100))); StateStore.volInt = pct; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (pct / 100.0).toFixed(2)]) }
                    onClicked: m => setV(m.x); onPositionChanged: m => { if (pressed) setV(m.x) }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true; spacing: 12
        Repeater {
            model: [
                { id: "wifi", icon: "\uf1eb", title: "Wi-Fi", sub: snRoot.wifiOn ? (snRoot.wifiList.length + StateStore.tr(" сетей", " networks")) : StateStore.tr("Выключен", "Off") },
                { id: "bt",   icon: "\uf294", title: "Bluetooth", sub: snRoot.btOn ? (snRoot.btList.length + StateStore.tr(" устр.", " devices")) : StateStore.tr("Выключен", "Off") },
                { id: "mix",  icon: "\uf1de", title: StateStore.tr("Микшер", "Mixer"), sub: "pavucontrol" }
            ]
            Rectangle {
                readonly property bool isSel: snRoot.openPanel === modelData.id
                Layout.fillWidth: true; height: 102; radius: 22
                color: isSel ? win.pillActive : (cM.containsMouse ? win.surfaceHigh : win.surfaceCard)
                border.width: isSel ? 1.5 : 0; border.color: win.accent
                scale: cM.pressed ? 0.95 : 1.0
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 110 } }
                ColumnLayout {
                    anchors.centerIn: parent; spacing: 5
                    Rectangle { Layout.alignment: Qt.AlignHCenter; width: 38; height: 38; radius: 13; color: isSel ? win.accent : win.surfaceHigh; Text { anchors.centerIn: parent; text: modelData.icon; color: isSel ? win.fgOnAccent : win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18 } }
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.title; color: win.fgMain; font.pixelSize: 13; font.bold: true }
                    Text { Layout.alignment: Qt.AlignHCenter; text: modelData.sub; color: win.fgMuted; font.pixelSize: 10 }
                }
                MouseArea {
                    id: cM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.id === "mix") Quickshell.execDetached(["pavucontrol"])
                        else {
                            snRoot.openPanel = (snRoot.openPanel === modelData.id ? "" : modelData.id)
                            if (snRoot.openPanel !== "") snRoot.scanNet(false)
                        }
                    }
                }
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: snRoot.openPanel !== "" ? (listCol.implicitHeight + 28) : 0
        visible: Layout.preferredHeight > 1
        clip: true
        Behavior on Layout.preferredHeight { NumberAnimation { duration: 310; easing.type: Easing.OutQuint } }

        Rectangle {
            anchors.fill: parent
            radius: 22; color: win.surfaceCard; border.width: 1; border.color: win.pillActive
            opacity: snRoot.openPanel !== "" ? 1.0 : 0.0
            scale: snRoot.openPanel !== "" ? 1.0 : 0.96
            transformOrigin: Item.Top
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

        ColumnLayout {
            id: listCol
            anchors.fill: parent; anchors.margins: 14; spacing: 10

            RowLayout {
                Layout.fillWidth: true; spacing: 10
                Text {
                    text: snRoot.openPanel === "wifi" ? ("\uf1eb  " + StateStore.tr("Доступные сети Wi-Fi", "Available Wi-Fi Networks")) : ("\uf294  " + StateStore.tr("Устройства Bluetooth", "Bluetooth Devices"))
                    color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true
                }
                Item { Layout.fillWidth: true }

                Rectangle {
                    width: 34; height: 34; radius: 17; color: refM.containsMouse ? win.pillActive : win.surfaceHigh
                    Text {
                        anchors.centerIn: parent; text: "\uf021"; color: win.accent
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
                        RotationAnimation on rotation { from: 0; to: 360; duration: 750; loops: Animation.Infinite; running: snRoot.scanning }
                    }
                    MouseArea { id: refM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: snRoot.scanNet(true) }
                }

                Rectangle {
                    width: 48; height: 28; radius: 14
                    readonly property bool pwr: snRoot.openPanel === "wifi" ? snRoot.wifiOn : snRoot.btOn
                    color: pwr ? win.accent : win.surfaceHigh
                    Rectangle { width: 22; height: 22; radius: 11; y: 3; x: parent.pwr ? 23 : 3; color: parent.pwr ? win.fgOnAccent : win.fgMuted; Behavior on x { NumberAnimation { duration: 140 } } }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (snRoot.openPanel === "wifi") Quickshell.execDetached(["nmcli", "radio", "wifi", snRoot.wifiOn ? "off" : "on"])
                            else Quickshell.execDetached(["bluetoothctl", "power", snRoot.btOn ? "off" : "on"])
                            rescanTimer.restart()
                        }
                    }
                }
                Timer { id: rescanTimer; interval: 600; onTriggered: snRoot.scanNet(false) }
            }

            Rectangle {
                Layout.fillWidth: true; height: 64; radius: 16; color: win.surfaceHigh
                visible: (snRoot.openPanel === "wifi" && snRoot.wifiList.length === 0) || (snRoot.openPanel === "bt" && snRoot.btList.length === 0)
                Text {
                    anchors.centerIn: parent
                    text: snRoot.scanning ? StateStore.tr("Поиск устройств...", "Scanning...") : StateStore.tr("Сети или адаптер не найдены • Нажмите \uf021", "No networks or adapter found • Click \uf021")
                    color: win.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12
                }
            }

            Repeater {
                model: snRoot.openPanel === "wifi" ? snRoot.wifiList : new Array()
                Rectangle {
                    Layout.fillWidth: true; height: 46; radius: 14
                    color: modelData.active ? win.pillActive : win.surfaceHigh
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                        Text { text: "\uf1eb"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
                        Text { Layout.fillWidth: true; text: modelData.ssid; color: win.fgMain; font.pixelSize: 13; font.bold: modelData.active; elide: Text.ElideRight }
                        Text { text: modelData.active ? StateStore.tr("Подключено", "Connected") : (modelData.sig + "%"); color: modelData.active ? win.accent : win.fgMuted; font.pixelSize: 11; font.bold: modelData.active }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", modelData.ssid]); rescanTimer.restart() } }
                }
            }

            Repeater {
                model: snRoot.openPanel === "bt" ? snRoot.btList : new Array()
                Rectangle {
                    Layout.fillWidth: true; height: 46; radius: 14
                    color: modelData.conn ? win.pillActive : win.surfaceHigh
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
                        Text { text: "\uf294"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
                        Text { Layout.fillWidth: true; text: modelData.name; color: win.fgMain; font.pixelSize: 13; font.bold: modelData.conn; elide: Text.ElideRight }
                        Text { text: modelData.conn ? StateStore.tr("Подключено", "Connected") : StateStore.tr("Подключить", "Connect"); color: win.accent; font.pixelSize: 11; font.bold: true }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["bluetoothctl", modelData.conn ? "disconnect" : "connect", modelData.mac]); rescanTimer.restart() } }
                }
            }
        }
    }
    }
}
