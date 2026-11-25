import QtQuick
import "../appkit"

Rectangle {
    id: infoPanel
    required property var gal
    required property var viewer
    visible: gal.viewInfo
    anchors.right: parent.right
    anchors.top: viewer.viewTop.bottom
    anchors.bottom: parent.bottom
    anchors.bottomMargin: viewer.isVid && gal.viewChrome ? gal.px(84) : 0
    width: gal.px(300)
    color: gal.bgPop
    property var props: null
    property string forPath: ""
    function load() {
        if (!gal.viewItem || forPath === gal.viewItem.p) return;
        forPath = gal.viewItem.p;
        props = null;
        var p = forPath;
        gal.call("props", { path: p }, function (ok, d) { if (ok && infoPanel.forPath === p) infoPanel.props = d; });
    }
    onVisibleChanged: if (visible) load()
    Connections { target: gal; function onViewItemChanged() { if (infoPanel.visible) infoPanel.load(); } }
    Column {
        x: gal.px(18); y: gal.px(16)
        width: parent.width - gal.px(36)
        spacing: gal.px(14)
        Text { text: gal.tx("Información", "Details"); font.family: gal.fontA; font.pixelSize: gal.px(17); font.weight: Font.Bold; color: gal.cOnSurface }
        Repeater {
            model: {
                var it = gal.viewItem, p = infoPanel.props;
                if (!it) return [];
                var rows = [
                    { i: "description", k: gal.tx("Nombre", "Name"), v: it.n },
                    { i: "calendar_today", k: gal.tx("Fecha", "Date"), v: gal.fullDate(it.m) },
                    { i: "folder", k: gal.tx("Carpeta", "Folder"), v: it.tid ? (it.orig || "") : it.d },
                    { i: "save", k: gal.tx("Tamaño", "Size"), v: gal.fmtSize(it.s) }
                ];
                if (!viewer.isVid && viewer.viewImg.status === Image.Ready)
                    rows.push({ i: "aspect_ratio", k: gal.tx("Dimensiones", "Dimensions"), v: viewer.viewImg.implicitWidth + " × " + viewer.viewImg.implicitHeight });
                if (viewer.isVid && p && p.w) rows.push({ i: "aspect_ratio", k: gal.tx("Resolución", "Resolution"), v: p.w + " × " + p.h });
                if (viewer.isVid && p && p.dur) rows.push({ i: "schedule", k: gal.tx("Duración", "Duration"), v: gal.fmtDur(p.dur) });
                return rows;
            }
            delegate: Row {
                id: ir
                required property var modelData
                spacing: gal.px(12)
                width: parent.width
                Glyph { text: ir.modelData.i; size: gal.px(20); color: gal.cPrimary }
                Column {
                    width: parent.width - gal.px(32)
                    Text { text: ir.modelData.k; font.family: gal.fontB; font.pixelSize: gal.px(11); color: gal.cMuted }
                    Text { width: parent.width; text: ir.modelData.v; wrapMode: Text.WrapAnywhere; font.family: gal.fontB; font.pixelSize: gal.px(13); color: gal.cOnSurface }
                }
            }
        }
    }
}
