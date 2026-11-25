import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: sidebar
    required property var mp
    opacity: (1 - mp.ppProg) * mp.uiVis
    visible: mp.ppProg < 0.995 && mp.uiVis > 0.01
    transform: Translate { y: -mp.ppProg * mp.px(90) }
    x: 0; y: mp.topH
    width: mp.sideW
    height: parent.height - mp.topH - mp.barH
    clip: true

    Column {
        id: sideTop
        x: mp.px(12); y: mp.px(4)
        width: parent.width - mp.px(24)
        spacing: mp.px(2)
        Item {
            width: parent.width
            height: mp.px(76)
            EFab {
                mp: sidebar.mp
                x: (parent.width - width) / 2 * (1 - mp.railE) + mp.px(4) * mp.railE
                y: mp.px(4)
                glyph: "add"
                text: mp.tx("Nueva lista", "New playlist")
                extended: !mp.sideCompact
                tone: "tertiary"
                tip: mp.tx("Nueva lista (Ctrl+N)", "New playlist (Ctrl+N)")
                onClicked: mp.newPlaylistDlg([])
            }
        }
        NavItem { mp: sidebar.mp; width: parent.width; compact: mp.sideCompact; glyph: "home"; label: mp.tx("Inicio", "Home"); active: mp.view === "home"; onClicked: mp.go("home") }
        NavItem { mp: sidebar.mp; width: parent.width; compact: mp.sideCompact; glyph: "explore"; label: mp.tx("Explorar", "Explore"); active: mp.view === "explore" || mp.view === "collection"; onClicked: mp.go("explore") }
        NavItem { mp: sidebar.mp; width: parent.width; compact: mp.sideCompact; glyph: "cloud_download"; label: mp.tx("En línea", "Online"); active: mp.view === "online"; onClicked: { mp.go("online"); mp.onlineCheck(); Qt.callLater(function () { onlField.input.forceActiveFocus(); }); } }
        NavItem { mp: sidebar.mp; visible: !!mp.gs; width: parent.width; compact: mp.sideCompact; glyph: "settings"; label: mp.tx("Ajustes", "Settings"); active: mp.view === "settings"; onClicked: mp.go("settings") }
        Item { width: 1; height: mp.px(12) }
        T {
            mp: sidebar.mp
            x: mp.px(16)
            visible: mp.railE > 0.01
            opacity: mp.railE
            role: "titleSmall"
            emph: true
            text: mp.tx("Tus listas", "Your playlists")
            color: mp.cOnSurfVar
            bottomPadding: mp.px(6)
        }
    }

    ListView {
        RcUi.RoundClip { target: sidePl }
        id: sidePl
        visible: mp.railE > 0.01
        opacity: mp.railE
        anchors.top: sideTop.bottom
        anchors.bottom: sideFoot.top
        x: mp.px(12)
        width: parent.width - mp.px(24)
        clip: true
        spacing: mp.px(2)
        boundsBehavior: Flickable.StopAtBounds
        model: { var _p = mp.plRev; return mp.playlists.slice(); }
        ScrollBar.vertical: AppScrollBar {}
        delegate: Item {
            id: spd
            required property var modelData
            width: sidePl.width
            height: mp.px(60)
            readonly property bool act: mp.view === "playlist" && mp.viewArg === modelData.id
            Spring { mp: sidebar.mp; id: spdSel; token: "spatialFast"; eps: 0.002; target: spd.act ? 1 : 0 }
            Spring { mp: sidebar.mp; id: spdHovS; token: "effectsFast"; target: spdMa.containsMouse ? 1 : 0 }
            Rectangle { anchors.fill: parent; radius: mp.rc(mp.px(30)); color: mp.cOnSurface; opacity: 0.08 * Math.max(0, spdHovS.value) }
            Rectangle {
                height: parent.height
                width: parent.width * Math.max(0, spdSel.value)
                radius: mp.rc(mp.px(30))
                color: mp.m3SecCont
                visible: spdSel.value > 0.01
            }
            Mosaic {
                id: spdArt
                mp: sidebar.mp
                x: mp.px(10); anchors.verticalCenter: parent.verticalCenter
                width: mp.px(40); height: width; r: mp.px(12)
                glyph: spd.modelData.fav ? "favorite" : "queue_music"
                arts: { var _r = mp.libRev, _p = mp.plRev; return mp.plArts(spd.modelData); }
            }
            Column {
                anchors.left: spdArt.right; anchors.leftMargin: mp.px(12)
                anchors.right: parent.right; anchors.rightMargin: mp.px(14)
                anchors.verticalCenter: parent.verticalCenter
                T {
                    mp: sidebar.mp
                    width: parent.width
                    role: "labelLarge"
                    emph: spd.act
                    text: spd.modelData.name
                    color: spd.act ? mp.m3OnSecCont : mp.cOnSurface
                }
                T {
                    mp: sidebar.mp
                    width: parent.width
                    role: "bodySmall"
                    text: { var _p = mp.plRev; return mp.tx("Lista", "Playlist") + " · " + mp.songsLabel(spd.modelData.tracks.length); }
                    color: spd.act ? mp.m3OnSecCont : mp.cOnSurfVar
                }
            }
            MouseArea {
                id: spdMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (m) => {
                    if (m.button === Qt.RightButton) { var g = mapToItem(mp.rootBg, m.x, m.y); mp.playlistMenu(spd.modelData, g.x, g.y); }
                    else mp.go("playlist", spd.modelData.id);
                }
                onDoubleClicked: if (spd.modelData.tracks.length) mp.playPaths(spd.modelData.tracks, 0, spd.modelData.name)
            }
        }
    }

    Item {
        id: sideFoot
        anchors.bottom: parent.bottom
        x: mp.px(12)
        width: parent.width - mp.px(24)
        height: mp.sideCompact ? mp.px(100) : mp.px(64)
        Column {
            visible: mp.railE > 0.01
            opacity: mp.railE
            anchors.left: parent.left; anchors.leftMargin: mp.px(12)
            anchors.right: footBtns.left; anchors.rightMargin: mp.px(6)
            anchors.verticalCenter: parent.verticalCenter
            T {
                mp: sidebar.mp
                width: parent.width
                role: "labelLarge"
                text: mp.scanning ? mp.tx("Buscando música…", "Scanning…") : mp.songsLabel(mp.tracks.length)
                color: mp.cOnSurface
            }
            T {
                mp: sidebar.mp
                width: parent.width
                role: "bodySmall"
                text: mp.scanning ? (mp.scanTotal ? mp.scanDone + " / " + mp.scanTotal : "") : mp.fmtLong(mp.sumDur(mp.tracks))
                color: mp.cOnSurfVar
            }
        }
        Row {
            id: footBtns
            visible: !mp.sideCompact
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            IconBtn { mp: sidebar.mp; glyph: "refresh"; tip: mp.tx("Volver a escanear (F5)", "Rescan (F5)"); enabled: !mp.scanning; onClicked: mp.rescan(false) }
            IconBtn { mp: sidebar.mp; glyph: "folder_managed"; tip: mp.tx("Carpetas de la biblioteca", "Library folders"); onClicked: mp.dlgKind = "libdirs" }
        }
        Column {
            visible: mp.sideCompact
            anchors.centerIn: parent
            spacing: mp.px(4)
            IconBtn { mp: sidebar.mp; anchors.horizontalCenter: parent.horizontalCenter; glyph: "refresh"; tip: mp.tx("Volver a escanear (F5)", "Rescan (F5)"); enabled: !mp.scanning; onClicked: mp.rescan(false) }
            IconBtn { mp: sidebar.mp; anchors.horizontalCenter: parent.horizontalCenter; glyph: "folder_managed"; tip: mp.tx("Carpetas de la biblioteca", "Library folders"); onClicked: mp.dlgKind = "libdirs" }
        }
    }
}
