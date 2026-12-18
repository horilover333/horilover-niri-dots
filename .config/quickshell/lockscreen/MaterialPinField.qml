import QtQuick
import Quickshell
import ".."

Item {
    id: pinRoot
    property var pam: null
    property color accent: "#ff9eb5"
    property color pillColor: "#cc181416"
    property bool activeScreen: true
    width: Math.max(245, Math.min(345, shapesRow.implicitWidth + 54))
    height: 44
    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }

    property int shakeOffset: 0
    SequentialAnimation {
        id: errShake
        NumberAnimation { target: pinRoot; property: "shakeOffset"; to: -12; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: pinRoot; property: "shakeOffset"; to: 12; duration: 55; easing.type: Easing.InOutQuad }
        NumberAnimation { target: pinRoot; property: "shakeOffset"; to: -8; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: pinRoot; property: "shakeOffset"; to: 5; duration: 45; easing.type: Easing.InOutQuad }
        NumberAnimation { target: pinRoot; property: "shakeOffset"; to: 0; duration: 45; easing.type: Easing.InQuad }
    }

    Connections {
        target: pinRoot.pam
        ignoreUnknownSignals: true
        function onAuthFailedChanged() {
            if (pinRoot.pam && pinRoot.pam.authFailed) errShake.restart()
        }
    }

    function focusInput() { if (activeScreen) hiddenIn.forceActiveFocus() }
    onVisibleChanged: if (visible && activeScreen) focusInput()
    Timer { interval: 90; running: pinRoot.visible && pinRoot.activeScreen; onTriggered: pinRoot.focusInput() }

    Rectangle {
        id: pillBg
        anchors.fill: parent
        anchors.horizontalCenterOffset: pinRoot.shakeOffset
        radius: height / 2
        color: pinRoot.pillColor
        border.width: hiddenIn.activeFocus ? 2 : 1.5
        border.color: (pinRoot.pam && pinRoot.pam.authFailed) ? "#ff6b81" : pinRoot.accent
        Behavior on border.color { ColorAnimation { duration: 180 } }
        clip: true

        TextInput {
            id: hiddenIn
            anchors.fill: parent
            opacity: 0
            focus: pinRoot.activeScreen
            enabled: pinRoot.pam ? !pinRoot.pam.active : true
            Component.onCompleted: if (pinRoot.activeScreen) forceActiveFocus()
            onTextChanged: {
                if (pinRoot.pam && text.length > 0) pinRoot.pam.authFailed = false
                while (shapesModel.count < text.length) {
                    const idx = shapesModel.count
                    const code = text.charCodeAt(idx) || 0
                    shapesModel.append({ "kind": (idx * 5 + code) % 14 })
                }
                while (shapesModel.count > text.length) {
                    shapesModel.remove(shapesModel.count - 1)
                }
            }
            onAccepted: {
                if (pinRoot.pam && text.length > 0 && !pinRoot.pam.active) {
                    pinRoot.pam.passwordBuffer = text
                    text = ""
                    pinRoot.pam.start()
                }
            }
        }

        ListModel { id: shapesModel }

        Text {
            anchors.centerIn: parent
            visible: shapesModel.count === 0
            opacity: shapesModel.count === 0 ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            text: (pinRoot.pam && pinRoot.pam.active)
                  ? StateStore.tr("Проверка...", "Verifying...")
                  : ((pinRoot.pam && pinRoot.pam.authFailed)
                     ? StateStore.tr("Неверный пароль", "Wrong password")
                     : ("  " + StateStore.tr("Введите пароль...", "Enter password...")))
            color: (pinRoot.pam && pinRoot.pam.authFailed) ? "#ff6b81" : "#a1a1aa"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
            font.bold: pinRoot.pam !== null && pinRoot.pam.authFailed
        }
        Row {
            id: shapesRow
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                model: shapesModel
                delegate: Item {
                    id: shWrap
                    required property int kind
                    required property int index
                    readonly property bool isLatest: index === shapesModel.count - 1
                    width: 18; height: 18
                    scale: 0.0; rotation: 0; opacity: 0.0

                    Component.onCompleted: { popAnim.start(); shCanvas.requestPaint() }
                    Connections { target: pinRoot; function onAccentChanged() { shCanvas.requestPaint() } }

                    ParallelAnimation {
                        id: popAnim
                        NumberAnimation { target: shWrap; property: "scale"; from: 0.15; to: 1.0; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.3 }
                        NumberAnimation { target: shWrap; property: "rotation"; from: (shWrap.index % 2 === 0 ? -36 : 36); to: 0; duration: 300; easing.type: Easing.OutCubic }
                        NumberAnimation { target: shWrap; property: "opacity"; from: 0.0; to: 1.0; duration: 130 }
                    }

                    Canvas {
                        id: shCanvas
                        anchors.fill: parent
                        scale: shWrap.isLatest ? 1.12 : 0.96
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        function drawPoly(ctx, pts, rad) {
                            var n = pts.length; ctx.beginPath()
                            for (var i = 0; i < n; i++) {
                                var p0 = pts[(i - 1 + n) % n], p1 = pts[i], p2 = pts[(i + 1) % n]
                                var v1x = p0[0] - p1[0], v1y = p0[1] - p1[1], v2x = p2[0] - p1[0], v2y = p2[1] - p1[1]
                                var l1 = Math.hypot(v1x, v1y), l2 = Math.hypot(v2x, v2y)
                                var r = Math.min(rad, l1 * 0.42, l2 * 0.42)
                                var s1x = p1[0] + (v1x / l1) * r, s1y = p1[1] + (v1y / l1) * r
                                var s2x = p1[0] + (v2x / l2) * r, s2y = p1[1] + (v2y / l2) * r
                                if (i === 0) ctx.moveTo(s1x, s1y); else ctx.lineTo(s1x, s1y)
                                ctx.quadraticCurveTo(p1[0], p1[1], s2x, s2y)
                            }
                            ctx.closePath(); ctx.fill()
                        }

                        function drawWave(ctx, cx, cy, baseR, amp, lobes, rot) {
                            ctx.beginPath()
                            for (var i = 0; i <= 64; i++) {
                                var a = (i / 64) * Math.PI * 2
                                var r = baseR + amp * Math.cos(lobes * (a - rot))
                                var x = cx + r * Math.cos(a), y = cy + r * Math.sin(a)
                                if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                            }
                            ctx.closePath(); ctx.fill()
                        }

                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                            ctx.fillStyle = String(pinRoot.accent)
                            var w = width, h = height, cx = w / 2, cy = h / 2, k = shWrap.kind
                            if (k === 0) { ctx.beginPath(); ctx.arc(cx, cy, 7.2, 0, Math.PI * 2); ctx.fill() }
                            else if (k === 1) { ctx.beginPath(); ctx.roundedRect(2.0, 2.0, w - 4.0, h - 4.0, 4.8, 4.8); ctx.fill() }
                            else if (k === 2) { drawPoly(ctx, [[4.2, 2.2], [w - 1.8, 2.2], [w - 4.2, h - 2.2], [1.8, h - 2.2]], 3.6) }
                            else if (k === 3) {
                                ctx.beginPath(); ctx.arc(cx, cy - 0.5, 6.8, Math.PI, 0, false)
                                ctx.lineTo(cx + 6.8, h - 4.2); ctx.quadraticCurveTo(cx + 6.8, h - 2.0, cx + 4.4, h - 2.0)
                                ctx.lineTo(cx - 4.4, h - 2.0); ctx.quadraticCurveTo(cx - 6.8, h - 2.0, cx - 6.8, h - 4.2); ctx.closePath(); ctx.fill()
                            } else if (k === 4) {
                                ctx.save(); ctx.translate(cx, cy); ctx.rotate(-Math.PI / 4)
                                ctx.beginPath(); ctx.roundedRect(-7.6, -5.2, 15.2, 10.4, 5.2, 5.2); ctx.fill(); ctx.restore()
                            } else if (k === 5) { drawPoly(ctx, [[cx, 1.4], [w - 1.4, h - 2.2], [1.4, h - 2.2]], 3.6) }
                            else if (k === 6) { drawPoly(ctx, [[cx, 1.4], [w - 1.4, h - 2.4], [cx, h - 5.2], [1.4, h - 2.4]], 3.0) }
                            else if (k === 7) { drawPoly(ctx, [[cx, 1.0], [w - 2.2, cy], [cx, h - 1.0], [2.2, cy]], 3.4) }
                            else if (k === 8) {
                                var p5 = []
                                for (var i = 0; i < 5; i++) { var a = -Math.PI / 2 + i * (Math.PI * 2 / 5); p5.push([cx + 7.8 * Math.cos(a), cy + 0.5 + 7.8 * Math.sin(a)]) }
                                drawPoly(ctx, p5, 2.8)
                            } else if (k === 9) { drawWave(ctx, cx, cy, 6.4, 1.45, 4, Math.PI / 4) }
                            else if (k === 10) { drawWave(ctx, cx, cy, 6.5, 1.15, 8, 0) }
                            else if (k === 11) {
                                ctx.beginPath(); var d = 3.1, lr = 4.2
                                ctx.arc(cx - d, cy - d, lr, 0, Math.PI * 2); ctx.arc(cx + d, cy - d, lr, 0, Math.PI * 2)
                                ctx.arc(cx + d, cy + d, lr, 0, Math.PI * 2); ctx.arc(cx - d, cy + d, lr, 0, Math.PI * 2); ctx.fill()
                            } else if (k === 12) { drawWave(ctx, cx, cy, 5.6, 2.15, 7, -Math.PI / 2) }
                            else {
                                ctx.beginPath(); ctx.moveTo(cx, h - 2.2)
                                ctx.bezierCurveTo(cx - 8.5, cy + 1.2, cx - 8.2, 2.2, cx - 3.8, 2.2)
                                ctx.bezierCurveTo(cx - 1.4, 2.2, cx, 4.0, cx, 5.2)
                                ctx.bezierCurveTo(cx, 4.0, cx + 1.4, 2.2, cx + 3.8, 2.2)
                                ctx.bezierCurveTo(cx + 8.2, 2.2, cx + 8.5, cy + 1.2, cx, h - 2.2); ctx.closePath(); ctx.fill()
                            }
                        }
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => { hiddenIn.forceActiveFocus(); mouse.accepted = false }
        }
    }
}
