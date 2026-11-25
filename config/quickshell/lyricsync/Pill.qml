import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: pl
    readonly property var ls: { for (var p = parent; p; p = p.parent) if (p.lsRef) return p.lsRef; return Window.window ? Window.window.lyricSync : null; }
    property string glyph: ""
    property string label: ""
    property string tip: ""
    property bool primary: false
    property bool danger: false
    property bool small: false
    signal clicked()
    height: small ? ls.px(28) : ls.px(32)
    width: plRow.width + (small ? ls.px(22) : ls.px(28))
    radius: ls.rc(height / 2)
    opacity: enabled ? 1 : 0.4
    readonly property color base: danger ? ls.cErr : ls.cPri
    color: primary ? (plHov.hovered ? Qt.lighter(base, 1.08) : base) : (plHov.hovered ? ls.ga(base, 0.22) : ls.ga(base, 0.12))
    Behavior on color { ColorAnimation { duration: ls.mp.themeSwitching ? 0 : 140 } }
    scale: plMa.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 110 } }
    Row {
        id: plRow
        anchors.centerIn: parent
        spacing: ls.px(5)
        Glyph {
            visible: pl.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pl.glyph
            size: pl.small ? ls.px(15) : ls.px(16)
            color: pl.primary ? (pl.danger ? Qt.darker(ls.cErr, 3) : ls.cOnPri) : pl.base
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pl.label
            font.family: ls.fB; font.pixelSize: pl.small ? ls.px(11.5) : ls.px(12.5); font.weight: Font.DemiBold
            color: pl.primary ? (pl.danger ? Qt.darker(ls.cErr, 3) : ls.cOnPri) : pl.base
        }
    }
    HoverHandler {
        id: plHov
        cursorShape: Qt.PointingHandCursor
        onHoveredChanged: { if (!ls.mp) return; if (hovered && pl.tip !== "") ls.mp.showTip(pl.tip, pl); else ls.mp.hideTip(pl); }
    }
    MouseArea { id: plMa; anchors.fill: parent; onClicked: { if (ls.mp) ls.mp.hideTip(pl); pl.clicked(); } }
}
