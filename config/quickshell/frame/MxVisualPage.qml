import QtQuick
import ".."
import "../ui"

// Visualizer: 18 cava bands as mirrored spring capsules, primary to tertiary; dotted line when paused
WxPage {
    id: vp
    property bool vert: false
    readonly property bool playing: globalState.mediaStatus === "Playing"
    readonly property int n: 18
    readonly property real gap: vert ? 5 : 4
    readonly property real barW: Math.max(3, (width - (n - 1) * gap) / n)

    Item {
        id: vis
        width: vp.width
        height: vp.height - caption.height - 8
        Repeater {
            model: vp.n
            Rectangle {
                id: bar
                required property int index
                readonly property real v: vp.playing ? Math.min(1, globalState.cavaBars[index] || 0) : 0
                Spring { id: bh; token: "spatialFast"; target: Math.max(bar.width, vis.height * 0.92 * bar.v * vp.st(Math.floor(bar.index / 3))) }
                width: vp.barW
                x: index * (vp.barW + vp.gap)
                height: bh.value
                y: (vis.height - height) / 2
                radius: width / 2
                color: Qt.tint(m3.primary, Qt.rgba(m3.tertiary.r, m3.tertiary.g, m3.tertiary.b, index / (vp.n - 1)))
                opacity: vp.playing ? 1 : 0.5
                Behavior on opacity { M3NumberAnim {} }
            }
        }
    }
    Text {
        id: caption
        anchors.bottom: parent.bottom
        width: vp.width
        horizontalAlignment: Text.AlignHCenter
        text: vp.playing ? (globalState.mediaArtist !== "" ? globalState.mediaArtist : globalState.mediaTitle) : tr("mx_paused")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
        color: m3.inkSurfaceVariant
        elide: Text.ElideRight
    }
}
