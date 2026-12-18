import QtQuick
import Quickshell
import ".."
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import Quickshell.Io

Scope {
    id: root
    property bool locked: false
    property int lockLayout: StateStore.lockLayout
    property int clockStyle: StateStore.clockStyle
    property int lockWallMode: StateStore.lockWallMode
    property color accent: "#ff9eb5"
    property color pillActive: "#593942"
    property color fgPillActive: "#ffd9e1"
    property string distroName: "CachyOS"
    property string currentWall: ""
    property string weatherTemp: "-10°C"
    property string weatherDesc: "Пасмурно"
    property string uptimeText: "0 ч 0 мин"
    property real cpuVal: 0.22
    property real tempVal: 0.45
    property real ramVal: 0.34
    property real diskVal: 0.37

    Component.onCompleted: { lockWpProc.running = true; lockCfgProc.running = true }
    Timer { id: safeAutoUnlock; interval: 15000; onTriggered: root.locked = false }
    FileView {
        id: prodLockWatcher
        path: Quickshell.env("HOME") + "/.config/quickshell/lock.now"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (text().trim() === "1") {
                Quickshell.execDetached(["rm", "-f", Quickshell.env("HOME") + "/.config/quickshell/lock.now"])
                safeAutoUnlock.stop()
                lockCfgProc.running = true
                lockWpProc.running = true
                root.locked = true
            }
        }
    }
    FileView {
        id: testTriggerWatcher
        path: Quickshell.env("HOME") + "/.config/quickshell/test_lock.now"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (text().trim() === "1") {
                Quickshell.execDetached(["rm", "-f", Quickshell.env("HOME") + "/.config/quickshell/test_lock.now"])
                lockCfgProc.running = true
                lockWpProc.running = true
                root.locked = true
                safeAutoUnlock.restart()
            }
        }
    }
    IpcHandler { target: "lock"; function testLock(): void {  lockCfgProc.running = true; lockWpProc.running = true; root.locked = true; safeAutoUnlock.restart() } function lock(): void { safeAutoUnlock.stop(); lockCfgProc.running = true; lockWpProc.running = true; root.locked = true } }

    FileView {
        path: "/etc/os-release"
        onLoaded: {
            for (const l of text().split("\n"))
                if (l.startsWith("NAME=")) { root.distroName = l.slice(5).replace(/"/g, "").replace(" Linux", "").trim(); break }
        }
    }

    Process {
        id: lockCfgProc
        command: ["cat", Quickshell.env("HOME") + "/.config/quickshell/settings.json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim())
                    if (d.accent) root.accent = d.accent
                    if (d.pillActive) root.pillActive = d.pillActive
                    if (d.fgPillActive) root.fgPillActive = d.fgPillActive
                } catch (e) {}
            }
        }
    }

    FileView {
        id: wView; path: Quickshell.env("HOME") + "/.config/quickshell/weather.json"
        onLoaded: { try { const d = JSON.parse(text()); if (d.temp !== undefined) root.weatherTemp = d.temp; if (d.desc !== undefined) root.weatherDesc = d.desc } catch (e) {} }
    }

    Process {
        id: lockStats; command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/hw_probe.py"]
        stdout: StdioCollector { onStreamFinished: { try { const s = JSON.parse(text.trim()); root.uptimeText = s.u; root.diskVal = s.dr } catch (e) {} } }
    }

    Process {
        id: lockWpProc; command: ["python3", Quickshell.env("HOME") + "/.config/quickshell/settings/wp_query.py"]
        stdout: StdioCollector { onStreamFinished: { const w = text.trim(); if (w) root.currentWall = "file://" + w } }
    }

    Connections {
        target: root
        function onLockedChanged() {
            if (root.locked) {
                wView.reload()
                lockCfgProc.running = false; lockCfgProc.running = true
                lockStats.running = false;   lockStats.running = true
                lockWpProc.running = false;  lockWpProc.running = true
            }
        }
    }

    PamContext {
        id: pam; config: "system-local-login"
        property string passwordBuffer: ""
        property bool authFailed: false
        onPamMessage: if (this.responseRequired) this.respond(passwordBuffer)
        onCompleted: result => {
            passwordBuffer = ""
            if (result === PamResult.Success) authFailed = false
            else authFailed = true
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: root.locked

        WlSessionLockSurface {
            id: surf
            readonly property bool isPrimary: screen === Quickshell.screens[0]
            readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
            property date now: new Date()
            Timer { interval: 1000; running: root.locked && surf.isPrimary; repeat: true; onTriggered: surf.now = new Date() }

            Connections {
                target: pam
                function onCompleted(res) { if (res === PamResult.Success) outAnim.start() }
            }

            Rectangle {
                id: rootFrame
                anchors.fill: parent
                color: "#0b090a"
                opacity: 0.0
                Component.onCompleted: inAnim.start()

                ParallelAnimation {
                    id: inAnim
                    NumberAnimation { target: rootFrame; property: "opacity"; from: 0.0; to: 1.0; duration: 340; easing.type: Easing.OutCubic }
                    NumberAnimation { target: layoutLoader; property: "scale"; from: 1.06; to: 1.0; duration: 460; easing.type: Easing.OutQuint }
                    NumberAnimation { target: layoutLoader; property: "y"; from: 18; to: 0; duration: 420; easing.type: Easing.OutQuint }
                }
                ParallelAnimation {
                    id: outAnim
                    NumberAnimation { target: layoutLoader; property: "scale"; from: 1.0; to: 1.08; duration: 290; easing.type: Easing.InCubic }
                    NumberAnimation { target: layoutLoader; property: "y"; from: 0; to: -22; duration: 290; easing.type: Easing.InCubic }
                    NumberAnimation { target: rootFrame; property: "opacity"; from: 1.0; to: 0.0; duration: 280; easing.type: Easing.InQuad }
                    onFinished: root.locked = false
                }

                Loader {
                    id: layoutLoader
                    anchors.fill: parent
                    function reloadLayout() {
                        setSource(StateStore.lockLayout === 0 ? "PixelLock.qml" : "CaelestiaLock.qml", { "root": root, "pam": pam, "surf": surf })
                    }
                    Component.onCompleted: reloadLayout()
                    Connections {
                        target: StateStore
                        function onLockLayoutChanged() { layoutLoader.reloadLayout() }
                    }
                }
                Rectangle {
                    id: emergencyUnlock
                    visible: layoutLoader.status === Loader.Error || layoutLoader.status === Loader.Null
                    anchors.centerIn: parent
                    width: 320; height: 110; radius: 20; color: "#1d191b"; border.width: 2; border.color: root.accent
                    Column {
                        anchors.centerIn: parent; spacing: 10
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Fallback Unlock (Click to exit)"; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                        Rectangle {
                            width: 220; height: 34; radius: 17; color: root.pillActive; anchors.horizontalCenter: parent.horizontalCenter
                            Text { anchors.centerIn: parent; text: "Разблокировать / Unlock"; color: "#ffffff"; font.pixelSize: 12 }
                            MouseArea { anchors.fill: parent; onClicked: root.locked = false }
                        }
                    }
                }
            }
        }
    }
}
