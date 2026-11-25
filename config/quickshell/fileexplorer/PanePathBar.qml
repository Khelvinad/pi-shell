import QtQuick
import QtQuick.Layouts
import "../appkit"
import "../ui" as RcUi

RowLayout {
    property alias searchField: searchField
    property alias crumbBox: crumbBox
    required property var fm
    required property var pane
    Layout.fillWidth: true
    spacing: 2
    AppIconBtn { glyph: "arrow_back"; tip: fm.tx("Atrás (Alt+←)", "Back (Alt+←)"); enabled: pane.histIdx > 0; onClicked: { pane.activate(); pane.back(); } }
    AppIconBtn { visible: !pane.narrow; glyph: "arrow_forward"; tip: fm.tx("Adelante (Alt+→)", "Forward (Alt+→)"); enabled: pane.histIdx < pane.hist.length - 1; onClicked: { pane.activate(); pane.forward(); } }
    AppIconBtn { glyph: "arrow_upward"; tip: fm.tx("Subir (Alt+↑)", "Up (Alt+↑)"); enabled: pane.parentPath !== ""; onClicked: { pane.activate(); pane.up(); } }
    AppIconBtn { visible: !pane.narrow; glyph: "refresh"; tip: fm.tx("Recargar (Ctrl+R)", "Reload (Ctrl+R)"); onClicked: { pane.activate(); pane.reload(); } }
    Item { width: 4; height: 1 }

    Rectangle {
        id: crumbBox
        Layout.fillWidth: true
        Layout.minimumWidth: fm.px(56)
        Layout.preferredHeight: fm.px(32)
        radius: fm.rc(height / 2)
        color: fm.bgField
        border.width: pathIn.activeFocus ? 1 : 0
        border.color: fm.ga(fm.cPrimary, 0.6)
        property bool editing: false
        function startEdit() {
            editing = true;
            pathIn.text = pane.isTrash ? "trash://" : pane.path;
            pathIn.forceActiveFocus();
            pathIn.selectAll();
        }
        MouseArea {
            anchors.fill: parent
            visible: !crumbBox.editing
            cursorShape: Qt.IBeamCursor
            onClicked: pane.editPath()
        }
        ListView {
            RcUi.RoundClip { target: crumbList }
            id: crumbList
            visible: !crumbBox.editing
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            orientation: ListView.Horizontal
            interactive: false
            clip: true
            model: pane.crumbs
            onCountChanged: Qt.callLater(function () { crumbList.positionViewAtEnd(); })
            onWidthChanged: Qt.callLater(function () { crumbList.positionViewAtEnd(); })
            delegate: Item {
                id: cd
                required property var modelData
                required property int index
                readonly property bool last: index === crumbList.count - 1
                height: crumbList.height
                width: cdRow.width
                Row {
                    id: cdRow
                    anchors.verticalCenter: parent.verticalCenter
                    Glyph {
                        visible: cd.index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "chevron_right"
                        size: fm.px(16)
                        color: fm.cMuted
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        height: fm.px(24)
                        radius: fm.rc(height / 2)
                        width: cdIn.width + fm.px(16)
                        color: cdDrop.containsDrag ? fm.selStrong : (cdHov.hovered ? fm.hovCol : "transparent")
                        Behavior on color { ColorAnimation { duration: fm.themeSwitching ? 0 : 140 } }
                        Row {
                            id: cdIn
                            anchors.centerIn: parent
                            spacing: 4
                            Glyph {
                                visible: cd.modelData.icon !== ""
                                anchors.verticalCenter: parent.verticalCenter
                                text: cd.modelData.icon
                                size: fm.px(15)
                                color: cd.last ? fm.cPrimary : fm.cOnSurfVar
                            }
                            Text {
                                visible: cd.modelData.n !== ""
                                anchors.verticalCenter: parent.verticalCenter
                                text: cd.modelData.n
                                font.family: fm.fontB
                                font.pixelSize: fm.px(12.5)
                                font.weight: cd.last ? Font.DemiBold : Font.Medium
                                color: cd.last ? fm.cOnSurface : fm.cOnSurfVar
                            }
                        }
                        HoverHandler { id: cdHov; cursorShape: Qt.PointingHandCursor }
                        MouseArea { anchors.fill: parent; onClicked: { pane.activate(); pane.go(cd.modelData.p); } }
                        DropArea {
                            id: cdDrop
                            anchors.fill: parent
                            enabled: !pane.isTrash
                            onEntered: (d) => { if (!d.hasUrls) d.accepted = false; }
                            onDropped: (d) => fm.handleDrop(d, cd.modelData.p, cdDrop)
                        }
                    }
                }
            }
        }
        TextInput {
            id: pathIn
            visible: crumbBox.editing
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: fm.cOnSurface
            font.family: fm.fontB
            font.pixelSize: fm.px(12.5)
            selectByMouse: true
            selectionColor: fm.ga(fm.cPrimary, 0.45)
            selectedTextColor: fm.cOnSurface
            onAccepted: {
                crumbBox.editing = false;
                pane.go(fm.expandPath(text, pane.isTrash ? fm.home : pane.path));
                pane.focusKeys();
            }
            Keys.onEscapePressed: (e) => { crumbBox.editing = false; pane.focusKeys(); e.accepted = true; }
            onActiveFocusChanged: if (!activeFocus) crumbBox.editing = false
        }
    }
    Item { width: 4; height: 1 }

    AppField {
        id: searchField
        Layout.preferredWidth: pane.narrow ? Math.max(fm.px(96), pane.width * 0.3) : Math.max(fm.px(150), Math.min(fm.px(270), pane.width * 0.27))
        glyph: pane.deep ? "travel_explore" : "search"
        placeholder: pane.deep ? fm.tx("Buscar en subcarpetas…", "Search subfolders…") : fm.tx("Filtrar  (*.png, foto?)", "Filter  (*.png, photo?)")
        text: pane.query
        onEdited: (t) => pane.query = t
        onAccepted: { if (pane.query.trim() !== "" && !pane.deep) pane.deep = true; else if (pane.deep) pane.startSearch(); }
        onEscaped: { if (pane.query !== "") pane.query = ""; else { pane.deep = false; pane.focusKeys(); } }
        onDownPressed: pane.focusKeys()
        AppIconBtn {
            visible: pane.query !== ""
            width: fm.px(24); height: fm.px(24); gsize: fm.px(15)
            glyph: "close"
            onClicked: { pane.query = ""; pane.focusKeys(); }
        }
        AppIconBtn {
            width: fm.px(24); height: fm.px(24); gsize: fm.px(15)
            glyph: "account_tree"
            active: pane.deep
            enabled: !pane.isTrash
            tip: fm.tx("Buscar también en subcarpetas (Enter)", "Also search subfolders (Enter)")
            onClicked: pane.deep = !pane.deep
        }
    }
    Item { width: 2; height: 1 }
    Seg {
        visible: !pane.miller && !pane.narrow
        cellW: fm.px(34)
        current: pane.view
        options: [
            { value: "grid", icon: "grid_view", tip: fm.tx("Iconos grandes (Ctrl+1)", "Large icons (Ctrl+1)") },
            { value: "list", icon: "view_list", tip: fm.tx("Lista detallada (Ctrl+2)", "Detailed list (Ctrl+2)") },
            { value: "compact", icon: "view_module", tip: fm.tx("Cuadrícula compacta (Ctrl+3)", "Compact grid (Ctrl+3)") }
        ]
        onPicked: (v) => { pane.setView(v); pane.focusKeys(); }
    }
    AppIconBtn {
        id: sortBtn
        glyph: "sort"
        tip: fm.tx("Ordenar", "Sort")
        onClicked: { var g = sortBtn.mapToItem(null, 0, sortBtn.height + 4); fm.sortMenu(g.x, g.y); }
    }
    AppIconBtn {
        glyph: "filter_alt"
        tip: fm.tx("Filtros avanzados", "Advanced filters")
        active: pane.filtersOpen || pane.filterActive
        onClicked: pane.filtersOpen = !pane.filtersOpen
    }
    AppIconBtn {
        visible: pane.width > fm.px(440)
        glyph: fm.showHidden ? "visibility" : "visibility_off"
        tip: fm.tx("Archivos ocultos (Ctrl+H)", "Hidden files (Ctrl+H)")
        active: fm.showHidden
        onClicked: fm.showHidden = !fm.showHidden
    }
}
