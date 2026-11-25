import QtQuick
import ".."

// Weather card (frame/WxCard.qml) from the weather module; tabs, clicks or wheel rotate pages
CardBulgePopup {
    id: weatherBulgePopup
    moduleKey: "weather"
    openFlag: "weatherBulgeOpen"
    closeKey: "weather"
    natW: vert ? 400 : 690
    natDepth: vert ? 640 : 330

    readonly property int pageCount: 4
    property int page: 0
    property int dir: 1
    function step(d) { dir = d; page = (page + d + pageCount) % pageCount; }
    function goTo(i) { if (i === page) return; dir = i > page ? 1 : -1; page = i; }

    cardComponent: Component {
        WxCard {
            vert: weatherBulgePopup.vert
            page: weatherBulgePopup.page
            dir: weatherBulgePopup.dir
            onStep: (d) => weatherBulgePopup.step(d)
            onJump: (i) => weatherBulgePopup.goTo(i)
        }
    }
}
