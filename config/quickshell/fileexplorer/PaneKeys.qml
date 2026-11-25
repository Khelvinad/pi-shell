import QtQuick

Item {
    required property var fm
    required property var pane

    function comboKey(k, ctrl, shift, alt) {
        if (alt && k === Qt.Key_Left) pane.back();
        else if (alt && k === Qt.Key_Right) pane.forward();
        else if (alt && k === Qt.Key_Up) pane.up();
        else if (alt && (k === Qt.Key_Return || k === Qt.Key_Enter)) fm.showDetails = true;
        else if (ctrl && shift && k === Qt.Key_N) fm.newFolder(pane.path);
        else if (ctrl && alt && k === Qt.Key_N) fm.newFile(pane.path);
        else if (ctrl && shift && k === Qt.Key_C) { var tp = pane.targetPaths(); fm.copyText(tp.length ? tp.join("\n") : pane.path); }
        else if (ctrl && k === Qt.Key_A) pane.selectAll();
        else if (ctrl && (k === Qt.Key_C || k === Qt.Key_X)) { if (!pane.isTrash) fm.setClip(pane.targetPaths(), k === Qt.Key_X); }
        else if (ctrl && k === Qt.Key_V) fm.paste(pane.path);
        else return false;
        return true;
    }
    function deleteKey(shift) {
        var ts = pane.targets();
        if (!ts.length) return;
        if (pane.isTrash) fm.purgeTrash(ts);
        else if (shift) fm.deletePaths(ts.map(function (e) { return e.p; }));
        else fm.trashPaths(ts.map(function (e) { return e.p; }));
    }
    function escapeKey() {
        if (pane.query !== "") pane.query = "";
        else if (pane.selCount) pane.clearSel();
        else if (pane.filterActive) pane.resetFilters();
        else if (pane.deep) pane.deep = false;
        else return false;
        return true;
    }
    function commandKey(k, shift, other) {
        if (k === Qt.Key_F2) { var t1 = pane.targets(); if (t1.length === 1 && !pane.isTrash) fm.renamePath(t1[0]); }
        else if (k === Qt.Key_Delete) deleteKey(shift);
        else if ((k === Qt.Key_F5 || k === Qt.Key_F6) && other) { if (!other.isTrash && !pane.isTrash) fm.transfer(pane.targetPaths(), other.path, k === Qt.Key_F6); }
        else if (k === Qt.Key_F5) pane.reload();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) pane.openTargets();
        else if (k === Qt.Key_Backspace) pane.up();
        else if (k === Qt.Key_Escape) return escapeKey() ? 1 : -1;
        else return 0;
        return 1;
    }
    function millerRight() {
        var ce = pane.curItem;
        if (ce) { if (ce.d) pane.go(ce.p); else if (!pane.isTrash) fm.openFile(ce.p, ce); }
    }
    function navKey(k, ctrl, shift, cols) {
        var mil = pane.miller;
        if (k === Qt.Key_Up || (mil && !ctrl && k === Qt.Key_K)) pane.moveBy(-cols, shift);
        else if (k === Qt.Key_Down || (mil && !ctrl && k === Qt.Key_J)) pane.moveBy(cols, shift);
        else if (mil && (k === Qt.Key_Left || (!ctrl && k === Qt.Key_H))) pane.up();
        else if (mil && (k === Qt.Key_Right || (!ctrl && k === Qt.Key_L))) millerRight();
        else if (!mil && (k === Qt.Key_Left || k === Qt.Key_Right)) { if (cols > 1) pane.moveBy(k === Qt.Key_Left ? -1 : 1, shift); }
        else if (k === Qt.Key_Home || (mil && !ctrl && !shift && k === Qt.Key_G)) pane.moveTo(0, shift);
        else if (k === Qt.Key_End || (mil && !ctrl && shift && k === Qt.Key_G)) pane.moveTo(pane.items.length - 1, shift && k === Qt.Key_End);
        else if (k === Qt.Key_PageUp || k === Qt.Key_PageDown) pane.moveBy((k === Qt.Key_PageUp ? -1 : 1) * pane.pageStep(), shift);
        else return false;
        return true;
    }
    function textKey(ev, k, ctrl, alt) {
        if (k === Qt.Key_Space && !ctrl) { if (pane.cur >= 0) { pane.toggleSel(pane.cur); if (pane.miller) pane.moveBy(1, false); } }
        else if (k === Qt.Key_Slash) pane.focusSearch();
        else if (!ctrl && !alt && !pane.miller && ev.text.length === 1 && ev.text > " ") pane.typeAhead(ev.text);
        else return false;
        return true;
    }
    function handleKey(ev) {
        var mods = ev.modifiers, k = ev.key;
        var ctrl = (mods & Qt.ControlModifier) !== 0, shift = (mods & Qt.ShiftModifier) !== 0, alt = (mods & Qt.AltModifier) !== 0;
        var cols = (!pane.miller && pane.view !== "list") ? pane.grid.cols : 1;
        var other = pane.host && pane.host.dual ? pane.host.otherOf(pane) : null;
        if (comboKey(k, ctrl, shift, alt)) { ev.accepted = true; return; }
        var c = commandKey(k, shift, other);
        if (c !== 0) { ev.accepted = c > 0; return; }
        ev.accepted = navKey(k, ctrl, shift, cols) || textKey(ev, k, ctrl, alt);
    }
}
