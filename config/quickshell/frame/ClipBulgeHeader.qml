import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"
import "../panels"

// Clipboard bulge header: hero shape morphing with the content kind, title + meta, action buttons
RowLayout {
    id: clipBulgeHeader
    spacing: 8
    readonly property string kind: clipBulgePopup.kind
    readonly property bool has: globalState.clipHasContent
    function kick(d) { hero.kick(d) }

    WxHero {
        id: hero
        Layout.preferredWidth: 46; Layout.preferredHeight: 46
        size: 46
        shapeName: !clipBulgeHeader.has ? "Circle" : clipBulgeHeader.kind === "image" ? "Flower"
                 : clipBulgeHeader.kind === "files" ? "Clover4Leaf" : "Cookie9Sided"
        toneName: !clipBulgeHeader.has ? "secondary" : clipBulgeHeader.kind === "image" ? "tertiary"
                : clipBulgeHeader.kind === "files" ? "secondary" : "primary"
        iconName: !clipBulgeHeader.has ? "content_paste_off" : clipBulgeHeader.kind === "image" ? "image"
                : clipBulgeHeader.kind === "files"
                  ? ((globalState.clipFiles.length === 1 && globalState.clipFiles[0].dir) ? "folder" : "description")
                  : "content_paste"
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 1
        Text {
            Layout.fillWidth: true
            text: {
                var k = clipBulgeHeader.kind, f = globalState.clipFiles;
                if (!clipBulgeHeader.has) return tr("clip_empty");
                if (k === "text")  return tr("clip_text");
                if (k === "image") return tr("clip_image");
                if (k === "files") return f.length === 1 ? f[0].name : f.length + " " + tr("clip_files");
                return "";
            }
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurface
            elide: Text.ElideMiddle; Marquee {}
        }
        Text {
            Layout.fillWidth: true
            text: {
                var k = clipBulgeHeader.kind;
                if (!clipBulgeHeader.has) return globalState.clipHistory.length + " " + tr("clip_saved");
                if (k === "text") {
                    var t = globalState.clipText;
                    return t.length + " " + tr("clip_chars") + " · " + t.split("\n").length + " " + tr("clip_lines")
                    + (globalState.clipEditing ? " · " + tr("clip_editing") : "");
                }
                if (k === "image") return (globalState.clipImageMime.split("/")[1] || "").toUpperCase() + " · " + fmtBytes(globalState.clipImageBytes);
                if (k === "files") {
                    var f = globalState.clipFiles;
                    var base = f.length === 1 ? (f[0].path.substring(0, f[0].path.lastIndexOf("/")) || "/") : "";
                    if (f.length !== 1) { var tot = 0; for (var i = 0; i < f.length; i++) if (f[i].size > 0) tot += f[i].size; base = fmtBytes(tot); }
                    return base;
                }
                return "";
            }
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: globalState.clipEditing ? m3.primary : m3.inkSurfaceVariant
            elide: Text.ElideMiddle; Marquee {}
        }
    }
    Rectangle {
        visible: clipBulgeHeader.has
        Layout.preferredWidth: 34; Layout.preferredHeight: 34
        radius: clipGripDrag.dragging ? m3.cCtl(10) : 17
        Behavior on radius { M3SpringAnim { token: "spatialFast" } }
        color: clipGripDrag.dragging ? m3.primaryContainer : (clipGripHov.hovered ? m3.cardTileHi : "transparent")
        Behavior on color { M3ColorAnim { ms: m3.durFast } }
        EIcon {
            anchors.centerIn: parent
            name: "drag_indicator"; size: 20
            color: clipGripDrag.dragging ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
        }
        HoverHandler { id: clipGripHov }
        ClipDragSource {
            id: clipGripDrag
            anchors.fill: parent
            mime: clipBulgePopup.dragMime
            onDraggingChanged: clipBulgePopup.dragStateChanged(dragging)
        }
    }
    ClipIconButton {
        visible: clipBulgePopup.previewPath !== ""
        glyph: "open_in_new"
        iconColor: m3.inkSurfaceVariant; activeColor: m3.primary; hoverColor: m3.cardTileHi
        onClicked: clipOpen(clipBulgePopup.previewPath)
    }
    ClipIconButton {
        visible: clipBulgeHeader.kind === "image" && clipBulgeHeader.has
        glyph: "download"
        iconColor: m3.inkSurfaceVariant; activeColor: m3.primary; hoverColor: m3.cardTileHi
        onClicked: clipSaveImage()
    }
    ClipIconButton {
        glyph: "push_pin"
        active: globalState.clipPinned
        iconColor: m3.inkSurfaceVariant; activeColor: m3.primary; hoverColor: m3.cardTileHi
        onClicked: { globalState.clipPinned = !globalState.clipPinned; savePrefs(); }
    }
    ClipIconButton {
        visible: clipBulgeHeader.has
        glyph: "delete"
        iconColor: m3.inkSurfaceVariant; activeColor: m3.error; hoverColor: m3.errorContainer
        onClicked: clipClear()
    }
    ClipIconButton {
        glyph: "close"
        iconColor: m3.inkSurfaceVariant; activeColor: m3.primary; hoverColor: m3.cardTileHi
        onClicked: { globalState.clipDismissedSig = globalState.clipSig; globalState.clipBulgeOpen = false; }
    }
}
