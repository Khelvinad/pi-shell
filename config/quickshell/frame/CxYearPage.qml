import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Year overview: 12 month tiles with a dot per day; click opens the month, wheel changes year
WxPage {
    id: yp
    property bool vert: false
    property Item cal: null
    property var now: new Date()
    signal pickMonth()
    property int yy: 2000
    onShownChanged: if (shown && cal) yy = cal.viewY
    readonly property var loc: Qt.locale(localeCode())
    readonly property int firstDow: loc.firstDayOfWeek % 7
    readonly property int cols: vert ? 3 : 4
    readonly property int rows: 12 / cols
    readonly property real gap: 6
    property real yearDir: 1
    function shiftYear(n) { yearDir = n; yy += n; yfade.snap(0.2); yfade.target = 1; yslide.snap(n * 30); yslide.target = 0; }
    Spring { id: yfade; token: "effectsDefault"; target: 1 }
    Spring { id: yslide; token: "spatialDefault"; target: 0 }

    Item {
        id: head
        width: yp.width
        height: 36
        opacity: yp.st(0)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: yp.yy
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(18 * globalState.fontScale); font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: m3.inkSurface
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            CxIconBtn { icon: "today"; visible: yp.yy !== yp.now.getFullYear(); onClicked: yp.shiftYear(yp.now.getFullYear() - yp.yy) }
            CxIconBtn { icon: "chevron_left"; onClicked: yp.shiftYear(-1) }
            CxIconBtn { icon: "chevron_right"; onClicked: yp.shiftYear(1) }
        }
    }

    Item {
        id: grid
        y: head.height + 10
        width: yp.width
        height: yp.height - y
        readonly property real tw: (width - (yp.cols - 1) * yp.gap) / yp.cols
        readonly property real th: (height - (yp.rows - 1) * yp.gap) / yp.rows
        opacity: Math.max(0, Math.min(1, yfade.value))
        transform: Translate { x: yslide.value }

        Repeater {
            model: 12
            Rectangle {
                id: tile
                required property int index
                readonly property bool thisMonth: yp.yy === yp.now.getFullYear() && index === yp.now.getMonth()
                readonly property bool viewed: yp.cal && yp.cal.viewY === yp.yy && yp.cal.viewM === index
                readonly property real r: yp.st(1 + Math.floor(index / yp.cols) * 0.5 + (index % yp.cols) * 0.15)
                readonly property var marks: Cx.monthMarks(globalState.calendarEvents, yp.yy, index)
                readonly property var hol: globalState.calHolidays ? Cx.monthHolidays(globalState.holidayMap, yp.yy, index) : ({})
                x: (index % yp.cols) * (grid.tw + yp.gap)
                y: Math.floor(index / yp.cols) * (grid.th + yp.gap)
                width: grid.tw; height: grid.th
                radius: m3.cWidget(16)
                color: thisMonth ? m3.secondaryContainer : (tileMa.containsMouse ? m3.cardTileHi : m3.cardTile)
                border.width: viewed && !thisMonth ? 1.5 : 0
                border.color: m3.primary
                Behavior on color { M3ColorAnim { ms: m3.durFast } }
                opacity: r
                Spring { id: tileP; token: "spatialFast"; target: tileMa.pressed ? 0.94 : 1 }
                scale: tileP.value * (0.9 + 0.1 * r)

                Text {
                    id: mName
                    x: 9; y: 6
                    text: yp.loc.standaloneMonthName(tile.index, Locale.ShortFormat)
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                    font.capitalization: Font.Capitalize
                    color: tile.thisMonth ? m3.inkSecondaryContainer : m3.primary
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: 9
                    anchors.verticalCenter: mName.verticalCenter
                    readonly property int n: Object.keys(tile.marks).length
                    visible: n > 0
                    text: n
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Bold
                    color: tile.thisMonth ? m3.inkSecondaryContainer : m3.inkSurfaceVariant
                }
                Canvas {
                    id: dots
                    x: 8
                    y: mName.y + mName.height + 3
                    width: tile.width - 16
                    height: tile.height - y - 6
                    readonly property var key: [yp.yy, tile.index, tile.marks, tile.hol, yp.now.getDate(), tile.thisMonth, width, height, m3.primary, m3.tertiary, m3.secondary, m3.inkSurface, yp.firstDow]
                    onKeyChanged: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.reset();
                        var cells = Cx.matrix(yp.yy, tile.index, yp.firstDow);
                        var cw = width / 7, ch = height / 6;
                        var rr = Math.max(1.4, Math.min(cw, ch) * 0.3);
                        var today = Cx.dayStart(yp.now.getFullYear(), yp.now.getMonth(), yp.now.getDate());
                        for (var i = 0; i < 42; i++) {
                            var c = cells[i];
                            if (!c.inMonth) continue;
                            var cx = (i % 7 + 0.5) * cw, cy = (Math.floor(i / 7) + 0.5) * ch;
                            var mk = tile.marks[c.d];
                            var hk = tile.hol[c.d] || "";
                            var t = Cx.dayStart(c.y, c.m, c.d);
                            var big = mk || hk === "public" || hk === "regional";
                            ctx.beginPath();
                            ctx.arc(cx, cy, big ? rr * 1.25 : rr, 0, Math.PI * 2);
                            ctx.fillStyle = mk ? m3.css(m3.primary) : hk === "public" ? m3.css(m3.tertiary) : hk === "regional" ? m3.css(m3.secondary)
                                          : m3.css(m3.alpha(m3.inkSurface, t < today ? 0.12 : 0.28));
                            ctx.fill();
                            if (mk && hk === "public") {      // event on a holiday: tertiary ring around the primary dot
                                ctx.beginPath();
                                ctx.arc(cx, cy, rr * 1.25 + 1.2, 0, Math.PI * 2);
                                ctx.lineWidth = 1.2;
                                ctx.strokeStyle = m3.css(m3.tertiary);
                                ctx.stroke();
                            }
                            if (t === today) {
                                ctx.beginPath();
                                ctx.arc(cx, cy, rr * 2.1, 0, Math.PI * 2);
                                ctx.lineWidth = 1.4;
                                ctx.strokeStyle = m3.css(m3.tertiary);
                                ctx.stroke();
                            }
                        }
                    }
                }
                MouseArea {
                    id: tileMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (yp.cal) { yp.cal.showMonth(yp.yy, tile.index); yp.pickMonth(); }
                    onWheel: (w) => w.accepted = false
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            z: -1
            property real acc: 0
            onWheel: (w) => {
                acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                if (Math.abs(acc) >= 120) { yp.shiftYear(acc < 0 ? 1 : -1); acc = 0; }
            }
        }
    }
}
