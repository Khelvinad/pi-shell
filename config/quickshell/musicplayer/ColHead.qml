import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: ch
    property var mp: null
    property string label: ""
    property string key: ""
    property bool alignRight: false
    readonly property bool sortable: mp.view === "songs"
    readonly property bool on: sortable && mp.sortKey === key
    height: parent ? parent.height : 0
    Row {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: ch.alignRight ? parent.right : undefined
        anchors.rightMargin: ch.alignRight ? mp.px(8) : 0
        spacing: 2
        T {
            mp: ch.mp
            role: "labelMedium"
            emph: ch.on
            text: ch.label
            color: ch.on ? mp.cPrimary : (chHov.hovered && ch.sortable ? mp.cOnSurface : mp.cOnSurfVar)
        }
        Glyph { visible: ch.on; text: mp.sortAsc ? "arrow_upward" : "arrow_downward"; size: mp.px(14); color: mp.cPrimary }
    }
    HoverHandler { id: chHov; enabled: ch.sortable; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        enabled: ch.sortable
        onTapped: { if (mp.sortKey === ch.key) mp.sortAsc = !mp.sortAsc; else { mp.sortKey = ch.key; mp.sortAsc = true; } }
    }
}
