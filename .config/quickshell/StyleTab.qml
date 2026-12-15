import Quickshell
import QtQuick
import QtQuick.Layouts

Item {
    required property var root
    anchors.fill: parent; anchors.margins: 22; clip: true
    MouseArea {
        anchors.fill: parent; acceptedButtons: Qt.NoButton
        onWheel: {
            var maxY = Math.max(0, styleCol.height - styleFlick.height + 16), dy = wheel.angleDelta.y, nextY = styleFlick.contentY - dy * 0.8
            if (nextY <= 0) { styleFlick.contentY = 0; styleFlick.overY = Math.min(65, styleFlick.overY + Math.abs(dy) * 0.4); overResetTimer.restart() }
            else if (nextY >= maxY) { styleFlick.contentY = maxY; styleFlick.overY = Math.max(-65, styleFlick.overY - Math.abs(dy) * 0.4); overResetTimer.restart() }
            else { styleFlick.contentY = nextY; styleFlick.overY = 0 }
        }
    }
    Flickable {
        id: styleFlick; anchors.fill: parent; contentWidth: width; contentHeight: styleCol.height + 16; interactive: false; property real overY: 0
        Behavior on contentY { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on overY { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Timer { id: overResetTimer; interval: 140; onTriggered: styleFlick.overY = 0 }
        ColumnLayout {
            id: styleCol; width: styleFlick.width; spacing: 10
            Text { text: root.tr("Обои и стиль", "Wallpaper & Style"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 24 }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 68; radius: 18; color: root.cCard
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    Text { text: root.tr("Стиль оформления", "Appearance Style"); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Repeater {
                            model: [{ id: "m3", name: "Material 3" }, { id: "glass", name: "Liquid Glass" }, { id: "stock", name: root.tr("Обычный", "Standard") }]
                            Rectangle {
                                required property var modelData; Layout.fillWidth: true; Layout.preferredHeight: 30; radius: 10
                                color: root.theme === modelData.id ? root.cPrim : root.cHover
                                Text { anchors.centerIn: parent; text: modelData.name; color: root.theme === modelData.id ? root.cOnPrim : root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.theme = modelData.id; Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/set_theme.sh", modelData.id]) } }
                            }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 204; radius: 18; color: root.cCard
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: root.tr("Палитра Pixel (Monet)", "Pixel Palette (Monet)") + "  •  " + String(root.accentCol).toUpperCase(); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            Layout.preferredWidth: autoWallTxt.implicitWidth + 24; Layout.preferredHeight: 24; radius: 11; color: root.cHover
                            Text { id: autoWallTxt; anchors.centerIn: parent; text: root.tr(" Под обои", " Auto Wallpaper"); color: root.cPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 11 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/set_theme.sh", "auto"]) }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 16
                        Canvas {
                            id: colorWheel; width: 110; height: 110; property real selHue: 0.72; property real selSat: 0.55
                            onPaint: { var ctx = getContext("2d"), cx = width/2, cy = height/2, r = width/2 - 2; for (var a = 0; a < 360; a++) { var g = ctx.createRadialGradient(cx,cy,0,cx,cy,r); g.addColorStop(0,"hsl("+a+",15%,96%)"); g.addColorStop(1,"hsl("+a+",85%,72%)"); ctx.beginPath(); ctx.moveTo(cx,cy); ctx.arc(cx,cy,r,(a-1)*Math.PI/180,(a+1)*Math.PI/180); ctx.closePath(); ctx.fillStyle = g; ctx.fill() } }
                            Rectangle { width: 14; height: 14; radius: 7; color: root.accentCol; border.width: 2; border.color: "#ffffff"; x: (colorWheel.width/2)+Math.cos(colorWheel.selHue*2*Math.PI)*(colorWheel.selSat*(colorWheel.width/2-6))-7; y: (colorWheel.height/2)+Math.sin(colorWheel.selHue*2*Math.PI)*(colorWheel.selSat*(colorWheel.height/2-6))-7 }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                function pick(mx, my, ap) { var cx=width/2, cy=height/2, mr=width/2-4, dx=mx-cx, dy=my-cy, d=Math.min(mr,Math.sqrt(dx*dx+dy*dy)), a=Math.atan2(dy,dx); if(a<0)a+=2*Math.PI; colorWheel.selHue=a/(2*Math.PI); colorWheel.selSat=d/mr; var c=Qt.hsla(colorWheel.selHue,0.25+colorWheel.selSat*0.65,0.94-colorWheel.selSat*0.22,1.0); var h="#"+("0"+Math.round(c.r*255).toString(16)).slice(-2)+("0"+Math.round(c.g*255).toString(16)).slice(-2)+("0"+Math.round(c.b*255).toString(16)).slice(-2); root.accentCol=h; if(ap)Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/set_theme.sh",h]) }
                                onPressed: (m) => pick(m.x, m.y, false); onPositionChanged: (m) => { if (pressed) pick(m.x, m.y, false) }; onReleased: (m) => pick(m.x, m.y, true)
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 10
                            Grid {
                                Layout.fillWidth: true; columns: 5; spacing: 10
                                Repeater {
                                    model: root.savedColors
                                    Rectangle {
                                        required property string modelData; width: 28; height: 28; radius: 14; color: modelData
                                        border.color: "#ffffff"; border.width: String(root.accentCol).toLowerCase() === String(modelData).toLowerCase() ? 2 : 0
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.accentCol = modelData; Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/set_theme.sh", modelData]) } }
                                    }
                                }
                                Rectangle {
                                    width: 28; height: 28; radius: 14; color: root.cHover; border.color: root.cPrim; border.width: 1
                                    Text { anchors.centerIn: parent; text: "+"; color: root.cText; font.pixelSize: 16; font.bold: true }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: { var h = String(root.accentCol).toLowerCase(), l = [h]; for (var i=0; i<root.savedColors.length; i++) { var c = String(root.savedColors[i]).toLowerCase(); if (c !== h && c.startsWith("#") && l.length < 9) l.push(c) } root.savedColors = l; Quickshell.execDetached(["sh", "-c", "printf '%s\n' " + l.join(" ") + " > ' + Quickshell.env("HOME") + '/.config/quickshell/custom_colors"]); Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/set_theme.sh", h]) }
                                    }
                                }
                            }
                            Rectangle {
                                Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 10; color: root.cPrim
                                Text { id: saveThemeTxt; anchors.centerIn: parent; text: root.tr("  Сохранить тему", "  Save Theme"); color: root.cOnPrim; font.family: "FiraCode Nerd Font"; font.pixelSize: 12; font.bold: true }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { var hex = String(root.accentCol).toLowerCase(); Quickshell.execDetached(["sh", "-c", "printf %s " + hex + " > ' + Quickshell.env("HOME") + '/.config/quickshell/current_color && ' + Quickshell.env("HOME") + '/.config/quickshell/set_theme.sh " + hex + " && ' + Quickshell.env("HOME") + '/.config/quickshell/update_lock.sh"]); saveThemeTxt.text = root.tr("  Сохранено!", "  Saved!") } }
                            }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 126; radius: 18; color: root.cCard
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    Text { text: root.tr("Обои из ~/Pictures/wallpapers", "Wallpapers from ~/Pictures/wallpapers"); color: root.cPrim; font.family: "One Sans"; font.weight: 350; font.pixelSize: 13 }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; orientation: ListView.Horizontal; spacing: 10; clip: true; model: root.wallpapers
                        delegate: Rectangle {
                            required property var modelData; width: 136; height: 80; radius: 12; color: root.cSide; clip: true; border.color: wHover.containsMouse ? root.cPrim : root.cOut; border.width: 2
                            Image { anchors.fill: parent; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop }
                            MouseArea { id: wHover; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sh", "-c", "awww img '" + modelData + "' --transition-type grow --transition-duration 1 && cp '" + modelData + "' ~/.cache/last_wallpaper 2>/dev/null || swww img '" + modelData + "' --transition-type grow"]) }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 52; radius: 16; color: root.cCard
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    Text { text: root.tr("Скругление окон", "Window Rounding"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14 }
                    Item { Layout.fillWidth: true }
                    Row {
                        spacing: 6
                        Repeater {
                            model: [0, 12, 18, 24]
                            Rectangle {
                                width: 34; height: 28; radius: 9; color: root.corner === modelData ? root.cPrim : root.cHover
                                Text { anchors.centerIn: parent; text: modelData; color: root.corner === modelData ? root.cOnPrim : root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.corner = modelData; Quickshell.execDetached(["sed", "-i", "s/geometry-corner-radius [0-9]*/geometry-corner-radius " + modelData + "/g", Quickshell.env("HOME") + "/.config/niri/config.kdl"]) } }
                            }
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 52; radius: 16; color: root.cCard
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                    Text { text: root.tr("Отступы (Gaps)", "Window Gaps"); color: root.cText; font.family: "One Sans"; font.weight: 350; font.pixelSize: 14 }
                    Item { Layout.fillWidth: true }
                    Row {
                        spacing: 6
                        Repeater {
                            model: [0, 6, 10, 16]
                            Rectangle {
                                width: 34; height: 28; radius: 9; color: root.gaps === modelData ? root.cPrim : root.cHover
                                Text { anchors.centerIn: parent; text: modelData; color: root.gaps === modelData ? root.cOnPrim : root.cText; font.family: "FiraCode Nerd Font"; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.gaps = modelData; Quickshell.execDetached(["sed", "-i", "s/gaps [0-9]*/gaps " + modelData + "/g", Quickshell.env("HOME") + "/.config/niri/config.kdl"]) } }
                            }
                        }
                    }
                }
            }
        }
    }
    Canvas {
        id: topGlow; anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right; height: 44; z: 10
        property real stretch: Math.max(0, Math.min(1, styleFlick.overY / 65)); onStretchChanged: requestPaint()
        Behavior on stretch { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        onPaint: { var ctx = getContext("2d"); ctx.clearRect(0,0,width,height); if (stretch <= 0.01) return; var h = 14 + stretch * 28, g = ctx.createRadialGradient(width/2,-h*0.4,4,width/2,-h*0.4,width*0.55); g.addColorStop(0,Qt.rgba(1,1,1,0.28*stretch)); g.addColorStop(1,Qt.rgba(1,1,1,0)); ctx.beginPath(); ctx.ellipse(width*0.08,-h,width*0.84,h*2); ctx.fillStyle=g; ctx.fill() }
    }
    Canvas {
        id: botGlow; anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right; height: 44; z: 10
        property real stretch: Math.max(0, Math.min(1, -styleFlick.overY / 65)); onStretchChanged: requestPaint()
        Behavior on stretch { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        onPaint: { var ctx = getContext("2d"); ctx.clearRect(0,0,width,height); if (stretch <= 0.01) return; var h = 14 + stretch * 28, g = ctx.createRadialGradient(width/2,height+h*0.4,4,width/2,height+h*0.4,width*0.55); g.addColorStop(0,Qt.rgba(1,1,1,0.28*stretch)); g.addColorStop(1,Qt.rgba(1,1,1,0)); ctx.beginPath(); ctx.ellipse(width*0.08,height-h,width*0.84,h*2); ctx.fillStyle=g; ctx.fill() }
    }
}
