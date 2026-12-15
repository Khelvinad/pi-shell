import QtQuick
import Quickshell.Services.Notifications
import ".."
import "../ui"
import "../widgets"
import "../settings"
import "../panels"
import "../leftpanel"
import "../rightpanel"
import "../controlcenter"
import "../bar"

Item {
    id: frameRoot
    property alias topBarContent: topBarContent
    property alias rightPanelContent: rightPanelContent
    property alias notchDimOverlay: notchDimOverlay
    property alias leftPanelContent: leftPanelContent
    property alias bottomBarContent: bottomBarContent
    property alias battBulgePopup: battBulgePopup
    property alias weatherBulgePopup: weatherBulgePopup
    property alias monBulgePopup: monBulgePopup
    property alias clockBulgePopup: clockBulgePopup
    property alias clipBulgePopup: clipBulgePopup
    property alias frameShape: frameShape
    property alias netBulgePopup: netBulgePopup
    property alias notchMediaPopup: notchMediaPopup
    property alias notchSearchPopup: notchSearchPopup
    property alias powerMenuPopup: powerMenuPopup
    property alias privBulgePopup: privBulgePopup
    property alias wsPreviewPopup: wsPreviewPopup
    property alias windowPreviewPopup: windowPreviewPopup
    property alias frameBorder: frameBorder
    property alias ccGridComp: topBarContent.ccGridComp
    property alias ccMediaCardComp: topBarContent.ccMediaCardComp
    property alias ccTrayComp: topBarContent.ccTrayComp
    property alias perfMorphComp: topBarContent.perfMorphComp
    property alias cavaTimer: rightPanelContent.cavaTimer
    property alias islandAutoHideHideTimer: topBarContent.islandAutoHideHideTimer
    property alias islandControlLoader: topBarContent.islandControlLoader
    property alias mediaPanel: rightPanelContent.mediaPanel
    property alias ncSideHitArea: ncSideHitArea
    property alias extraBarsLayer: extraBarsLayer
    property alias barEditOverlay: barEditOverlay
    property alias ncSideHitHover: ncSideHitHover
    property alias topBarHover: topBarContent.topBarHover
    required property var unifiedFrame
    width:  unifiedFrame.contentW
    height: unifiedFrame.contentH
    scale:  unifiedFrame.zoomK
    transformOrigin: Item.TopLeft
    opacity: (globalState.frameEffectivelyHidden || globalState.profileFrameFade) ? 0 : 1
    Behavior on opacity { M3NumberAnim { duration: globalState.profileFrameAnim ? 300 : 220 } }

    FrameBorder { id: frameBorder }

    FrameShape { id: frameShape }

    TopBar { id: topBarContent }

    ExtraBarsLayer { id: extraBarsLayer }

    Item {
        id: ncSideHitArea
        readonly property bool active: unifiedFrame.ncSide && globalState.ncFusedOpen
        width: !unifiedFrame.ncSide ? 0 : (unifiedFrame.ccFromEnd ? unifiedFrame.rightW : unifiedFrame.leftW)
        height: parent.height
        x: unifiedFrame.ccFromEnd ? parent.width - width : 0
        y: 0
        HoverHandler { id: ncSideHitHover }
    }
    Timer {
        id: ncSideDebugTimer
        interval: 700
        onTriggered: console.log("[ncSide] bar x:", topBarContent.x, "width:", topBarContent.width,
        "| row width:", topBarContent.topBarMainRow.width, "implicit:", topBarContent.topBarMainRow.implicitWidth, "| column x:", topBarContent.topBarColumn.x, "| right group x:", topBarContent.barGroupRight.mapToItem(null, 0, 0).x,
        "| left group x:", topBarContent.barGroupLeft.mapToItem(null, 0, 0).x)
    }
    Connections {
        target: globalState
        function onNotchControlOpenChanged() { if (unifiedFrame.ncSide) ncSideDebugTimer.restart(); }
    }

    Rectangle {
        id: notchDimOverlay
        x: unifiedFrame.barVertical ? (unifiedFrame.barAtLeft ? unifiedFrame.topH : 0) : 0
        width: unifiedFrame.barVertical ? Math.max(0, parent.width - unifiedFrame.topH) : parent.width
        height: unifiedFrame.barVertical ? parent.height : Math.max(0, parent.height - unifiedFrame.topH)
        y: unifiedFrame.barVertical ? 0 : (unifiedFrame.barAtBottom ? 0 : unifiedFrame.topH)
        color: "transparent"
        property bool active: !unifiedFrame.islandMode && globalState.ncFusedOpen
        visible: active
        MouseArea {
            anchors.fill: parent
            enabled: notchDimOverlay.active
            onClicked: globalState.notchControlOpen = false
        }
    }


    LeftPanel { id: leftPanelContent }

    RightPanel { id: rightPanelContent }

    Item {
        id: controlPopoverKeys
        focus: globalState.mediaMenuOpen
        Keys.onEscapePressed: (event) => {
            event.accepted = true
            globalState.mediaMenuOpen = false
        }
        Connections {
            target: globalState
            function onMediaMenuOpenChanged() {
                if (globalState.mediaMenuOpen) controlPopoverKeys.forceActiveFocus()
            }
        }
    }

    Item {
        id: bottomBarContent
        anchors.left: parent.left; anchors.right: parent.right
        height: unifiedFrame.bottomH
        y: unifiedFrame.barAtBottom ? 0 : (parent.height - height)

        Rectangle {
            id: bottomBarBg
            anchors.fill: parent
            color: "transparent"
        }
    }
    NotchMediaPopup { id: notchMediaPopup }

    PowerMenuPopup { id: powerMenuPopup }

    NotchSearchPopup { id: notchSearchPopup }

    WorkspacePreviewPopup { id: wsPreviewPopup }

    NetworkBulgePopup { id: netBulgePopup }


    PrivacyBulgePopup { id: privBulgePopup }

    BatteryBulgePopup { id: battBulgePopup }
    WeatherBulgePopup { id: weatherBulgePopup }
    MonitorBulgePopup { id: monBulgePopup }
    ClockBulgePopup { id: clockBulgePopup }

    ClipBulgePopup { id: clipBulgePopup }

    WindowPreviewPopup { id: windowPreviewPopup }

    BarEditOverlay { id: barEditOverlay }
}
