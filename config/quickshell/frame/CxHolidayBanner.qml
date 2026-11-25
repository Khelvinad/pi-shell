import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Read-only country holiday tile above the day's events, styled by kind
Rectangle {
    id: hb
    property var h: ({ n: "", k: "public", note: "" })
    property real reveal: 1
    property bool compact: false
    readonly property bool pub: h.k === "public"
    readonly property color ink: pub ? m3.inkTertiaryContainer : m3.inkSurface
    height: compact ? 44 : 54
    radius: m3.cWidget(18)
    color: pub ? m3.tertiaryContainer : m3.cardTile
    border.width: h.k === "regional" ? 1.5 : 0
    border.color: m3.secondary
    opacity: reveal
    transform: Translate { x: (1 - hb.reveal) * 24 }

    Item {
        id: badge
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: hb.height - 18; height: width
        MShape {
            anchors.fill: parent
            from: hb.pub ? "Flower" : hb.h.k === "regional" ? "Pill" : "Cookie4Sided"; to: from
            inset: 1
            fill: hb.pub ? m3.tertiary : hb.h.k === "regional" ? m3.secondaryContainer : m3.cardTileHi
            rotation: (1 - hb.reveal) * -120
        }
        EIcon {
            anchors.centerIn: parent
            name: Cx.holidayIcon[hb.h.k] || "flag"
            size: Math.round(badge.width * 0.5)
            color: hb.pub ? m3.inkTertiary : hb.h.k === "regional" ? m3.inkSecondaryContainer : m3.inkSurfaceVariant
        }
    }
    Column {
        x: badge.x + badge.width + 12
        width: hb.width - x - 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            width: parent.width
            text: hb.h.n
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
            color: hb.ink
        }
        Text {
            width: parent.width
            visible: !hb.compact || text !== ""
            text: [tr("cx_hol_kind_" + hb.h.k), hb.h.k === "regional" && hb.h.note !== "" ? hb.h.note : globalState.holidayCountry]
                  .filter(function (s) { return s; }).join(" · ")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: hb.ink
            opacity: 0.8
        }
    }
}
