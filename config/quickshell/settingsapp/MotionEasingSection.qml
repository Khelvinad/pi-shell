import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"

ESection {
    id: sdEaseSec
    title: tr("sd_curves")
    subtitle: tr("sd_curves_d")
    headerTrailing: RowLayout {
        spacing: 8
        EText { role: "labelLarge"; text: tr("sd_slowmo"); color: m3.inkSurfaceVariant }
        ESwitch { checked: sdMotionPage.slow > 1; onToggled: (v) => sdMotionPage.slow = v ? 4 : 1 }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: width > 760 ? 3 : 2
        columnSpacing: 12
        rowSpacing: 12
        Repeater {
            model: [
                ["Emphasized", "emphasized", 500],
                ["Emphasized decelerate", "emphasizedDecelerate", 400],
                ["Emphasized accelerate", "emphasizedAccelerate", 200],
                ["Standard", "standardCurve", 300],
                ["Standard decelerate", "standardDecelerate", 250],
                ["Spring (bézier)", "springCurve", 420]
            ]
            delegate: Rectangle {
                id: sdEt
                required property var modelData
                readonly property var curve: m3[modelData[1]]
                readonly property int dur: Math.round(modelData[2] / m3.speed)
                Layout.fillWidth: true
                implicitHeight: 220
                radius: m3.corner(24)
                color: m3.glassy(m3.surfaceContainer, 0.6)
                property real tm: 0
                property real pr: 0
                ParallelAnimation {
                    id: sdEanim
                    NumberAnimation { target: sdEt; property: "tm"; from: 0; to: 1; duration: sdEt.dur * sdMotionPage.slow }
                    NumberAnimation { target: sdEt; property: "pr"; from: 0; to: 1; duration: sdEt.dur * sdMotionPage.slow; easing.type: Easing.BezierSpline; easing.bezierCurve: sdEt.curve }
                }
                ColumnLayout {
                    x: 16; y: 14; width: parent.width - 32
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        EText { text: sdEt.modelData[0]; role: "titleSmall"; emph: true; Layout.fillWidth: true; elide: Text.ElideRight }
                        EText { text: sdEt.dur + " ms"; role: "labelMedium"; color: m3.primary }
                    }
                    Canvas {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        readonly property var dep: [sdEt.tm, sdEt.pr, m3.primary, sdEt.curve]
                        onDepChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d"); ctx.reset()
                            const W = width, H = height, m = 10
                            const X = x => m + x * (W - 2 * m), Y = y => H - m - y * (H - 2 * m) / 1.15
                            ctx.strokeStyle = m3.css(m3.alpha(m3.inkSurfaceVariant, 0.25)); ctx.lineWidth = 1
                            ctx.strokeRect(m, Y(1), W - 2 * m, Y(0) - Y(1))
                            const c = sdEt.curve
                            ctx.strokeStyle = m3.css(m3.primary); ctx.lineWidth = 3; ctx.beginPath(); ctx.moveTo(X(0), Y(0))
                            for (let i = 0; i < c.length; i += 6)
                                ctx.bezierCurveTo(X(c[i]), Y(c[i + 1]), X(c[i + 2]), Y(c[i + 3]), X(c[i + 4]), Y(c[i + 5]))
                            ctx.stroke()
                            ctx.fillStyle = m3.css(m3.tertiary); ctx.beginPath(); ctx.arc(X(sdEt.tm), Y(sdEt.pr), 6, 0, 2 * Math.PI); ctx.fill()
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 24
                        radius: m3.corner(12)
                        color: m3.glassy(m3.surfaceContainerHighest, 0.6)
                        Rectangle { width: 24 + sdEt.pr * (parent.width - 24); height: 24; radius: m3.corner(12); color: m3.primary }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sdEanim.restart() }
            }
        }
    }
    EText { text: tr("sd_durations"); role: "titleMedium"; emph: true }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: [["short1", 50], ["short2", 100], ["short3", 150], ["short4", 200], ["medium1", 250], ["medium2", 300], ["medium3", 350], ["medium4", 400],
                ["long1", 450], ["long2", 500], ["long3", 550], ["long4", 600], ["extraLong1", 700], ["extraLong2", 800], ["extraLong3", 900], ["extraLong4", 1000]]
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: 106; height: 52; radius: m3.corner(14)
                color: m3.mix(m3.secondaryContainer, m3.primaryContainer, index / 15)
                Column {
                    anchors.centerIn: parent
                    EText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; role: "labelMedium"; color: m3.inkSecondaryContainer }
                    EText { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData[1] / m3.speed) + " ms"; role: "labelSmall"; color: m3.inkSecondaryContainer; opacity: 0.8 }
                }
            }
        }
    }
}
