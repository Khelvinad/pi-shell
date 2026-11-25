import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Next days: one row per day with a low→high range bar on a scale shared by all days (bars grow in on entry)
WxPage {
    id: dp
    property bool vert: false
    readonly property var days: globalState.weatherForecast || []
    readonly property real gLo: { var v = days.map(function (d) { return parseFloat(d.min); }).filter(function (x) { return !isNaN(x); }); return v.length ? Math.min.apply(null, v) : 0; }
    readonly property real gHi: { var v = days.map(function (d) { return parseFloat(d.max); }).filter(function (x) { return !isNaN(x); }); return v.length ? Math.max.apply(null, v) : 1; }
    readonly property real gap: 8

    function dayName(i, date) {
        if (i === 0) return tr("today");
        if (i === 1) return tr("tomorrow");
        var d = new Date(date + "T12:00:00");
        if (isNaN(d.getTime())) return "";
        var s = Qt.locale(localeCode()).dayName(d.getDay(), Locale.LongFormat);
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    Repeater {
        model: dp.days
        Rectangle {
            id: dayRow
            required property var modelData
            required property int index
            readonly property real e: dp.st(index * 1.2)
            readonly property real lo: parseFloat(modelData.min)
            readonly property real hi: parseFloat(modelData.max)
            readonly property string c: Wx.cat(modelData.desc)
            width: dp.width
            height: (dp.height - dp.gap * (Math.max(1, dp.days.length) - 1)) / Math.max(1, dp.days.length)
            y: index * (height + dp.gap)
            radius: m3.cWidget(22)
            color: index === 0 ? m3.secondaryContainer : m3.cardTile
            opacity: e
            transform: Translate { x: (1 - dayRow.e) * 28 }

            StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: rowHover.hovered }
            HoverHandler { id: rowHover }
            Spring { id: rowPop; token: "spatialFast"; target: rowHover.hovered ? 1.12 : 1 }

            readonly property color ink: index === 0 ? m3.inkSecondaryContainer : m3.inkSurface
            readonly property color inkVar: index === 0 ? m3.inkSecondaryContainer : m3.inkSurfaceVariant

            // shape chip with the condition icon
            Item {
                id: dayIcon
                x: 10
                width: dayRow.height - 16; height: width
                y: (dayRow.height - height) / 2
                MShape {
                    anchors.fill: parent
                    from: Wx.shape(dayRow.c, false); to: from
                    fill: index === 0 ? m3.cardTileHi : m3.cardTileHi
                    inset: 0.98
                    scale: rowPop.value
                }
                EIcon {
                    anchors.centerIn: parent
                    name: Wx.icon(dayRow.c, false)
                    size: Math.round(parent.width * 0.5)
                    color: m3.primary
                }
            }
            Column {
                x: dayIcon.x + dayIcon.width + 10
                width: (dp.vert ? dayRow.width - x - 14 : barBox.x - x - 12)
                y: dp.vert ? 8 : (dayRow.height - height) / 2
                spacing: 1
                Text {
                    width: Math.min(implicitWidth, parent.width)
                    text: dp.dayName(index, modelData.date)
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                    color: dayRow.ink
                    elide: Text.ElideRight; Marquee {}
                }
                Text {
                    width: Math.min(implicitWidth, parent.width)
                    text: modelData.desc !== "" ? weatherText(modelData.desc) : "—"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                    color: dayRow.inkVar
                    elide: Text.ElideRight; Marquee {}
                }
            }
            Item {
                id: barBox
                width: dp.vert ? dayRow.width - dayIcon.width - 34 : Math.min(190, dayRow.width * 0.44)
                height: 22
                x: dp.vert ? dayIcon.x + dayIcon.width + 10 : dayRow.width - width - 14
                y: dp.vert ? dayRow.height - height - 8 : (dayRow.height - height) / 2
                Text {
                    id: loText
                    width: 34
                    anchors.verticalCenter: parent.verticalCenter
                    text: isNaN(dayRow.lo) ? "—" : dayRow.lo + "°"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
                    color: dayRow.inkVar
                }
                Rectangle {
                    id: track
                    x: loText.width + 4
                    width: parent.width - loText.width - hiText.width - 8
                    height: 8; radius: 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: index === 0 ? m3.alpha(m3.inkSecondaryContainer, 0.16) : m3.cardTileHi
                    readonly property real f0: dp.gHi > dp.gLo && !isNaN(dayRow.lo) ? (dayRow.lo - dp.gLo) / (dp.gHi - dp.gLo) : 0
                    readonly property real f1: dp.gHi > dp.gLo && !isNaN(dayRow.hi) ? (dayRow.hi - dp.gLo) / (dp.gHi - dp.gLo) : 1
                    Rectangle {
                        x: track.f0 * track.width
                        width: Math.max(height, (track.f1 - track.f0) * track.width * dayRow.e)
                        height: parent.height; radius: 4
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: m3.tertiary }
                            GradientStop { position: 1; color: m3.primary }
                        }
                    }
                }
                Text {
                    id: hiText
                    width: 34
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: isNaN(dayRow.hi) ? "—" : dayRow.hi + "°"
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(14 * globalState.fontScale); font.weight: Font.Bold
                    color: dayRow.ink
                }
            }
        }
    }
}
