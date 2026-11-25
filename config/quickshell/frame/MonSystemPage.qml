import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// System: OS, kernel, compositor, packages, uptime, processor, swap, network rates and ping
WxPage {
    id: sp
    property bool vert: false
    readonly property var sx: globalState.sysExtra || ({})
    function rate(kb) { return kb >= 1024 ? (kb / 1024).toFixed(1) + " MB/s" : Math.round(kb) + " KB/s"; }
    function v(s) { return s && s !== "" ? s : "—"; }
    readonly property var rows: [
        { icon: "", label: "OS",                 value: v(globalState.fetchOS) },
        { icon: "", label: tr("mon_kernel"),     value: v(globalState.fetchKernel) },
        { icon: "", label: tr("mon_wm"),         value: v(globalState.fetchWM) },
        { icon: "", label: tr("mon_packages"),   value: v(globalState.fetchPackages) },
        { icon: "", label: tr("mon_uptime"),     value: v(globalState.fetchUptime) },
        { icon: "", label: tr("mon_cpu_model"),  value: v(globalState.fetchCPU) },
        { icon: "", label: tr("mon_swap"),       value: sx.swapTotal > 0 ? (sx.swapUsed / 1024).toFixed(1) + " / " + (sx.swapTotal / 1024).toFixed(1) + " GB" : "—" },
        { icon: "", label: tr("mon_network"),    value: "↓ " + rate(globalState.netDownKBps) + "  ↑ " + rate(globalState.netUpKBps) },
        { icon: "", label: tr("gm_ping"),        value: globalState.gamingPingLost ? "—" : (globalState.gamingPingMs >= 0 ? Math.round(globalState.gamingPingMs) + " ms" : "—") },
        { icon: "", label: "Host",               value: globalState.fetchUser !== "" ? globalState.fetchUser : v(globalState.fetchHost) }
    ]

    GridLayout {
        anchors.fill: parent
        columns: 2
        rowSpacing: 6; columnSpacing: 8
        uniformCellWidths: true
        uniformCellHeights: true
        Repeater {
            model: sp.rows
            Rectangle {
                id: srow
                required property var modelData
                required property int index
                readonly property real e: sp.st(index * 0.45)
                Layout.fillWidth: true; Layout.fillHeight: true
                radius: m3.cWidget(16)
                color: m3.cardTile
                opacity: e
                transform: Translate { y: (1 - srow.e) * 14 }
                StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: srHover.hovered }
                HoverHandler { id: srHover }
                Rectangle {
                    id: srIcon
                    x: 8
                    width: Math.min(28, srow.height - 8); height: width; radius: width / 2
                    y: (srow.height - height) / 2
                    color: m3.alpha(m3.primary, 0.16)
                    EIcon { anchors.centerIn: parent; name: srow.modelData.icon; size: Math.round(parent.width * 0.6); color: m3.primary }
                }
                Column {
                    x: srIcon.x + srIcon.width + 8
                    width: srow.width - x - 8
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        width: Math.min(implicitWidth, parent.width)
                        text: srow.modelData.value
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkSurface
                        elide: Text.ElideRight; Marquee {}
                    }
                    Text {
                        width: Math.min(implicitWidth, parent.width)
                        text: srow.modelData.label
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                        color: m3.inkSurfaceVariant
                        elide: Text.ElideRight; Marquee {}
                    }
                }
            }
        }
    }
}
