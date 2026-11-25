pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed
    required property var doc

    function setContent(d, opts) {
        opts = opts || {};
        doc.loading = true;
        doc.te.text = d.text;
        doc.savedText = d.text;
        doc.encoding = d.encoding || "utf-8";
        doc.bom = !!d.bom;
        doc.eol = d.eol || "\n";
        doc.mtime = d.mtime || 0;
        doc.writable = d.writable !== false;
        doc.useTabs = !!d.useTabs;
        if (d.path) doc.path = d.path;
        doc.metaDirty = false;
        doc.changedOnDisk = false;
        doc.missing = false;
        doc.loading = false;
        doc.reindex();
        doc.te.cursorPosition = opts.cursor >= 0 ? Math.min(opts.cursor, doc.te.length) : 0;
        var y = opts.y;
        Qt.callLater(function () {
            if (y !== undefined && y >= 0) doc.flick.contentY = Math.max(0, Math.min(y, doc.flick.contentHeight - doc.flick.height));
            else if (opts.cursor >= 0) doc.centerOn(doc.te.cursorPosition, doc.te.cursorPosition);
            doc.updateGutter();
        });
    }
    function replaceAllText(t) {
        var pos = doc.te.cursorPosition, y = doc.flick.contentY;
        doc.replaceRange(0, doc.te.length, t);
        doc.te.cursorPosition = Math.min(pos, doc.te.length);
        doc.flick.contentY = Math.max(0, Math.min(y, doc.flick.contentHeight - doc.flick.height));
    }
    function recheck() {
        var t = doc.te.text;
        doc.dirty = doc.metaDirty || t.length !== doc.savedText.length || t !== doc.savedText;
    }
    function reindex() {
        var t = doc.te.text, s = [0], i = -1;
        while ((i = t.indexOf("\n", i + 1)) !== -1) s.push(i + 1);
        doc.starts = s;
        doc.lineTotal = s.length;
        doc.dirty = doc.metaDirty || t.length !== doc.savedText.length || t !== doc.savedText;
        doc.cursorMoved();
        Qt.callLater(doc.updateGutter);
    }
    function onEdited() {
        if (doc.loading) return;
        if (doc.te.length < 400000) { doc.reindex(); if (ed.showSearch && ed.cur === doc) ed.searchSoon(false); }
        else doc.idxTimer.restart();
    }
    function lineOf(pos) {
        var s = doc.starts, lo = 0, hi = s.length - 1;
        while (lo < hi) {
            var mid = (lo + hi + 1) >> 1;
            if (s[mid] <= pos) lo = mid; else hi = mid - 1;
        }
        return lo;
    }
    function cursorMoved() {
        var p = doc.te.cursorPosition;
        doc.curLine = doc.lineOf(p);
        doc.curCol = p - doc.starts[doc.curLine];
        var a = doc.te.selectionStart, b = doc.te.selectionEnd;
        doc.selChars = b - a;
        doc.selLo = doc.lineOf(a);
        var hi = doc.lineOf(b);
        if (b > a && hi > doc.selLo && b === doc.starts[hi]) hi--;
        doc.selHi = hi;
        doc.blink.restart();
        doc.cursorOn = true;
    }
    function selLines() { doc.sync(); doc.cursorMoved(); return [doc.selLo, doc.selHi]; }
    function ensureVisible(r) {
        var m = ed.lineH;
        var maxY = Math.max(0, doc.flick.contentHeight - doc.flick.height);
        if (r.y < doc.flick.contentY + m * 0.5) doc.flick.contentY = Math.max(0, r.y - m);
        else if (r.y + r.height > doc.flick.contentY + doc.flick.height - m * 0.5) doc.flick.contentY = Math.min(maxY, r.y + r.height - doc.flick.height + m);
        var maxX = Math.max(0, doc.flick.contentWidth - doc.flick.width);
        if (r.x < doc.flick.contentX + ed.charW) doc.flick.contentX = Math.max(0, r.x - ed.charW * 8);
        else if (r.x + 2 > doc.flick.contentX + doc.flick.width - ed.charW * 2) doc.flick.contentX = Math.min(maxX, r.x - doc.flick.width + ed.charW * 10);
    }
    function centerOn(s, e) {
        var r = doc.te.positionToRectangle(s), r2 = doc.te.positionToRectangle(e);
        var maxY = Math.max(0, doc.flick.contentHeight - doc.flick.height);
        if (r.y < doc.flick.contentY || r2.y + r2.height > doc.flick.contentY + doc.flick.height)
            doc.flick.contentY = Math.max(0, Math.min(maxY, r.y - doc.flick.height / 3));
        var maxX = Math.max(0, doc.flick.contentWidth - doc.flick.width);
        if (r.x < doc.flick.contentX || r2.x > doc.flick.contentX + doc.flick.width - ed.charW * 2)
            doc.flick.contentX = Math.max(0, Math.min(maxX, r.x - doc.flick.width / 3));
    }
    function updateGutter() {
        if (!visible) return;
        var s = doc.starts, n = s.length;
        var top = doc.flick.contentY, bot = top + doc.flick.height;
        var lo = 0, hi = n - 1;
        while (lo < hi) {
            var mid = (lo + hi + 1) >> 1;
            if (doc.te.positionToRectangle(s[mid]).y <= top) lo = mid; else hi = mid - 1;
        }
        var rows = [], i;
        for (i = lo; i < n; i++) {
            var r = doc.te.positionToRectangle(s[i]);
            if (r.y > bot) break;
            rows.push({ n: i + 1, y: r.y - top, h: r.height });
            if (rows.length > 800) break;
        }
        doc.gutterRows = rows;
        var hl = [];
        if (doc.matches.length) {
            var ps = s[lo], pe = i < n ? s[i] : doc.te.length;
            var a = 0, b = doc.matches.length;
            while (a < b) { var md = (a + b) >> 1; if (doc.matches[md].e < ps) a = md + 1; else b = md; }
            for (var k = a; k < doc.matches.length && doc.matches[k].s <= pe && hl.length < 600; k++) {
                var m = doc.matches[k];
                var r1 = doc.te.positionToRectangle(m.s), r2 = doc.te.positionToRectangle(m.e);
                var w = Math.abs(r2.y - r1.y) < 1 ? Math.max(3, r2.x - r1.x) : Math.max(3, doc.te.width - doc.te.rightPadding - r1.x);
                hl.push({ x: r1.x, y: r1.y, w: w, h: r1.height, cur: k === doc.matchIdx });
            }
        }
        doc.hlRows = hl;
    }
}
