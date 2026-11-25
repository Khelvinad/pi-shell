import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Event time chip: empty = all day; wheel / click / right click change hours and minutes, × clears
Rectangle {
    id: tc
    property string value: ""
    height: 36
    width: inner.implicitWidth + 22
    radius: m3.cCtl(12)
    color: value !== "" ? m3.secondaryContainer : "transparent"
    border.width: value !== "" ? 0 : 1
    border.color: m3.outlineVariant
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    readonly property color ink: value !== "" ? m3.inkSecondaryContainer : m3.inkSurfaceVariant
    readonly property int mins: Cx.minutesOf(value)
    readonly property bool h24: globalState.clockFormat24h

    function nudge(d) { value = Cx.hhmm(mins + d); }

    StateLayer { anchors.fill: parent; radius: parent.radius; color: tc.ink; hovered: emptyMa.containsMouse; visible: tc.value === "" }
    Row {
        id: inner
        anchors.centerIn: parent
        spacing: 4
        EIcon { anchors.verticalCenter: parent.verticalCenter; name: "schedule"; size: 17; color: tc.ink }
        Text {
            visible: tc.value === ""
            anchors.verticalCenter: parent.verticalCenter
            text: tr("cx_all_day")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: tc.ink
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: tc.value !== "" ? [0, 1] : []
                Rectangle {
                    id: part
                    required property int index
                    width: partText.implicitWidth + 6; height: 26
                    radius: 8
                    color: partMa.containsMouse ? m3.alpha(tc.ink, 0.14) : "transparent"
                    Text {
                        id: partText
                        anchors.centerIn: parent
                        readonly property int h: Math.floor(tc.mins / 60)
                        text: part.index === 0
                              ? (tc.h24 ? (h < 10 ? "0" : "") + h : (h % 12 === 0 ? 12 : h % 12))
                              : ":" + tc.value.split(":")[1] + (tc.h24 ? "" : (h < 12 ? " AM" : " PM"))
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        font.features: { "tnum": 1 }
                        color: tc.ink
                    }
                    MouseArea {
                        id: partMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.SizeVerCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        property real acc: 0
                        onClicked: (m) => tc.nudge((m.button === Qt.RightButton ? -1 : 1) * (part.index === 0 ? 60 : 5))
                        onWheel: (w) => {
                            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                            if (Math.abs(acc) >= 120) { tc.nudge((acc > 0 ? 1 : -1) * (part.index === 0 ? 60 : 5)); acc = 0; }
                        }
                    }
                }
            }
        }
        Rectangle {
            visible: tc.value !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22; radius: 11
            color: clrMa.containsMouse ? m3.alpha(tc.ink, 0.14) : "transparent"
            EIcon { anchors.centerIn: parent; name: "close"; size: 15; color: tc.ink }
            MouseArea { id: clrMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tc.value = "" }
        }
    }
    MouseArea {
        id: emptyMa
        anchors.fill: parent
        visible: tc.value === ""
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { var d = new Date(); tc.value = Cx.hhmm((d.getHours() + 1) * 60); }
        onWheel: (w) => w.accepted = false
    }
}
