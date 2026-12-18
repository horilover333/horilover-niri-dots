import QtQuick
import QtQuick.Effects
import Quickshell

Item {
    id: mediaRoot
    property real beatPhase: 0
    property bool pawDown: false
    readonly property string artSrc: StateStore.localArtUrl !== "" ? StateStore.localArtUrl : StateStore.trackArtUrl

    Timer {
        interval: 90
        running: mediaRoot.visible && StateStore.isPlaying
        repeat: true
        onTriggered: {
            mediaRoot.beatPhase += 0.203
            if (Math.random() > 0.45) mediaRoot.pawDown = !mediaRoot.pawDown
        }
    }

    Item {
        id: mediaCardBg
        anchors.fill: parent
        anchors.bottomMargin: 12

        Rectangle {
            anchors.fill: parent
            radius: 18
            color: "transparent"
            border.width: 0
        }

        Item {
            id: artLayer
            anchors.fill: parent
            anchors.margins: 1
            layer.enabled: true
            visible: false
            Image { anchors.fill: parent; visible: mediaRoot.artSrc !== ""; source: mediaRoot.artSrc; fillMode: Image.PreserveAspectCrop }
            Rectangle { anchors.fill: parent; visible: mediaRoot.artSrc !== ""; color: "transparent"; opacity: 0.0 }
        }
        Rectangle { id: artMask; anchors.fill: artLayer; radius: 17; visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: artLayer; source: artLayer; visible: mediaRoot.artSrc !== ""; maskEnabled: true; maskSource: artMask }
    }

    Row {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -6
        spacing: 24

        Item {
            width: 170; height: 170

            Repeater {
                model: 36
                Item {
                    anchors.centerIn: parent
                    width: 4; height: 170
                    rotation: index * 10

                    Rectangle {
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 3; radius: 2
                        property real wave: StateStore.isPlaying
                            ? Math.abs(Math.sin(mediaRoot.beatPhase + index * 0.55) * Math.cos(mediaRoot.beatPhase * 0.7 - index * 0.3))
                            : 0.12
                        height: 6 + Math.round(24 * wave)
                        anchors.topMargin: 24 - height
                        color: StateStore.accent
                        opacity: 0.85
                        Behavior on height { NumberAnimation { duration: 85 } }
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 112; height: 112; radius: 56
                color: StateStore.surfaceCard
                border.width: 2; border.color: playerSelectorBox.menuOpen ? StateStore.accent : Qt.lighter(StateStore.pillActive, 1.35)

                Image {
                    id: rawCover
                    source: mediaRoot.artSrc
                    visible: false
                    cache: false
                    onStatusChanged: if (status === Image.Ready) roundCanvas.requestPaint()
                    onSourceChanged: roundCanvas.requestPaint()
                }

                Canvas {
                    readonly property color liveThemeAcc: StateStore.accent
                    onLiveThemeAccChanged: requestPaint()
                    id: roundCanvas
                    anchors.fill: parent
                    anchors.margins: 3
                    visible: rawCover.status === Image.Ready && mediaRoot.artSrc !== ""
                    onPaint: {
                        let ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        if (rawCover.status !== Image.Ready) return
                        ctx.save()
                        ctx.beginPath()
                        ctx.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2)
                        ctx.closePath()
                        ctx.clip()
                        ctx.drawImage(rawCover, 0, 0, width, height)
                        ctx.restore()
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !roundCanvas.visible
                    text: "\uf001"; color: StateStore.accent
                    font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 32
                }
            }
        }
        Column {
            width: 215
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Column {
                width: parent.width; spacing: 2
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: StateStore.trackTitle; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: StateStore.trackAlbum !== ""; text: StateStore.trackAlbum; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: true; elide: Text.ElideRight }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: StateStore.trackArtist; color: "#d4d4d8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; elide: Text.ElideRight }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
                Rectangle {
                    width: 30; height: 30; radius: 15; anchors.verticalCenter: parent.verticalCenter
                    color: pPrev.containsMouse ? StateStore.pillActive : "transparent"
                    Text { anchors.centerIn: parent; text: "\uf048"; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                    MouseArea { id: pPrev; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.prevTrack() }
                }
                Rectangle {
                    width: 40; height: 40; radius: 20; color: StateStore.accent
                    scale: pPlay.pressed ? 0.92 : 1.0
                    Behavior on scale { NumberAnimation { duration: 100 } }
                    Text { anchors.centerIn: parent; anchors.horizontalCenterOffset: StateStore.isPlaying ? 0 : 1; text: StateStore.isPlaying ? "\uf04c" : "\uf04b"; color: "#18181b"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 }
                    MouseArea { id: pPlay; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.togglePlay() }
                }
                Rectangle {
                    width: 30; height: 30; radius: 15; anchors.verticalCenter: parent.verticalCenter
                    color: pNext.containsMouse ? StateStore.pillActive : "transparent"
                    Text { anchors.centerIn: parent; text: "\uf051"; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                    MouseArea { id: pNext; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.nextTrack() }
                }
            }

            Column {
                width: parent.width; spacing: 4
                Item {
                    id: sliderBox
                    width: parent.width; height: 16
                    property bool smoothJump: false
                    Timer { id: jumpTimer; interval: 280; onTriggered: sliderBox.smoothJump = false }
                    property real visualRatio: StateStore.trackLen > 0 ? Math.max(0, Math.min(1, StateStore.trackPos / StateStore.trackLen)) : 0
                    Behavior on visualRatio {
                        enabled: sliderBox.smoothJump && !seekArea.pressed
                        NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                    }
                    readonly property real ratio: visualRatio

                    // Фоновая дорожка прогресса
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.min(parent.width, Math.max(0, parent.width * sliderBox.ratio + 3))
                        width: Math.max(0, parent.width - x)
                        height: 3.5
                        radius: 2
                        color: StateStore.pillActive
                    }

                    // Активная волнистая полоса прогресса
                    Item {
                        id: activeWaveClip
                        anchors.verticalCenter: parent.verticalCenter
                        height: 16
                        width: Math.max(0, Math.min(parent.width, parent.width * sliderBox.ratio))
                        clip: true

                        property real phase: 0
                        Timer {
                            interval: 16
                            repeat: true
                            running: mediaRoot.visible && StateStore.isPlaying
                            onTriggered: activeWaveClip.phase = (activeWaveClip.phase + 0.085) % (Math.PI * 2)
                        }
                        property real waveAmp: StateStore.isPlaying ? 2.6 : 0.0
                        Behavior on waveAmp { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0
                            Repeater {
                                model: 160
                                delegate: Item {
                                    width: 1.5; height: 16
                                    Rectangle {
                                        width: 4; height: 4; radius: 2
                                        color: StateStore.accent
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 6.2 + Math.sin(index * 0.24 - activeWaveClip.phase) * activeWaveClip.waveAmp
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.max(0, Math.min(parent.width - 4, parent.width * sliderBox.ratio - 2))
                        width: 4; height: 14; radius: 2; color: StateStore.accent
                    }

                    MouseArea {
                        id: seekArea
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        property real pressX: 0
                        property bool dragged: false

                        onPressed: mouse => {
                            pressX = mouse.x
                            dragged = false
                            StateStore.isSeeking = true
                            sliderBox.smoothJump = false
                            jumpTimer.stop()
                        }
                        onPositionChanged: mouse => {
                            if (pressed && StateStore.trackLen > 0) {
                                if (!dragged && Math.abs(mouse.x - pressX) > 3) dragged = true
                                if (dragged) {
                                    const r = Math.max(0, Math.min(1, mouse.x / width))
                                    StateStore.trackPos = r * StateStore.trackLen
                                }
                            }
                        }
                        onReleased: mouse => {
                            StateStore.isSeeking = false
                            if (StateStore.trackLen > 0) {
                                const r = Math.max(0, Math.min(1, mouse.x / width))
                                if (!dragged) {
                                    sliderBox.smoothJump = true
                                    jumpTimer.restart()
                                }
                                StateStore.seekTrack(r * StateStore.trackLen)
                            }
                            dragged = false
                        }
                        onCanceled: {
                            StateStore.isSeeking = false
                            dragged = false
                        }
                    }
                }
                Item {
                    width: parent.width; height: 14
                    Text { anchors.left: parent.left; text: StateStore.fmtTime(StateStore.trackPos); color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                    Text { anchors.right: parent.right; text: StateStore.fmtTime(StateStore.trackLen); color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                }
            }

            
        }

        Item {
            width: 125; height: 130
            anchors.verticalCenter: parent.verticalCenter

            Canvas {
                    readonly property color liveThemeAcc: StateStore.accent
                    onLiveThemeAccChanged: requestPaint()
                id: catCanvas
                anchors.fill: parent
                property bool tap: mediaRoot.pawDown && StateStore.isPlaying
                onTapChanged: requestPaint()
                Component.onCompleted: requestPaint()

                onPaint: {
                    let ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.save()
                    ctx.translate(10, 18)
                    ctx.rotate(0.14)

                    ctx.strokeStyle = StateStore.accent; ctx.lineWidth = 2.2
                    ctx.beginPath(); ctx.moveTo(-4, 72); ctx.lineTo(106, 72); ctx.stroke()

                    ctx.fillStyle = "#f4f4f5"; ctx.strokeStyle = "#18181b"; ctx.lineWidth = 2.5
                    ctx.beginPath()
                    ctx.moveTo(8, 71); ctx.quadraticCurveTo(6, 38, 22, 34)
                    ctx.lineTo(26, 16); ctx.lineTo(42, 28)
                    ctx.quadraticCurveTo(54, 25, 66, 28)
                    ctx.lineTo(82, 16); ctx.lineTo(86, 34)
                    ctx.quadraticCurveTo(102, 40, 98, 71)
                    ctx.closePath(); ctx.fill(); ctx.stroke()

                    ctx.fillStyle = "#18181b"
                    ctx.beginPath(); ctx.arc(38, 46, 2.5, 0, Math.PI * 2); ctx.fill()
                    ctx.beginPath(); ctx.arc(68, 46, 2.5, 0, Math.PI * 2); ctx.fill()

                    ctx.strokeStyle = "#18181b"; ctx.lineWidth = 2
                    ctx.beginPath()
                    ctx.moveTo(47, 50); ctx.quadraticCurveTo(50, 54, 53, 50)
                    ctx.quadraticCurveTo(56, 54, 59, 50); ctx.stroke()

                    ctx.fillStyle = "#f4f4f5"
                    ctx.beginPath()
                    if (!tap) ctx.ellipse(12, 56, 16, 11)
                    else ctx.ellipse(12, 66, 16, 12)
                    ctx.fill(); ctx.stroke()

                    ctx.beginPath()
                    if (tap) {
                        ctx.ellipse(72, 67, 17, 12); ctx.fill(); ctx.stroke()
                        ctx.strokeStyle = StateStore.accent; ctx.lineWidth = 2
                        ctx.beginPath()
                        ctx.moveTo(74, 83); ctx.lineTo(70, 89)
                        ctx.moveTo(81, 84); ctx.lineTo(81, 91)
                        ctx.moveTo(88, 83); ctx.lineTo(92, 89)
                        ctx.stroke()
                    } else {
                        ctx.ellipse(74, 55, 16, 11); ctx.fill(); ctx.stroke()
                    }
                    ctx.restore()
                }
            }
        }
}
}
