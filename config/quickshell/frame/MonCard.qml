import QtQuick
import ".."
import "../ui"

// System monitor bulge card: load-driven hero, CPU %, chips; tabs for overview/activity/procs/GPU/system
Rectangle {
    id: mon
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

    readonly property real score: Math.max(globalState.cpuPercent / 100, globalState.ramPercent / 100,
                                           globalState.gpuPercent >= 0 ? globalState.gpuPercent / 100 : 0,
                                           globalState.cpuTemp >= 0 ? (globalState.cpuTemp - 30) / 65 : 0,
                                           globalState.gpuTemp >= 0 ? (globalState.gpuTemp - 30) / 60 : 0)
    readonly property int level: score >= 0.85 ? 2 : score >= 0.6 ? 1 : 0
    readonly property color levelColor: level === 2 ? m3.error : level === 1 ? m3.tertiary : m3.primary
    readonly property var pages: [
        { icon: "", label: tr("mon_pg_overview") },
        { icon: "", label: tr("mon_pg_activity") },
        { icon: "", label: tr("mon_pg_procs") },
        { icon: "", label: tr("mon_pg_gpu") },
        { icon: "", label: tr("mon_pg_system") }
    ]

    Spring { id: cpuCount; token: "spatialSlow"; eps: 0.05; target: globalState.cpuPercent }

    function replay() {
        hero.kick(-160);
        cpuCount.snap(0); cpuCount.target = globalState.cpuPercent;
        var ps = [overviewPage, activityPage, procsPage, gpuPage, systemPage];
        if (ps[page]) ps[page].replay();
    }
    onPageChanged: hero.kick(dir * 50)

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property real acc: 0
        property double last: 0
        onClicked: (m) => mon.step(m.button === Qt.RightButton ? -1 : 1)
        onWheel: (w) => {
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var now = Date.now();
            if (Math.abs(acc) >= 120 && now - last > 200) { mon.step(acc < 0 ? 1 : -1); last = now; acc = 0; }
        }
    }

    Item {
        id: nowBox
        x: 18
        y: mon.vert ? 16 : (mon.height - height) / 2
        width: mon.vert ? mon.width - 36 : 256
        height: chips.y + chips.height

        Rectangle {
            id: hostChip
            height: 28
            width: Math.min(nowBox.width, hostRow.implicitWidth + 22)
            radius: 14
            color: m3.cardTile
            Row {
                id: hostRow
                anchors.verticalCenter: parent.verticalCenter
                x: 9
                spacing: 4
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: ""; size: 16; color: m3.primary }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, nowBox.width - 44)
                    text: globalState.fetchUser !== "" ? globalState.fetchUser : (globalState.fetchOS !== "" ? globalState.fetchOS : "—")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: m3.inkSurface
                    elide: Text.ElideRight; Marquee {}
                }
            }
        }

        WxHero {
            id: hero
            y: hostChip.height + 12
            size: mon.vert ? 110 : 122
            shapeName: mon.level === 2 ? "Burst" : mon.level === 1 ? "SoftBurst" : "Clover8Leaf"
            toneName: mon.level === 2 ? "error" : mon.level === 1 ? "tertiary" : "primary"
            iconName: mon.level === 2 ? "" : mon.level === 1 ? "" : ""
        }

        Row {
            x: hero.width + 14
            y: hero.y + (hero.height - height) / 2
            spacing: 6
            // never wider than the column (big fonts / 100 %): shrink instead of spilling into the tabs
            scale: Math.min(1, (nowBox.width - x) / Math.max(1, implicitWidth))
            transformOrigin: Item.Left
            Text {
                text: Math.round(cpuCount.value) + "%"
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(54 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurface
            }
            Text {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                text: "CPU"
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkSurfaceVariant
            }
        }
        Text {
            id: statusText
            y: hero.y + hero.height + 8
            width: Math.min(implicitWidth, nowBox.width)
            text: tr(mon.level === 2 ? "mon_hot" : mon.level === 1 ? "mon_busy" : "mon_calm")
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(17 * globalState.fontScale); font.weight: Font.Bold
            color: mon.levelColor
            Behavior on color { M3ColorAnim {} }
            elide: Text.ElideRight; Marquee {}
        }

        Flow {
            id: chips
            y: statusText.y + statusText.height + 10
            width: nowBox.width
            spacing: 6
            Repeater {
                model: [
                    { icon: "", text: globalState.cpuTemp >= 0 ? "CPU " + globalState.cpuTemp + "°C" + (globalState.gpuTemp >= 0 ? " · GPU " + globalState.gpuTemp + "°C" : "") : "" },
                    { icon: "", text: globalState.fetchUptime }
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
        x: mon.vert ? 18 : nowBox.x + nowBox.width + 22
        y: mon.vert ? nowBox.y + nowBox.height + 14 : 18
        width: mon.width - x - 18
        height: mon.height - y - 18

        WxTabs {
            id: tabs
            width: pane.width
            height: 40
            model: mon.pages
            current: mon.page
            onPick: (i) => mon.jump(i)
        }
        Item {
            y: tabs.height + 14
            width: pane.width
            height: pane.height - y
            clip: true
            MonOverviewPage { id: overviewPage; index: 0; current: mon.page; vert: mon.vert }
            MonActivityPage { id: activityPage; index: 1; current: mon.page; vert: mon.vert }
            MonProcsPage    { id: procsPage;    index: 2; current: mon.page; vert: mon.vert }
            MonGpuPage      { id: gpuPage;      index: 3; current: mon.page; vert: mon.vert }
            MonSystemPage   { id: systemPage;   index: 4; current: mon.page; vert: mon.vert }
        }
    }
}
