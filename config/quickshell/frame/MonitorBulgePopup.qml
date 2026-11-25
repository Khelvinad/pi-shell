import QtQuick
import ".."

// System monitor card (frame/MonCard.qml) from the monitor module; tabs, clicks or wheel rotate pages
CardBulgePopup {
    id: monBulgePopup
    moduleKey: "monitor"
    openFlag: "monBulgeOpen"
    closeKey: "mon"
    natW: vert ? 400 : 710
    natDepth: vert ? 660 : 340

    readonly property int pageCount: 5
    property int page: 0
    property int dir: 1
    function step(d) { dir = d; page = (page + d + pageCount) % pageCount; }
    function goTo(i) { if (i === page) return; dir = i > page ? 1 : -1; page = i; }

    cardComponent: Component {
        MonCard {
            vert: monBulgePopup.vert
            page: monBulgePopup.page
            dir: monBulgePopup.dir
            onStep: (d) => monBulgePopup.step(d)
            onJump: (i) => monBulgePopup.goTo(i)
        }
    }
}
