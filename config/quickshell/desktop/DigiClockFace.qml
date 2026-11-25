import QtQuick
import QtQuick.Effects

// Digits-only clock face; picks hour-over-minutes or side by side, whichever gives bigger digits
Item {
    id: dcf
    property bool showDate: true
    property bool live: true
    readonly property bool h24: globalState.clockFormat24h
    property var now: new Date()

    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true; running: dcf.live
        onTriggered: {
            var d = new Date();
            if (d.getMinutes() !== dcf.now.getMinutes() || d.getHours() !== dcf.now.getHours() || d.getDate() !== dcf.now.getDate())
                dcf.now = d;
        }
    }

    function pad(n) { return (n < 10 ? "0" : "") + n; }
    readonly property string hh: {
        var h = now.getHours();
        if (!h24) { h = h % 12; if (h === 0) h = 12; }
        return pad(h);
    }
    readonly property string mm: pad(now.getMinutes())
    function shortName(s) { s = s.replace(/\.$/, ""); return s.charAt(0).toUpperCase() + s.slice(1); }
    readonly property string dateText: {
        var loc = Qt.locale(localeCode());
        return shortName(loc.standaloneDayName(now.getDay(), Locale.ShortFormat)) + " " + now.getDate()
            + " " + shortName(loc.standaloneMonthName(now.getMonth(), Locale.ShortFormat));
    }

    // Layout from the digits' real ink, not advances, so wide bearings or bold digits can't spill out
    FontMetrics { id: digitFm; font.family: globalState.fontPrimary; font.pixelSize: 100; font.weight: Font.Black; font.features: { "tnum": 1, "lnum": 1 } }
    FontMetrics { id: dateRefFm; font.family: globalState.fontSecondary; font.pixelSize: 100; font.weight: Font.Bold }
    // per digit at 100 px: ink left/right relative to the pen, ink top/bottom relative to the baseline, advance
    readonly property var refInk: {
        var f = digitFm.font;                    // dependency: re-measure on font change
        var l = 1e9, r = -1e9, t = 1e9, b = -1e9, adv = 0;
        for (var i = 0; i < 10; i++) {
            var tr = digitFm.tightBoundingRect("" + i);
            if (tr.width <= 0) continue;
            l = Math.min(l, tr.x); r = Math.max(r, tr.x + tr.width);
            t = Math.min(t, tr.y); b = Math.max(b, tr.y + tr.height);
            adv = Math.max(adv, digitFm.advanceWidth("" + i));
        }
        if (adv <= 0) return { l: 0, r: 60, t: -70, b: 0, adv: 60 };
        return { l: l, r: r, t: t, b: b, adv: adv };
    }
    // two digits, worst case over all digit pairs: first digit's ink left to the second digit's ink right
    readonly property real refPairW: refInk.adv + refInk.r - refInk.l
    readonly property real refPairH: refInk.b - refInk.t
    readonly property real dateRatio: 0.16
    readonly property real dateGapRef: showDate ? refPairH * 0.22 : 0
    readonly property rect dateInk: { var f = dateRefFm.font; return dateRefFm.tightBoundingRect(dcf.dateText); }
    readonly property real dateRefH: showDate ? dateInk.height * dateRatio : 0
    readonly property real dateRefW: showDate ? dateInk.width * dateRatio : 0

    function fit(horiz) {
        var gap = (horiz ? 0.32 : 0.16) * refInk.adv;
        var w = Math.max(horiz ? refPairW * 2 + gap : refPairW, dateRefW);
        var h = (horiz ? refPairH : refPairH * 2 + gap) + dateGapRef + dateRefH;
        return Math.floor(100 * Math.min(width / w, height / h));
    }
    readonly property bool horiz: fit(true) > fit(false)
    readonly property real gapRatio: horiz ? 0.32 : 0.16
    readonly property real px: Math.max(8, fit(horiz))
    readonly property real k: px / 100
    readonly property real pairW: refPairW * k
    readonly property real pairH: refPairH * k
    readonly property real gapPx: gapRatio * refInk.adv * k

    // Own light drop shadow (the widget opts out of the global widget shadow)
    Item {
        id: ink
        anchors.fill: parent
        layer.enabled: dcf.visible
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.4
            shadowBlur: 0.3
            blurMax: 12
            shadowVerticalOffset: Math.max(1, Math.round(dcf.px * 0.02))
        }
        Item {
            id: clockBlock
            x: (ink.width - width) / 2
            width: dcf.horiz ? dcf.pairW * 2 + dcf.gapPx : dcf.pairW
            height: dcf.horiz ? dcf.pairH : dcf.pairH * 2 + dcf.gapPx
            y: (ink.height - height - (dcf.dateGapRef + dcf.dateRefH) * dcf.k) / 2

            DigiClockNumber {
                text: dcf.hh; px: dcf.px; boxW: dcf.pairW; boxH: dcf.pairH
                penX: -dcf.refInk.l * dcf.k; inkTop: dcf.refInk.t * dcf.k
                color: pal.deskPrimary
                x: 0; y: 0
            }
            DigiClockNumber {
                text: dcf.mm; px: dcf.px; boxW: dcf.pairW; boxH: dcf.pairH
                penX: -dcf.refInk.l * dcf.k; inkTop: dcf.refInk.t * dcf.k
                color: pal.deskOnSurface
                x: dcf.horiz ? dcf.pairW + dcf.gapPx : 0
                y: dcf.horiz ? 0 : dcf.pairH + dcf.gapPx
            }
        }

        // date: placed by its own ink too (its line box would add the font's leading)
        Item {
            visible: dcf.showDate
            x: (ink.width - width) / 2
            y: clockBlock.y + clockBlock.height + dcf.dateGapRef * dcf.k
            width: dcf.dateRefW * dcf.k; height: dcf.dateRefH * dcf.k
            Text {
                id: dateText
                readonly property real kd: font.pixelSize / 100
                x: -dcf.dateInk.x * kd
                y: -(dateFm.ascent + dcf.dateInk.y * kd)
                text: dcf.dateText
                font.family: globalState.fontSecondary; font.pixelSize: Math.max(7, dcf.px * dcf.dateRatio); font.weight: Font.Bold
                color: pal.deskOnSurface
            }
            FontMetrics { id: dateFm; font: dateText.font }
        }
    }
}
