import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Wi-Fi bar button: hover shows the network bulge, click opens settings; optional activity arrows and Mbps
Item {
    id: wifiBtn
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    readonly property bool showArrows: globalState.wifiShowArrows
    readonly property bool showSpeed: globalState.wifiShowSpeed
    // KB/s above this counts as activity (filters background chatter)
    readonly property real activeKBps: 2
    readonly property bool downActive: globalState.netDownKBps > activeKBps
    readonly property bool upActive: globalState.netUpKBps > activeKBps
    readonly property color litColor: pal.primary
    readonly property color idleColor: ga(pal.colorOnSurfVar, 0.32)
    readonly property int speedPx: Math.max(7, Math.round((vert ? 8 : 9) * globalState.fontScale))

    function mbps(kbps) { return kbps * 1024 * 8 / 1e6; }
    function fmtLong(kbps) {
        var m = mbps(kbps);
        return (m >= 100 ? m.toFixed(0) : m >= 10 ? m.toFixed(1) : m.toFixed(2)) + " Mbps";
    }
    function fmtShort(kbps) {
        var m = mbps(kbps);
        return m >= 10 ? m.toFixed(0) : m.toFixed(1);
    }

    Layout.alignment: Qt.AlignCenter
    visible: globalState.barModules.wifi
    implicitWidth: vert ? 28 : Math.max(28, wifiGrid.implicitWidth + (showSpeed ? 14 : 8))
    implicitHeight: vert ? Math.max(28, wifiGrid.implicitHeight + 8) : 28
    width: implicitWidth; height: implicitHeight
    EBarSlot { anchors.fill: parent; active: netBulgePopup.isOpen && globalState.netBulgeKind === "wifi" && netBulgePopup.trigger === wifiBtn; hovered: wifiBtnHover.hovered }

    GridLayout {
        id: wifiGrid
        anchors.centerIn: parent
        flow: wifiBtn.vert ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: wifiBtn.vert ? 3 : 1
        columns: wifiBtn.vert ? 1 : 3
        rowSpacing: 2; columnSpacing: 4
        opacity: globalState.glassMode ? 0.88 : 1.0

        // Rate: ↓ download over ↑ upload
        GridLayout {
            id: speedCol
            visible: wifiBtn.showSpeed
            Layout.alignment: Qt.AlignCenter
            columns: 2; rowSpacing: -1; columnSpacing: 2
            NetTri { up: false; fill: wifiBtn.downActive ? wifiBtn.litColor : wifiBtn.idleColor; Layout.alignment: Qt.AlignVCenter; Behavior on fill { M3ColorAnim {} } }
            Text {
                Layout.preferredWidth: wifiBtn.vert ? -1 : longMetrics.width
                horizontalAlignment: Text.AlignRight
                text: wifiBtn.vert ? wifiBtn.fmtShort(globalState.netDownKBps) : wifiBtn.fmtLong(globalState.netDownKBps)
                font.family: globalState.fontSecondary; font.pixelSize: wifiBtn.speedPx; font.weight: Font.Medium
                font.features: { "tnum": 1 }
                color: pal.colorOnSurfVar
            }
            NetTri { up: true; fill: wifiBtn.upActive ? wifiBtn.litColor : wifiBtn.idleColor; Layout.alignment: Qt.AlignVCenter; Behavior on fill { M3ColorAnim {} } }
            Text {
                Layout.preferredWidth: wifiBtn.vert ? -1 : longMetrics.width
                horizontalAlignment: Text.AlignRight
                text: wifiBtn.vert ? wifiBtn.fmtShort(globalState.netUpKBps) : wifiBtn.fmtLong(globalState.netUpKBps)
                font.family: globalState.fontSecondary; font.pixelSize: wifiBtn.speedPx; font.weight: Font.Medium
                font.features: { "tnum": 1 }
                color: pal.colorOnSurfVar
            }
            // Vertical bars have no room for the unit on each line
            Text {
                visible: wifiBtn.vert
                Layout.columnSpan: 2
                Layout.alignment: Qt.AlignHCenter
                text: "Mbps"
                font.family: globalState.fontSecondary; font.pixelSize: Math.max(6, wifiBtn.speedPx - 1)
                color: ga(pal.colorOnSurfVar, 0.7)
            }
        }
        TextMetrics {
            id: longMetrics
            font.family: globalState.fontSecondary; font.pixelSize: wifiBtn.speedPx; font.weight: Font.Medium
            text: "88.88 Mbps"
        }

        FadeIcon {
            Layout.alignment: Qt.AlignCenter
            text: globalState.wifiIcon
            font.family: "Material Symbols Rounded"; font.pixelSize: 15
            color: !globalState.netWifiEnabled ? pal.muted
                 : (globalState.netWifi !== "" && !globalState.netOnline) ? pal.error
                 : pal.primary
            Behavior on color { M3ColorAnim {} }
        }

        // Activity arrows: stacked beside the icon, side by side under it on vertical bars
        Grid {
            visible: wifiBtn.showArrows
            Layout.alignment: Qt.AlignCenter
            columns: wifiBtn.vert ? 2 : 1
            spacing: 2
            NetTri { up: true;  fill: wifiBtn.upActive ? wifiBtn.litColor : wifiBtn.idleColor; Behavior on fill { M3ColorAnim {} } }
            NetTri { up: false; fill: wifiBtn.downActive ? wifiBtn.litColor : wifiBtn.idleColor; Behavior on fill { M3ColorAnim {} } }
        }
    }
    HoverHandler {
        id: wifiBtnHover
        onHoveredChanged: {
            if (hovered) netBulgePopup.showFor("wifi", parent);
            else netBulgePopup.scheduleClose();
        }
    }
    MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        onClicked: netBulgePopup.openSettings()
    }
}
