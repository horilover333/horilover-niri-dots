import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root
    property int tab: 0
    property string lockClock: "pixel_stack"
    property string lockColor: "#ffb4ab"
    property int corner: 18
    property int gaps: 10
    property string theme: "m3"
    property string accent: "#ffb4ab"
    property alias accentCol: root.accent
    property string uiLang: "ru"
    function tr(ru, en) { return root.uiLang === "en" ? en : ru }
    property var savedColors: ["#ffb4ab", "#a8c7fa", "#a8dab5", "#d0bcff", "#fde293", "#f28b82", "#8ab4f8"]
    Process {
        id: uiLangLoadProc
        command: ["sh", "-c", "cat ' + Quickshell.env("HOME") + '/.config/quickshell/ui_lang 2>/dev/null || echo ru"]
        stdout: StdioCollector { onStreamFinished: { var v = this.text.trim(); if (v === "en" || v === "ru") root.uiLang = v } }
    }
    property string cpuName: "Загрузка..."
    property string gpuName: "Загрузка..."
    property string ramInfo: "..."
    property string kernelVer: "..."
    property string uptimeStr: "..."
    property string diskInfo: "..."
    property real diskPct: 0.3
    property string ipInfo: "..."
    property var wallpapers: []
    property int outVol: 50
    property bool outMuted: false
    property int inVol: 50
    property bool inMuted: false
    property bool btOn: false
    property bool btScanning: false
    property var btDevices: []
    property var bindList: []
    property string recordingId: ""
    property bool recordingNew: false
    property string newBindKey: "Mod+T"
    property var outputs: []
    property int selOutIdx: 0
    property var outBrightness: ({ "DP-2": 100, "HDMI-A-1": 100 })
    function curBright() { var n = root.outputs.length > root.selOutIdx ? root.outputs[root.selOutIdx].name : "DP-2"; return root.outBrightness[n] !== undefined ? root.outBrightness[n] : 100 }
    property bool nightLight: false
    property string pingMs: "—"
    property var autostartList: []
    property string powerProfile: "balanced"

    readonly property color cSurf: theme === "glass" ? "#99141923" : (theme === "stock" ? "#f51e1e1e" : "#f71d191e")
    readonly property color cSide: theme === "glass" ? "#b30f131b" : (theme === "stock" ? "#161616" : "#151216")
    readonly property color cCard: theme === "glass" ? "#801e2636" : (theme === "stock" ? "#2a2a2a" : "#2c262e")
    readonly property color cHover: theme === "glass" ? "#992a354b" : (theme === "stock" ? "#383838" : "#3a343b")
    readonly property color cPrim: theme === "stock" ? "#e4e4e7" : "#ffb4ab"
    readonly property color cOnPrim: theme === "glass" ? "#082f49" : (theme === "stock" ? "#18181b" : "#3b090d")
    readonly property color cCont: theme === "glass" ? "#660284c7" : (theme === "stock" ? "#3f3f46" : "#5c3f43")
    readonly property color cText: theme === "glass" ? "#f8fafc" : (theme === "stock" ? "#f4f4f5" : "#ffffff")
    readonly property color cSub: theme === "glass" ? "#94a3b8" : (theme === "stock" ? "#a1a1aa" : "#9c8d90")
    readonly property color cOut: theme === "glass" ? "#66ffffff" : (theme === "stock" ? "#33ffffff" : "#2effb4ab")

    function formatNiriKey(event) {
        var ignored = [Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Control, Qt.Key_Shift, Qt.Key_Alt, Qt.Key_Meta]
        if (ignored.indexOf(event.key) !== -1) return ""
        var mods = []
        if (event.modifiers & Qt.MetaModifier) mods.push("Mod")
        if (event.modifiers & Qt.ControlModifier) mods.push("Ctrl")
        if (event.modifiers & Qt.AltModifier) mods.push("Alt")
        if (event.modifiers & Qt.ShiftModifier) mods.push("Shift")
        var k = ""
        if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) k = String.fromCharCode(event.key)
        else if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) k = String.fromCharCode(event.key)
        else if (event.key === Qt.Key_Space) k = "Space"
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) k = "Return"
        else if (event.key === Qt.Key_Tab) k = "Tab"
        else if (event.key === Qt.Key_Backspace) k = "BackSpace"
        else if (event.key === Qt.Key_Delete) k = "Delete"
        else if (event.key === Qt.Key_Left) k = "Left"
        else if (event.key === Qt.Key_Right) k = "Right"
        else if (event.key === Qt.Key_Up) k = "Up"
        else if (event.key === Qt.Key_Down) k = "Down"
        else if (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12) k = "F" + (event.key - Qt.Key_F1 + 1)
        else if (event.text && event.text.trim() !== "") k = event.text.toUpperCase()
        if (k === "") return ""
        mods.push(k)
        return mods.join("+")
    }

    Process {
        id: outProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                var res = []
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split("|")
                    if (p.length >= 6) res.push({ name: p[0], curMode: p[1], px: parseInt(p[2]), py: parseInt(p[3]), lw: parseInt(p[4]), modes: p[5].split(",") })
                }
                root.outputs = res
            }
        }
    }

    Process {
        id: asProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py", "autostart"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                var res = []
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split("|")
                    if (p.length >= 3) res.push({ id: p[0], title: p[1], active: p[2] === "1", custom: p.length >= 4 && p[3] === "1" })
                }
                root.autostartList = res
            }
        }
    }

    Timer { id: outRefreshTimer; interval: 250; onTriggered: outProc.running = true }
    Timer { id: asRefreshTimer; interval: 200; onTriggered: asProc.running = true }

    Process {
        id: bindReadProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/bind_tool.py", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                var res = []
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split("|")
                    if (p.length >= 3) res.push({ id: p[0], desc: p[1], key: p[2] })
                }
                root.bindList = res
            }
        }
    }

    Process {
        id: initProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/device_info.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = this.text.trim().split("\n")
                if (l.length >= 1) root.cpuName = l[0]
                if (l.length >= 2) root.gpuName = l[1]
                if (l.length >= 3) root.ramInfo = l[2]
                if (l.length >= 4) root.kernelVer = l[3]
                if (l.length >= 5) root.uptimeStr = l[4]
                if (l.length >= 6 && l[5].indexOf("|") !== -1) {
                    var dp = l[5].split("|")
                    root.diskInfo = dp[0]
                    root.diskPct = parseFloat(dp[1])
                }
                if (l.length >= 7 && l[6] !== "") root.ipInfo = l[6].trim()
                if (l.length >= 8 && l[7] !== "") root.theme = l[7].trim()
                if (l.length >= 9 && l[8] !== "") root.accent = l[8].trim()
                if (l.length >= 10 && l[9] !== "") root.powerProfile = l[9].trim()
            }
        }
    }

    Process {
        id: wallProc
        command: ["sh", "-c", "find ' + Quickshell.env("HOME") + '/Pictures/wallpapers -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = this.text.trim().split("\n")
                var arr = []
                for (var i = 0; i < l.length; i++) if (l[i] !== "") arr.push(l[i])
                root.wallpapers = arr
            }
        }
    }

    Process {
        id: audioBtProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@; wpctl get-volume @DEFAULT_AUDIO_SOURCE@; bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo BT_ON || echo BT_OFF"]
        stdout: StdioCollector {
            onStreamFinished: {
                var l = this.text.trim().split("\n")
                if (l.length >= 1) {
                    var m1 = l[0].match(/([0-9.]+)/)
                    if (m1) root.outVol = Math.round(parseFloat(m1[1]) * 100)
                    root.outMuted = l[0].indexOf("MUTED") !== -1
                }
                if (l.length >= 2) {
                    var m2 = l[1].match(/([0-9.]+)/)
                    if (m2) root.inVol = Math.round(parseFloat(m2[1]) * 100)
                    root.inMuted = l[1].indexOf("MUTED") !== -1
                }
                if (l.length >= 3) {
                    root.btOn = (l[2].trim() === "BT_ON")
                    if (root.btOn) btListProc.running = true
                }
            }
        }
    }

    Process {
        id: btListProc
        command: ["sh", "-c", "python3 -c \"\nimport subprocess\ndef run(cmd):\n    try: return subprocess.check_output(cmd, shell=True, text=True)\n    except: return ''\npaired = {l.split()[1] for l in run('bluetoothctl devices Paired').splitlines() if len(l.split())>=2}\nconn = {l.split()[1] for l in run('bluetoothctl devices Connected').splitlines() if len(l.split())>=2}\nseen = set()\nfor l in run('bluetoothctl devices').splitlines():\n    p = l.split(' ', 2)\n    if len(p)>=3 and p[1] not in seen:\n        seen.add(p[1])\n        mac, name = p[1], p[2]\n        if mac.replace(':','-') == name: continue\n        print(f'{mac}|{1 if mac in conn else 0}|{1 if mac in paired else 0}|{name}')\n\""]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.trim().split("\n")
                var res = []
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split("|")
                    if (p.length >= 4) res.push({ mac: p[0], connected: p[1] === "1", paired: p[2] === "1", name: p[3] })
                }
                res.sort(function(a, b) { return (b.connected - a.connected) || (b.paired - a.paired) })
                root.btDevices = res
            }
        }
    }

    Timer { id: btScanTimer; interval: 10000; onTriggered: { root.btScanning = false; btListProc.running = true } }
    Timer { interval: 2000; running: root.tab === 3 && root.btOn; repeat: true; onTriggered: btListProc.running = true }

    Process {
        id: ovProc
        command: ["niri", "msg", "overview-state"]
stdout: StdioCollector {
onStreamFinished: { if (this.text.toLowerCase().indexOf("open") !== -1) card.closeWindow() }
}
}
Timer { interval: 120; running: true; repeat: true; onTriggered: ovProc.running = true }
Component.onCompleted: {
initProc.running = true
uiLangLoadProc.running = true
wallProc.running = true
audioBtProc.running = true
bindReadProc.running = true
outProc.running = true
asProc.running = true
}
PanelWindow {
anchors { top: true; bottom: true; left: true; right: true }
WlrLayershell.layer: WlrLayer.Top
WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
color: "transparent"
MouseArea { anchors.fill: parent; onClicked: card.closeWindow() }
Rectangle {
id: card
anchors.centerIn: parent
width: 760; height: 590; radius: 28
color: root.cSurf; border.color: root.cOut; border.width: 1
clip: true
property bool openAnim: false
function closeWindow() { openAnim = false; quitTimer.start() }
Timer { id: quitTimer; interval: 190; onTriggered: Qt.quit() }
Component.onCompleted: openAnim = true
scale: openAnim ? 1.0 : 0.90
opacity: openAnim ? 1.0 : 0.0
Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
Behavior on opacity { NumberAnimation { duration: 180 } }
MouseArea { anchors.fill: parent }
focus: true
Keys.onPressed: (event) => {
if (root.recordingId !== "" || root.recordingNew) {
if (event.key === Qt.Key_Escape) {
root.recordingId = ""; root.recordingNew = false; event.accepted = true; return
}
var combo = root.formatNiriKey(event)
if (combo !== "") {
if (root.recordingId !== "") {
Quickshell.execDetached(["sh", "-c", Quickshell.env("HOME") + "/.config/quickshell/bind_tool.py set '" + root.recordingId + "' '" + combo + "' && notify-send 'Бинды Niri' 'Назначено: " + combo + "'"])
for (var i = 0; i < root.bindList.length; i++) {
if (root.bindList[i].id === root.recordingId) root.bindList[i].key = combo
}
root.bindList = root.bindList.slice()
root.recordingId = ""
} else if (root.recordingNew) {
root.newBindKey = combo; root.recordingNew = false
}
event.accepted = true
}
} else if (event.key === Qt.Key_Escape) {
card.closeWindow(); event.accepted = true
}
}
RowLayout {
anchors.fill: parent
spacing: 0
// ЛЕВЫЙ САЙДБАР
Rectangle {
Layout.preferredWidth: 205
Layout.fillHeight: true
color: root.cSide
ColumnLayout {
anchors.fill: parent
anchors.margins: 16
spacing: 5
RowLayout {
Layout.bottomMargin: 8
spacing: 10
Image { Layout.preferredWidth: 24; Layout.preferredHeight: 24; source: "file:///usr/share/icons/cachyos.svg" }
Text { text: root.tr("Настройки", "Settings"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 18 }
}
Repeater {
model: [
					{ icon: "", title: root.tr("Об устройстве", "About"), tid: 0 },
					{ icon: "", title: root.tr("Экран", "Display"), tid: 1 },
					{ icon: "", title: root.tr("Обои и стиль", "Style"), tid: 2 },
					{ icon: "", title: root.tr("Локскрин", "Lockscreen"), tid: 7 },
					{ icon: "", title: root.tr("Звук и связь", "Audio & Net"), tid: 3 },
					{ icon: "", title: root.tr("Клавиши", "Keybinds"), tid: 4 },
					{ icon: "", title: root.tr("Автозапуск", "Autostart"), tid: 5 },
					{ icon: "", title: root.tr("Система", "System"), tid: 6 }
]
Rectangle {
required property var modelData
required property int index
Layout.fillWidth: true
height: 38; radius: 12
color: root.tab === modelData.tid ? root.cCont : "transparent"
Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
RowLayout {
anchors.fill: parent
anchors.leftMargin: 12
spacing: 10
Text { text: modelData.icon; color: root.tab === modelData.tid ? root.cPrim : root.cSub; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
Text { text: modelData.title; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14 }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
root.tab = modelData.tid
root.recordingId = ""; root.recordingNew = false
card.forceActiveFocus()
}
}
}
}
Item { Layout.fillHeight: true }
Rectangle {
Layout.fillWidth: true
height: 36; radius: 12
color: root.cCard
Text { anchors.centerIn: parent; text: root.tr("Закрыть (Esc)", "Close (Esc)"); color: root.cSub; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: card.closeWindow() }
}
}
}
// ПРАВАЯ ОБЛАСТЬ КОНТЕНТА
Item {
Layout.fillWidth: true
Layout.fillHeight: true
// 0. ОБ УСТРОЙСТВЕ
ColumnLayout {
visible: root.tab === 0
anchors.fill: parent; anchors.margins: 22; spacing: 12
Text { text: root.tr("Об устройстве", "About"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
// Баннер CachyOS с живыми волнами
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 86; radius: 20
color: root.cCont; border.color: root.cOut; border.width: 1
clip: true
Canvas {
id: waveBg
anchors.fill: parent
property real phase: 0
onPhaseChanged: requestPaint()
NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 3600; loops: Animation.Infinite; running: root.tab === 0 }
onPaint: {
var ctx = getContext("2d")
ctx.clearRect(0, 0, width, height)
for (var w = 0; w < 2; w++) {
ctx.beginPath()
ctx.moveTo(0, height)
for (var x = 0; x <= width; x += 6) {
var y = height * 0.56 + Math.sin(x * 0.02 + phase + w * 1.9) * (12 + w * 5)
ctx.lineTo(x, y)
}
ctx.lineTo(width, height)
ctx.closePath()
ctx.fillStyle = w === 0 ? Qt.rgba(1, 0.706, 0.671, 0.22) : Qt.rgba(1, 0.706, 0.671, 0.13)
ctx.fill()
}
}
}
RowLayout {
anchors.fill: parent; anchors.margins: 16; spacing: 14
Rectangle {
Layout.preferredWidth: 50; Layout.preferredHeight: 50; radius: 16; color: root.cSide
Image { anchors.centerIn: parent; width: 28; height: 28; source: "file:///usr/share/icons/cachyos.svg" }
}
ColumnLayout {
Layout.fillWidth: true; spacing: 2
Text { text: "CachyOS Linux"; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 18 }
Text { text: "Niri Wayland  •  " + (root.theme === "glass" ? "Liquid Glass" : (root.theme === "stock" ? "Standard" : "Material 3") + "  •  HoriLover rice v1.0"); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
}
}
}
GridLayout {
Layout.fillWidth: true
columns: 2; columnSpacing: 12; rowSpacing: 12
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 84; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 4
Text { text: "\uf4bc  " + root.tr("Процессор", "Processor"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text { Layout.fillWidth: true; text: root.cpuName; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 84; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 4
Text { text: "\uf2db  " + root.tr("Графика", "Graphics"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text { Layout.fillWidth: true; text: root.gpuName; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 76; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 4
Text { text: "\uf538  " + root.tr("Память ОЗУ", "Memory (RAM)"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text { text: root.ramInfo; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 76; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 4
Text { text: "\uf17c  " + root.tr("Ядро", "Kernel"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text { Layout.fillWidth: true; text: root.kernelVer; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 13; elide: Text.ElideRight }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 78; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 6
RowLayout {
Layout.fillWidth: true
Text { text: "\uf0a0  " + root.tr("Диск SSD", "SSD Storage"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Item { Layout.fillWidth: true }
Text { text: root.diskInfo; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 12 }
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 8; radius: 4; color: root.cHover
Rectangle { width: parent.width * Math.min(1, root.diskPct); height: 8; radius: 4; color: root.cPrim }
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 78; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 4
Text { text: "\uf1eb  " + root.tr("Локальный IP", "Local IP"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text { text: root.ipInfo !== "" ? root.ipInfo : "Offline"; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["sh", "-c", "printf %s " + root.ipInfo + " | wl-copy && notify-send 'Сеть' 'IP скопирован: " + root.ipInfo + "'"]) } }
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 14; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
Text { text: "\uf017  " + root.tr("Аптайм", "Uptime"); color: root.cSub; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Item { Layout.fillWidth: true }
Text { text: root.uptimeStr; color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 14
color: ghArea.containsMouse ? root.cHover : root.cCard
Behavior on color { ColorAnimation { duration: 150 } }
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
Text { text: "\uf09b  GitHub"; color: root.cSub; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Item { Layout.fillWidth: true }
Text { text: "https://github.com/horilover333"; color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13; font.underline: ghArea.containsMouse }
}
MouseArea { id: ghArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally("https://github.com/horilover333") }
}
Item { Layout.fillHeight: true }
}
// 1. ЭКРАН
ColumnLayout {
visible: root.tab === 1
anchors.fill: parent; anchors.margins: 22; spacing: 11
Text { text: root.tr("Экран и мониторы", "Display & Monitors"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 140; radius: 20; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 12; spacing: 8
RowLayout {
Layout.fillWidth: true
Text { text: root.tr("Мониторы", "Monitors"); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14 }
Item { Layout.fillWidth: true }
Row { visible: false

spacing: 6

Repeater {
model: [
{ label: "← Слева", side: "left" },
{ label: "Центр", side: "center" },
{ label: "Справа →", side: "right" }
]
Rectangle {
required property var modelData
width: 74; height: 26; radius: 9; color: root.cHover
Text { anchors.centerIn: parent; text: modelData.label; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 12 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
if (root.outputs.length > root.selOutIdx) {
var outName = root.outputs[root.selOutIdx].name
Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py", "pos", outName, modelData.side])
outRefreshTimer.restart()
}
}
}
}
}
}
}
Row {
Layout.alignment: Qt.AlignHCenter
spacing: 12
Repeater {
model: root.outputs
Rectangle {
required property var modelData
required property int index
property bool isSel: root.selOutIdx === index
width: 185; height: 80; radius: 14
color: isSel ? root.cCont : root.cSide
border.color: isSel ? root.cPrim : root.cOut; border.width: 2
ColumnLayout {
anchors.centerIn: parent; spacing: 3
Text { Layout.alignment: Qt.AlignHCenter; text: "\uf108  " + modelData.name; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text {
Layout.alignment: Qt.AlignHCenter
text: {
var sp = modelData.curMode.split("@")
return sp.length === 2 ? (sp[0] + " @ " + Math.round(parseFloat(sp[1])) + root.tr(" Гц", " Hz")) : modelData.curMode
}
color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 11
}
Text { Layout.alignment: Qt.AlignHCenter; text: root.tr("Позиция: ", "Position: ") + modelData.px + ", " + modelData.py; color: root.cSub; font.family: "One Sans"; font.weight: 350; font.pixelSize: 11 }
}
MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selOutIdx = index }
}
}
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 192; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 14; spacing: 8
Text {
text: root.outputs.length > root.selOutIdx ? (root.tr("Режим и герцовка (", "Mode & Refresh Rate (") + root.outputs[root.selOutIdx].name + ")") : "Режимы монитора"
color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14
}
GridLayout {
columns: 3; columnSpacing: 8; rowSpacing: 8; Layout.fillWidth: true
Repeater {
                                        model: root.outputs.length > root.selOutIdx ? root.outputs[root.selOutIdx].modes : []
Rectangle {
required property string modelData
property bool isCur: root.outputs.length > root.selOutIdx && root.outputs[root.selOutIdx].curMode === modelData
Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 10
color: isCur ? root.cPrim : root.cHover
Text {
anchors.centerIn: parent
text: {
var sp = modelData.split("@")
return sp.length === 2 ? (sp[0] + " @ " + Math.round(parseFloat(sp[1])) + root.tr(" Гц", " Hz")) : modelData
}
color: parent.isCur ? root.cOnPrim : root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 11
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
var outName = root.outputs[root.selOutIdx].name
Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py", "mode", outName, modelData])
outRefreshTimer.restart()
}
}
}
}
}
}
}
Item { Layout.fillHeight: true }
}
// 2. ОБОИ И СТИЛЬ
StyleTab { visible: root.tab === 2; root: root }
// 3. ЗВУК И СВЯЗЬ
ColumnLayout {
visible: root.tab === 3
anchors.fill: parent; anchors.margins: 22; spacing: 11
Text { text: root.tr("Звук и связь", "Audio & Net"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 52; radius: 16; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
Text {
text: root.outMuted ? "\uf026" : "\uf028"
color: root.outMuted ? root.cSub : root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 15
MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); root.outMuted = !root.outMuted } }
}
Text { text: root.tr("Звук", "Volume"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14; Layout.preferredWidth: 95 }
Item {
Layout.fillWidth: true; Layout.preferredHeight: 22
Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 10; radius: 5; color: root.cHover }
Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.min(parent.width, parent.width * (root.outVol / 100)); height: 10; radius: 5; color: root.cPrim }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onPressed: (m) => { var v = Math.max(0, Math.min(100, Math.round((m.x / width) * 100))); root.outVol = v; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (v / 100).toFixed(2)]) }
}
}
Text { text: root.outVol + "%"; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 13; Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 52; radius: 16; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
Text {
text: root.inMuted ? "\uf131" : "\uf130"
color: root.inMuted ? root.cSub : root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 15
MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]); root.inMuted = !root.inMuted } }
}
Text { text: root.tr("Микрофон", "Microphone"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14; Layout.preferredWidth: 95 }
Item {
Layout.fillWidth: true; Layout.preferredHeight: 22
Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 10; radius: 5; color: root.cHover }
Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.min(parent.width, parent.width * (root.inVol / 100)); height: 10; radius: 5; color: root.cPrim }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onPressed: (m) => { var v = Math.max(0, Math.min(100, Math.round((m.x / width) * 100))); root.inVol = v; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", (v / 100).toFixed(2)]) }
}
}
Text { text: root.inVol + "%"; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 13; Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 16; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
Text { text: "\uf293  Bluetooth"; color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
Item { Layout.fillWidth: true }
Rectangle {
visible: root.btOn
Layout.preferredWidth: 92; Layout.preferredHeight: 28; radius: 12
color: root.btScanning ? root.cCont : root.cHover
Text { anchors.centerIn: parent; text: root.btScanning ? root.tr("Поиск...", "Scanning...") : root.tr(" Поиск", " Scan"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 11 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
if (!root.btScanning) {
root.btScanning = true
Quickshell.execDetached(["sh", "-c", "bluetoothctl --timeout 10 scan on >/dev/null 2>&1 &"])
btScanTimer.restart()
}
}
}
}
Rectangle {
Layout.preferredWidth: 50; Layout.preferredHeight: 28; radius: 14
color: root.btOn ? root.cPrim : root.cHover
Rectangle {
width: 20; height: 20; radius: 10
anchors.verticalCenter: parent.verticalCenter
x: root.btOn ? 26 : 4
color: root.btOn ? root.cOnPrim : root.cSub
Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
root.btOn = !root.btOn
Quickshell.execDetached(["bluetoothctl", "power", root.btOn ? "on" : "off"])
if (root.btOn) btListProc.running = true
else root.btDevices = []
}
}
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.fillHeight: true; radius: 18; color: root.cCard
visible: root.btOn
ColumnLayout {
anchors.fill: parent; anchors.margins: 12; spacing: 8
Text { text: root.btDevices.length > 0 ? root.tr("Устройства (нажмите для подключения)", "Devices (click to connect)") : root.tr("Нажмите «Поиск» для обнаружения устройств", "Click Scan to discover devices"); color: root.cSub; font.family: "One Sans"; font.weight: 350; font.pixelSize: 12 }
ListView {
Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
model: root.btDevices
delegate: Rectangle {
required property var modelData
width: parent ? parent.width : 460; height: 44; radius: 13
color: modelData.connected ? root.cCont : (btItemArea.containsMouse ? root.cHover : root.cSide)
RowLayout {
anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
Text { text: modelData.connected ? "\uf00c" : (modelData.paired ? "\uf025" : "\uf294"); color: modelData.connected ? root.cPrim : root.cSub; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
Text { Layout.fillWidth: true; text: modelData.name; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14; elide: Text.ElideRight }
Text { text: modelData.connected ? root.tr("Подключено", "Connected") : (modelData.paired ? root.tr("Сохранено", "Paired") : root.tr("Новое", "New")); color: modelData.connected ? root.cPrim : root.cSub; font.family: "One Sans"; font.weight: 350; font.pixelSize: 12 }
}
MouseArea {
id: btItemArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
onClicked: {
if (modelData.connected) Quickshell.execDetached(["sh", "-c", "bluetoothctl disconnect " + modelData.mac + " && notify-send 'Bluetooth' 'Отключено: " + modelData.name + "'"])
else if (modelData.paired) Quickshell.execDetached(["sh", "-c", "bluetoothctl connect " + modelData.mac + " && notify-send 'Bluetooth' 'Подключено: " + modelData.name + "'"])
else Quickshell.execDetached(["sh", "-c", "bluetoothctl pair " + modelData.mac + " && bluetoothctl trust " + modelData.mac + " && bluetoothctl connect " + modelData.mac + " && notify-send 'Bluetooth' 'Сопряжено: " + modelData.name + "'"])
}
}
}
}
}
}
Item { Layout.fillHeight: true; visible: !root.btOn }
}
// 4. КЛАВИШИ
ColumnLayout {
visible: root.tab === 4
anchors.fill: parent; anchors.margins: 22; spacing: 10
RowLayout {
Layout.fillWidth: true
Text { text: root.tr("Горячие клавиши Niri", "Niri Keybindings"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
Item { Layout.fillWidth: true }
Text { text: root.tr("Кликните по кнопке справа, чтобы перебиндить", "Click a shortcut on the right to rebind"); color: root.cSub; font.family: "One Sans"; font.weight: 350; font.pixelSize: 12 }
}
Repeater {
model: root.bindList
Rectangle {
required property var modelData
property bool isRec: root.recordingId === modelData.id
Layout.fillWidth: true; Layout.preferredHeight: 44; radius: 14; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
Text { text: modelData.desc; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14 }
Item { Layout.fillWidth: true }
Rectangle {
Layout.preferredWidth: Math.max(115, kTxt.implicitWidth + 22); Layout.preferredHeight: 28; radius: 9
color: parent.parent.isRec ? root.cPrim : root.cCont
border.color: parent.parent.isRec ? "#ffffff" : "transparent"; border.width: 1
Text {
id: kTxt; anchors.centerIn: parent
text: parent.parent.parent.isRec ? "Нажмите клавиши..." : modelData.key
color: parent.parent.parent.isRec ? root.cOnPrim : root.cPrim
font.family: "FiraCode Nerd Font"; font.pixelSize: 11
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
root.recordingNew = false
root.recordingId = (root.recordingId === modelData.id) ? "" : modelData.id
card.forceActiveFocus()
}
}
}
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 80; radius: 16; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 12; spacing: 8
Text { text: root.tr("Добавить свой бинд (например: firefox, telegram-desktop, steam)", "Add custom shortcut (e.g. firefox, telegram-desktop, steam)"); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 12 }
RowLayout {
Layout.fillWidth: true; spacing: 8
Rectangle {
Layout.preferredWidth: 125; Layout.preferredHeight: 32; radius: 10
color: root.recordingNew ? root.cPrim : root.cCont
Text { anchors.centerIn: parent; text: root.recordingNew ? root.tr("Жмите...", "Press...") : root.newBindKey; color: root.recordingNew ? root.cOnPrim : root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 11 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: { root.recordingId = ""; root.recordingNew = !root.recordingNew; card.forceActiveFocus() }
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10; color: root.cSide
border.color: cmdInput.activeFocus ? root.cPrim : root.cOut; border.width: 1
TextInput {
id: cmdInput
anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: Text.AlignVCenter
color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 12; clip: true
Keys.onEscapePressed: card.forceActiveFocus()
Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: root.tr("Команда (напр. firefox)...", "Command (e.g. firefox)..."); color: root.cSub; font.pixelSize: 12; visible: !cmdInput.text }
}
}
Rectangle {
Layout.preferredWidth: 84; Layout.preferredHeight: 32; radius: 10; color: root.cPrim
Text { anchors.centerIn: parent; text: root.tr("+ Биндить", "+ Bind"); color: root.cOnPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
if (cmdInput.text.trim() !== "") {
Quickshell.execDetached(["sh", "-c", Quickshell.env("HOME") + "/.config/quickshell/bind_tool.py add '" + root.newBindKey + "' '" + cmdInput.text.trim() + "' && notify-send 'Бинды Niri' 'Добавлено: " + root.newBindKey + " → " + cmdInput.text.trim() + "'"])
cmdInput.text = ""; card.forceActiveFocus()
}
}
}
}
}
}
}
Item { Layout.fillHeight: true }
}
// 5. АВТОЗАПУСК
ColumnLayout {
visible: root.tab === 5
anchors.fill: parent; anchors.margins: 22; spacing: 10
Text { text: root.tr("Автозапуск приложений", "Startup Applications"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 78; radius: 16; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 12; spacing: 8
Text { text: root.tr("Добавить программу (напр. telegram-desktop, discord, steam -silent)", "Add program (e.g. telegram-desktop, discord, steam -silent)"); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 12 }
RowLayout {
Layout.fillWidth: true; spacing: 8
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10; color: root.cSide
border.color: asInput.activeFocus ? root.cPrim : root.cOut; border.width: 1
TextInput {
id: asInput; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: Text.AlignVCenter
color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 12; clip: true
Keys.onEscapePressed: card.forceActiveFocus()
Text { anchors.fill: parent; verticalAlignment: Text.AlignVCenter; text: root.tr("Имя команды или путь к скрипту...", "Command name or script path..."); color: root.cSub; font.pixelSize: 12; visible: !asInput.text }
}
}
Rectangle {
Layout.preferredWidth: 94; Layout.preferredHeight: 32; radius: 10; color: root.cPrim
Text { anchors.centerIn: parent; text: root.tr("+ Добавить", "+ Add"); color: root.cOnPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
if (asInput.text.trim() !== "") {
Quickshell.execDetached(["sh", "-c", Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py add_as '" + asInput.text.trim() + "' && notify-send 'Автозапуск' 'Добавлено: " + asInput.text.trim() + "'"])
asInput.text = ""; card.forceActiveFocus(); asRefreshTimer.restart()
}
}
}
}
}
}
}
ListView {
Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 8
model: root.autostartList
delegate: Rectangle {
required property var modelData
width: parent ? parent.width : 500; height: 48; radius: 14; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 10
Text { Layout.fillWidth: true; text: modelData.title; color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14; elide: Text.ElideRight }
Rectangle {
visible: modelData.custom
Layout.preferredWidth: 26; Layout.preferredHeight: 26; radius: 8; color: root.cHover
Text { anchors.centerIn: parent; text: "✕"; color: root.cSub; font.pixelSize: 11 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py", "del_as", modelData.id])
asRefreshTimer.restart()
}
}
}
// Плавный пружинный тумблер Material 3
Rectangle {
id: swTrack
property bool isOn: modelData.active
Layout.preferredWidth: 50; Layout.preferredHeight: 28; radius: 14
color: isOn ? root.cPrim : root.cHover
border.color: isOn ? root.cPrim : root.cOut; border.width: 1
Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
Rectangle {
width: swArea.pressed ? 24 : (swTrack.isOn ? 20 : 16)
height: swTrack.isOn ? 20 : 16
radius: height / 2
anchors.verticalCenter: parent.verticalCenter
x: swTrack.isOn ? (swTrack.width - width - 4) : 5
color: swTrack.isOn ? root.cOnPrim : root.cSub
Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.25 } }
Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
}
MouseArea {
id: swArea; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
swTrack.isOn = !swTrack.isOn
Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/sys_tool.py", "toggle_as", modelData.id])
}
}
}
}
}
}
}
// 6. СИСТЕМА
ColumnLayout {
visible: root.tab === 6
anchors.fill: parent; anchors.margins: 22; spacing: 11
RowLayout {
Layout.fillWidth: true
Text { text: root.tr("Система и обслуживание", "System & Maintenance"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
Item { Layout.fillWidth: true }
Rectangle {
width: 156; height: 32; radius: 12; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.margins: 3; spacing: 3
Repeater {
model: [{ id: "ru", name: "Русский" }, { id: "en", name: "English" }]
Rectangle {
required property var modelData; Layout.fillWidth: true; Layout.fillHeight: true; radius: 9
color: root.uiLang === modelData.id ? root.cPrim : "transparent"
Text { anchors.centerIn: parent; text: modelData.name; color: root.uiLang === modelData.id ? root.cOnPrim : root.cSub; font.family: "One Sans"; font.weight: 500; font.pixelSize: 12 }
MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.uiLang = modelData.id; Quickshell.execDetached(["sh", "-c", "printf %s " + modelData.id + " > ' + Quickshell.env("HOME") + '/.config/quickshell/ui_lang && ' + Quickshell.env("HOME") + '/.config/quickshell/update_lock.sh"]) } }
}
}
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 74; radius: 18; color: root.cCard
ColumnLayout {
anchors.fill: parent; anchors.margins: 12; spacing: 8
Text { text: "\uf0e7  " + root.tr("Режим производительности (CPU / Игры)", "Performance Profile (CPU / Gaming)"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 13 }
RowLayout {
Layout.fillWidth: true; spacing: 8
Repeater {
model: [
{ id: "power-saver", name: root.tr("Эконом", "Power Saver") },
{ id: "balanced", name: root.tr("Баланс", "Balanced") },
{ id: "performance", name: root.tr("Игры (Max)", "Performance") }
]
Rectangle {
required property var modelData
Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10
color: root.powerProfile === modelData.id ? root.cPrim : root.cHover
Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
Text { anchors.centerIn: parent; text: modelData.name; color: root.powerProfile === modelData.id ? root.cOnPrim : root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
root.powerProfile = modelData.id
Quickshell.execDetached(["sh", "-c", "powerprofilesctl set " + modelData.id + " 2>/dev/null && notify-send 'Питание' 'Режим: " + modelData.name + "'"])
}
}
}
}
}
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 16; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.margins: 16
Text { text: "\uf1f8  " + root.tr("Очистить кэш пакетов CachyOS", "Clean CachyOS Package Cache"); color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
Item { Layout.fillWidth: true }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: Quickshell.execDetached(["kitty", "-e", "bash", "-c", "sudo pacman -Sc; echo 'Готово! Нажмите Enter'; read"])
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 16; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.margins: 16
Text { text: "\uf0c7  " + root.tr("Сохранить бэкап конфигов", "Save Configs Backup"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
Item { Layout.fillWidth: true }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: Quickshell.execDetached(["sh", "-c", "mkdir -p ~/dotfiles-backup && cp -r ~/.config/{niri,waybar,quickshell,kitty,fastfetch,mako,hypr,fuzzel} ~/dotfiles-backup/ && notify-send 'Бэкап' 'Сохранено в ~/dotfiles-backup'"])
}
}
Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 16; color: root.cCard
RowLayout {
anchors.fill: parent; anchors.margins: 16
Text { text: "\uf021  " + root.tr("Перезапустить панели (Waybar + QS)", "Restart Panels (Waybar + QS)"); color: root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 14 }
Item { Layout.fillWidth: true }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: Quickshell.execDetached(["sh", "-c", "killall -9 waybar qs; nohup waybar >/dev/null 2>&1 & nohup qs >/dev/null 2>&1 &"])
}
}
Rectangle {
property bool confirmBios: false
Layout.fillWidth: true; Layout.preferredHeight: 56; radius: 16
color: confirmBios ? root.cCont : root.cCard
border.color: confirmBios ? root.cPrim : "transparent"; border.width: 1
RowLayout {
anchors.fill: parent; anchors.margins: 16
Text {
text: parent.parent.confirmBios ? "\uf071  Нажмите ещё раз для входа в BIOS" : "\uf2db  " + root.tr("Перезагрузиться в BIOS / UEFI", "Reboot to BIOS / UEFI")
color: parent.parent.confirmBios ? root.cPrim : root.cText
font.family: "FiraCode Nerd Font"; font.pixelSize: 14
}
Item { Layout.fillWidth: true }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
if (!parent.confirmBios) parent.confirmBios = true
else Quickshell.execDetached(["systemctl", "reboot", "--firmware-setup"])
}
}
}
Item { Layout.fillHeight: true }
}

// 7. ЛОКСКРИН (PIXEL UI 16-17)
ColumnLayout {
visible: root.tab === 7
anchors.fill: parent; anchors.margins: 22; spacing: 14

Text { text: root.tr("Экран блокировки • Pixel UI", "Lockscreen • Pixel UI"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
Text { text: root.tr("Обои синхронизируются автоматически с текущим рабочим столом", "Wallpapers sync automatically with your desktop"); color: root.cSub; font.family: "One Sans"; font.pixelSize: 12 }

Text { text: root.tr("Стиль циферблата", "Clock Style"); color: root.cPrim; font.family: "One Sans"; font.weight: 600; font.pixelSize: 13 }

GridLayout {
columns: 3; columnSpacing: 10; rowSpacing: 10; Layout.fillWidth: true
Repeater {
model: [
{ id: "pixel_stack", name: "Pixel Classic", sub: root.tr("Крупные часы по центру", "Large centered clock") },
{ id: "pixel_double", name: "Pixel Stacked 17", sub: root.tr("Двухстрочный циферблат", "Two-line stacked clock") },
{ id: "pixel_left", name: "Pixel At a Glance", sub: root.tr("Выравнивание слева", "Left-aligned clock & input") },
{ id: "pixel_bold", name: "Pixel Bold Mono", sub: root.tr("Массивный акцентный", "Bold accent clock") },
{ id: "pixel_doodle", name: "Pixel Doodle", sub: root.tr("4 цветные цифры 2×2", "4-tone overlapping 2×2") },
{ id: "pixel_bubble", name: "Pixel Bubble", sub: root.tr("Дутые стикеры с обводкой", "Outlined bubble stickers") }
]
Rectangle {
required property var modelData
Layout.fillWidth: true; Layout.preferredHeight: 68; radius: 16
color: root.lockClock === modelData.id ? root.cHover : root.cCard
border.color: root.lockClock === modelData.id ? root.cPrim : "transparent"; border.width: 2
Behavior on color { ColorAnimation { duration: 220 } }
Behavior on border.color { ColorAnimation { duration: 220 } }
ColumnLayout {
anchors.centerIn: parent; spacing: 2
Text { Layout.alignment: Qt.AlignHCenter; text: modelData.name; color: root.cText; font.family: "One Sans"; font.weight: 600; font.pixelSize: 13 }
Text { Layout.alignment: Qt.AlignHCenter; text: modelData.sub; color: root.cSub; font.family: "One Sans"; font.pixelSize: 11 }
}
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
root.lockClock = modelData.id
Quickshell.execDetached(["sh", "-c", "printf %s " + modelData.id + " > ~/.config/quickshell/lock_clock_style && ~/.config/quickshell/update_lock.sh"])
}
}
}
}
}

Text { text: root.tr("Цвет циферблата и рамки", "Clock & Border Color"); color: root.cPrim; font.family: "One Sans"; font.weight: 600; font.pixelSize: 13 }

RowLayout {
spacing: 12
Repeater {
model: ["#ffb4ab", "#ffffff", "#a8dab5", "#d0bcff", "#fde293", "#8ab4f8", "#f28b82"]
Rectangle {
required property string modelData
width: 34; height: 34; radius: 17; color: modelData
border.color: root.lockColor === modelData ? "#ffffff" : "transparent"; border.width: 3
scale: root.lockColor === modelData ? 1.12 : 1.0
Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: {
root.lockColor = modelData
Quickshell.execDetached(["sh", "-c", "printf %s " + modelData + " > ~/.config/quickshell/lock_clock_color && ~/.config/quickshell/update_lock.sh"])
}
}
}
}
}

Item { Layout.fillHeight: true }

Rectangle {
Layout.fillWidth: true; Layout.preferredHeight: 46; radius: 16; color: root.cPrim
Text { anchors.centerIn: parent; text: root.tr("  Проверить экран блокировки", "  Test Lockscreen"); color: root.cOnPrim; font.family: "FiraCode Nerd Font"; font.weight: 600; font.pixelSize: 13 }
MouseArea {
anchors.fill: parent; cursorShape: Qt.PointingHandCursor
onClicked: Quickshell.execDetached(["sh", "-c", "~/.config/quickshell/update_lock.sh && hyprlock"])
}
}
}
}
}

}
}
}
