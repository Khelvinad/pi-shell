import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../panels"

Item {
    id: clipBulgePopup
    property Item trigger: null
    readonly property Item anchorItem: trigger || barModuleAnchor("clipboard")
    property alias clipCollapseTimer: clipCollapseTimer
    // Standalone panel: no bar button/module required, opened only by the keybind/IPC.
    readonly property bool isOpen: globalState.clipBulgeOpen && (globalState.clipHasContent || globalState.clipHistory.length > 0)
    && !globalState.frameEffectivelyHidden
    readonly property string kind: globalState.clipKind
    readonly property real natW: 460
    readonly property real bulgeW: natW * unifiedFrame.bulgeScale
    readonly property real innerW: natW - 16 - 28       // card margin 8 + padding 14 per side
    // pages: 0 = current clipboard, 1 = text history
    readonly property int pageCount: 2
    property int page: 0
    property int dir: 1
    function goTo(i) { if (i === page) return; dir = i > page ? 1 : -1; page = i; clipHeader.kick(dir * 90); }
    readonly property real histH: Math.max(150, Math.min(360, 42 + globalState.clipHistory.length * 61))
    readonly property string previewPath: kind === "image" ? globalState.clipImagePath
    : (kind === "files" && globalState.clipFiles.length === 1 && clipIsImage(globalState.clipFiles[0].path))
    ? globalState.clipFiles[0].path : ""
    readonly property real previewH: {
        var w = clipBody.clipPreviewImg.implicitWidth, h = clipBody.clipPreviewImg.implicitHeight;
        if (w <= 0 || h <= 0) return 160;
        return Math.max(90, Math.min(300, innerW * h / w));
    }
    readonly property real bodyH: {
        if (!globalState.clipHasContent) return 96;
        if (kind === "text") return Math.max(64, Math.min(260, clipBody.clipTextArea.implicitHeight));
        if (previewPath !== "") return previewH + (kind === "files" ? 26 : 0);
        if (kind === "files") return Math.min(5, globalState.clipFiles.length) * 44 + (globalState.clipFiles.length > 5 ? 22 : 0);
        return 60;
    }
    readonly property real pageH: page === 1 ? histH : bodyH
    readonly property real natDepth: pageH + 156
    function mimeForFiles(paths) {
        var uris = paths.map(function (p) { return fileUrl(p); });
        return { "text/uri-list": uris.join("\r\n") + "\r\n", "text/plain": paths.join("\n") };
    }
    readonly property var dragMime: {
        if (kind === "text") {
            var t = clipBody.clipTextArea.selectedText !== "" ? clipBody.clipTextArea.selectedText : globalState.clipText;
            return { "text/plain": t, "text/plain;charset=utf-8": t };
        }
        if (kind === "image") return mimeForFiles([globalState.clipImagePath]);
        if (kind === "files") return mimeForFiles(globalState.clipFiles.map(function (f) { return f.path; }));
        return ({});
    }
    function dragStateChanged(active) {
        globalState.clipDraggingOut = active;
        if (!active) scheduleCollapse(1500);
    }

    // Bottom-left floating panel, independent of the bar geometry.
    readonly property real panelMargin: 24
    x: panelMargin
    width: natW
    height: natDepth
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: clipBulgePopup.isOpen } }
    visible: opacity > 0.01
    enabled: isOpen
    y: parent.height - height - panelMargin
    z: 1000
    clip: true

    function reposition() {} // no bar anchor to slide under
    function scheduleCollapse(ms) {
        // Keybind-opened panel stays until toggled again; only auto-opened ones time out.
        if (!globalState.clipAutoOpened) { clipCollapseTimer.stop(); return; }
        if (globalState.clipPinned) { clipCollapseTimer.stop(); return; }
        clipCollapseTimer.interval = ms;
        clipCollapseTimer.restart();
    }
    function flushEdit() {
        clipWriteDebounce.stop();
        if (globalState.clipClearing) return;
        var t = clipBody.clipTextArea.text;
        if (t === "" || t === globalState.clipText) return;
        globalState.clipText = t;
        globalState.clipSig = "text|" + t;
        clipCopyProcess.copy([], t);
    }
    onNatDepthChanged: reposition()
    onIsOpenChanged: {
        if (isOpen) {
            if (!globalState.clipHasContent) page = 1;
            else if (globalState.clipAutoOpened) page = 0;
            Qt.callLater(function () { clipHeader.kick(-140); (page === 1 ? histPage : curPage).replay(); });
            reposition();
            scheduleCollapse(globalState.clipAutoOpened ? 4500 : 1200);
        } else {
            clipCollapseTimer.stop();
            if (clipBody.clipTextArea.activeFocus) clipBody.clipTextArea.focus = false;
            if (clipBulgePopup.anchorItem && unifiedFrame.bulgeOwner === clipBulgePopup) unifiedFrame.setBulgeUnder(clipBulgePopup, clipBulgePopup.anchorItem, 0);
        }
    }

    Timer {
        id: clipCollapseTimer
        repeat: false
        onTriggered: {
            if (globalState.clipPinned) return;
            if (clipPopupHover.hovered || globalState.clipEditing || globalState.clipDragHover || globalState.clipDraggingOut) return;
            globalState.clipBulgeOpen = false;
        }
    }
    // Pinned clipboard no longer auto-opens on copy; panel is keybind-only.
    Timer {
        interval: 800; repeat: true
        running: false
        onTriggered: globalState.openClipBulge(true)
    }
    Timer { id: clipWriteDebounce; interval: 350; repeat: false; onTriggered: clipBulgePopup.flushEdit() }
    Timer { id: clipResyncTimer;   interval: 300; repeat: false; onTriggered: clipProbeProcess.request() }
    Timer { id: clipFocusTimer;    interval: 120; repeat: false; onTriggered: clipBody.clipTextArea.forceActiveFocus() }

    Connections {
        target: globalState
        function onClipTextChanged() {
            if (!clipBody.clipTextArea.activeFocus && clipBody.clipTextArea.text !== globalState.clipText) clipBody.clipTextArea.text = globalState.clipText;
        }
        function onClipClearingChanged() {
            if (!globalState.clipClearing) return;
            clipWriteDebounce.stop();
            if (clipBody.clipTextArea.activeFocus) clipBody.clipTextArea.focus = false;
            clipBody.clipTextArea.text = "";
        }
        function onClipEditingChanged() {
            if (globalState.clipEditing) return;
            clipBulgePopup.flushEdit();
            if (globalState.clipKind === "text") clipHistPush(globalState.clipText);
            if (clipBody.clipTextArea.activeFocus) clipBody.clipTextArea.focus = false;
            clipResyncTimer.restart();
            clipBulgePopup.scheduleCollapse(1500);
        }
        function onClipPinnedChanged() {
            if (globalState.clipPinned) clipCollapseTimer.stop();
            else if (clipBulgePopup.isOpen) clipBulgePopup.scheduleCollapse(1500);
        }
    }

    HoverHandler {
        id: clipPopupHover
        onHoveredChanged: { if (hovered) clipCollapseTimer.stop(); else clipBulgePopup.scheduleCollapse(700); }
    }
    DropArea {
        anchors.fill: parent
        onEntered: (drag) => {
            if (globalState.clipDraggingOut) { drag.accepted = false; return; }
            drag.accept(Qt.CopyAction); globalState.clipDragHover = true;
        }
        onExited: globalState.clipDragHover = false
        onDropped: (drop) => { if (!globalState.clipDraggingOut) handleClipDrop(drop); }
    }

    Item {
        id: clipContent
        width: clipBulgePopup.natW
        x: 0
        height: clipBulgePopup.natDepth
        scale: 1.0
        transformOrigin: Item.TopLeft
        y: 0

        Rectangle {
            id: clipCard
            anchors.fill: parent
            anchors.margins: 8
            radius: m3.cPanel(14)
            color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
            border.width: 1
            border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength * 0.65)
            Behavior on color { M3ColorAnim {} }

            ClipBulgeHeader { id: clipHeader; x: 14; y: 14; width: clipBulgePopup.innerW; height: 46 }

            WxTabs {
                id: clipTabs
                x: 14; y: 74
                width: clipBulgePopup.innerW
                height: 40
                model: [
                    { icon: "content_paste", label: tr("clip_now") },
                    { icon: "history", label: tr("clip_history") + (globalState.clipHistory.length ? " · " + globalState.clipHistory.length : "") }
                ]
                current: clipBulgePopup.page
                onPick: (i) => clipBulgePopup.goTo(i)
            }
            Item {
                x: 14; y: 126
                width: clipBulgePopup.innerW
                height: parent.height - y - 14
                clip: true
                WxPage {
                    id: curPage
                    index: 0; current: clipBulgePopup.page
                    ClipBulgeBody { id: clipBody }
                }
                ClipHistoryPage { id: histPage; index: 1; current: clipBulgePopup.page }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 8
            radius: m3.cPanel(26)
            visible: globalState.clipDragHover
            color: ga(pal.primary, 0.16)
            border.width: 2
            border.color: pal.primary
            Text {
                anchors.centerIn: parent
                text: tr("clip_drop")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                color: pal.primary
            }
        }
    }
}
