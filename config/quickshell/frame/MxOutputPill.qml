import QtQuick
import ".."
import "../ui"
import "MxOutputLogic.js" as Out

// Current output device under the volume slider; opens the device picker
Rectangle {
    id: pill
    property bool open: false
    signal toggle()
    readonly property var cur: Out.current(globalState.audioOutputs, globalState.audioDefaultSink)
    height: 36
    Spring { id: pillR; token: "spatialFast"; target: pill.open ? m3.cCtl(12) : 18 }
    Spring { id: pillP; token: "spatialFast"; target: pillMa.pressed ? 0.97 : 1 }
    radius: pillR.value
    scale: pillP.value
    color: open ? m3.primary : m3.cardTileHi
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    readonly property color ink: open ? m3.inkPrimary : m3.inkSurface
    StateLayer { anchors.fill: parent; radius: parent.radius; color: pill.ink; hovered: pillMa.containsMouse; pressed: pillMa.pressed }
    EIcon {
        id: lead
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        name: pill.cur ? Out.icon(pill.cur.kind) : "speaker"
        size: 18
        color: pill.open ? m3.inkPrimary : m3.primary
    }
    Text {
        x: lead.x + lead.width + 8
        width: caret.x - x - 8
        anchors.verticalCenter: parent.verticalCenter
        text: pill.cur ? pill.cur.title : tr("mx_no_output")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
        color: pill.ink
        elide: Text.ElideRight
    }
    EIcon {
        id: caret
        x: pill.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        name: "expand_more"; size: 18; color: pill.ink
        Spring { id: caretS; token: "spatialFast"; target: pill.open ? 180 : 0 }
        rotation: caretS.value
    }
    MouseArea { id: pillMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.toggle() }
}
