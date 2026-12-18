import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: kRoot
    required property var win
    spacing: 12
    property int subTab: 0
    property int repRate: 35
    property int repDelay: 250
    property string toggleOpt: "grp:alt_shift_toggle"
    property string modKey: "Super"
    property var bindsList: new Array()
    property string recCombo: "Mod+T"
    property bool rebindModalOpen: false
    property string editOldKey: ""
    property string editNewKey: ""
    property string editActText: ""
    property bool modalRecActive: false
    function formatKey(ev) {
        let parts = []
        if (ev.modifiers & Qt.MetaModifier) parts.push("Mod")
        if (ev.modifiers & Qt.ControlModifier) parts.push("Ctrl")
        if (ev.modifiers & Qt.AltModifier) parts.push("Alt")
        if (ev.modifiers & Qt.ShiftModifier) parts.push("Shift")
        const map = { 16777220: "Return", 16777216: "Escape", 16777217: "Tab", 16777219: "BackSpace", 32: "Space", 16777234: "Left", 16777235: "Up", 16777236: "Right", 16777237: "Down" }
        const ignore = [16777248, 16777249, 16777250, 16777251, 16777299, 16777300]
        if (ignore.indexOf(ev.key) !== -1) return ""
        let kname = map[ev.key] || (ev.text && ev.text.trim().length > 0 ? ev.text.trim().toUpperCase() : "")
        if (!kname && ev.key >= 0x1000030 && ev.key <= 0x100003b) kname = "F" + (ev.key - 0x100002f)
        if (!kname) return ""
        parts.push(kname)
        return parts.join("+")
    }

    Process {
        id: kbdLoad; running: true
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "read"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim())
                    kRoot.repRate = d.rate; kRoot.repDelay = d.delay
                    kRoot.toggleOpt = d.toggle; if (d.mod_key) kRoot.modKey = d.mod_key; kRoot.bindsList = d.binds
                } catch (e) {}
            }
        }
    }

    function saveKbd() {
        Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "kbd", repRate.toString(), repDelay.toString(), toggleOpt])
    }

    // Скользящий M3-переключатель подвкладок ровно по центру панели
    Item {
        Layout.fillWidth: true; height: 42
        Rectangle {
            anchors.centerIn: parent; width: 340; height: 40; radius: 20; color: win.surfaceCard

        Rectangle {
            y: 4; height: 32; width: (parent.width - 12) / 2; radius: 16; color: win.accent
            x: 4 + kRoot.subTab * (width + 4)
            Behavior on x { SpringAnimation { spring: 4.8; damping: 0.36; mass: 0.65 } }
        }

        RowLayout {
            anchors.fill: parent; anchors.margins: 4; spacing: 4
            Repeater {
                model: [StateStore.tr("Параметры ввода", "Input Settings"), StateStore.tr("Бинды Niri", "Keybinds")]
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Text { anchors.centerIn: parent; text: modelData; color: kRoot.subTab === index ? win.fgOnAccent : win.fgMuted; font.pixelSize: 12; font.bold: true; Behavior on color { ColorAnimation { duration: 150 } } }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: kRoot.subTab = index }
                }
            }
        }
    }
    }

    // Подвкладка 0: Параметры ввода (компактные карточки с кнопками)
    ColumnLayout {
        Layout.fillWidth: true; spacing: 10
        visible: opacity > 0.01
        opacity: kRoot.subTab === 0 ? 1.0 : 0.0
        transform: Translate { y: kRoot.subTab === 0 ? 0 : 10; Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } } }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Rectangle {
            Layout.fillWidth: true; height: 78; radius: 20; color: win.surfaceCard
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 6
                Text { text: StateStore.tr("Комбинация переключения раскладки", "Layout Switch Hotkey"); color: win.fgMain; font.pixelSize: 12; font.bold: true }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: [ { id: "grp:alt_shift_toggle", lbl: "Alt + Shift" }, { id: "grp:win_space_toggle", lbl: "Super + Space" }, { id: "grp:caps_toggle", lbl: "Caps Lock" }, { id: "grp:ctrl_shift_toggle", lbl: "Ctrl + Shift" } ]
                        Rectangle {
                            Layout.fillWidth: true; height: 32; radius: 11
                            color: kRoot.toggleOpt === modelData.id ? win.pillActive : win.surfaceHigh
                            border.width: kRoot.toggleOpt === modelData.id ? 1 : 0; border.color: win.accent
                            Text { anchors.centerIn: parent; text: modelData.lbl; color: kRoot.toggleOpt === modelData.id ? win.fgPillActive : win.fgMain; font.pixelSize: 11; font.bold: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.toggleOpt = modelData.id; kRoot.saveKbd() } }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true; height: 78; radius: 20; color: win.surfaceCard
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 6
                Text { text: StateStore.tr("Главная кнопка (Mod)", "Primary Modifier Key (Mod)"); color: win.fgMain; font.pixelSize: 12; font.bold: true }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: [
                            { id: "Super", lbl: "Super (Win)" },
                            { id: "Alt",   lbl: "Alt" },
                            { id: "Ctrl",  lbl: "Ctrl" }
                        ]
                        Rectangle {
                            Layout.fillWidth: true; height: 32; radius: 11
                            color: kRoot.modKey === modelData.id ? win.pillActive : win.surfaceHigh
                            border.width: kRoot.modKey === modelData.id ? 1 : 0; border.color: win.accent
                            Text { anchors.centerIn: parent; text: modelData.lbl; color: kRoot.modKey === modelData.id ? win.fgPillActive : win.fgMain; font.pixelSize: 11; font.bold: true }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    kRoot.modKey = modelData.id
                                    Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "set_mod", modelData.id])
                                    kbdLoad.running = false; kbdLoad.running = true
                                }
                            }
                        }
                    }
                }
            }
        }

                RowLayout {
            Layout.fillWidth: true; spacing: 10
            Rectangle {
                Layout.fillWidth: true; height: 76; radius: 20; color: win.surfaceCard
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 6
                    RowLayout { Text { text: StateStore.tr("Скорость повтора", "Repeat Rate"); color: win.fgMain; font.pixelSize: 12; font.bold: true; Layout.fillWidth: true } Text { text: kRoot.repRate + " sym/s"; color: win.accent; font.pixelSize: 11; font.bold: true } }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        Repeater {
                            model: JSON.parse("[20, 35, 50, 75]")
                            Rectangle { Layout.fillWidth: true; height: 30; radius: 10; color: kRoot.repRate === modelData ? win.accent : win.surfaceHigh; Text { anchors.centerIn: parent; text: modelData; color: kRoot.repRate === modelData ? win.fgOnAccent : win.fgMain; font.pixelSize: 11; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.repRate = modelData; kRoot.saveKbd() } } }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; height: 76; radius: 20; color: win.surfaceCard
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 6
                    RowLayout { Text { text: StateStore.tr("Задержка повтора", "Repeat Delay"); color: win.fgMain; font.pixelSize: 12; font.bold: true; Layout.fillWidth: true } Text { text: kRoot.repDelay + " ms"; color: win.accent; font.pixelSize: 11; font.bold: true } }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 6
                        Repeater {
                            model: JSON.parse("[150, 250, 400, 600]")
                            Rectangle { Layout.fillWidth: true; height: 30; radius: 10; color: kRoot.repDelay === modelData ? win.accent : win.surfaceHigh; Text { anchors.centerIn: parent; text: modelData; color: kRoot.repDelay === modelData ? win.fgOnAccent : win.fgMain; font.pixelSize: 11; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.repDelay = modelData; kRoot.saveKbd() } } }
                        }
                    }
                }
            }
        }
    }

    // Подвкладка 1: Бинды Niri
    ColumnLayout {
        Layout.fillWidth: true; spacing: 8
        visible: opacity > 0.01
        opacity: kRoot.subTab === 1 ? 1.0 : 0.0
        transform: Translate { y: kRoot.subTab === 1 ? 0 : 10; Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } } }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        // Строка добавления нового бинда
        Rectangle {
            Layout.fillWidth: true; height: 54; radius: 18; color: win.surfaceCard
            border.width: (win.capturingKey && !kRoot.rebindModalOpen) ? 1.5 : 0; border.color: win.accent
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 8
                Rectangle {
                    id: capBtn; height: 36; width: Math.max(126, capTxt.implicitWidth + 24); radius: 13
                    color: (win.capturingKey && !kRoot.rebindModalOpen) ? win.accent : win.pillActive; focus: win.capturingKey && !kRoot.rebindModalOpen
                    Keys.onPressed: event => {
                        if (!win.capturingKey) return
                        const combo = kRoot.formatKey(event)
                        if (combo !== "") { kRoot.recCombo = combo; win.capturingKey = false; bindCmdInput.forceActiveFocus() }
                        event.accepted = true
                    }
                    Text { id: capTxt; anchors.centerIn: parent; text: (win.capturingKey && !kRoot.rebindModalOpen) ? StateStore.tr("Жмите клавиши...", "Press keys...") : ("\uf11c  " + kRoot.recCombo); color: win.capturingKey ? win.fgOnAccent : win.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { win.capturingKey = !win.capturingKey; if (win.capturingKey) capBtn.forceActiveFocus() } }
                }
                TextInput {
                    id: bindCmdInput; Layout.fillWidth: true; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; clip: true
                    Text { text: StateStore.tr("Действие (напр. close-window; или focus-column-left;)...", "Action (e.g. close-window;)..."); color: win.fgMuted; visible: !parent.text; font.pixelSize: 11 }
                }
                Rectangle {
                    width: 38; height: 38; radius: 13; color: win.accent
                    Text { anchors.centerIn: parent; text: "\uf067"; color: win.fgOnAccent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: if (bindCmdInput.text.trim()) {
                            Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "add_bind", kRoot.recCombo, bindCmdInput.text.trim()])
                            bindCmdInput.text = ""; kbdLoad.running = false; kbdLoad.running = true
                        }
                    }
                }
            }
        }

        // Всплывающее окошко перебинда с плавной 60fps анимацией
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: kRoot.rebindModalOpen ? 154 : 0
            visible: Layout.preferredHeight > 1
            clip: true
            Behavior on Layout.preferredHeight { NumberAnimation { duration: 290; easing.type: Easing.OutQuint } }

            Rectangle {
                anchors.fill: parent; radius: 20; color: win.surfaceHigh; border.width: 1.5; border.color: win.accent
                opacity: kRoot.rebindModalOpen ? 1.0 : 0.0
                scale: kRoot.rebindModalOpen ? 1.0 : 0.95
                transformOrigin: Item.Top
                Behavior on opacity { NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }
                Behavior on scale   { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 14; spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "\uf040  " + StateStore.tr("Перебинд: ", "Rebind: ") + kRoot.editOldKey; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true }
                    Item { Layout.fillWidth: true }
                    Rectangle { width: 24; height: 24; radius: 12; color: win.surfaceCard; Text { anchors.centerIn: parent; text: "\uf00d"; color: win.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.rebindModalOpen = false; win.capturingKey = false } } }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    Rectangle {
                        id: modalCapBox; height: 36; width: 185; radius: 12; color: kRoot.modalRecActive ? win.accent : win.pillActive; focus: kRoot.rebindModalOpen && kRoot.modalRecActive
                        Keys.onPressed: ev => {
                            if (!kRoot.modalRecActive) return
                            const c = kRoot.formatKey(ev)
                            if (c !== "") { kRoot.editNewKey = c; kRoot.modalRecActive = false; win.capturingKey = false }
                            ev.accepted = true
                        }
                        Text { anchors.centerIn: parent; text: kRoot.modalRecActive ? StateStore.tr("Жмите клавиши...", "Press keys...") : ("\uf11c  " + kRoot.editNewKey); color: kRoot.modalRecActive ? win.fgOnAccent : win.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.modalRecActive = !kRoot.modalRecActive; win.capturingKey = kRoot.modalRecActive; if (kRoot.modalRecActive) modalCapBox.forceActiveFocus() } }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 36; radius: 12; color: win.surfaceCard
                        TextInput { anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter; text: kRoot.editActText; onTextChanged: kRoot.editActText = text; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; clip: true }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Item { Layout.fillWidth: true }
                    Rectangle { height: 32; width: 90; radius: 11; color: win.surfaceCard; Text { anchors.centerIn: parent; text: StateStore.tr("Отмена", "Cancel"); color: win.fgMuted; font.pixelSize: 12; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.rebindModalOpen = false; win.capturingKey = false } } }
                    Rectangle {
                        height: 32; width: 110; radius: 11; color: win.accent
                        Text { anchors.centerIn: parent; text: StateStore.tr("Сохранить", "Save"); color: win.fgOnAccent; font.pixelSize: 12; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "edit_bind", kRoot.editOldKey, kRoot.editNewKey, kRoot.editActText]); kRoot.rebindModalOpen = false; win.capturingKey = false; kbdLoad.running = false; kbdLoad.running = true } }
                    }
                }
            }
        }

        }

        // Список биндов с карандашиками и корзинами
        Repeater {
            model: kRoot.bindsList
            Rectangle {
                Layout.fillWidth: true; height: 44; radius: 14; color: win.surfaceCard
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8
                    Rectangle { height: 26; width: kLbl.implicitWidth + 16; radius: 8; color: win.pillActive; Text { id: kLbl; anchors.centerIn: parent; text: modelData.key; color: win.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true } }
                    Text { Layout.fillWidth: true; text: modelData.action; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight }
                    Rectangle {
                        width: 28; height: 28; radius: 9; color: edM.containsMouse ? win.pillActive : win.surfaceHigh
                        Text { anchors.centerIn: parent; text: "\uf040"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                        MouseArea { id: edM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { kRoot.editOldKey = modelData.key; kRoot.editNewKey = modelData.key; kRoot.editActText = modelData.action; kRoot.modalRecActive = true; kRoot.rebindModalOpen = true; win.capturingKey = true } }
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 9; color: delM.containsMouse ? "#592b2b" : win.surfaceHigh
                        Text { anchors.centerIn: parent; text: "\uf1f8"; color: "#ffb4ab"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                        MouseArea { id: delM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "del_bind", modelData.key]); kbdLoad.running = false; kbdLoad.running = true } }
                    }
                }
            }
        }
    }
}
