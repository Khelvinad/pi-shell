import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Details: sun path card + a compact list (pressure, visibility, cloud cover, precipitation, moon)
WxPage {
    id: dtp
    property bool vert: false
    readonly property var ex: globalState.weatherExtra || ({})
    function val(v, unit) { return (v === undefined || v === "") ? "—" : v + unit; }
    function moonText(v) {
        if (!v) return "—";
        var k = "wb_moon_" + v.toLowerCase().replace(/ /g, "_");
        var t = tr(k);
        return t === k ? v : t;
    }
    readonly property var rows: [
        { icon: "", label: tr("wb_pressure"), value: val(ex.pressure, " hPa") },
        { icon: "", label: tr("wb_vis"),      value: val(ex.vis, " km") },
        { icon: "", label: tr("wb_cloud"),    value: val(ex.cloud, "%") },
        { icon: "", label: tr("wb_precip"),   value: val(ex.precip, " mm") },
        { icon: "", label: tr("wb_moon"),     value: moonText(ex.moon) }
    ]

    WxSunArc {
        id: sun
        width: dtp.vert ? dtp.width : Math.round(dtp.width * 0.52)
        height: dtp.vert ? 150 : dtp.height
        enter: dtp.st(0)
        opacity: dtp.st(0)
        scale: 0.92 + 0.08 * dtp.st(0)
    }
    GridLayout {
        x: dtp.vert ? 0 : sun.width + 10
        y: dtp.vert ? sun.height + 10 : 0
        width: dtp.width - x
        height: dtp.height - y
        columns: dtp.vert ? 2 : 1
        rowSpacing: 6; columnSpacing: 8
        uniformCellHeights: true
        Repeater {
            model: dtp.rows
            Rectangle {
                id: dRow
                required property var modelData
                required property int index
                readonly property real e: dtp.st(1 + index * 0.7)
                Layout.fillWidth: true; Layout.fillHeight: true
                radius: m3.cWidget(16)
                color: m3.cardTile
                opacity: e
                transform: Translate { x: (1 - dRow.e) * 22 }
                StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: dHover.hovered }
                HoverHandler { id: dHover }
                Rectangle {
                    id: dIcon
                    x: 8
                    width: Math.min(28, dRow.height - 8); height: width; radius: width / 2
                    y: (dRow.height - height) / 2
                    color: m3.alpha(m3.primary, 0.16)
                    EIcon { anchors.centerIn: parent; name: dRow.modelData.icon; size: Math.round(parent.width * 0.6); color: m3.primary }
                }
                Column {
                    x: dIcon.x + dIcon.width + 10
                    width: dRow.width - x - 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Text {
                        width: Math.min(implicitWidth, parent.width)
                        text: dRow.modelData.value
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkSurface
                        elide: Text.ElideRight; Marquee {}
                    }
                    Text {
                        width: Math.min(implicitWidth, parent.width)
                        text: dRow.modelData.label
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                        color: m3.inkSurfaceVariant
                        elide: Text.ElideRight; Marquee {}
                    }
                }
            }
        }
    }
}
