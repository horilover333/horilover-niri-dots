import QtQuick
import QtQuick.Effects

Item {
    id: perfRoot

    component DualGauge: Item {
        id: g
        property int size: 146
        property string centerTop: "41°C"
        property string centerSub: StateStore.tr("Темп. CPU", "CPU Temp")
        property string sideTop: "3%"
        property string sideSub: StateStore.tr("Нагрузка", "Load")
        property real mainRatio: 0.45
        property real sideRatio: 0.15

        width: size + 26
        height: size + 10

        onMainRatioChanged: dial.requestPaint()
        onSideRatioChanged: dial.requestPaint()

        Canvas {
                    readonly property color liveThemeAcc: StateStore.accent
                    onLiveThemeAccChanged: requestPaint()
            id: dial
            width: g.size; height: g.size
            anchors.centerIn: parent
            Component.onCompleted: requestPaint()

            onPaint: {
                let ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                let cx = width / 2
                let cy = height / 2
                let r = (width / 2) - 10
                ctx.lineCap = "round"

                let a1 = 130 * Math.PI / 180
                let a2 = 385 * Math.PI / 180
                ctx.lineWidth = 7
                ctx.strokeStyle = "#3a3234"
                ctx.beginPath(); ctx.arc(cx, cy, r, a1, a2, false); ctx.stroke()

                let fillEnd = a1 + (a2 - a1) * Math.max(0.04, Math.min(1, g.mainRatio))
                ctx.strokeStyle = StateStore.accent
                ctx.beginPath(); ctx.arc(cx, cy, r, a1, fillEnd, false); ctx.stroke()

                let b1 = 52 * Math.PI / 180
                let b2 = 115 * Math.PI / 180
                ctx.strokeStyle = "#3a3234"
                ctx.beginPath(); ctx.arc(cx, cy, r, b1, b2, false); ctx.stroke()

                let sideEnd = b2 - (b2 - b1) * Math.max(0.08, Math.min(1, g.sideRatio))
                ctx.strokeStyle = "#c98a7e"
                ctx.beginPath(); ctx.arc(cx, cy, r, sideEnd, b2, false); ctx.stroke()
            }
        }
        Column {
            anchors.centerIn: dial; spacing: 2
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: g.centerTop; color: "#f4f4f5"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: g.size > 160 ? 24 : 19; font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: g.centerSub; color: "#a1a1aa"
                font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
            }
        }

        Rectangle {
            anchors.right: dial.right; anchors.bottom: dial.bottom
            anchors.rightMargin: -8; anchors.bottomMargin: 16
            width: sideCol.implicitWidth + 10; height: sideCol.implicitHeight + 6
            radius: 8; color: StateStore.surfaceCard

            Column {
                id: sideCol; anchors.centerIn: parent
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: g.sideTop; color: "#e4e4e7"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.bold: true }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: g.sideSub; color: "#a1a1aa"; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 9 }
            }
        }
    }

    Row {
        anchors.centerIn: parent; spacing: 14

        DualGauge {
            size: 142; anchors.verticalCenter: parent.verticalCenter
            centerTop: StateStore.gpuTemp + "°C"; centerSub: StateStore.tr("Темп. GPU", "GPU Temp")
            sideTop: StateStore.gpuPct + "%"; sideSub: StateStore.tr("Нагрузка", "Load")
            mainRatio: StateStore.gpuTemp / 95; sideRatio: StateStore.gpuPct / 100
        }

        DualGauge {
            size: 172; anchors.verticalCenter: parent.verticalCenter
            centerTop: StateStore.cpuTemp + "°C"; centerSub: StateStore.tr("Темп. CPU", "CPU Temp")
            sideTop: StateStore.cpuPct + "%"; sideSub: StateStore.tr("Нагрузка", "Load")
            mainRatio: StateStore.cpuTemp / 95; sideRatio: StateStore.cpuPct / 100
        }

        DualGauge {
            size: 142; anchors.verticalCenter: parent.verticalCenter
            centerTop: StateStore.memUsedGiB.toFixed(1) + StateStore.tr(" ГБ", " GB"); centerSub: StateStore.tr("Память", "Memory")
            sideTop: StateStore.diskUsedGiB + StateStore.tr(" ГБ", " GB"); sideSub: StateStore.tr("Диск", "Disk")
            mainRatio: StateStore.memUsedGiB / Math.max(1, StateStore.memTotalGiB)
            sideRatio: StateStore.diskPct / 100
        }
    }
}
