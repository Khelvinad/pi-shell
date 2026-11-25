pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed
    required property var doc

    function replaceRange(a, b, str) {
        if (a === b) { if (str.length) doc.te.insert(a, str); doc.sync(); return; }
        if (!str.length) { doc.te.remove(a, b); doc.sync(); return; }
        var before = doc.te.length < 4000000 ? doc.te.text : null;
        doc.te.remove(a, b);
        doc.te.insert(a, str);
        if (before !== null) {
            doc.cmpUndo = doc.cmpUndo.concat([{ before: before, after: doc.te.text }]).slice(-40);
            doc.cmpRedo = [];
        }
        doc.sync();
    }
    function undo() {
        var c = doc.cmpUndo.length ? doc.cmpUndo[doc.cmpUndo.length - 1] : null;
        if (c && doc.te.length === c.after.length && doc.te.text === c.after) {
            doc.te.undo(); doc.te.undo();
            doc.cmpUndo = doc.cmpUndo.slice(0, -1);
            doc.cmpRedo = doc.cmpRedo.concat([c]);
        } else doc.te.undo();
    }
    function redo() {
        var c = doc.cmpRedo.length ? doc.cmpRedo[doc.cmpRedo.length - 1] : null;
        if (c && doc.te.length === c.before.length && doc.te.text === c.before) {
            doc.te.redo(); doc.te.redo();
            doc.cmpRedo = doc.cmpRedo.slice(0, -1);
            doc.cmpUndo = doc.cmpUndo.concat([c]);
        } else doc.te.redo();
    }
    function deleteLines() {
        var r = doc.selLines(), lo = r[0], hi = r[1];
        var a = doc.starts[lo], b = hi + 1 < doc.starts.length ? doc.starts[hi + 1] : doc.te.length;
        var target = a;
        if (hi + 1 >= doc.starts.length && lo > 0) { a = doc.starts[lo] - 1; target = doc.starts[lo - 1]; }
        var col = doc.curCol;
        doc.te.remove(a, b);
        doc.sync();
        var l = doc.lineOf(Math.min(target, doc.te.length));
        doc.te.cursorPosition = Math.min(doc.starts[l] + col, doc.lineEnd(l));
    }
    function duplicateLines() {
        var r = doc.selLines(), lo = r[0], hi = r[1];
        var s0 = doc.te.selectionStart, e0 = doc.te.selectionEnd, atStart = doc.te.cursorPosition === s0 && e0 > s0;
        var block = doc.te.getText(doc.starts[lo], doc.lineEnd(hi));
        doc.te.insert(doc.lineEnd(hi), "\n" + block);
        doc.sync();
        doc.setSel(s0 + block.length + 1, e0 + block.length + 1, atStart);
    }
    function moveLines(dir) {
        var r = doc.selLines(), lo = r[0], hi = r[1];
        if (dir > 0 && hi >= doc.starts.length - 1) return;
        if (dir < 0 && lo <= 0) return;
        var s0 = doc.te.selectionStart, e0 = doc.te.selectionEnd, atStart = doc.te.cursorPosition === s0 && e0 > s0;
        var A = doc.te.getText(doc.starts[lo], doc.lineEnd(hi));
        if (dir > 0) {
            var B = doc.te.getText(doc.starts[hi + 1], doc.lineEnd(hi + 1));
            doc.replaceRange(doc.starts[lo], doc.lineEnd(hi + 1), B + "\n" + A);
            doc.setSel(s0 + B.length + 1, e0 + B.length + 1, atStart);
        } else {
            var P = doc.te.getText(doc.starts[lo - 1], doc.lineEnd(lo - 1));
            var a0 = doc.starts[lo - 1];
            doc.replaceRange(a0, doc.lineEnd(hi), A + "\n" + P);
            doc.setSel(s0 - P.length - 1, e0 - P.length - 1, atStart);
        }
    }
    function indentUnit() { return doc.useTabs ? "\t" : Array(ed.tabSize + 1).join(" "); }
    function indentLines(dir) {
        var r = doc.selLines(), lo = r[0], hi = r[1];
        var a = doc.starts[lo], b = doc.lineEnd(hi);
        var lines = doc.te.getText(a, b).split("\n");
        var unit = doc.indentUnit();
        for (var i = 0; i < lines.length; i++) {
            var l = lines[i];
            if (dir > 0) { if (l.length) lines[i] = unit + l; }
            else if (l.charAt(0) === "\t") lines[i] = l.substring(1);
            else { var k = 0; while (k < ed.tabSize && l.charAt(k) === " ") k++; lines[i] = l.substring(k); }
        }
        var out = lines.join("\n");
        if (out === doc.te.getText(a, b)) return;
        doc.replaceRange(a, b, out);
        if (lo === hi && doc.te.selectionStart === doc.te.selectionEnd) return;
        doc.setSel(doc.starts[lo], doc.lineEnd(hi), false);
    }
    function selectLines(a, b) {
        doc.sync();
        var lo = Math.min(a, b), hi = Math.max(a, b);
        var s = doc.starts[lo], e = hi + 1 < doc.starts.length ? doc.starts[hi + 1] : doc.te.length;
        if (b >= a) doc.te.select(s, e);
        else { doc.te.cursorPosition = e; doc.te.moveCursorSelection(s, TextEdit.SelectCharacters); }
    }
    function selectLineCmd() {
        var r = doc.selLines();
        var a = doc.te.selectionStart, b = doc.te.selectionEnd;
        var hi = r[1];
        if (b > a && b === doc.starts[Math.min(doc.starts.length - 1, hi + 1)] && hi + 1 < doc.starts.length) hi++;
        doc.selectLines(r[0], hi);
    }
    function setSel(s, e, cursorAtStart) {
        s = Math.max(0, Math.min(s, doc.te.length)); e = Math.max(0, Math.min(e, doc.te.length));
        if (cursorAtStart) { doc.te.cursorPosition = e; doc.te.moveCursorSelection(s, TextEdit.SelectCharacters); }
        else doc.te.select(s, e);
    }
    function gotoLine(l, c) {
        doc.sync();
        l = Math.max(1, Math.min(l, doc.starts.length)) - 1;
        doc.te.cursorPosition = Math.min(doc.starts[l] + Math.max(0, (c || 1) - 1), doc.lineEnd(l));
        doc.centerOn(doc.te.cursorPosition, doc.te.cursorPosition);
        doc.te.forceActiveFocus();
    }
    function handleKey(e) {
        var mods = e.modifiers;
        var ctrl = mods & Qt.ControlModifier, shift = mods & Qt.ShiftModifier, alt = mods & Qt.AltModifier;
        var done = ctrl || alt ? modifiedKey(e.key, ctrl, shift, alt) : plainKey(e.key, shift);
        if (done) e.accepted = true;
    }
    function modifiedKey(key, ctrl, shift, alt) {
        if (ctrl && !alt && key === Qt.Key_L) doc.selectLineCmd();
        else if (ctrl && shift && key === Qt.Key_K) doc.deleteLines();
        else if (ctrl && shift && key === Qt.Key_D) doc.duplicateLines();
        else if (ctrl && !alt && key === Qt.Key_Z) { if (shift) doc.redo(); else doc.undo(); }
        else if (ctrl && !shift && key === Qt.Key_Y) doc.redo();
        else if (ctrl && (key === Qt.Key_Tab || key === Qt.Key_Backtab)) ed.cycleTab(key === Qt.Key_Backtab || shift ? -1 : 1);
        else if (alt && !ctrl && (key === Qt.Key_Up || key === Qt.Key_Down)) {
            if (shift) doc.duplicateLines();
            else doc.moveLines(key === Qt.Key_Down ? 1 : -1);
        } else return false;
        return true;
    }
    function plainKey(key, shift) {
        if (key === Qt.Key_Tab) { insertTab(); return true; }
        if (key === Qt.Key_Backtab) { doc.indentLines(-1); return true; }
        if ((key === Qt.Key_Return || key === Qt.Key_Enter) && !shift) { newlineKeepIndent(); return true; }
        if (key === Qt.Key_Backspace) return smartBackspace();
        if (key === Qt.Key_Home && !ed.wrap) { smartHome(shift); return true; }
        return false;
    }
    function insertTab() {
        if (doc.selHi > doc.selLo) { doc.indentLines(1); return; }
        var unit = doc.useTabs ? "\t" : Array(ed.tabSize - (doc.curCol % ed.tabSize) + 1).join(" ");
        var at = doc.te.selectionStart;
        doc.replaceRange(at, doc.te.selectionEnd, unit);
        doc.te.cursorPosition = at + unit.length;
    }
    function newlineKeepIndent() {
        doc.sync();
        var at = doc.te.selectionStart;
        var ws = doc.te.getText(doc.starts[doc.lineOf(at)], at).match(/^[ \t]*/)[0];
        doc.replaceRange(at, doc.te.selectionEnd, "\n" + ws);
        doc.te.cursorPosition = at + 1 + ws.length;
    }
    // Deletes a whole indent step when only spaces precede the cursor
    function smartBackspace() {
        var te = doc.te;
        if (doc.useTabs || te.selectionStart !== te.selectionEnd || doc.curCol <= 0) return false;
        var pre = te.getText(doc.starts[doc.curLine], te.cursorPosition);
        if (!/^ +$/.test(pre)) return false;
        var n = pre.length % ed.tabSize || ed.tabSize;
        te.remove(te.cursorPosition - n, te.cursorPosition);
        return true;
    }
    function smartHome(shift) {
        doc.sync();
        var te = doc.te, l = doc.lineOf(te.cursorPosition), st = doc.starts[l];
        var lead = te.getText(st, doc.lineEnd(l)).match(/^[ \t]*/)[0].length;
        var target = te.cursorPosition === st + lead ? st : st + lead;
        if (shift) te.moveCursorSelection(target, TextEdit.SelectCharacters);
        else te.cursorPosition = target;
    }
}
