import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

ColumnLayout {
    id: dispTab
    required property var win
    spacing: 12

    property var outputs: []
    property int selectedIdx: 0
    property int nightTemp: 6500
    readonly property var curOut: (outputs.length > 0 && selectedIdx < outputs.length) ? outputs[selectedIdx] : null

    function reload() {
        dispProc.cmdArgs = ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/display_tool.py", "get"]
        dispProc.running = false
        dispProc.running = true
    }

    function runAction(args) {
        dispProc.cmdArgs = ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/display_tool.py"].concat(args)
        dispProc.running = false
        dispProc.running = true
    }

    onVisibleChanged: if (visible) reload()

    Process {
        id: dispProc
        property var cmdArgs: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/display_tool.py", "get"]
        command: cmdArgs
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim())
                    if (d.outputs) {
                        dispTab.outputs = d.outputs
                        if (dispTab.selectedIdx >= d.outputs.length) dispTab.selectedIdx = 0
                    }
                } catch (e) {}
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 112
        radius: win.cornerRadius
        color: win.surfaceCard
        border.width: 1
        border.color: win.pillActive
        visible: dispTab.curOut !== null

        Item {
            id: bannerBgSrc
            anchors.fill: parent
            anchors.margins: 1
            visible: false
            Image {
                anchors.fill: parent
                source: win.currentWallpaper !== "" ? (win.currentWallpaper.startsWith("file://") ? win.currentWallpaper : "file://" + win.currentWallpaper) : ""
                fillMode: Image.PreserveAspectCrop
                opacity: 0.34
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Qt.rgba(win.surfaceCard.r, win.surfaceCard.g, win.surfaceCard.b, 0.92) }
                    GradientStop { position: 0.6; color: Qt.rgba(win.surfaceCard.r, win.surfaceCard.g, win.surfaceCard.b, 0.65) }
                    GradientStop { position: 1.0; color: Qt.rgba(win.pillActive.r, win.pillActive.g, win.pillActive.b, 0.55) }
                }
            }
        }
        Rectangle { id: bannerMask; anchors.fill: bannerBgSrc; radius: Math.max(4, win.cornerRadius - 1); visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: bannerBgSrc; source: bannerBgSrc; maskEnabled: true; maskSource: bannerMask }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16

            Rectangle {
                width: 124; height: 76; radius: 12
                color: "#111011"
                border.width: 2
                border.color: win.accent

                Item {
                    id: monScrSrc
                    anchors.fill: parent; anchors.margins: 3
                    visible: false
                    Image {
                        anchors.fill: parent
                        source: win.currentWallpaper !== "" ? (win.currentWallpaper.startsWith("file://") ? win.currentWallpaper : "file://" + win.currentWallpaper) : ""
                        fillMode: Image.PreserveAspectCrop
                    }
                    Rectangle { anchors.fill: parent; color: win.accent; opacity: 0.12 }
                }
                Rectangle { id: monScrMask; anchors.fill: monScrSrc; radius: 8; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: monScrSrc; source: monScrSrc; maskEnabled: true; maskSource: monScrMask }

                Rectangle {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: -6; anchors.horizontalCenter: parent.horizontalCenter
                    width: 34; height: 4; radius: 2; color: win.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    spacing: 8
                    Text { text: dispTab.curOut ? dispTab.curOut.name : ""; color: win.fgMain; font.pixelSize: 17; font.bold: true }
                    Rectangle {
                        Layout.preferredHeight: 22
                        Layout.preferredWidth: modBadge.implicitWidth + 16
                        radius: 11
                        color: win.pillActive
                        visible: modBadge.text !== ""
                        Text { id: modBadge; anchors.centerIn: parent; text: dispTab.curOut ? (dispTab.curOut.make + " " + dispTab.curOut.model).trim() : ""; color: win.fgPillActive; font.pixelSize: 11; font.bold: true }
                    }
                }
                Text {
                    text: dispTab.curOut ? (StateStore.tr("Режим: ", "Mode: ") + dispTab.curOut.currentMode + " Hz  •  " + StateStore.tr("Масштаб ", "Scale ") + Math.round(dispTab.curOut.scale * 100) + "%  •  X=" + dispTab.curOut.x + ", Y=" + dispTab.curOut.y) : ""
                    color: "#d4d4d8"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 184
        radius: win.cornerRadius
        color: win.surfaceCard
        border.width: 1
        border.color: win.surfaceHigh

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text { text: StateStore.tr("Расположение дисплеев (перетащи мышью)", "Display Arrangement (Drag to Move)"); color: win.fgMain; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
                Rectangle { visible: false;
                    height: 26; width: refTxt.implicitWidth + 18; radius: 13
                    color: refMouse.containsMouse ? win.pillActive : win.surfaceHigh
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Text { id: refTxt; anchors.centerIn: parent; text: "\uf021  Обновить"; color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                    MouseArea { id: refMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dispTab.reload() }
                }
            }

            Item {
                id: dragCanvas
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                readonly property real scaleFactor: 0.056
                readonly property real centerOffsetX: width / 2 - 105
                readonly property real centerOffsetY: height / 2 - 44

                Canvas {
                    anchors.fill: parent
                    opacity: 0.16
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.strokeStyle = win.fgMain
                        ctx.lineWidth = 1
                        for (var gx = 0; gx < width; gx += 22) { ctx.beginPath(); ctx.moveTo(gx, 0); ctx.lineTo(gx, height); ctx.stroke() }
                        for (var gy = 0; gy < height; gy += 22) { ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(width, gy); ctx.stroke() }
                    }
                }

                Repeater {
                    id: monRepeater
                    model: dispTab.outputs
                    delegate: Rectangle {
                        id: monCard
                        required property var modelData
                        required property int index
                        readonly property bool isSel: dispTab.selectedIdx === index
                        property bool isDragging: false

                        width: Math.max(122, Math.round(modelData.width * dragCanvas.scaleFactor))
                        height: Math.max(72, Math.round(modelData.height * dragCanvas.scaleFactor))
                        x: isDragging ? x : Math.max(6, Math.min(dragCanvas.width - width - 6, dragCanvas.centerOffsetX + modelData.x * dragCanvas.scaleFactor))
                        y: isDragging ? y : Math.max(4, Math.min(dragCanvas.height - height - 4, dragCanvas.centerOffsetY + modelData.y * dragCanvas.scaleFactor))

                        Behavior on x { enabled: !monCard.isDragging; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on y { enabled: !monCard.isDragging; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        radius: Math.min(16, Math.round(win.cornerRadius * 0.65))
                        color: isSel ? win.pillActive : win.surfaceHigh
                        border.width: isSel ? 2 : 1
                        border.color: isSel ? win.accent : win.pillActive
                        scale: isDragging ? 1.05 : 1.0
                        z: isDragging ? 20 : (isSel ? 10 : 1)

                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: parent.width - 12
                            spacing: 2
                            Text {
                                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                text: "\uf108  " + modelData.name
                                color: isSel ? win.fgPillActive : win.fgMain
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                text: modelData.currentMode !== "" ? (modelData.currentMode + " Hz") : StateStore.tr("Отключён", "Disabled")
                                color: isSel ? win.accent : "#a1a1aa"
                                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: monCard.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            drag.target: monCard
                            drag.axis: Drag.XAndYAxis
                            drag.minimumX: 4; drag.maximumX: dragCanvas.width - monCard.width - 4
                            drag.minimumY: 2; drag.maximumY: dragCanvas.height - monCard.height - 2

                            onPressed: { dispTab.selectedIdx = index; monCard.isDragging = true }
                            onReleased: {
                                monCard.isDragging = false
                                if (dispTab.outputs.length < 2) return
                                const otherIdx = index === 0 ? 1 : 0
                                const otherItem = monRepeater.itemAt(otherIdx)
                                const otherData = dispTab.outputs[otherIdx]
                                if (!otherItem || !otherData) return

                                const dx = (monCard.x + monCard.width / 2) - (otherItem.x + otherItem.width / 2)
                                const dy = (monCard.y + monCard.height / 2) - (otherItem.y + otherItem.height / 2)

                                let leftOut = otherData, rightOut = modelData
                                let x1 = 0, y1 = 0, x2 = otherData.width, y2 = 0
                                if (Math.abs(dx) >= Math.abs(dy)) {
                                    if (dx < 0) {
                                        leftOut = modelData; rightOut = otherData
                                        x1 = 0; y1 = 0; x2 = modelData.width; y2 = 0
                                    }
                                } else {
                                    if (dy < 0) {
                                        leftOut = modelData; rightOut = otherData
                                        x1 = 0; y1 = 0; x2 = 0; y2 = modelData.height
                                    } else {
                                        leftOut = otherData; rightOut = modelData
                                        x1 = 0; y1 = 0; x2 = 0; y2 = otherData.height
                                    }
                                }
                                dispTab.runAction(["layout", leftOut.name, String(x1), String(y1), rightOut.name, String(x2), String(y2)])
                            }
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: modeCol.implicitHeight + 28
        radius: win.cornerRadius
        color: win.surfaceCard
        visible: dispTab.curOut !== null

        ColumnLayout {
            id: modeCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text { text: dispTab.curOut ? (StateStore.tr("Разрешение и частота — ", "Resolution & Refresh Rate — ") + dispTab.curOut.name) : StateStore.tr("Режим", "Mode"); color: win.fgMain; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
                Text { text: dispTab.curOut ? (dispTab.curOut.make + " " + dispTab.curOut.model).trim() : ""; color: win.accent; font.pixelSize: 11; font.bold: true }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: dispTab.curOut ? dispTab.curOut.modes : []
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: dispTab.curOut && dispTab.curOut.currentMode === modelData.id
                        height: 32
                        width: mTxt.implicitWidth + 22
                        radius: Math.min(16, Math.round(win.cornerRadius * 0.55))
                        color: active ? win.pillActive : (mMa.containsMouse ? win.surfaceBanner : win.surfaceHigh)
                        border.width: active ? 1.5 : 0
                        border.color: win.accent
                        scale: mMa.pressed ? 0.95 : 1.0
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Behavior on scale { NumberAnimation { duration: 100 } }

                        Text {
                            id: mTxt
                            anchors.centerIn: parent
                            text: modelData.w + "×" + modelData.h + "  " + modelData.hz + " Hz"
                            color: active ? win.fgPillActive : win.fgMain
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: active
                        }
                        MouseArea {
                            id: mMa
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: if (dispTab.curOut) dispTab.runAction(["mode", dispTab.curOut.name, modelData.id])
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        visible: dispTab.curOut !== null

        Rectangle {
            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 86
            radius: win.cornerRadius; color: win.surfaceCard

            ColumnLayout {
                anchors.fill: parent; anchors.margins: 14; spacing: 8
                RowLayout {
                    Text { text: StateStore.tr("Масштаб (Scale)", "Display Scale"); color: win.fgMain; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
                    Text { text: dispTab.curOut ? (Math.round(dispTab.curOut.scale * 100) + "%") : "100%"; color: win.accent; font.pixelSize: 12; font.bold: true }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: [1.0, 1.25, 1.5, 1.75, 2.0]
                        delegate: Rectangle {
                            required property real modelData
                            readonly property bool active: dispTab.curOut && Math.abs(dispTab.curOut.scale - modelData) < 0.03
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 32
                            radius: Math.min(16, Math.round(win.cornerRadius * 0.55))
                            color: active ? win.pillActive : win.surfaceHigh
                            border.width: active ? 1.5 : 0; border.color: win.accent
                            scale: scMa.pressed ? 0.94 : 1.0
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 100 } }
                            Text { anchors.centerIn: parent; text: modelData + "×"; color: active ? win.fgPillActive : win.fgMain; font.pixelSize: 11; font.bold: active }
                            MouseArea { id: scMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (dispTab.curOut) dispTab.runAction(["scale", dispTab.curOut.name, String(modelData)]) }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 86
            radius: win.cornerRadius; color: win.surfaceCard

            ColumnLayout {
                anchors.fill: parent; anchors.margins: 14; spacing: 8
                Text { text: StateStore.tr("Ориентация", "Orientation"); color: win.fgMain; font.pixelSize: 13; font.bold: true }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: [
                            { val: "Normal", lbl: "0°" },
                            { val: "90", lbl: "90°" },
                            { val: "180", lbl: "180°" },
                            { val: "270", lbl: "270°" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: dispTab.curOut && dispTab.curOut.transform === modelData.val
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 32
                            radius: Math.min(16, Math.round(win.cornerRadius * 0.55))
                            color: active ? win.pillActive : win.surfaceHigh
                            border.width: active ? 1.5 : 0; border.color: win.accent
                            scale: trMa.pressed ? 0.94 : 1.0
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 100 } }
                            Text { anchors.centerIn: parent; text: modelData.lbl; color: active ? win.fgPillActive : win.fgMain; font.pixelSize: 11; font.bold: active }
                            MouseArea { id: trMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (dispTab.curOut) dispTab.runAction(["transform", dispTab.curOut.name, modelData.val]) }
                        }
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        visible: dispTab.curOut !== null

        Rectangle {
            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
            radius: win.cornerRadius
            color: (dispTab.curOut && dispTab.curOut.vrr) ? win.pillActive : win.surfaceCard
            scale: vrrMa.pressed ? 0.97 : 1.0
            Behavior on color { ColorAnimation { duration: 200 } }
            Behavior on scale { NumberAnimation { duration: 110 } }

            RowLayout {
                anchors.fill: parent; anchors.margins: 14; spacing: 10
                Text { text: "\uf0e7"; color: win.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18 }
                ColumnLayout {
                    spacing: 2; Layout.fillWidth: true
                    Text { text: "Adaptive Sync (VRR)"; color: win.fgMain; font.pixelSize: 13; font.bold: true }
                    Text {
                        text: dispTab.curOut ? (dispTab.curOut.vrrSupported ? (dispTab.curOut.vrr ? StateStore.tr("Включено (FreeSync)", "Enabled (FreeSync)") : StateStore.tr("Выключено", "Disabled")) : StateStore.tr("Не поддерживается", "Not Supported")) : ""
                        color: "#a1a1aa"; font.pixelSize: 11
                    }
                }
            }
            MouseArea {
                id: vrrMa
                anchors.fill: parent
                enabled: dispTab.curOut && dispTab.curOut.vrrSupported
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (dispTab.curOut) dispTab.runAction(["vrr", dispTab.curOut.name, dispTab.curOut.vrr ? "0" : "1"])
            }
        }

        Rectangle {
            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 76
            radius: win.cornerRadius; color: win.surfaceCard

            ColumnLayout {
                anchors.fill: parent; anchors.margins: 14; spacing: 6
                RowLayout {
                    Text { text: "\uf186  " + StateStore.tr("Ночной свет", "Night Light"); color: win.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true; Layout.fillWidth: true }
                    Text { text: dispTab.nightTemp === 6500 ? StateStore.tr("Выкл", "Off") : (dispTab.nightTemp + "K"); color: win.accent; font.pixelSize: 11; font.bold: true }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: [
                            { t: 6500, lbl: StateStore.tr("День", "Day") },
                            { t: 4800, lbl: StateStore.tr("Мягкий", "Mild") },
                            { t: 3800, lbl: StateStore.tr("Тёплый", "Warm") },
                            { t: 3000, lbl: StateStore.tr("Ночь", "Night") }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool active: dispTab.nightTemp === modelData.t
                            Layout.fillWidth: true; Layout.preferredWidth: 1; height: 26
                            radius: 13
                            color: active ? win.pillActive : win.surfaceHigh
                            scale: nMa.pressed ? 0.94 : 1.0
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on scale { NumberAnimation { duration: 100 } }
                            Text { anchors.centerIn: parent; text: modelData.lbl; color: active ? win.fgPillActive : win.fgMain; font.pixelSize: 10; font.bold: active }
                            MouseArea {
                                id: nMa
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    dispTab.nightTemp = modelData.t
                                    dispTab.runAction(["night", String(modelData.t)])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
