import QtQuick
import ".."
import "../ui"
import "../widgets"

// Lyrics: the shared LyricsScroller (synced lines grow + color, tap a line to seek).
WxPage {
    id: lp
    property bool vert: false
    LyricsScroller {
        anchors.fill: parent
        opacity: lp.st(0)
        fontSize: Math.round((lp.vert ? 14 : 13) * globalState.fontScale)
        activeScale: 1.22
        activeColor: m3.primary
        textColor: m3.inkSurface
        dimColor: m3.inkSurfaceVariant
    }
}
