import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Calendar bulge card: "now" section (hero, clock, date, chips) + tabs for month/day/upcoming/holidays/year
Rectangle {
    id: cx
    property bool vert: false
    property Item cal: null
    property int page: 0
    property int dir: 1
    readonly property var pageItems: [monthPage, dayPage, upPage, holPage, yearPage]
    signal step(int dir)
    signal jump(int index)
    radius: m3.cPanel(14)
    color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
    border.width: 1
    border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength * 0.65)
    Behavior on color { M3ColorAnim {} }

    property var now: new Date()
    Timer { interval: 1000; running: cx.visible; repeat: true; triggeredOnStart: true; onTriggered: cx.now = new Date() }
    readonly property int todayKeyNum: now.getFullYear() * 10000 + now.getMonth() * 100 + now.getDate()
    readonly property var loc: Qt.locale(localeCode())
    readonly property var todayEvents: { todayKeyNum; return Cx.eventsOn(globalState.calendarEvents, now.getFullYear(), now.getMonth(), now.getDate()); }
    readonly property var nextUp: {
        todayKeyNum;
        var nowMin = now.getHours() * 60 + now.getMinutes();
        var l = Cx.upcoming(globalState.calendarEvents, now, 365);
        for (var i = 0; i < l.length; i++) {
            var e = l[i];
            if (e.ev.done) continue;
            if (e.delta === 0 && e.ev.time !== "" && Cx.minutesOf(e.ev.time) < nowMin) continue;
            return e;
        }
        return null;
    }
    readonly property bool showHol: globalState.calHolidays && globalState.holidayStatus === "ok"
    readonly property var todayHol: { todayKeyNum; return showHol ? Cx.holidaysOn(globalState.holidayMap, now.getFullYear(), now.getMonth(), now.getDate()) : []; }
    readonly property var nextHol: {
        todayKeyNum;
        if (!showHol || todayHol.length) return null;
        var l = Cx.upcomingHolidays(globalState.holidayMap, now, 120, ["public"]);
        return l.length ? l[0] : null;
    }
    readonly property var pages: [
        { icon: "calendar_view_month", label: tr("cx_pg_month") },
        { icon: "event_note", label: tr("cx_pg_day") },
        { icon: "event_upcoming", label: tr("cx_pg_upcoming") },
        { icon: "flag", label: tr("cx_pg_holidays") },
        { icon: "date_range", label: tr("cx_pg_year") }
    ]

    function replay() {
        hero.kick(-160);
        var ps = [monthPage, dayPage, upPage, holPage, yearPage];
        if (ps[page]) ps[page].replay();
    }
    onPageChanged: hero.kick(dir * 50)

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real acc: 0
        property double last: 0
        onClicked: (m) => cx.step(m.button === Qt.RightButton ? -1 : 1)
        onWheel: (w) => {
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var t = Date.now();
            if (Math.abs(acc) >= 120 && t - last > 200) { cx.step(acc < 0 ? 1 : -1); last = t; acc = 0; }
        }
    }

    Item {
        id: nowBox
        x: 18
        y: cx.vert ? 16 : (cx.height - height) / 2
        width: cx.vert ? cx.width - 36 : 256
        height: chips.y + chips.height

        Rectangle {
            id: weekChip
            height: 28
            width: Math.min(nowBox.width, weekRow.implicitWidth + 22)
            radius: 14
            color: m3.cardTile
            Row {
                id: weekRow
                anchors.verticalCenter: parent.verticalCenter
                x: 9
                spacing: 4
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: "calendar_month"; size: 16; color: m3.primary }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, nowBox.width - 44)
                    text: tr("cx_week").replace("%1", Cx.isoWeek(cx.now)) + " · " + tr("cx_day_n").replace("%1", Cx.dayOfYear(cx.now))
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: m3.inkSurface
                    elide: Text.ElideRight; Marquee {}
                }
            }
        }

        CxHero {
            id: hero
            y: weekChip.height + 12
            size: cx.vert ? 110 : 122
            day: cx.now.getDate()
            monthText: cx.loc.standaloneMonthName(cx.now.getMonth(), Locale.ShortFormat)
            shapeName: Cx.dayShapes[cx.now.getDay()]
            busy: cx.todayEvents.length > 0
            onTapped: { if (cx.cal) cx.cal.goToday(); cx.jump(0); }
        }

        Column {
            id: timeCol
            x: hero.width + 14
            width: nowBox.width - x
            y: hero.y + (hero.height - height) / 2
            spacing: 2
            Row {
                id: clockRow
                spacing: 4
                scale: Math.min(1, timeCol.width / Math.max(1, implicitWidth))
                transformOrigin: Item.Left
                readonly property int h: cx.now.getHours()
                Text {
                    id: bigTime
                    text: (globalState.clockFormat24h ? (clockRow.h < 10 ? "0" : "") + clockRow.h : (clockRow.h % 12 === 0 ? 12 : clockRow.h % 12))
                          + ":" + (cx.now.getMinutes() < 10 ? "0" : "") + cx.now.getMinutes()
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(52 * globalState.fontScale); font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                    color: m3.inkSurface
                    lineHeight: 0.9
                }
                Column {
                    anchors.bottom: bigTime.bottom
                    anchors.bottomMargin: bigTime.height * 0.14
                    Text {
                        visible: !globalState.clockFormat24h
                        text: clockRow.h < 12 ? "AM" : "PM"
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.primary
                    }
                    Text {
                        text: (cx.now.getSeconds() < 10 ? "0" : "") + cx.now.getSeconds()
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                        color: m3.inkSurfaceVariant
                    }
                }
            }
            Text {
                width: Math.min(implicitWidth, parent.width)
                text: cx.loc.standaloneDayName(cx.now.getDay(), Locale.LongFormat)
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                font.capitalization: Font.Capitalize
                color: m3.primary
                elide: Text.ElideRight; Marquee {}
            }
            Text {
                text: cx.now.toLocaleDateString(cx.loc, "d MMMM yyyy")
                scale: Math.min(1, parent.width / Math.max(1, implicitWidth))
                transformOrigin: Item.Left
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurfaceVariant
            }
        }

        Flow {
            id: chips
            y: hero.y + hero.height + 12
            width: nowBox.width
            spacing: 6
            Repeater {
                model: [
                    { icon: cx.todayEvents.length ? "event_available" : "beach_access", text: cx.cal.countText(cx.todayEvents.length), act: 0 },
                    { icon: cx.nextUp ? Cx.typeIcon[cx.nextUp.ev.type] || "event" : "",
                      text: cx.nextUp ? cx.nextUp.ev.title + " · " + (cx.nextUp.delta === 0 && cx.nextUp.ev.time !== ""
                            ? Cx.timeText(cx.nextUp.ev.time, globalState.clockFormat24h) : cx.cal.relDay(cx.nextUp.delta)) : "", act: 1 },
                    { icon: cx.todayHol.length ? Cx.holidayIcon[cx.todayHol[0].k] || "flag" : "flag",
                      text: cx.todayHol.length ? cx.todayHol[0].n : cx.nextHol ? cx.nextHol.n + " · " + cx.cal.relDay(cx.nextHol.delta) : "",
                      act: 2, hot: cx.todayHol.length > 0 && cx.todayHol[0].k === "public" }
                ]
                Rectangle {
                    id: chip
                    required property var modelData
                    visible: modelData.text !== ""
                    height: 28
                    width: Math.min(nowBox.width, chipRow.implicitWidth + 20)
                    radius: m3.cCtl(10)
                    color: chip.modelData.hot ? m3.tertiaryContainer : "transparent"
                    border.width: chip.modelData.hot ? 0 : 1
                    border.color: m3.outlineVariant
                    StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: chipMa.containsMouse; pressed: chipMa.pressed }
                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 5
                        EIcon { anchors.verticalCenter: parent.verticalCenter; name: chip.modelData.icon; size: 15
                                color: chip.modelData.hot ? m3.inkTertiaryContainer : chip.modelData.act === 2 ? m3.tertiary : chip.modelData.act ? m3.primary : m3.inkSurfaceVariant }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, nowBox.width - 44)
                            text: chip.modelData.text
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                            color: chip.modelData.hot ? m3.inkTertiaryContainer : m3.inkSurface
                            elide: Text.ElideRight; Marquee {}
                        }
                    }
                    MouseArea {
                        id: chipMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!cx.cal) return;
                            if (chip.modelData.act === 2) { if (cx.todayHol.length) { cx.cal.goToday(); cx.jump(1); } else cx.jump(3); }
                            else if (chip.modelData.act && cx.nextUp) cx.cal.openDay(cx.nextUp.y, cx.nextUp.m, cx.nextUp.d);
                            else { cx.cal.goToday(); cx.jump(1); }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: pane
        x: cx.vert ? 18 : nowBox.x + nowBox.width + 22
        y: cx.vert ? nowBox.y + nowBox.height + 14 : 18
        width: cx.width - x - 18
        height: cx.height - y - 18

        WxTabs {
            id: tabs
            width: pane.width
            height: 40
            model: cx.pages
            current: cx.page
            onPick: (i) => cx.jump(i)
        }
        Item {
            id: pagesBox
            y: tabs.height + 14
            width: pane.width
            height: pane.height - y
            clip: true
            CxMonthPage    { id: monthPage; index: 0; current: cx.page; vert: cx.vert; cal: cx.cal; now: cx.now; onOpenDay: cx.jump(1) }
            CxDayPage      { id: dayPage;   index: 1; current: cx.page; vert: cx.vert; cal: cx.cal; now: cx.now }
            CxUpcomingPage { id: upPage;    index: 2; current: cx.page; vert: cx.vert; cal: cx.cal; now: cx.now }
            CxHolidaysPage { id: holPage;   index: 3; current: cx.page; vert: cx.vert; cal: cx.cal; now: cx.now }
            CxYearPage     { id: yearPage;  index: 4; current: cx.page; vert: cx.vert; cal: cx.cal; now: cx.now; onPickMonth: cx.jump(0) }
        }
    }
}
