import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: fi
    // keep the last window: delegates released by a view (scroll jumps) lose Window.window before they die
    property var _lastWin: null
    readonly property var fm: { var w = Window.window; if (w) _lastWin = w; return w || _lastWin; }
    property var entry: null
    property real size: 48
    property bool thumb: true
    property bool tile: true
    readonly property string src: (!thumb || !entry) ? "" : (fm.isRemotePath(entry.p) ? "" : fm.isImage(entry) ? fm.fileUrl(entry.p) : fm.thumbFor(entry))
    readonly property color tint: fm.catColor(entry ? entry.c : "file")
    width: size
    height: size
    Rectangle {
        anchors.fill: parent
        visible: fi.tile
        radius: fm.rc(Math.round(fi.size * 0.27))
        color: fm.ga(fi.tint, fiImg.status === Image.Ready ? 0.07 : 0.15)
    }
    Glyph {
        anchors.centerIn: parent
        visible: fiImg.status !== Image.Ready
        text: fm.catIcon(fi.entry)
        size: Math.round(fi.size * (fi.tile ? 0.56 : 0.92))
        color: fi.tint
    }
    Image {
        id: fiImg
        anchors.fill: parent
        anchors.margins: fi.tile ? Math.max(2, fi.size * 0.05) : 0
        source: fi.src
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(Math.ceil(fi.size * 2), Math.ceil(fi.size * 2))
        visible: status === Image.Ready
    }
    Glyph {
        visible: !!fi.entry && fi.entry.l
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -2
        text: "link"
        size: Math.max(10, Math.round(fi.size * 0.3))
        color: fm.cOnSurface
        style: Text.Outline
        styleColor: fm.cSurface
    }
}
