import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: niriRoot
    required property var win
    spacing: 12
    property int subTab: 0
    property string backupStatus: ""

    Process {
        id: bkpProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/niri_tools.py", "backup"]
        stdout: StdioCollector { onStreamFinished: niriRoot.backupStatus = StateStore.tr("Сохранено в: ", "Saved to: ") + text.trim() }
    }

    // Переключатель подвкладок со скользящей M3-пилюлей
    Rectangle {
        Layout.alignment: Qt.AlignHCenter; width: 320; height: 40; radius: 20; color: win.surfaceCard

        Rectangle {
            y: 4; height: 32; width: (parent.width - 12) / 2; radius: 16
            color: win.accent
            x: 4 + niriRoot.subTab * (width + 4)
            Behavior on x { SpringAnimation { spring: 4.8; damping: 0.36; mass: 0.65 } }
        }

        RowLayout {
            anchors.fill: parent; anchors.margins: 4; spacing: 4
            Repeater {
                model: [StateStore.tr("Система и Бэкапы", "System & Backups"), StateStore.tr("Язык / Language", "Language")]
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Text {
                        anchors.centerIn: parent; text: modelData; font.pixelSize: 12; font.bold: true
                        color: niriRoot.subTab === index ? win.fgOnAccent : win.fgMuted
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: niriRoot.subTab = index }
                }
            }
        }
    }

    // Подвкладка 0: Система и Бэкапы (с плавным появлением)
    Item {
        id: subPagesStack
        Layout.fillWidth: true
        Layout.preferredHeight: niriRoot.subTab === 0 ? subCol0.implicitHeight : subCol1.implicitHeight

        ColumnLayout {
            id: subCol0
            anchors { top: parent.top; left: parent.left; right: parent.right }
            spacing: 10
            visible: opacity > 0.01
            enabled: niriRoot.subTab === 0
            opacity: niriRoot.subTab === 0 ? 1.0 : 0.0
            transform: Translate { y: niriRoot.subTab === 0 ? 0 : 10; Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        RowLayout {
            Layout.fillWidth: true; spacing: 12
            Rectangle {
                Layout.fillWidth: true; height: 84; radius: 20; color: bkpM.containsMouse ? win.surfaceHigh : win.pillActive; border.width: bkpM.containsMouse ? 1.5 : 0; border.color: win.accent; scale: bkpM.pressed ? 0.96 : (bkpM.containsMouse ? 1.02 : 1.0); Behavior on color { ColorAnimation { duration: 150 } } Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                RowLayout {
                    anchors.centerIn: parent; spacing: 10
                    Text { text: "\uf0c7"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 22 }
                    ColumnLayout { spacing: 2; Text { text: StateStore.tr("Сохранить бэкап", "Save Backup"); color: win.fgPillActive; font.pixelSize: 14; font.bold: true } Text { text: niriRoot.backupStatus ? niriRoot.backupStatus : "~/niri-backups/"; color: win.fgMuted; font.pixelSize: 10; elide: Text.ElideRight; Layout.maximumWidth: 210 } }
                }
                MouseArea { id: bkpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { bkpProc.running = false; bkpProc.running = true } }
            }

            Rectangle {
                Layout.fillWidth: true; height: 84; radius: 20; color: biosM.containsMouse ? "#382124" : win.surfaceCard; border.width: biosM.containsMouse ? 1.5 : 1; border.color: "#ffb4ab"; scale: biosM.pressed ? 0.96 : (biosM.containsMouse ? 1.02 : 1.0); Behavior on color { ColorAnimation { duration: 150 } } Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                RowLayout {
                    anchors.centerIn: parent; spacing: 10
                    Text { text: "\uf2db"; color: "#ffb4ab"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 22 }
                    ColumnLayout { spacing: 2; Text { text: StateStore.tr("Перезагрузка в BIOS", "Reboot to BIOS"); color: "#ffb4ab"; font.pixelSize: 14; font.bold: true } Text { text: "UEFI Firmware Setup"; color: win.fgMuted; font.pixelSize: 10 } }
                }
                MouseArea { id: biosM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"]) }
            }
        }

        Repeater {
            model: [
                { icon: "\uf15c", title: StateStore.tr("Редактировать config.kdl", "Edit config.kdl"), sub: "~/.config/niri/config.kdl", cmd: ["kitty", "-e", "nvim", Quickshell.env("HOME") + "/.config/niri/config.kdl"] },
                { icon: "\uf0c2", title: StateStore.tr(StateStore.tr("Обновить погоду сейчас", "Refresh Weather Now"), "Refresh Weather"), sub: "weather_fetch.py", cmd: ["python3", Quickshell.env("HOME") + "/.config/quickshell/weather_fetch.py"] }
            ]
            Rectangle {
                Layout.fillWidth: true; height: 64; radius: 18
                color: cardHover.containsMouse ? win.surfaceHigh : win.surfaceCard
                border.width: cardHover.containsMouse ? 1.5 : 0; border.color: win.accent
                scale: cardHover.pressed ? 0.97 : (cardHover.containsMouse ? 1.015 : 1.0)
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                RowLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                    Rectangle { width: 38; height: 38; radius: 12; color: cardHover.containsMouse ? win.accent : win.pillActive; Behavior on color { ColorAnimation { duration: 150 } } Text { anchors.centerIn: parent; text: modelData.icon; color: cardHover.containsMouse ? win.fgOnAccent : win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 17 } }
                    ColumnLayout { Layout.fillWidth: true; spacing: 1; Text { text: modelData.title; color: win.fgMain; font.pixelSize: 13; font.bold: true } Text { text: modelData.sub; color: win.fgMuted; font.pixelSize: 11 } }
                }
                MouseArea { id: cardHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(modelData.cmd) }
            }
        }
    }

    // Подвкладка 1: Выбор языка с анимацией переключения карточек и галочки
        ColumnLayout {
            id: subCol1
            anchors { top: parent.top; left: parent.left; right: parent.right }
            spacing: 12
            visible: opacity > 0.01
            enabled: niriRoot.subTab === 1
            opacity: niriRoot.subTab === 1 ? 1.0 : 0.0
            transform: Translate { y: niriRoot.subTab === 1 ? 0 : 10; Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Repeater {
            model: [
                { code: "ru", name: "Русский", sub: "Основная локализация интерфейса HoriLoverr" },
                { code: "en", name: "English", sub: "Clean English UI localization for Settings & Popups" }
            ]
            Rectangle {
                readonly property bool isCur: StateStore.lang === modelData.code
                Layout.fillWidth: true; height: 76; radius: 20
                color: isCur ? win.pillActive : (langM.containsMouse ? win.surfaceHigh : win.surfaceCard)
                border.width: isCur ? 2 : 0; border.color: win.accent
                scale: langM.pressed ? 0.96 : 1.0

                Behavior on color { ColorAnimation { duration: 180 } }
                Behavior on border.width { NumberAnimation { duration: 160 } }
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

                RowLayout {
                    anchors.fill: parent; anchors.margins: 16; spacing: 14
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Text { text: modelData.name; color: win.fgMain; font.pixelSize: 15; font.bold: true }
                        Text { text: modelData.sub; color: win.fgMuted; font.pixelSize: 11 }
                    }
                    Text {
                        text: "\uf00c"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18
                        opacity: isCur ? 1.0 : 0.0
                        scale: isCur ? 1.0 : 0.4
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                    }
                }
                MouseArea {
                    id: langM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { StateStore.lang = modelData.code; win.saveSettings() }
                }
            }
        }
    }
    }
}
