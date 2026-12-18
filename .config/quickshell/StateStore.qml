pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: store
    property var activeScreen: null
    property bool powerOpen: false
    property bool isLaptop: false
    property int batteryPct: 100
    property bool batteryCharging: false
    property string powerProfile: "balanced"

    function setPowerProfile(prof) {
        store.powerProfile = prof
        Quickshell.execDetached(["sh", "-c", "powerprofilesctl set " + prof + " 2>/dev/null || asusctl profile -P " + (prof === "power-saver" ? "Quiet" : (prof === "performance" ? "Performance" : "Balanced")) + " 2>/dev/null"])
    }

    Process {
        id: powerInfoProc
        command: ["sh", "-c", "bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1); prof=$(powerprofilesctl get 2>/dev/null || echo balanced); if [ -n $bat ]; then cap=$(cat $bat/capacity 2>/dev/null || echo 100); st=$(cat $bat/status 2>/dev/null || echo Discharging); echo 1\|$cap\|$st\|$prof; else echo 0\|100\|AC\|$prof; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|")
                if (parts.length >= 4) {
                    store.isLaptop = (parts[0] === "1")
                    store.batteryPct = parseInt(parts[1]) || 100
                    store.batteryCharging = (parts[2] === "Charging" || parts[2] === "Full")
                    store.powerProfile = parts[3].trim() || "balanced"
                }
            }
        }
    }

    property bool inOverview: false
    property bool inFullscreen: false
    property string lang: "ru"
    property bool _langLoaded: false

    onLangChanged: {
        if (!_langLoaded) return
        Quickshell.execDetached(["python3", "-c", "import json,sys; from pathlib import Path; b=Path.home()/'.config/quickshell'; (b/'lang.state').write_text(sys.argv[1]); p=b/'settings.json'; d={};
try:
 d=json.loads(p.read_text())
except Exception:
 pass
d['lang']=sys.argv[1]; p.write_text(json.dumps(d,ensure_ascii=False,indent=2))", store.lang])
    }

    FileView {
        id: langPersistWatcher
        path: Quickshell.env("HOME") + "/.config/quickshell/settings.json"
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d.lang === "en" || d.lang === "ru") store.lang = d.lang
                if (d.lockLayout !== undefined) store.lockLayout = d.lockLayout
                if (d.clockStyle !== undefined) store.clockStyle = d.clockStyle
                if (d.lockWallMode !== undefined) store.lockWallMode = d.lockWallMode
            } catch (e) {}
            store._langLoaded = true
        }
        onLoadFailed: langFallbackWatcher.reload()
    }

    FileView {
        id: langFallbackWatcher
        path: Quickshell.env("HOME") + "/.config/quickshell/lang.state"
        onLoaded: {
            const v = text().trim()
            if (v === "en" || v === "ru") store.lang = v
            store._langLoaded = true
        }
        onLoadFailed: store._langLoaded = true
    }
    property int cardRadius: 22
    property bool themedIcons: false
    property int lockLayout: 1
    property int clockStyle: 0
    property int lockWallMode: 1
    property color accent: "#ff9eb5"
    property color pillActive: "#593942"
    property color fgPillActive: "#ffd9e1"
    property color fgOnAccent: "#260811"
    readonly property color surfaceLowest: Qt.tint("#131112", Qt.rgba(accent.r, accent.g, accent.b, 0.06))
    readonly property color surfaceCard:   Qt.tint("#1d191b", Qt.rgba(accent.r, accent.g, accent.b, 0.11))
    readonly property color surfaceHigh:   Qt.tint("#282225", Qt.rgba(accent.r, accent.g, accent.b, 0.16))
    property int cornerRadius: 20

    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/settings.json"
        preload: true
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (d.accent) store.accent = d.accent
                if (d.pillActive) store.pillActive = d.pillActive
                if (d.fgPillActive) store.fgPillActive = d.fgPillActive
                if (d.fgOnAccent) store.fgOnAccent = d.fgOnAccent
                if (d.cornerRadius !== undefined) store.cornerRadius = d.cornerRadius
                if (d.lang) store.lang = d.lang
            } catch (e) {}
        }
    }

    property string activeQuickPopup: ""
    function trUptime(raw, langArg) {
        var s = raw ? String(raw) : "0m"
        var isEn = (langArg !== undefined ? langArg : store.lang) === "en"
        if (isEn) {
            return s.replace(/дней|дня|дн|д/g, "d").replace(/часов|часа|час|ч/g, "h").replace(/минут|минуты|мин|м/g, "m")
        } else {
            return s.replace(/days|day|d/g, "д").replace(/hours|hour|h/g, "ч").replace(/minutes|minute|mins|min|m/g, "м")
        }
    }
    function tr(ru, en) { return lang === "en" ? en : ru }
    function toggleQuickPopup(name) { activeQuickPopup = (activeQuickPopup === name ? "" : name) }


    property var activeWsByOutput: ({ "DP-2": 1, "HDMI-A-1": 1 })
    property var winsByWs: ({})
    property string currentLayout: "EN"
    property string cpuUsage: "0%"
    property int cpuPct: 0
    property int cpuTemp: 40
    property int gpuPct: 0
    property int gpuTemp: 45
    property string memUsage: "0.0 ГБ"
    property real memUsedGiB: 0.0
    property real memTotalGiB: 16.0
    property int diskUsedGiB: 0
    property int diskPct: 0

    property int volInt: 100
    property real animatedVol: isMuted ? 0 : volInt
    Behavior on animatedVol { NumberAnimation { duration: 550; easing.type: Easing.OutQuart } }
    property string volText: Math.round(animatedVol) + "%"
    property double lastVolChangeMs: 0
    property bool isMuted: false
    property bool notifCenterOpen: false
    property bool isFullscreen: false
    property bool settingsRequested: false
    property date now: new Date()

    property string weatherTemp: "--°C"
    property int weatherCode: -1
    property string rawWeatherDesc: ""
    readonly property string weatherDesc: {
        const c = store.weatherCode
        if (c === 0) return store.tr("Ясно", "Clear")
        if (c === 1 || c === 2) return store.tr("Облачно", "Partly Cloudy")
        if (c === 3) return store.tr("Пасмурно", "Overcast")
        if (c > 3 && c <= 49) return store.tr("Туман", "Fog")
        if (c >= 50 && c <= 59) return store.tr("Морось", "Drizzle")
        if (c >= 60 && c <= 69) return store.tr("Дождь", "Rain")
        if (c === 71 || c === 77 || c === 85) return store.tr("Снежок", "Light Snow")
        if (c >= 70 && c <= 79) return store.tr("Снег", "Snow")
        if (c >= 80 && c <= 84) return store.tr("Ливень", "Showers")
        if (c >= 85 && c <= 94) return store.tr("Снегопад", "Heavy Snow")
        if (c >= 95) return store.tr("Гроза", "Storm")
        if (c >= 0) return store.tr("Облачно", "Cloudy")
        return store.tr("Загрузка...", "Loading...")
    }
    FileView {
        id: weatherCacheInit
        path: Quickshell.env("HOME") + "/.config/quickshell/weather.json"
        onLoaded: {
            try {
                const d = JSON.parse(text())
                if (store.weatherCode < 0 && d.code !== undefined) {
                    store.weatherTemp = d.temp || store.weatherTemp
                    store.weatherCode = parseInt(d.code)
                }
            } catch (e) {}
        }
    }
    property string weatherIcon: "\uf185"
    property string uptimeStr: "аптайм ..."
    property string avatarUrl: "file://" + Quickshell.env("HOME") + "/.config/quickshell/avatar.png"
    FileView {
        id: avatarFileWatcher
        path: Quickshell.env("HOME") + "/.config/quickshell/avatar.png"
        watchChanges: true
        onFileChanged: {
            reload()
            store.avatarUrl = "file://" + Quickshell.env("HOME") + "/.config/quickshell/avatar.png?t=" + Date.now()
        }
        onLoadFailed: store.avatarUrl = ""
    }
    function pickAvatar() { avatarPicker.cmdArgs = ["python3", "/home/infinityx/.config/quickshell/pick_avatar.py"]; avatarPicker.running = true }
    function resetAvatar() { avatarPicker.cmdArgs = ["python3", "/home/infinityx/.config/quickshell/pick_avatar.py", "--reset"]; avatarPicker.running = true }

    Process {
        running: true
        command: ["niri", "msg", "-j", "event-stream"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const obj = JSON.parse(data.trim())
                    if (obj.OverviewOpenedOrClosed !== undefined) {
                        store.inOverview = obj.OverviewOpenedOrClosed.is_open
                        if (store.inOverview && store.powerOpen) {
                            Quickshell.execDetached(["niri", "msg", "action", "close-overview"])
                        }
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: avatarPicker
        property var cmdArgs: ["python3", "/home/infinityx/.config/quickshell/pick_avatar.py"]
        command: cmdArgs
        stdout: StdioCollector {
            onStreamFinished: {
                let out = text.trim()
                if (out === "ok") store.avatarUrl = "file:///home/infinityx/.config/quickshell/avatar.png?t=" + Date.now()
                else if (out === "reset") store.avatarUrl = ""
            }
        }
    }

    property int selectedPlayerIdx: 0
    readonly property var playerList: Mpris.players.values
    readonly property var activePlayer: {
        const list = Mpris.players.values
        if (list.length === 0) return null
        const idx = (selectedPlayerIdx >= 0 && selectedPlayerIdx < list.length) ? selectedPlayerIdx : 0
        return list[idx]
    }
    function selectPlayer(idx) {
        const list = Mpris.players.values
        if (idx >= 0 && idx < list.length) {
            store.selectedPlayerIdx = idx
            store.seekHoldUntil = Date.now() + 800
            store.trackPos = list[idx].position || 0
        }
    }
    readonly property string trackTitle: activePlayer && activePlayer.trackTitle ? activePlayer.trackTitle : StateStore.tr("Нет трека", "No Track")
    onTrackTitleChanged: {
        store.seekHoldUntil = Date.now() + 1200
        store.trackPos = 0
    }
    readonly property string trackAlbum: activePlayer && activePlayer.trackAlbum ? activePlayer.trackAlbum : ""
    readonly property string trackArtist: activePlayer && activePlayer.trackArtist ? activePlayer.trackArtist : StateStore.tr("Плеер не запущен", "Player Not Running")
    readonly property string trackArtUrl: activePlayer && activePlayer.trackArtUrl ? activePlayer.trackArtUrl : ""
    property string localArtUrl: ""
    onTrackArtUrlChanged: {
        if (trackArtUrl === "") {
            localArtUrl = ""
        } else if (trackArtUrl.startsWith("file://")) {
            localArtUrl = trackArtUrl
        } else {
            artFetcher.running = false
            artFetcher.running = true
        }
    }

    Process {
        id: artFetcher
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/fetch_art.py", store.trackArtUrl]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "ok") {
                    store.localArtUrl = "file:///tmp/qs_art.png?t=" + Date.now()
                } else {
                    store.localArtUrl = store.trackArtUrl
                }
            }
        }
    }
    readonly property string playerName: activePlayer && activePlayer.identity ? activePlayer.identity : StateStore.tr("Плеер", "Player")
    readonly property bool isPlaying: activePlayer ? activePlayer.isPlaying : false
    property real trackPos: 0
    property bool isSeeking: false
    property double _lastTickMs: 0
    property double seekHoldUntil: 0
    readonly property real trackLen: activePlayer && activePlayer.length > 0 ? activePlayer.length : 0

    function seekTrack(sec) {
        const target = Math.max(0, Math.min(trackLen, sec))
        store.seekHoldUntil = Date.now() + 1100
        store.trackPos = target
        store._lastTickMs = Date.now()
        if (activePlayer) {
            try { if (activePlayer.canSeek) activePlayer.position = target } catch (e) {}
            const pName = activePlayer.dbusName ? activePlayer.dbusName.replace("org.mpris.MediaPlayer2.", "") : ""
            if (pName !== "") Quickshell.execDetached(["sh", "-c", "pkill -x playerctl 2>/dev/null; playerctl -p " + pName + " position " + target.toFixed(2)])
            else Quickshell.execDetached(["playerctl", "position", target.toFixed(2)])
        }
    }

    Timer {
        id: mediaPosTimer
        interval: 200
        running: store.activePlayer !== null
        repeat: true
        onTriggered: {
            const nowMs = Date.now()
            if (store.isSeeking) {
                store._lastTickMs = nowMs
                return
            }
            const dt = store._lastTickMs > 0 ? Math.min(0.5, (nowMs - store._lastTickMs) / 1000.0) : 0.2
            store._lastTickMs = nowMs

            if (store.isPlaying && store.trackLen > 0) {
                store.trackPos = Math.min(store.trackLen, store.trackPos + dt)
            }
            if (nowMs > store.seekHoldUntil && store.activePlayer) {
                const mpPos = store.activePlayer.position
                if (mpPos !== undefined && mpPos >= 0 && Math.abs(mpPos - store.trackPos) > 1.8) {
                    store.trackPos = mpPos
                }
            }
        }
    }
    function togglePlay() { if (activePlayer) activePlayer.togglePlaying() }
    function nextTrack() {
        store.seekHoldUntil = Date.now() + 1200
        store.trackPos = 0
        if (activePlayer) activePlayer.next()
    }
    function prevTrack() {
        store.seekHoldUntil = Date.now() + 1200
        store.trackPos = 0
        if (activePlayer) activePlayer.previous()
    }
    function seekRatio(r) {
        if (activePlayer && trackLen > 0) {
            activePlayer.position = Math.max(0, Math.min(trackLen, r * trackLen))
            if (Date.now() > store.seekHoldUntil) store.trackPos = activePlayer.position
        }
    }
    function fmtTime(sec) {
        let s = Math.max(0, Math.floor(sec))
        let m = Math.floor(s / 60)
        let rem = s % 60
        return m + ":" + (rem < 10 ? "0" + rem : rem)
    }

    function refreshSys() { sysPoll.running = true }
    function refreshWeather() { weatherPoll.running = true }
    function refreshWindows() { wsWinSync.running = true }

    function setVolume(percent) {
        let v = Math.max(0, Math.min(100, Math.round(percent)))
        store.lastVolChangeMs = Date.now(); store.volInt = v; if (v > 0 && store.isMuted) { store.isMuted = false; Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"]) }
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", v + "%"])
    }
    function changeVolume(delta) { setVolume(store.volInt + delta) }
    function toggleMute() {
        store.lastVolChangeMs = Date.now(); store.isMuted = !store.isMuted
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
    }

    Timer {
        interval: 250; running: true; repeat: true
        onTriggered: {
            store.now = new Date(); if (!powerInfoProc.running) powerInfoProc.running = true; if (!fastVolProc.running) fastVolProc.running = true; if (!fsCheckProc.running) fsCheckProc.running = true
            if (store.activePlayer) {
                if (store.isPlaying) {
                    // handled by mediaPosTimer
                }

            }
        }
    }

    Process {
        command: ["niri", "msg", "-j", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                try {
                    let ev = JSON.parse(data)
                    if (ev.WorkspacesChanged || ev.WorkspaceActivated || ev.WindowOpenedOrChanged || ev.WindowClosed) {
                        wsWinSync.running = true
                    } else if (ev.KeyboardLayoutsChanged) {
                        let l = ev.KeyboardLayoutsChanged.keyboard_layouts
                        let name = l.names[l.current_idx] || "EN"
                        store.currentLayout = name.toLowerCase().includes("ru") ? "RU" : "EN"
                    } else if (ev.KeyboardLayoutSwitched) { layoutSync.running = true }
                } catch (e) {}
            }
        }
    }

    Process {
        id: wsWinSync
        command: ["python3", "-c", "import json,subprocess; ws=json.loads(subprocess.check_output([\"niri\",\"msg\",\"-j\",\"workspaces\"])); wins=json.loads(subprocess.check_output([\"niri\",\"msg\",\"-j\",\"windows\"])); act={w[\"output\"]:w[\"idx\"] for w in ws if w.get(\"is_active\") and w[\"idx\"]<=5}; idmap={w[\"id\"]:f\"{w[\x27output\x27]}:{w[\x27idx\x27]}\" for w in ws}; wmap={}; [wmap.setdefault(idmap[x[\"workspace_id\"]],[ ]).append((x.get(\"app_id\") or \"app\").split(\".\")[-1]) for x in wins if x.get(\"workspace_id\") in idmap]; print(json.dumps({\"active\":act,\"wins\":wmap}))"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let d = JSON.parse(text)
                    store.activeWsByOutput = Object.assign({}, store.activeWsByOutput, d.active)
                    store.winsByWs = d.wins || ({})
                } catch (e) {}
            }
        }
    }
    Process {
        id: layoutSync
        command: ["niri", "msg", "-j", "keyboard-layouts"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let obj = JSON.parse(text)
                    let name = obj.names[obj.current_idx] || "EN"
                    store.currentLayout = name.toLowerCase().includes("ru") ? "RU" : "EN"
                } catch (e) {}
            }
        }
    }

    Process {
        id: fastVolProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (Date.now() - store.lastVolChangeMs < 450) return
                var s = text.trim()
                if (!s) return
                store.isMuted = s.indexOf("MUTED") !== -1
                var m = s.match(/([0-9.]+)/)
                if (m) store.volInt = Math.round(parseFloat(m[1]) * 100)
            }
        }
    }

    Process {
        id: fsCheckProc
        command: ["python3", "/home/infinityx/.config/quickshell/check_fullscreen.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                var fs = (text.trim() === "1"); store.isFullscreen = fs; if (fs) { if (store.notifCenterOpen) store.notifCenterOpen = false; Quickshell.execDetached(["sh", "-c", "echo CLOSE_OVERVIEW > /tmp/qs_overlay.cmd"]) }
            }
        }
    }

    Process {
        id: sysPoll
        command: ["python3", "/home/infinityx/.config/quickshell/sys_stats.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                let p = text.trim().split("|")
                if (p.length >= 10) {
                    store.cpuPct = parseInt(p[0]) || 0
                    store.cpuUsage = store.cpuPct + "%"
                    store.memUsedGiB = parseFloat(p[1]) || 0
                    store.memTotalGiB = parseFloat(p[2]) || 31
                    store.memUsage = store.memUsedGiB.toFixed(1) + StateStore.tr(" ГБ", " GB")
                    store.isMuted = p[3].includes("MUTED")
                    let m = p[3].match(/([0-9.]+)/)
                    if (m) store.volInt = Math.round(parseFloat(m[1]) * 100)
                    let upRaw = p[4].trim(); if (store.lang === "en") upRaw = upRaw.replace("д", "d").replace("ч", "h").replace("м", "m"); store.uptimeStr = store.tr("аптайм ", "uptime ") + upRaw
                    store.cpuTemp = parseInt(p[5]) || 45
                    store.diskUsedGiB = parseInt(p[6]) || 0
                    store.diskPct = parseInt(p[7]) || 0
                    store.gpuTemp = parseInt(p[8]) || store.cpuTemp
                    store.gpuPct = parseInt(p[9]) || 0
                }
            }
        }
    }

Process {
        id: weatherPoll
        command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/fetch_weather.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                let p = text.trim().split("|")
                if (p.length >= 2 && p[0] !== "") {
                    store.weatherTemp = p[0] + "°C"
                    let c = parseInt(p[1])
                    if (!isNaN(c)) {
                        store.weatherCode = c
                        if (c === 0) store.weatherIcon = ""
                        else if (c <= 48) store.weatherIcon = ""
                        else if (c <= 67 || (c >= 80 && c <= 82)) store.weatherIcon = ""
                        else if (c <= 77 || c === 85 || c === 86) store.weatherIcon = ""
                        else store.weatherIcon = ""
                    }
                }
            }
        }
    }

    Timer { interval: 2000; running: true; repeat: true; onTriggered: sysPoll.running = true }
Timer { interval: 600000; running: true; repeat: true; onTriggered: weatherPoll.running = true }
}
