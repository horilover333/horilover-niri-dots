import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "."

Variants {
    id: powerVariants
    model: Quickshell.screens
    signal lockRequested()

    PanelWindow {
        id: powerWin
        required property var modelData
        screen: modelData
        property bool isOpen: StateStore.powerOpen && (StateStore.activeScreen === modelData)
        function lockRequested() { powerVariants.lockRequested() }

    visible: isOpen || closeTimer.running
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    Timer { id: closeTimer; interval: 220 }
    onIsOpenChanged: { if (!isOpen) closeTimer.restart(); else Quickshell.execDetached(["niri", "msg", "action", "close-overview"]) }

    property color accent: StateStore.accent
    property color pillActive: StateStore.pillActive
    property color fgPillActive: StateStore.fgPillActive
    property bool hasChibiGif: false

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/settings.json"
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d.accent) powerWin.accent = d.accent
                if (d.pillActive) powerWin.pillActive = d.pillActive
                if (d.fgPillActive) powerWin.fgPillActive = d.fgPillActive
            } catch (e) {}
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "test -f ~/.config/quickshell/chibi.gif && echo yes || echo no"]
        stdout: StdioCollector { onStreamFinished: powerWin.hasChibiGif = (text.trim() === "yes") }
    }

    // Затемнение фона
    Rectangle {
        anchors.fill: parent
        color: "#55090708"
        opacity: powerWin.isOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        MouseArea { anchors.fill: parent; onClicked: StateStore.powerOpen = false }
    }

    // Компактная пилюля питания Caelestia ровно по центру экрана
    Rectangle {
        id: pillBox
        width: 368
        height: 76
        anchors.centerIn: parent
        radius: 26
        color: StateStore.surfaceCard
        border.width: 1
        border.color: powerWin.pillActive
        opacity: powerWin.isOpen ? 1.0 : 0.0
        scale: powerWin.isOpen ? 1.0 : 0.82
        transformOrigin: Item.Center

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: powerWin.isOpen ? 290 : 180; easing.type: powerWin.isOpen ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.3 } }

        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            // 1. Экран блокировки
            PowerBtn {
                icon: "\uf023"
                tip: StateStore.tr("Блокировка", "Lock")
                btnBg: powerWin.pillActive
                btnFg: powerWin.fgPillActive
                onTriggered: { StateStore.powerOpen = false; powerWin.lockRequested() }
            }

            // 2. Выключение ПК
            PowerBtn {
                icon: "\uf011"
                tip: "Выключить"
                btnBg: StateStore.surfaceHigh
                btnFg: powerWin.accent
                onTriggered: { StateStore.powerOpen = false; Quickshell.execDetached(["systemctl", "poweroff"]) }
            }

            // ЦЕНТР: Анимированная чиби-тяночка (подхватывает chibi.gif или рисует анимированного маскота)
            Item {
                Layout.fillHeight: true
                width: 62

                AnimatedImage {
                    anchors.centerIn: parent
                    width: 56; height: 56
                    visible: powerWin.hasChibiGif
                    playing: powerWin.visible && powerWin.hasChibiGif
                    source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/chibi.gif"
                    fillMode: Image.PreserveAspectFit
                }

                // Встроенный анимированный чиби-персонаж (покачивается и моргает, пока нет своего gif)
                Item {
                    id: chibiMascot
                    anchors.centerIn: parent
                    width: 54; height: 54
                    visible: !powerWin.hasChibiGif
                    property real bob: 0
                    property bool blink: false

                    SequentialAnimation on bob {
                        running: powerWin.visible && !powerWin.hasChibiGif
                        loops: Animation.Infinite
                        NumberAnimation { to: -3.5; duration: 480; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 2.0;  duration: 480; easing.type: Easing.InOutSine }
                    }
                    Timer {
                        interval: 2600; running: powerWin.visible && !powerWin.hasChibiGif; repeat: true
                        onTriggered: { chibiMascot.blink = true; blinkEnd.restart() }
                    }
                    Timer { id: blinkEnd; interval: 130; onTriggered: chibiMascot.blink = false }

                    transform: Translate { y: chibiMascot.bob }

                    // Волосы / капюшон
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: 38; height: 34; radius: 19; color: StateStore.surfaceHigh; border.width: 1.5; border.color: powerWin.accent }
                    // Хвостик сбоку
                    Rectangle { x: 40; y: 18; width: 10; height: 18; radius: 5; rotation: -18; color: StateStore.surfaceHigh; border.width: 1; border.color: powerWin.accent }
                    // Личико
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 28; height: 24; radius: 13; color: "#ffe6ea" }
                    // Чёлка
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 30; height: 11; radius: 6; color: StateStore.surfaceHigh }
                    // Глазки (моргают!)
                    Rectangle { x: 18; y: chibiMascot.blink ? 24 : 21; width: 4; height: chibiMascot.blink ? 1.5 : 5; radius: 2; color: "#261419" }
                    Rectangle { x: 32; y: chibiMascot.blink ? 24 : 21; width: 4; height: chibiMascot.blink ? 1.5 : 5; radius: 2; color: "#261419" }
                    // Румянец
                    Rectangle { x: 15; y: 27; width: 5; height: 2.5; radius: 1; color: powerWin.accent; opacity: 0.7 }
                    Rectangle { x: 34; y: 27; width: 5; height: 2.5; radius: 1; color: powerWin.accent; opacity: 0.7 }
                    // Платьице
                    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 36; width: 22; height: 14; radius: 7; color: powerWin.pillActive; border.width: 1; border.color: powerWin.accent }
                }
            }

            // 3. Спящий режим
            PowerBtn {
                icon: "\uf186"
                tip: StateStore.tr("Сон", "Suspend")
                btnBg: StateStore.surfaceHigh
                btnFg: "#f0e0e3"
                onTriggered: { StateStore.powerOpen = false; Quickshell.execDetached(["systemctl", "suspend"]) }
            }

            // 4. Перезагрузка
            PowerBtn {
                icon: "\uf021"
                tip: "Ребут"
                btnBg: StateStore.surfaceHigh
                btnFg: "#f0e0e3"
                onTriggered: { StateStore.powerOpen = false; Quickshell.execDetached(["systemctl", "reboot"]) }
            }
        }
    }

    component PowerBtn: Rectangle {
        property string icon: ""
        property string tip: ""
        property color btnBg: StateStore.surfaceHigh
        property color btnFg: "#f0e0e3"
        signal triggered()

        Layout.fillHeight: true
        width: 54
        radius: 18
        color: mArea.containsMouse ? powerWin.accent : btnBg
        scale: mArea.pressed ? 0.90 : (mArea.containsMouse ? 1.05 : 1.0)

        Behavior on color { ColorAnimation { duration: 130 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

        Text {
            anchors.centerIn: parent
            text: icon
            color: mArea.containsMouse ? "#260811" : btnFg
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 20
        }

        MouseArea {
            id: mArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.triggered()
        }
    }

    Shortcut { sequence: "Escape"; enabled: powerWin.isOpen; onActivated: StateStore.powerOpen = false }
}
}
