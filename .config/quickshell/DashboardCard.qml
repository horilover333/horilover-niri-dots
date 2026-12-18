import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Rectangle {
    id: card
    property var targetScreen: null
    width: 590; height: 315; radius: StateStore.cornerRadius
    color: StateStore.surfaceCard
    border.width: 1; border.color: StateStore.surfaceHigh
    clip: true

    property int activeTab: 0
    signal openPowerMenu()
    property bool apiOpen: false
    property string localAvatar: "file:///home/infinityx/.config/quickshell/avatar.png"
    property bool hasAvatar: false

    Component.onCompleted: checkAv.running = true

    Process {
        id: checkAv
        command: ["sh", "-c", "test -f ~/.config/quickshell/avatar.png && echo yes || echo no"]
        stdout: StdioCollector {
            onStreamFinished: card.hasAvatar = (text.trim() === "yes")
        }
    }

    Process {
        id: pickAvProc
        property var args: ["python3", "/home/infinityx/.config/quickshell/pick_avatar.py"]
        command: pickAvProc.args
        stdout: StdioCollector {
            onStreamFinished: {
                let r = text.trim()
                if (r === "ok") {
                    card.localAvatar = "file:///home/infinityx/.config/quickshell/avatar.png?t=" + Date.now()
                    card.hasAvatar = true
                } else if (r === "reset") {
                    card.hasAvatar = false
                }
            }
        }
    }

    Item {
        anchors.top: tabsRow.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: tabsRow.width; height: 42
        Rectangle {
            y: 40; width: 52; height: 2; radius: 1; color: StateStore.accent
            x: card.activeTab * (96 + 28) + 22
            Behavior on x { SpringAnimation { spring: 4.5; damping: 0.35; mass: 0.6 } }
        }
    }

    Row {
        id: tabsRow
        anchors.top: parent.top; anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 28

        Repeater {
            model: [
                { icon: "", ru: "Главная", en: "Home" },
                { icon: "", ru: "Медиа", en: "Media" },
                { icon: "", ru: "Система", en: "System" },
                { icon: "", ru: "Столы", en: "Workspaces" }
            ]
            Item {
                width: 96; height: 42
                Column {
                    anchors.centerIn: parent; spacing: 3
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.icon; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
                        color: card.activeTab === index ? StateStore.accent : "#a1a1aa"
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: StateStore.tr(modelData.ru, modelData.en); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true
                        color: card.activeTab === index ? StateStore.accent : "#a1a1aa"
                    }
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: card.activeTab = index
                }
            }
        }
    }

    MediaTab {
        y: 62; width: 562; height: 238
        x: 14 + (card.activeTab === 1 ? 0 : (card.activeTab < 1 ? 45 : -45))
        opacity: card.activeTab === 1 ? 1 : 0
        visible: opacity > 0.01
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 190 } }
    }

    PerformanceTab {
        y: 62; width: 562; height: 238
        x: 14 + (card.activeTab === 2 ? 0 : (card.activeTab < 2 ? 45 : -45))
        opacity: card.activeTab === 2 ? 1 : 0
        visible: opacity > 0.01
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 190 } }
    }

    WorkspacesTab {
        y: 62; width: 562; height: 238
        x: 14 + (card.activeTab === 3 ? 0 : -45)
        opacity: card.activeTab === 3 ? 1 : 0
        visible: opacity > 0.01
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 190 } }
    }

    Item {
        y: 64; width: 562; height: 236
        z: card.activeTab === 0 ? 10 : 0
        x: 14 + (card.activeTab === 0 ? 0 : -45)
        opacity: card.activeTab === 0 ? 1 : 0
        visible: opacity > 0.01
        Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 190 } }

        // 1. Погода
        Rectangle {
            x: 0; y: 0; width: 155; height: 82; radius: Math.min(20, StateStore.cardRadius); color: StateStore.surfaceHigh
            Row {
                anchors.centerIn: parent; spacing: 12
                Text { text: StateStore.weatherIcon; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 26; anchors.verticalCenter: parent.verticalCenter }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { text: StateStore.weatherTemp; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18; font.bold: true }
                    Text { text: StateStore.weatherDesc; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: StateStore.weatherDesc.length > 10 ? 10 : 11; width: 76; elide: Text.ElideRight }
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: card.apiOpen = true
            }
        }

        // 2. Профиль с кликабельным кружком аватарки (1:1 до 5 МБ)
        Rectangle {
            x: 165; y: 0; width: 245; height: 82; radius: 14; color: StateStore.surfaceHigh
            Row {
                anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 14; spacing: 14
                Rectangle {
                    width: 52; height: 52; radius: 26; color: StateStore.surfaceHigh
                    border.width: avArea.containsMouse ? 2 : (card.hasAvatar ? 1 : 0)
                    border.color: StateStore.accent

                    Image {
                        id: dashAvSrc
                        anchors.fill: parent; anchors.margins: 2
                        source: StateStore.avatarUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: false
                        smooth: true; cache: false
                    }
                    Rectangle {
                        id: dashAvMask
                        anchors.fill: parent; anchors.margins: 2
                        radius: 24; visible: false; layer.enabled: true
                    }
                    MultiEffect {
                        anchors.fill: dashAvSrc
                        source: dashAvSrc
                        visible: card.hasAvatar
                        maskEnabled: true
                        maskSource: dashAvMask
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !card.hasAvatar
                        text: "\uf303"; color: StateStore.accent
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 22
                    }

                    Rectangle {
                        anchors.fill: parent; radius: 26; color: "#aa18181b"
                        opacity: avArea.containsMouse ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        Text { anchors.centerIn: parent; text: "\uf030"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 }
                    }

                    Rectangle {
                        anchors.fill: parent; anchors.margins: 2
                        radius: width / 2
                        color: "#80000000"
                        opacity: avArea.containsMouse ? 1.0 : 0.0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Text {
                            anchors.centerIn: parent
                            text: ""
                            color: "#ffffff"
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
                        }
                    }

                    MouseArea {
                        id: avArea; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) StateStore.pickAvatar(true)
                            else StateStore.pickAvatar(false)
                        }
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter; spacing: 3
                    Text { text: "\uf303  CachyOS Linux"; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true }
                    Text { text: "\uf359  Niri Wayland"; color: "#d4d4d8"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                    Text { text: "\uf017  " + StateStore.uptimeStr; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; width: 155; elide: Text.ElideRight }
                }
            }
        }

        // 3. Вертикальные часы
        Rectangle {
            x: 0; y: 92; width: 64; height: 142; radius: 14; color: StateStore.surfaceHigh
            Column {
                anchors.centerIn: parent; spacing: 4
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(StateStore.now, "HH"); color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 20; font.bold: true }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "•••"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(StateStore.now, "mm"); color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 20; font.bold: true }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: (StateStore.lang === "en" ? ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"] : ["Вс","Пн","Вт","Ср","Чт","Пт","Сб"])[StateStore.now.getDay()] + ', ' + StateStore.now.getDate(); color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
            }
        }
        // 4. Календарь
        Rectangle {
            x: 74; y: 92; width: 256; height: 142; radius: 14; color: StateStore.surfaceHigh
            Grid {
                anchors.centerIn: parent; columns: 7; rowSpacing: 3; columnSpacing: 8
                Repeater {
                    model: (StateStore.lang === "en" ? ["Mo","Tu","We","Th","Fr","Sa","Su"] : ["Пн","Вт","Ср","Чт","Пт","Сб","Вс"])
                    Text { text: modelData; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: true; horizontalAlignment: Text.AlignHCenter; width: 24 }
                }
                Repeater {
                    model: {
                        let d = StateStore.now
                        let first = new Date(d.getFullYear(), d.getMonth(), 1).getDay()
                        let offset = (first === 0 ? 6 : first - 1)
                        let days = new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
                        let arr = []
                        for (let i = 0; i < offset; i++) arr.push("")
                        for (let i = 1; i <= days; i++) arr.push(String(i))
                        while (arr.length < 35) arr.push("")
                        return arr.slice(0, 35)
                    }
                    Rectangle {
                        width: 24; height: 18; radius: 9
                        property bool isToday: modelData === String(StateStore.now.getDate())
                        color: isToday ? StateStore.accent : "transparent"
                        Text {
                            anchors.centerIn: parent; text: modelData
                            color: isToday ? "#18181b" : "#e4e4e7"
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: isToday
                        }
                    }
                }
            }
        }

        // 5. Три столбика (CPU, RAM, Звук со скроллом)
        Rectangle {
            x: 340; y: 92; width: 70; height: 142; radius: 14; color: StateStore.surfaceHigh
            Row {
                anchors.centerIn: parent; spacing: 8
                Column {
                    spacing: 6
                    Rectangle {
                        width: 10; height: 96; radius: 5; color: StateStore.pillActive
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: 5
                            height: Math.max(8, Math.round(parent.height * ((parseInt(StateStore.cpuUsage) || 5) / 100)))
                            color: StateStore.accent
                            Behavior on height { NumberAnimation { duration: 250 } }
                        }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\uf4bc"; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                }
                Column {
                    spacing: 6
                    Rectangle {
                        width: 10; height: 96; radius: 5; color: StateStore.pillActive
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: 5
                            height: Math.max(8, Math.round(parent.height * (Math.min(100, ((parseFloat(StateStore.memUsage) || 4) / 32 * 100)) / 100)))
                            color: StateStore.accent
                            Behavior on height { NumberAnimation { duration: 250 } }
                        }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\uf1c0"; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                }
                Column {
                    spacing: 6
                    Rectangle {
                        id: volTrack
                        width: 12; height: 96; radius: 6; color: StateStore.pillActive
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: 6
                            height: StateStore.isMuted ? 6 : Math.max(6, Math.round(parent.height * (StateStore.volInt / 100)))
                            color: StateStore.isMuted ? "#71717a" : StateStore.accent
                            Behavior on height { NumberAnimation { duration: 80 } }
                        }
                        MouseArea {
                            anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPressed: mouse => {
                                if (mouse.button === Qt.RightButton) StateStore.toggleMute()
                                else StateStore.setVolume(100 - (mouse.y / volTrack.height) * 100)
                            }
                            onPositionChanged: mouse => {
                                if (pressed && (mouse.buttons & Qt.LeftButton)) StateStore.setVolume(100 - (mouse.y / volTrack.height) * 100)
                            }
                            onWheel: wheel => StateStore.changeVolume(wheel.angleDelta.y > 0 ? 5 : -5)
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: StateStore.isMuted ? "\uf026" : "\uf028"
                        color: StateStore.isMuted ? "#71717a" : StateStore.accent
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                    }
                }
            }
        }

        // 6. Мини-плеер с анимациями Material 3
        Rectangle {
            x: 420; y: 0; width: 142; height: 234; radius: 14; color: StateStore.surfaceHigh
            Column {
                anchors.centerIn: parent; spacing: 10; width: 124
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 84; height: 84
                    Rectangle {
                        id: pulseRing
                        anchors.centerIn: parent; width: 80; height: 80; radius: 40
                        color: "transparent"; border.width: 2; border.color: StateStore.accent
                        opacity: StateStore.isPlaying ? 0.35 : 0.0
                        scale: 1.0
                        SequentialAnimation {
                            running: StateStore.isPlaying
                            loops: Animation.Infinite
                            ParallelAnimation {
                                NumberAnimation { target: pulseRing; property: "scale"; from: 1.0; to: 1.16; duration: 950; easing.type: Easing.OutCubic }
                                NumberAnimation { target: pulseRing; property: "opacity"; from: 0.45; to: 0.0; duration: 950; easing.type: Easing.OutCubic }
                            }
                        }
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 80; height: 80; radius: 40; color: StateStore.surfaceHigh
                        border.width: 2; border.color: StateStore.accent
                        scale: StateStore.isPlaying ? 1.03 : 0.98
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                        Text {
                            id: musicNote
                            anchors.centerIn: parent; text: ""; color: StateStore.accent
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 28
                            rotation: 0
                            SequentialAnimation {
                                running: StateStore.isPlaying
                                loops: Animation.Infinite
                                NumberAnimation { target: musicNote; property: "rotation"; to: -8; duration: 600; easing.type: Easing.InOutSine }
                                NumberAnimation { target: musicNote; property: "rotation"; to: 8; duration: 1200; easing.type: Easing.InOutSine }
                                NumberAnimation { target: musicNote; property: "rotation"; to: 0; duration: 600; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
                Column {
                    id: trackMetaCol
                    width: parent.width; spacing: 2
                    property string curTitle: StateStore.trackTitle
                    onCurTitleChanged: trackFadeAnim.restart()
                    transform: Translate { id: trackSlideTr; y: 0 }
                    SequentialAnimation {
                        id: trackFadeAnim
                        ParallelAnimation {
                            NumberAnimation { target: trackMetaCol; property: "opacity"; from: 0.35; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
                            NumberAnimation { target: trackSlideTr; property: "y"; from: 6; to: 0; duration: 240; easing.type: Easing.OutQuint }
                        }
                    }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: StateStore.trackTitle; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight }
                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: StateStore.trackArtist; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; elide: Text.ElideRight }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
                    Rectangle {
                        width: 30; height: 30; radius: 15
                        color: prevArea.containsMouse ? StateStore.pillActive : "transparent"
                        scale: prevArea.pressed ? 0.86 : (prevArea.containsMouse ? 1.08 : 1.0)
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: ""; color: "#e4e4e7"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                        MouseArea { id: prevArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.prevTrack() }
                    }
                    Rectangle {
                        width: 36; height: 36; radius: StateStore.isPlaying ? 12 : 18
                        color: playArea.containsMouse ? StateStore.accent : StateStore.pillActive
                        scale: playArea.pressed ? 0.88 : (playArea.containsMouse ? 1.07 : 1.0)
                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Text {
                            anchors.centerIn: parent; anchors.horizontalCenterOffset: StateStore.isPlaying ? 0 : 1
                            text: StateStore.isPlaying ? "" : ""
                            color: playArea.containsMouse ? "#18181b" : StateStore.accent
                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14
                        }
                        MouseArea { id: playArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.togglePlay() }
                    }
                    Rectangle {
                        width: 30; height: 30; radius: 15
                        color: nextArea.containsMouse ? StateStore.pillActive : "transparent"
                        scale: nextArea.pressed ? 0.86 : (nextArea.containsMouse ? 1.08 : 1.0)
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: ""; color: "#e4e4e7"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                        MouseArea { id: nextArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: StateStore.nextTrack() }
                    }
                }
            }
        }
    }

    WeatherApiOverlay { hostCard: card }

    // Кнопка меню питания справа от вкладки «Столы»
    Rectangle {
        z: 20; width: 34; height: 34; radius: 13
        anchors.verticalCenter: tabsRow.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 16
        color: pwrHover.containsMouse ? StateStore.pillActive : StateStore.surfaceHigh
        border.width: 1
        border.color: pwrHover.containsMouse ? StateStore.accent : StateStore.pillActive
        scale: pwrHover.pressed ? 0.91 : (pwrHover.containsMouse ? 1.06 : 1.0)

        Behavior on color { ColorAnimation { duration: 130 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

        Text {
            anchors.centerIn: parent
            text: ""
            color: pwrHover.containsMouse ? StateStore.fgPillActive : StateStore.accent
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 15
        }

        MouseArea {
            id: pwrHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: { StateStore.activeScreen = card.targetScreen ? card.targetScreen : Quickshell.screens[0]; StateStore.powerOpen = true }
        }
    }

}
