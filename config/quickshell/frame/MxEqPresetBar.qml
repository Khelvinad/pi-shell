import QtQuick
import ".."
import "../ui"

// Compact ‹ preset › selector: arrows / wheel step and apply, the pill opens the full picker
Item {
    id: bar
    property var presets: []
    property string current: ""
    property bool open: false
    signal pick(string name)
    signal toggle()
    height: 36
    readonly property int idx: presets.indexOf(current)
    function stepBy(d) {
        if (!presets.length) return;
        var i = idx < 0 ? (d > 0 ? 0 : presets.length - 1) : (idx + d + presets.length) % presets.length;
        bar.pick(presets[i]);
        pillPop.snap(0.9); pillPop.target = 1;
        nudge.snap(d * 10); nudge.target = 0;
    }

    CxIconBtn { id: prevBtn; size: 36; icon: "chevron_left"; onClicked: bar.stepBy(-1) }
    Rectangle {
        id: pill
        x: prevBtn.width + 6
        width: nextBtn.x - x - 6
        height: 36
        Spring { id: pillPop; token: "spatialFast"; target: 1 }
        Spring { id: pillR; token: "spatialFast"; target: bar.open ? m3.cCtl(12) : 18 }
        Spring { id: nudge; token: "spatialFast"; target: 0 }
        radius: pillR.value
        scale: pillPop.value * (pillMa.pressed ? 0.96 : 1)
        color: bar.open ? m3.primary : m3.secondaryContainer
        Behavior on color { M3ColorAnim { ms: m3.durFast } }
        readonly property color ink: bar.open ? m3.inkPrimary : m3.inkSecondaryContainer
        StateLayer { anchors.fill: parent; radius: parent.radius; color: pill.ink; hovered: pillMa.containsMouse; pressed: pillMa.pressed }
        Row {
            anchors.centerIn: parent
            spacing: 4
            transform: Translate { x: nudge.value }
            EIcon { anchors.verticalCenter: parent.verticalCenter; name: "equalizer"; size: 17; color: pill.ink }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, pill.width - 50)
                text: bar.current !== "" ? bar.current : tr("mx_custom")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                color: pill.ink
                elide: Text.ElideRight
            }
            EIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "expand_more"; size: 18; color: pill.ink
                Spring { id: caretS; token: "spatialFast"; target: bar.open ? 180 : 0 }
                rotation: caretS.value
            }
        }
        MouseArea { id: pillMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.toggle() }
    }
    CxIconBtn { id: nextBtn; x: bar.width - width; size: 36; icon: "chevron_right"; onClicked: bar.stepBy(1) }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        property real acc: 0
        property double last: 0
        onWheel: (w) => {
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var t = Date.now();
            if (Math.abs(acc) >= 120 && t - last > 140) { bar.stepBy(acc < 0 ? 1 : -1); last = t; acc = 0; }
        }
    }
}
