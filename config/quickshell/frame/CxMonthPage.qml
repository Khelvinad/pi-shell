import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Month grid with a gliding selection pill; wheel changes month, second click opens the day
WxPage {
    id: mp
    property bool vert: false
    property Item cal: null
    property var now: new Date()
    signal openDay()

    readonly property int vy: cal ? cal.viewY : 2000
    readonly property int vm: cal ? cal.viewM : 0
    readonly property var loc: Qt.locale(localeCode())
    readonly property int firstDow: loc.firstDayOfWeek % 7
    readonly property var cells: Cx.matrix(vy, vm, firstDow)
    readonly property var marks: Cx.monthMarks(globalState.calendarEvents, vy, vm)
    readonly property var marksPrev: Cx.monthMarks(globalState.calendarEvents, vm === 0 ? vy - 1 : vy, (vm + 11) % 12)
    readonly property var marksNext: Cx.monthMarks(globalState.calendarEvents, vm === 11 ? vy + 1 : vy, (vm + 1) % 12)
    readonly property bool onToday: cal && cal.selY === now.getFullYear() && cal.selM === now.getMonth() && cal.selD === now.getDate()
                                    && vy === now.getFullYear() && vm === now.getMonth()
    readonly property real footH: vert ? 92 : 0
    readonly property bool showHol: globalState.calHolidays && globalState.holidayStatus !== "off"
    readonly property real stripH: showHol ? 30 : 0
    readonly property var hol: Cx.monthHolidays(globalState.holidayMap, vy, vm)
    readonly property var holPrev: Cx.monthHolidays(globalState.holidayMap, vm === 0 ? vy - 1 : vy, (vm + 11) % 12)
    readonly property var holNext: Cx.monthHolidays(globalState.holidayMap, vm === 11 ? vy + 1 : vy, (vm + 1) % 12)
    function holFor(c) {
        if (c.inMonth) return hol[c.d] || "";
        return (c.m === (vm + 11) % 12 ? holPrev : holNext)[c.d] || "";
    }

    function marksFor(c) {
        if (c.inMonth) return marks[c.d] || [];
        return (c.m === (vm + 11) % 12 ? marksPrev : marksNext)[c.d] || [];
    }

    Item {
        id: head
        width: mp.width
        height: 36
        opacity: mp.st(0)
        Text {
            id: title
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, navRow.x - 12)
            text: mp.loc.standaloneMonthName(mp.vm, Locale.LongFormat) + " " + mp.vy
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(18 * globalState.fontScale); font.weight: Font.Bold
            font.capitalization: Font.Capitalize
            color: titleMa.containsMouse ? m3.primary : m3.inkSurface
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            elide: Text.ElideRight
            MouseArea { id: titleMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (mp.cal) mp.cal.goTo(4) }
        }
        Row {
            id: navRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Rectangle {
                id: todayPill
                anchors.verticalCenter: parent.verticalCenter
                Spring { id: tpS; token: "spatialFast"; target: mp.onToday ? 0 : 1 }
                width: (todayRow.implicitWidth + 24) * Math.max(0, tpS.value)
                height: 36
                radius: 18
                visible: width > 2
                clip: true
                color: m3.secondaryContainer
                StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSecondaryContainer; hovered: tpMa.containsMouse; pressed: tpMa.pressed }
                Row {
                    id: todayRow
                    anchors.centerIn: parent
                    spacing: 4
                    EIcon { anchors.verticalCenter: parent.verticalCenter; name: "today"; size: 18; color: m3.inkSecondaryContainer }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tr("cx_today")
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkSecondaryContainer
                    }
                }
                MouseArea { id: tpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (mp.cal) mp.cal.goToday() }
            }
            CxIconBtn { icon: "chevron_left"; onClicked: if (mp.cal) mp.cal.shiftMonth(-1) }
            CxIconBtn { icon: "chevron_right"; onClicked: if (mp.cal) mp.cal.shiftMonth(1) }
        }
    }

    Row {
        id: wkRow
        y: head.height + 8
        opacity: mp.st(1)
        Repeater {
            model: 7
            Text {
                required property int index
                readonly property int dow: (mp.firstDow + index) % 7
                width: mp.width / 7
                horizontalAlignment: Text.AlignHCenter
                text: mp.loc.standaloneDayName(dow, Locale.NarrowFormat)
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                color: dow === 0 || dow === 6 ? m3.tertiary : m3.inkSurfaceVariant
            }
        }
    }

    Item {
        id: grid
        y: wkRow.y + wkRow.height + 4
        width: mp.width
        height: mp.height - y - (mp.footH > 0 ? mp.footH + 10 : 0) - (mp.stripH > 0 ? mp.stripH + 8 : 0)
        readonly property real cw: width / 7
        readonly property real ch: height / 6

        Spring { id: slideS; token: "spatialDefault"; target: 0 }
        Spring { id: fadeS; token: "effectsDefault"; target: 1 }
        Connections {
            target: mp
            function onVmChanged() { mp.monthSwap(); }
            function onVyChanged() { mp.monthSwap(); }
        }
        transform: Translate { x: slideS.value }
        opacity: Math.max(0, Math.min(1, fadeS.value))

        readonly property int selIdx: {
            if (!mp.cal) return -1;
            for (var i = 0; i < mp.cells.length; i++) {
                var c = mp.cells[i];
                if (c.y === mp.cal.selY && c.m === mp.cal.selM && c.d === mp.cal.selD) return i;
            }
            return -1;
        }
        readonly property real pillD: Math.min(cw, ch) - 6
        Spring { id: pillXS; token: "spatialFast"; target: grid.selIdx < 0 ? 0 : (grid.selIdx % 7) * grid.cw + (grid.cw - grid.pillD) / 2 }
        Spring { id: pillYS; token: "spatialFast"; target: grid.selIdx < 0 ? 0 : Math.floor(grid.selIdx / 7) * grid.ch + (grid.ch - grid.pillD) / 2 }
        Spring { id: selPop; token: "spatialFast"; target: 1 }
        onSelIdxChanged: { selPop.snap(0.7); selPop.target = 1; }
        Rectangle {
            visible: grid.selIdx >= 0
            x: pillXS.value; y: pillYS.value
            width: grid.pillD; height: grid.pillD
            radius: m3.cCtl(width * 0.36)
            scale: selPop.value
            color: m3.primary
            opacity: mp.st(2)
        }

        Repeater {
            model: mp.cells
            CxDayCell {
                required property var modelData
                required property int index
                info: modelData
                x: (index % 7) * grid.cw
                y: Math.floor(index / 7) * grid.ch
                width: grid.cw; height: grid.ch
                reveal: mp.st(2 + Math.floor(index / 7) * 0.5)
                marks: mp.marksFor(modelData)
                holiday: mp.holFor(modelData)
                today: modelData.y === mp.now.getFullYear() && modelData.m === mp.now.getMonth() && modelData.d === mp.now.getDate()
                selected: index === grid.selIdx
                onPicked: {
                    if (!mp.cal) return;
                    if (selected) { mp.openDay(); return; }
                    mp.cal.select(modelData.y, modelData.m, modelData.d);
                }
                onOpened: if (mp.cal) { mp.cal.select(modelData.y, modelData.m, modelData.d); mp.openDay(); }
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            property real acc: 0
            property double last: 0
            onWheel: (w) => {
                acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                var t = Date.now();
                if (Math.abs(acc) >= 120 && t - last > 160) { if (mp.cal) mp.cal.shiftMonth(acc < 0 ? 1 : -1); last = t; acc = 0; }
            }
        }
    }
    function monthSwap() {
        var d = cal ? cal.monthDir : 1;
        slideS.snap(d * 36); slideS.target = 0;
        fadeS.snap(0.2); fadeS.target = 1;
    }

    CxHolidayStrip {
        visible: mp.showHol
        y: grid.y + grid.height + 8
        width: mp.width
        height: mp.stripH
        opacity: mp.st(4)
        cal: mp.cal
        vy: mp.vy
        vm: mp.vm
    }

    // selected-day summary (vertical card only)
    CxDaySummary {
        visible: mp.vert
        y: mp.height - height
        width: mp.width
        height: mp.footH
        opacity: mp.st(5)
        cal: mp.cal
        now: mp.now
        onOpen: mp.openDay()
    }
}
