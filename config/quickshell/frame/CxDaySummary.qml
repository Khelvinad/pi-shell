import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Selected-day tile under the month grid: date, event count, first titles; opens the day page
Rectangle {
    id: sum
    property Item cal: null
    property var now: new Date()
    signal open()
    radius: m3.cWidget(22)
    color: pub ? m3.tertiaryContainer : m3.cardTile
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    readonly property var evs: cal ? Cx.eventsOn(globalState.calendarEvents, cal.selY, cal.selM, cal.selD) : []
    readonly property var hols: cal ? Cx.holidaysOn(globalState.holidayMap, cal.selY, cal.selM, cal.selD) : []
    readonly property bool pub: hols.length > 0 && hols[0].k === "public"
    readonly property int delta: cal ? Cx.daysBetween(Cx.dayStart(now.getFullYear(), now.getMonth(), now.getDate()), Cx.dayStart(cal.selY, cal.selM, cal.selD)) : 0
    StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: sumMa.containsMouse; pressed: sumMa.pressed }
    MouseArea { id: sumMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sum.open() }

    Column {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: addBtn.x - x - 10
        spacing: 2
        Text {
            width: parent.width
            text: sum.cal ? new Date(sum.cal.selY, sum.cal.selM, sum.cal.selD).toLocaleDateString(Qt.locale(localeCode()), "dddd d MMMM") : ""
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Bold
            font.capitalization: Font.Capitalize
            color: sum.pub ? m3.inkTertiaryContainer : m3.inkSurface
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: (Math.abs(sum.delta) <= 1 ? sum.cal.relDay(sum.delta) + " · " : "") + sum.cal.countText(sum.evs.length)
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: sum.pub ? m3.inkTertiaryContainer : m3.primary
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: sum.evs.length > 0 || sum.hols.length > 0
            text: sum.hols.map(function (h) { return h.n; }).concat(sum.evs.map(function (e) { return e.title; })).join(" · ")
            textFormat: Text.PlainText
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            font.weight: sum.hols.length ? Font.Medium : Font.Normal
            color: sum.pub ? m3.inkTertiaryContainer : m3.inkSurfaceVariant
            elide: Text.ElideRight
        }
    }
    CxIconBtn {
        id: addBtn
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 44
        primary: true
        icon: "add"
        onClicked: sum.open()
    }
}
