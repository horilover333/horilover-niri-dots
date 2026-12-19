import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

PanelWindow {
    screen: StateStore.activeScreen ? StateStore.activeScreen : Quickshell.screens[0]
    id: settingsWin
    property bool isOpen: false
    property bool animOpen: false
    Timer { id: openKickTimer; interval: 16; onTriggered: settingsWin.animOpen = true }
    signal requestLock()
    visible: isOpen || mainCard.opacity > 0.01
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isOpen ? ((editingHost || capturingKey || currentTab === 2 || currentTab === 3) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    Timer { id: closeAnimTimer; interval: 240 }
    Connections { target: StateStore; function onInOverviewChanged() { if (StateStore.inOverview) settingsWin.isOpen = false } }
    onIsOpenChanged: { if (isOpen && StateStore.inOverview) { isOpen = false; return } if (!isOpen) { animOpen = false; saveSettings(); closeAnimTimer.restart() } else { openKickTimer.restart();  Quickshell.execDetached(["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/list_walls.py"]); wallsFileView.reload(); if (currentTab === 6) { animatedDiskRatio = 0.0; diskSnakeTimer.restart() } } }

    property color surfaceLowest: Qt.tint("#131112", Qt.rgba(accent.r, accent.g, accent.b, 0.05))
    property color surfaceBanner: Qt.tint("#241d20", Qt.rgba(accent.r, accent.g, accent.b, 0.18))
    property var wallpaperList: []
    property color surfaceLow:    "#1b1719"
    property color surfaceCard: Qt.tint("#1d191b", Qt.rgba(accent.r, accent.g, accent.b, 0.09))
    property color surfaceHigh: Qt.tint("#282225", Qt.rgba(accent.r, accent.g, accent.b, 0.14))
    property color accent:        "#ff9eb5"
    property color fgOnAccent:    "#471222"
    property color pillActive:    "#593942"
    property color fgPillActive:  "#ffd9e1"
    property color fgMain:        "#f0e0e3"
    property color fgMuted:       "#c9b1b6"

    Behavior on surfaceLowest { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on surfaceLow    { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on surfaceCard   { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on surfaceHigh   { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on surfaceBanner { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on fgMain        { ColorAnimation { duration: 200 } }
    Behavior on accent        { ColorAnimation { duration: 220 } }

    property int currentTab: 0
    property string searchQuery: ""
    property int customTarget: 0
    property int clockStyle: 0
    property int lockWallMode: 1
    property int lockLayout: 1
    property int contrastLevel: 0
    property bool themedIcons: false
    property bool darkTheme: true
    property int colorTab: 0
    property string currentWallpaper: ""

    function setContrast(lvl) {
        contrastLevel = lvl
        if (darkTheme) {
            surfaceLow    = lvl === 2 ? "#141113" : (lvl === 1 ? "#181416" : "#1b1719")
        }
        rootStore.accent = accent; rootStore.pillActive = pillActive; rootStore.fgPillActive = fgPillActive; rootStore.fgOnAccent = fgOnAccent; StateStore.accent = accent; StateStore.pillActive = pillActive; StateStore.fgPillActive = fgPillActive; StateStore.fgOnAccent = fgOnAccent
    }

    function toggleDarkMode(dark) {
        darkTheme = dark
        if (dark) {
            fgMain = "#f0e0e3"; fgMuted = "#c9b1b6"
            setContrast(contrastLevel)
        } else {
            surfaceLowest = "#fff8f8"; surfaceLow = "#f7eced"; surfaceCard = "#efe3e5"; surfaceHigh = "#e4d6d9"
            fgMain = "#22191b"; fgMuted = "#524346"
        }
    }

    Process {
        id: wpQuery; running: true
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/wp_query.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                const wp = text.trim()
                if (wp) { settingsWin.currentWallpaper = "file://" + wp; settingsWin.prevWallpaper = "file://" + wp }
            }
        }
    }


    property string prevWallpaper: ""
    property real wpGrowProgress: 1.0
    NumberAnimation {
        id: wpGrowAnim
        target: settingsWin
        property: "wpGrowProgress"
        from: 0.0; to: 1.0
        duration: 680
        easing.type: Easing.OutCubic
        onFinished: settingsWin.prevWallpaper = settingsWin.currentWallpaper
    }

    function applyWallpaper(rawPath) {
        if (!rawPath) return
        const nextUrl = "file://" + rawPath
        if (settingsWin.currentWallpaper !== nextUrl) {
            settingsWin.prevWallpaper = settingsWin.currentWallpaper
            settingsWin.currentWallpaper = nextUrl
            settingsWin.wpGrowProgress = 0.0
            wpGrowAnim.restart()
        }
        Quickshell.execDetached(["awww", "img", rawPath, "--transition-type", "grow", "--transition-pos", "0.5,0.5", "--transition-duration", "0.68", "--transition-bezier", "0.22,1,0.36,1", "--transition-fps", "60"])
    }

    property var rootStore: StateStore
    property string schemeName: "Sakura Pink"
    onCornerRadiusChanged: StateStore.cardRadius = cornerRadius
    property int cornerRadius: 20
    property int outerGaps: 14
    property int barHeight: 36
    property real fontScale: 1.0
    property bool showSeconds: false
    property bool showWeatherBar: true
    property bool showTray: true
    property bool animationsEnabled: true
    property int masterVolume: 65

    property string distroName: "CachyOS"
    property string distroIcon: "\uf303"
    property string hwHost: "horiloverpc"
    property string customHost: ""
    property string hwKernel: "Linux-cachyos"
    property string hwCpu: "AMD Ryzen 7 7700"
    property string hwGpu: "NVIDIA GeForce RTX 4070 SUPER"
    property string hwRamMain: "30,9 ГБ"
    property real diskRatio: 0.37
    property string hwDiskText: "695 ГБ / 1859 ГБ"
    property real hwDiskRatio: 0.37
    property string hwUptime: "0 ч 0 мин"

    property bool showUpdatePage: false
    property bool checkingUpdates: false
    property bool hasOtaUpdate: false
    property bool otaInstalling: false
    property int otaProgress: 0
    property string otaStepText: ""
    property string localVersion: "1.0.11"
    property string remoteVersion: "1.0.11"
    property string remoteSha: ""
    property var updateList: []
    property bool editingHost: false
    property bool capturingKey: false
    property int avatarBust: 0
    property bool avatarPickerOpen: false
    property bool hostSavedPulse: false
    Timer { id: hostPulseTimer; interval: 360; onTriggered: settingsWin.hostSavedPulse = false }
    function confirmHostname(val) {
        const clean = val.trim()
        if (clean.length > 0) {
            settingsWin.hwHost = clean
            settingsWin.customHost = clean
            settingsWin.saveSettings()
            settingsWin.hostSavedPulse = true
            hostPulseTimer.restart()
            Quickshell.execDetached(["hostnamectl", "set-hostname", clean])
        }
        settingsWin.editingHost = false
    }
    property var avatarChoices: new Array()

    readonly property var schemes: [
        { name: "Sakura Pink",     shortName: "Sakura",    accent: "#ff9eb5", pill: "#593942", fgPill: "#ffd9e1" },
        { name: "Caelestia Peach", shortName: "Caelestia", accent: "#f6bd8e", pill: "#5c4330", fgPill: "#ffe3cc" },
        { name: "Cyber Mauve",     shortName: "Mauve",     accent: "#c69ef7", pill: "#48385e", fgPill: "#e9ddff" },
        { name: "Crimson X",       shortName: "Crimson",   accent: "#ff5964", pill: "#66252b", fgPill: "#ffd6d9" },
        { name: "Mint Matcha",     shortName: "Matcha",    accent: "#8ce08a", pill: "#2d4f32", fgPill: "#c8f7c5" }
    ]

    readonly property var tabsModel: [
        { icon: "", title: StateStore.tr("Обои и стили", "Wallpaper & Style") },
        { icon: "", title: StateStore.tr("Экран", "Display") },
        { icon: "", title: StateStore.tr("Клавиатура", "Keyboard & Binds") },
        { icon: "", title: StateStore.tr("Автозапуск", "Autostart") },
        { icon: "", title: StateStore.tr("Звук и Сеть", "Sound & Network") },
        { icon: "", title: StateStore.tr("Среда Niri", "Niri Environment") },
        { icon: "", title: StateStore.tr("О системе", "About System") }
    ]

    function applyScheme(s) {
        schemeName = s.name
        accent = s.accent
        pillActive = s.pill
        fgPillActive = s.fgPill
        fgOnAccent = "#1c0d12"
        rootStore.accent = s.accent
        rootStore.pillActive = s.pill
        rootStore.fgPillActive = s.fgPill
        rootStore.fgOnAccent = "#1c0d12"
        StateStore.accent = s.accent
        StateStore.pillActive = s.pill
        StateStore.fgPillActive = s.fgPill
        StateStore.fgOnAccent = "#1c0d12"
    }

    Process {
        id: avScanProc
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/scan_avatars.py"]
        stdout: StdioCollector { onStreamFinished: { try { settingsWin.avatarChoices = JSON.parse(text.trim()) } catch (e) {} } }
    }

    property real animatedDiskRatio: 0.0
    Behavior on animatedDiskRatio { NumberAnimation { duration: 750; easing.type: Easing.OutQuint } }

    Timer {
        id: diskSnakeTimer
        interval: 60
        onTriggered: settingsWin.animatedDiskRatio = settingsWin.diskRatio
    }

    onCurrentTabChanged: {
        if (currentTab === 6) {
            animatedDiskRatio = 0.0
            diskSnakeTimer.restart()
        }
    }

    Process {
        id: setAvProc
        property string targetPath: ""
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/set_avatar.py", targetPath]
        onExited: {
            settingsWin.avatarBust++
            StateStore.avatarUrl = "file://" + Quickshell.env("HOME") + "/.config/quickshell/avatar.png?t=" + Date.now()
        }
    }

    function saveSettings() {
        StateStore.lockLayout = settingsWin.lockLayout
        StateStore.clockStyle = settingsWin.clockStyle
        StateStore.lockWallMode = settingsWin.lockWallMode
        Quickshell.execDetached([
            "python3", "-c",
            "import json, sys, pathlib; p = pathlib.Path.home() / '.config/quickshell/settings.json'; d = json.loads(p.read_text()) if p.exists() else {}; d.update({'lockLayout': int(sys.argv[1]), 'clockStyle': int(sys.argv[2]), 'lockWallMode': int(sys.argv[3]), 'lang': sys.argv[4]}); p.write_text(json.dumps(d, indent=2))",
            String(settingsWin.lockLayout),
            String(settingsWin.clockStyle),
            String(settingsWin.lockWallMode),
            String(StateStore.lang)
        ])
    }
    FileView {
        id: wallsFileView
        path: Quickshell.env("HOME") + "/.config/quickshell/settings/walls.json"
        blockLoading: true
        onLoaded: {
            try { settingsWin.wallpaperList = JSON.parse(text()) } catch (e) {}
        }
    }

    FileView {
        path: "/etc/os-release"
        onLoaded: {
            let name = "Linux", id = ""
            for (const line of text().split("\n")) {
                if (line.startsWith("NAME=") && name === "Linux") name = line.slice(5).replace(/"/g, "").replace(" Linux", "").trim()
                if (line.startsWith("ID=")) id = line.slice(3).replace(/"/g, "").trim().toLowerCase()
            }
            settingsWin.distroName = name
            const icons = { "cachyos": "\uf303", "arch": "\uf303", "endeavouros": "\uf322", "nixos": "\uf313", "fedora": "\uf30a", "ubuntu": "\uf31b" }
            settingsWin.distroIcon = icons[id] || "\uf17c"
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/settings.json"
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d.schemeName) settingsWin.schemeName = d.schemeName.includes("Infinity") ? "Sakura Pink" : d.schemeName
                if (d.accent) settingsWin.accent = d.accent
                if (d.pillActive) settingsWin.pillActive = d.pillActive
                if (d.fgPillActive) settingsWin.fgPillActive = d.fgPillActive
                if (d.cornerRadius !== undefined) settingsWin.cornerRadius = d.cornerRadius
                if (d.outerGaps !== undefined) settingsWin.outerGaps = d.outerGaps
                if (d.barHeight !== undefined) settingsWin.barHeight = d.barHeight
                if (d.fontScale !== undefined) settingsWin.fontScale = d.fontScale
                if (d.showSeconds !== undefined) settingsWin.showSeconds = d.showSeconds
                if (d.showWeatherBar !== undefined) settingsWin.showWeatherBar = d.showWeatherBar
                if (d.showTray !== undefined) settingsWin.showTray = d.showTray
                if (d.animationsEnabled !== undefined) settingsWin.animationsEnabled = d.animationsEnabled
                if (d.customHost) { settingsWin.customHost = d.customHost; settingsWin.hwHost = d.customHost }
                if (d.darkTheme !== undefined) settingsWin.toggleDarkMode(d.darkTheme); else settingsWin.toggleDarkMode(true)
                if (d.lockLayout !== undefined) { settingsWin.lockLayout = d.lockLayout; StateStore.lockLayout = d.lockLayout }
                if (d.clockStyle !== undefined) { settingsWin.clockStyle = d.clockStyle; StateStore.clockStyle = d.clockStyle }
                if (d.lockWallMode !== undefined) { settingsWin.lockWallMode = d.lockWallMode; StateStore.lockWallMode = d.lockWallMode }
                if (d.lang) StateStore.lang = d.lang
            } catch (e) {}
        }
    }

    Process {
        running: true
        id: hwProbe
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/hw_probe.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim())
                    if (!settingsWin.customHost) settingsWin.hwHost = d.h
                    settingsWin.hwKernel = d.k; settingsWin.hwCpu = d.c; settingsWin.hwGpu = d.g
                    settingsWin.hwRamMain = d.rm; settingsWin.hwDiskText = d.dt
                    settingsWin.hwDiskRatio = d.dr; settingsWin.hwUptime = d.u
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 10000
        running: settingsWin.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: { hwProbe.running = false; hwProbe.running = true }
    }

    Process {
        id: updProbe; running: true
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/ota_check.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                settingsWin.checkingUpdates = false
                try {
                    const d = JSON.parse(text.trim())
                    settingsWin.localVersion = d.local; settingsWin.remoteVersion = d.remote
                    settingsWin.remoteSha = d.sha; settingsWin.hasOtaUpdate = d.has_update
                    settingsWin.updateList = d.notes
                } catch (e) {}
            }
        }
    }

    Process {
        id: otaInstaller
        stdout: SplitParser {
            onRead: data => {
                try {
                    const msg = JSON.parse(data.trim())
                    if (msg.err) { settingsWin.otaInstalling = false; settingsWin.otaStepText = "Ошибка: " + msg.err; return }
                    settingsWin.otaProgress = msg.pct; settingsWin.otaStepText = msg.step
                    if (msg.done) { settingsWin.localVersion = settingsWin.remoteVersion; settingsWin.hasOtaUpdate = false; reloadShellTimer.restart() }
                } catch (e) {}
            }
        }
    }
    Timer { id: reloadShellTimer; interval: 1200; onTriggered: Quickshell.execDetached(["sh", "-c", "sleep 0.2; killall quickshell; nohup quickshell >/dev/null 2>&1 &"]) }

    MouseArea { anchors.fill: parent; onClicked: settingsWin.isOpen = false }

    Rectangle {
        id: mainCard
        width: 1000; height: 670
        anchors.centerIn: parent
        anchors.verticalCenterOffset: settingsWin.animOpen ? 0 : -18
        opacity: settingsWin.animOpen ? 1.0 : 0.0
        scale: settingsWin.animOpen ? 1.0 : 0.92
        transformOrigin: Item.Center
        radius: 28; color: settingsWin.surfaceLowest
        border.width: 1; border.color: settingsWin.surfaceHigh

        Behavior on opacity { NumberAnimation { duration: settingsWin.animOpen ? 220 : 190; easing.type: settingsWin.animOpen ? Easing.OutCubic : Easing.InCubic } }
        Behavior on scale { NumberAnimation { duration: settingsWin.animOpen ? 230 : 190; easing.type: settingsWin.animOpen ? Easing.OutCubic : Easing.InCubic } }
        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: settingsWin.animOpen ? 230 : 190; easing.type: settingsWin.animOpen ? Easing.OutCubic : Easing.InCubic } }

        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent; spacing: 0

            Rectangle {
                Layout.fillHeight: true; Layout.preferredWidth: 280
                color: settingsWin.surfaceLow; topLeftRadius: 28; bottomLeftRadius: 28

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 18; spacing: 12

                    Rectangle {
                        Layout.fillWidth: true; height: 68; radius: settingsWin.cornerRadius
                                    Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        color: settingsWin.surfaceCard; border.width: 1; border.color: settingsWin.pillActive; clip: true
                        Canvas {
                            id: waveCanvas; anchors.fill: parent; property real phase: 0.0; opacity: 0.38
                            Timer { interval: 33; running: settingsWin.visible; repeat: true; onTriggered: { waveCanvas.phase += 0.07; waveCanvas.requestPaint() } }
                            onPaint: {
                                var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                                ctx.save()
                                var r = Math.min(settingsWin.cornerRadius - 1, height / 2, width / 2)
                                ctx.beginPath(); ctx.roundedRect(1, 1, width - 2, height - 2, r, r); ctx.clip()
                                ctx.fillStyle = settingsWin.pillActive; ctx.beginPath(); ctx.moveTo(0, height)
                                for (var x = 0; x <= width; x += 4) ctx.lineTo(x, height * 0.56 + Math.sin(x * 0.028 + phase) * 7)
                                ctx.lineTo(width, height); ctx.closePath(); ctx.fill()
                                ctx.fillStyle = settingsWin.accent; ctx.globalAlpha = 0.35; ctx.beginPath(); ctx.moveTo(0, height)
                                for (var x2 = 0; x2 <= width; x2 += 4) ctx.lineTo(x2, height * 0.68 + Math.cos(x2 * 0.034 - phase * 1.3) * 6)
                                ctx.lineTo(width, height); ctx.closePath(); ctx.fill(); ctx.globalAlpha = 1.0
                                ctx.restore()
                            }
                        }
                        Item {
                            anchors.fill: parent; anchors.margins: 12
                            Rectangle { width: 42; height: 42; radius: 14; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; color: settingsWin.accent; Text { anchors.centerIn: parent; text: settingsWin.distroIcon; color: settingsWin.fgOnAccent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 21 } }
                            Text { anchors.centerIn: parent; text: settingsWin.distroName; color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 18; font.bold: true }
                        }
                    }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; model: settingsWin.tabsModel; spacing: 6; clip: true
                        delegate: Rectangle {
                            width: ListView.view.width; height: 48; radius: 16
                            color: settingsWin.currentTab === index ? settingsWin.pillActive : (tabHover.containsMouse ? settingsWin.surfaceCard : "transparent")
                            Behavior on color { ColorAnimation { duration: 140 } }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 12; spacing: 12
                                Rectangle { width: 32; height: 32; radius: 11; color: settingsWin.currentTab === index ? settingsWin.accent : settingsWin.surfaceHigh; Text { anchors.centerIn: parent; text: modelData.icon; color: settingsWin.currentTab === index ? settingsWin.fgOnAccent : settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 } }
                                Text { Layout.fillWidth: true; text: modelData.title; color: settingsWin.currentTab === index ? settingsWin.fgPillActive : settingsWin.fgMain; font.pixelSize: 14; font.bold: settingsWin.currentTab === index }
                            }
                            MouseArea { id: tabHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.currentTab = index; settingsWin.showUpdatePage = false } }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 40; radius: 20; color: settingsWin.surfaceCard
                        RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "\uf00d"; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 } Text { text: StateStore.tr("Закрыть панель (Esc)", "Close Panel (Esc)"); color: settingsWin.fgMain; font.pixelSize: 12; font.bold: true } }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: settingsWin.isOpen = false }
                    }
                }
            }

            Item {
                Layout.fillWidth: true; Layout.fillHeight: true
                Flickable {
                    id: rightFlick; anchors.fill: parent; contentWidth: width; contentHeight: contentCol.implicitHeight + 48; clip: true
                    ColumnLayout {
                        id: contentCol; x: 24; y: 24; width: rightFlick.width - 48; spacing: 16
                        property real subPageOffset: 0
                        transform: Translate { x: contentCol.subPageOffset }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: (settingsWin.currentTab === 6 && settingsWin.showUpdatePage) ? StateStore.tr("Обновление системы", "System Update") : settingsWin.tabsModel[settingsWin.currentTab].title; color: settingsWin.fgMain; font.pixelSize: 24; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: settingsWin.currentTab === 6; height: 32; width: repoRow.implicitWidth + 24; radius: 16
                                color: repoMouse.containsMouse ? settingsWin.pillActive : settingsWin.surfaceCard; border.width: 1; border.color: repoMouse.containsMouse ? settingsWin.accent : settingsWin.pillActive
                                RowLayout { id: repoRow; anchors.centerIn: parent; spacing: 8; Text { text: "\uf09b"; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 } Text { text: "horilover333/horilover-niri-dots"; color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true } }
                                MouseArea { id: repoMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Qt.openUrlExternally("https://github.com/horilover333/horilover-niri-dots") }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true; visible: settingsWin.currentTab === 0; spacing: 14

                            // Переключатель режима Pixel 16: Экран блокировки / Рабочий стол
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                width: 360; height: 42; radius: 21; color: settingsWin.surfaceCard
                                RowLayout {
                                    anchors.fill: parent; anchors.margins: 4; spacing: 4
                                    Repeater {
                                        model: [StateStore.tr("Рабочий стол", "Desktop"), StateStore.tr("Экран блокировки", "Lockscreen")]
                                        Rectangle {
                                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 17
                                            color: settingsWin.customTarget === index ? settingsWin.accent : "transparent"
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                            Text {
                                                anchors.centerIn: parent; text: modelData
                                                color: settingsWin.customTarget === index ? settingsWin.fgOnAccent : settingsWin.fgMuted
                                                font.pixelSize: 12; font.bold: true
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: settingsWin.customTarget = index }
                                        }
                                    }
                                }
                            }

                            // Крупное превью выбранного экрана
                            Rectangle {
                                Layout.fillWidth: true; height: 196; radius: 24
                                color: settingsWin.surfaceBanner; border.width: 2; border.color: settingsWin.pillActive; clip: true
                                // 1. Нижний слой: предыдущие обои со строгим скруглением по углам баннера
                                Image { id: pBgSrc; anchors.fill: parent; anchors.margins: 2; source: settingsWin.prevWallpaper; fillMode: Image.PreserveAspectCrop; visible: false }
                                Rectangle { id: pBgMask; anchors.fill: pBgSrc; radius: 22; visible: false; layer.enabled: true }
                                MultiEffect {
                                    anchors.fill: pBgSrc
                                    source: pBgSrc
                                    visible: settingsWin.prevWallpaper !== ""
                                    maskEnabled: true
                                    maskSource: pBgMask
                                }

                                // 2. Верхний слой: идеальный круг из центра, обрезанный строго по скруглённым углам баннера
                                Image { id: growWpSrc; anchors.fill: parent; anchors.margins: 2; source: settingsWin.currentWallpaper; fillMode: Image.PreserveAspectCrop; visible: false }
                                Canvas {
                                    id: growWpMask
                                    anchors.fill: growWpSrc
                                    visible: false
                                    layer.enabled: true
                                    property real prog: settingsWin.wpGrowProgress
                                    onProgChanged: requestPaint()
                                    onWidthChanged: requestPaint()
                                    onHeightChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.reset()
                                        var r = 22, w = width, h = height
                                        ctx.beginPath()
                                        ctx.moveTo(r, 0)
                                        ctx.lineTo(w - r, 0)
                                        ctx.quadraticCurveTo(w, 0, w, r)
                                        ctx.lineTo(w, h - r)
                                        ctx.quadraticCurveTo(w, h, w - r, h)
                                        ctx.lineTo(r, h)
                                        ctx.quadraticCurveTo(0, h, 0, h - r)
                                        ctx.lineTo(0, r)
                                        ctx.quadraticCurveTo(0, 0, r, 0)
                                        ctx.closePath()
                                        ctx.clip()

                                        var maxD = Math.hypot(w, h) / 2
                                        ctx.fillStyle = "#ffffff"
                                        ctx.beginPath()
                                        ctx.arc(w / 2, h / 2, maxD * prog, 0, Math.PI * 2)
                                        ctx.fill()
                                    }
                                }
                                MultiEffect {
                                    id: prevWallEffect
                                    anchors.fill: growWpSrc
                                    source: growWpSrc
                                    visible: settingsWin.currentWallpaper !== "" && !(settingsWin.customTarget === 1 && settingsWin.lockWallMode === 2)
                                    maskEnabled: true
                                    maskSource: growWpMask
                                    blurEnabled: false
                                }
                                Item {
                                    id: prevBlurContainer
                                    anchors.fill: growWpSrc
                                    visible: opacity > 0.005 && settingsWin.currentWallpaper !== ""
                                    opacity: (settingsWin.customTarget === 1 && (settingsWin.lockWallMode === 1 || settingsWin.lockWallMode === 3)) ? 1.0 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }
                                    layer.enabled: true

                                    MultiEffect {
                                        anchors.fill: parent
                                        source: growWpSrc
                                        maskEnabled: true
                                        maskSource: growWpMask
                                        blurEnabled: true
                                        blur: settingsWin.lockWallMode === 1 ? 1.0 : 0.55
                                        blurMax: settingsWin.lockWallMode === 1 ? 64 : 28
                                        autoPaddingEnabled: false
                                    }
                                }
                                ShaderEffectSource {
                                    id: prevRippleTex
                                    sourceItem: growWpSrc
                                    hideSource: false
                                    live: true
                                    visible: false
                                }
                                ShaderEffect {
                                    id: prevRippleShader
                                    anchors.fill: growWpSrc
                                    visible: false
                                    property variant src: prevRippleTex
                                    property real phase: 0.0
                                    property real aspect: width > 0 && height > 0 ? width / height : 1.77
                                    fragmentShader: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shaders/ripple.frag.qsb"
                                    NumberAnimation on phase {
                                        from: 0; to: 62.8318
                                        duration: 24000
                                        loops: Animation.Infinite
                                        running: settingsWin.visible && settingsWin.customTarget === 1 && settingsWin.lockWallMode === 2
                                    }
                                }
                                MultiEffect {
                                    anchors.fill: growWpSrc
                                    source: prevRippleShader
                                    visible: opacity > 0.01
                                    opacity: (settingsWin.currentWallpaper !== "" && settingsWin.customTarget === 1 && settingsWin.lockWallMode === 2) ? 1.0 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                    maskEnabled: true
                                    maskSource: growWpMask
                                }

                                // Общая тонировка поверх обоев (чтобы слои не просвечивали друг в друга)
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 22
                                    color: settingsWin.surfaceBanner
                                    opacity: settingsWin.customTarget === 1 ? (settingsWin.lockWallMode === 1 ? 0.22 : 0.16) : 0.68
                                    Behavior on opacity { NumberAnimation { duration: 220 } }
                                }

                                // Живой эффект режима обоев в превью (Блюр / Рябь / Неон)
                                Rectangle {
                                    anchors.fill: parent; radius: 22
                                    visible: settingsWin.customTarget === 1 && settingsWin.lockWallMode === 0
                                    color: "#22000000"
                                }
                                Rectangle {
                                    anchors.fill: parent; radius: 22
                                    visible: opacity > 0.01
                                    color: "transparent"
                                    border.width: 3; border.color: settingsWin.accent
                                    opacity: (settingsWin.customTarget === 1 && settingsWin.lockWallMode === 3) ? 0.75 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(settingsWin.accent.r, settingsWin.accent.g, settingsWin.accent.b, 0.28) }
                                        GradientStop { position: 0.5; color: "#55090708" }
                                        GradientStop { position: 1.0; color: Qt.rgba(0.48, 0.30, 1.0, 0.32) }
                                    }
                                }
                                SequentialAnimation {
                                    id: wallModePulse
                                    NumberAnimation { target: growWpSrc; property: "scale"; to: 1.05; duration: 130; easing.type: Easing.OutQuad }
                                    NumberAnimation { target: growWpSrc; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutQuint }
                                }
                                // Превью Экрана блокировки (Pixel или Caelestia Bento)
                                Item {
                                    anchors.fill: parent; visible: settingsWin.customTarget === 1

                                    // 1) Вариант Pixel Минимал
                                    ColumnLayout {
                                        anchors.fill: parent; anchors.margins: 16
                                        visible: opacity > 0.01
                                        opacity: settingsWin.lockLayout === 0 ? 1.0 : 0.0
                                        scale: settingsWin.lockLayout === 0 ? 1.0 : 0.94
                                        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                                        RowLayout {
                                            Text { text: "  " + StateStore.tr("Ср, 16 дек.", "Wed, 16 Dec"); color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true }
                                            Item { Layout.fillWidth: true }
                                            Text { text: StateStore.tr("-10° • Стерлитамак", "-10° • Sterlitamak"); color: settingsWin.accent; font.pixelSize: 11; font.bold: true }
                                        }
                                        Item { Layout.fillHeight: true }
                                        Item {
                                            Layout.alignment: Qt.AlignHCenter
                                            width: 180; height: 84
                                            Repeater {
                                                model: 3
                                                Text {
                                                    anchors.centerIn: parent
                                                    horizontalAlignment: Text.AlignHCenter
                                                    text: index === 2 ? "22
24" : "22:24"
                                                    lineHeight: index === 2 ? 0.82 : 1.0
                                                    color: index === 1 ? settingsWin.accent : settingsWin.fgMain
                                                    font.family: index === 0 ? "Noto Sans" : "JetBrainsMono Nerd Font"
                                                    font.pixelSize: index === 1 ? 50 : (index === 2 ? 42 : 46)
                                                    font.weight: index === 0 ? Font.Light : Font.Black
                                                    visible: opacity > 0.01
                                                    opacity: settingsWin.clockStyle === index ? 1.0 : 0.0
                                                    scale: settingsWin.clockStyle === index ? 1.0 : 0.88
                                                    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                                                }
                                            }
                                        }
                                        Item { Layout.fillHeight: true }
                                        Rectangle {
                                            Layout.alignment: Qt.AlignHCenter; height: 28; width: 170; radius: 14
                                            color: settingsWin.surfaceCard; border.width: 1; border.color: settingsWin.pillActive
                                            RowLayout {
                                                anchors.centerIn: parent; spacing: 6
                                                Text { text: "\uf023"; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                                                Text { text: StateStore.tr("Введите пароль...", "Enter password..."); color: settingsWin.fgMuted; font.pixelSize: 10 }
                                            }
                                        }
                                    }

                                    // 2) Вариант Caelestia Bento (как на 4-м скрине)
                                    RowLayout {
                                        anchors.fill: parent; anchors.margins: 12; spacing: 8
                                        visible: opacity > 0.01
                                        opacity: settingsWin.lockLayout === 1 ? 1.0 : 0.0
                                        scale: settingsWin.lockLayout === 1 ? 1.0 : 1.05
                                        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }

                                        // Левая колонка: Погода + Fetch + Плеер
                                        ColumnLayout {
                                            Layout.preferredWidth: 145; Layout.fillHeight: true; spacing: 6
                                            Rectangle { Layout.fillWidth: true; height: 36; radius: 10; color: settingsWin.surfaceCard; Text { anchors.centerIn: parent; text: "\uf0c2  -10° " + StateStore.tr("Пасмурно", "Cloudy"); color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } }
                                            Rectangle {
                                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 10; color: settingsWin.surfaceCard
                                                RowLayout {
                                                    anchors.centerIn: parent; spacing: 8
                                                    Text { text: settingsWin.distroIcon; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 22 }
                                                    ColumnLayout { spacing: 1; Text { text: "OS: " + settingsWin.distroName; color: settingsWin.fgMain; font.pixelSize: 9 } Text { text: "WM: Niri"; color: settingsWin.fgMuted; font.pixelSize: 9 } }
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 34; radius: 10; color: settingsWin.pillActive; Text { anchors.centerIn: parent; text: "\uf001  " + StateStore.tr("Сейчас играет", "Now Playing"); color: settingsWin.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: true } }
                                        }

                                        // Центр: Часы + Аватарка + Пароль
                                        ColumnLayout {
                                            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 4
                                            Text { Layout.alignment: Qt.AlignHCenter; text: "22:24"; color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 26; font.bold: true }
                                            Text { Layout.alignment: Qt.AlignHCenter; text: StateStore.tr("Среда, 16 декабря", "Wednesday, Dec 16"); color: settingsWin.accent; font.pixelSize: 9; font.bold: true }
                                            Item { Layout.fillHeight: true }
                                            Rectangle {
                                                Layout.alignment: Qt.AlignHCenter; width: 52; height: 52; radius: 26; color: settingsWin.pillActive; border.width: 2; border.color: settingsWin.accent; clip: true
                                                Image { id: pAvSrc; anchors.fill: parent; anchors.margins: 2; cache: false; source: StateStore.avatarUrl; fillMode: Image.PreserveAspectCrop; visible: false }
                                                Rectangle { id: pAvMask; anchors.fill: parent; anchors.margins: 2; radius: 22; visible: false; layer.enabled: true }
                                                MultiEffect { anchors.fill: pAvSrc; source: pAvSrc; maskEnabled: true; maskSource: pAvMask }
                                            }
                                            Item { Layout.fillHeight: true }
                                            Rectangle {
                                                Layout.alignment: Qt.AlignHCenter; height: 24; width: 145; radius: 12; color: settingsWin.surfaceCard; border.width: 1; border.color: settingsWin.accent
                                                Text { anchors.centerIn: parent; text: "\uf023  " + StateStore.tr("Введите пароль...", "Enter password..."); color: settingsWin.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9 }
                                            }
                                        }

                                        // Правая колонка: 4 круговых датчика + Сводка
                                        ColumnLayout {
                                            Layout.preferredWidth: 145; Layout.fillHeight: true; spacing: 6
                                            GridLayout {
                                                Layout.fillWidth: true; Layout.preferredHeight: 84; columns: 2; rowSpacing: 5; columnSpacing: 5
                                                Repeater {
                                                    model: ["\uf2db", "\uf2c9", "\uf1c0", "\uf0a0"]
                                                    Rectangle {
                                                        Layout.fillWidth: true; Layout.fillHeight: true; radius: 10; color: settingsWin.surfaceCard
                                                        Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "transparent"; border.width: 2; border.color: settingsWin.accent; Text { anchors.centerIn: parent; text: modelData; color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } }
                                                    }
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; Layout.fillHeight: true; radius: 10; color: settingsWin.surfaceCard; Text { anchors.centerIn: parent; text: StateStore.tr("Сводка сессии", "Session Summary"); color: settingsWin.fgMuted; font.pixelSize: 9 } }
                                        }
                                    }
                                }

                                // Вариант 1: Превью рабочего стола
                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 16; spacing: 10; visible: settingsWin.customTarget === 0
                                    Rectangle {
                                        Layout.fillWidth: true; height: 28; radius: Math.min(14, settingsWin.cornerRadius); color: settingsWin.surfaceCard
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 6
                                            Rectangle { width: 16; height: 16; radius: 8; color: settingsWin.accent }
                                            Repeater { model: 4; Rectangle { width: index === 0 ? 22 : 10; height: 10; radius: 5; color: index === 0 ? settingsWin.accent : settingsWin.surfaceHigh } }
                                            Item { Layout.fillWidth: true }
                                            Text { text: settingsWin.hwHost + " • " + settingsWin.schemeName; color: settingsWin.fgMain; font.pixelSize: 11; font.bold: true }
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                                        Rectangle {
                                            Layout.fillWidth: true; Layout.fillHeight: true; radius: settingsWin.cornerRadius; color: settingsWin.surfaceCard
                                            ColumnLayout {
                                                anchors.centerIn: parent; spacing: 3
                                                Text { text: StateStore.tr("Bento Карточки • ", "Bento Cards • ") + settingsWin.cornerRadius + "px"; color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true }
                                                Text { text: StateStore.tr("Отступы экрана: ", "Screen Gaps: ") + settingsWin.outerGaps + "px"; color: settingsWin.accent; font.pixelSize: 11 }
                                            }
                                        }
                                        Rectangle {
                                            width: 110; Layout.fillHeight: true; radius: settingsWin.cornerRadius; color: settingsWin.pillActive
                                            Text { anchors.centerIn: parent; text: settingsWin.distroIcon; color: settingsWin.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 28 }
                                        }
                                    }
                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter; spacing: 16
                                        Repeater {
                                            model: ["\uf120", "\uf269", "\uf07b", "\uf001", "\uf013"]
                                            Rectangle {
                                                width: 34; height: 34; radius: Math.min(17, Math.round(settingsWin.cornerRadius * 0.65))
                                                color: settingsWin.themedIcons ? settingsWin.pillActive : settingsWin.surfaceHigh
                                                Text { anchors.centerIn: parent; text: modelData; color: settingsWin.themedIcons ? settingsWin.accent : settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14 }
                                            }
                                        }
                                    }
                                }
                            }
                            // === ГАЛЕРЕЯ ОБОЕВ (~/Pictures/wallpapers) ===
                            Rectangle {
                                Layout.fillWidth: true
                                visible: settingsWin.customTarget === 0
                                height: 124
                                radius: 22
                                color: settingsWin.surfaceCard

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: StateStore.tr("Обои рабочего стола", "Desktop Wallpaper"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true }
                                        Item { Layout.fillWidth: true }
                                        Text { text: settingsWin.wallpaperList.length + StateStore.tr(" шт.", " pcs."); color: settingsWin.fgMuted; font.pixelSize: 11 }
                                    }

                                    ListView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        orientation: ListView.Horizontal
                                        spacing: 10
                                        clip: true
                                        model: settingsWin.wallpaperList

                                        delegate: Item {
                                            readonly property string fileUrl: "file://" + modelData
                                            readonly property bool isCurrent: settingsWin.currentWallpaper === fileUrl

                                            width: 136
                                            height: ListView.view.height
                                            scale: wpM.pressed ? 0.94 : (wpM.containsMouse ? 1.03 : 1.0)
                                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                                            Image {
                                                id: wpThumbSrc
                                                anchors.fill: parent
                                                anchors.margins: 1
                                                Behavior on anchors.margins { NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }
                                                source: fileUrl
                                                sourceSize.width: 320
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                visible: false
                                            }
                                            Rectangle {
                                                id: wpThumbMask
                                                anchors.fill: wpThumbSrc
                                                radius: 13
                                                visible: false
                                                layer.enabled: true
                                            }
                                            MultiEffect {
                                                anchors.fill: wpThumbSrc
                                                source: wpThumbSrc
                                                maskEnabled: true
                                                maskSource: wpThumbMask
                                            }

                                            // Скруглённая рамка поверх картинки (не обрезается и светится акцентом)
                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 14
                                                color: "transparent"
                                                border.width: isCurrent ? 2.5 : (wpM.containsMouse ? 1.5 : 0)
                                                border.color: isCurrent ? settingsWin.accent : settingsWin.pillActive
                                                Behavior on border.width { NumberAnimation { duration: 160 } }
                                                Behavior on border.color { ColorAnimation { duration: 160 } }
                                            }

                                            // Значок галочки с пружинным появлением
                                            Rectangle {
                                                width: 24; height: 24; radius: 12
                                                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 8
                                                color: settingsWin.accent
                                                opacity: isCurrent ? 1.0 : 0.0
                                                scale: isCurrent ? 1.0 : 0.4
                                                Behavior on opacity { NumberAnimation { duration: 180 } }
                                                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                                                Text { anchors.centerIn: parent; text: ""; color: settingsWin.fgOnAccent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                                            }

                                            MouseArea {
                                                id: wpM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: settingsWin.applyWallpaper(modelData)
                                            }
                                        }
                                    }
                                }
                            }

                            // Общая палитра Material You
                            Rectangle {
                                Layout.fillWidth: true; height: 112; radius: 22; color: settingsWin.surfaceCard
                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 8
                                    Text { text: StateStore.tr("Цветовая палитра (Material You)", "Color Palette (Material You)"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true }
                                    RowLayout {
                                        Layout.alignment: Qt.AlignHCenter; spacing: 22
                                        Repeater {
                                            model: settingsWin.schemes
                                            Rectangle {
                                                width: 50; height: 50; radius: 25
                                                color: settingsWin.schemeName === modelData.name ? settingsWin.surfaceHigh : "transparent"
                                                border.width: settingsWin.schemeName === modelData.name ? 2 : 0; border.color: modelData.accent
                                                Canvas {
                                                    anchors.centerIn: parent; width: 38; height: 38
                                                    antialiasing: true
                                                    property color c1: modelData.accent
                                                    property color c2: modelData.pill
                                                    property color c3: modelData.fgPill
                                                    onC1Changed: requestPaint()
                                                    onVisibleChanged: if (visible) requestPaint()
                                                    onPaint: {
                                                        var ctx = getContext("2d")
                                                        ctx.reset()
                                                        ctx.antialiasing = true
                                                        ctx.fillStyle = c1; ctx.beginPath(); ctx.moveTo(19, 19); ctx.arc(19, 19, 18, Math.PI, 0); ctx.fill()
                                                        ctx.fillStyle = c3; ctx.beginPath(); ctx.moveTo(19, 19); ctx.arc(19, 19, 18, 0, Math.PI / 2); ctx.fill()
                                                        ctx.fillStyle = c2; ctx.beginPath(); ctx.moveTo(19, 19); ctx.arc(19, 19, 18, Math.PI / 2, Math.PI); ctx.fill()
                                                    }
                                                }
                                                Rectangle {
                                                    visible: settingsWin.schemeName === modelData.name; anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: settingsWin.surfaceLowest
                                                    Text { anchors.centerIn: parent; text: "\uf00c"; color: modelData.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9 }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: settingsWin.applyScheme(settingsWin.schemes[index]) }
                                            }
                                        }
                                    }
                                }
                            }
                            // Настройки ТОЛЬКО для Экрана блокировки
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 12; visible: settingsWin.customTarget === 1

                                Rectangle {
                                    Layout.fillWidth: true; height: 84; radius: settingsWin.cornerRadius; color: settingsWin.surfaceCard
                                    ColumnLayout {
                                        anchors.fill: parent; anchors.margins: 14; spacing: 8
                                        Text { text: StateStore.tr("Макет экрана блокировки", "Lockscreen Style"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true }
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 8
                                            Repeater {
                                                model: [
                                                    { icon: "", ru: "Pixel Минимал", en: "Pixel Minimal" },
                                                    { icon: "", ru: "Caelestia Bento", en: "Caelestia Bento" }
                                                ]
                                                Rectangle {
                                                    required property var modelData
                                                    required property int index
                                                    readonly property bool active: settingsWin.lockLayout === index
                                                    Layout.fillWidth: true; height: 34; radius: 12
                                                    color: active ? settingsWin.pillActive : (llMa.containsMouse ? settingsWin.surfaceBanner : settingsWin.surfaceHigh)
                                                    border.width: active ? 1.5 : 0; border.color: settingsWin.accent
                                                    scale: llMa.pressed ? 0.96 : 1.0
                                                    Behavior on color { ColorAnimation { duration: 160 } }
                                                    Behavior on scale { NumberAnimation { duration: 100 } }
                                                    Row {
                                                        anchors.centerIn: parent; spacing: 8
                                                        Text { text: modelData.icon; color: active ? settingsWin.accent : settingsWin.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                                                        Text { text: StateStore.tr(modelData.ru, modelData.en); color: active ? settingsWin.fgPillActive : settingsWin.fgMain; font.pixelSize: 12; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                                                    }
                                                    MouseArea { id: llMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.lockLayout = index; StateStore.lockLayout = index; settingsWin.saveSettings() } }
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 12

                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 84; radius: settingsWin.cornerRadius; color: settingsWin.surfaceCard
                                        enabled: settingsWin.lockLayout === 0
                                        opacity: settingsWin.lockLayout === 0 ? 1.0 : 0.38
                                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                        ColumnLayout {
                                            anchors.fill: parent; anchors.margins: 14; spacing: 8
                                            Text { text: StateStore.tr("Шрифт часов", "Clock Font"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true }
                                            RowLayout {
                                                Layout.fillWidth: true; spacing: 6
                                                Repeater {
                                                    model: [StateStore.tr("Тонкие", "Thin"), StateStore.tr("Акцент", "Accent"), StateStore.tr("Стек 2x2", "Stack 2x2")]
                                                    Rectangle {
                                                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 34; radius: 12
                                                        color: settingsWin.clockStyle === index ? settingsWin.pillActive : (cfMa.containsMouse ? Qt.lighter(settingsWin.surfaceHigh, 1.15) : settingsWin.surfaceHigh)
                                                        border.width: settingsWin.clockStyle === index ? 1.5 : 0; border.color: settingsWin.accent
                                                        scale: cfMa.pressed ? 0.94 : (cfMa.containsMouse ? 1.02 : 1.0)
                                                        Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
                                                        Behavior on border.width { NumberAnimation { duration: 150 } }
                                                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                                                        Text {
                                                            anchors.centerIn: parent; text: modelData
                                                            color: settingsWin.clockStyle === index ? settingsWin.fgPillActive : settingsWin.fgMain
                                                            Behavior on color { ColorAnimation { duration: 160 } }
                                                            font.pixelSize: 11; font.bold: true
                                                        }
                                                        MouseArea { id: cfMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.clockStyle = index; StateStore.clockStyle = index; settingsWin.saveSettings(); StateStore.accent = settingsWin.accent; StateStore.pillActive = pillActive; StateStore.fgPillActive = fgPillActive; StateStore.fgOnAccent = fgOnAccent; saveSettings() } }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 84; radius: settingsWin.cornerRadius; color: settingsWin.surfaceCard
                                        ColumnLayout {
                                            anchors.fill: parent; anchors.margins: 14; spacing: 8
                                            Text { text: StateStore.tr("Режим обоев блокировки", "Lockscreen Wallpaper Mode"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true }
                                            RowLayout {
                                                Layout.fillWidth: true; spacing: 6
                                                Repeater {
                                                    model: [
                                                        { icon: "", ru: "Чистые", en: "Normal" },
                                                        { icon: "", ru: "Блюр", en: "Blur" },
                                                        { icon: "", ru: "Рябь", en: "Ripple" },
                                                        { icon: "", ru: "Неон", en: "Neon" }
                                                    ]
                                                    Rectangle {
                                                        required property var modelData
                                                        required property int index
                                                        readonly property bool active: settingsWin.lockWallMode === index
                                                        Layout.fillWidth: true; Layout.preferredWidth: 1; height: 34; radius: 12
                                                        color: active ? settingsWin.pillActive : (wmMa.containsMouse ? settingsWin.surfaceBanner : settingsWin.surfaceHigh)
                                                        border.width: active ? 1.5 : 0; border.color: settingsWin.accent
                                                        scale: wmMa.pressed ? 0.95 : 1.0
                                                        Behavior on color { ColorAnimation { duration: 160 } }
                                                        Behavior on scale { NumberAnimation { duration: 100 } }
                                                        Row {
                                                            anchors.centerIn: parent; spacing: 6
                                                            Text { text: modelData.icon; color: active ? settingsWin.accent : settingsWin.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                                                            Text { text: StateStore.tr(modelData.ru, modelData.en); color: active ? settingsWin.fgPillActive : settingsWin.fgMain; font.pixelSize: 10; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                                                        }
                                                        MouseArea { id: wmMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.lockWallMode = index; StateStore.lockWallMode = index; settingsWin.saveSettings(); settingsWin.saveSettings() } }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                }

                                Rectangle {
                                    Layout.fillWidth: true; height: 54; radius: 18; color: settingsWin.pillActive
                                    RowLayout {
                                        anchors.centerIn: parent; spacing: 8
                                        Text { text: "\uf023"; color: settingsWin.fgPillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 }
                                        Text { text: StateStore.tr("Проверить экран блокировки сейчас", "Test Lockscreen Now"); color: settingsWin.fgPillActive; font.pixelSize: 13; font.bold: true }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.isOpen = false; settingsWin.requestLock() } }
                                }
                            }

                            // Настройки ТОЛЬКО для Рабочего стола
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 12; visible: settingsWin.customTarget === 0

                                Rectangle {
                                    Layout.fillWidth: true; height: 84; radius: settingsWin.cornerRadius; color: settingsWin.surfaceCard
                                    ColumnLayout {
                                        anchors.fill: parent; anchors.margins: 14; spacing: 8
                                        RowLayout {
                                            Text { text: StateStore.tr("Скругление карточек и значков", "Card & Icon Corner Radius"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true; Layout.fillWidth: true }
                                            Text { text: settingsWin.cornerRadius + " px"; color: settingsWin.accent; font.pixelSize: 12; font.bold: true }
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 8
                                            Repeater {
                                                model: [ { r: 6, lbl: StateStore.tr("Строгая", "Sharp") }, { r: 14, lbl: StateStore.tr("Мягкая", "Soft") }, { r: 24, lbl: "Pixel" } ]
                                                Rectangle {
                                                    Layout.fillWidth: true; Layout.preferredWidth: 1; height: 34; radius: Math.min(17, Math.round(modelData.r * 0.6))
                                                    color: settingsWin.cornerRadius === modelData.r ? settingsWin.pillActive : settingsWin.surfaceHigh
                                                    border.width: settingsWin.cornerRadius === modelData.r ? 1.5 : 0; border.color: settingsWin.accent
                                                    scale: rBtnMouse.pressed ? 0.96 : 1.0
                                                    Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                                    Behavior on border.color { ColorAnimation { duration: 200 } }
                                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                                                    Text { anchors.centerIn: parent; text: modelData.lbl; color: settingsWin.cornerRadius === modelData.r ? settingsWin.fgPillActive : settingsWin.fgMain; font.pixelSize: 12; font.bold: settingsWin.cornerRadius === modelData.r }
                                                    MouseArea { id: rBtnMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.cornerRadius = modelData.r; StateStore.cardRadius = modelData.r; saveSettings() } }
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true; spacing: 12
                                    Rectangle {
                                        Layout.fillWidth: true; height: 64; radius: settingsWin.cornerRadius; color: settingsWin.themedIcons ? settingsWin.pillActive : settingsWin.surfaceCard
                                        scale: thMouse.pressed ? 0.98 : 1.0
                                        Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                                        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "\uf1fc"; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 }
                                            Text { text: settingsWin.themedIcons ? StateStore.tr("Тематические значки: Вкл", "Themed Icons: On") : StateStore.tr("Тематические значки: Выкл", "Themed Icons: Off"); color: settingsWin.fgMain; font.pixelSize: 12; font.bold: true }
                                        }
                                        MouseArea { id: thMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.themedIcons = !settingsWin.themedIcons; StateStore.themedIcons = settingsWin.themedIcons; saveSettings() } }
                                    }
                                    
                                }
                            }
                        }

                        DisplayTab { Layout.fillWidth: true; visible: settingsWin.currentTab === 1; win: settingsWin }
                        KeyboardTab { Layout.fillWidth: true; visible: settingsWin.currentTab === 2; win: settingsWin }
                        AutostartTab { Layout.fillWidth: true; visible: settingsWin.currentTab === 3; win: settingsWin }
                        SoundNetTab { Layout.fillWidth: true; visible: settingsWin.currentTab === 4; win: settingsWin }
                        NiriEnvTab { Layout.fillWidth: true; visible: settingsWin.currentTab === 5; win: settingsWin }

                        ColumnLayout {
                            Layout.fillWidth: true; visible: settingsWin.currentTab === 6 && !settingsWin.showUpdatePage; spacing: 14

                            Rectangle {
                                Layout.fillWidth: true; height: 192; radius: 24; color: settingsWin.surfaceBanner; border.width: 1; border.color: settingsWin.pillActive; clip: true
                                Canvas {
                                    id: heroCanvas; anchors.fill: parent; property real t: 0.0
                                    Timer { interval: 33; running: settingsWin.visible && settingsWin.currentTab === 6 && !settingsWin.showUpdatePage; repeat: true; onTriggered: { heroCanvas.t += 0.025; heroCanvas.requestPaint() } }
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                                        ctx.save()
                                        ctx.beginPath(); ctx.roundedRect(1, 1, width - 2, height - 2, 23, 23); ctx.clip()
                                        var x1 = width * (0.72 + Math.sin(t) * 0.14), y1 = height * (0.28 + Math.cos(t * 0.8) * 0.18)
                                        var g1 = ctx.createRadialGradient(x1, y1, 8, x1, y1, 240); g1.addColorStop(0, settingsWin.accent); g1.addColorStop(1, "transparent")
                                        ctx.globalAlpha = 0.36; ctx.fillStyle = g1; ctx.beginPath(); ctx.arc(x1, y1, 240, 0, Math.PI * 2); ctx.fill()
                                        var x2 = width * (0.28 + Math.cos(t * 0.7) * 0.14), y2 = height * (0.88 + Math.sin(t * 0.9) * 0.15)
                                        var g2 = ctx.createRadialGradient(x2, y2, 10, x2, y2, 250); g2.addColorStop(0, "#7c4dff"); g2.addColorStop(0.55, settingsWin.pillActive); g2.addColorStop(1, "transparent")
                                        ctx.globalAlpha = 0.44; ctx.fillStyle = g2; ctx.beginPath(); ctx.arc(x2, y2, 250, 0, Math.PI * 2); ctx.fill(); ctx.globalAlpha = 1.0
                                        ctx.restore()
                                    }
                                }
                                ColumnLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text { Layout.alignment: Qt.AlignHCenter; text: settingsWin.distroName; color: settingsWin.fgMain; font.pixelSize: 38; font.bold: true }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: "v" + settingsWin.localVersion; color: settingsWin.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; font.bold: true }
                                    Rectangle {
                                        Layout.alignment: Qt.AlignHCenter; height: 26; width: statusLbl.implicitWidth + 24; radius: 13; color: settingsWin.surfaceCard; border.width: 1; border.color: settingsWin.pillActive
                                        Text { id: statusLbl; anchors.centerIn: parent; text: settingsWin.hasOtaUpdate ? (StateStore.tr("Доступно обновление ", "Update Available ") + settingsWin.remoteVersion) : StateStore.tr("Обновление не требуется", "Up to Date"); color: settingsWin.fgPillActive; font.pixelSize: 11; font.bold: true }
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { settingsWin.showUpdatePage = true; settingsWin.checkSystemUpdates() } }
                            }

                            RowLayout {
                                Layout.fillWidth: true; spacing: 12
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1; height: 108; radius: 22; color: settingsWin.surfaceCard
                                    border.width: settingsWin.editingHost || settingsWin.hostSavedPulse ? 1.5 : 0; border.color: settingsWin.accent
                                    Behavior on border.width { NumberAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.fill: parent; anchors.margins: 16; spacing: 14
                                        Item {
                                            width: 56; height: 56
                                            Item {
                                                anchors.fill: parent
                                                Image { id: profAvSrc; anchors.fill: parent; anchors.margins: 2; cache: false; source: StateStore.avatarUrl; fillMode: Image.PreserveAspectCrop; visible: false }
                                                Rectangle { id: profAvMask; anchors.fill: parent; anchors.margins: 2; radius: 26; visible: false; layer.enabled: true }
                                                MultiEffect { anchors.fill: profAvSrc; source: profAvSrc; maskEnabled: true; maskSource: profAvMask }
                                                Rectangle { anchors.fill: parent; radius: 28; color: "transparent"; border.width: 2; border.color: avMouse.containsMouse ? "#ffffff" : settingsWin.accent }
                                            }
                                            Rectangle { width: 22; height: 22; radius: 11; anchors.right: parent.right; anchors.bottom: parent.bottom; color: settingsWin.accent; Text { anchors.centerIn: parent; text: "\uf030"; color: settingsWin.fgOnAccent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } }
                                            MouseArea {
                                                id: avMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    settingsWin.avatarPickerOpen = !settingsWin.avatarPickerOpen
                                                    if (settingsWin.avatarPickerOpen) { avScanProc.running = false; avScanProc.running = true }
                                                }
                                            }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 4
                                            RowLayout {
                                                Layout.fillWidth: true; spacing: 6
                                                Text { text: StateStore.tr("Имя устройства", "Device Name"); color: settingsWin.fgMuted; font.pixelSize: 12 }

                                                // Кнопка Карандаш (когда не редактируем) или Галочка (подтвердить)
                                                Rectangle {
                                                    width: 26; height: 26; radius: 13
                                                    color: settingsWin.editingHost ? settingsWin.accent : (okBtnM.containsMouse ? settingsWin.pillActive : settingsWin.surfaceHigh)
                                                    scale: okBtnM.pressed ? 0.88 : 1.0
                                                    Behavior on scale { NumberAnimation { duration: 100 } }
                                                    Text { anchors.centerIn: parent; text: settingsWin.editingHost ? "\uf00c" : "\uf040"; color: settingsWin.editingHost ? settingsWin.fgOnAccent : settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                                                    MouseArea {
                                                        id: okBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            if (settingsWin.editingHost) {
                                                                var val = hostEdit.text.trim()
                                                                if (val.length > 0) {
                                                                    settingsWin.hwHost = val
                                                                    settingsWin.customHost = val
                                                                    StateStore.accent = settingsWin.accent; StateStore.pillActive = pillActive; StateStore.fgPillActive = fgPillActive; StateStore.fgOnAccent = fgOnAccent; saveSettings()
                                                                    settingsWin.hostSavedPulse = true
                                                                    hostPulseTimer.restart()
                                                                    Quickshell.execDetached(["hostnamectl", "set-hostname", val])
                                                                }
                                                                settingsWin.editingHost = false
                                                            } else {
                                                                hostEdit.text = settingsWin.hwHost
                                                                settingsWin.editingHost = true
                                                                hostEdit.forceActiveFocus()
                                                            }
                                                        }
                                                    }
                                                }

                                                // Кнопка Крестик (появляется только при редактировании для отмены)
                                                Rectangle {
                                                    visible: settingsWin.editingHost
                                                    width: 26; height: 26; radius: 13
                                                    color: cancelBtnM.containsMouse ? "#592b2b" : settingsWin.surfaceHigh
                                                    scale: cancelBtnM.pressed ? 0.88 : 1.0
                                                    Behavior on scale { NumberAnimation { duration: 100 } }
                                                    Text { anchors.centerIn: parent; text: "\uf00d"; color: "#ffb4ab"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                                                    MouseArea {
                                                        id: cancelBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        onClicked: settingsWin.editingHost = false
                                                    }
                                                }
                                            }

                                            Text {
                                                visible: !settingsWin.editingHost; Layout.fillWidth: true; text: settingsWin.hwHost
                                                color: settingsWin.hostSavedPulse ? settingsWin.accent : settingsWin.fgMain
                                                scale: settingsWin.hostSavedPulse ? 1.06 : 1.0; transformOrigin: Item.Left
                                                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                                                Behavior on color { ColorAnimation { duration: 260 } }
                                                font.pixelSize: 16; font.bold: true; elide: Text.ElideRight
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { hostEdit.text = settingsWin.hwHost; settingsWin.editingHost = true; hostEdit.forceActiveFocus() } }
                                            }

                                            Rectangle {
                                                visible: settingsWin.editingHost; Layout.fillWidth: true; height: 30; radius: 10; color: settingsWin.surfaceHigh; border.width: 1; border.color: settingsWin.accent
                                                TextInput {
                                                    id: hostEdit; anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter
                                                    color: settingsWin.fgMain; font.pixelSize: 14; font.bold: true; clip: true; selectByMouse: true
                                                    onAccepted: {
                                                        var val = text.trim()
                                                        if (val.length > 0) {
                                                            settingsWin.hwHost = val
                                                            settingsWin.customHost = val
                                                            StateStore.accent = settingsWin.accent; StateStore.pillActive = pillActive; StateStore.fgPillActive = fgPillActive; StateStore.fgOnAccent = fgOnAccent; saveSettings()
                                                            settingsWin.hostSavedPulse = true
                                                            hostPulseTimer.restart()
                                                            Quickshell.execDetached(["hostnamectl", "set-hostname", val])
                                                        }
                                                        settingsWin.editingHost = false
                                                    }
                                                    Keys.onEscapePressed: settingsWin.editingHost = false
                                                }
                                            }
                                            Text { text: "Uptime: " + (StateStore.lang === "en" ? settingsWin.hwUptime.replace("д", "d").replace("ч", "h").replace("мин", "min") : settingsWin.hwUptime); color: settingsWin.accent; font.pixelSize: 11 }
                                        }
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1; height: 108; radius: 22; color: settingsWin.surfaceCard
                                    ColumnLayout {
                                        anchors.fill: parent; anchors.margins: 16; spacing: 8
                                        Rectangle {
                                            Layout.fillWidth: true; height: 14; radius: 7; color: settingsWin.surfaceHigh; clip: true
                                            Rectangle { width: Math.max(14, parent.width * settingsWin.animatedDiskRatio); height: 14; radius: 7; color: settingsWin.accent; Behavior on color { ColorAnimation { duration: 180 } } }
                                        }
                                        Item { Layout.fillHeight: true }
                                        Text { text: StateStore.tr("Память (NVMe / Root)", "Storage (NVMe / Root)"); color: settingsWin.fgMuted; font.pixelSize: 12 }
                                        Text { text: (StateStore.lang === "en" ? settingsWin.hwDiskText.replace(/ГБ/g, "GB") : settingsWin.hwDiskText); color: settingsWin.fgMain; font.pixelSize: 16; font.bold: true }
                                    }
                                }
                            }
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: settingsWin.avatarPickerOpen ? 128 : 0
                                visible: Layout.preferredHeight > 1
                                clip: true
                                Behavior on Layout.preferredHeight { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

                                Rectangle {
                                    anchors.fill: parent; radius: 22; color: settingsWin.surfaceCard; border.width: 1; border.color: settingsWin.accent
                                    opacity: settingsWin.avatarPickerOpen ? 1.0 : 0.0
                                    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                                    ColumnLayout {
                                        anchors.fill: parent; anchors.margins: 14; spacing: 8
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "\uf030  " + StateStore.tr("Выберите фото профиля из ~/Pictures", "Pick Avatar from ~/Pictures"); color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; font.bold: true }
                                            Item { Layout.fillWidth: true }
                                            Rectangle {
                                                height: 24; width: 24; radius: 12; color: settingsWin.surfaceHigh
                                                Text { anchors.centerIn: parent; text: "\uf00d"; color: settingsWin.fgMuted; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11 }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: settingsWin.avatarPickerOpen = false }
                                            }
                                        }

                                        ListView {
                                            Layout.fillWidth: true; Layout.preferredHeight: 68
                                            orientation: ListView.Horizontal; spacing: 10; clip: true
                                            model: settingsWin.avatarChoices
                                            delegate: Rectangle {
                                                width: 64; height: 64; radius: 32; color: settingsWin.surfaceHigh; border.width: 2; border.color: avItemM.containsMouse ? settingsWin.accent : "transparent"; clip: true
                                                scale: avItemM.pressed ? 0.90 : (avItemM.containsMouse ? 1.07 : 1.0)
                                                Behavior on scale { NumberAnimation { duration: 110 } }
                                                Image { id: gAvSrc; anchors.fill: parent; anchors.margins: 2; source: "file://" + modelData; sourceSize.width: 160; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: false } Rectangle { id: gAvMask; anchors.fill: parent; anchors.margins: 2; radius: 30; visible: false; layer.enabled: true } MultiEffect { anchors.fill: gAvSrc; source: gAvSrc; maskEnabled: true; maskSource: gAvMask }
                                                MouseArea {
                                                    id: avItemM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        setAvProc.targetPath = modelData
                                                        setAvProc.running = false
                                                        setAvProc.running = true
                                                        settingsWin.avatarPickerOpen = false
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: specsCol.implicitHeight + 24; radius: 22; color: settingsWin.surfaceCard
                                ColumnLayout {
                                    id: specsCol; anchors.fill: parent; anchors.margins: 16; spacing: 11
                                    RowLayout { Layout.fillWidth: true; Text { text: StateStore.tr("Процессор", "Processor"); color: settingsWin.fgMuted; font.pixelSize: 13 } Item { Layout.fillWidth: true } Text { text: settingsWin.hwCpu; color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; Layout.maximumWidth: 420 } }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: settingsWin.surfaceHigh }
                                    RowLayout { Layout.fillWidth: true; Text { text: StateStore.tr("Графика", "Graphics"); color: settingsWin.fgMuted; font.pixelSize: 13 } Item { Layout.fillWidth: true } Text { text: settingsWin.hwGpu; color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight; Layout.maximumWidth: 440 } }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: settingsWin.surfaceHigh }
                                    RowLayout { Layout.fillWidth: true; Text { text: "RAM"; color: settingsWin.fgMuted; font.pixelSize: 13 } Item { Layout.fillWidth: true } Text { text: (StateStore.lang === "en" ? settingsWin.hwRamMain.replace("ГБ", "GB").replace(",", ".") : settingsWin.hwRamMain); color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true } }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: settingsWin.surfaceHigh }
                                    RowLayout { Layout.fillWidth: true; Text { text: StateStore.tr("Версия ядра", "Kernel Version"); color: settingsWin.fgMuted; font.pixelSize: 13 } Item { Layout.fillWidth: true } Text { text: settingsWin.hwKernel; color: settingsWin.fgMain; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; font.bold: true } }
                                    Rectangle { Layout.fillWidth: true; height: 1; color: settingsWin.surfaceHigh }
                                    RowLayout { Layout.fillWidth: true; Text { text: StateStore.tr("Среда и композитор", "Shell & Compositor"); color: settingsWin.fgMuted; font.pixelSize: 13 } Item { Layout.fillWidth: true } Text { text: "Quickshell • Niri Wayland"; color: settingsWin.accent; font.pixelSize: 13; font.bold: true } }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true; visible: settingsWin.currentTab === 6 && settingsWin.showUpdatePage; spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Rectangle {
                                    Layout.preferredHeight: 36; Layout.preferredWidth: backRowUpd.implicitWidth + 34; height: 36; width: backRowUpd.implicitWidth + 34; radius: 18; color: backUpdMa.containsMouse ? settingsWin.pillActive : settingsWin.surfaceCard; border.width: backUpdMa.containsMouse ? 1 : 0; border.color: settingsWin.accent; opacity: settingsWin.otaInstalling ? 0.45 : 1.0; Behavior on color { ColorAnimation { duration: 150 } }
                                    RowLayout { id: backRowUpd; anchors.centerIn: parent; spacing: 8; Text { text: "\uf060"; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 } Text { text: StateStore.tr("О системе", "About System"); color: settingsWin.fgMain; font.pixelSize: 13; font.bold: true } }
                                    MouseArea { id: backUpdMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !settingsWin.otaInstalling; onClicked: settingsWin.showUpdatePage = false }
                                }
                                Item { Layout.fillWidth: true }
                            }

                            Rectangle {
                                Layout.fillWidth: true; height: 250; radius: 24; color: settingsWin.surfaceBanner; border.width: 1; border.color: settingsWin.pillActive
                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 22; spacing: 10
                                    Item { Layout.fillHeight: true }
                                    Rectangle { Layout.alignment: Qt.AlignHCenter; width: 66; height: 66; radius: 22; color: settingsWin.pillActive; border.width: 2; border.color: settingsWin.accent; Text { anchors.centerIn: parent; text: settingsWin.distroIcon; color: settingsWin.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 30 } }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: settingsWin.distroName + " • v" + (settingsWin.hasOtaUpdate ? settingsWin.remoteVersion : settingsWin.localVersion); color: settingsWin.fgMain; font.pixelSize: 26; font.bold: true }
                                    Text { Layout.alignment: Qt.AlignHCenter; text: settingsWin.otaInstalling ? (settingsWin.otaStepText + " (" + settingsWin.otaProgress + "%)") : (settingsWin.checkingUpdates ? "Проверка репозитория на GitHub..." : (settingsWin.hasOtaUpdate ? "Доступна официальная сборка OTA из вашего GitHub" : StateStore.tr("Установлена последняя сборка • Обновление не требуется", "Latest build installed • Up to date"))); color: (settingsWin.hasOtaUpdate || settingsWin.otaInstalling) ? settingsWin.accent : settingsWin.fgMuted; font.pixelSize: 13; font.bold: settingsWin.hasOtaUpdate || settingsWin.otaInstalling }
                                    Rectangle { visible: settingsWin.otaInstalling; Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 420; height: 12; radius: 6; color: settingsWin.surfaceHigh; clip: true; Rectangle { height: parent.height; radius: 6; width: Math.max(12, parent.width * (settingsWin.otaProgress / 100.0)); color: settingsWin.accent; Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } } }
                                    RowLayout {
                                        visible: !settingsWin.otaInstalling; Layout.alignment: Qt.AlignHCenter; spacing: 10
                                        Rectangle { height: 40; width: 195; radius: 20; color: chkMouse.containsMouse ? settingsWin.pillActive : settingsWin.surfaceCard; scale: chkMouse.pressed ? 0.94 : 1.0; Behavior on scale { NumberAnimation { duration: 100 } } Text { anchors.centerIn: parent; text: settingsWin.checkingUpdates ? "Проверка..." : StateStore.tr("Проверить обновления", "Check for Updates"); color: settingsWin.fgMain; font.pixelSize: 12; font.bold: true } MouseArea { id: chkMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: settingsWin.checkSystemUpdates() } }
                                        Rectangle { visible: settingsWin.hasOtaUpdate; height: 40; width: 210; radius: 20; color: settingsWin.accent; Text { anchors.centerIn: parent; text: "Скачать и установить"; color: settingsWin.fgOnAccent; font.pixelSize: 12; font.bold: true } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: settingsWin.startOtaInstall() } }
                                    }
                                    Item { Layout.fillHeight: true }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: logCol.implicitHeight + 28; radius: 22; color: settingsWin.surfaceCard
                                ColumnLayout {
                                    id: logCol; anchors.fill: parent; anchors.margins: 16; spacing: 8
                                    Text { text: settingsWin.hasOtaUpdate ? (StateStore.tr("Список изменений версии ", "Changelog for version ") + settingsWin.remoteVersion) : (StateStore.tr("Журнал текущей сборки ", "Current Build Changelog ") + settingsWin.localVersion); color: settingsWin.fgMain; font.pixelSize: 14; font.bold: true }
                                    Repeater {
                                        model: settingsWin.updateList.length > 0 ? settingsWin.updateList : [StateStore.tr("• Репозиторий OTA: horilover333/horilover-niri-dots", "• OTA Repository: horilover333/horilover-niri-dots"), StateStore.tr("• Тихая установка обновлений без открытия терминала", "• Silent OTA updates without opening terminal"), StateStore.tr("• Автосохранение аватарки, темы и имени устройства", "• Auto-save avatar, theme and device hostname")]
                                        Text { Layout.fillWidth: true; text: (StateStore.lang === "en" ? String(modelData).replace("Репозиторий:", "Repository:").replace("(коммит ", "(commit ").replace("Последнее изменение:", "Latest change:").replace("Нативное OTA-обновление без открытия терминала", "Native OTA update without opening terminal") : modelData); color: settingsWin.fgMuted; font.pixelSize: 12; elide: Text.ElideRight }
                                    }
                                }
                            }
                        }

                        SequentialAnimation {
                            id: tabFadeAnim
                            PropertyAction { target: contentCol; property: "opacity"; value: 0.0 }
                            PropertyAction { target: contentCol; property: "y"; value: 36 }
                            ParallelAnimation { NumberAnimation { target: contentCol; property: "opacity"; to: 1.0; duration: 190; easing.type: Easing.OutCubic } NumberAnimation { target: contentCol; property: "y"; to: 24; duration: 230; easing.type: Easing.OutQuint } }
                        }
                        SequentialAnimation {
                            id: otaSlideAnim; property real fromX: 30
                            PropertyAction { target: contentCol; property: "opacity"; value: 0.0 }
                            PropertyAction { target: contentCol; property: "subPageOffset"; value: otaSlideAnim.fromX }
                            ParallelAnimation { NumberAnimation { target: contentCol; property: "opacity"; to: 1.0; duration: 210; easing.type: Easing.OutCubic } NumberAnimation { target: contentCol; property: "subPageOffset"; to: 0; duration: 270; easing.type: Easing.OutQuint } }
                        }
                        Connections {
                            target: settingsWin
                            function onCurrentTabChanged() { tabFadeAnim.restart() }
                            function onShowUpdatePageChanged() { if (settingsWin.currentTab === 6) { otaSlideAnim.fromX = settingsWin.showUpdatePage ? 32 : -32; otaSlideAnim.restart() } }
                        }
                    }
                }
            }
        }
    }

    Shortcut { sequence: "Escape"; enabled: settingsWin.isOpen; onActivated: settingsWin.isOpen = false }
}
