import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import ".."

Item {
    id: caeRoot
    Timer { id: caeFocusTimer; interval: 80; running: caeRoot.visible; onTriggered: caePinField.focusInput() }
    Connections { target: caeRoot.root; ignoreUnknownSignals: true; function onLockedChanged() { if (caeRoot.root && caeRoot.root.locked) caeFocusTimer.restart() } }
    property var root: null
    property var pam: null
    property var surf: null

    Image {
        id: bgImg
        anchors.fill: parent
        source: (root ? root.currentWall : "")
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        opacity: StateStore.lockWallMode === 0 ? 1.0 : 0.001
        visible: (root ? root.currentWall : "") !== ""
    }
    MultiEffect {
        anchors.fill: bgImg
        source: bgImg
        visible: (root ? root.currentWall : "") !== "" && (StateStore.lockWallMode === 1 || StateStore.lockWallMode === 3)
        blurEnabled: true
        blur: StateStore.lockWallMode === 1 ? 1.0 : (StateStore.lockWallMode === 2 ? 0.35 : 0.55)
        blurMax: StateStore.lockWallMode === 1 ? 64 : 28
        autoPaddingEnabled: false
    }
    Rectangle {
        anchors.fill: parent
        color: StateStore.lockWallMode === 1 ? "#300a0809" : "#240a0809"
    }
    ShaderEffectSource {
        id: lockWallTex
        sourceItem: bgImg
        hideSource: false
        live: true
        visible: false
    }
    ShaderEffect {
        id: lockRippleShader
        anchors.fill: parent
        visible: (root ? root.currentWall : "") !== "" && StateStore.lockWallMode === 2
        property variant src: lockWallTex
        property real phase: 0.0
        property real aspect: width > 0 && height > 0 ? width / height : 1.77
        fragmentShader: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shaders/ripple.frag.qsb"
        NumberAnimation on phase {
            from: 0; to: 62.8318
            duration: 24000
            loops: Animation.Infinite
            running: (root !== null && root.locked) && StateStore.lockWallMode === 2
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: StateStore.lockWallMode === 3
        color: "transparent"
        border.width: 4
        border.color: (root ? root.accent : "#ff9eb5")
        opacity: neonPulse.val
        QtObject {
            id: neonPulse
            property real val: 0.65
            SequentialAnimation on val {
                running: (root !== null && root.locked) && StateStore.lockWallMode === 3
                loops: Animation.Infinite
                NumberAnimation { from: 0.45; to: 0.88; duration: 1800; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.88; to: 0.45; duration: 1800; easing.type: Easing.InOutSine }
            }
        }
        gradient: Gradient {
            GradientStop { position: 0.0; color: root ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.28) : "#47ff9eb5" }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0.48, 0.30, 1.0, 0.34) }
        }
    }

    Rectangle {
        visible: surf !== null && surf.isPrimary
        width: Math.min(parent.width - 100, 1140); height: Math.min(parent.height - 100, 640)
        anchors.centerIn: parent; radius: 28; color: "#141113"; border.width: 1; border.color: "#2a2326"

        RowLayout {
            anchors.fill: parent; anchors.margins: 20; spacing: 16

            ColumnLayout {
                Layout.preferredWidth: 290; Layout.maximumWidth: 290; Layout.fillHeight: true; spacing: 12

                Rectangle {
                    Layout.fillWidth: true; height: 125; radius: 22; color: "#1d191b"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 6
                        Text { Layout.alignment: Qt.AlignHCenter; text: StateStore.tr("Погода", "Weather"); color: "#f3e5e8"; font.pixelSize: 15; font.bold: true }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter; spacing: 14
                            Text { text: "\uf0c2"; color: (root ? root.accent : "#ff9eb5"); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 34 }
                            ColumnLayout { spacing: 2; Text { text: StateStore.weatherTemp + "  " + StateStore.weatherDesc; color: "#f3e5e8"; font.pixelSize: 14; font.bold: true } Text { text: (StateStore.weatherCity ? StateStore.weatherCity + " • " : "") + (root ? root.distroName : "CachyOS"); color: "#bfa9ae"; font.pixelSize: 11 } }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 22; color: "#1d191b"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 10
                        RowLayout { spacing: 8; Rectangle { width: 22; height: 22; radius: 6; color: (root ? root.pillActive : "#593942"); Text { anchors.centerIn: parent; text: "\uf303"; color: (root ? root.accent : "#ff9eb5"); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } } Text { text: "horiloverfetch.sh"; color: "#bfa9ae"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 } }
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 14
                            Text { text: "\uf303"; color: (root ? root.accent : "#ff9eb5"); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 58; Layout.alignment: Qt.AlignVCenter }
                            ColumnLayout { spacing: 5; Text { text: "OS   : " + (root ? root.distroName : "CachyOS"); color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } Text { text: "WM   : Niri Wayland"; color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } Text { text: "USER : " + Quickshell.env("USER"); color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } Text { text: "UP   : " + StateStore.trUptime(root ? root.uptimeText : "0m", StateStore.lang); color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } }
                        }
                        RowLayout { Layout.alignment: Qt.AlignHCenter; spacing: 10; Repeater { model: ["#282225", "#ff9eb5", "#f5c2b8", "#cba6f7", "#a6e3a1", "#89b4fa"]; Rectangle { width: 16; height: 16; radius: 8; color: modelData } } }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 135; radius: 22; color: "#1d191b"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 4
                        Text { text: StateStore.tr("сейчас играет", "now playing"); color: "#bfa9ae"; font.pixelSize: 11 }
                        Text { Layout.fillWidth: true; text: (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)) && (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).trackArtist ? (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).trackArtist : StateStore.tr("Нет активного плеера", "No active player"); color: "#f3e5e8"; font.pixelSize: 14; font.bold: true; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; text: (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)) && (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).trackTitle ? (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).trackTitle : StateStore.tr("Музыка на паузе", "Music paused"); color: "#bfa9ae"; font.pixelSize: 12; elide: Text.ElideRight }
                        Item { Layout.fillHeight: true }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter; spacing: 16
                            Rectangle { width: 30; height: 30; radius: 15; color: "#282225"; Text { anchors.centerIn: parent; text: "\uf048"; color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } MouseArea { anchors.fill: parent; onClicked: if ((StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null))) (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).previous() } }
                            Rectangle { width: 36; height: 36; radius: 18; color: (root ? root.accent : "#ff9eb5"); Text { anchors.centerIn: parent; text: (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)) && (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).isPlaying ? "\uf04c" : "\uf04b"; color: "#2b0913"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 } MouseArea { anchors.fill: parent; onClicked: if ((StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null))) (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).togglePlaying() } }
                            Rectangle { width: 30; height: 30; radius: 15; color: "#282225"; Text { anchors.centerIn: parent; text: "\uf051"; color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } MouseArea { anchors.fill: parent; onClicked: if ((StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null))) (StateStore.activePlayer ? StateStore.activePlayer : (surf ? surf.player : null)).next() } }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                Item { Layout.fillHeight: true }
                Text { Layout.alignment: Qt.AlignHCenter; text: Qt.formatTime(surf ? surf.now : new Date(), "HH:mm"); color: "#f3e5e8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 64; font.bold: true }
                Text { Layout.alignment: Qt.AlignHCenter; text: Qt.locale(StateStore.lang === "en" ? "en_US" : "ru_RU").toString(surf ? surf.now : new Date(), "dddd, d MMMM yyyy"); color: (root ? root.accent : "#ff9eb5"); font.pixelSize: 15; font.bold: true }
                Item { Layout.preferredHeight: 14 }
                Item {
                    Layout.alignment: Qt.AlignHCenter; width: 164; height: 164
                    Image { id: avSrc; anchors.fill: parent; anchors.margins: 4; source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/avatar.png"; fillMode: Image.PreserveAspectCrop; visible: false }
                    Rectangle { id: avMask; anchors.fill: parent; anchors.margins: 4; radius: 78; visible: false; layer.enabled: true }
                    MultiEffect { anchors.fill: avSrc; source: avSrc; maskEnabled: true; maskSource: avMask }
                    Rectangle { anchors.fill: parent; radius: 82; color: "transparent"; border.width: 3; border.color: (root ? root.accent : "#ff9eb5") }
                }
                Item { Layout.preferredHeight: 16 }
                MaterialPinField {
                    id: caePinField
                    Layout.alignment: Qt.AlignHCenter
                    pam: caeRoot.pam
                    accent: caeRoot.root ? caeRoot.root.accent : "#ff9eb5"
                    pillColor: "#1d191b"
                    activeScreen: caeRoot.surf !== null && caeRoot.surf.isPrimary
                }
                Item { Layout.fillHeight: true }
            }

            Column {
                Layout.preferredWidth: 295; Layout.maximumWidth: 295; Layout.fillHeight: true; spacing: 12

                Row {
                    width: 295; height: 112; spacing: 10
                    Repeater {
                        model: [ { icon: "\uf2db", val: (root ? root.cpuVal : 0.2), col: (root ? root.accent : "#ff9eb5") }, { icon: "\uf2c9", val: (root ? root.tempVal : 0.3), col: "#f5c2b8" } ]
                        Rectangle {
                            width: 142; height: 112; radius: 22; color: "#1d191b"
                            Rectangle { anchors.centerIn: parent; width: 76; height: 76; radius: 38; color: "transparent"; border.width: 6; border.color: "#2b2427" }
                            Canvas {
                                anchors.centerIn: parent; width: 84; height: 84
                                onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.lineWidth = 6; ctx.lineCap = "round"; ctx.strokeStyle = modelData.col; ctx.beginPath(); ctx.arc(42, 42, 35, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.22, modelData.val)); ctx.stroke() }
                            }
                            Text { anchors.centerIn: parent; text: modelData.icon; color: modelData.col; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18 }
                        }
                    }
                }

                Row {
                    width: 295; height: 112; spacing: 10
                    Repeater {
                        model: [ { icon: "\ue266", val: (root ? root.ramVal : 0.3), col: "#cba6f7" }, { icon: "\uf0a0", val: (root ? root.diskVal : 0.3), col: (root ? root.accent : "#ff9eb5") } ]
                        Rectangle {
                            width: 142; height: 112; radius: 22; color: "#1d191b"
                            Rectangle { anchors.centerIn: parent; width: 76; height: 76; radius: 38; color: "transparent"; border.width: 6; border.color: "#2b2427" }
                            Canvas {
                                anchors.centerIn: parent; width: 84; height: 84
                                onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.lineWidth = 6; ctx.lineCap = "round"; ctx.strokeStyle = modelData.col; ctx.beginPath(); ctx.arc(42, 42, 35, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(0.22, modelData.val)); ctx.stroke() }
                            }
                            Text { anchors.centerIn: parent; text: modelData.icon; color: modelData.col; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18 }
                        }
                    }
                }

                Rectangle {
                    width: 295; height: 352; radius: 22; color: "#1d191b"
                    Column {
                        anchors.fill: parent; anchors.margins: 16; spacing: 10
                        Text { text: "\uf0f3  Сводка системы"; color: "#bfa9ae"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true; height: 22 }
                        Repeater {
                            model: [
                                { t: (root ? root.distroName : "CachyOS") + " Kernel", s: StateStore.tr(StateStore.tr("Сессия Niri защищена (PAM)", "Niri session locked (PAM)"), "Niri session locked (PAM)") },
                                { t: "Hardware", s: "Ryzen 7 7700 • RTX 4070 SUPER" },
                                { t: "Shell v1.0.11", s: "Material 3 • Bento Lockscreen" }
                            ]
                            Rectangle {
                                width: 263; height: 88; radius: 16; color: "#262023"
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 4
                                    Text { text: modelData.t; color: "#f3e5e8"; font.pixelSize: 13; font.bold: true }
                                    Text { width: parent.width; text: modelData.s; color: "#bfa9ae"; font.pixelSize: 11; elide: Text.ElideRight }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
