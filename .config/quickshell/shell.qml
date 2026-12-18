//@ pragma UseQApplication
import QtQuick
import Quickshell
import "."
import Quickshell.Wayland
import "./settings"
import "./lockscreen"

ShellRoot {
    LockScreen { id: lockScreen }
    QuickPopups {}
    M3Overlays {}
    PowerMenu { onLockRequested: lockScreen.locked = true }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: dockWin
            required property var modelData
            screen: modelData
            visible: !StateStore.isFullscreen && !StateStore.inOverview && !StateStore.inFullscreen
            anchors { bottom: true; left: true }
            readonly property bool dockExpanded: dockWin.hovered || dockCard.opacity > 0.01
            margins { bottom: dockExpanded ? 10 : 0; left: 14 }
            implicitWidth: dockExpanded ? 310 : 90; implicitHeight: dockExpanded ? 112 : 4
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            property bool rawHover: triggerArea.containsMouse || cardArea.hovered
            property bool hovered: false
            Timer { id: dockHideTimer; interval: 1100; onTriggered: dockWin.hovered = false }
            onRawHoverChanged: {
                if (rawHover) { dockHideTimer.stop(); hovered = true }
                else dockHideTimer.restart()
            }
            MouseArea { id: triggerArea; anchors.left: parent.left; anchors.bottom: parent.bottom; width: 90; height: 4; hoverEnabled: true }
            Rectangle {
                id: dockCard
                anchors.left: parent.left; anchors.bottom: parent.bottom
                width: 304; height: 98; radius: StateStore.cardRadius
                color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive
                opacity: dockWin.hovered ? 1.0 : 0.0
                scale: dockWin.hovered ? 1.0 : 0.92
                anchors.bottomMargin: dockWin.hovered ? 0 : -18
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                Behavior on anchors.bottomMargin { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                HoverHandler { id: cardArea }
                Column {
                    anchors.fill: parent; anchors.margins: 12; spacing: 8
                    Row {
                        width: parent.width; spacing: 6
                        Text { text: StateStore.isLaptop ? "" : ""; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                        Text { text: StateStore.tr("Режимы", "Modes"); color: "#f4f4f5"; font.pixelSize: 12; font.bold: true }
                        Rectangle {
                            visible: StateStore.isLaptop
                            height: 20; width: batLbl.implicitWidth + 14; radius: 10; color: StateStore.pillActive
                            Text { id: batLbl; anchors.centerIn: parent; text: (StateStore.batteryCharging ? " " : " ") + StateStore.batteryPct + "%"; color: StateStore.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: true }
                        }
                    }
                    Row {
                        width: parent.width; spacing: 6
                        Repeater {
                            model: [
                                { id: "power-saver", icon: "", ru: "Эко", en: "Eco" },
                                { id: "balanced",    icon: "", ru: "Баланс", en: "Balanced" },
                                { id: "performance", icon: "", ru: "Игровой", en: "Gaming" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool active: StateStore.powerProfile === modelData.id
                                width: (parent.width - 12) / 3; height: 36
                                radius: Math.min(18, Math.round(StateStore.cardRadius * 0.6))
                                color: active ? StateStore.pillActive : (pMa.containsMouse ? Qt.darker(StateStore.pillActive, 1.15) : Qt.darker(StateStore.pillActive, 1.65))
                                border.width: active ? 1.5 : 0; border.color: StateStore.accent
                                scale: pMa.pressed ? 0.94 : 1.0
                                Behavior on color { ColorAnimation { duration: 160 } }
                                Behavior on scale { NumberAnimation { duration: 100 } }
                                Row {
                                    anchors.centerIn: parent; spacing: 5
                                    Text { text: modelData.icon; color: active ? StateStore.accent : "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: StateStore.tr(modelData.ru, modelData.en); color: active ? StateStore.fgPillActive : "#e4e4e7"; font.pixelSize: 11; font.bold: active; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea { id: pMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.setPowerProfile(modelData.id) }
                            }
                        }
                    }
                }
            }
        }
    }
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData

            anchors { top: true; left: true; right: true }
            margins { top: 8; left: 14; right: 14 }
            implicitHeight: 36
            color: "transparent"

            property int activeIdx: StateStore.activeWsByOutput[modelData.name] || 1

            DashboardPopup {
                id: dashPopup
                targetScreen: bar.modelData
            }


            SettingsWindow {
                id: settingsPopup
                Connections { target: StateStore; function onSettingsRequestedChanged() { if (StateStore.settingsRequested) { StateStore.settingsRequested = false; settingsPopup.isOpen = true } } }
                rootStore: StateStore
                screen: bar.modelData
                onRequestLock: lockScreen.locked = true
            }


            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Rectangle {
                    width: 36; height: 36; radius: Math.min(18, StateStore.cardRadius); color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive
                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: 1
                        anchors.verticalCenterOffset: 0
                        text: ""; color: StateStore.themedIcons ? StateStore.accent : "#f4f4f5"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 17
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: settingsPopup.isOpen = !settingsPopup.isOpen
                    }
                }

                Rectangle {
                    height: 36; width: 162; radius: Math.min(18, StateStore.cardRadius); color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive

                    Rectangle {
                        width: 28; height: 28; radius: 14; color: StateStore.accent
                        anchors.verticalCenter: parent.verticalCenter
                        x: 6 + (bar.activeIdx - 1) * 30
                        Behavior on x { SpringAnimation { spring: 4.5; damping: 0.32; mass: 0.6 } }
                    }

                    Row {
                        anchors.centerIn: parent; spacing: 2
                        Repeater {
                            model: 5
                            Item {
                                width: 28; height: 28
                                property int idx: index + 1
                                Text {
                                    anchors.centerIn: parent; text: idx
                                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true
                                    color: bar.activeIdx === idx ? StateStore.fgOnAccent : StateStore.fgPillActive
                                    Behavior on color { ColorAnimation { duration: 150 } }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { StateStore.activeScreen = bar.modelData; 
                            Quickshell.execDetached(["sh", "-c", "niri msg action focus-monitor " + bar.modelData.name + " && niri msg action focus-workspace " + String(idx)])
                        }
                                }
                            }
                        }
                    }
                }

                                Rectangle {
                    id: layoutPill
                    height: 36; width: 48; radius: Math.min(18, StateStore.cardRadius)
                    color: layoutMa.containsMouse ? StateStore.surfaceHigh : StateStore.surfaceCard
                    border.width: 1.5; border.color: layoutMa.containsMouse ? StateStore.accent : StateStore.pillActive
                    scale: layoutMa.pressed ? 0.90 : 1.0
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                    property string shownLayout: StateStore.currentLayout
                    property string pendingLayout: StateStore.currentLayout
                    Connections {
                        target: StateStore
                        function onCurrentLayoutChanged() {
                            if (StateStore.currentLayout !== layoutPill.pendingLayout) {
                                layoutPill.pendingLayout = StateStore.currentLayout
                                layoutSwapAnim.restart()
                            }
                        }
                    }

                    SequentialAnimation {
                        id: layoutSwapAnim
                        ParallelAnimation {
                            NumberAnimation { target: layoutPill; property: "scale"; to: 1.16; duration: 120; easing.type: Easing.OutCubic }
                            ColorAnimation { target: layoutPill.border; property: "color"; to: StateStore.accent; duration: 120 }
                            NumberAnimation { target: layoutTxt; property: "opacity"; to: 0.0; duration: 110; easing.type: Easing.OutCubic }
                            NumberAnimation { target: layoutTxt; property: "scale"; to: 0.65; duration: 110; easing.type: Easing.OutCubic }
                        }
                        ScriptAction { script: layoutPill.shownLayout = layoutPill.pendingLayout }
                        ParallelAnimation {
                            NumberAnimation { target: layoutPill; property: "scale"; to: 1.0; duration: 280; easing.type: Easing.OutBack }
                            ColorAnimation { target: layoutPill.border; property: "color"; to: StateStore.pillActive; duration: 260 }
                            NumberAnimation { target: layoutTxt; property: "opacity"; to: 1.0; duration: 190; easing.type: Easing.OutCubic }
                            NumberAnimation { target: layoutTxt; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBack }
                        }
                    }

                    Text {
                        id: layoutTxt
                        anchors.centerIn: parent; text: layoutPill.shownLayout; color: StateStore.accent
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true
                    }
                    MouseArea {
                        id: layoutMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"])
                    }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                height: 36; width: clockText.implicitWidth + 32; radius: 18
                color: dashPopup.isOpen ? StateStore.pillActive : StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive
                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    id: clockText; anchors.centerIn: parent; color: StateStore.fgPillActive
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true
                    text: Qt.formatDateTime(new Date(), "HH:mm  •  ") + (StateStore.lang === "en" ? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"] : ["Вс","Пн","Вт","Ср","Чт","Пт","Сб"])[new Date().getDay()] + ', ' + new Date().getDate() + ' ' + (StateStore.lang === "en" ? ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"] : ["янв","фев","мар","апр","май","июн","июл","авг","сен","окт","ноя","дек"])[new Date().getMonth()]
                }

                HoverHandler {
                    onHoveredChanged: dashPopup.clockHovered = hovered
                }

                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: dashPopup.pinned = !dashPopup.pinned
                }

                Timer {
                    interval: 1000; running: true; repeat: true
                    onTriggered: clockText.text = Qt.formatDateTime(new Date(), "HH:mm  •  ") + (StateStore.lang === "en" ? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"] : ["Вс","Пн","Вт","Ср","Чт","Пт","Сб"])[new Date().getDay()] + ', ' + new Date().getDate() + ' ' + (StateStore.lang === "en" ? ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"] : ["янв","фев","мар","апр","май","июн","июл","авг","сен","окт","ноя","дек"])[new Date().getMonth()]
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                TrayPill {
                    parentWindow: bar
                }

            Rectangle {
                
                height: 36; width: rightRow.implicitWidth + 32; radius: Math.min(18, StateStore.cardRadius); color: StateStore.surfaceCard; border.width: 1; border.color: StateStore.pillActive

                Row {
                    id: rightRow; anchors.centerIn: parent; spacing: 16
                    Text { text: "  " + StateStore.cpuUsage; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true }
                    Text { text: "  " + StateStore.memUsage; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true }
                    Text {
                        visible: StateStore.isLaptop
                        text: (StateStore.batteryCharging ? " " : (StateStore.batteryPct > 80 ? " " : (StateStore.batteryPct > 50 ? " " : (StateStore.batteryPct > 25 ? " " : " ")))) + StateStore.batteryPct + "%"
                        color: StateStore.batteryPct <= 20 && !StateStore.batteryCharging ? "#ff5964" : (StateStore.themedIcons ? StateStore.accent : "#f4f4f5")
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true
                    }
                    Text {
                        text: (StateStore.isMuted ? "  " : "  ") + StateStore.volText
                        color: StateStore.isMuted ? "#71717a" : "#f4f4f5"
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true
                        MouseArea {
                            anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.LeftButton) { StateStore.activeScreen = bar.modelData; StateStore.toggleQuickPopup("audio") }
                                else Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                                StateStore.refreshSys()
                            }
                            onWheel: wheel => {
                                const step = wheel.angleDelta.y > 0 ? 5 : -5
                                const cur = parseInt(StateStore.volText) || 0
                                const next = Math.max(0, Math.min(100, cur + step))
                                StateStore.volText = next + "%"
                                Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", (step > 0 ? "5%+" : "5%-")])
                                StateStore.refreshSys()
                            }
                        }
                    }
                    Text {
                        text: ""; color: StateStore.themedIcons ? StateStore.accent : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { StateStore.activeScreen = bar.modelData; StateStore.toggleQuickPopup("wifi") } }
                    }
                    Text {
                        text: ""; color: StateStore.themedIcons ? StateStore.accent : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { StateStore.activeScreen = bar.modelData; StateStore.toggleQuickPopup("bt") } }
                    }
                }
            }
            }
        }
    }

    NotificationCenter {}
}
