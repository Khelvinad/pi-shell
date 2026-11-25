import QtQuick
import QtMultimedia

Item {
    required property var gal

    Shortcut { sequence: "Escape"; onActivated: gal.onEscape() }
    Shortcut { sequences: ["Left"];  enabled: gal.viewing && !gal.imgEdit && !gal.vidEdit; onActivated: gal.viewStep(-1) }
    Shortcut { sequences: ["Right"]; enabled: gal.viewing && !gal.imgEdit && !gal.vidEdit; onActivated: gal.viewStep(1) }
    Shortcut { sequence: "Delete"; enabled: !gal.imgEdit && !gal.vidEdit && !gal.foldersOpen && !gal.dlgOpen && (gal.viewing || gal.selecting); onActivated: { if (gal.viewing) gal.viewTrashCurrent(); else if (gal.inTrash) gal.purgeAct(gal.selItems()); else gal.trashItemsAct(gal.selItems()); } }
    Shortcut { sequence: "E"; enabled: gal.viewing && !gal.imgEdit && !gal.vidEdit && gal.viewItem && !gal.viewItem.tid; onActivated: gal.editCurrent() }
    Shortcut { sequence: "Space"; enabled: !gal.ieEditingText && ((gal.viewing && gal.viewItem && gal.viewItem.k === "video" && !gal.vidEdit) || gal.vidEdit); onActivated: { var pl = gal.vidEdit ? gal.vePlayer : gal.viewPlayer; if (pl.playbackState === MediaPlayer.PlayingState) pl.pause(); else pl.play(); } }
    Shortcut { sequence: "Ctrl+Z"; enabled: gal.imgEdit !== null; onActivated: gal.ieUndo() }
    Shortcut { sequence: "Ctrl+A"; enabled: !gal.viewing && !gal.imgEdit && !gal.vidEdit && !gal.foldersOpen; onActivated: gal.selectAll() }
    Shortcut { sequence: "F5"; onActivated: gal.rescan() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: gal.closeWin() }
}
