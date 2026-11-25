import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."
import "../panels"
import "../ui"

Item {
    id: windowPreviewPopup
    property alias windowPreviewPopupHover: windowPreviewPopupHover
    property alias previewCloseTimer: previewCloseTimer
    property alias peekRestoreGuard: peekRestoreGuard
    property bool isOpen: globalState.windowPreviewOpen
    readonly property var previewClient: {
        for (var i = 0; i < globalState.openClients.length; i++) {
            if (globalState.openClients[i].address === globalState.windowPreviewAddress)
            return globalState.openClients[i];
        }
        return null;
    }
    readonly property var previewToplevel: {
        if (!previewClient) return null;
        var wantAddr = (previewClient.address || "").toLowerCase().replace(/^0x/, "");
        var vals = Hyprland.toplevels.values;
        var fallback = null;
        for (var i = 0; i < vals.length; i++) {
            var t = vals[i];
            var tAddr = (t.address || "").toLowerCase().replace(/^0x/, "");
            if (wantAddr !== "" && tAddr === wantAddr) return t.wayland;
            if (t.wayland && t.wayland.appId === previewClient.cls) {
                if (fallback === null) fallback = t.wayland;
                if (t.title === previewClient.title) fallback = t.wayland;
            }
        }
        return fallback;
    }
    readonly property real natBulgeW: 390 * unifiedFrame.bulgeScale
    readonly property real bulgeW: natBulgeW
    // Follows the bulge while fading out; zero size afterwards so it can't catch input
    x: area.x
    y: area.y
    width: opacity > 0.01 ? area.width : 0
    height: opacity > 0.01 ? area.height : 0
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: windowPreviewPopup.isOpen } }
    z: 1000
    clip: true

    HoverHandler {
        id: windowPreviewPopupHover
        onHoveredChanged: {
            if (hovered) previewCloseTimer.stop();
            else previewCloseTimer.restart();
        }
    }

    readonly property real thumbAreaWidth: natBulgeW - 20
    readonly property real infoRowAllowance: 62 + (groupAddresses.length > 1 ? 34 : 0)
    property real computedDepth: unifiedFrame.previewBulgeDepth
    property string groupKey: ""
    property bool inIsland: false
    property Item anchorItem: null
    property real anchorX: 0
    function place(depth) {
        unifiedFrame.previewAnchorX = anchorX;
        unifiedFrame.setBulgeCentered(windowPreviewPopup, depth === undefined ? computedDepth : depth);
    }
    readonly property rect area: islandPreview.driving && inIsland ? islandPreview.rect : barEdges.bulgeRect
    property var groupAddresses: []
    property int groupIndex: 0
    onGroupAddressesChanged: recomputeDepth()

    function showGroup(key, addrs, idx) {
        groupKey = key;
        groupAddresses = addrs;
        setPage(idx);
    }
    function setPage(i) {
        var n = groupAddresses.length;
        if (n === 0) return;
        groupIndex = ((i % n) + n) % n;
        var a = groupAddresses[groupIndex];
        globalState.windowPreviewAddress = a;
        peekTo(a);
    }
    function peekTo(a) {
        if (!a || globalState.peekedWindowAddress === a) return;
        if (globalState.peekedWindowAddress !== "")
            Quickshell.execDetached(["/usr/bin/python3", Quickshell.env("HOME") + "/.config/hypr/scripts/peek_window.py", "restore", globalState.peekedWindowAddress]);
        globalState.peekedWindowAddress = a;
        globalState.peekWindowInstant(a);
    }
    function focusCurrent(closePreview) {
        var a = globalState.windowPreviewAddress;
        if (!a) return;
        if (globalState.peekedWindowAddress === a) { peekRestoreGuard.stop(); globalState.peekedWindowAddress = ""; }
        Quickshell.execDetached(["/usr/bin/python3", Quickshell.env("HOME") + "/.config/hypr/scripts/focus_window_from_taskbar.py", a]);
        if (closePreview) globalState.windowPreviewOpen = false;
    }

    function recomputeDepth() {
        var d = windowPreviewPopup.infoRowAllowance;
        if (previewScreencopy.hasContent && previewScreencopy.sourceSize.width > 0 && previewScreencopy.sourceSize.height > 0) {
            var aspect = previewScreencopy.sourceSize.width / previewScreencopy.sourceSize.height;
            var thumbH = thumbAreaWidth / aspect;
            d = Math.max(120 * unifiedFrame.bulgeScale, Math.min(500 * unifiedFrame.bulgeScale, thumbH + infoRowAllowance));
        }
        computedDepth = d;
        if (isOpen && !inIsland) place(computedDepth);
    }

    onPreviewToplevelChanged: recomputeDepth()
    Connections {
        target: globalState
        function onWindowPreviewOpenChanged() {
            if (!globalState.windowPreviewOpen) peekRestoreGuard.restart();
        }
    }

    Connections {
        target: previewScreencopy
        function onSourceSizeChanged() { windowPreviewPopup.recomputeDepth(); }
        function onHasContentChanged() { windowPreviewPopup.recomputeDepth(); }
    }

    onIsOpenChanged: {
        if (isOpen) {
            recomputeDepth();
        } else {
            if (!inIsland) place(0);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            MouseArea {
                anchors.fill: parent
                z: 2
                cursorShape: Qt.PointingHandCursor
                onClicked: windowPreviewPopup.focusCurrent(true)
                onWheel: (w) => { if (windowPreviewPopup.groupAddresses.length > 1) windowPreviewPopup.setPage(windowPreviewPopup.groupIndex + (w.angleDelta.y < 0 ? 1 : -1)); }
            }
            ScreencopyView {
                id: previewScreencopy
                anchors.fill: parent
                paintCursor: false
                property bool capOn: windowPreviewPopup.isOpen
                captureSource: capOn ? windowPreviewPopup.previewToplevel : null
                Connections {
                    target: windowPreviewPopup
                    function onIsOpenChanged() {
                        if (windowPreviewPopup.isOpen) { previewCapOffTimer.stop(); previewScreencopy.capOn = true; }
                        else { previewScreencopy.live = false; previewCapOffTimer.restart(); }
                    }
                }
                Timer { id: previewCapOffTimer; interval: 250; onTriggered: if (!windowPreviewPopup.isOpen) previewScreencopy.capOn = false }
                visible: hasContent
                live: false

                Timer {
                    id: previewSettleTimer
                    interval: 40
                    onTriggered: previewScreencopy.live = windowPreviewPopup.isOpen && previewScreencopy.captureSource !== null
                }

                onCaptureSourceChanged: {
                    live = false;
                    previewSettleTimer.restart();
                }

                Connections {
                    target: windowPreviewPopup
                    function onIsOpenChanged() {
                        previewScreencopy.live = false;
                        previewSettleTimer.restart();
                    }
                }
            }
        }

        WindowPreviewPager { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            AppIcon {
                readonly property var pc: windowPreviewPopup.previewClient
                readonly property string qsApp: pc ? globalState.internalAppForClient(pc.cls, pc.title) : ""
                Layout.preferredWidth: 32; Layout.preferredHeight: 32
                visible: qsApp !== "" || iconPath !== ""
                glyph: globalState.internalAppGlyph(qsApp)
                iconPath: (pc && qsApp === "") ? globalState.windowIconFor(pc.cls) : ""
                name: pc ? (pc.cls || "") : ""
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: windowPreviewPopup.previewClient ? (windowPreviewPopup.previewClient.title || windowPreviewPopup.previewClient.cls) : ""
                    elide: Text.ElideRight; Marquee {}
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: pal.colorOnSurfVar
                    opacity: globalState.glassMode ? 0.88 : 1.0
                }
                Text {
                    Layout.fillWidth: true
                    text: windowPreviewPopup.previewClient ? windowPreviewPopup.previewClient.cls : ""
                    elide: Text.ElideRight; Marquee {}
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                    color: pal.muted
                    opacity: globalState.glassMode ? 0.88 : 1.0
                }
            }

            PressIconButton {
                id: previewPinBtn
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                readonly property bool pinned: taskbarIsPinned(windowPreviewPopup.groupKey)
                cornerRadius: m3.cCtl(8)
                icon: "\uf10d"
                iconSize: 15
                iconColor: previewPinBtn.pinned ? pal.primary : pal.colorOnSurfVar
                hoverColor: pal.surfacePop
                idleColor: "transparent"
                colorDuration: m3.durFast
                onClicked: if (windowPreviewPopup.groupKey !== "") taskbarTogglePin(windowPreviewPopup.groupKey)
            }

            PressIconButton {
                id: previewCloseBtn
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                cornerRadius: m3.cCtl(8)
                icon: "\ue5cd"
                iconSize: 15
                iconColor: hovered ? pal.error : pal.colorOnSurfVar
                hoverColor: Qt.darker(pal.error, 1.6)
                idleColor: "transparent"
                colorDuration: m3.durFast
                onClicked: {
                    if (windowPreviewPopup.previewClient) {
                        Quickshell.execDetached(["bash", "-c",
                        "hyprctl dispatch 'hl.dsp.window.focus(\"address:" +
                        windowPreviewPopup.previewClient.address +
                        "\")' && hyprctl dispatch 'hl.dsp.window.close()'"]);
                    }
                    globalState.windowPreviewOpen = false;
                }
            }
        }
    }

    Timer {
        id: peekRestoreGuard
        interval: 40
        onTriggered: {
            if (globalState.peekedWindowAddress !== "") {
                Quickshell.execDetached(["/usr/bin/python3",
                Quickshell.env("HOME") + "/.config/hypr/scripts/peek_window.py", "restore",
                globalState.peekedWindowAddress]);
                globalState.peekedWindowAddress = "";
            }
        }
    }

    Timer {
        id: previewCloseTimer
        interval: 120
        repeat: false
        onTriggered: {
            if (!windowPreviewPopup.windowPreviewPopupHover.hovered && !unifiedFrame.barHovered) globalState.windowPreviewOpen = false;
        }
    }
}
