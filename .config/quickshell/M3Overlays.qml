import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: ovScope
    property string activeMode: ""
    property bool isOpen: false
    property string targetScreenName: ""
    Timer { id: ovCloseTimer; interval: 220; onTriggered: { ovScope.activeMode = ""; ovScope.searchQuery = "" } }
    property string searchQuery: ""
    property int selectedIndex: 0
    property string currentWallPath: ""

    ListModel { id: wallModel }
    ListModel { id: filteredWallModel }
    ListModel { id: appModel }
    ListModel { id: filteredAppModel }
    ListModel { id: clipModel }
    ListModel { id: filteredClipModel }

    function openOverlay(mode) {
        searchQuery = ""
        selectedIndex = 0
        ovCloseTimer.stop()
        activeMode = mode
        isOpen = true
        if (mode === "wallpapers") {
            if (wallModel.count === 0) {
                wallScanProc.running = false
                wallScanProc.running = true
            } else {
                curWallProc.running = false
                curWallProc.running = true
            }
        } else if (mode === "launcher") {
            reloadApps()
        } else if (mode === "clipboard") {
            Quickshell.execDetached(["sh", "-c", "pgrep -f 'wl-paste.*cliphist' >/dev/null || (wl-paste --type text --watch cliphist store & wl-paste --type image --watch cliphist store &)"])
            clipProc.running = false
            clipProc.running = true
        }
    }

    function closeOverlay() {
        if (!isOpen) return
        isOpen = false
        ovCloseTimer.restart()
    }

    // --- 1. Скан обоев ---
    Process {
        id: wallScanProc
        command: ["python3", "/home/infinityx/.config/quickshell/scan_walls.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                wallModel.clear()
                ovScope.currentWallPath = ""
                var lines = text.split(String.fromCharCode(10))
                for (var i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue
                    var parts = lines[i].split(String.fromCharCode(9))
                    if (parts.length >= 2) {
                        if (parts[0] === "CURRENT") ovScope.currentWallPath = parts[1]
                        else wallModel.append({ "name": parts[0], "path": parts[1] })
                    }
                }
                ovScope.filterWalls()
                if (ovScope.currentWallPath !== "") {
                    for (var j = 0; j < filteredWallModel.count; j++) {
                        if (filteredWallModel.get(j).path === ovScope.currentWallPath) {
                            ovScope.selectedIndex = j
                            wallCarousel.positionViewAtIndex(j, ListView.Center)
                            break
                        }
                    }
                }
            }
        }
    }
    function filterWalls() {
        filteredWallModel.clear()
        var q = searchQuery.toLowerCase().trim()
        for (var i = 0; i < wallModel.count; i++) {
            var it = wallModel.get(i)
            if (!q || it.name.toLowerCase().indexOf(q) !== -1) {
                filteredWallModel.append({ "name": it.name, "path": it.path })
            }
        }
        selectedIndex = filteredWallModel.count > 0 ? Math.min(selectedIndex, filteredWallModel.count - 1) : 0
    }

    function applyWallpaper(idx) {
        if (idx < 0 || idx >= filteredWallModel.count) return
        var wp = filteredWallModel.get(idx).path
        Quickshell.execDetached(["awww", "img", wp, "--transition-type", "grow", "--transition-duration", "0.65", "--transition-step", "90", "--transition-fps", "180"])
        closeOverlay()
    }

    Process {
        id: curWallProc
        command: ["python3", "/home/infinityx/.config/quickshell/settings/wp_query.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                var cw = text.trim()
                if (cw !== "") {
                    ovScope.currentWallPath = cw
                    for (var j = 0; j < filteredWallModel.count; j++) {
                        if (filteredWallModel.get(j).path === cw) {
                            ovScope.selectedIndex = j
                            break
                        }
                    }
                }
            }
        }
    }

    // --- 2. Приложения из .desktop ---
    Process {
        id: appScanProc
        command: ["python3", "/home/infinityx/.config/quickshell/scan_apps.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                appModel.clear()
                var lines = text.split(String.fromCharCode(10))
                for (var i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue
                    var parts = lines[i].split(String.fromCharCode(9))
                    if (parts.length >= 4) appModel.append({ "name": parts[0], "comment": parts[1], "icon": parts[2], "execCmd": parts[3] })
                }
                ovScope.filterApps()
            }
        }
    }
    function reloadApps() {
        if (appModel.count === 0) {
            appScanProc.running = false
            appScanProc.running = true
        } else {
            filterApps()
        }
    }
    function filterApps() {
        filteredAppModel.clear()
        var q = searchQuery.toLowerCase().trim()
        for (var i = 0; i < appModel.count; i++) {
            var it = appModel.get(i)
            if (!q || it.name.toLowerCase().indexOf(q) !== -1 || it.comment.toLowerCase().indexOf(q) !== -1) {
                filteredAppModel.append(it)
            }
        }
        selectedIndex = 0
    }

    function launchApp(idx) {
        if (idx < 0 || idx >= filteredAppModel.count) return
        var cmd = filteredAppModel.get(idx).execCmd
        if (cmd) Quickshell.execDetached(["sh", "-c", cmd])
        closeOverlay()
    }
    // --- 3. Буфер обмена cliphist ---
    Process {
        id: clipProc
        command: ["python3", "/home/infinityx/.config/quickshell/scan_clips.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                clipModel.clear()
                var arr = []
                try { arr = JSON.parse(text) } catch (e) { arr = [] }
                for (var i = 0; i < arr.length; i++) {
                    var it = arr[i]
                    var lbl = it.isImage ? StateStore.tr("[Изображение в буфере]", "[Clipboard Image]") : it.preview
                    clipModel.append({ "clipId": it.clipId, "preview": lbl, "isImage": it.isImage })
                }
                ovScope.filterClips()
            }
        }
    }

    function filterClips() {
        filteredClipModel.clear()
        var q = searchQuery.toLowerCase().trim()
        for (var i = 0; i < clipModel.count; i++) {
            var it = clipModel.get(i)
            if (!q || it.preview.toLowerCase().indexOf(q) !== -1) {
                filteredClipModel.append(it)
            }
        }
        selectedIndex = 0
    }

    function deleteClip(idx) {
        if (idx < 0 || idx >= filteredClipModel.count) return
        var cid = filteredClipModel.get(idx).clipId
        Quickshell.execDetached(["sh", "-c", "printf %s " + "$1" + " | cliphist delete", "sh", cid + "	"])
        for (var i = 0; i < clipModel.count; i++) {
            if (clipModel.get(i).clipId === cid) { clipModel.remove(i); break }
        }
        filteredClipModel.remove(idx)
        if (selectedIndex >= filteredClipModel.count) selectedIndex = Math.max(0, filteredClipModel.count - 1)
    }

    function selectClip(idx) {
        if (idx < 0 || idx >= filteredClipModel.count) return
        var cid = filteredClipModel.get(idx).clipId
        Quickshell.execDetached(["sh", "-c", "printf %s " + "$1" + " | cliphist decode | wl-copy", "sh", cid + "	"])
        closeOverlay()
    }

    onSearchQueryChanged: {
        if (activeMode === "wallpapers") filterWalls()
        else if (activeMode === "launcher") filterApps()
        else if (activeMode === "clipboard") filterClips()
    }

    // Быстрый опрос триггера из /tmp/qs_overlay.cmd (срабатывает за 50 мс от горячих клавиш Niri)
    Process {
        id: cmdPoll
        command: ["python3", "/home/infinityx/.config/quickshell/poll_overlay.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                var raw = text.trim()
                if (!raw) return
                var parts = raw.split("|")
                var cmd = parts[0]
                var scr = parts.length > 1 ? parts[1] : ""
                if (cmd === "CLOSE_OVERVIEW") { if (ovScope.isOpen) ovScope.closeOverlay(); return }
                if (cmd === "wallpapers" || cmd === "launcher" || cmd === "clipboard") {
                    if (ovScope.isOpen && ovScope.activeMode === cmd) ovScope.closeOverlay()
                    else {
                        ovScope.targetScreenName = scr
                        ovScope.openOverlay(cmd)
                    }
                }
            }
        }
    }
    Component.onCompleted: { wallScanProc.running = true; appScanProc.running = true }
    Timer { interval: 60; running: true; repeat: true; onTriggered: cmdPoll.running = true }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: ovWin
            required property var modelData
            screen: modelData
            visible: ovScope.activeMode !== "" && !StateStore.overviewOpen && !StateStore.isFullscreen && (ovScope.targetScreenName !== "" ? modelData.name === ovScope.targetScreenName : modelData === Quickshell.screens[0])
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell-m3-overlays"
            WlrLayershell.keyboardFocus: ovScope.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            exclusiveZone: 0
            onVisibleChanged: { if (visible) { searchInput.text = ""; wallSearchProxy.text = ""; if (ovScope.activeMode === "wallpapers") wallSearchProxy.forceActiveFocus(); else searchInput.forceActiveFocus() } }
            Rectangle { anchors.fill: parent; color: Qt.rgba(0.06, 0.04, 0.06, 0.0); Behavior on color { ColorAnimation { duration: 220 } } MouseArea { anchors.fill: parent; onClicked: ovScope.closeOverlay() } }
            Keys.onEscapePressed: ovScope.closeOverlay()
            Keys.onLeftPressed: { if (ovScope.activeMode === "wallpapers" && filteredWallModel.count > 0) ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredWallModel.count) % filteredWallModel.count }
            Keys.onRightPressed: { if (ovScope.activeMode === "wallpapers" && filteredWallModel.count > 0) ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredWallModel.count }
            Keys.onUpPressed: { if (ovScope.activeMode === "launcher" && filteredAppModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredAppModel.count) % filteredAppModel.count; appList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } else if (ovScope.activeMode === "clipboard" && filteredClipModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredClipModel.count) % filteredClipModel.count; clipList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } }
            Keys.onDownPressed: { if (ovScope.activeMode === "launcher" && filteredAppModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredAppModel.count; appList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } else if (ovScope.activeMode === "clipboard" && filteredClipModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredClipModel.count; clipList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } }
            Keys.onReturnPressed: { if (ovScope.activeMode === "wallpapers") ovScope.applyWallpaper(ovScope.selectedIndex); else if (ovScope.activeMode === "launcher") ovScope.launchApp(ovScope.selectedIndex); else if (ovScope.activeMode === "clipboard") ovScope.selectClip(ovScope.selectedIndex) }
            Item {
                anchors.fill: parent; visible: ovScope.activeMode === "wallpapers"
                opacity: (visible && ovScope.isOpen) ? 1.0 : 0.0; scale: (visible && ovScope.isOpen) ? 1.0 : 0.95
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutQuint } }
                Rectangle {
                    id: wallTopPill; anchors.top: parent.top; anchors.topMargin: 64; anchors.horizontalCenter: parent.horizontalCenter
                    width: 480; height: 54; radius: 27; color: StateStore.surfaceCard; border.width: 1.5; border.color: StateStore.pillActive
                    MouseArea { anchors.fill: parent }
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 10; spacing: 10
                        Text { text: "\uf03e"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
                        TextInput { id: wallSearchProxy; Keys.onEscapePressed: ovScope.closeOverlay(); Keys.onLeftPressed: { if (ovScope.activeMode === "wallpapers" && filteredWallModel.count > 0) ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredWallModel.count) % filteredWallModel.count } Keys.onRightPressed: { if (ovScope.activeMode === "wallpapers" && filteredWallModel.count > 0) ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredWallModel.count } Keys.onUpPressed: { if (ovScope.activeMode === "launcher" && filteredAppModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredAppModel.count) % filteredAppModel.count; appList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } else if (ovScope.activeMode === "clipboard" && filteredClipModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredClipModel.count) % filteredClipModel.count; clipList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } } Keys.onDownPressed: { if (ovScope.activeMode === "launcher" && filteredAppModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredAppModel.count; appList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } else if (ovScope.activeMode === "clipboard" && filteredClipModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredClipModel.count; clipList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } } Keys.onReturnPressed: { if (ovScope.activeMode === "wallpapers") ovScope.applyWallpaper(ovScope.selectedIndex); else if (ovScope.activeMode === "launcher") ovScope.launchApp(ovScope.selectedIndex); else if (ovScope.activeMode === "clipboard") ovScope.selectClip(ovScope.selectedIndex) } Layout.fillWidth: true; color: "#f4f4f5"; font.pixelSize: 14; clip: true; onTextChanged: if (ovScope.activeMode === "wallpapers") ovScope.searchQuery = text; Text { visible: !parent.text; text: StateStore.tr("Поиск обоев...", "Search wallpapers..."); color: "#a1a1aa"; font.pixelSize: 14 } }
                        Rectangle { Layout.preferredHeight: 28; Layout.preferredWidth: wCntTxt.implicitWidth + 18; radius: 14; color: StateStore.surfaceHigh; Text { id: wCntTxt; anchors.centerIn: parent; text: filteredWallModel.count > 0 ? ((ovScope.selectedIndex + 1) + " / " + filteredWallModel.count) : "0"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true } }
                        Rectangle { Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18; color: shufMa.containsMouse ? StateStore.accent : StateStore.pillActive; scale: shufMa.pressed ? 0.90 : 1.0; Behavior on color { ColorAnimation { duration: 150 } } Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } } Text { anchors.centerIn: parent; text: "\uf074"; color: shufMa.containsMouse ? "#141113" : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 } MouseArea { id: shufMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (filteredWallModel.count > 0) ovScope.selectedIndex = Math.floor(Math.random() * filteredWallModel.count) } }
                    }
                }
                ListView {
                    id: wallCarousel; anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right; height: 360
                    orientation: ListView.Horizontal; spacing: 18; clip: false; cacheBuffer: 4000; model: filteredWallModel; currentIndex: ovScope.selectedIndex
                    preferredHighlightBegin: width / 2 - 220; preferredHighlightEnd: width / 2 + 220; highlightRangeMode: ListView.StrictlyEnforceRange; highlightMoveDuration: 340
                    WheelHandler { onWheel: event => { if (filteredWallModel.count === 0) return; if (event.angleDelta.y > 0 || event.angleDelta.x > 0) ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredWallModel.count) % filteredWallModel.count; else ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredWallModel.count } }
                    delegate: Item {
                        required property var modelData; required property int index; readonly property bool isCurrent: index === ovScope.selectedIndex
                        width: isCurrent ? 500 : (wCardMa.containsMouse ? 130 : 94)
                        height: isCurrent ? 340 : 310
                        anchors.verticalCenter: parent.verticalCenter
                        z: isCurrent ? 10 : (wCardMa.containsMouse ? 5 : 1)
                        Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

                        Rectangle {
                            id: cardFrame
                            anchors.fill: parent
                            radius: 26
                            color: StateStore.surfaceCard
                            scale: isCurrent ? 1.03 : (wCardMa.containsMouse ? 0.96 : 0.92)
                            opacity: isCurrent ? 1.0 : (wCardMa.containsMouse ? 0.92 : 0.68)
                            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                            Behavior on opacity { NumberAnimation { duration: 240 } }

                            Rectangle {
                                id: roundMask
                                anchors.fill: parent
                                radius: 26
                                visible: false
                                layer.enabled: true
                            }

                            Image {
                                id: wallImg
                                anchors.fill: parent
                                source: "file://" + modelData.path
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 720
                                sourceSize.height: 450
                                visible: false
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: wallImg
                                maskEnabled: true
                                maskSource: roundMask
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 26
                                color: "transparent"
                                border.width: isCurrent ? 2.5 : 1
                                border.color: isCurrent ? StateStore.accent : StateStore.pillActive
                                Behavior on border.color { ColorAnimation { duration: 180 } }
                            }

                            MouseArea {
                                id: wCardMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { if (isCurrent) ovScope.applyWallpaper(index); else ovScope.selectedIndex = index }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: modalBox; anchors.centerIn: parent; width: 560; height: 520; radius: Math.min(28, StateStore.cardRadius + 6)
                color: StateStore.surfaceCard; border.width: 1.5; border.color: StateStore.pillActive
                visible: ovScope.activeMode === "launcher" || ovScope.activeMode === "clipboard"
                opacity: (visible && ovScope.isOpen) ? 1.0 : 0.0; scale: (visible && ovScope.isOpen) ? 1.0 : 0.93
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                MouseArea { anchors.fill: parent }
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 18; spacing: 12
                    Rectangle {
                        Layout.fillWidth: true; height: 52; radius: 20; color: StateStore.surfaceHigh; border.width: 1.5; border.color: Qt.rgba(StateStore.accent.r, StateStore.accent.g, StateStore.accent.b, 0.35)
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 12; spacing: 12
                            Text { text: ovScope.activeMode === "launcher" ? "\uf002" : "\uf0ea"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
                            TextInput { id: searchInput; Keys.onEscapePressed: ovScope.closeOverlay(); Keys.onLeftPressed: { if (ovScope.activeMode === "wallpapers" && filteredWallModel.count > 0) ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredWallModel.count) % filteredWallModel.count } Keys.onRightPressed: { if (ovScope.activeMode === "wallpapers" && filteredWallModel.count > 0) ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredWallModel.count } Keys.onUpPressed: { if (ovScope.activeMode === "launcher" && filteredAppModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredAppModel.count) % filteredAppModel.count; appList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } else if (ovScope.activeMode === "clipboard" && filteredClipModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex - 1 + filteredClipModel.count) % filteredClipModel.count; clipList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } } Keys.onDownPressed: { if (ovScope.activeMode === "launcher" && filteredAppModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredAppModel.count; appList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } else if (ovScope.activeMode === "clipboard" && filteredClipModel.count > 0) { ovScope.selectedIndex = (ovScope.selectedIndex + 1) % filteredClipModel.count; clipList.positionViewAtIndex(ovScope.selectedIndex, ListView.Contain) } } Keys.onReturnPressed: { if (ovScope.activeMode === "wallpapers") ovScope.applyWallpaper(ovScope.selectedIndex); else if (ovScope.activeMode === "launcher") ovScope.launchApp(ovScope.selectedIndex); else if (ovScope.activeMode === "clipboard") ovScope.selectClip(ovScope.selectedIndex) } Layout.fillWidth: true; color: "#f4f4f5"; font.pixelSize: 15; clip: true; onTextChanged: ovScope.searchQuery = text; Text { visible: !parent.text; text: ovScope.activeMode === "launcher" ? StateStore.tr("Поиск приложений...", "Search applications...") : StateStore.tr("Поиск в буфере обмена...", "Search clipboard history..."); color: "#a1a1aa"; font.pixelSize: 14 } }
                            Rectangle { visible: ovScope.activeMode === "clipboard" && filteredClipModel.count > 0; height: 32; width: wipeRow.implicitWidth + 18; radius: 16; color: wipeMa.containsMouse ? StateStore.accent : StateStore.pillActive; Behavior on color { ColorAnimation { duration: 150 } } Row { id: wipeRow; anchors.centerIn: parent; spacing: 6; Text { text: "\uf1f8"; color: wipeMa.containsMouse ? "#141113" : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter } Text { text: StateStore.tr("Очистить", "Clear"); color: wipeMa.containsMouse ? "#141113" : "#f4f4f5"; font.pixelSize: 11; font.bold: true; anchors.verticalCenter: parent.verticalCenter } } MouseArea { id: wipeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["cliphist", "wipe"]); clipWipeAnim.restart() } } }
                        }
                    }
                    ListView {
                        id: appList; visible: ovScope.activeMode === "launcher"; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6; clip: true; model: filteredAppModel
                        delegate: Rectangle {
                            required property var modelData; required property int index; readonly property bool isSel: index === ovScope.selectedIndex
                            width: appList.width; height: 56; radius: 18; color: isSel ? StateStore.accent : (appItemMa.containsMouse ? StateStore.pillActive : StateStore.surfaceHigh)
                            scale: appItemMa.pressed ? 0.98 : 1.0; Behavior on color { ColorAnimation { duration: 140 } } Behavior on scale { NumberAnimation { duration: 120 } }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 16; spacing: 14
                                Rectangle { width: 38; height: 38; radius: 13; color: isSel ? Qt.rgba(0, 0, 0, 0.16) : StateStore.pillActive; Image { id: appIc; anchors.centerIn: parent; width: 26; height: 26; source: modelData.icon ? Quickshell.iconPath(modelData.icon, "application-x-executable") : ""; visible: status === Image.Ready } Text { anchors.centerIn: parent; text: "\uf135"; color: isSel ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15; visible: appIc.status !== Image.Ready } }
                                ColumnLayout { Layout.fillWidth: true; spacing: 1; Text { text: modelData.name; color: isSel ? "#141113" : "#f4f4f5"; font.pixelSize: 14; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true } Text { visible: text !== ""; text: modelData.comment; color: isSel ? "#27272a" : "#a1a1aa"; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true } }
                                Text { visible: isSel; text: "\uf061"; color: "#141113"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                            }
                            MouseArea { id: appItemMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: ovScope.selectedIndex = index; onClicked: ovScope.launchApp(index) }
                        }
                    }
                    Item {
                        visible: ovScope.activeMode === "clipboard"
                        Layout.fillWidth: true; Layout.fillHeight: true

                        SequentialAnimation {
                            id: clipWipeAnim
                            ParallelAnimation {
                                NumberAnimation { target: clipList; property: "opacity"; to: 0.0; duration: 190; easing.type: Easing.OutCubic }
                                NumberAnimation { target: clipList; property: "scale"; to: 0.94; duration: 190; easing.type: Easing.OutCubic }
                            }
                            ScriptAction { script: { clipModel.clear(); filteredClipModel.clear(); clipList.opacity = 1.0; clipList.scale = 1.0 } }
                        }

                        // Плавное пустое состояние
                        Column {
                            anchors.centerIn: parent; spacing: 8
                            opacity: filteredClipModel.count === 0 ? 1.0 : 0.0
                            scale: filteredClipModel.count === 0 ? 1.0 : 0.92
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: ""; color: StateStore.pillActive; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 34 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: StateStore.tr("Буфер обмена пуст", "Clipboard is empty"); color: "#a1a1aa"; font.pixelSize: 13; font.bold: true }
                        }

                        ListView {
                            id: clipList
                            anchors.fill: parent
                            visible: filteredClipModel.count > 0
                            spacing: 6; clip: true
                            model: filteredClipModel

                            remove: Transition {
                                ParallelAnimation {
                                    NumberAnimation { property: "opacity"; to: 0.0; duration: 170; easing.type: Easing.OutCubic }
                                    NumberAnimation { property: "scale"; to: 0.90; duration: 170; easing.type: Easing.OutCubic }
                                    NumberAnimation { property: "x"; to: 36; duration: 170; easing.type: Easing.OutCubic }
                                }
                            }
                            displaced: Transition {
                                NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutQuint }
                            }

                            delegate: Rectangle {
                                required property var modelData; required property int index
                                readonly property bool isSel: index === ovScope.selectedIndex
                                width: clipList.width; height: 50; radius: 16
                                color: isSel ? StateStore.accent : (clipItemMa.containsMouse ? StateStore.pillActive : StateStore.surfaceHigh)
                                scale: clipItemMa.pressed ? 0.98 : 1.0
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Behavior on scale { NumberAnimation { duration: 120 } }

                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 10; spacing: 12
                                    Rectangle {
                                        width: 30; height: 30; radius: 11
                                        color: isSel ? Qt.rgba(0, 0, 0, 0.16) : StateStore.pillActive
                                        Text { anchors.centerIn: parent; text: modelData.isImage ? "" : ""; color: isSel ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                                    }
                                    Text {
                                        text: modelData.preview; color: isSel ? "#141113" : "#f4f4f5"
                                        font.pixelSize: 13; font.bold: isSel; elide: Text.ElideRight; maximumLineCount: 1; Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "#" + (index + 1); color: isSel ? "#27272a" : "#71717a"
                                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                                    }
                                    // Кнопка удаления отдельного элемента с плавной анимацией
                                    Rectangle {
                                        width: 28; height: 28; radius: 10
                                        color: delClipMa.containsMouse ? (isSel ? Qt.rgba(0, 0, 0, 0.25) : StateStore.accent) : "transparent"
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                        Text {
                                            anchors.centerIn: parent; text: ""
                                            color: isSel ? "#141113" : (delClipMa.containsMouse ? "#141113" : "#a1a1aa")
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                                        }
                                        MouseArea {
                                            id: delClipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: ovScope.deleteClip(index)
                                        }
                                    }
                                }

                                MouseArea {
                                    id: clipItemMa; anchors.fill: parent; anchors.rightMargin: 42; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onEntered: ovScope.selectedIndex = index
                                    onClicked: ovScope.selectClip(index)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
