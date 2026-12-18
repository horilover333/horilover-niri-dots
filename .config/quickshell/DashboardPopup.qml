import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    screen: targetScreen
    id: popup
    signal openPowerMenu()
    required property var targetScreen
    property bool clockHovered: false
    property bool pinned: false
    readonly property bool isOpen: cardItem.apiOpen || pinned || clockHovered || popupHover.hovered || graceTimer.running

    onClockHoveredChanged: if (!clockHovered) graceTimer.restart()
    Timer { id: graceTimer; interval: 300 }

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: cardItem.apiOpen ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: cardItem.apiOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; left: true; right: true }
    margins.top: 44
    implicitHeight: 350
    visible: isOpen || revealViewport.height > 2
    color: "transparent"

    mask: Region { item: popup.isOpen ? revealViewport : emptyMask }
    Item { id: emptyMask; width: 0; height: 0 }
    Connections { target: StateStore; function onPowerOpenChanged() { if (StateStore.powerOpen) popup.isOpen = false } }


    // Окно-шторка: плавно раскрывается вниз ровно из-под капсулы часов
    Item {
        id: revealViewport
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: 610
        height: popup.isOpen ? 330 : 0
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: popup.isOpen ? 520 : 380
                easing.type: popup.isOpen ? Easing.OutQuart : Easing.InOutCubic
            }
        }

        DashboardCard {
        targetScreen: popup.targetScreen
            id: cardItem
                        anchors.horizontalCenter: parent.horizontalCenter
            y: popup.isOpen ? 6 : -140
            scale: popup.isOpen ? 1.0 : 0.92
            opacity: popup.isOpen ? 1.0 : 0.0
            transformOrigin: Item.Top

            Behavior on y {
                NumberAnimation {
                    duration: popup.isOpen ? 520 : 380
                    easing.type: popup.isOpen ? Easing.OutQuart : Easing.InOutCubic
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: popup.isOpen ? 540 : 360
                    easing.type: popup.isOpen ? Easing.OutBack : Easing.InOutCubic
                    easing.overshoot: 0.6
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: popup.isOpen ? 320 : 280
                    easing.type: Easing.InOutQuad
                }
            }

            HoverHandler {
                id: popupHover
                onHoveredChanged: if (!hovered) graceTimer.restart()
            }
        }
    }
}
