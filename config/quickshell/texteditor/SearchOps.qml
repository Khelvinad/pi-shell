pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed

    function openSearch(replace) {
        if (replace !== undefined) ed.replaceMode = replace;
        if (ed.cur) {
            var a = ed.cur.area;
            var n = a.selectionEnd - a.selectionStart;
            if (n > 0 && n < 300) {
                var t = a.selectedText;
                if (t.indexOf("\n") < 0 && t.indexOf(" ") < 0) { ed.findText = t; ed.findField.text = t; }
            }
        }
        ed.showSearch = true;
        ed.focusSearchPending = true;
        Qt.callLater(ed.refocus);
        ed.runSearch(true);
    }
    function closeSearch() {
        ed.showSearch = false;
        ed.results = [];
        for (var i = 0; i < ed.docs.length; i++) { ed.docs[i].matches = []; ed.docs[i].matchIdx = -1; ed.docs[i].updateGutter(); }
        Qt.callLater(ed.refocus);
    }
    function buildRx(global) {
        if (ed.findText === "") return null;
        var src = ed.findRegex ? ed.findText : ed.findText.replace(/[.*+?^${}()|[\]\\\/]/g, "\\$&");
        if (ed.findWord) src = "\\b(?:" + src + ")\\b";
        try {
            var rx = new RegExp(src, (global ? "g" : "") + "m" + (ed.findCase ? "" : "i"));
            ed.findError = "";
            return rx;
        } catch (e) {
            ed.findError = ed.tx("Expresión regular no válida", "Invalid regular expression");
            return null;
        }
    }
    function runSearch(move) {
        var d = ed.cur;
        ed.findError = "";
        if (!d || !ed.showSearch || ed.findText === "") {
            if (d) { d.matches = []; d.matchIdx = -1; d.updateGutter(); }
            ed.results = []; ed.resultLines = 0;
            return;
        }
        var rx = ed.buildRx(true);
        if (!rx) { d.matches = []; d.matchIdx = -1; ed.results = []; ed.resultLines = 0; d.updateGutter(); return; }
        d.sync();
        var t = d.area.text, st = d.starts, ms = [], res = [], m, lines = 0, lastL = -1;
        while ((m = rx.exec(t)) !== null) {
            if (m[0].length === 0) { rx.lastIndex++; continue; }
            var s = m.index, e = s + m[0].length, l = d.lineOf(s);
            ms.push({ s: s, e: e, l: l });
            if (l !== lastL) { lines++; lastL = l; }
            if (ms.length >= ed.maxMatches) break;
        }
        for (var i = 0; i < ms.length; i++) {
            var x = ms[i], ls = st[x.l], le = x.l + 1 < st.length ? st[x.l + 1] - 1 : t.length;
            var col = x.s - ls, he = Math.min(x.e, le);
            var pre = t.substring(Math.max(ls, x.s - 36), x.s);
            if (x.s - 36 > ls) pre = "…" + pre.replace(/^\s+/, "");
            else pre = pre.replace(/^\s+/, "");
            res.push({ l: x.l, c: col, html: ed.escHtml(pre) + "<b><font color=\"" + ed.cPrimary + "\">" + ed.escHtml(t.substring(x.s, he)) + "</font></b>"
                                         + ed.escHtml(t.substring(he, Math.min(le, he + 120))) });
        }
        d.matches = ms;
        ed.results = res;
        ed.resultLines = lines;
        var pos = move ? d.area.selectionStart : d.area.cursorPosition, k = -1;
        for (var j = 0; j < ms.length; j++) if (ms[j].s >= pos) { k = j; break; }
        if (k < 0 && ms.length) k = 0;
        d.matchIdx = k;
        if (move && k >= 0) ed.gotoMatch(k, true);
        else d.updateGutter();
    }
    function gotoMatch(i, keepFocus) {
        var d = ed.cur;
        if (!d || !d.matches.length) return;
        i = (i + d.matches.length) % d.matches.length;
        d.matchIdx = i;
        var m = d.matches[i];
        d.area.select(m.s, m.e);
        d.centerOn(m.s, m.e);
        if (ed.resultsList.count > i) ed.resultsList.positionViewAtIndex(i, ListView.Contain);
        d.updateGutter();
        if (!keepFocus) Qt.callLater(function () { if (ed.cur) ed.cur.area.forceActiveFocus(); });
    }
    function findNext(dir) {
        var d = ed.cur;
        if (!d) return;
        if (!ed.showSearch) { ed.openSearch(); return; }
        if (!d.matches.length) return;
        var a = d.area, cm = d.matches[d.matchIdx];
        var onMatch = cm && a.selectionStart === cm.s && a.selectionEnd === cm.e;
        var i;
        if (onMatch) i = d.matchIdx + dir;
        else if (dir > 0) {
            i = 0;
            for (var j = 0; j < d.matches.length; j++) if (d.matches[j].s >= a.selectionEnd) { i = j; break; }
        } else {
            i = d.matches.length - 1;
            for (var k = d.matches.length - 1; k >= 0; k--) if (d.matches[k].e <= a.selectionStart) { i = k; break; }
        }
        ed.gotoMatch(i, true);
    }
    function replaceOne() {
        var d = ed.cur;
        if (!d || !d.matches.length) return;
        var a = d.area, m = d.matches[d.matchIdx];
        if (!m || a.selectionStart !== m.s || a.selectionEnd !== m.e) { ed.findNext(1); return; }
        var orig = a.getText(m.s, m.e);
        var rep = ed.replaceText;
        if (ed.findRegex) { var rx = ed.buildRx(false); if (rx) rep = orig.replace(rx, ed.replaceText); }
        d.replaceRange(m.s, m.e, rep);
        a.cursorPosition = m.s + rep.length;
        ed.runSearch(false);
        if (d.matches.length) {
            var nxt = 0;
            for (var j = 0; j < d.matches.length; j++) if (d.matches[j].s >= m.s + rep.length) { nxt = j; break; }
            ed.gotoMatch(nxt, true);
        }
    }
    function replaceAll() {
        var d = ed.cur;
        if (!d) return;
        var rx = ed.buildRx(true);
        if (!rx) return;
        var a = d.area, t = a.text, n = 0;
        var out = t.replace(rx, function () {
            if (arguments[0].length === 0) return arguments[0];
            n++;
            if (!ed.findRegex) return ed.replaceText;
            var single = ed.buildRx(false);
            return arguments[0].replace(single, ed.replaceText);
        });
        if (!n || out === t) { ed.toast(ed.tx("Sin coincidencias", "No matches")); return; }
        d.replaceAllText(out);
        ed.runSearch(false);
        ed.toast(n === 1 ? ed.tx("1 reemplazo", "1 replacement") : n + ed.tx(" reemplazos", " replacements"));
    }
}
