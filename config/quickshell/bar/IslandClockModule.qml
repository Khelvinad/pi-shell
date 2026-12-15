import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

// Bar clock: time + date; hover / click opens the calendar card bulge, scroll rotates its pages

Item {
    id: islandClockModule
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    property alias btnHover: clockBtnHover
    visible: globalState.barModules.clock
    implicitWidth: islandClockModule.vert ? Math.max(28, vClockCol.implicitWidth) : islandClockCol.implicitWidth
    implicitHeight: islandClockModule.vert ? vClockCol.implicitHeight + 4 : 36
    Layout.alignment: Qt.AlignCenter

    property string timeText: "--:--"
    property string dateText: ""
    property string vHour: "--"
    property string vMin: "--"
    property string vAmPm: ""
    function refresh() {
        var d = new Date();
        var h = d.getHours();
        var m = d.getMinutes();
        var mm = (m < 10 ? "0" : "") + m;
        islandClockModule.vMin = mm;
        if (globalState.clockFormat24h) {
            islandClockModule.vHour = (h < 10 ? "0" : "") + h;
            islandClockModule.vAmPm = "";
        } else {
            var vh12 = h % 12;
            if (vh12 === 0) vh12 = 12;
            islandClockModule.vHour = (vh12 < 10 ? "0" : "") + vh12;
            islandClockModule.vAmPm = h >= 12 ? "PM" : "AM";
        }
        if (globalState.clockFormat24h) {
            var hh = (h < 10 ? "0" : "") + h;
            islandClockModule.timeText = hh + ":" + mm;
        } else {
            var ampm = h >= 12 ? "PM" : "AM";
            var h12  = h % 12;
            if (h12 === 0) h12 = 12;
            islandClockModule.timeText = h12 + ":" + mm + " " + ampm;
        }
        islandClockModule.dateText = d.toLocaleDateString(Qt.locale(localeCode()), "d MMM");
    }
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true
        running: islandClockModule.visible
        onTriggered: islandClockModule.refresh()
    }
    Connections {
        target: globalState
        function onClockFormat24hChanged() { islandClockModule.refresh(); }
    }

    // horizontal: the slot reaches past the text (pills bars draw the slot on the pill itself)
    EBarSlot {
        id: clockSlot
        readonly property real padX: islandClockModule.vert || pills ? 0 : 8
        anchors.fill: parent
        anchors.leftMargin: -padX
        anchors.rightMargin: -padX
        active: clockBulgePopup.isOpen && clockBulgePopup.anchorItem === islandClockModule
        hovered: clockBtnHover.hovered
        restRadius: m3.cBar(14)
    }
    HoverHandler {
        id: clockBtnHover
        onHoveredChanged: {
            if (globalState.desktopEditMode) return;
            if (hovered) { clockBulgePopup.trigger = islandClockModule; clockBulgePopup.show(); }
            else clockBulgePopup.scheduleClose();
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property real acc: 0
        property double last: 0
        onClicked: if (!globalState.desktopEditMode) { clockBulgePopup.trigger = islandClockModule; clockBulgePopup.show(); }
        onWheel: (w) => {
            if (globalState.desktopEditMode) return;
            clockBulgePopup.trigger = islandClockModule;
            if (!clockBulgePopup.isOpen) { clockBulgePopup.show(); acc = 0; return; }
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var now = Date.now();
            if (Math.abs(acc) >= 120 && now - last > 180) { clockBulgePopup.step(acc < 0 ? 1 : -1); last = now; acc = 0; }
        }
    }

    Column {
        id: vClockCol
        visible: islandClockModule.vert
        anchors.centerIn: parent
        spacing: -3
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: islandClockModule.vHour
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Bold
            color: pal.colorOnSurface
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: islandClockModule.vMin
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Medium
            color: pal.primary
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: islandClockModule.vAmPm !== ""
            text: islandClockModule.vAmPm
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
    }
    Column {
        id: islandClockCol
        visible: !islandClockModule.vert
        anchors.centerIn: parent
        spacing: -1
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: islandClockModule.timeText
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(20 * globalState.fontScale); font.weight: Font.DemiBold
            color: pal.colorOnSurface
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: islandClockModule.dateText
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
    }
}
