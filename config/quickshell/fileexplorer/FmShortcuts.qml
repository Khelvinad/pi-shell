import QtQuick

Item {
    required property var fm

    Shortcut { sequence: "Escape"; enabled: fm.dlgKind !== "" || fm.menuOpen; onActivated: { if (fm.menuOpen) { fm.menuOpen = false; fm.refocus(); } else fm.closeDlg(); } }
    Shortcut { sequence: "Ctrl+T"; enabled: fm.dlgKind === ""; onActivated: fm.openTab(fm.activePane && !fm.activePane.isTrash ? fm.activePane.path : "") }
    Shortcut { sequence: "Ctrl+W"; enabled: fm.dlgKind === ""; onActivated: fm.closeTab(fm.curTab) }
    Shortcut { sequences: ["Ctrl+Tab", "Ctrl+PgDown"]; enabled: fm.dlgKind === ""; onActivated: fm.cycleTab(1) }
    Shortcut { sequences: ["Ctrl+Shift+Tab", "Ctrl+Backtab", "Ctrl+PgUp"]; enabled: fm.dlgKind === ""; onActivated: fm.cycleTab(-1) }
    Shortcut { sequence: "F3"; enabled: fm.dlgKind === ""; onActivated: if (fm.curPage) fm.curPage.dual = !fm.curPage.dual }
    Shortcut { sequence: "Ctrl+M"; enabled: fm.dlgKind === ""; onActivated: fm.layoutMode = fm.layoutMode === "board" ? "miller" : "board" }
    Shortcut { sequence: "Ctrl+I"; enabled: fm.dlgKind === ""; onActivated: fm.showDetails = !fm.showDetails }
    Shortcut { sequence: "Ctrl+H"; enabled: fm.dlgKind === ""; onActivated: fm.showHidden = !fm.showHidden }
    Shortcut { sequence: "Ctrl+L"; enabled: fm.dlgKind === ""; onActivated: if (fm.activePane) fm.activePane.editPath() }
    Shortcut { sequence: "Ctrl+F"; enabled: fm.dlgKind === ""; onActivated: if (fm.activePane) fm.activePane.focusSearch() }
    Shortcut { sequence: "Ctrl+R"; enabled: fm.dlgKind === ""; onActivated: if (fm.activePane) fm.activePane.reload() }
    Shortcut { sequence: "Ctrl+1"; enabled: fm.dlgKind === ""; onActivated: if (fm.activePane) fm.activePane.setView("grid") }
    Shortcut { sequence: "Ctrl+2"; enabled: fm.dlgKind === ""; onActivated: if (fm.activePane) fm.activePane.setView("list") }
    Shortcut { sequence: "Ctrl+3"; enabled: fm.dlgKind === ""; onActivated: if (fm.activePane) fm.activePane.setView("compact") }
    Shortcut { sequence: "Ctrl+Q"; onActivated: fm.closeWin() }
}
