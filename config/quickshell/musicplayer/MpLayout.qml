import QtQuick

Item {
    id: keyRoot
    property alias menuCol: menuLayer.menuCol
    property alias searchField: topBar.searchField
    property alias lyrSync: lyrSync
    property alias albumHero: albumHero
    property alias artistHero: artistHero
    property alias collectionHero: collectionHero
    property alias playlistHero: playlistHero
    property alias queueHero: queueHero
    property alias searchHero: searchHero
    property alias searchSongsHero: searchSongsHero
    property alias songsHero: songsHero
    property alias rootBg: rootBg
    required property var mp
    anchors.fill: parent
    focus: true
    Keys.onPressed: (e) => {
        if (mp.modal) return;
        var ctrl = e.modifiers & Qt.ControlModifier, alt = e.modifiers & Qt.AltModifier;
        if (e.key === Qt.Key_Space) { mp.togglePlay(); e.accepted = true; }
        else if (e.key === Qt.Key_Right && ctrl) { mp.next(false); e.accepted = true; }
        else if (e.key === Qt.Key_Left && ctrl) { mp.prev(); e.accepted = true; }
        else if (e.key === Qt.Key_Left && alt) { mp.back(); e.accepted = true; }
        else if (e.key === Qt.Key_Backspace) { mp.back(); e.accepted = true; }
        else if (e.key === Qt.Key_Right) { mp.seekBy(5); e.accepted = true; }
        else if (e.key === Qt.Key_Left) { mp.seekBy(-5); e.accepted = true; }
        else if ((e.key === Qt.Key_Up || e.key === Qt.Key_Down) && alt && mp.ordered && mp.selCount === 1) {
            var i = mp.selIndices()[0], j = i + (e.key === Qt.Key_Up ? -1 : 1);
            if (j >= 0 && j < mp.curItems.length) {
                if (mp.view === "queue") { mp.moveInQueue(i, j); var s = {}; s[j] = true; mp.selIdx = s; mp.selRev++; }
                else mp.movePlaylistItem(mp.viewArg, i, j);
            }
            e.accepted = true;
        }
        else if (e.key === Qt.Key_Up && !ctrl) { mp.setVolume(mp.volume + 0.05); e.accepted = true; }
        else if (e.key === Qt.Key_Down && !ctrl) { mp.setVolume(mp.volume - 0.05); e.accepted = true; }
        else if (e.key === Qt.Key_M && !ctrl) { mp.muted = !mp.muted; e.accepted = true; }
        else if (e.key === Qt.Key_A && ctrl) { mp.selectAll(); e.accepted = true; }
        else if (e.key === Qt.Key_Delete) { mp.deleteKey(); e.accepted = true; }
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && mp.selCount) { mp.playFromView(mp.selIndices()[0]); e.accepted = true; }
    }

Rectangle {
    id: rootBg
    anchors.fill: parent
    color: mp.lyrFull ? mp.bgLyrFull : mp.bgWindow
    border.width: mp.lyrFull ? 0 : 1
    border.color: mp.ga(mp.cMuted, mp.alloyLine * 0.55)
    Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 340; easing.type: Easing.OutCubic } }
    clip: true

    MpTopBar { id: topBar; mp: keyRoot.mp }

    MpSidebar { id: sidebar; mp: keyRoot.mp }

    MainArea { id: mainArea; mp: keyRoot.mp }

    Component {
        id: songsHero
        SongsHero { id: songsHeroItem; mp: keyRoot.mp }
    }
    Component {
        id: albumHero
        AlbumHero { id: albumHeroItem; mp: keyRoot.mp }
    }
    Component {
        id: artistHero
        ArtistHero { id: artistHeroItem; mp: keyRoot.mp }
    }
    Component {
        id: playlistHero
        PlaylistHero { id: playlistHeroItem; mp: keyRoot.mp }
    }
    Component {
        id: queueHero
        QueueHero { id: queueHeroItem; mp: keyRoot.mp }
    }

    Component {
        id: collectionHero
        CollectionHero { id: collectionHeroItem; mp: keyRoot.mp }
    }
    Component {
        id: searchSongsHero
        SearchSongsHero { id: searchSongsHeroItem; mp: keyRoot.mp }
    }
    Component {
        id: searchHero
        SearchHero { id: searchHeroItem; mp: keyRoot.mp }
    }

    PlayerPage { id: playerPage; mp: keyRoot.mp }

    PlayerBar { id: playerBar; mp: keyRoot.mp }

    FullLyrics { id: lyrFs; mp: keyRoot.mp }

    ImportLayer { id: impLayer; mp: keyRoot.mp }

    TagEditor { id: edLayer; mp: keyRoot.mp }

    LyricSync {
        id: lyrSync
        mp: keyRoot.mp
        anchors.fill: parent
        z: 125
    }

    MpDialog { id: dlgLayer; mp: keyRoot.mp }

    MpMenu { id: menuLayer; mp: keyRoot.mp }

    MpToast { id: toastBox; mp: keyRoot.mp }

    Rectangle {
        id: tipBox
        z: 170
        Spring { mp: keyRoot.mp; id: tipS; token: "spatialFast"; eps: 0.002; target: mp.tipShown && mp.tipText !== "" ? 1 : 0 }
        visible: tipS.value > 0.01
        x: Math.max(6, Math.min(rootBg.width - width - 6, mp.tipX - width / 2))
        y: mp.tipY + height > rootBg.height - 6 ? mp.tipY - height - 40 : mp.tipY
        width: tipT.implicitWidth + px(24)
        height: px(32)
        radius: mp.rc(height / 2)
        color: mp.m3InvSurf
        scale: Math.max(0, tipS.value)
        opacity: Math.min(1, Math.max(0, tipS.value))
        transformOrigin: Item.Top
        T { mp: keyRoot.mp; id: tipT; anchors.centerIn: parent; role: "labelLarge"; text: mp.tipText; color: mp.m3InvOnSurf }
    }

    DropArea {
        anchors.fill: parent
        z: 200
        enabled: !mp.edOpen && !mp.lsOpen
        onEntered: (drag) => {
            if (!drag.hasUrls || mp.impBusy) { drag.accepted = false; return; }
            drag.accept(Qt.CopyAction);
            mp.impHover = true;
        }
        onExited: mp.impHover = false
        onDropped: (drop) => mp.impHandleDrop(drop)
    }
}
}
