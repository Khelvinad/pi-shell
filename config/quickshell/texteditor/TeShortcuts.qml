pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed

    Shortcut { sequence: "Escape"; enabled: ed.dlgKind !== "" || ed.menuOpen || ed.showSearch
        onActivated: { if (ed.menuOpen) { ed.closeMenu(); ed.refocus(); } else if (ed.dlgKind !== "") ed.closeDlg(); else ed.closeSearch(); } }
    Shortcut { sequences: ["Ctrl+N", "Ctrl+T"]; enabled: ed.keysOn; onActivated: ed.newTab() }
    Shortcut { sequence: "Ctrl+O"; enabled: ed.keysOn; onActivated: ed.openViaExplorer("") }
    Shortcut { sequence: "Ctrl+S"; enabled: ed.keysOn; onActivated: ed.saveDoc(ed.cur, null) }
    Shortcut { sequence: "Ctrl+Shift+S"; enabled: ed.keysOn; onActivated: ed.openSaveAs(ed.cur, null) }
    Shortcut { sequence: "Ctrl+Alt+S"; enabled: ed.keysOn; onActivated: ed.saveAll() }
    Shortcut { sequence: "Ctrl+W"; enabled: ed.keysOn; onActivated: if (ed.cur) ed.closeDoc(ed.cur, null) }
    Shortcut { sequence: "Ctrl+Shift+T"; enabled: ed.keysOn; onActivated: ed.reopenClosed() }
    Shortcut { sequences: ["Ctrl+Tab", "Ctrl+PgDown"]; enabled: ed.keysOn; onActivated: ed.cycleTab(1) }
    Shortcut { sequences: ["Ctrl+Shift+Tab", "Ctrl+Backtab", "Ctrl+PgUp"]; enabled: ed.keysOn; onActivated: ed.cycleTab(-1) }
    Shortcut { sequence: "Ctrl+F"; enabled: ed.keysOn; onActivated: ed.openSearch() }
    Shortcut { sequence: "Ctrl+H"; enabled: ed.keysOn; onActivated: ed.openSearch(true) }
    Shortcut { sequence: "F3"; enabled: ed.keysOn; onActivated: ed.findNext(1) }
    Shortcut { sequence: "Shift+F3"; enabled: ed.keysOn; onActivated: ed.findNext(-1) }
    Shortcut { sequence: "Ctrl+G"; enabled: ed.keysOn; onActivated: ed.askGoto() }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++", "Ctrl+Shift+="]; enabled: ed.keysOn; onActivated: ed.zoom = Math.min(3, Math.round((ed.zoom + 0.1) * 10) / 10) }
    Shortcut { sequence: "Ctrl+-"; enabled: ed.keysOn; onActivated: ed.zoom = Math.max(0.5, Math.round((ed.zoom - 0.1) * 10) / 10) }
    Shortcut { sequence: "Ctrl+0"; enabled: ed.keysOn; onActivated: ed.zoom = 1 }
    Shortcut { sequence: "Alt+Z"; enabled: ed.keysOn; onActivated: ed.wrap = !ed.wrap }
    Shortcut { sequence: "Ctrl+Q"; enabled: ed.keysOn; onActivated: ed.requestExit(false) }
    Shortcut { sequence: "Ctrl+Shift+Q"; enabled: ed.keysOn; onActivated: ed.requestExit(true) }
}
