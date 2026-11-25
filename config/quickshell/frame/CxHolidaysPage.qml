import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// A year's country holidays: country chip, year nav, next day off, stats, list by month
WxPage {
    id: hp
    property bool vert: false
    property Item cal: null
    property var now: new Date()
    property int yy: 2000
    onShownChanged: if (shown) { yy = cal ? cal.viewY : now.getFullYear(); scrollT.restart(); }
    // twice: rows with a month label are taller, so the first jump lands on estimated heights
    Timer { id: scrollT; interval: 30; property int n: 0; onTriggered: { hp.scrollToNext(); if (++n < 2) restart(); else n = 0; } }

    readonly property string status: globalState.holidayStatus
    readonly property bool ready: globalState.calHolidays && status === "ok"
    readonly property int dayNum: now.getFullYear() * 400 + now.getMonth() * 32 + now.getDate()
    readonly property var rows: {
        dayNum;
        var l = ready ? Cx.yearHolidays(globalState.holidayMap, yy, now) : [];
        for (var i = 0; i < l.length; i++) l[i].first = i === 0 || l[i - 1].m !== l[i].m;
        return l;
    }
    readonly property int offCount: rows.filter(function (r) { return r.k === "public"; }).length
    readonly property int offLeft: rows.filter(function (r) { return r.k === "public" && r.delta >= 0; }).length
    readonly property var next: {
        dayNum;
        if (!ready) return null;
        var l = Cx.upcomingHolidays(globalState.holidayMap, now, 366, ["public"]);
        return l.length ? l[0] : null;
    }
    readonly property var loc: Qt.locale(localeCode())

    function scrollToNext() {
        for (var i = 0; i < rows.length; i++) if (rows[i].delta >= 0) { list.positionViewAtIndex(i, ListView.Beginning); return; }
        list.positionViewAtEnd();
    }
    property real yearDir: 1
    function shiftYear(n) { yy += n; yfade.snap(0.2); yfade.target = 1; yslide.snap(n * 30); yslide.target = 0; scrollT.restart(); }
    Spring { id: yfade; token: "effectsDefault"; target: 1 }
    Spring { id: yslide; token: "spatialDefault"; target: 0 }

    Item {
        id: head
        width: hp.width
        height: 36
        opacity: hp.st(0)
        visible: globalState.calHolidays
        Rectangle {
            id: country
            anchors.verticalCenter: parent.verticalCenter
            height: 36
            width: Math.min(nav.x - 10, cRow.implicitWidth + 18)
            radius: 18
            color: m3.tertiaryContainer
            StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkTertiaryContainer; hovered: cMa.containsMouse; pressed: cMa.pressed }
            Row {
                id: cRow
                x: 5
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(26, ccText.implicitWidth + 10); height: 26
                    radius: m3.cCtl(9)
                    color: m3.tertiary
                    Text {
                        id: ccText
                        anchors.centerIn: parent
                        text: globalState.holidayCc !== "" ? globalState.holidayCc : "··"
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Black
                        font.letterSpacing: 0.6
                        color: m3.inkTertiary
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -1
                    Text {
                        width: Math.min(implicitWidth, nav.x - 80)
                        text: globalState.holidayCountry !== "" ? globalState.holidayCountry : tr("cx_hol_country")
                        elide: Text.ElideRight
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                        color: m3.inkTertiaryContainer
                    }
                    Text {
                        width: Math.min(implicitWidth, nav.x - 80)
                        text: globalState.holidayQueryCc === "auto" ? tr("cx_hol_by_ip") : tr("cx_hol_by_region")
                        elide: Text.ElideRight
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
                        color: m3.inkTertiaryContainer
                        opacity: 0.8
                    }
                }
            }
            MouseArea {
                id: cMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: hp.openRegion()
            }
        }
        Row {
            id: nav
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            CxIconBtn { icon: "chevron_left"; onClicked: hp.shiftYear(-1) }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: yText.implicitWidth + 20; height: 36
                radius: 18
                color: hp.yy === hp.now.getFullYear() ? m3.cardTile : m3.secondaryContainer
                StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: yMa.containsMouse; pressed: yMa.pressed }
                Text {
                    id: yText
                    anchors.centerIn: parent
                    text: hp.yy
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                    color: hp.yy === hp.now.getFullYear() ? m3.inkSurface : m3.inkSecondaryContainer
                }
                MouseArea { id: yMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (hp.yy !== hp.now.getFullYear()) hp.shiftYear(hp.now.getFullYear() - hp.yy) }
            }
            CxIconBtn { icon: "chevron_right"; onClicked: hp.shiftYear(1) }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            z: -1
            property real acc: 0
            onWheel: (w) => {
                acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                if (Math.abs(acc) >= 120) { hp.shiftYear(acc < 0 ? 1 : -1); acc = 0; }
            }
        }
    }
    function openRegion() {
        globalState.clockBulgeOpen = false;
        globalState.settingsOpen = true;
        globalState.settingsSection = "language";
    }

    Rectangle {
        id: hero
        visible: hp.ready && hp.next !== null
        y: head.height + 10
        width: hp.width
        height: visible ? 64 : 0
        radius: m3.cWidget(22)
        color: m3.cardTile
        opacity: hp.st(1)
        transform: Translate { x: (1 - hp.st(1)) * 20 }
        StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: heroMa.containsMouse; pressed: heroMa.pressed }
        Item {
            id: heroShape
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 50; height: 50
            MShape {
                anchors.fill: parent
                from: "Flower"; to: from
                inset: 1
                fill: m3.tertiary
                rotation: (1 - hp.prog) * -140
            }
            Column {
                anchors.centerIn: parent
                spacing: -2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: hp.next ? hp.loc.standaloneMonthName(hp.next.m, Locale.ShortFormat) : ""
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(8 * globalState.fontScale); font.weight: Font.Bold
                    font.capitalization: Font.AllUppercase
                    color: m3.inkTertiary
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: hp.next ? hp.next.d : ""
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(17 * globalState.fontScale); font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                    color: m3.inkTertiary
                }
            }
        }
        Column {
            x: heroShape.x + heroShape.width + 12
            width: heroPill.x - x - 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                text: hp.next && hp.next.delta === 0 ? tr("cx_today") : tr("cx_hol_next")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Bold
                font.capitalization: Font.AllUppercase; font.letterSpacing: 0.8
                color: m3.tertiary
            }
            Text {
                width: parent.width
                text: hp.next ? hp.next.n : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkSurface
            }
            Text {
                width: parent.width
                text: hp.next ? new Date(hp.next.y, hp.next.m, hp.next.d).toLocaleDateString(hp.loc, "dddd d MMMM") : ""
                elide: Text.ElideRight
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                font.capitalization: Font.Capitalize
                color: m3.inkSurfaceVariant
            }
        }
        Rectangle {
            id: heroPill
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 30
            width: heroPillText.implicitWidth + 22
            radius: 15
            color: m3.tertiaryContainer
            Text {
                id: heroPillText
                anchors.centerIn: parent
                text: hp.next && hp.cal ? hp.cal.relDay(hp.next.delta) : ""
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkTertiaryContainer
            }
        }
        MouseArea { id: heroMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (hp.cal && hp.next) hp.cal.openDay(hp.next.y, hp.next.m, hp.next.d) }
    }

    Item {
        id: stats
        visible: hp.ready
        y: hero.y + hero.height + (hero.visible ? 10 : 0)
        width: hp.width
        height: visible ? 30 : 0
        opacity: hp.st(2)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: obsChip.x - 10
            elide: Text.ElideRight
            text: tr("cx_hol_days_off").replace("%1", hp.offCount) + (hp.yy === hp.now.getFullYear() ? " · " + tr("cx_hol_left").replace("%1", hp.offLeft) : "")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
        Rectangle {
            id: obsChip
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 30
            width: obsRow.implicitWidth + 20
            radius: m3.cCtl(10)
            readonly property bool on: globalState.calObservances
            color: on ? m3.secondaryContainer : "transparent"
            border.width: on ? 0 : 1
            border.color: m3.outlineVariant
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: obsMa.containsMouse; pressed: obsMa.pressed }
            Row {
                id: obsRow
                anchors.centerIn: parent
                spacing: 5
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: obsChip.on ? "check" : "local_florist"; size: 15; color: obsChip.on ? m3.inkSecondaryContainer : m3.inkSurfaceVariant }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: tr("cx_hol_observances")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                    color: obsChip.on ? m3.inkSecondaryContainer : m3.inkSurface
                }
            }
            MouseArea {
                id: obsMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { globalState.calObservances = !globalState.calObservances; savePrefs(); }
            }
        }
    }

    ListView {
        id: list
        visible: hp.ready
        y: stats.y + stats.height + 8
        width: hp.width
        height: hp.height - y
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: hp.rows
        opacity: Math.max(0, Math.min(1, yfade.value)) * hp.st(3)
        transform: Translate { x: yslide.value }
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            readonly property var h: modelData
            readonly property bool past: h.delta < 0
            readonly property bool pub: h.k === "public"
            width: list.width
            height: tile.height + (h.first ? monthLabel.height + (index > 0 ? 10 : 2) : 0)
            Text {
                id: monthLabel
                visible: row.h.first
                y: row.index > 0 ? 8 : 0
                x: 6
                text: hp.loc.standaloneMonthName(row.h.m, Locale.LongFormat)
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                font.capitalization: Font.Capitalize
                color: m3.primary
            }
            Rectangle {
                id: tile
                y: row.height - height
                width: row.width
                height: 48
                radius: m3.cWidget(16)
                color: rowMa.containsMouse ? m3.cardTileHi : m3.cardTile
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
                opacity: row.past ? 0.5 : 1
                Spring { id: rowP; token: "spatialFast"; target: rowMa.pressed ? 0.97 : 1 }
                scale: rowP.value
                Rectangle {
                    id: badge
                    x: 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36; height: 36
                    radius: m3.cCtl(12)
                    color: row.h.delta === 0 ? m3.primary : row.pub ? m3.tertiaryContainer : m3.cardTileHi
                    border.width: row.h.k === "regional" ? 1.5 : 0
                    border.color: m3.secondary
                    Text {
                        anchors.centerIn: parent
                        text: row.h.d
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                        font.features: { "tnum": 1 }
                        color: row.h.delta === 0 ? m3.inkPrimary : row.pub ? m3.inkTertiaryContainer : m3.inkSurface
                    }
                }
                Column {
                    x: badge.x + badge.width + 11
                    width: (pill.visible ? pill.x : tile.width) - x - 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text {
                        width: parent.width
                        text: row.h.n
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                        font.weight: row.pub ? Font.Bold : Font.Medium
                        color: m3.inkSurface
                    }
                    Row {
                        spacing: 4
                        EIcon { anchors.verticalCenter: parent.verticalCenter; name: Cx.holidayIcon[row.h.k] || "flag"; size: 13; color: row.pub ? m3.tertiary : row.h.k === "regional" ? m3.secondary : m3.inkSurfaceVariant }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, tile.width - badge.width - 60 - (pill.visible ? pill.width : 0))
                            text: [hp.loc.standaloneDayName(new Date(row.h.y, row.h.m, row.h.d).getDay(), Locale.ShortFormat), tr("cx_hol_kind_" + row.h.k)]
                                  .concat(row.h.k === "regional" && row.h.note !== "" ? [row.h.note] : []).join(" · ")
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                            color: m3.inkSurfaceVariant
                        }
                    }
                }
                Rectangle {
                    id: pill
                    visible: !row.past && row.h.delta <= 120
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    height: 24
                    width: pillText.implicitWidth + 16
                    radius: 12
                    color: row.h.delta <= 1 ? m3.tertiaryContainer : "transparent"
                    border.width: row.h.delta <= 1 ? 0 : 1
                    border.color: m3.outlineVariant
                    Text {
                        id: pillText
                        anchors.centerIn: parent
                        text: hp.cal ? hp.cal.relDay(row.h.delta) : ""
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Bold
                        color: row.h.delta <= 1 ? m3.inkTertiaryContainer : m3.inkSurfaceVariant
                    }
                }
                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (hp.cal) hp.cal.openDay(row.h.y, row.h.m, row.h.d)
                    onWheel: (w) => w.accepted = false
                }
            }
        }
    }

    Column {
        id: empty
        visible: !hp.ready || hp.rows.length === 0
        anchors.centerIn: parent
        anchors.verticalCenterOffset: head.height / 2
        width: Math.min(hp.width - 20, 320)
        opacity: hp.st(1)
        spacing: 10
        readonly property string mode: !globalState.calHolidays || hp.status === "off" ? "off"
            : hp.status === "loading" || hp.status === "" ? "loading"
            : hp.status === "nocountry" ? "nocountry" : hp.status === "error" ? "error" : "empty"
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 64; height: 64
            MShape {
                anchors.fill: parent
                from: "Flower"; to: from
                fill: m3.cardTileHi
                inset: 1
                rotation: (1 - hp.prog) * -90
            }
            EIcon {
                id: emptyIcon
                anchors.centerIn: parent
                name: ({ off: "flag", loading: "progress_activity", nocountry: "location_off", error: "cloud_off", empty: "beach_access" })[empty.mode]
                size: 28
                color: m3.tertiary
                RotationAnimation on rotation {
                    running: empty.mode === "loading" && empty.visible && hp.shown
                    loops: Animation.Infinite; from: 0; to: 360; duration: 1100
                }
            }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: tr("cx_hol_state_" + empty.mode).replace("%1", globalState.holidayCountry || "")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
        Rectangle {
            visible: empty.mode !== "loading" && empty.mode !== "empty"
            anchors.horizontalCenter: parent.horizontalCenter
            height: 36
            width: actText.implicitWidth + 32
            radius: 18
            color: m3.tertiaryContainer
            StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkTertiaryContainer; hovered: actMa.containsMouse; pressed: actMa.pressed }
            Text {
                id: actText
                anchors.centerIn: parent
                text: tr(empty.mode === "off" ? "cx_hol_turn_on" : empty.mode === "nocountry" ? "cx_hol_pick_region" : "wloc_retry")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkTertiaryContainer
            }
            MouseArea {
                id: actMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (empty.mode === "off") { globalState.calHolidays = true; savePrefs(); }
                    else if (empty.mode === "nocountry") hp.openRegion();
                    else refreshHolidays(true);
                }
            }
        }
    }
}
