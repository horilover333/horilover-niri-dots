import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Notifications

Scope {
    id: ncScope
    property bool dndEnabled: false
    Process {
        id: dndLoadProc
        command: ["sh", "-c", "cat ~/.config/quickshell/dnd.state 2>/dev/null || echo 0"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                ncScope.dndEnabled = (text.trim() === "1")
            }
        }
    }
    property bool wifiOn: true
    property bool btOn: true
    property bool nightOn: false
    property bool inOverview: false
    property string subMenu: ""
    ListModel { id: histModel }
    ListModel { id: activeToasts }
    ListModel { id: wifiListModel }
    ListModel { id: btListModel }
    ListModel { id: ncAppAudioModel }
    Process {
        id: ncAppAudioProc
        command: ["python3", "/home/infinityx/.config/quickshell/app_audio.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                ncAppAudioModel.clear()
                var lines = text.split("
")
                for (var i = 0; i < lines.length; i++) {
                    if (!lines[i]) continue
                    var parts = lines[i].split("	")
                    if (parts.length >= 3) ncAppAudioModel.append({ "sinkId": parts[0], "appName": parts[1], "vol": parseInt(parts[2]) || 100 })
                }
            }
        }
    }
    Timer { interval: 1800; running: StateStore.notifCenterOpen && ncScope.subMenu === "audio"; repeat: true; onTriggered: ncAppAudioProc.running = true }


    function isLeftEdgeScreen(scr) {
        var screens = Quickshell.screens
        if (!screens || screens.length < 2) return false
        var minX = screens[0].x
        for (var i = 1; i < screens.length; i++) if (screens[i].x < minX) minX = screens[i].x
        return scr.x <= minX
    }

    Process {
        id: ovProbe
        command: ["sh", "-c", "niri msg -j overview-state 2>/dev/null; echo SPLIT; niri msg -j focused-window 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var parts = text.split("SPLIT")
                var openNow = parts.length > 0 && parts[0].indexOf("true") !== -1
                var fsNow = parts.length > 1 && parts[1].indexOf(String.fromCharCode(34) + "is_fullscreen" + String.fromCharCode(34) + ":true") !== -1
                if ((openNow || fsNow) && !(StateStore.inOverview || StateStore.inFullscreen)) StateStore.notifCenterOpen = false
                StateStore.inOverview = openNow
                StateStore.inFullscreen = fsNow
                ncScope.inOverview = (openNow || fsNow)
            }
        }
    }
    Timer { interval: 220; running: true; repeat: true; onTriggered: ovProbe.running = true }

    Process {
        id: radioProbe
        command: ["sh", "-c", "LC_ALL=C printf \"%s|%s|%s\" \"$(LC_ALL=C nmcli radio wifi 2>/dev/null)\" \"$(LC_ALL=C bluetoothctl show 2>/dev/null | awk \x27/Powered:/{print $2; exit}\x27)\" \"$(pgrep -x gammastep >/dev/null && echo on || echo off)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                var parts = text.trim().split("|")
                if (parts.length >= 3) {
                    ncScope.wifiOn = (parts[0].trim() === "enabled")
                    ncScope.btOn = (parts[1].trim() === "yes")
                    ncScope.nightOn = (parts[2].trim() === "on")
                }
            }
        }
    }
    Timer { interval: 4000; running: StateStore.notifCenterOpen; triggeredOnStart: true; repeat: true; onTriggered: radioProbe.running = true }

    Process {
        id: wifiScanProc
        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL", "dev", "wifi", "list", "--rescan", "yes"]
        stdout: StdioCollector {
            onStreamFinished: {
                wifiListModel.clear()
                var seen = {}; var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split(":")
                    if (p.length >= 3 && p[1] && !seen[p[1]]) {
                        seen[p[1]] = true
                        wifiListModel.append({ "active": p[0] === "*", "ssid": p[1], "sig": p[2] + "%" })
                        if (wifiListModel.count >= 12) break
                    }
                }
            }
        }
    }

    Process {
        id: btScanProc
        command: ["sh", "-c", "LC_ALL=C bluetoothctl --timeout 3 scan on >/dev/null 2>&1; LC_ALL=C bluetoothctl devices 2>/dev/null | while read -r _ mac name; do conn=$(LC_ALL=C bluetoothctl info \"$mac\" 2>/dev/null | awk \x27/Connected:/{print $2}\x27); echo \"$conn|$mac|$name\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                btListModel.clear()
                var lines = text.split("\n")
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].split("|")
                    if (p.length >= 3 && p[1]) btListModel.append({ "connected": p[0].trim() === "yes", "mac": p[1].trim(), "name": p[2].trim() })
                }
            }
        }
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodyMarkupSupported: false
        imageSupported: true
        onNotification: notif => {
            notif.tracked = true
            var app = notif.appName || StateStore.tr("Система", "System")
            var sum = notif.summary || ""
            var bod = notif.body || ""
            histModel.insert(0, {
                "appName": app,
                "summary": sum,
                "body": bod,
                "timeStr": Qt.formatTime(new Date(), "HH:mm"),
                "removing": false
            })
            if (histModel.count > 50) histModel.remove(histModel.count - 1)
            if (!ncScope.dndEnabled && !StateStore.notifCenterOpen) {
                activeToasts.insert(0, {
                    "notifObj": notif,
                    "appName": app,
                    "summary": sum,
                    "body": bod,
                    "closing": false
                })
                if (activeToasts.count > 4) ncScope.closeToast(activeToasts.get(activeToasts.count - 1).notifObj)
            }
        }
    }
    function closeToast(nObj) { for (var i = 0; i < activeToasts.count; i++) if (activeToasts.get(i).notifObj === nObj) { activeToasts.setProperty(i, "closing", true); break } }
    function dropToast(nObj) { for (var i = 0; i < activeToasts.count; i++) if (activeToasts.get(i).notifObj === nObj) { activeToasts.remove(i); break } }
    function clearAllHistory() { for (var i = 0; i < histModel.count; i++) histModel.setProperty(i, "removing", true); clearTimer.restart() }
    Timer { id: clearTimer; interval: 220; onTriggered: histModel.clear() }
    Timer { id: rmOneTimer; property int idx: -1; interval: 200; onTriggered: { if (idx >= 0 && idx < histModel.count) histModel.remove(idx) } }
    Variants {
        model: Quickshell.screens
        Scope {
            id: scrScope; required property var modelData
            readonly property bool onLeftEdge: ncScope.isLeftEdgeScreen(modelData)
            readonly property bool isThisActive: StateStore.notifCenterOpen && (StateStore.activeScreen === modelData || !StateStore.activeScreen)
            PanelWindow {
                screen: scrScope.modelData; visible: true; color: "transparent"
                anchors { top: true; left: scrScope.onLeftEdge; right: !scrScope.onLeftEdge }
                margins { top: Math.round(scrScope.modelData.height * 0.38) }
                implicitHeight: Math.round(scrScope.modelData.height * 0.36)
                implicitWidth: 5; WlrLayershell.layer: WlrLayer.Top; WlrLayershell.namespace: "quickshell-notif-edge"; exclusiveZone: 0
                HoverHandler { id: edgeHover }
                Connections { target: edgeHover; function onHoveredChanged() { if (edgeHover.hovered && !ncScope.inOverview) { ncScope.subMenu = ""; StateStore.activeScreen = scrScope.modelData; StateStore.notifCenterOpen = true; radioProbe.running = true } } }
            }
            PanelWindow {
                screen: scrScope.modelData
                visible: !ncScope.inOverview && !scrScope.isThisActive && activeToasts.count > 0
                color: "transparent"
                anchors { top: true; left: !scrScope.onLeftEdge; right: scrScope.onLeftEdge }
                margins { top: 50; left: !scrScope.onLeftEdge ? 14 : 0; right: scrScope.onLeftEdge ? 14 : 0 }
                implicitWidth: 392; implicitHeight: Math.min(540, toastCol.implicitHeight + 20)
                WlrLayershell.layer: WlrLayer.Top; WlrLayershell.namespace: "quickshell-notif-toasts"; exclusiveZone: 0; mask: Region { item: (activeToasts.count > 0 && !StateStore.isFullscreen) ? toastCol : null }
                Column {
                    id: toastCol; width: 376; spacing: 10
                    anchors.left: !scrScope.onLeftEdge ? parent.left : undefined
                    anchors.right: scrScope.onLeftEdge ? parent.right : undefined
                    add: Transition {
                        ParallelAnimation {
                            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
                            NumberAnimation { property: "scale"; from: 0.92; to: 1.0; duration: 280; easing.type: Easing.OutQuint }
                        }
                    }
                    move: Transition {
                        NumberAnimation { properties: "x,y"; duration: 240; easing.type: Easing.OutQuint }
                    }
                    Repeater {
                        model: activeToasts
                        delegate: Rectangle {
                            required property var modelData; required property int index
                            width: 376; implicitHeight: Math.max(78, tCol.implicitHeight + 24)
                            radius: Math.min(22, StateStore.cardRadius + 2)
                            color: StateStore.surfaceCard
                            border.width: 1.5; border.color: tMa.containsMouse ? StateStore.accent : StateStore.pillActive
                            scale: modelData.closing ? 0.94 : (tMa.pressed ? 0.98 : 1.0)
                            opacity: modelData.closing ? 0.0 : 1.0
                            transform: Translate {
                                x: modelData.closing ? (!scrScope.onLeftEdge ? -60 : 60) : 0
                                Behavior on x { NumberAnimation { duration: 210; easing.type: Easing.InOutCubic } }
                            }
                            Behavior on opacity { NumberAnimation { duration: 190 } }
                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } }
                            Behavior on border.color { ColorAnimation { duration: 150 } }
                            Timer { interval: 4600; running: !modelData.closing && !tMa.containsMouse; onTriggered: ncScope.closeToast(modelData.notifObj) }
                            Timer { interval: 215; running: modelData.closing; onTriggered: ncScope.dropToast(modelData.notifObj) }
                            Rectangle {
                                width: 4; height: parent.height - 24; radius: 2
                                anchors.left: parent.left; anchors.leftMargin: 7; anchors.verticalCenter: parent.verticalCenter
                                color: StateStore.accent
                            }
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 12; anchors.topMargin: 12; anchors.bottomMargin: 12; spacing: 12
                                Rectangle {
                                    Layout.alignment: Qt.AlignTop; width: 42; height: 42; radius: 15; color: StateStore.pillActive
                                    Text { anchors.centerIn: parent; text: ""; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 }
                                }
                                ColumnLayout {
                                    id: tCol; Layout.fillWidth: true; spacing: 3
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: modelData.appName; color: StateStore.accent; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
                                        Rectangle {
                                            width: 22; height: 22; radius: 11; color: xMa.containsMouse ? StateStore.pillActive : "transparent"
                                            Text { anchors.centerIn: parent; text: ""; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 }
                                            MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ncScope.closeToast(modelData.notifObj) }
                                        }
                                    }
                                    Text { visible: text !== ""; text: modelData.summary; color: "#f4f4f5"; font.pixelSize: 13; font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Text { visible: text !== ""; text: modelData.body; color: "#a1a1aa"; font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; Layout.fillWidth: true }
                                }
                            }
                            MouseArea {
                                id: tMa; anchors.fill: parent; z: -1; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ncScope.closeToast(modelData.notifObj)
                                    StateStore.activeScreen = scrScope.modelData
                                    StateStore.notifCenterOpen = true
                                }
                            }
                        }
                    }
                }
            }
            PanelWindow {
                id: drawerWin; screen: scrScope.modelData; color: "transparent"
                visible: !ncScope.inOverview && drawerCard.opacity > 0.005
                anchors { top: true; bottom: true; left: scrScope.onLeftEdge; right: !scrScope.onLeftEdge }
                margins { top: 10; bottom: 10; left: scrScope.onLeftEdge ? 10 : 0; right: !scrScope.onLeftEdge ? 10 : 0 }
                implicitWidth: 404; WlrLayershell.layer: WlrLayer.Top; WlrLayershell.namespace: "quickshell-notif-drawer"; exclusiveZone: 0
                HoverHandler { id: panelHover }
                Timer { interval: 360; running: scrScope.isThisActive && !panelHover.hovered && !edgeHover.hovered; onTriggered: { StateStore.notifCenterOpen = false; ncScope.subMenu = "" } }
                Rectangle {
                    id: drawerCard; anchors.fill: parent; radius: Math.min(28, StateStore.cardRadius + 6); color: StateStore.surfaceCard
                    border.width: 1.5; border.color: StateStore.pillActive; clip: true
                    transform: Translate { x: scrScope.isThisActive ? 0 : (scrScope.onLeftEdge ? -430 : 430); Behavior on x { NumberAnimation { duration: scrScope.isThisActive ? 380 : 340; easing.type: scrScope.isThisActive ? Easing.OutQuint : Easing.InOutCubic } } }
                    scale: scrScope.isThisActive ? 1.0 : 0.97; Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.InOutCubic } }
                    opacity: scrScope.isThisActive ? 1.0 : 0.0; Behavior on opacity { NumberAnimation { duration: scrScope.isThisActive ? 220 : 310; easing.type: Easing.InOutCubic } }
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 16; spacing: 12
                        Rectangle {
                            Layout.fillWidth: true; height: 68; radius: Math.min(22, StateStore.cardRadius); color: StateStore.surfaceHigh
                            border.width: 1; border.color: Qt.rgba(StateStore.accent.r, StateStore.accent.g, StateStore.accent.b, 0.22)
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
                                Rectangle { width: 42; height: 42; radius: 15; color: StateStore.pillActive; Text { anchors.centerIn: parent; text: "\uf0f3"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 17 } }
                                ColumnLayout { spacing: 2; Layout.fillWidth: true; RowLayout { spacing: 6; Text { text: StateStore.tr("Центр уведомлений", "Notification Center"); color: "#f4f4f5"; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight } Rectangle { visible: histModel.count > 0; height: 18; width: cntBadge.implicitWidth + 12; radius: 9; color: StateStore.accent; Text { id: cntBadge; anchors.centerIn: parent; text: String(histModel.count); color: "#141113"; font.pixelSize: 10; font.bold: true } } } Text { text: ncScope.dndEnabled ? StateStore.tr("Режим «Не беспокоить»", "Do Not Disturb is on") : (histModel.count > 0 ? (histModel.count + StateStore.tr(" в списке", " notifications")) : StateStore.tr("Новых событий нет", "No new events")); color: ncScope.dndEnabled ? StateStore.accent : "#a1a1aa"; font.pixelSize: 11 } }
                                Rectangle {
                                    visible: opacity > 0.01; opacity: histModel.count > 0 ? 1.0 : 0.0; scale: histModel.count > 0 ? 1.0 : 0.8; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } } height: 32; width: histModel.count > 0 ? 32 : 0; radius: 16
                                    color: clrMa.containsMouse ? StateStore.accent : StateStore.pillActive
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                    Text { anchors.centerIn: parent; text: ""; color: clrMa.containsMouse ? "#141113" : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 }
                                    MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ncScope.clearAllHistory() }
                                }
                                Rectangle {
                                    id: dndBtn; height: 32; width: dndRow.implicitWidth + 22; radius: ncScope.dndEnabled ? 11 : 16
                                    color: ncScope.dndEnabled ? StateStore.accent : (dndMa.containsMouse ? Qt.lighter(StateStore.pillActive, 1.18) : StateStore.pillActive)
                                    border.width: ncScope.dndEnabled ? 0 : 1; border.color: Qt.rgba(StateStore.accent.r, StateStore.accent.g, StateStore.accent.b, 0.35)
                                    scale: dndMa.pressed ? 0.92 : (dndMa.containsMouse ? 1.03 : 1.0)
                                    Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
                                    Behavior on color { ColorAnimation { duration: 180 } }
                                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                                    SequentialAnimation { id: bellRingAnim; NumberAnimation { target: dndIcon; property: "rotation"; to: -16; duration: 75 } NumberAnimation { target: dndIcon; property: "rotation"; to: 14; duration: 95 } NumberAnimation { target: dndIcon; property: "rotation"; to: -8; duration: 85 } NumberAnimation { target: dndIcon; property: "rotation"; to: 0; duration: 95 } }
                                    Row { id: dndRow; anchors.centerIn: parent; spacing: 6; Text { id: dndIcon; text: ncScope.dndEnabled ? "" : ""; color: ncScope.dndEnabled ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter; transformOrigin: Item.Top } Text { text: "DND"; color: ncScope.dndEnabled ? "#141113" : "#f4f4f5"; font.pixelSize: 11; font.bold: true; anchors.verticalCenter: parent.verticalCenter } }
                                    MouseArea {
                                        id: dndMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ncScope.dndEnabled = !ncScope.dndEnabled; Quickshell.execDetached(["sh", "-c", "echo " + (ncScope.dndEnabled ? "1" : "0") + " > ~/.config/quickshell/dnd.state"])
                                            bellRingAnim.restart()
                                            if (ncScope.dndEnabled) {
                                                activeToasts.clear()
                                                Quickshell.execDetached(["sh", "-c", "makoctl dismiss -a 2>/dev/null; makoctl mode -a do-not-disturb 2>/dev/null"])
                                            } else {
                                                Quickshell.execDetached(["sh", "-c", "makoctl mode -r do-not-disturb 2>/dev/null"])
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        RowLayout {
                            visible: opacity > 0.01; opacity: histModel.count > 0 ? 1.0 : 0.0; Behavior on opacity { NumberAnimation { duration: 200 } } Layout.fillWidth: true; Layout.leftMargin: 6; Layout.rightMargin: 6
                            Text { text: StateStore.tr("Уведомлений: ", "Notifications: ") + histModel.count; color: "#a1a1aa"; font.pixelSize: 11; font.bold: true; Layout.fillWidth: true }
                            Text { text: StateStore.tr("Последние события", "Recent events"); color: StateStore.accent; font.pixelSize: 10 }
                        }
                        Item { visible: histModel.count === 0; Layout.fillWidth: true; Layout.fillHeight: true; Column { anchors.centerIn: parent; spacing: 10; Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 62; height: 62; radius: 22; color: StateStore.surfaceHigh; Text { anchors.centerIn: parent; text: "\uf1f6"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 24 } } Text { anchors.horizontalCenter: parent.horizontalCenter; text: StateStore.tr("Новых уведомлений нет", "No new notifications"); color: "#f4f4f5"; font.pixelSize: 15; font.bold: true } Text { anchors.horizontalCenter: parent.horizontalCenter; text: StateStore.tr("Все события отобразятся в этой панели", "All events will appear in this drawer"); color: "#a1a1aa"; font.pixelSize: 12 } } }
                        ListView {
                            id: histList; visible: histModel.count > 0; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 8; clip: true; model: histModel
                            add: Transition {
                                ParallelAnimation {
                                    NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
                                    NumberAnimation { property: "scale"; from: 0.92; to: 1.0; duration: 260; easing.type: Easing.OutQuint }
                                }
                            }
                            displaced: Transition {
                                NumberAnimation { properties: "x,y"; duration: 240; easing.type: Easing.OutQuint }
                            }
                            delegate: Rectangle {
                                required property var modelData; required property int index; width: histList.width; implicitHeight: Math.max(72, itemCol.implicitHeight + 20); radius: Math.min(20, StateStore.cardRadius); color: StateStore.surfaceHigh
                                opacity: modelData.removing ? 0.0 : 1.0; transform: Translate { x: modelData.removing ? (scrScope.onLeftEdge ? -100 : 100) : 0; Behavior on x { NumberAnimation { duration: 200 } } } Behavior on opacity { NumberAnimation { duration: 190 } }
                                Rectangle { width: 4; height: parent.height - 20; anchors.left: parent.left; anchors.leftMargin: 6; anchors.verticalCenter: parent.verticalCenter; radius: 2; color: StateStore.accent }
                                RowLayout { anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 12; anchors.topMargin: 10; anchors.bottomMargin: 10; spacing: 10; Rectangle { Layout.alignment: Qt.AlignTop; width: 38; height: 38; radius: 14; color: StateStore.pillActive; Text { anchors.centerIn: parent; text: "\uf0f3"; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 } } ColumnLayout { id: itemCol; Layout.fillWidth: true; spacing: 2; RowLayout { Layout.fillWidth: true; Text { text: modelData.appName; color: StateStore.accent; font.pixelSize: 11; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true } Text { text: modelData.timeStr; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } Rectangle { width: 20; height: 20; radius: 10; color: delMa.containsMouse ? StateStore.pillActive : "transparent"; Text { anchors.centerIn: parent; text: "\uf00d"; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } MouseArea { id: delMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { histModel.setProperty(index, "removing", true); rmOneTimer.idx = index; rmOneTimer.restart() } } } } Text { visible: text !== ""; text: modelData.summary; color: "#f4f4f5"; font.pixelSize: 13; font.bold: true; wrapMode: Text.WordWrap; Layout.fillWidth: true } Text { visible: text !== ""; text: modelData.body; color: "#a1a1aa"; font.pixelSize: 12; wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight; Layout.fillWidth: true } } }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: qsCol.implicitHeight + 24; radius: Math.min(24, StateStore.cardRadius + 2); color: StateStore.surfaceHigh
                            border.width: 1; border.color: Qt.rgba(StateStore.accent.r, StateStore.accent.g, StateStore.accent.b, 0.16)
                            ColumnLayout {
                                id: qsCol; anchors.fill: parent; anchors.margins: 12; spacing: 10
                                Item {
                                    Layout.fillWidth: true; Layout.preferredHeight: ncScope.subMenu === "" ? 112 : 204; clip: true
                                    Behavior on Layout.preferredHeight { NumberAnimation { duration: 260; easing.type: Easing.OutQuint } }
                                    ColumnLayout {
                                        visible: opacity > 0.01; opacity: ncScope.subMenu !== "" ? 1.0 : 0.0; Behavior on opacity { NumberAnimation { duration: 200 } }
                                        transform: Translate { x: ncScope.subMenu !== "" ? 0 : 28; Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } } }
                                        anchors.fill: parent; spacing: 8
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 8
                                            Rectangle { visible: ncScope.subMenu !== "audio"; width: 32; height: 32; radius: 12; color: StateStore.pillActive; Text { anchors.centerIn: parent; text: "\uf060"; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ncScope.subMenu = "" } }
                                            Text { text: ncScope.subMenu === "wifi" ? "Wi-Fi" : (ncScope.subMenu === "bt" ? "Bluetooth" : StateStore.tr("Звук", "Volume")); color: "#f4f4f5"; font.pixelSize: 14; font.bold: true; Layout.fillWidth: true }
                                            Rectangle {
                                                width: 32; height: 32; radius: 12; visible: ncScope.subMenu !== "audio" && (ncScope.subMenu === "wifi" ? ncScope.wifiOn : ncScope.btOn)
                                                color: refMa.containsMouse ? StateStore.accent : StateStore.pillActive; Behavior on color { ColorAnimation { duration: 150 } }
                                                Text { id: refIcon; anchors.centerIn: parent; text: "\uf021"; color: refMa.containsMouse ? "#141113" : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12; readonly property bool isScanning: ncScope.subMenu === "wifi" ? wifiScanProc.running : btScanProc.running; RotationAnimator on rotation { from: 0; to: 360; duration: 750; loops: Animation.Infinite; running: refIcon.isScanning } onIsScanningChanged: if (!isScanning) rotation = 0 }
                                                MouseArea { id: refMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (ncScope.subMenu === "wifi") { if (!wifiScanProc.running) wifiScanProc.running = true } else if (ncScope.subMenu === "bt") { if (!btScanProc.running) btScanProc.running = true } else { if (!ncAppAudioProc.running) ncAppAudioProc.running = true } } }
                                            }
                                            Rectangle {
                                                id: m3Switch; visible: ncScope.subMenu !== "audio"; width: 48; height: 28; radius: 14
                                                readonly property bool isOn: ncScope.subMenu === "wifi" ? ncScope.wifiOn : ncScope.btOn
                                                color: isOn ? StateStore.accent : StateStore.pillActive; border.width: isOn ? 0 : 1.5; border.color: "#a1a1aa"; Behavior on color { ColorAnimation { duration: 160 } }
                                                Rectangle { width: m3Switch.isOn ? 20 : 16; height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter; x: m3Switch.isOn ? 24 : 5; color: m3Switch.isOn ? "#141113" : "#a1a1aa"; Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutBack } } }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (ncScope.subMenu === "wifi") { ncScope.wifiOn = !ncScope.wifiOn; Quickshell.execDetached(["nmcli", "radio", "wifi", ncScope.wifiOn ? "on" : "off"]); if (ncScope.wifiOn) wifiScanProc.running = true; else wifiListModel.clear() } else { ncScope.btOn = !ncScope.btOn; Quickshell.execDetached(["bluetoothctl", "power", ncScope.btOn ? "on" : "off"]); if (ncScope.btOn) btScanProc.running = true; else btListModel.clear() } } }
                                            }
                                        }
                                        Text {
                                            visible: ncScope.subMenu === "audio" && ncAppAudioModel.count === 0
                                            Layout.fillWidth: true; Layout.fillHeight: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                            color: "#a1a1aa"; font.pixelSize: 11; text: StateStore.tr("Нет активных аудиопотоков", "No active audio streams")
                                        }
                                        ListView {
                                            visible: ncScope.subMenu === "audio" && ncAppAudioModel.count > 0
                                            Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                                            model: ncAppAudioModel
                                            delegate: Rectangle {
                                                required property var modelData; required property int index
                                                width: parent ? parent.width : 330; height: 42; radius: 12; color: StateStore.pillActive
                                                RowLayout {
                                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                                                    Text { text: ""; color: StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 12 }
                                                    Text { text: modelData.appName; color: "#f4f4f5"; font.pixelSize: 12; font.bold: true; elide: Text.ElideRight; Layout.preferredWidth: 105 }
                                                    Item {
                                                        Layout.fillWidth: true; height: 28
                                                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 10; radius: 5; color: StateStore.surfaceHigh }
                                                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.max(10, parent.width * (modelData.vol / 100.0)); height: 10; radius: 5; color: StateStore.accent; Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            function setAppVol(mx) {
                                                                var pct = Math.max(0, Math.min(100, Math.round((mx / width) * 100)))
                                                                ncAppAudioModel.setProperty(index, "vol", pct)
                                                                Quickshell.execDetached(["pactl", "set-sink-input-volume", modelData.sinkId, pct + "%"])
                                                            }
                                                            onPressed: mouse => setAppVol(mouse.x)
                                                            onPositionChanged: mouse => { if (pressed) setAppVol(mouse.x) }
                                                            onWheel: wheel => {
                                                                var next = Math.max(0, Math.min(100, modelData.vol + (wheel.angleDelta.y > 0 ? 5 : -5)))
                                                                ncAppAudioModel.setProperty(index, "vol", next)
                                                                Quickshell.execDetached(["pactl", "set-sink-input-volume", modelData.sinkId, next + "%"])
                                                            }
                                                        }
                                                    }
                                                    Text { text: modelData.vol + "%"; color: "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true; Layout.preferredWidth: 34; horizontalAlignment: Text.AlignRight }
                                                }
                                            }
                                        }
                                        Item {
                                            visible: ncScope.subMenu !== "audio" && (ncScope.subMenu === "wifi" ? wifiListModel.count : btListModel.count) === 0; Layout.fillWidth: true; Layout.fillHeight: true
                                            readonly property bool modEnabled: ncScope.subMenu === "wifi" ? ncScope.wifiOn : ncScope.btOn
                                            Text { visible: !parent.modEnabled; anchors.centerIn: parent; color: "#a1a1aa"; font.pixelSize: 11; text: StateStore.tr("Включите модуль тумблером выше", "Enable using the switch above") }
                                            Item { visible: parent.modEnabled; width: 34; height: 34; anchors.centerIn: parent; Rectangle { anchors.fill: parent; radius: 17; color: "transparent"; border.width: 3; border.color: Qt.rgba(StateStore.accent.r, StateStore.accent.g, StateStore.accent.b, 0.2) } Canvas { id: m3Arc; anchors.fill: parent; onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.lineWidth = 3; ctx.lineCap = "round"; ctx.strokeStyle = StateStore.accent; ctx.beginPath(); ctx.arc(17, 17, 15.5, -Math.PI / 2, Math.PI * 0.65); ctx.stroke() } RotationAnimator on rotation { from: 0; to: 360; duration: 950; loops: Animation.Infinite; running: m3Arc.visible } } }
                                        }
                                        ListView {
                                            visible: ncScope.subMenu !== "audio" && (ncScope.subMenu === "wifi" ? wifiListModel.count : btListModel.count) > 0; Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 4
                                            model: ncScope.subMenu === "wifi" ? wifiListModel : btListModel
                                            delegate: Rectangle {
                                                required property var modelData; width: parent ? parent.width : 330; height: 38; radius: 12
                                                property bool isSel: ncScope.subMenu === "wifi" ? modelData.active : modelData.connected
                                                color: isSel ? Qt.rgba(StateStore.accent.r, StateStore.accent.g, StateStore.accent.b, 0.22) : StateStore.pillActive
                                                RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8; Text { text: ncScope.subMenu === "wifi" ? "\uf1eb" : "\uf293"; color: isSel ? StateStore.accent : "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 13 } Text { text: ncScope.subMenu === "wifi" ? modelData.ssid : modelData.name; color: "#f4f4f5"; font.pixelSize: 12; font.bold: isSel; elide: Text.ElideRight; Layout.fillWidth: true } Text { text: ncScope.subMenu === "wifi" ? modelData.sig : (isSel ? StateStore.tr("Подкл.", "Conn.") : ""); color: isSel ? StateStore.accent : "#a1a1aa"; font.pixelSize: 10 } }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (ncScope.subMenu === "wifi") Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", modelData.ssid]); else Quickshell.execDetached(["bluetoothctl", isSel ? "disconnect" : "connect", modelData.mac]) } }
                                            }
                                        }
                                    }
                                    GridLayout {
                                        visible: opacity > 0.01; opacity: ncScope.subMenu === "" ? 1.0 : 0.0; Behavior on opacity { NumberAnimation { duration: 200 } }
                                        transform: Translate { x: ncScope.subMenu === "" ? 0 : -28; Behavior on x { NumberAnimation { duration: 240; easing.type: Easing.OutQuint } } }
                                        anchors.fill: parent; columns: 2; columnSpacing: 8; rowSpacing: 8
                                        Rectangle {
                                            Layout.fillWidth: true; height: 52; radius: 16; color: (ncScope.wifiOn || wifiTileMa.containsMouse) ? StateStore.accent : StateStore.pillActive; Behavior on color { ColorAnimation { duration: 160 } }
                                            RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10; Text { text: "\uf1eb"; color: (ncScope.wifiOn || wifiTileMa.containsMouse) ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 } ColumnLayout { spacing: 0; Layout.fillWidth: true; Text { text: "Wi-Fi"; color: (ncScope.wifiOn || wifiTileMa.containsMouse) ? "#141113" : "#f4f4f5"; font.pixelSize: 12; font.bold: true } Text { text: ncScope.wifiOn ? StateStore.tr("Выбрать сеть", "Select network") : StateStore.tr("Выключен", "Disabled"); color: (ncScope.wifiOn || wifiTileMa.containsMouse) ? "#27272a" : "#a1a1aa"; font.pixelSize: 10 } } Text { text: "\uf054"; color: (ncScope.wifiOn || wifiTileMa.containsMouse) ? "#27272a" : "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } }
                                            MouseArea { id: wifiTileMa; hoverEnabled: true; anchors.fill: parent; enabled: drawerCard.opacity > 0.85; cursorShape: Qt.PointingHandCursor; onClicked: { ncScope.subMenu = "wifi"; if (ncScope.wifiOn) wifiScanProc.running = true } }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; height: 52; radius: 16; color: (ncScope.btOn || btTileMa.containsMouse) ? StateStore.accent : StateStore.pillActive; Behavior on color { ColorAnimation { duration: 160 } }
                                            RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10; Text { text: "\uf293"; color: (ncScope.btOn || btTileMa.containsMouse) ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 16 } ColumnLayout { spacing: 0; Layout.fillWidth: true; Text { text: "Bluetooth"; color: (ncScope.btOn || btTileMa.containsMouse) ? "#141113" : "#f4f4f5"; font.pixelSize: 12; font.bold: true } Text { text: ncScope.btOn ? StateStore.tr("Устройства", "Devices") : StateStore.tr("Выключен", "Disabled"); color: (ncScope.btOn || btTileMa.containsMouse) ? "#27272a" : "#a1a1aa"; font.pixelSize: 10 } } Text { text: "\uf054"; color: (ncScope.btOn || btTileMa.containsMouse) ? "#27272a" : "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10 } }
                                            MouseArea { id: btTileMa; hoverEnabled: true; anchors.fill: parent; enabled: drawerCard.opacity > 0.85; cursorShape: Qt.PointingHandCursor; onClicked: { ncScope.subMenu = "bt"; if (ncScope.btOn) btScanProc.running = true } }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; height: 52; radius: 16; color: (ncScope.nightOn || nightTileMa.containsMouse) ? StateStore.accent : StateStore.pillActive; Behavior on color { ColorAnimation { duration: 160 } }
                                            RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10; Text { text: "\uf186"; color: (ncScope.nightOn || nightTileMa.containsMouse) ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 } ColumnLayout { spacing: 0; Layout.fillWidth: true; Text { text: StateStore.tr("Ночной свет", "Night Light"); color: (ncScope.nightOn || nightTileMa.containsMouse) ? "#141113" : "#f4f4f5"; font.pixelSize: 12; font.bold: true } Item { Layout.fillWidth: true; height: 14; clip: true; Text { text: "6500K"; font.pixelSize: 10; color: (ncScope.nightOn || nightTileMa.containsMouse) ? "#27272a" : "#a1a1aa"; opacity: ncScope.nightOn ? 0.0 : 1.0; y: ncScope.nightOn ? -8 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } } } Text { text: "4200K"; font.pixelSize: 10; color: (ncScope.nightOn || nightTileMa.containsMouse) ? "#27272a" : "#a1a1aa"; opacity: ncScope.nightOn ? 1.0 : 0.0; y: ncScope.nightOn ? 0 : 8; Behavior on opacity { NumberAnimation { duration: 180 } } Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutQuint } } } } } }
                                            MouseArea { id: nightTileMa; hoverEnabled: true; anchors.fill: parent; enabled: drawerCard.opacity > 0.85; cursorShape: Qt.PointingHandCursor; onClicked: { ncScope.nightOn = !ncScope.nightOn; Quickshell.execDetached(["sh", "-c", ncScope.nightOn ? "pkill -x gammastep; gammastep -O 4200 &" : "pkill -x gammastep"]) } }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; height: 52; radius: 16; color: shotMa.containsMouse ? StateStore.accent : StateStore.pillActive; Behavior on color { ColorAnimation { duration: 160 } }
                                            RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 10; Text { text: "\uf030"; color: shotMa.containsMouse ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 } ColumnLayout { spacing: 0; Layout.fillWidth: true; Text { text: StateStore.tr("Скриншот", "Screenshot"); color: shotMa.containsMouse ? "#141113" : "#f4f4f5"; font.pixelSize: 12; font.bold: true } Text { text: StateStore.tr("Область экрана", "Select area"); color: shotMa.containsMouse ? "#27272a" : "#a1a1aa"; font.pixelSize: 10 } } }
                                            MouseArea { id: shotMa; anchors.fill: parent; enabled: drawerCard.opacity > 0.85; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { StateStore.notifCenterOpen = false; Quickshell.execDetached(["niri", "msg", "action", "screenshot"]) } }
                                        }
                                    }
                                }
                                RowLayout {
                                    Layout.fillWidth: true; spacing: 10
                                    Rectangle { width: 36; height: 36; radius: 12; color: StateStore.isMuted ? StateStore.accent : (muteMa.containsMouse ? Qt.lighter(StateStore.pillActive, 1.2) : StateStore.pillActive); Behavior on color { ColorAnimation { duration: 160 } } Text { anchors.centerIn: parent; text: StateStore.isMuted ? "\uf026" : "\uf028"; color: StateStore.isMuted ? "#141113" : StateStore.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15 } MouseArea { id: muteMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { StateStore.isMuted = !StateStore.isMuted; Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]) } onWheel: wheel => { var next = Math.max(0, Math.min(100, StateStore.volInt + (wheel.angleDelta.y > 0 ? 5 : -5))); StateStore.volInt = next; StateStore.volText = next + "%"; if (next > 0) StateStore.isMuted = false; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", next + "%"]) } } }
                                    Item {
                                        Layout.fillWidth: true; height: 36
                                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 12; radius: 6; color: StateStore.pillActive }
                                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: StateStore.isMuted ? 0 : Math.max(0, parent.width * Math.min(1.0, Math.max(0.0, StateStore.volInt / 100.0))); height: 12; radius: 6; color: StateStore.accent; visible: width > 1; Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } } }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; function setVol(mx) { var pct = Math.round(Math.max(0, Math.min(100, (mx / width) * 100))); StateStore.volInt = pct; StateStore.volText = pct + "%"; if (pct > 0) StateStore.isMuted = false; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct + "%"]) } onPressed: mouse => setVol(mouse.x); onPositionChanged: mouse => { if (pressed) setVol(mouse.x) } onWheel: wheel => { var next = Math.max(0, Math.min(100, StateStore.volInt + (wheel.angleDelta.y > 0 ? 5 : -5))); StateStore.volInt = next; StateStore.volText = next + "%"; if (next > 0) StateStore.isMuted = false; Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", next + "%"]) } }
                                    }
                                    Text { text: StateStore.isMuted ? "0%" : StateStore.volText; color: StateStore.isMuted ? "#a1a1aa" : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true; Layout.preferredWidth: 34; horizontalAlignment: Text.AlignRight }
                                    Rectangle {
                                        width: 32; height: 36; radius: 12
                                        color: ncScope.subMenu === "audio" ? StateStore.accent : (ncMixMa.containsMouse ? Qt.lighter(StateStore.pillActive, 1.2) : StateStore.pillActive)
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                        Text {
                                            anchors.centerIn: parent; text: ""
                                            color: ncScope.subMenu === "audio" ? "#141113" : "#f4f4f5"
                                            font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                                            rotation: ncScope.subMenu === "audio" ? 90 : 0
                                            Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        }
                                        MouseArea {
                                            id: ncMixMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (ncScope.subMenu === "audio") {
                                                    ncScope.subMenu = ""
                                                } else {
                                                    ncScope.subMenu = "audio"
                                                    ncAppAudioProc.running = false
                                                    ncAppAudioProc.running = true
                                                }
                                            }
                                        }
                                    }
                                    Rectangle { width: 36; height: 36; radius: 12; color: cfgMa.containsMouse ? StateStore.accent : StateStore.pillActive; scale: cfgMa.pressed ? 0.90 : 1.0; Behavior on color { ColorAnimation { duration: 160 } } Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } } Text { anchors.centerIn: parent; text: ""; color: cfgMa.containsMouse ? "#141113" : "#f4f4f5"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 14; rotation: cfgMa.containsMouse ? 45 : 0; Behavior on rotation { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } } } MouseArea { id: cfgMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { StateStore.notifCenterOpen = false; StateStore.settingsRequested = true } } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
