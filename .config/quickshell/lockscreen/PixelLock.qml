import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import ".."

Item {
    id: pxRoot
    property var root: null
    property var pam: null
    property var surf: null

    readonly property int wallMode: StateStore.lockWallMode
    readonly property int st: StateStore.clockStyle

    Image {
        id: bgImg
        anchors.fill: parent
        source: root ? root.currentWall : ""
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true
        opacity: pxRoot.wallMode === 0 ? 1.0 : 0.001
        visible: root !== null && root.currentWall !== ""
    }
    MultiEffect {
        anchors.fill: bgImg; source: bgImg
        visible: root !== null && root.currentWall !== "" && (pxRoot.wallMode === 1 || pxRoot.wallMode === 3)
        blurEnabled: true; blur: pxRoot.wallMode === 1 ? 1.0 : 0.55; blurMax: pxRoot.wallMode === 1 ? 64 : 28; autoPaddingEnabled: false
    }
    ShaderEffectSource { id: lockWallTex; sourceItem: bgImg; hideSource: false; live: true; visible: false }
    ShaderEffect {
        anchors.fill: parent
        visible: root !== null && root.currentWall !== "" && pxRoot.wallMode === 2
        property variant src: lockWallTex
        property real phase: 0.0
        property real aspect: width > 0 && height > 0 ? width / height : 1.77
        fragmentShader: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shaders/ripple.frag.qsb"
        NumberAnimation on phase { from: 0; to: 62.8318; duration: 24000; loops: Animation.Infinite; running: root !== null && root.locked && pxRoot.wallMode === 2 }
    }
    Rectangle { anchors.fill: parent; color: pxRoot.wallMode === 1 ? "#300a0809" : "#260a0809" }
    Rectangle {
        anchors.fill: parent; visible: pxRoot.wallMode === 3
        color: "transparent"; border.width: 4; border.color: root ? root.accent : "#ff9eb5"; opacity: 0.72
        gradient: Gradient {
            GradientStop { position: 0.0; color: root ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.28) : "transparent" }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0.48, 0.30, 1.0, 0.34) }
        }
    }

    MouseArea {
        anchors.fill: parent; enabled: surf !== null && surf.isPrimary
        onPressed: mouse => { pinField.focusInput(); mouse.accepted = false }
    }
    Timer {
        interval: 80; running: root !== null && root.locked && surf !== null && surf.isPrimary; repeat: false
        onTriggered: pinField.focusInput()
    }

    ColumnLayout {
        visible: surf !== null && surf.isPrimary
        anchors.fill: parent; anchors.margins: 56

        RowLayout {
            Layout.fillWidth: true
            Text {
                readonly property var days: StateStore.lang === "en" ? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"] : ["Вс","Пн","Вт","Ср","Чт","Пт","Сб"]
                readonly property var months: StateStore.lang === "en" ? ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"] : ["янв.","фев.","мар.","апр.","мая","июн.","июл.","авг.","сен.","окт.","ноя.","дек."]
                text: "  " + (surf ? (days[surf.now.getDay()] + ", " + surf.now.getDate() + " " + months[surf.now.getMonth()]) : "")
                color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16; font.bold: true
            }
            Item { Layout.fillWidth: true }
            Text {
                text: StateStore.weatherTemp + " • " + StateStore.tr("Стерлитамак", "Sterlitamak")
                color: root ? root.accent : "#ff9eb5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16; font.bold: true
            }
        }

        Item { Layout.fillHeight: true }

        Text {
            Layout.alignment: Qt.AlignHCenter; horizontalAlignment: Text.AlignHCenter
            text: surf ? (pxRoot.st === 2 ? Qt.formatDateTime(surf.now, "HH
mm") : Qt.formatDateTime(surf.now, "HH:mm")) : "00:00"
            lineHeight: pxRoot.st === 2 ? 0.82 : 1.0
            color: pxRoot.st === 1 ? (root ? root.accent : "#ff9eb5") : "#f8fafc"
            font.family: pxRoot.st === 0 ? "Noto Sans" : "JetBrainsMono Nerd Font"
            font.pixelSize: pxRoot.st === 2 ? 142 : (pxRoot.st === 1 ? 124 : 118)
            font.weight: pxRoot.st === 0 ? Font.ExtraLight : Font.Black
            font.letterSpacing: pxRoot.st === 0 ? 3 : (pxRoot.st === 2 ? 4 : 0)
        }

        Item { Layout.fillHeight: true }

        MaterialPinField {
            id: pinField
            Layout.alignment: Qt.AlignHCenter
            pam: pxRoot.pam
            accent: pxRoot.root ? pxRoot.root.accent : "#ff9eb5"
            activeScreen: pxRoot.surf !== null && pxRoot.surf.isPrimary
        }
    }
}
