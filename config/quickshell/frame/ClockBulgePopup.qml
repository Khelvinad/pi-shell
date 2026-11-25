import QtQuick
import ".."
import "CxLogic.js" as Cx

// Calendar card (frame/CxCard.qml) from the clock module; holds the selected day and shown month
CardBulgePopup {
    id: clockBulgePopup
    moduleKey: "clock"
    openFlag: "clockBulgeOpen"
    closeKey: "clock"
    natW: vert ? 420 : 760
    natDepth: vert ? 780 : 430
    holdOpen: globalState.calEventInputFocused

    readonly property int pageCount: 5
    property int page: 0
    property int dir: 1
    function step(d) { dir = d; page = (page + d + pageCount) % pageCount; }
    function goTo(i) { if (i === page) return; dir = i > page ? 1 : -1; page = i; }

    property int selY: 2000
    property int selM: 0
    property int selD: 1
    property int viewY: 2000
    property int viewM: 0
    property int monthDir: 1
    readonly property string selKey: Cx.key(selY, selM, selD)

    function select(y, m, d) {
        selY = y; selM = m; selD = d;
        if (y !== viewY || m !== viewM) showMonth(y, m);
    }
    function showMonth(y, m) {
        monthDir = (y * 12 + m) >= (viewY * 12 + viewM) ? 1 : -1;
        viewY = y; viewM = m;
    }
    function shiftMonth(n) {
        var t = viewY * 12 + viewM + n;
        showMonth(Math.floor(t / 12), ((t % 12) + 12) % 12);
    }
    function shiftDay(n) { var dt = new Date(selY, selM, selD + n); select(dt.getFullYear(), dt.getMonth(), dt.getDate()); }
    function goToday() { var d = new Date(); select(d.getFullYear(), d.getMonth(), d.getDate()); }
    function openDay(y, m, d) { select(y, m, d); goTo(1); }

    function relDay(delta) {
        if (delta === 0) return tr("cx_today");
        if (delta === 1) return tr("cx_tomorrow");
        if (delta === -1) return tr("cx_yesterday");
        return delta > 0 ? tr("cx_in_days").replace("%1", delta) : tr("cx_days_ago").replace("%1", -delta);
    }
    function countText(n) { return n === 0 ? tr("cx_free_day") : n === 1 ? tr("cx_event_1") : tr("cx_events_n").replace("%1", n); }

    Component.onCompleted: { var d = new Date(); selY = viewY = d.getFullYear(); selM = viewM = d.getMonth(); selD = d.getDate(); }
    onIsOpenChanged: {
        if (isOpen) {
            if (!globalState.calEventInputFocused) goToday();
        } else if (globalState.calEventInputFocused) globalState.calEventInputFocused = false;
    }

    cardComponent: Component {
        CxCard {
            vert: clockBulgePopup.vert
            cal: clockBulgePopup
            page: clockBulgePopup.page
            dir: clockBulgePopup.dir
            onStep: (d) => clockBulgePopup.step(d)
            onJump: (i) => clockBulgePopup.goTo(i)
        }
    }
}
