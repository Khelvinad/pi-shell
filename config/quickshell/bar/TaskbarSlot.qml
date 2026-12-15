import QtQuick
import Quickshell
import ".."
import "../panels"
import "../ui"

// One taskbar entry: app icon, pager dots per window, paged hover preview, click to focus or launch
Item {
    id: winSlot
    // the strip keeps one slot per app key alive and only swaps the group data, so icons never reload
    required property string slotKey
    property var groups: ({})
    readonly property var modelData: groups[slotKey] || ({ key: slotKey, pinned: false, windows: [] })
    property bool vert: false
    // pills bars: the slot is a pill in the frame colour with the icon's colours inverted, pager inside
    property bool pills: false
    property real pillThick: 28
    property real contentK: 1          // the bar's content scale, for sharp icon rasterisation
    // wave hover effect (globalState.taskbarHoverFx === "wave"): the strip passes the pointer position along it
    property string edge: "bottom"
    property real waveAt: NaN
    property real waveGap: 0
    readonly property bool waveOn: globalState.taskbarHoverFx === "wave"
    // 1 under the pointer, cosine falloff to 0 at (reach + 1) icon pitches
    readonly property real waveTarget: {
        if (!waveOn || isNaN(waveAt)) return 0;
        var c = vert ? y + height / 2 : x + width / 2;
        var d = Math.abs(waveAt - c) / ((vert ? height : width) + waveGap);
        var r = globalState.taskbarWaveReach + 1;
        return d >= r ? 0 : 0.5 + 0.5 * Math.cos(Math.PI * d / r);
    }
    property real wave: waveTarget
    Behavior on wave { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
    readonly property real waveLift: wave * globalState.taskbarWaveLift
    // only the visuals rise: the hover area stays on the bar so the lifted icon keeps the pointer
    Translate {
        id: waveShift
        x: winSlot.edge === "left" ? winSlot.waveLift : winSlot.edge === "right" ? -winSlot.waveLift : 0
        y: winSlot.edge === "top" ? winSlot.waveLift : winSlot.edge === "bottom" ? -winSlot.waveLift : 0
    }
    readonly property var wins: modelData.windows
    readonly property var addresses: wins.map(function (c) { return c.address; })
    readonly property int activeIdx: addresses.indexOf(globalState.activeWindowAddress)
    readonly property bool isActive: activeIdx !== -1
    readonly property bool previewing: windowPreviewPopup.isOpen && windowPreviewPopup.groupKey === modelData.key
    readonly property int page: previewing ? windowPreviewPopup.groupIndex : Math.max(0, activeIdx)
    readonly property string _glyph: taskbarGlyph(modelData.key)
    readonly property string _icon: _glyph !== "" ? "" : (wins.length > 0 ? globalState.windowIconFor(wins[0].cls) : taskbarIconPath(modelData.key))
    width: pills ? pillThick : 26; height: width
    readonly property color pillInk: isActive ? pal.primary : (wins.length > 0 ? ga(pal.primary, 0.78) : pal.muted)

    scale: waveOn ? Math.max(!pills && isActive ? 1.35 : 1.0, 1.0 + wave * Math.min(0.3, globalState.taskbarWaveLift / 60))
         : pills ? (slotHov.hovered ? 1.08 : 1.0) : (isActive || slotHov.hovered) ? 1.35 : 1.0
    Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
    opacity: pills ? 1.0 : isActive ? 1.0 : (wins.length > 0 ? 0.75 : 0.5)
    Behavior on opacity { M3NumberAnim { duration: m3.durFast } }

    // original-style icons have no tile of their own: a round pill goes behind them
    Rectangle {
        transform: waveShift
        visible: winSlot.pills && !slotIcon.tiled
        anchors.fill: parent
        radius: width / 2
        color: ga(pal.surface, currentFrameOpacity())
    }
    AppIcon {
        id: slotIcon
        transform: waveShift
        readonly property real inner: winSlot.pills && !tiled ? 0.62 : 1
        anchors.centerIn: parent
        width: winSlot.width * inner - (tiled && !winSlot.pills ? 2 : 0); height: width
        glyph: winSlot._glyph
        iconPath: winSlot._icon
        name: taskbarAppName(winSlot.modelData.key)
        renderScale: winSlot.contentK * 1.35   // largest hover/active/wave zoom: no reload while it springs
        letterColor: winSlot.pills ? winSlot.pillInk : winSlot.isActive ? pal.primary : pal.muted
        tileColor: winSlot.pills ? ga(pal.surface, currentFrameOpacity()) : pal.primary
        inkColor: winSlot.pills ? winSlot.pillInk : pal.surfaceLowest
    }

    Grid {
        transform: waveShift
        visible: winSlot.wins.length > 0
        columns: (winSlot.vert && !winSlot.pills) ? 1 : 99
        spacing: 2
        x: (winSlot.vert && !winSlot.pills) ? winSlot.width + 1 : (winSlot.width - width) / 2
        y: winSlot.pills ? winSlot.height * 0.84 - height / 2 : winSlot.vert ? (winSlot.height - height) / 2 : winSlot.height + 1
        Repeater {
            model: Math.min(winSlot.wins.length, 5)
            Rectangle {
                required property int index
                width: index === winSlot.page ? 6 : 3
                height: 3
                radius: 1.5
                rotation: (winSlot.vert && !winSlot.pills) ? 90 : 0
                color: index === winSlot.page ? pal.primary : ga(winSlot.pills ? pal.primary : pal.colorOnSurfVar, winSlot.pills ? 0.45 : 0.6)
                Behavior on width { NumberAnimation { duration: 120 } }
            }
        }
    }

    HoverHandler {
        id: slotHov
        onHoveredChanged: {
            if (hovered && winSlot.wins.length > 0 && !globalState.desktopEditMode) {
                windowPreviewPopup.peekRestoreGuard.stop();
                windowPreviewPopup.previewCloseTimer.stop();
                globalState.closeOthers("preview");
                windowPreviewPopup.anchorItem = winSlot;
                windowPreviewPopup.anchorX = barEdges.anchor(winSlot);
                windowPreviewPopup.inIsland = islandPreview.available && barEdges.hostOf(winSlot) === "";
                windowPreviewPopup.showGroup(winSlot.modelData.key, winSlot.addresses, Math.max(0, winSlot.activeIdx));
                globalState.windowPreviewOpen = true;
                if (!windowPreviewPopup.inIsland) windowPreviewPopup.place(windowPreviewPopup.computedDepth);
                else if (unifiedFrame.bulgeOwner === windowPreviewPopup) windowPreviewPopup.place(0);
            } else if (!hovered) {
                windowPreviewPopup.previewCloseTimer.restart();
            }
        }
    }
    WheelHandler {
        enabled: winSlot.previewing && winSlot.wins.length > 1
        onWheel: (e) => windowPreviewPopup.setPage(windowPreviewPopup.groupIndex + (e.angleDelta.y < 0 ? 1 : -1))
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (winSlot.wins.length === 0) { taskbarLaunch(winSlot.modelData.key); return; }
            if (!winSlot.previewing) windowPreviewPopup.showGroup(winSlot.modelData.key, winSlot.addresses, Math.max(0, winSlot.activeIdx));
            windowPreviewPopup.focusCurrent(false);
        }
    }
}
