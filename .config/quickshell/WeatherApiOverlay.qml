import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: apiOverlay
    required property var hostCard
    anchors.fill: parent
    z: 999

    readonly property bool shown: hostCard.apiOpen
    Component.onCompleted: loadCfg.running = true
    visible: bgShade.opacity > 0.01

    function applyAndClose() {
        let c = cityIn.text.trim() || "Sterlitamak"
        let k = keyIn.text.trim()
        StateStore.weatherCity = c
        StateStore.weatherApiKey = k
        writeCfg.command = [
            "python3", "-c",
            "import json,os,sys; p1=os.path.expanduser('~/.config/quickshell/weather_api.json'); p2=os.path.expanduser('~/.config/quickshell/weather.json'); d={'city':sys.argv[1],'api_key':sys.argv[2]}; json.dump(d,open(p1,'w'),ensure_ascii=False); d2=json.load(open(p2)) if os.path.exists(p2) else {}; d2.update(d); json.dump(d2,open(p2,'w'),ensure_ascii=False)",
            c, k
        ]
        writeCfg.running = false
        writeCfg.running = true
        hostCard.apiOpen = false
    }

    Process {
        id: writeCfg
        onExited: {
            fetchNow.running = false
            fetchNow.running = true
        }
    }

    Process {
        id: fetchNow
        command: ["python3", "/home/infinityx/.config/quickshell/weather_fetch.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(text.trim())
                    StateStore.weatherTemp = d.temp
                    StateStore.rawWeatherDesc = d.desc; StateStore.refreshWeather()
                    StateStore.weatherIcon = d.icon
                } catch (e) {}
            }
        }
    }

    onShownChanged: {
        if (shown) {
            loadCfg.running = true
            focusTimer.restart()
        } else {
            cityIn.focus = false
            keyIn.focus = false
        }
    }

    Process {
        id: loadCfg
        command: ["python3", "-c", "import json,os; p=os.path.expanduser(\x27~/.config/quickshell/weather.json\x27); print(json.dumps(json.load(open(p))) if os.path.exists(p) else \x27{}\x27)"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let c = JSON.parse(text.trim())
                    cityIn.text = c.city || StateStore.weatherCity || "Sterlitamak"
                    keyIn.text = c.api_key || StateStore.weatherApiKey || ""
                } catch (e) {}
            }
        }
    }

    Timer { id: focusTimer; interval: 80; onTriggered: keyIn.forceActiveFocus() }

    Process {
        id: pasteProc
        command: ["wl-paste", "-n"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (cityIn.activeFocus) cityIn.text = text.trim()
                else { keyIn.text = text.trim(); keyIn.forceActiveFocus() }
            }
        }
    }

    Rectangle {
        id: bgShade
        anchors.fill: parent; radius: 22; color: "#f21b1718"
        opacity: apiOverlay.shown ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            enabled: apiOverlay.shown
            onClicked: hostCard.apiOpen = false
        }
    }
    Rectangle {
        width: 430; height: 282; radius: 24
        anchors.horizontalCenter: parent.horizontalCenter
        y: apiOverlay.shown ? (parent.height - height) / 2 : (parent.height - height) / 2 + 24
        scale: apiOverlay.shown ? 1.0 : 0.91
        opacity: apiOverlay.shown ? 1.0 : 0.0
        transformOrigin: Item.Center
        color: "#282224"; border.width: 1; border.color: "#4a3e41"

        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
        Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; onPressed: mouse => { mouse.accepted = true } }

        Column {
            anchors.fill: parent; anchors.margins: 20; spacing: 12

            Row {
                spacing: 12
                Rectangle {
                    width: 38; height: 38; radius: 19; color: "#3d2f32"
                    Text { anchors.centerIn: parent; text: "\uf0c2"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 1
                    Text { text: StateStore.tr("Погодный API", "Weather API"); color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; font.bold: true }
                    Text { text: "OpenWeatherMap • WeatherAPI • Gismeteo"; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                }
            }

            Column {
                width: parent.width; spacing: 4
                Text { text: StateStore.tr("Город", "City"); color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                Rectangle {
                    width: parent.width; height: 38; radius: 11; color: "#191516"
                    border.width: cityIn.activeFocus ? 2 : 1
                    border.color: cityIn.activeFocus ? StateStore.accent : StateStore.pillActive
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    TextInput {
                        id: cityIn
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f4f4f5"; selectionColor: StateStore.accent; selectedTextColor: "#18181b"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; clip: true
                        KeyNavigation.tab: keyIn
                        Keys.onEscapePressed: hostCard.apiOpen = false
                        Keys.onReturnPressed: apiOverlay.applyAndClose()
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { cityIn.forceActiveFocus(); mouse.accepted = false } }
                }
            }

            Column {
                width: parent.width; spacing: 4
                Text { text: StateStore.tr("API Ключ", "API Key"); color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                Rectangle {
                    width: parent.width; height: 38; radius: 11; color: "#191516"
                    border.width: keyIn.activeFocus ? 2 : 1
                    border.color: keyIn.activeFocus ? StateStore.accent : StateStore.pillActive
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    TextInput {
                        id: keyIn
                        anchors.left: parent.left; anchors.right: pBtn.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                        anchors.leftMargin: 12; anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f4f4f5"; selectionColor: StateStore.accent; selectedTextColor: "#18181b"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; clip: true
                        KeyNavigation.tab: cityIn
                        Keys.onEscapePressed: hostCard.apiOpen = false
                        Keys.onReturnPressed: apiOverlay.applyAndClose()
                    }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        visible: keyIn.text === "" && !keyIn.activeFocus
                        text: "Введите API ключ..."
                        color: "#71717a"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                    }
                    MouseArea {
                        anchors.left: parent.left; anchors.right: pBtn.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                        cursorShape: Qt.IBeamCursor; onPressed: mouse => { keyIn.forceActiveFocus(); mouse.accepted = false }
                    }
                    Rectangle {
                        id: pBtn
                        anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                        width: 74; height: 28; radius: 8
                        color: pArea.containsMouse ? "#46393c" : "#342b2d"
                        scale: pArea.pressed ? 0.94 : 1.0
                        Behavior on color { ColorAnimation { duration: 130 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        Text { anchors.centerIn: parent; text: StateStore.tr("Вставить", "Paste"); color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: true }
                        MouseArea { id: pArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pasteProc.running = true }
                    }
                }
            }

            Item {
                width: parent.width; height: 36
                Row {
                    anchors.right: parent.right; spacing: 10
                    Rectangle {
                        width: 90; height: 34; radius: 17
                        color: cArea.containsMouse ? "#383032" : "#2d2628"
                        scale: cArea.pressed ? 0.94 : 1.0
                        Behavior on color { ColorAnimation { duration: 130 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        Text { anchors.centerIn: parent; text: StateStore.tr("Отмена", "Cancel"); color: "#d4d4d8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                        MouseArea { id: cArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: hostCard.apiOpen = false }
                    }
                    Rectangle {
                        width: 124; height: 34; radius: 17
                        color: sArea.containsMouse ? StateStore.accent : StateStore.accent
                        scale: sArea.pressed ? 0.94 : 1.0
                        Behavior on color { ColorAnimation { duration: 130 } }
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        Text { anchors.centerIn: parent; text: StateStore.tr("Подтвердить", "Confirm"); color: "#18181b"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                        MouseArea { id: sArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: apiOverlay.applyAndClose() }
                    }
                }
            }
        }
    }
}
