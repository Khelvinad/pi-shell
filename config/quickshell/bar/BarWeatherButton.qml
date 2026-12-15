import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"

// Bar module: weather icon + temperature; hover/click opens the weather card bulge, scroll rotates its pages
Item {
    id: weatherBtn
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    property alias btnHover: weatherBtnHover
    visible: globalState.barModules.weather
    Layout.alignment: Qt.AlignCenter
    implicitWidth: vert ? 28 : weatherRow.implicitWidth + 16
    implicitHeight: vert ? weatherRow.implicitHeight + 8 : 28
    readonly property bool isDay: { var h = new Date().getHours(); return h >= 6 && h < 19; }
    readonly property bool cloudy: {
        var d = globalState.weatherDesc.toLowerCase();
        return d !== "" && d.indexOf("clear") < 0 && d.indexOf("sunny") < 0 && d.indexOf("despejado") < 0 && d.indexOf("soleado") < 0;
    }
    EBarSlot { anchors.fill: parent; active: weatherBulgePopup.isOpen && weatherBulgePopup.anchorItem === weatherBtn; hovered: weatherBtnHover.hovered; restRadius: m3.cBar(14) }

    GridLayout {
        id: weatherRow
        anchors.centerIn: parent
        columns: weatherBtn.vert ? 1 : 2
        rowSpacing: 0
        columnSpacing: 4
        opacity: globalState.glassMode ? 0.88 : 1.0
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: weatherBtn.cloudy ? (weatherBtn.isDay ? "" : "") : (weatherBtn.isDay ? "" : "")
            font.family: "Material Symbols Rounded"; font.pixelSize: 16
            color: pal.primary
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: globalState.weatherTemp !== "" ? globalState.weatherTemp + "°" : "—"
            font.family: globalState.fontSecondary; font.pixelSize: Math.round((weatherBtn.vert ? 10 : 15) * globalState.fontScale); font.weight: Font.Medium
            color: pal.colorOnSurfVar
        }
    }
    HoverHandler {
        id: weatherBtnHover
        onHoveredChanged: {
            if (globalState.desktopEditMode) return;
            if (hovered) { weatherBulgePopup.trigger = weatherBtn; weatherBulgePopup.show(); }
            else weatherBulgePopup.scheduleClose();
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property real acc: 0
        property double last: 0
        onClicked: if (!globalState.desktopEditMode) { weatherBulgePopup.trigger = weatherBtn; weatherBulgePopup.show(); }
        // Scroll rotates the bulge card's pages (opening it first if needed)
        onWheel: (w) => {
            if (globalState.desktopEditMode) return;
            weatherBulgePopup.trigger = weatherBtn;
            if (!weatherBulgePopup.isOpen) { weatherBulgePopup.show(); acc = 0; return; }
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var now = Date.now();
            if (Math.abs(acc) >= 120 && now - last > 180) { weatherBulgePopup.step(acc < 0 ? 1 : -1); last = now; acc = 0; }
        }
    }
}
