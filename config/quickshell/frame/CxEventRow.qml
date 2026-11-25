import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// One event row: type chip, title + details, done toggle, delete on hover; click edits it
Rectangle {
    id: row
    required property var ev
    required property int index
    property int count: 1
    property bool editing: false
    property real reveal: 1
    signal edit()
    signal toggleDone()
    signal remove()

    readonly property string tone: Cx.typeTone[ev.type] || "primary"
    readonly property color chipFill: tone === "tertiary" ? m3.tertiaryContainer : tone === "error" ? m3.errorContainer
                                    : tone === "secondary" ? m3.secondaryContainer : m3.primaryContainer
    readonly property color chipInk: tone === "tertiary" ? m3.inkTertiaryContainer : tone === "error" ? m3.inkErrorContainer
                                   : tone === "secondary" ? m3.inkSecondaryContainer : m3.inkPrimaryContainer
    readonly property real outerR: m3.cWidget(18)
    readonly property real innerR: m3.cCtl(6)
    topLeftRadius: index === 0 ? outerR : innerR
    topRightRadius: index === 0 ? outerR : innerR
    bottomLeftRadius: index === count - 1 ? outerR : innerR
    bottomRightRadius: index === count - 1 ? outerR : innerR
    height: 54
    color: editing ? m3.primaryContainer : (rowHov.hovered ? m3.cardTileHi : m3.cardTile)
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    Spring { id: pressS; token: "spatialFast"; target: rowMa.pressed ? 0.97 : 1 }
    scale: pressS.value
    opacity: reveal
    transform: Translate { x: (1 - row.reveal) * 24 }

    Rectangle {
        id: chip
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36
        radius: m3.cCtl(12)
        color: row.chipFill
        EIcon { anchors.centerIn: parent; name: Cx.typeIcon[row.ev.type] || "event"; size: 19; color: row.chipInk }
    }
    Column {
        x: chip.x + chip.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: actions.x - x - 8
        spacing: 2
        Text {
            width: parent.width
            text: row.ev.title
            maximumLineCount: 1
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
            font.strikeout: row.ev.done
            color: row.editing ? m3.inkPrimaryContainer : m3.inkSurface
            opacity: row.ev.done ? 0.55 : 1
        }
        Text {
            width: parent.width
            text: [row.ev.time !== "" ? Cx.timeText(row.ev.time, globalState.clockFormat24h) : tr("cx_all_day"),
                   tr("cal_type_" + row.ev.type)]
                  .concat(row.ev.yearly ? [row.ev.type === "birthday" && row.ev.years > 0 ? tr("cx_years_n").replace("%1", row.ev.years) : tr("cx_yearly")] : [])
                  .join(" · ")
            elide: Text.ElideRight
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: row.editing ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
            opacity: 0.85
        }
    }
    Row {
        id: actions
        anchors.right: parent.right; anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Rectangle {
            width: 30; height: 30
            radius: 15
            visible: rowHov.hovered
            color: delMa.containsMouse ? m3.errorContainer : "transparent"
            EIcon { anchors.centerIn: parent; name: "delete"; size: 18; color: delMa.containsMouse ? m3.inkErrorContainer : m3.inkSurfaceVariant }
            MouseArea { id: delMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.remove() }
        }
        Rectangle {
            id: doneBtn
            width: 30; height: 30
            Spring { id: doneS; token: "spatialFast"; target: row.ev.done ? 1 : 0 }
            radius: m3.cCtl(15 - 5 * Math.max(0, Math.min(1, doneS.value)))
            color: row.ev.done ? m3.primary : "transparent"
            border.width: row.ev.done ? 0 : 2
            border.color: doneMa.containsMouse ? m3.primary : m3.outline
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            EIcon { anchors.centerIn: parent; name: "check"; size: 18; color: m3.inkPrimary; scale: Math.max(0, doneS.value) }
            MouseArea { id: doneMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: row.toggleDone() }
        }
    }
    HoverHandler { id: rowHov }
    MouseArea {
        id: rowMa
        anchors.fill: parent
        anchors.rightMargin: actions.width + 14
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.edit()
        onWheel: (w) => w.accepted = false
    }
}
