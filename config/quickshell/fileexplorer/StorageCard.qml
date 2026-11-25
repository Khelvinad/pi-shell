import QtQuick

DCard {
    id: storeCard
    required property var fm
    required property var details
    visible: !!details.pane && details.pane.total > 0
    title: fm.tx("Almacenamiento", "Storage")
    glyph: "hard_drive"
    readonly property real used: details.pane && details.pane.total > 0 ? 1 - details.pane.free / details.pane.total : 0
    Text {
        width: parent.width
        wrapMode: Text.Wrap
        text: details.pane ? fm.fmtSize(details.pane.free) + fm.tx(" libres de ", " free of ") + fm.fmtSize(details.pane.total)
                             + "  ·  " + Math.round(storeCard.used * 100) + fm.tx("% usado", "% used") : ""
        font.family: fm.fontB
        font.pixelSize: fm.px(11.5)
        color: fm.cOnSurfVar
    }
    Rectangle {
        width: parent.width
        height: 6
        radius: fm.rc(3)
        color: fm.trackCol
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, storeCard.used))
            height: parent.height
            radius: fm.rc(3)
            color: storeCard.used > 0.9 ? fm.cError : fm.cPrimary
        }
    }
}
