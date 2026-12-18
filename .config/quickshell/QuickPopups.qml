import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: qpWin
    screen: StateStore.activeScreen ? StateStore.activeScreen : Quickshell.screens[0]
    visible: StateStore.activeQuickPopup !== "" || qpWin.closingAnim
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: StateStore.activeQuickPopup !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    property bool closingAnim: false
    Timer { id: hideTimer; interval: 290; onTriggered: qpWin.closingAnim = false }
    Connections {
        target: StateStore
        function onActiveQuickPopupChanged() {
            if (StateStore.activeQuickPopup === "") {
                qpWin.closingAnim = true
                hideTimer.restart()
            } else {
                qpWin.closingAnim = false
                hideTimer.stop()
                qpWin.lastPopup = StateStore.activeQuickPopup
                if (qpWin.lastPopup === "wifi" || qpWin.lastPopup === "bt") { netProc.running = false; qpWin.scanning = true; netProc.running = true }
            }
        }
    }

    property string lastPopup: "audio"
    property var wifiList: []
    property var btList: []
    property bool scanning: false
    Process {
        id: netProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "net"]
        stdout: StdioCollector { onStreamFinished: { qpWin.scanning = false; try { const d = JSON.parse(text.trim()); qpWin.wifiList = d.wifi; qpWin.btList = d.bt } catch (e) {} } }
    }

    MouseArea { anchors.fill: parent; enabled: StateStore.activeQuickPopup !== ""; onClicked: { qpWin.closingAnim = true; hideTimer.restart(); StateStore.activeQuickPopup = "" } }

    property bool audioMixerOpen: false
    ListModel { id: appAudioModel }
    Process {
        id: appAudioProc
                command: ["python3", "/home/infinityx/.config/quickshell/app_audio.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                appAudioModel.clear()
                var lines = text.split("
")
                for (var i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue
                    var parts = lines[i].split("	")
                    if (parts.length >= 3) appAudioModel.append({ "sinkId": parts[0], "appName": parts[1], "vol": parseInt(parts[2]) || 100 })
                }
            }
        }
    }
    Timer { interval: 1800; running: StateStore.activeQuickPopup === "audio" && qpWin.audioMixerOpen; repeat: true; onTriggered: appAudioProc.running = true }

    // === 1. M3 ОКНО ЗВУКА ===
    Rectangle {
        id: audioCard
        width: 310; height: qpWin.audioMixerOpen ? Math.min(390, 215 + Math.max(1, appAudioModel.count) * 48) : 175; clip: true; Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } } radius: StateStore.cardRadius; Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        anchors.top: parent.top; anchors.topMargin: 6
        anchors.right: parent.right; anchors.rightMargin: 18
        color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive
        visible: opacity > 0.01
        opacity: StateStore.activeQuickPopup === "audio" ? 1.0 : 0.0
        scale: StateStore.activeQuickPopup === "audio" ? 1.0 : 0.90
        transformOrigin: Item.TopRight
        Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 16; spacing: 12
            RowLayout {
                Text { text: StateStore.tr("Звук PipeWire", "PipeWire Audio"); color: "#f3e5e8"; font.pixelSize: 15; font.bold: true }
                Item { Layout.fillWidth: true }
                Text { text: StateStore.volText; color: StateStore.isMuted ? "#a1a1aa" : StateStore.accent; Behavior on color { ColorAnimation { duration: 180 } } font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true }
                Rectangle {
                    width: 26; height: 26; radius: 13
                    color: qpWin.audioMixerOpen ? StateStore.accent : (mixArrMa.containsMouse ? Qt.lighter(StateStore.pillActive, 1.2) : StateStore.pillActive)
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text {
                        anchors.centerIn: parent; text: ""
                        color: qpWin.audioMixerOpen ? "#141113" : "#f3e5e8"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                        rotation: qpWin.audioMixerOpen ? 90 : 0
                        Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                    }
                    MouseArea {
                        id: mixArrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            qpWin.audioMixerOpen = !qpWin.audioMixerOpen
                            if (qpWin.audioMixerOpen) { appAudioProc.running = false; appAudioProc.running = true }
                        }
                    }
                }
            }
            // Кастомный M3-слайдер громкости
            Rectangle {
                Layout.fillWidth: true; height: 34; radius: 17; color: StateStore.surfaceHigh; clip: true
                Rectangle {
                    height: parent.height; radius: 17; color: StateStore.isMuted ? Qt.rgba(0.5, 0.5, 0.55, 0.22) : StateStore.accent; Behavior on color { ColorAnimation { duration: 200 } }
                    width: StateStore.isMuted ? 0 : Math.max(24, parent.width * Math.min(1.0, StateStore.volInt / 100.0))
                    Behavior on width { NumberAnimation { duration: 550; easing.type: Easing.OutQuart } }
                }
                Text { anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: StateStore.isMuted ? "\uf6a9" : "\uf028"; color: StateStore.fgOnAccent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    function setVol(mx) {
                        const pct = Math.max(0, Math.min(100, Math.round((mx / width) * 100)))
                        StateStore.setVolume(pct)
                        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (pct / 100.0).toFixed(2)])
                    }
                    onClicked: mouse => setVol(mouse.x)
                    onPositionChanged: mouse => { if (pressed) setVol(mouse.x) }
                    onWheel: wheel => {
                        const next = Math.max(0, Math.min(100, StateStore.volInt + (wheel.angleDelta.y > 0 ? 5 : -5)))
                        StateStore.setVolume(pct)
                        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (next / 100.0).toFixed(2)])
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Rectangle {
                    Layout.fillWidth: true; height: 36; radius: 14; color: StateStore.isMuted ? StateStore.accent : StateStore.surfaceHigh
                    Text { anchors.centerIn: parent; text: StateStore.isMuted ? StateStore.tr("Вкл. звук", "Unmute") : StateStore.tr("Без звука", "Mute"); color: StateStore.isMuted ? StateStore.fgOnAccent : "#f3e5e8"; font.pixelSize: 12; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); StateStore.refreshSys() } }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 36; radius: 14; color: StateStore.pillActive
                    Text { anchors.centerIn: parent; text: StateStore.tr("Микшер", "Mixer"); color: StateStore.fgPillActive; font.pixelSize: 12; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { StateStore.activeQuickPopup = ""; Quickshell.execDetached(["pavucontrol"]) } }
                }
            }
            ColumnLayout {
                visible: qpWin.audioMixerOpen; Layout.fillWidth: true; spacing: 6
                Rectangle { Layout.fillWidth: true; height: 1; color: StateStore.pillActive }
                Text {
                    visible: appAudioModel.count === 0; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; padding: 8
                    text: StateStore.tr("Нет активных аудиопотоков", "No active audio streams"); color: "#a1a1aa"; font.pixelSize: 11
                }
                ListView {
                    visible: appAudioModel.count > 0; Layout.fillWidth: true; implicitHeight: Math.min(165, appAudioModel.count * 46); clip: true; spacing: 6
                    model: appAudioModel
                    delegate: Rectangle {
                        required property var modelData; required property int index
                        width: parent ? parent.width : 270; height: 40; radius: 12; color: StateStore.surfaceHigh
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                            Text { text: modelData.appName; color: "#f3e5e8"; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight; Layout.preferredWidth: 92 }
                            Item {
                                Layout.fillWidth: true; height: 24
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; radius: 4; color: StateStore.pillActive }
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(8, parent.width * (modelData.vol / 100.0)); height: 8; radius: 4; color: StateStore.accent; Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    function setAppVol(mx) {
                                        var pct = Math.max(0, Math.min(100, Math.round((mx / width) * 100)))
                                        appAudioModel.setProperty(index, "vol", pct)
                                        Quickshell.execDetached(["pactl", "set-sink-input-volume", modelData.sinkId, pct + "%"])
                                    }
                                    onPressed: mouse => setAppVol(mouse.x)
                                    onPositionChanged: mouse => { if (pressed) setAppVol(mouse.x) }
                                    onWheel: wheel => {
                                        var next = Math.max(0, Math.min(100, modelData.vol + (wheel.angleDelta.y > 0 ? 5 : -5)))
                                        appAudioModel.setProperty(index, "vol", next)
                                        Quickshell.execDetached(["pactl", "set-sink-input-volume", modelData.sinkId, next + "%"])
                                    }
                                }
                            }
                            Text { text: modelData.vol + "%"; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight }
                        }
                    }
                }
            }
        }
    }

    // === 2. M3 ОКНО WI-FI ===
    Rectangle {
        width: 320; height: 310; radius: StateStore.cardRadius; Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        anchors.top: parent.top; anchors.topMargin: 6
        anchors.right: parent.right; anchors.rightMargin: 18
        color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive
        visible: opacity > 0.01
        opacity: StateStore.activeQuickPopup === "wifi" ? 1.0 : 0.0
        scale: StateStore.activeQuickPopup === "wifi" ? 1.0 : 0.90
        transformOrigin: Item.TopRight
        Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 16; spacing: 10
            RowLayout {
                Text { text: "\uf1eb  Wi-Fi"; color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 32; height: 32; radius: 16; color: StateStore.surfaceHigh
                    Text { anchors.centerIn: parent; text: ""; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; RotationAnimation on rotation { from: 0; to: 360; duration: 750; loops: Animation.Infinite; running: qpWin.scanning } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { qpWin.scanning = true; netProc.running = false; netProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "net", "--rescan"]; netProc.running = true } }
                }
            }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6; clip: true
                model: qpWin.wifiList
                Text { anchors.centerIn: parent; visible: qpWin.wifiList.length === 0; text: qpWin.scanning ? StateStore.tr("Поиск сетей...", "Scanning...") : StateStore.tr("Нет доступных сетей Wi-Fi", "No Wi-Fi networks"); color: "#bfa9ae"; font.pixelSize: 12 }
                delegate: Rectangle {
                    width: ListView.view.width; height: 42; radius: 14
                    color: modelData.active ? StateStore.pillActive : StateStore.surfaceHigh
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        Text { text: modelData.ssid; color: "#f3e5e8"; font.pixelSize: 12; font.bold: modelData.active; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { text: modelData.sig + "%"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", modelData.ssid]) }
                }
            }
        }
    }

    // === 3. M3 ОКНО BLUETOOTH ===
    Rectangle {
        width: 310; height: 290; radius: StateStore.cardRadius; Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        anchors.top: parent.top; anchors.topMargin: 6
        anchors.right: parent.right; anchors.rightMargin: 18
        color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive
        visible: opacity > 0.01
        opacity: StateStore.activeQuickPopup === "bt" ? 1.0 : 0.0
        scale: StateStore.activeQuickPopup === "bt" ? 1.0 : 0.90
        transformOrigin: Item.TopRight
        Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 16; spacing: 10
            RowLayout {
                Text { text: "\uf294  Bluetooth"; color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 32; height: 32; radius: 16; color: StateStore.surfaceHigh
                    Text { anchors.centerIn: parent; text: ""; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; RotationAnimation on rotation { from: 0; to: 360; duration: 750; loops: Animation.Infinite; running: qpWin.scanning } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { qpWin.scanning = true; netProc.running = false; netProc.command = ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "net", "--rescan"]; netProc.running = true } }
                }
            }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6; clip: true
                model: qpWin.btList
                Text { anchors.centerIn: parent; visible: qpWin.btList.length === 0; text: qpWin.scanning ? StateStore.tr("Поиск устройств...", "Scanning...") : StateStore.tr("Нет устройств Bluetooth", "No Bluetooth devices"); color: "#bfa9ae"; font.pixelSize: 12 }
                delegate: Rectangle {
                    width: ListView.view.width; height: 42; radius: 14; color: StateStore.surfaceHigh
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        Text { text: modelData.name; color: "#f3e5e8"; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { text: StateStore.tr("Подкл.", "Conn"); color: StateStore.accent; font.pixelSize: 11; font.bold: true }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["bluetoothctl", "connect", modelData.mac]) }
                }
            }
        }
    }
}
