import QtQuick
import ".."
import "../ui"

// Top 6 processes by CPU or memory, grouped by name, bars relative to the busiest
WxPage {
    id: pp
    property bool vert: false
    property string mode: "cpu"
    readonly property var sx: globalState.sysExtra || ({})
    readonly property var list: (mode === "cpu" ? sx.procsCpu : sx.procsMem) || []
    readonly property real topV: list.length ? Math.max(0.1, list[0].v) : 1
    readonly property real ramTotalMb: sx.memTotal > 0 ? sx.memTotal : 1
    function fmt(v) {
        if (mode === "cpu") return (v < 10 ? v.toFixed(1) : Math.round(v)) + "%";
        return v >= 1024 ? (v / 1024).toFixed(1) + " GB" : Math.round(v) + " MB";
    }

    Row {
        id: toggle
        spacing: 2
        opacity: pp.st(0)
        Repeater {
            model: [ { key: "cpu", icon: "", label: "CPU" }, { key: "mem", icon: "", label: tr("mon_memory") } ]
            Rectangle {
                id: seg
                required property var modelData
                required property int index
                readonly property bool sel: pp.mode === modelData.key
                height: 32
                width: segRow.implicitWidth + 28
                readonly property real outer: height / 2
                Spring { id: segIn; token: "spatialFast"; target: seg.sel ? seg.outer : m3.cCtl(6) }
                topLeftRadius: index === 0 ? outer : segIn.value
                bottomLeftRadius: index === 0 ? outer : segIn.value
                topRightRadius: index === 1 ? outer : segIn.value
                bottomRightRadius: index === 1 ? outer : segIn.value
                color: sel ? m3.primary : m3.cardTileHi
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
                StateLayer {
                    anchors.fill: parent
                    topLeftRadius: parent.topLeftRadius; bottomLeftRadius: parent.bottomLeftRadius
                    topRightRadius: parent.topRightRadius; bottomRightRadius: parent.bottomRightRadius
                    color: seg.sel ? m3.inkPrimary : m3.inkSurface
                    hovered: segMa.containsMouse; pressed: segMa.pressed
                }
                Row {
                    id: segRow
                    anchors.centerIn: parent
                    spacing: 6
                    EIcon { anchors.verticalCenter: parent.verticalCenter; name: seg.sel ? "" : seg.modelData.icon; size: 16; color: seg.sel ? m3.inkPrimary : m3.inkSurfaceVariant }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: seg.modelData.label
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: seg.sel ? m3.inkPrimary : m3.inkSurface
                    }
                }
                MouseArea {
                    id: segMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (pp.mode !== seg.modelData.key) { pp.mode = seg.modelData.key; pp.replay(); }
                    onWheel: (w) => w.accepted = false
                }
            }
        }
    }
    Text {
        anchors.right: parent.right
        y: (toggle.height - height) / 2
        opacity: pp.st(0)
        visible: pp.mode === "mem" && pp.sx.memTotal > 0
        text: Math.round(globalState.ramUsedMb / 1024 * 10) / 10 + " / " + (pp.ramTotalMb / 1024).toFixed(1) + " GB"
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
        color: m3.inkSurfaceVariant
    }

    Item {
        id: rows
        y: toggle.height + 10
        width: parent.width
        height: parent.height - y
        readonly property real rowH: (height - 5 * 5) / 6
        Text {
            visible: pp.list.length === 0
            anchors.centerIn: parent
            text: tr("mon_collecting")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
            color: m3.inkSurfaceVariant
        }
        Repeater {
            model: pp.list
            Rectangle {
                id: prow
                required property var modelData
                required property int index
                readonly property real e: pp.st(1 + index * 0.6)
                y: index * (rows.rowH + 5)
                width: rows.width
                height: rows.rowH
                radius: Math.min(height / 2, m3.cWidget(14))
                color: index === 0 ? m3.secondaryContainer : m3.cardTile
                opacity: e
                transform: Translate { x: (1 - prow.e) * 30 }
                readonly property color ink: index === 0 ? m3.inkSecondaryContainer : m3.inkSurface
                Rectangle {
                    readonly property real f: Math.max(0, Math.min(1, prow.modelData.v / pp.topV))
                    width: Math.max(prow.height, prow.width * f * prow.e)
                    Behavior on width { M3SpringAnim { token: "spatialDefault" } }
                    height: parent.height
                    radius: parent.radius
                    color: m3.alpha(index === 0 ? m3.primary : m3.primary, index === 0 ? 0.28 : 0.16)
                }
                Text {
                    id: rank
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: index + 1
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                    color: m3.primary
                }
                Text {
                    x: rank.x + 20
                    width: Math.min(implicitWidth, pval.x - x - 8)
                    anchors.verticalCenter: parent.verticalCenter
                    text: prow.modelData.name
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: index === 0 ? Font.Bold : Font.Medium
                    color: prow.ink
                    elide: Text.ElideRight; Marquee {}
                }
                Text {
                    id: pval
                    x: prow.width - width - 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: pp.fmt(prow.modelData.v)
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                    color: prow.ink
                }
            }
        }
    }
}
