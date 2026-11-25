import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Next 90 days with type filters (country holidays under "_country"); click opens that day
WxPage {
    id: up
    property bool vert: false
    property Item cal: null
    property var now: new Date()
    property var hidden: ({})
    readonly property int dayNum: now.getFullYear() * 400 + now.getMonth() * 32 + now.getDate()
    readonly property bool showHol: globalState.calHolidays && globalState.holidayStatus !== "off"
    readonly property var filterKeys: showHol ? Cx.types.concat(["_country"]) : Cx.types
    readonly property var all: {
        dayNum;
        var l = Cx.upcoming(globalState.calendarEvents, now, 90);
        if (!showHol) return l;
        var h = Cx.upcomingHolidays(globalState.holidayMap, now, 90).map(function (x) {
            return { y: x.y, m: x.m, d: x.d, delta: x.delta, hol: true,
                     ev: { title: x.n, type: "_country", hk: x.k, note: x.note, time: "", done: false, yearly: false, years: 0 } };
        });
        return h.concat(l).sort(function (a, b) { return a.delta - b.delta || (a.hol === b.hol ? 0 : a.hol ? -1 : 1); });
    }
    readonly property var items: all.filter(function (e) { return !up.hidden[e.ev.type]; })

    Item {
        id: head
        width: up.width
        height: 36
        opacity: up.st(0)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: filters.x - 10
            text: tr("cx_next_days") + " · " + up.items.length
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurface
            elide: Text.ElideRight
        }
        Row {
            id: filters
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: up.filterKeys
                Rectangle {
                    id: ft
                    required property string modelData
                    required property int index
                    readonly property bool on: !up.hidden[modelData]
                    width: 40; height: 34
                    topLeftRadius: index === 0 ? 17 : m3.cCtl(6)
                    bottomLeftRadius: topLeftRadius
                    topRightRadius: index === up.filterKeys.length - 1 ? 17 : m3.cCtl(6)
                    bottomRightRadius: topRightRadius
                    color: on ? m3.secondaryContainer : m3.cardTile
                    Behavior on color { M3ColorAnim { ms: m3.durFast } }
                    StateLayer { anchors.fill: parent; radius: 6; color: m3.inkSurface; hovered: ftMa.containsMouse; pressed: ftMa.pressed }
                    EIcon { anchors.centerIn: parent; name: ft.modelData === "_country" ? "flag" : Cx.typeIcon[ft.modelData]; size: 18; color: ft.on ? m3.inkSecondaryContainer : m3.inkSurfaceVariant; opacity: ft.on ? 1 : 0.6 }
                    MouseArea {
                        id: ftMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { var h = Object.assign({}, up.hidden); h[ft.modelData] = !h[ft.modelData]; up.hidden = h; }
                    }
                }
            }
        }
    }

    ListView {
        id: list
        y: head.height + 10
        width: up.width
        height: up.height - y
        clip: true
        spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: up.items
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property var e: modelData
            readonly property bool hol: !!modelData.hol
            readonly property bool pub: hol && modelData.ev.hk === "public"
            readonly property real r: up.st(1 + Math.min(index, 6) * 0.6)
            width: list.width
            height: 56
            radius: m3.cWidget(20)
            color: rowMa.containsMouse ? m3.cardTileHi : m3.cardTile
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            opacity: r
            transform: Translate { x: (1 - row.r) * 24 }
            Spring { id: rowP; token: "spatialFast"; target: rowMa.pressed ? 0.97 : 1 }
            scale: rowP.value

            Rectangle {
                id: badge
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 42; height: 42
                radius: m3.cCtl(14)
                color: row.e.delta === 0 ? m3.primary : row.pub ? m3.tertiaryContainer : m3.cardTileHi
                Column {
                    anchors.centerIn: parent
                    spacing: -1
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Qt.locale(localeCode()).standaloneMonthName(row.e.m, Locale.ShortFormat)
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale); font.weight: Font.Bold
                        font.capitalization: Font.AllUppercase
                        color: row.e.delta === 0 ? m3.inkPrimary : row.pub ? m3.inkTertiaryContainer : m3.primary
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: row.e.d
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Bold
                        font.features: { "tnum": 1 }
                        color: row.e.delta === 0 ? m3.inkPrimary : row.pub ? m3.inkTertiaryContainer : m3.inkSurface
                    }
                }
            }
            Column {
                x: badge.x + badge.width + 12
                anchors.verticalCenter: parent.verticalCenter
                width: pill.x - x - 8
                spacing: 2
                Text {
                    width: parent.width
                    text: row.e.ev.title
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
                    font.strikeout: row.e.ev.done
                    color: m3.inkSurface
                    opacity: row.e.ev.done ? 0.55 : 1
                }
                Row {
                    spacing: 4
                    EIcon { anchors.verticalCenter: parent.verticalCenter; name: row.hol ? Cx.holidayIcon[row.e.ev.hk] || "flag" : Cx.typeIcon[row.e.ev.type] || "event"; size: 14; color: row.pub ? m3.tertiary : m3.inkSurfaceVariant }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, pill.x - badge.width - 50)
                        text: [Qt.locale(localeCode()).standaloneDayName(new Date(row.e.y, row.e.m, row.e.d).getDay(), Locale.ShortFormat),
                               row.hol ? tr("cx_hol_kind_" + row.e.ev.hk) : row.e.ev.time !== "" ? Cx.timeText(row.e.ev.time, globalState.clockFormat24h) : tr("cx_all_day")]
                              .concat(row.e.ev.type === "birthday" && row.e.ev.yearly && row.e.ev.years > 0 ? [tr("cx_years_n").replace("%1", row.e.ev.years)] : [])
                              .join(" · ")
                        elide: Text.ElideRight
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                        color: m3.inkSurfaceVariant
                    }
                }
            }
            Rectangle {
                id: pill
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                height: 26
                width: pillText.implicitWidth + 18
                radius: 13
                color: row.e.delta <= 1 ? m3.tertiaryContainer : "transparent"
                border.width: row.e.delta <= 1 ? 0 : 1
                border.color: m3.outlineVariant
                Text {
                    id: pillText
                    anchors.centerIn: parent
                    text: up.cal ? up.cal.relDay(row.e.delta) : ""
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                    color: row.e.delta <= 1 ? m3.inkTertiaryContainer : m3.inkSurfaceVariant
                }
            }
            MouseArea {
                id: rowMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (up.cal) up.cal.openDay(row.e.y, row.e.m, row.e.d)
                onWheel: (w) => w.accepted = false
            }
        }
    }

    Column {
        anchors.centerIn: list
        visible: up.items.length === 0
        opacity: up.st(1)
        spacing: 8
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 64; height: 64
            MShape { anchors.fill: parent; from: "Flower"; to: from; fill: m3.cardTileHi; inset: 1; rotation: (1 - up.prog) * -90 }
            EIcon { anchors.centerIn: parent; name: "event_upcoming"; size: 28; color: m3.primary }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tr("cx_nothing_upcoming")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
    }
}
