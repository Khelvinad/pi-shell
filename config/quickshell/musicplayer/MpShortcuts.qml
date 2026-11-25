import QtQuick

Item {
    required property var mp

    Shortcut { sequence: "Escape"; enabled: mp.menuOpen || mp.dlgKind !== "" || mp.impOpen || mp.edOpen || mp.lyrFull || mp.playerOpen || mp.lsOpen
        onActivated: {
            if (mp.menuOpen) mp.menuOpen = false;
            else if (mp.lsOpen) { mp.lyrSync.escapeKey(); return; }
            else if (mp.dlgKind !== "") mp.closeDlg();
            else if (mp.edOpen) { if (!mp.edSaving) mp.edOpen = false; }
            else if (mp.impOpen && !mp.impBusy) mp.impOpen = false;
            else if (mp.lyrFull) mp.setLyrFull(false);
            else if (mp.playerOpen) mp.playerOpen = false;
            Qt.callLater(mp.refocus);
        }
    }
    Shortcut { sequence: "Ctrl+F"; enabled: !mp.modal; onActivated: { mp.searchField.input.forceActiveFocus(); mp.searchField.input.selectAll(); } }
    Shortcut { sequence: "Ctrl+I"; enabled: !mp.modal; onActivated: mp.impShow() }
    Shortcut { sequence: "Ctrl+E"; enabled: !mp.modal; onActivated: { var p = mp.selCount ? mp.selPaths() : (mp.curPath ? [mp.curPath] : []); if (p.length) mp.openEditor(p, "tags"); } }
    Shortcut { sequence: "Ctrl+L"; enabled: !mp.modal; onActivated: mp.playerOpen = !mp.playerOpen }
    Shortcut { sequence: "Ctrl+Y"; enabled: !mp.modal; onActivated: { var p = mp.selCount === 1 ? mp.selPaths()[0] : mp.curPath; if (p) mp.openLyricSync(p); } }
    Shortcut { sequence: "Ctrl+S"; enabled: !mp.modal; onActivated: mp.toggleShuffle() }
    Shortcut { sequence: "Ctrl+R"; enabled: !mp.modal; onActivated: mp.cycleRepeat() }
    Shortcut { sequence: "Ctrl+N"; enabled: !mp.modal; onActivated: mp.newPlaylistDlg([]) }
    Shortcut { sequence: "Ctrl+Q"; onActivated: { if (mp.gs) mp.gs.musicPlayerOpen = false; else mp.close(); } }
    Shortcut { sequence: "F5"; enabled: !mp.modal; onActivated: mp.rescan(false) }
    Shortcut { sequence: "F11"; enabled: !mp.modal; onActivated: { if (!mp.lyrFull) mp.panelTab = "lyrics"; mp.setLyrFull(!mp.lyrFull); } }
    Shortcut { sequences: ["Media Play", "Media Pause", "Toggle Media Play/Pause"]; onActivated: mp.togglePlay() }
    Shortcut { sequence: "Media Next"; onActivated: mp.next(false) }
    Shortcut { sequence: "Media Previous"; onActivated: mp.prev() }
}
