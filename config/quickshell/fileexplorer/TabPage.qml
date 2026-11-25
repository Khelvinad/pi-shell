import QtQuick
import QtQuick.Window
import QtQuick.Controls

Item {
    id: page
    readonly property var fm: Window.window
    property int tabIndex: 0
    property string startPath: ""
    property bool dual: false
    property int activeIdx: 0
    property real split: 0.5
    readonly property bool isCur: tabIndex === fm.curTab
    readonly property var activePane: (dual && activeIdx === 1) ? paneB : paneA
    readonly property string tabTitle: activePane.isTrash ? fm.tx("Papelera", "Trash")
                                     : (activePane.deepActive ? "“" + activePane.query.trim() + "”"
                                     : (activePane.path === "" ? "…" : fm.baseName(activePane.path)))
    readonly property string tabIcon: activePane.isTrash ? "delete" : (activePane.deepActive ? "search" : (fm.placeIcons[activePane.path] || "folder"))
    function syncTab() {
        if (tabIndex >= 0 && tabIndex < fm.tabsModel.count) {
            fm.tabsModel.setProperty(tabIndex, "title", tabTitle);
            fm.tabsModel.setProperty(tabIndex, "icon", tabIcon);
        }
    }
    onTabTitleChanged: syncTab()
    onTabIconChanged: syncTab()
    onTabIndexChanged: syncTab()
    onIsCurChanged: if (isCur) { fm.curPage = page; Qt.callLater(fm.refocus); }
    function otherOf(p) { return p === paneA ? paneB : paneA; }
    // a device went away: panes showing it go to `to`
    function evacuate(root, to) {
        [paneA, paneB].forEach(function (pn) {
            if (pn && pn.path && (pn.path === root || pn.path.indexOf(root + "/") === 0)) pn.go(to);
        });
    }
    function collectPaths(s) { paneA.collectPaths(s); if (dual) paneB.collectPaths(s); }
    onDualChanged: {
        if (dual) {
            if (paneB.path === "") paneB.go(paneA.isTrash ? "" : paneA.path);
            activeIdx = 1;
            Qt.callLater(paneB.focusKeys);
        } else {
            activeIdx = 0;
            Qt.callLater(paneA.focusKeys);
        }
        fm.updateWatch();
    }
    Component.onCompleted: {
        paneA.go(startPath);
        if (isCur) { fm.curPage = page; Qt.callLater(fm.refocus); }
    }

    FmPane {
        id: paneA
        host: page
        paneIdx: 0
        x: 0
        y: 0
        height: page.height
        width: page.dual ? Math.round((page.width - 10) * page.split) : page.width
    }
    Item {
        visible: page.dual
        x: paneA.width
        width: 10
        height: page.height
        Rectangle {
            anchors.centerIn: parent
            width: 4
            height: fm.px(44)
            radius: fm.rc(2)
            color: splitMa.containsMouse || splitMa.pressed ? fm.ga(fm.cPrimary, 0.6) : fm.ga(fm.cOnSurfVar, 0.16)
            Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 160 } }
        }
        MouseArea {
            id: splitMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.SplitHCursor
            onPositionChanged: (m) => {
                if (!pressed) return;
                var gx = mapToItem(page, m.x, 0).x;
                page.split = Math.max(0.22, Math.min(0.78, gx / page.width));
            }
            onDoubleClicked: page.split = 0.5
        }
    }
    FmPane {
        id: paneB
        host: page
        paneIdx: 1
        visible: page.dual
        x: paneA.width + 10
        y: 0
        height: page.height
        width: page.width - x
    }
}
