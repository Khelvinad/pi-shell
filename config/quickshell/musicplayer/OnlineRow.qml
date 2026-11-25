import QtQuick
import QtQuick.Window

Item {
    id: orow
    property var mp: null
    property var it: ({})
    property bool first: false
    property bool last: false
    height: mp.px(74)
    readonly property var st: { var _d = mp.dl; return _d[it.id] || ({}); }
    readonly property bool running: st.state === "run"
    readonly property bool done: st.state === "done"
    readonly property bool failed: st.state === "err"
    Spring { mp: orow.mp; id: orHovS; token: "effectsFast"; target: orHov.hovered ? 1 : 0 }
    Rectangle {
        id: orBg
        x: mp.px(2)
        width: parent.width - mp.px(4)
        height: parent.height - mp.px(2)
        topLeftRadius: mp.rc(orow.first ? mp.px(24) : mp.px(4)); topRightRadius: mp.rc(orow.first ? mp.px(24) : mp.px(4))
        bottomLeftRadius: mp.rc(orow.last ? mp.px(24) : mp.px(4)); bottomRightRadius: mp.rc(orow.last ? mp.px(24) : mp.px(4))
        color: orow.done ? mp.mixc(mp.m3Low, mp.cPrimary, 0.1) : mp.m3Low
        Rectangle {
            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius; bottomRightRadius: parent.bottomRightRadius
            color: mp.cOnSurface
            opacity: 0.08 * Math.max(0, orHovS.value)
        }
    }
    Cover {
        id: orArt
        mp: orow.mp
        x: mp.px(14)
        anchors.verticalCenter: orBg.verticalCenter
        width: mp.px(48); height: width; r: mp.px(12)
        url: orow.it.cover || ""
    }
    Column {
        anchors.left: orArt.right; anchors.leftMargin: mp.px(14)
        anchors.right: orDur.left; anchors.rightMargin: mp.px(8)
        anchors.verticalCenter: orBg.verticalCenter
        T { mp: orow.mp; width: parent.width; role: "bodyLarge"; text: orow.it.title || "" }
        T {
            mp: orow.mp
            width: parent.width
            role: "bodyMedium"
            color: orow.failed ? mp.cError : (orow.running ? mp.cPrimary : mp.cOnSurfVar)
            text: orow.failed ? orow.st.err : (orow.running ? (orow.st.line || "") : mp.artistsText(orow.it) + (orow.it.album ? "  ·  " + orow.it.album : "") + (orow.it.year ? "  ·  " + orow.it.year : ""))
        }
    }
    T {
        id: orDur
        mp: orow.mp
        anchors.right: orBtn.left; anchors.rightMargin: mp.px(12)
        anchors.verticalCenter: orBg.verticalCenter
        role: "labelLarge"
        text: orow.it.dur ? mp.fmtTime(orow.it.dur) : ""
        color: mp.cOnSurfVar
    }
    MorphLoader {
        mp: orow.mp
        anchors.centerIn: orBtn
        size: mp.px(48)
        visible: orow.running
        fillColor: mp.ga(mp.cPrimary, 0.35)
    }
    IconBtn {
        id: orBtn
        mp: orow.mp
        anchors.right: parent.right; anchors.rightMargin: mp.px(16)
        anchors.verticalCenter: orBg.verticalCenter
        variant: orow.done || orow.running ? "standard" : "tonal"
        implicitWidth: mp.px(48); implicitHeight: mp.px(48); gsize: mp.px(24)
        glyph: orow.running ? "close" : orow.done ? (orow.st.path ? "play_arrow" : "check") : orow.failed ? "refresh" : "download"
        active: orow.done
        tip: orow.running ? mp.tx("Cancelar", "Cancel") : orow.done ? (orow.st.path ? mp.tx("Reproducir", "Play") : mp.tx("En tu biblioteca", "In your library")) : orow.failed ? mp.tx("Reintentar", "Retry") : mp.tx("Descargar", "Download")
        onClicked: {
            if (orow.running) mp.onlineCancel(orow.it);
            else if (orow.done) { if (orow.st.path) mp.playPaths([orow.st.path], 0, orow.it.title); }
            else mp.onlineDownload(orow.it);
        }
    }
    HoverHandler { id: orHov }
    TapHandler { acceptedButtons: Qt.LeftButton; onDoubleTapped: if (!orow.running && !orow.done) mp.onlineDownload(orow.it) }
}
