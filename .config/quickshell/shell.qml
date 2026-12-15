import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root
    property string trackTitle: (root.uiLang === "en" ? "No active track" : "Нет активного трека")
    property bool isPlaying: false
    property string uiLang: "ru"
    function fmtTopDate(d) {
        var daysRu = ["Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб"]
        var daysEn = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        var monRu = ["Янв", "Фев", "Мар", "Апр", "Май", "Июн", "Июл", "Авг", "Сен", "Окт", "Ноя", "Дек"]
        var monEn = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        var hh = (d.getHours()<10?"0":"")+d.getHours()
        var mm = (d.getMinutes()<10?"0":"")+d.getMinutes()
        var dw = root.uiLang === "en" ? daysEn[d.getDay()] : daysRu[d.getDay()]
        var mn = root.uiLang === "en" ? monEn[d.getMonth()] : monRu[d.getMonth()]
        return hh + ":" + mm + "  •  " + dw + " " + d.getDate() + " " + mn
    }
    Process {
        id: langFileProc
        command: ["cat", Quickshell.env("HOME") + "/.config/quickshell/ui_lang"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var v = this.text.trim()
                if (v === "en" || v === "ru") root.uiLang = v
            }
        }
    }

    property var wsMap: ({})
    property string currentLayout: "EN"
    property bool firstLangCheck: true
    property bool showLangOsd: false

    readonly property color m3Surface: "#f723201f"
    readonly property color m3Card: "#2d2929"
    readonly property color m3CardHover: "#3a3534"
    readonly property color m3Primary: "#ffb4ab"
    readonly property color m3OnPrimary: "#38211e"
    readonly property color m3OnSurface: "#ede0e2"
    readonly property color m3Subtext: "#9c8d90"
    readonly property color m3Outline: "#2effb4ab"

    Process {
        id: wsProc
        command: ["niri", "msg", "-j", "workspaces"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var arr = JSON.parse(this.text)
                    var byOut = {}
                    for (var i = 0; i < arr.length; i++) {
                        var o = arr[i].output
                        if (!o) continue
                        if (!byOut[o]) byOut[o] = []
                        byOut[o].push(arr[i])
                    }
                    var nextMap = Object.assign({}, root.wsMap)
                    for (var o in byOut) {
                        byOut[o].sort(function(a, b) { return a.idx - b.idx })
                        for (var j = 0; j < byOut[o].length; j++) {
                            if (byOut[o][j].is_active) {
                                nextMap[o] = Math.min(5, j + 1)
                                break
                            }
                        }
                    }
                    root.wsMap = nextMap
                } catch (e) {}
            }
        }
    }

    Process {
        id: langProc
        command: ["niri", "msg", "keyboard-layouts"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    if (lines[i].indexOf("*") !== -1) {
                        var nextLang = (lines[i].toLowerCase().indexOf("rus") !== -1) ? "RU" : "EN"
                        if (root.firstLangCheck) {
                            root.currentLayout = nextLang
                            root.firstLangCheck = false
                        } else if (root.currentLayout !== nextLang) {
                            root.currentLayout = nextLang
                            root.showLangOsd = true
                            osdHideTimer.restart()
                        }
                        break
                    }
                }
            }
        }
    }

    Timer {
        interval: 80
        running: true
        repeat: true
        onTriggered: {
            wsProc.running = true
            langProc.running = true
        }
    }

    Process {
        id: mediaProc
        command: ["sh", "-c", "playerctl status 2>/dev/null; playerctl metadata title 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                root.isPlaying = (lines[0] === "Playing")
                root.trackTitle = (lines.length > 1 && lines[1] !== "") ? lines[1] : (root.uiLang === "en" ? "No active track" : "Нет активного трека")
            }
        }
    }
    Timer { interval: 600; running: true; repeat: true; onTriggered: mediaProc.running = true }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; left: true }
            margins { top: 8; left: 10 }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            color: "transparent"
            implicitWidth: 270
            implicitHeight: 40

            Row {
                spacing: 6

                Rectangle {
                    width: 38; height: 34; radius: 14
                    color: logoArea.containsMouse ? root.m3CardHover : root.m3Surface
                    border.color: root.m3Outline; border.width: 1
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Image {
                        anchors.centerIn: parent
                        width: 18; height: 18
                        source: "file:///usr/share/icons/cachyos.svg"
                    }
                    MouseArea {
                        id: logoArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/open_about.sh"])
                    }
                }

                Rectangle {
                    width: 172; height: 34; radius: 14
                    color: root.m3Surface
                    border.color: root.m3Outline; border.width: 1

                    Rectangle {
                        width: 28; height: 24; radius: 11
                        color: root.m3Primary
                        anchors.verticalCenter: parent.verticalCenter
                        property int curWs: root.wsMap[modelData.name] || 1
                        x: 8 + (curWs - 1) * 32

                        Behavior on x {
                            NumberAnimation {
                                duration: 280
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.15
                            }
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Repeater {
                            model: 5
                            Item {
                                width: 28; height: 24
                                property int wsNum: index + 1
                                property bool isActive: (root.wsMap[modelData.name] || 1) === wsNum

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.wsNum
                                    font.family: "FiraCode Nerd Font"
                                    font.pixelSize: 13
                                    font.bold: true
                                    color: parent.isActive ? "#ffffff" : root.m3OnSurface
                                    Behavior on color { ColorAnimation { duration: 180 } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(parent.wsNum)])
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    id: langPill
                    width: 44; height: 34; radius: 14
                    color: root.m3Surface
                    border.color: root.m3Outline; border.width: 1

                    SequentialAnimation {
                        NumberAnimation { target: langPill; property: "scale"; to: 1.18; duration: 110; easing.type: Easing.OutQuad }
                        NumberAnimation { target: langPill; property: "scale"; to: 1.0; duration: 220; easing.type: Easing.OutBack }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.currentLayout
                        color: root.m3Primary
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Quickshell.execDetached(["niri", "msg", "action", "switch-layout", "next"])
                    }
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true }
            margins { top: 8 }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            color: "transparent"
            implicitWidth: 350
            implicitHeight: 375
            mask: Region { item: island }

            Rectangle {
                id: island
                property bool expanded: hoverHandler.hovered
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: expanded ? 340 : (clockText.implicitWidth + 32)
                height: expanded ? 365 : 34
                radius: expanded ? 24 : 14
                color: root.m3Surface
                border.color: root.m3Outline
                border.width: 1
                clip: true

                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }

                HoverHandler { id: hoverHandler }

                Text {
                    id: clockText
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 34
                    verticalAlignment: Text.AlignVCenter
                    color: root.m3OnSurface
                    font.family: "FiraCode Nerd Font"
                    font.pixelSize: 13
                    font.bold: true
                    text: root.fmtTopDate(new Date())
                    Timer { interval: 1000; running: true; repeat: true; onTriggered: clockText.text = root.fmtTopDate(new Date()) }
                }

                Column {
                    anchors.top: parent.top; anchors.topMargin: 44; anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 16; anchors.rightMargin: 16; spacing: 12
                    opacity: island.expanded ? 1 : 0; visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

                    RowLayout {
                        width: parent.width; spacing: 8
                        Repeater {
model: [
{ label: root.uiLang === "en" ? " Kitty" : " Китти", cmd: ["kitty"] },
{ label: root.uiLang === "en" ? " Reboot" : " Ребут", cmd: ["systemctl", "reboot"] },
{ label: root.uiLang === "en" ? " Lock" : " Блок", cmd: ["sh", "-c", "~/.config/quickshell/update_lock.sh && hyprlock"] },
{ label: root.uiLang === "en" ? "⏻ Off" : "⏻ Выкл", cmd: ["systemctl", "poweroff"] }
]
Rectangle {
Layout.fillWidth: true; height: 44; radius: 16
color: btnArea.containsMouse ? root.m3CardHover : root.m3Card
Behavior on color { ColorAnimation { duration: 150 } }
Text { anchors.centerIn: parent; text: modelData.label; color: root.m3Primary; font.family: "FiraCode Nerd Font"; font.pixelSize: 11; font.bold: true }
MouseArea { id: btnArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(modelData.cmd) }
}
}
}
Rectangle {
width: parent.width; height: 68; radius: 18; color: root.m3Card
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 12; spacing: 10
ColumnLayout {
Layout.fillWidth: true; spacing: 2
Text { text: root.uiLang === "en" ? "Now playing" : "Сейчас играет"; color: root.m3Primary; font.family: "FiraCode Nerd Font"; font.pixelSize: 10; font.bold: true }
Text { Layout.fillWidth: true; text: root.trackTitle; color: root.m3OnSurface; font.family: "FiraCode Nerd Font"; font.pixelSize: 12; font.bold: true; elide: Text.ElideRight }
}
Row {
spacing: 8
Rectangle {
anchors.verticalCenter: parent.verticalCenter
width: 32; height: 32; radius: 16
color: prevArea.containsMouse ? root.m3PrimaryContainer : root.m3CardHover
Behavior on color { ColorAnimation { duration: 150 } }
Text { anchors.centerIn: parent; text: "⏮"; color: prevArea.containsMouse ? root.m3Primary : root.m3OnSurface; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
MouseArea { id: prevArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["playerctl", "previous"]) }
}
Rectangle {
anchors.verticalCenter: parent.verticalCenter
width: 38; height: 38; radius: root.isPlaying ? 19 : 13; color: root.m3Primary
scale: playArea.pressed ? 0.88 : 1.0
Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
Text { anchors.centerIn: parent; text: root.isPlaying ? "" : ""; color: root.m3OnPrimary; font.family: "FiraCode Nerd Font"; font.pixelSize: 15; font.bold: true }
MouseArea { id: playArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.isPlaying = !root.isPlaying; Quickshell.execDetached(["playerctl", "play-pause"]); mediaSyncTimer.restart() } }
}
Timer { id: mediaSyncTimer; interval: 350; onTriggered: mediaProc.running = true }
Rectangle {
anchors.verticalCenter: parent.verticalCenter
width: 32; height: 32; radius: 16
color: nextArea.containsMouse ? root.m3PrimaryContainer : root.m3CardHover
Behavior on color { ColorAnimation { duration: 150 } }
Text { anchors.centerIn: parent; text: "⏭"; color: nextArea.containsMouse ? root.m3Primary : root.m3OnSurface; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
MouseArea { id: nextArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["playerctl", "next"]) }
}
}
}
}
Rectangle {
width: parent.width; height: 176; radius: 18; color: root.m3Card
Grid {
anchors.centerIn: parent; columns: 7; columnSpacing: 10; rowSpacing: 4
property var now: new Date()
property int today: now.getDate()
property int daysInMonth: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
property int firstDayOffset: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() + 6) % 7
Repeater { model: (root.uiLang === "en" ? ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"] : ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]); Text { text: modelData; color: root.m3Primary; font.family: "FiraCode Nerd Font"; font.pixelSize: 11; font.bold: true; horizontalAlignment: Text.AlignHCenter; width: 26; height: 20; verticalAlignment: Text.AlignVCenter } }
Repeater {
model: parent.firstDayOffset + parent.daysInMonth
Rectangle {
property int dayNum: index - parent.firstDayOffset + 1
property bool isToday: dayNum === parent.today
width: 26; height: 22; radius: 11
color: isToday ? root.m3Primary : "transparent"
Text { anchors.centerIn: parent; text: parent.dayNum > 0 ? parent.dayNum : ""; color: parent.isToday ? root.m3OnPrimary : root.m3OnSurface; font.family: "FiraCode Nerd Font"; font.pixelSize: 11; font.bold: parent.isToday }
}
}
}
}
}
}
}
}

    // УВЕДОМЛЕНИЯ MATERIAL 3 С АНИМАЦИЕЙ ВЫЕЗДА
    property bool mcShow: false
    property string mcTitle: ""
    property string mcBody: ""
    property string mcApp: ""

    NotificationServer {
        id: notifServer
        keepOnReload: false
        onNotification: (n) => {
            n.tracked = true
            root.mcApp = n.appName || (root.uiLang === "en" ? "Notification" : "Уведомление")
            root.mcTitle = n.summary || ""
            root.mcBody = n.body || ""
            root.mcShow = true
            mcHideTimer.restart()
        }
    }

    Timer {
        id: mcHideTimer
        interval: 4500
        onTriggered: root.mcShow = false
    }

    PanelWindow {
        anchors { top: true; right: true }
        margins { top: 10; right: 14 }
        implicitWidth: 330
        implicitHeight: 84
        WlrLayershell.layer: WlrLayer.Overlay
        color: "transparent"
        visible: root.mcShow || mcToast.x < 335

        Rectangle {
            id: mcToast
            width: 320
            height: 72
            radius: 18
            x: root.mcShow ? 0 : 340
            color: root.m3Surface
            border.color: root.m3Outline
            border.width: 1

            Behavior on x { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 42
                    Layout.preferredHeight: 42
                    radius: 14
                    color: root.m3CardHover
                    Text {
                        anchors.centerIn: parent
                        text: ""
                        color: root.m3Primary
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 17
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: root.mcApp
                        color: root.m3Primary
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 10
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: root.mcTitle
                        color: root.m3OnSurface
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: root.mcBody
                        color: root.m3OnSurface
                        opacity: 0.75
                        font.family: "FiraCode Nerd Font"
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        visible: root.mcBody !== ""
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    mcHideTimer.stop()
                    root.mcShow = false
                }
            }
        }
    }
}
