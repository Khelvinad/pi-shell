import QtQuick
import ".."
import "../ui"
import "../panels"

// Clipboard history row: click copies back, drag drags out, hover shows delete; chip guesses the kind
Rectangle {
    id: row
    required property var entry
    required property int index
    property int count: 1
    property real now: Date.now()
    property real reveal: 1
    signal copy(string t)
    signal remove(string t)
    signal pin(string t)

    readonly property string t: entry.t
    readonly property bool current: globalState.clipKind === "text" && globalState.clipText === t
    readonly property string flat: t.replace(/\s+/g, " ").trim()
    readonly property string kindGuess: {
        var s = t.trim();
        if (/^#?([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.test(s) && (s[0] === "#" || /[a-f]/i.test(s))) return "color";
        if (/^(https?:\/\/|www\.)\S+$/i.test(s)) return "link";
        if (/^[\w.+-]+@[\w-]+\.[\w.-]+$/.test(s)) return "mail";
        if (/^[-+]?[\d\s.,]+$/.test(s)) return "number";
        if (/[{};]\s*$|^\s*(def |function |import |const |let |var |class |#include|\$ |sudo )/m.test(t)) return "code";
        return "text";
    }
    readonly property string hex: kindGuess === "color" ? (t.trim()[0] === "#" ? t.trim() : "#" + t.trim()) : ""
    function ago(ts) {
        var s = Math.max(0, (now - ts) / 1000);
        if (!ts || s < 45) return tr("clip_ago_now");
        if (s < 3600) return tr("clip_ago_min").replace("%1", Math.round(s / 60));
        if (s < 86400) return tr("clip_ago_h").replace("%1", Math.round(s / 3600));
        return tr("clip_ago_d").replace("%1", Math.round(s / 86400));
    }

    readonly property real outerR: m3.cWidget(18)
    readonly property real innerR: m3.cCtl(6)
    readonly property bool first: index === 0
    readonly property bool last: index === count - 1
    topLeftRadius: first ? outerR : innerR
    topRightRadius: first ? outerR : innerR
    bottomLeftRadius: last ? outerR : innerR
    bottomRightRadius: last ? outerR : innerR
    height: 58
    color: current ? m3.primaryContainer : (rowHov.hovered ? pal.alloyHigh : pal.alloyRaised)
    border.width: 1
    border.color: ga(pal.alloyOutline, 0.45)
    Behavior on color { M3ColorAnim { ms: m3.durFast } }

    Spring { id: pressS; token: "spatialFast"; target: rowMa.pressed ? 0.97 : 1 }
    Spring { id: flashS; token: "effectsDefault"; target: 0 }
    scale: pressS.value
    opacity: reveal
    transform: Translate { x: (1 - row.reveal) * 24 }
    function flash() { flashS.snap(1); flashS.target = 0; badgePop.snap(0.4); badgePop.target = 1; }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius
        bottomLeftRadius: parent.bottomLeftRadius; bottomRightRadius: parent.bottomRightRadius
        color: m3.primary
        opacity: Math.max(0, flashS.value) * 0.35
    }

    Rectangle {
        id: chip
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36
        radius: row.kindGuess === "color" ? 18 : m3.cCtl(12)
        color: row.hex !== "" ? row.hex : (row.current ? m3.primary : m3.secondaryContainer)
        border.width: row.hex !== "" ? 2 : 0
        border.color: m3.outlineVariant
        EIcon {
            anchors.centerIn: parent
            visible: row.hex === ""
            name: ({ link: "link", mail: "alternate_email", number: "tag", code: "code", text: "notes" })[row.kindGuess] || "notes"
            size: 19
            color: row.current ? m3.inkPrimary : m3.inkSecondaryContainer
        }
    }

    Column {
        x: chip.x + chip.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: actions.x - x - 8
        spacing: 2
        Text {
            width: parent.width
            text: row.flat
            maximumLineCount: 1
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: row.kindGuess === "code" ? "monospace" : globalState.fontSecondary
            font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
            color: row.current ? m3.inkPrimaryContainer : m3.inkSurface
        }
        Text {
            width: parent.width
            text: row.ago(row.entry.ts) + " · " + row.t.length + " " + tr("clip_chars")
                  + (row.t.indexOf("\n") >= 0 ? " · " + row.t.split("\n").length + " " + tr("clip_lines") : "")
            elide: Text.ElideRight
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: row.current ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
            opacity: 0.85
        }
    }

    Row {
        id: actions
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Rectangle {
            visible: row.current
            Spring { id: badgePop; token: "spatialFast"; target: 1 }
            width: 26; height: 26; radius: 13
            scale: badgePop.value
            color: m3.primary
            EIcon { anchors.centerIn: parent; name: "check"; size: 16; color: m3.inkPrimary }
        }
        ClipIconButton {
            visible: rowHov.hovered || row.entry.pinned === true
            glyph: row.entry.pinned === true ? "keep_off" : "keep"
            iconColor: row.entry.pinned === true ? pal.primary : m3.inkSurfaceVariant
            onClicked: row.pin(row.t)
            z: 3
        }
        ClipIconButton {
            visible: rowHov.hovered
            glyph: "close"
            iconColor: row.current ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
            activeColor: m3.error; hoverColor: m3.errorContainer
            onClicked: row.remove(row.t)
            z: 3
        }
    }

    HoverHandler { id: rowHov }
    MouseArea {
        id: rowMa
        anchors.fill: parent
        anchors.rightMargin: Math.max(44, actions.width + 10)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { row.flash(); row.copy(row.t); }
        onWheel: (w) => w.accepted = false
    }
    ClipDragSource {
        anchors.fill: parent
        anchors.rightMargin: Math.max(44, actions.width + 10)
        hoverCursor: Qt.PointingHandCursor
        mime: ({ "text/plain": row.t, "text/plain;charset=utf-8": row.t })
        onDraggingChanged: clipBulgePopup.dragStateChanged(dragging)
    }
}
