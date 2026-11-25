import QtQuick
import "../appkit"

Item {
    id: topBar
    property alias searchField: searchField
    required property var mp
    opacity: (1 - mp.ppProg) * mp.uiVis
    visible: mp.ppProg < 0.995 && mp.uiVis > 0.01
    transform: Translate { y: -mp.ppProg * mp.px(90) }
    x: 0; y: 0
    width: parent.width
    height: mp.topH
    z: 20
    IconBtn {
        id: railBtn
        mp: topBar.mp
        x: (mp.px(96) - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        glyph: mp.sideCompact ? "menu" : "menu_open"
        enabled: mp.width >= mp.px(1040)
        tip: mp.sideCompact ? mp.tx("Expandir", "Expand") : mp.tx("Contraer", "Collapse")
        onClicked: mp.railCollapsed = !mp.railCollapsed
    }
    Row {
        id: logoRow
        x: mp.px(84)
        anchors.verticalCenter: parent.verticalCenter
        spacing: mp.px(10)
        opacity: mp.railE
        visible: opacity > 0.01
        ShapeView {
            mp: topBar.mp
            anchors.verticalCenter: parent.verticalCenter
            width: mp.px(36); height: width
            from: "Cookie9Sided"; to: "Cookie9Sided"
            fill: mp.cPrimCont
            Glyph { anchors.centerIn: parent; text: "library_music"; size: mp.px(20); color: mp.m3OnPrimCont }
        }
        T {
            mp: topBar.mp
            anchors.verticalCenter: parent.verticalCenter
            role: "titleLarge"
            emph: true
            text: mp.tx("Música", "Music")
        }
    }
    IconBtn {
        id: backBtn
        mp: topBar.mp
        x: mp.sideW + mp.px(4)
        anchors.verticalCenter: parent.verticalCenter
        visible: mp.canBack
        variant: "tonal"
        glyph: "arrow_back"
        tip: mp.tx("Volver (Alt+←)", "Back (Alt+←)")
        onClicked: mp.back()
    }
    Item {
        id: searchWrap
        anchors.left: parent.left; anchors.leftMargin: mp.sideW + mp.px(56)
        anchors.right: topRight.left; anchors.rightMargin: mp.px(16)
        anchors.verticalCenter: parent.verticalCenter
        height: mp.px(56)
        Field {
            id: searchField
            mp: topBar.mp
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(mp.px(720), parent.width)
            height: mp.px(56)
            color: mp.m3High
            glyph: "search"
            placeholder: mp.tx("Busca canciones, álbumes, artistas y listas", "Search songs, albums, artists and playlists")
            onEdited: (t) => { if (t.trim() !== "") mp.openSearch(); mp.search = t; }
            onEscaped: { if (text !== "") { text = ""; mp.search = ""; } else if (mp.view === "search") mp.back(); else mp.refocus(); }
            onAccepted: mp.refocus()
            IconBtn {
                mp: topBar.mp
                visible: searchField.text !== ""
                glyph: "close"
                onClicked: { searchField.text = ""; mp.search = ""; }
            }
            Connections { target: mp; function onSearchChanged() { if (searchField.text !== mp.search) searchField.text = mp.search; } }
        }
    }
    Row {
        id: topRight
        anchors.right: parent.right; anchors.rightMargin: mp.px(20)
        anchors.verticalCenter: parent.verticalCenter
        spacing: mp.px(8)
        PillBtn { mp: topBar.mp; visible: !mp.sideCompact; glyph: "library_add"; label: mp.tx("Añadir música", "Add music"); primary: true; implicitHeight: mp.px(48); onClicked: mp.impShow() }
        IconBtn { mp: topBar.mp; visible: mp.sideCompact; variant: "filled"; implicitWidth: mp.px(48); implicitHeight: mp.px(48); glyph: "library_add"; tip: mp.tx("Añadir música (Ctrl+I)", "Add music (Ctrl+I)"); onClicked: mp.impShow() }
    }
}
