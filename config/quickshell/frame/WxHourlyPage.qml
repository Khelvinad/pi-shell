import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Hourly: temperature curve over 3-hour slots that draws itself in; the info pill glides to the picked slot
WxPage {
    id: hp
    property bool vert: false
    readonly property var slots: globalState.weatherHourly || []
    readonly property int n: slots.length
    property int sel: 0
    onShownChanged: if (shown) sel = 0

    readonly property real pad: 28
    readonly property real chartTop: 46
    // vertical: the curve keeps a sane aspect and rain bars fill the space below the hours
    readonly property real chartBot: vert ? Math.min(height - 56 - 70, chartTop + 170) : height - 56
    readonly property real rowY: chartBot + 8
    readonly property var temps: slots.map(function (s) { return parseFloat(s.temp); })
    readonly property real lo: { var v = temps.filter(function (t) { return !isNaN(t); }); return v.length ? Math.min.apply(null, v) : 0; }
    readonly property real hi: { var v = temps.filter(function (t) { return !isNaN(t); }); return v.length ? Math.max.apply(null, v) : 1; }
    function px(i) { return n < 2 ? width / 2 : pad + i * (width - pad * 2) / (n - 1); }
    function py(i) {
        var t = temps[i];
        if (isNaN(t)) return chartBot;
        var f = hi > lo ? (t - lo) / (hi - lo) : 0.5;
        return chartBot - 10 - f * (chartBot - chartTop - 26);
    }
    function nightAt(i) { var t = slots[i] ? slots[i].time : 1200; return Wx.isNightHour(Math.floor(t / 100)); }

    Text {
        visible: hp.n === 0
        anchors.centerIn: parent
        text: "—"
        font.family: globalState.fontPrimary; font.pixelSize: 22
        color: m3.inkSurfaceVariant
    }

    Spring { id: pillX; token: "spatialDefault"; target: Math.max(0, Math.min(hp.width - infoPill.width, hp.px(hp.sel) - infoPill.width / 2)) }
    Rectangle {
        id: infoPill
        visible: hp.n > 0
        x: pillX.value
        y: 0
        height: 34
        width: pillRow.implicitWidth + 24
        radius: 17
        color: m3.secondaryContainer
        opacity: hp.st(0)
        scale: 0.9 + 0.1 * hp.st(0)
        readonly property var s: hp.slots[hp.sel] || ({})
        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: 8
            EIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: Wx.icon(Wx.cat(infoPill.s.desc), hp.nightAt(hp.sel))
                size: 18; color: m3.inkSecondaryContainer
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: (infoPill.s.day > 0 ? tr("tomorrow") + " " : "") + Wx.hourText(infoPill.s.time || 0, globalState.clockFormat24h)
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
                color: m3.inkSecondaryContainer
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: (infoPill.s.temp || "—") + "°"
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(15 * globalState.fontScale); font.weight: Font.Bold
                color: m3.inkSecondaryContainer
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: ""; size: 14; color: m3.inkSecondaryContainer }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: (infoPill.s.chance || "0") + "%"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
                    color: m3.inkSecondaryContainer
                }
            }
        }
    }

    Canvas {
        id: chart
        anchors.fill: parent
        visible: hp.n > 1
        readonly property real reveal: hp.st(1)
        readonly property var _key: [hp.temps, reveal, hp.sel, width, height, m3.primary, m3.cardTile]
        on_KeyChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            if (hp.n < 2) return;
            var pts = [];
            for (var i = 0; i < hp.n; i++) pts.push([hp.px(i), hp.py(i)]);
            ctx.save();
            ctx.beginPath(); ctx.rect(0, 0, hp.px(0) + (hp.px(hp.n - 1) - hp.px(0) + 12) * reveal, height); ctx.clip();
            function curve() {
                ctx.moveTo(pts[0][0], pts[0][1]);
                for (var k = 0; k < pts.length - 1; k++) {
                    var p0 = pts[Math.max(0, k - 1)], p1 = pts[k], p2 = pts[k + 1], p3 = pts[Math.min(pts.length - 1, k + 2)];
                    ctx.bezierCurveTo(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
                                      p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1]);
                }
            }
            var g = ctx.createLinearGradient(0, hp.chartTop, 0, hp.chartBot);
            g.addColorStop(0, m3.css(m3.alpha(m3.primary, 0.32)));
            g.addColorStop(1, m3.css(m3.alpha(m3.primary, 0.0)));
            ctx.beginPath(); curve();
            ctx.lineTo(pts[pts.length - 1][0], hp.chartBot); ctx.lineTo(pts[0][0], hp.chartBot); ctx.closePath();
            ctx.fillStyle = g; ctx.fill();
            var sp = pts[hp.sel] || pts[0];
            ctx.strokeStyle = m3.css(m3.alpha(m3.primary, 0.45)); ctx.lineWidth = 2;
            ctx.setLineDash([3, 4]);
            ctx.beginPath(); ctx.moveTo(sp[0], sp[1] + 8); ctx.lineTo(sp[0], hp.chartBot + 6); ctx.stroke();
            ctx.setLineDash([]);
            ctx.beginPath(); curve();
            ctx.strokeStyle = m3.css(m3.primary); ctx.lineWidth = 3.5; ctx.lineCap = "round"; ctx.lineJoin = "round"; ctx.stroke();
            for (var j = 0; j < pts.length; j++) {
                var big = j === hp.sel;
                ctx.beginPath(); ctx.arc(pts[j][0], pts[j][1], big ? 7 : 3.5, 0, Math.PI * 2);
                ctx.fillStyle = m3.css(big ? m3.primary : m3.cardTile); ctx.fill();
                ctx.lineWidth = big ? 3 : 2; ctx.strokeStyle = m3.css(big ? m3.cardTile : m3.primary); ctx.stroke();
            }
            ctx.restore();
        }
    }

    Repeater {
        model: hp.n
        Text {
            required property int index
            readonly property bool on: index === hp.sel
            x: hp.px(index) - width / 2
            y: hp.py(index) - height - 8
            text: hp.slots[index].temp + "°"
            font.family: globalState.fontPrimary; font.pixelSize: Math.round((on ? 14 : 11) * globalState.fontScale); font.weight: on ? Font.Bold : Font.Medium
            color: on ? m3.primary : m3.inkSurfaceVariant
            opacity: Wx.clamp01((chart.reveal * (hp.n + 1)) - index)
        }
    }
    Repeater {
        model: hp.n
        Column {
            required property int index
            readonly property bool on: index === hp.sel
            x: hp.px(index) - width / 2
            y: hp.rowY
            spacing: 2
            opacity: hp.st(2 + index * 0.4)
            EIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: Wx.icon(Wx.cat(hp.slots[index].desc), hp.nightAt(index))
                size: 20
                color: parent.on ? m3.primary : m3.inkSurfaceVariant
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Wx.hourText(hp.slots[index].time, globalState.clockFormat24h).replace(":00", "")
                opacity: (!hp.vert || index % 2 === 0 || parent.on) ? 1 : 0
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: parent.on ? Font.Bold : Font.Normal
                color: parent.on ? m3.inkSurface : m3.inkSurfaceVariant
            }
        }
    }

    // rain chance bars (vertical only)
    Item {
        id: rainRow
        visible: hp.vert && hp.n > 0
        y: hp.rowY + 48
        width: hp.width
        height: hp.height - y
        Rectangle {
            x: 0; y: 0
            width: parent.width; height: 1
            color: m3.alpha(m3.outline, 0.25)
        }
        Repeater {
            model: hp.n
            Item {
                required property int index
                readonly property real ch: Math.max(0, Math.min(100, parseFloat(hp.slots[index].chance) || 0))
                readonly property bool on: index === hp.sel
                x: hp.px(index) - 9
                width: 18
                y: 8
                height: rainRow.height - 8
                Rectangle {
                    width: parent.width
                    readonly property real full: parent.height - 16
                    height: Math.max(4, full * (parent.ch / 100) * hp.st(3 + index * 0.3))
                    y: parent.height - 16 - height
                    radius: 6
                    color: parent.on ? m3.tertiary : m3.alpha(m3.tertiary, 0.45)
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - 14
                    text: Math.round(parent.ch) + "%"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale); font.weight: parent.on ? Font.Bold : Font.Normal
                    color: parent.on ? m3.inkSurface : m3.inkSurfaceVariant
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: infoPill.height + 4
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        function pick(mx) {
            if (hp.n < 1) return;
            var best = 0, bd = 1e9;
            for (var i = 0; i < hp.n; i++) { var d = Math.abs(hp.px(i) - mx); if (d < bd) { bd = d; best = i; } }
            hp.sel = best;
        }
        onPositionChanged: (m) => pick(m.x)
        onPressed: (m) => pick(m.x)
        onWheel: (w) => w.accepted = false
    }
}
