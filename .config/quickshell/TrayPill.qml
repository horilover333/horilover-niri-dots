import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

Rectangle {
    id: trayPill
    required property var parentWindow
    readonly property var trayItems: SystemTray.items.values

    property var activeMenuHandle: null
    property real menuX: 0
    property bool menuOpen: false
    property bool animOpen: false

    Timer { id: menuOpenKick; interval: 16; onTriggered: trayPill.animOpen = true }

    function showMenuFor(menuHandle, targetX) {
        if (!menuHandle) return
        const alreadyOpen = trayPill.menuOpen
        if (alreadyOpen && trayPill.activeMenuHandle === menuHandle) return
        trayPill.activeMenuHandle = menuHandle
        trayPill.menuX = targetX
        if (!alreadyOpen) {
            menuCloseTimer.stop()
            trayPill.animOpen = false
            trayPill.menuOpen = true
            menuOpenKick.restart()
        } else {
            menuSwitchAnim.restart()
        }
    }

    function closeTrayMenu() {
        menuOpenKick.stop()
        trayPill.animOpen = false
        menuCloseTimer.restart()
        trayPill.menuOpen = false
    }

    visible: trayItems.length > 0
    height: 36
    width: visible ? (trayRow.implicitWidth + 24) : 0
    radius: Math.min(18, StateStore.cardRadius)
    color: StateStore.surfaceCard
    border.width: 1
    border.color: StateStore.pillActive
    Behavior on color { ColorAnimation { duration: 180 } }
    Behavior on border.color { ColorAnimation { duration: 180 } }

    Timer { id: menuCloseTimer; interval: 290 }

    QsMenuOpener {
        id: menuOpener
        menu: trayPill.activeMenuHandle
    }

    PanelWindow {
        id: menuOverlay
        screen: trayPill.parentWindow.screen
        visible: trayPill.menuOpen || menuCloseTimer.running
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: trayPill.menuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            enabled: trayPill.menuOpen
            onClicked: trayPill.closeTrayMenu()
        }

        Rectangle {
            id: menuCard
            x: Math.max(12, Math.min(trayPill.menuX, menuOverlay.width - width - 12))
            y: trayPill.animOpen ? 6 : -6
            width: Math.max(210, menuCol.implicitWidth + 20)
            height: Math.max(24, menuCol.implicitHeight + 16)
            radius: Math.max(10, StateStore.cardRadius - 4)
            color: StateStore.surfaceCard
            border.width: 1.5
            border.color: StateStore.pillActive
            clip: true

            opacity: trayPill.animOpen ? 1.0 : 0.0
            scale: trayPill.animOpen ? 1.0 : 0.93
            transformOrigin: Item.Top

            Behavior on x       { enabled: trayPill.animOpen; NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
            Behavior on y       { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on width   { enabled: trayPill.animOpen; NumberAnimation { duration: 210; easing.type: Easing.OutQuint } }
            Behavior on height  { enabled: trayPill.animOpen; NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
            Behavior on opacity { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            SequentialAnimation {
                id: menuSwitchAnim
                PropertyAction { target: menuCol; property: "opacity"; value: 0.0 }
                PropertyAction { target: menuCol; property: "contentOffsetY"; value: -6 }
                ParallelAnimation {
                    NumberAnimation { target: menuCol; property: "opacity"; to: 1.0; duration: 170; easing.type: Easing.OutCubic }
                    NumberAnimation { target: menuCol; property: "contentOffsetY"; to: 0; duration: 210; easing.type: Easing.OutQuint }
                }
            }

            ColumnLayout {
                id: menuCol
                property real contentOffsetY: 0
                anchors.centerIn: parent
                anchors.verticalCenterOffset: contentOffsetY
                width: parent.width - 16
                spacing: 2

                Repeater {
                    model: menuOpener.children
                    delegate: Item {
                        id: entryItem
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: modelData.isSeparator ? 9 : 32
                        visible: modelData.visible !== false

                        Rectangle {
                            visible: entryItem.modelData.isSeparator
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left; anchors.right: parent.right
                            anchors.leftMargin: 10; anchors.rightMargin: 10
                            height: 1
                            color: StateStore.pillActive
                            opacity: 0.7
                        }

                        Rectangle {
                            visible: !entryItem.modelData.isSeparator
                            anchors.fill: parent
                            radius: 11
                            color: entryMouse.containsMouse && entryItem.modelData.enabled ? StateStore.pillActive : "transparent"
                            Behavior on color { ColorAnimation { duration: 110 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                spacing: 8

                                Image {
                                    visible: entryItem.modelData.icon !== ""
                                    source: entryItem.modelData.icon
                                    Layout.preferredWidth: 15
                                    Layout.preferredHeight: 15
                                    smooth: true
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: entryItem.modelData.text.replace(/&/g, "")
                                    color: !entryItem.modelData.enabled ? "#71717a" : (entryMouse.containsMouse ? StateStore.fgPillActive : "#f4f4f5")
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    font.bold: entryMouse.containsMouse
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: entryItem.modelData.hasChildren
                                    text: "\uf054"
                                    color: StateStore.accent
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: entryItem.modelData.enabled
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (entryItem.modelData.hasChildren) {
                                        trayPill.activeMenuHandle = entryItem.modelData
                                        menuSwitchAnim.restart()
                                    } else {
                                        entryItem.modelData.triggered()
                                        trayPill.closeTrayMenu()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Row {
        id: trayRow
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: iconBox
                required property var modelData
                width: 26; height: 26; radius: 13
                color: itemMouse.containsMouse ? StateStore.pillActive : "transparent"
                scale: itemMouse.pressed ? 0.88 : (itemMouse.containsMouse ? 1.08 : 1.0)
                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

                Image {
                    id: trayIconImg
                    anchors.centerIn: parent
                    width: 17; height: 17
                    source: iconBox.modelData.icon
                    smooth: true
                    visible: true
                }

                MultiEffect {
                    anchors.fill: trayIconImg
                    source: trayIconImg
                    visible: colorization > 0.01
                    colorization: StateStore.themedIcons ? 0.85 : 0.0
                    Behavior on colorization { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    colorizationColor: StateStore.accent
                    brightness: 0.15
                }

                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onEntered: {
                        if (trayPill.menuOpen && (iconBox.modelData.hasMenu || iconBox.modelData.onlyMenu)) {
                            const pt = iconBox.mapToItem(trayPill.parentWindow.contentItem, 0, 0)
                            trayPill.showMenuFor(iconBox.modelData.menu, pt.x - 65)
                        }
                    }

                    onClicked: mouse => {
                        const pt = iconBox.mapToItem(trayPill.parentWindow.contentItem, 0, 0)
                        if (mouse.button === Qt.LeftButton) {
                            if (iconBox.modelData.onlyMenu) {
                                if (trayPill.menuOpen && trayPill.activeMenuHandle === iconBox.modelData.menu) trayPill.closeTrayMenu()
                                else trayPill.showMenuFor(iconBox.modelData.menu, pt.x - 65)
                            } else {
                                iconBox.modelData.activate()
                            }
                        } else if (mouse.button === Qt.RightButton) {
                            if (iconBox.modelData.hasMenu) {
                                if (trayPill.menuOpen && trayPill.activeMenuHandle === iconBox.modelData.menu) trayPill.closeTrayMenu()
                                else trayPill.showMenuFor(iconBox.modelData.menu, pt.x - 65)
                            } else {
                                iconBox.modelData.secondaryActivate()
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            iconBox.modelData.secondaryActivate()
                        }
                    }

                    onWheel: wheel => {
                        iconBox.modelData.scroll(wheel.angleDelta.y, false)
                    }
                }
            }
        }
    }
}
