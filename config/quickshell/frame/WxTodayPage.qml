import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../widgets"
import "WxLogic.js" as Wx

// Today: day range (low → now → high) and four metric cards (humidity, wind, UV, rain)
WxPage {
    id: tp
    property bool vert: false
    readonly property var ex: globalState.weatherExtra || ({})
    readonly property real tNow: parseFloat(globalState.weatherTemp)
    readonly property real tMin: Math.min(parseFloat(globalState.weatherMin), isNaN(tNow) ? 1e9 : tNow)
    readonly property real tMax: Math.max(parseFloat(globalState.weatherMax), isNaN(tNow) ? -1e9 : tNow)
    readonly property real frac: (isNaN(tNow) || !(tMax > tMin)) ? 0.5 : (tNow - tMin) / (tMax - tMin)

    Item {
        id: rangeBox
        width: parent.width
        height: 58
        opacity: tp.st(0)
        transform: Translate { y: (1 - tp.st(0)) * 12 }

        EWavyLinear {
            id: rangeBar
            y: 24
            width: parent.width
            value: tp.frac * tp.st(0)
            showHandle: true
            handleH: 18
            active: m3.primary
            track: m3.cardTileHi
            running: tp.shown
        }
        // "now" bubble rides the handle
        Rectangle {
            id: nowBubble
            readonly property real hx: rangeBar.shownV * rangeBar.width
            x: Math.max(0, Math.min(parent.width - width, hx - width / 2))
            y: 0
            width: nowText.implicitWidth + 16; height: 20; radius: 10
            color: m3.primary
            Text {
                id: nowText
                anchors.centerIn: parent
                text: tr("wb_now") + " · " + (globalState.weatherTemp !== "" ? globalState.weatherTemp + "°" : "—")
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkPrimary
            }
        }
        Text {
            x: 0; y: rangeBar.y + rangeBar.height + 2
            text: "↓ " + (globalState.weatherMin !== "" ? globalState.weatherMin + "°" : "—")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
        Text {
            anchors.right: parent.right
            y: rangeBar.y + rangeBar.height + 2
            text: (globalState.weatherMax !== "" ? globalState.weatherMax + "°" : "—") + " ↑"
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
    }

    GridLayout {
        y: rangeBox.height + 14
        width: parent.width
        height: parent.height - y
        columns: tp.vert ? 2 : 4
        rowSpacing: 10; columnSpacing: 10
        uniformCellWidths: true
        uniformCellHeights: true

        WxGaugeCard {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: tp.st(1)
            title: tr("humidity")
            value: globalState.weatherHumidity !== "" ? globalState.weatherHumidity + "%" : "—"
            ShapeGauge {
                readonly property real s: Math.min(parent.width, parent.height)
                width: s; height: s
                x: (parent.width - s) / 2; y: (parent.height - s) / 2
                shapePath: "M50,6 Q66,26 76,42 A30,30 0 1,1 24,42 Q34,26 50,6 Z"
                pct: (globalState.weatherHumidity !== "" ? parseFloat(globalState.weatherHumidity) / 100 : 0) * tp.st(1)
                fillMin: 8; fillMax: 94
                waveEffect: true
                wavePhase: dropPhase.v
                fillColor: m3.primary
                emptyColor: m3.cardTileHi
                outlineColor: "transparent"
                QtObject { id: dropPhase; property real v: 0 }
                NumberAnimation { target: dropPhase; property: "v"; from: 0; to: Math.PI * 2; duration: 1600; loops: Animation.Infinite; running: tp.shown && tp.visible }
            }
        }
        WxGaugeCard {
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: tp.st(2)
            title: tr("wind")
            value: globalState.weatherWind !== "" ? globalState.weatherWind : "—"
            sub: "km/h" + (tp.ex.windDir ? " · " + tp.ex.windDir : "")
            WxCompass {
                anchors.fill: parent
                deg: Wx.dirDeg(tp.ex.windDir)
                enter: tp.st(2)
            }
        }
        WxGaugeCard {
            id: uvCard
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: tp.st(3)
            readonly property real uv: parseFloat(tp.ex.uv)
            readonly property string lvl: Wx.uvKey(tp.ex.uv)
            title: tr("wb_uv")
            value: isNaN(uv) ? "—" : String(uv)
            sub: lvl !== "" ? tr("wb_uv_" + lvl) : ""
            EWavyCircular {
                readonly property real s: Math.min(parent.width, parent.height)
                width: s; height: s
                x: (parent.width - s) / 2; y: (parent.height - s) / 2
                value: (isNaN(uvCard.uv) ? 0 : Math.min(1, uvCard.uv / 11)) * tp.st(3)
                active: uvCard.lvl === "low" ? m3.primary : uvCard.lvl === "moderate" ? m3.tertiary : m3.error
                track: m3.cardTileHi
                EIcon {
                    anchors.centerIn: parent
                    name: ""
                    size: Math.round(parent.width * 0.34)
                    color: uvCard.lvl === "low" ? m3.primary : uvCard.lvl === "moderate" ? m3.tertiary : m3.error
                }
            }
        }
        WxGaugeCard {
            id: rainCard
            Layout.fillWidth: true; Layout.fillHeight: true
            enter: tp.st(4)
            readonly property real ch: parseFloat(tp.ex.rainChance)
            title: tr("wb_rain_short")
            value: isNaN(ch) ? "—" : ch + "%"
            EWavyCircular {
                readonly property real s: Math.min(parent.width, parent.height)
                width: s; height: s
                x: (parent.width - s) / 2; y: (parent.height - s) / 2
                value: (isNaN(rainCard.ch) ? 0 : rainCard.ch / 100) * tp.st(4)
                active: m3.tertiary
                track: m3.cardTileHi
                EIcon {
                    anchors.centerIn: parent
                    name: ""
                    size: Math.round(parent.width * 0.34)
                    color: m3.tertiary
                }
            }
        }
    }
}
