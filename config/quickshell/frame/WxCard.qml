import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Weather bulge card: "now" section (city, hero, temperature, chips) + tabs for today/hourly/days/details
Rectangle {
    id: wx
    property bool vert: false
    property int page: 0
    property int dir: 1
    signal step(int dir)
    signal jump(int index)
    radius: m3.cPanel(14)
    color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
    border.width: 1
    border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength * 0.65)
    Behavior on color { M3ColorAnim {} }

    readonly property var ex: globalState.weatherExtra || ({})
    readonly property string cond: Wx.cat(globalState.weatherDesc)
    property int nowMin: { var d = new Date(); return d.getHours() * 60 + d.getMinutes(); }
    Timer { interval: 60000; running: wx.visible; repeat: true; onTriggered: { var d = new Date(); wx.nowMin = d.getHours() * 60 + d.getMinutes(); } }
    readonly property bool night: Wx.isNightHour(Math.floor(nowMin / 60))
    readonly property var pages: [
        { icon: "\ue81a", label: tr("wb_pg_today") },
        { icon: "", label: tr("wb_pg_hourly") },
        { icon: "", label: tr("wb_pg_days") },
        { icon: "", label: tr("wb_pg_details") }
    ]

    // next sunrise / sunset for the chip
    readonly property int riseMin: Wx.minutes(ex.sunrise)
    readonly property int setMin: Wx.minutes(ex.sunset)
    readonly property bool nextIsSet: riseMin >= 0 && setMin > riseMin && nowMin >= riseMin && nowMin < setMin

    Spring { id: tempCount; token: "spatialSlow"; eps: 0.05; target: isNaN(parseFloat(globalState.weatherTemp)) ? 0 : parseFloat(globalState.weatherTemp) }

    // Called when the bulge opens: hero spins in, the temperature counts up, the page replays
    function replay() {
        hero.kick(-160);
        var t = parseFloat(globalState.weatherTemp);
        if (!isNaN(t)) { tempCount.snap(t - 9); tempCount.target = t; }
        var ps = [todayPage, hourlyPage, daysPage, detailsPage];
        if (ps[page]) ps[page].replay();
    }
    onPageChanged: hero.kick(dir * 50)

    // empty space: wheel / click rotate pages
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real acc: 0
        property double last: 0
        onClicked: (m) => wx.step(m.button === Qt.RightButton ? -1 : 1)
        onWheel: (w) => {
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var now = Date.now();
            if (Math.abs(acc) >= 120 && now - last > 200) { wx.step(acc < 0 ? 1 : -1); last = now; acc = 0; }
        }
    }

    Item {
        id: nowBox
        x: 18
        y: wx.vert ? 16 : (wx.height - height) / 2
        width: wx.vert ? wx.width - 36 : 256
        height: chips.y + chips.height

        Rectangle {
            id: cityChip
            height: 28
            width: Math.min(nowBox.width, cityRow.implicitWidth + 22)
            radius: 14
            color: m3.cardTile
            Row {
                id: cityRow
                anchors.verticalCenter: parent.verticalCenter
                x: 9
                spacing: 4
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: ""; size: 16; color: m3.primary }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, nowBox.width - 44)
                    text: globalState.weatherCity !== "" ? globalState.weatherCity : "—"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: m3.inkSurface
                    elide: Text.ElideRight; Marquee {}
                }
            }
        }

        WxHero {
            id: hero
            y: cityChip.height + 12
            size: wx.vert ? 110 : 122
            cat: wx.cond
            night: wx.night
        }

        Column {
            id: tempCol
            x: hero.width + 14
            width: nowBox.width - x
            y: hero.y + (hero.height - height) / 2
            spacing: 2
            Text {
                text: globalState.weatherTemp !== "" ? Math.round(tempCount.value) + "°" : "—"
                scale: Math.min(1, parent.width / Math.max(1, implicitWidth))
                transformOrigin: Item.Left
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(60 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurface
                lineHeight: 0.9
            }
            Text {
                width: Math.min(implicitWidth, parent.width)
                text: globalState.weatherDesc !== "" ? weatherText(globalState.weatherDesc) : "—"
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                color: hero.tone === "tertiary" ? m3.tertiary : hero.tone === "error" ? m3.error : m3.primary
                elide: Text.ElideRight; Marquee {}
            }
            Row {
                spacing: 10
                Text {
                    text: "↑ " + (globalState.weatherMax !== "" ? globalState.weatherMax + "°" : "—")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: m3.inkSurfaceVariant
                }
                Text {
                    text: "↓ " + (globalState.weatherMin !== "" ? globalState.weatherMin + "°" : "—")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: m3.inkSurfaceVariant
                }
            }
        }

        Flow {
            id: chips
            y: hero.y + hero.height + 12
            width: nowBox.width
            spacing: 6
            Repeater {
                model: [
                    { icon: "", text: tr("feels_like") + " " + (globalState.weatherFeel !== "" ? globalState.weatherFeel + "°" : "—") },
                    { icon: "", text: wx.riseMin < 0 ? "" : (wx.nextIsSet ? tr("wb_sunset") + " " + Wx.clockText(wx.setMin, globalState.clockFormat24h)
                                                                   : tr("wb_sunrise") + " " + Wx.clockText(wx.riseMin, globalState.clockFormat24h)) }
                ]
                Rectangle {
                    required property var modelData
                    visible: modelData.text !== ""
                    height: 28
                    width: Math.min(nowBox.width, chipRow.implicitWidth + 20)
                    radius: m3.cCtl(10)
                    color: "transparent"
                    border.width: 1
                    border.color: m3.outlineVariant
                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 5
                        EIcon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 15; color: m3.inkSurfaceVariant }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, nowBox.width - 44)
                            text: modelData.text
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                            color: m3.inkSurface
                            elide: Text.ElideRight; Marquee {}
                        }
                    }
                }
            }
        }
    }

    Item {
        id: pane
        x: wx.vert ? 18 : nowBox.x + nowBox.width + 22
        y: wx.vert ? nowBox.y + nowBox.height + 14 : 18
        width: wx.width - x - 18
        height: wx.height - y - 18

        WxTabs {
            id: tabs
            width: pane.width
            height: 40
            model: wx.pages
            current: wx.page
            onPick: (i) => wx.jump(i)
        }
        Item {
            id: pagesBox
            y: tabs.height + 14
            width: pane.width
            height: pane.height - y
            clip: true
            WxTodayPage   { id: todayPage;   index: 0; current: wx.page; vert: wx.vert }
            WxHourlyPage  { id: hourlyPage;  index: 1; current: wx.page; vert: wx.vert }
            WxDaysPage    { id: daysPage;    index: 2; current: wx.page; vert: wx.vert }
            WxDetailsPage { id: detailsPage; index: 3; current: wx.page; vert: wx.vert }
        }
    }
}
