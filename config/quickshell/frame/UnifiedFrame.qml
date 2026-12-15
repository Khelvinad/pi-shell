import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import ".."
import "../ui"
import "../widgets"
import "../settings"
import "../panels"
import "FramePath.js" as FramePath
import "../leftpanel"
import "../rightpanel"
import "../ui/SvgPaths.js" as SvgPaths
import "../controlcenter"
import "../bar"

PanelWindow {
    id: unifiedFrame
    property alias bottomBarContent: frameRoot.bottomBarContent
    property alias leftPanelContent: frameRoot.leftPanelContent
    property alias notchDimOverlay: frameRoot.notchDimOverlay
    property alias rightPanelContent: frameRoot.rightPanelContent
    property alias topBarContent: frameRoot.topBarContent
    property alias ccGridComp: frameRoot.ccGridComp
    property alias ccMediaCardComp: frameRoot.ccMediaCardComp
    property alias ccTrayComp: frameRoot.ccTrayComp
    property alias perfMorphComp: frameRoot.perfMorphComp
    property alias btPromptFocusTimer: btPromptFocusTimer
    property alias cavaTimer: frameRoot.cavaTimer
    property alias desktopEmptyContextMenu: desktopEmptyContextMenu
    property alias frameRoot: frameRoot
    property alias battBulgePopup: frameRoot.battBulgePopup
    property alias weatherBulgePopup: frameRoot.weatherBulgePopup
    property alias clockBulgePopup: frameRoot.clockBulgePopup
    property alias monBulgePopup: frameRoot.monBulgePopup
    property alias clipBulgePopup: frameRoot.clipBulgePopup
    property alias frameShape: frameRoot.frameShape
    property alias netBulgePopup: frameRoot.netBulgePopup
    property alias notchMediaPopup: frameRoot.notchMediaPopup
    property alias notchSearchPopup: frameRoot.notchSearchPopup
    property alias powerMenuPopup: frameRoot.powerMenuPopup
    property alias privBulgePopup: frameRoot.privBulgePopup
    property alias wsPreviewPopup: frameRoot.wsPreviewPopup
    property alias windowPreviewPopup: frameRoot.windowPreviewPopup
    property alias frameBorder: frameRoot.frameBorder
    property alias islandAutoHideHideTimer: frameRoot.islandAutoHideHideTimer
    property alias islandControlLoader: frameRoot.islandControlLoader
    property alias mediaPanel: frameRoot.mediaPanel
    property alias ncSideHitArea: frameRoot.ncSideHitArea
    property alias ncSideHitHover: frameRoot.ncSideHitHover
    property alias topBarHover: frameRoot.topBarHover
    property alias wifiPasswordFocusTimer: wifiPasswordFocusTimer
    property alias barEdges: barEdges
    property alias islandPreview: islandPreview
    readonly property bool extraBarsHovered: frameRoot.extraBarsLayer.hovered
    readonly property bool barHovered: topBarHover.hovered || extraBarsHovered
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: globalState.desktopEditMode ? WlrLayer.Overlay : WlrLayer.Top

    anchors.top:    true
    anchors.bottom: true
    anchors.left:   true
    anchors.right:  true

    color: "transparent"

    property bool startupSettled: false
    Timer {
        interval: 1200
        running: true
        repeat: false
        onTriggered: unifiedFrame.startupSettled = true
    }

    exclusionMode: ExclusionMode.Ignore

    onWidthChanged: Hyprland.refreshMonitors()
    onHeightChanged: Hyprland.refreshMonitors()
    readonly property var zoomMonitor: Hyprland.monitorFor(screen)
    readonly property real zoomK: 1 / Math.max(0.05, zoomMonitor ? zoomMonitor.scale : 1)
    readonly property real contentW: zoomMonitor ? zoomMonitor.width : screen.width / zoomK
    readonly property real contentH: zoomMonitor ? zoomMonitor.height : screen.height / zoomK
    onZoomKChanged: Qt.callLater(function() { if (unifiedFrame.mask) unifiedFrame.mask.changed() })

    readonly property real topBaseH: globalState.barSize
    // thin island bars open their modules inside the island, which grows around them, instead of hanging a bulge
    readonly property bool islandMorphSize: islandMode && topBaseH <= globalState.islandMorphMaxSize
    readonly property bool morphActive: islandMorphSize && barEdges.bulgeEdge === barEdges.primary
    readonly property bool morphDriving: morphActive && bulgeDepth > 0.5
    readonly property real barScale: globalState.barContentScale(topBaseH)
    readonly property real islandAutoHideSensorH: 2
    readonly property real edgeBaseSize: 0
    readonly property real edgeHoverWidth: 14

    readonly property var islandControlPageH: [420, 700, 420, 400]
    readonly property real notchPanelTargetH: 690
    readonly property real notchPanelLeftX:  barVertical ? frameShape.width * 0.07 : frameShape.width / 6
    readonly property real notchPanelRightX: barVertical ? frameShape.width * 0.93 : frameShape.width * 5 / 6
    readonly property bool rightPanelEnabled: true
    property var wifiPromptFieldRef: null
    property var btPromptFieldRef: null
    readonly property var islandControlPageHv: [680, 760, 560, 640]
    readonly property var islandControlPageWv: [620, 640, 520, 620]
    readonly property real islandControlExtraH: (barVertical ? islandControlPageHv : islandControlPageH)[Math.min(globalState.islandControlPage, islandControlPageH.length - 1)]
    readonly property real islandSearchRowH: 34
    readonly property int searchResultCountRaw: globalState.searchMode === "files"
    ? globalState.fileSearchResults.length
    : (leftPanelContent.leftLauncherCard ? leftPanelContent.leftLauncherCard.filteredApps.length : 0)
    property int islandSearchResultCount: 0
    readonly property var searchRows: {
        var src = globalState.searchMode === "files" ? globalState.fileSearchResults
                : (leftPanelContent.leftLauncherCard ? leftPanelContent.leftLauncherCard.filteredApps : []);
        var seen = {}, block = "", out = [];
        for (var i = 0; i < src.length; i++) {
            var r = src[i];
            if (r.isHeader) block = r.name;
            var k = [block, r.isHeader ? "h" : "r", r.name, r.exec, !!r.segFirst, !!r.blockLast].join("|");
            seen[k] = (seen[k] || 0) + 1;
            out.push(Object.assign({}, r, { rowKey: seen[k] > 1 ? k + "#" + seen[k] : k }));
        }
        return out;
    }
    property bool searchResultsHovered: false
    property Item islandSearchResultsItem: null
    function syncSearchCount(force) {
        var raw = searchResultCountRaw;
        if (force || raw >= islandSearchResultCount) { searchShrinkTimer.stop(); islandSearchResultCount = raw; }
        else searchShrinkTimer.restart();
    }
    onSearchResultCountRawChanged: syncSearchCount(false)
    Timer {
        id: searchShrinkTimer
        interval: 90
        repeat: false
        onTriggered: {
            // Keep a hover area where the bulge was so the search doesn't close mid-typing
            if (unifiedFrame.searchResultsHovered) unifiedFrame.armSearchCatcher();
            unifiedFrame.islandSearchResultCount = unifiedFrame.searchResultCountRaw;
        }
    }
    Connections {
        target: globalState
        function onMediaMenuOpenChanged() {
            if (unifiedFrame.mask) unifiedFrame.mask.changed()
        }
        function onIslandSearchOpenChanged() {
            if (globalState.islandSearchOpen) unifiedFrame.syncSearchCount(true);
            else { unifiedFrame.searchResultsHovered = false; unifiedFrame.searchCatchOn = false; }
        }
        function onNotchSearchOpenChanged() {
            if (globalState.notchSearchOpen) unifiedFrame.syncSearchCount(true);
            else { unifiedFrame.searchResultsHovered = false; unifiedFrame.searchCatchOn = false; }
        }
    }

    property bool searchCatchOn: false
    readonly property bool searchCatcherHovered: searchCatchOn && searchCatcherHover.hovered
    function armSearchCatcher() {
        var it = globalState.notchSearchOpen ? notchSearchPopup
               : globalState.islandSearchOpen ? islandSearchResultsItem : null;
        if (!it || it.width < 1 || it.height < 1) return;
        var r = it.mapToItem(null, 0, 0, it.width, it.height);
        if (searchCatchOn) {
            var x1 = Math.min(searchCatcher.x, r.x), y1 = Math.min(searchCatcher.y, r.y);
            var x2 = Math.max(searchCatcher.x + searchCatcher.width, r.x + r.width);
            var y2 = Math.max(searchCatcher.y + searchCatcher.height, r.y + r.height);
            r = Qt.rect(x1, y1, x2 - x1, y2 - y1);
        }
        searchCatcher.x = r.x; searchCatcher.y = r.y;
        searchCatcher.width = r.width; searchCatcher.height = r.height;
        searchCatchOn = true;
        searchCatchCheck.restart();
    }
    onSearchResultsHoveredChanged: if (searchResultsHovered) searchCatchOn = false
    Item {
        id: searchCatcher
        visible: unifiedFrame.searchCatchOn
        z: -1
        HoverHandler {
            id: searchCatcherHover
            onHoveredChanged: if (!hovered && !unifiedFrame.searchResultsHovered) unifiedFrame.searchCatchOn = false
        }
    }
    Timer {
        id: searchCatchCheck
        interval: 250
        repeat: false
        onTriggered: if (!searchCatcherHover.hovered && !unifiedFrame.searchResultsHovered) unifiedFrame.searchCatchOn = false
    }
    readonly property real islandSearchExtraH: globalState.islandSearchOpen
    ? Math.min(islandControlPageH[2], Math.max(islandSearchRowH, islandSearchResultCount * islandSearchRowH) + 40)
    : 0
    readonly property real vSearchPanelW: 440
    Spring {
        id: searchExtraSpring
        target: (unifiedFrame.islandMode && globalState.islandSearchOpen) ? unifiedFrame.islandSearchExtraH : 0
        stiffness: unifiedFrame.bulgeStiffness
        dampingRatio: unifiedFrame.bulgeDamping
        eps: 0.1
    }
    readonly property real searchExtraLive: Math.max(0, searchExtraSpring.value)
    Spring {
        id: searchWidthSpring
        target: (unifiedFrame.barVertical && unifiedFrame.islandMode && globalState.islandSearchOpen) ? unifiedFrame.vSearchPanelW + 10 : 0
        stiffness: unifiedFrame.bulgeStiffness
        dampingRatio: unifiedFrame.bulgeDamping
        eps: 0.1
    }
    readonly property bool searchDriving: islandMode && !globalState.islandControlOpen
                                          && (globalState.islandSearchOpen || searchExtraSpring.value > 0.5 || searchWidthSpring.value > 0.5)
    readonly property real vSearchFieldH: 44
    readonly property real notchVContentW: 600
    readonly property bool ncVertical: barVertical || !islandMode
    readonly property bool ncSide: !islandMode && !barVertical
    readonly property bool ccFromEnd: {
        var L = globalState.barLayoutNotch;
        return !!(L && Array.isArray(L.right) && L.right.indexOf("control") !== -1);
    }
    readonly property real ncSideW: notchVContentW + 24
    readonly property bool ncSideLeftOpen:  ncSide && globalState.ncFusedOpen && !ccFromEnd
    readonly property bool ncSideRightOpen: ncSide && globalState.ncFusedOpen && ccFromEnd
    readonly property real vIslandStripLen: topBarContent.vBarStrip.vIslandCol ? topBarContent.vBarStrip.vIslandCol.implicitHeight * barScale : islandNotchMinWidth
    property real bulgeReqAlong: 0
    readonly property real vIslandAlongLen: Math.max(vIslandAlongBase,
    bulgeReqAlong > 0 ? bulgeReqAlong + bulgeEdgeMargin * 2 : 0)
    function _vIslandPoles(w) {
        var half = Math.max(islandNotchMinWidth,
        Math.max(vIslandAlongBase, w + bulgeEdgeMargin * 2) + islandNotchPadding * 2) / 2;
        return { l: frameShape.width / 2 - half, r: frameShape.width / 2 + half };
    }
    readonly property real vIslandAlongBase: (unifiedFrame.islandMode && globalState.islandControlOpen)
    ? (topBaseH + islandControlExtraH - 18)
    : unifiedFrame.searchDriving
    ? Math.max(vIslandStripLen, searchExtraLive + vSearchFieldH + 12)
    : islandPreview.driving
    ? Math.max(vIslandStripLen, islandPreview.along + 24)
    : vIslandStripLen
    readonly property real vTopH: (!unifiedFrame.islandMode && globalState.ncFusedOpen)
    ? notchVContentW + 16
    : (unifiedFrame.islandMode && globalState.islandControlOpen)
    ? islandControlContentWidth + 18
    : unifiedFrame.searchDriving
    ? topBaseH + Math.max(0, searchWidthSpring.value)
    : islandPreview.driving
    ? topBaseH + islandPreview.depth
    : morphActive
    ? topBaseH + bulgeDepth
    : topBaseH
    property real topH: barVertical ? vTopH
    : (unifiedFrame.islandMode && globalState.islandControlOpen)
    ? topBaseH + islandControlExtraH
    : unifiedFrame.searchDriving
    ? topBaseH + searchExtraLive
    : islandPreview.driving
    ? topBaseH + islandPreview.depth
    : morphActive
    ? topBaseH + bulgeDepth
    : topBaseH
    property real bottomH: barEdges.oppBaseH

    readonly property bool barAtBottom: globalState.topBarPosition === "bottom"
    readonly property string barEdge: globalState.topBarPosition
    readonly property bool barVertical: barEdge === "left" || barEdge === "right"
    readonly property bool barAtLeft:  barEdge === "left"
    readonly property bool barAtRight: barEdge === "right"
    readonly property matrix4x4 frameMatrix: barAtLeft
    ? Qt.matrix4x4(0, 1, 0, 0,  1, 0, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
    : barAtRight
    ? Qt.matrix4x4(0, -1, 0, frameRoot.width,  1, 0, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
    : Qt.matrix4x4(1, 0, 0, 0,  0, 1, 0, 0,  0, 0, 1, 0,  0, 0, 0, 1)
    property real islandAutoHideRevealFactor: globalState.islandHiddenByAutoHide ? 0 : 1
    Behavior on islandAutoHideRevealFactor { M3NumberAnim { duration: 260 } }
    readonly property real frameTopH:       barAtBottom ? bottomH     : (topH * islandAutoHideRevealFactor)
    readonly property real frameBottomH:    barAtBottom ? (topH * islandAutoHideRevealFactor) : bottomH
    readonly property real frameBottomBaseH: barEdges.edgeSize("bottom")
    readonly property bool leftPanelEnabled: false
    property real leftW:   ncSideLeftOpen ? Math.max(ncSideW, barEdges.leftBaseW)
    : barEdges.leftBaseW
    property real rightW:  ncSideRightOpen ? Math.max(ncSideW, barEdges.rightBaseW)
    : barEdges.rightBaseW
    readonly property real rTop:    (!barAtBottom || bottomH > 0.5) ? globalState.cornerR : 0
    readonly property real rBottom: (barAtBottom || bottomH > 0.5) ? globalState.cornerR : 0

    readonly property bool islandMode: globalState.shellMode === "island"
    readonly property real islandNotchR: m3.cBar(24)
    readonly property real islandNotchPadding: 28
    readonly property real islandNotchMinWidth: 240
    readonly property var islandControlPageW: [1160, 640, 693, 1000]
    readonly property real islandControlContentWidth: (barVertical ? islandControlPageWv : islandControlPageW)[Math.min(globalState.islandControlPage, islandControlPageW.length - 1)]
    property real islandNotchHalfWidth: Math.max(
    islandNotchMinWidth,
    unifiedFrame.barVertical ? (vIslandAlongLen + islandNotchPadding * 2)
    : (unifiedFrame.islandMode && globalState.islandControlOpen)
    ? (islandControlContentWidth + islandNotchPadding * 2)
    : Math.max((topBarContent.mainRowSlot ? topBarContent.mainRowSlot.implicitWidth : islandNotchMinWidth) + islandNotchPadding * 2,
               bulgeReqAlong > 0 ? bulgeReqAlong + bulgeEdgeMargin * 2 : 0,
               islandPreview.open ? islandPreview.along + 24 : 0)
    ) / 2
    Behavior on islandNotchHalfWidth {
        enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled
                 && !(unifiedFrame.barVertical && unifiedFrame.searchDriving)
        NumberAnimation { duration: 280; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
    }
    property real islandRestHalfWidth: Math.max(islandNotchMinWidth,
    (unifiedFrame.barVertical ? vIslandStripLen : (topBarContent.mainRowSlot ? topBarContent.mainRowSlot.implicitWidth : islandNotchMinWidth)) + islandNotchPadding * 2) / 2
    Behavior on islandRestHalfWidth {
        enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled
        NumberAnimation { duration: 280; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
    }
    readonly property real islandNotchLeftX:  frameShape.width / 2 - islandNotchHalfWidth
    readonly property real islandNotchRightX: frameShape.width / 2 + islandNotchHalfWidth
    readonly property bool topEdgeIsHost:    !barAtBottom
    readonly property bool bottomEdgeIsHost:  barAtBottom
    readonly property bool topIslandOn:    islandMode && topEdgeIsHost
    readonly property bool bottomIslandOn: islandMode && bottomEdgeIsHost
    readonly property real sideRL: Math.min(globalState.cornerR, Math.max(0, leftW  - edgeBaseSize))
    readonly property real sideRR: Math.min(globalState.cornerR, Math.max(0, rightW - edgeBaseSize))
    readonly property real topLeftOuterR:     topIslandOn    ? sideRL : Math.max(rTop,    sideRL)
    readonly property real topRightOuterR:    topIslandOn    ? sideRR : Math.max(rTop,    sideRR)
    readonly property real bottomLeftOuterR:  bottomIslandOn ? sideRL : Math.max(rBottom, sideRL)
    readonly property real bottomRightOuterR: bottomIslandOn ? sideRR : Math.max(rBottom, sideRR)
    readonly property real topNotchLeftX:   topIslandOn ? islandNotchLeftX  : (leftW + topLeftOuterR)
    readonly property real topNotchRightX:  topIslandOn ? islandNotchRightX : (frameShape.width - rightW - topRightOuterR)
    readonly property real bottomNotchLeftX:  bottomIslandOn ? islandNotchLeftX  : (leftW + bottomLeftOuterR)
    readonly property real bottomNotchRightX: bottomIslandOn ? islandNotchRightX : (frameShape.width - rightW - bottomRightOuterR)

    readonly property real bulgeStiffness: 700 * m3.speed
    readonly property real bulgeDamping: Math.max(0.85, m3.sz("spatialDefault"))
    readonly property real bulgeLeftX:  bulgeLeftSpring.value
    readonly property real bulgeRightX: bulgeRightSpring.value
    readonly property real bulgeDepth:  Math.max(0, bulgeDepthSpring.value)
    readonly property real bulgeFlushLeftAmt:  Math.max(0, Math.min(1, bulgeFlushLeftSpring.value))
    readonly property real bulgeFlushRightAmt: Math.max(0, Math.min(1, bulgeFlushRightSpring.value))
    property var  bulgeOwner: null
    Spring { id: bulgeLeftSpring;  stiffness: unifiedFrame.bulgeStiffness; dampingRatio: unifiedFrame.bulgeDamping; eps: 0.05 }
    Spring { id: bulgeRightSpring; stiffness: unifiedFrame.bulgeStiffness; dampingRatio: unifiedFrame.bulgeDamping; eps: 0.05 }
    Spring { id: bulgeFlushLeftSpring;  stiffness: unifiedFrame.bulgeStiffness; dampingRatio: 1 }
    Spring { id: bulgeFlushRightSpring; stiffness: unifiedFrame.bulgeStiffness; dampingRatio: 1 }
    Spring { id: bulgeDepthSpring; stiffness: unifiedFrame.bulgeStiffness * (target > 0 ? 1 : 1.6); dampingRatio: unifiedFrame.bulgeDamping; eps: 0.05 }
    readonly property real bulgeWidthCalc: bulgeRightX - bulgeLeftX
    readonly property real bulgeJoinR: m3.cBar(18)
    readonly property real bulgeEdgeMargin: 16
    function snapBulgeClosed() {
        bulgeDepthSpring.snap(0);
        bulgeFlushLeftSpring.snap(0);
        bulgeFlushRightSpring.snap(0);
    }
    function _bulgeSpan(popup, targetDepth) {
        var w = (popup.bulgeW !== undefined) ? popup.bulgeW
        : (popup.natBulgeW !== undefined ? popup.natBulgeW : popup.width);
        if (barEdges.bhVert) { var swapT = w; w = targetDepth; targetDepth = swapT; }
        var pl = barEdges.poles(barEdges.bulgeSide);
        var side = barEdges.bulgeSide === "left" || barEdges.bulgeSide === "right";
        var leftPole = !side ? pl.l : (barEdges.sideOpenStart() ? 0 : pl.l + bulgeJoinR);
        var rightPole = !side ? pl.r : (barEdges.sideOpenEnd() ? frameShape.height : pl.r - bulgeJoinR);
        if (!unifiedFrame.barVertical && unifiedFrame.islandMode && barEdges.bulgeHost === "") {
            unifiedFrame.bulgeReqAlong = w;
            var rowW = topBarContent.mainRowSlot ? topBarContent.mainRowSlot.implicitWidth : 0;
            var half = Math.max(islandNotchMinWidth, rowW + islandNotchPadding * 2, w + bulgeEdgeMargin * 2) / 2;
            leftPole = frameShape.width / 2 - half; rightPole = frameShape.width / 2 + half;
        }
        if (unifiedFrame.barVertical && unifiedFrame.islandMode && barEdges.bulgeHost === "") {
            unifiedFrame.bulgeReqAlong = w;
            var vPoles = unifiedFrame._vIslandPoles(w);
            leftPole = vPoles.l; rightPole = vPoles.r;
        }
        return { w: w, depth: targetDepth, l: leftPole, r: rightPole };
    }
    function _applyBulge(popup, lx, rx, flushL, flushR) {
        unifiedFrame.bulgeOwner = popup;
        if (barEdges.bulgeSide === "left" || barEdges.bulgeSide === "right") {
            flushL = flushL && barEdges.sideOpenStart();
            flushR = flushR && barEdges.sideOpenEnd();
        }
        if (unifiedFrame.bulgeDepth < 0.5) {
            bulgeLeftSpring.snap(lx);
            bulgeRightSpring.snap(rx);
            bulgeFlushLeftSpring.snap(flushL ? 1 : 0);
            bulgeFlushRightSpring.snap(flushR ? 1 : 0);
        } else {
            bulgeLeftSpring.target = lx;
            bulgeRightSpring.target = rx;
            bulgeFlushLeftSpring.target = flushL ? 1 : 0;
            bulgeFlushRightSpring.target = flushR ? 1 : 0;
        }
    }
    function _finishBulge(depth) {
        if (!(depth > 0)) unifiedFrame.bulgeReqAlong = 0;
        bulgeDepthSpring.target = depth;
    }
    function _isStaleClose(popup, targetDepth) {
        return !(targetDepth > 0) && unifiedFrame.bulgeOwner !== null && unifiedFrame.bulgeOwner !== popup;
    }

    function setBulgeFrom(popup, triggerItem, targetDepth, flushSide) {
        if (_isStaleClose(popup, targetDepth)) return;
        if (targetDepth > 0 && triggerItem) {
            barEdges.claim(barEdges.hostOf(triggerItem));
            var s = _bulgeSpan(popup, targetDepth);
            targetDepth = s.depth;
            var lx, rx;
            if (flushSide === "left") { lx = s.l; rx = s.l + s.w; }
            else if (flushSide === "right") { rx = s.r; lx = s.r - s.w; }
            else {
                var px = barEdges.anchor(triggerItem);
                if (unifiedFrame.morphActive) px = (s.l + s.r) / 2;
                var halfW = s.w / 2, margin = unifiedFrame.bulgeEdgeMargin;
                var cx = Math.max(s.l + margin + halfW, Math.min(s.r - margin - halfW, px));
                lx = cx - halfW; rx = cx + halfW;
            }
            _applyBulge(popup, lx, rx, flushSide === "left", flushSide === "right");
            if (popup.bulgeW === undefined) popup.x = frameShape.mapToItem(triggerItem, lx, 0).x;
        }
        _finishBulge(targetDepth);
    }

    property real previewAnchorX: 0

    // the bar a popup hangs from: its own anchor when it has one, else the last anchored bar
    function _hostFor(popup) {
        var a = popup.anchorItem;
        return a ? barEdges.hostOf(a) : barEdges.anchorHost;
    }
    function setBulgeCentered(popup, targetDepth, host) {
        if (_isStaleClose(popup, targetDepth)) return;
        if (targetDepth > 0) {
            barEdges.claim(host !== undefined ? host : _hostFor(popup));
            var s = _bulgeSpan(popup, targetDepth);
            targetDepth = s.depth;
            var halfW = s.w / 2, margin = unifiedFrame.bulgeEdgeMargin;
            var rawCx = unifiedFrame.morphActive ? (s.l + s.r) / 2 : unifiedFrame.previewAnchorX;
            var flushL = rawCx < s.l + margin + halfW;
            var flushR = rawCx > s.r - margin - halfW;
            var lx = flushL ? s.l : flushR ? s.r - s.w : rawCx - halfW;
            var rx = flushL ? s.l + s.w : flushR ? s.r : rawCx + halfW;
            _applyBulge(popup, lx, rx, flushL, flushR);
            if (popup.bulgeW === undefined) popup.x = frameShape.mapToItem(popup.parent, lx, 0).x;
        }
        _finishBulge(targetDepth);
    }

    function setBulgeUnder(popup, triggerItem, targetDepth) {
        if (targetDepth > 0 && triggerItem) {
            unifiedFrame.previewAnchorX = barEdges.anchor(triggerItem);
            setBulgeCentered(popup, targetDepth, barEdges.hostOf(triggerItem));
        } else setBulgeCentered(popup, targetDepth);
    }

    readonly property real previewBulgeDepth: 300 * bulgeScale
    readonly property real bulgeScale: 1.2

    function shadowPathSvg(rest) {
        var p = _pathParams(rest);
        return p ? FramePath.shadowPath(p) : "";
    }
    function borderPathSvg(rest) {
        var p = _pathParams(rest);
        return p ? FramePath.borderPath(p) : "";
    }
    // pills edges draw no strip: only what grows past the bar (fused control center) shows
    function _pillsCut(v, base) { return v * Math.max(0, Math.min(1, (v - base) / 40)); }
    function _isle(rest) {
        if (rest || !globalState.barIsPills(barEdges.bulgeEdge) || !(bulgeDepth > 0.5)) return null;
        var s = barEdges.bulgeSide, off = barEdges.isleOff, d = bulgeDepth, a = bulgeLeftX, w = bulgeRightX - bulgeLeftX;
        var r = barEdges.isleRadius(barEdges.bulgeEdge), W = frameShape.width, H = frameShape.height;
        if (s === "top") return { x: a, y: frameTopH + off, w: w, h: d, r: r };
        if (s === "bottom") return { x: a, y: H - frameBottomH - off - d, w: w, h: d, r: r };
        if (s === "left") return { x: leftW + off, y: a, w: d, h: w, r: r };
        return { x: W - rightW - off - d, y: a, w: d, h: w, r: r };
    }
    function _pathParams(rest) {
        var W = frameShape.width, H = frameShape.height;
        if (!(W > 0) || !(H > 0)) return null;
        var eb = edgeBaseSize, pe = barEdges;
        var tH = (rest ? topBaseH : topH) * islandAutoHideRevealFactor, bH = rest ? pe.oppBaseH : bottomH;
        var lW = rest ? pe.leftBaseW : leftW, rW = rest ? pe.rightBaseW : rightW;
        if (globalState.barIsPills(pe.primary)) tH = _pillsCut(tH, topBaseH * islandAutoHideRevealFactor);
        if (globalState.barIsPills(pe.oppEdge)) bH = 0;
        if (globalState.barIsPills(pe.fLeftEdge)) lW = _pillsCut(lW, pe.leftBaseW);
        if (globalState.barIsPills(pe.fRightEdge)) rW = _pillsCut(rW, pe.rightBaseW);
        var isle = _isle(rest);
        return ({
            W: W, H: H, bab: barAtBottom, isl: islandMode, cR: globalState.cornerR, eb: eb,
            tH: tH, bH: bH, lW: lW, rW: rW, depth: (rest || isle || morphActive) ? 0 : bulgeDepth, bs: barEdges.bulgeSide,
            bLX: bulgeLeftX, bRX: bulgeRightX, flL: bulgeFlushLeftAmt, flR: bulgeFlushRightAmt,
            half: rest ? islandRestHalfWidth : islandNotchHalfWidth,
            joinR: bulgeJoinR, ncSide: ncSide, notchR: islandNotchR, isle: isle
        });
    }

    Behavior on topH    { enabled: !unifiedFrame.searchDriving && !islandPreview.driving && !unifiedFrame.morphActive && !globalState.barResizing; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    Behavior on bottomH { enabled: !globalState.barResizing && !barEdges.revealMoving; NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    Behavior on leftW   { enabled: !globalState.barResizing && !barEdges.revealMoving; NumberAnimation { duration: 450; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    Behavior on rightW  { enabled: !globalState.barResizing && !barEdges.revealMoving; NumberAnimation { id: rightPanelWidthAnim; duration: 480; easing.type: Easing.OutExpo } }

    // the frame sides moved (bar resize, auto-hide, fused panels): re-anchor whatever is open
    function repositionOpenBulges() {
        if (globalState.powerMenuOpen) powerMenuPopup.reposition();
        if (globalState.windowPreviewOpen && !windowPreviewPopup.inIsland) windowPreviewPopup.place();
        if (notchMediaPopup.isOpen) setBulgeUnder(notchMediaPopup, notchMediaPopup.anchorItem, notchMediaPopup.scaledDepth);
        if (notchSearchPopup.isOpen) setBulgeUnder(notchSearchPopup, notchSearchPopup.anchorItem, notchSearchPopup.scaledDepth);
        if (wsPreviewPopup.isOpen) wsPreviewPopup.reposition();
        if (netBulgePopup.isOpen) netBulgePopup.reposition();
        if (privBulgePopup.isOpen) privBulgePopup.reposition();
        if (battBulgePopup.isOpen) battBulgePopup.reposition();
        if (clipBulgePopup.isOpen) clipBulgePopup.reposition();
        if (weatherBulgePopup.isOpen) weatherBulgePopup.reposition();
        if (monBulgePopup.isOpen) monBulgePopup.reposition();
        if (clockBulgePopup.isOpen) clockBulgePopup.reposition();
    }
    onRightWChanged: repositionOpenBulges()
    onLeftWChanged: repositionOpenBulges()

    Binding {
        target: globalState
        property: "primaryBulgeHeld"
        value: (barEdges.bulgeEdge === barEdges.primary && unifiedFrame.bulgeDepth > 0.5) || islandPreview.open
    }

    HyprlandFocusGrab {
        id: bottomBarFocusGrab
        windows: [unifiedFrame]
        active: (globalState.calendarMenuOpen && globalState.leftPanelPage === 1)
        || globalState.islandSearchOpen || globalState.notchSearchOpen
        || (globalState.wifiPasswordSsid !== "" && globalState.wifiViewOpen)
        || (globalState.btPromptType !== "" && globalState.btDevicesViewOpen)
        || globalState.calEventInputFocused
        || globalState.clipEditing
        onCleared: {
            globalState.clipEditing = false;
            globalState.calEventInputFocused = false;
            globalState.islandSearchOpen = false;
            globalState.notchSearchOpen = false;
        }
        onActiveChanged: {
            if (!active && globalState.waitingForGrabRelease) {
                globalState.waitingForGrabRelease = false;
                globalState.selectCaptureTrigger++;
            }
        }
    }

    Timer {
        id: wifiPasswordFocusTimer
        interval: 120; repeat: false
        onTriggered: { var f = unifiedFrame.wifiPromptFieldRef; if (f) { f.forceActiveFocus(); f.focus = true; } }
    }
    Timer {
        id: btPromptFocusTimer
        interval: 120; repeat: false
        onTriggered: { var f = unifiedFrame.btPromptFieldRef; if (f) { f.forceActiveFocus(); f.focus = true; } }
    }

    BarEdges { id: barEdges }

    IslandPreviewGrow { id: islandPreview }

    FrameRoot { id: frameRoot; unifiedFrame: unifiedFrame }

    DesktopEmptyContextMenu { id: desktopEmptyContextMenu }

    mask: Region {
        item: globalState.frameEffectivelyHidden ? null : topBarContent
        Region { item: desktopEmptyContextMenu.open ? desktopEmptyContextMenu : null }
        Region { item: globalState.frameEffectivelyHidden ? null : bottomBarContent }
        Region { item: globalState.frameEffectivelyHidden ? null : leftPanelContent }
        Region { item: (globalState.frameEffectivelyHidden || !globalState.mediaMenuOpen) ? null : rightPanelContent }
        Region { item: (globalState.frameEffectivelyHidden || !globalState.powerMenuOpen) ? null : powerMenuPopup }
        Region { item: (globalState.frameEffectivelyHidden || !globalState.windowPreviewOpen) ? null : windowPreviewPopup }
        Region { item: (globalState.frameEffectivelyHidden || !notchMediaPopup.isOpen) ? null : notchMediaPopup }
        Region { item: (globalState.frameEffectivelyHidden || !notchSearchPopup.isOpen) ? null : notchSearchPopup }
        Region { item: (globalState.frameEffectivelyHidden || !unifiedFrame.searchCatchOn) ? null : searchCatcher }
        Region { item: (globalState.frameEffectivelyHidden || !wsPreviewPopup.isOpen) ? null : wsPreviewPopup }
        Region { item: (globalState.frameEffectivelyHidden || !netBulgePopup.isOpen) ? null : netBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !clipBulgePopup.isOpen) ? null : clipBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !privBulgePopup.isOpen) ? null : privBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !battBulgePopup.isOpen) ? null : battBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !weatherBulgePopup.isOpen) ? null : weatherBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !monBulgePopup.isOpen) ? null : monBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !clockBulgePopup.isOpen) ? null : clockBulgePopup }
        Region { item: (globalState.frameEffectivelyHidden || !globalState.ncFusedOpen) ? null : notchDimOverlay }
        Region { item: (globalState.frameEffectivelyHidden || !ncSideHitArea.active) ? null : ncSideHitArea }
        Region { item: frameRoot.extraBarsLayer.regionItem("top") }
        Region { item: frameRoot.extraBarsLayer.regionItem("bottom") }
        Region { item: frameRoot.extraBarsLayer.regionItem("left") }
        Region { item: frameRoot.extraBarsLayer.regionItem("right") }
        Region { item: frameRoot.barEditOverlay.catchers.dragItem }
        Region { item: frameRoot.barEditOverlay.catchers.gripFor("top") }
        Region { item: frameRoot.barEditOverlay.catchers.gripFor("bottom") }
        Region { item: frameRoot.barEditOverlay.catchers.gripFor("left") }
        Region { item: frameRoot.barEditOverlay.catchers.gripFor("right") }
    }

    RevealLayer {}
}
