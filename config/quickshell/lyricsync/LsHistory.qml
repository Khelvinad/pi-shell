import QtQuick

Item {
    required property var ls

    function stateStr() { return JSON.stringify({ b: ls.blocks, s: ls.segs, v: ls.ver }); }
    function pushUndo(st) {
        var h = ls.hist.slice(); h.push(st);
        if (h.length > 200) h.shift();
        ls.hist = h; ls.fut = [];
    }
    function setState(st) {
        var o = JSON.parse(st);
        ls.blocks = o.b; ls.segs = o.s; ls.ver = o.v;
        ls.fixSel();
        ls.focRev++;
    }
    function undo() {
        if (!ls.hist.length) return;
        var h = ls.hist.slice(), st = h.pop();
        ls.fut = ls.fut.concat([ls.stateStr()]); ls.hist = h;
        ls.setState(st);
    }
    function redo() {
        if (!ls.fut.length) return;
        var f = ls.fut.slice(), st = f.pop();
        ls.hist = ls.hist.concat([ls.stateStr()]); ls.fut = f;
        ls.setState(st);
    }
    function edit(fn) {
        var before = ls.stateStr();
        var nb = ls.clone(ls.blocks), ns = ls.clone(ls.segs);
        if (fn(nb, ns) === false) return false;
        ls.pushUndo(before);
        ls.blocks = ls.normBlocks(nb);
        ls.segs = ls.normSegs(ns);
        ls.ver = ++ls.verSeq;
        ls.fixSel();
        return true;
    }
    function fixSel() {
        var s = {}, any = false;
        for (var k in ls.sel) if (ls.idxOf(Number(k)) >= 0) { s[k] = true; any = true; }
        ls.sel = s; ls.selRev++;
        var bi = ls.idxOf(ls.focB);
        if (bi < 0 || ls.focI >= ls.blocks[bi].lines.length) {
            if (bi >= 0) ls.focI = ls.blocks[bi].lines.length - 1;
            else { ls.focB = -1; ls.focI = -1; }
        }
        if (ls.selSeg >= ls.segs.length) ls.selSeg = -1;
    }
    function selectOnly(id) { var s = {}; if (id >= 0) s[id] = true; ls.sel = s; ls.selRev++; ls.selSeg = -1; }
    function toggleSel(id) { var s = Object.assign({}, ls.sel); if (s[id]) delete s[id]; else s[id] = true; ls.sel = s; ls.selRev++; ls.selSeg = -1; }
    function selectAll() { var s = {}; ls.blocks.forEach(function (b) { s[b.id] = true; }); ls.sel = s; ls.selRev++; ls.selSeg = -1; }
    function clearSel() { ls.sel = ({}); ls.selRev++; ls.selSeg = -1; }
    function selSet() { var s = {}, any = false; for (var k in ls.sel) { s[k] = true; any = true; } return any ? s : null; }
    function allSet() { var s = {}; ls.blocks.forEach(function (b) { s[b.id] = true; }); return s; }
    function setFocus(id, k) { ls.focB = id; ls.focI = k; ls.focRev++; }
    function focusLine() { var _ = ls.focRev, i = ls.idxOf(ls.focB); return i >= 0 && ls.focI >= 0 && ls.focI < ls.blocks[i].lines.length ? { bi: i, k: ls.focI, b: ls.blocks[i], l: ls.blocks[i].lines[ls.focI] } : null; }
    function stepFocus(d) {
        var F = ls.flat; if (!F.length) return;
        var cur = -1;
        for (var i = 0; i < F.length; i++) if (F[i].b === ls.focB && F[i].k === ls.focI) { cur = i; break; }
        var n = cur < 0 ? (d > 0 ? 0 : F.length - 1) : ls.clamp(cur + d, 0, F.length - 1);
        ls.setFocus(F[n].b, F[n].k);
        ls.selectOnly(F[n].b);
        ls.reveal(F[n].t);
    }
    function clearSelKeepSeg() { var s = ls.selSeg; ls.sel = ({}); ls.selRev++; ls.selSeg = s; }
}
