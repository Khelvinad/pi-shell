pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed

    function newDoc(props) {
        var d = ed.docComp.createObject(ed.docHost, props || {});
        ed.docs = ed.docs.concat([d]);
        return d;
    }
    function newTab() {
        ed.untitledSeq++;
        var d = ed.newDoc({ untitledName: ed.tx("Sin título", "Untitled") + (ed.untitledSeq > 1 ? " " + ed.untitledSeq : "") });
        d.setContent({ text: "", encoding: "utf-8", bom: false, eol: "\n", mtime: 0, writable: true, useTabs: false }, {});
        ed.curIdx = ed.docs.length - 1;
        ed.saveState();
        return d;
    }
    function activate(i) {
        if (i < 0 || i >= ed.docs.length) return;
        ed.curIdx = i;
        Qt.callLater(ed.refocus);
    }
    function cycleTab(dir) {
        if (ed.docs.length < 2) return;
        ed.activate((ed.curIdx + dir + ed.docs.length) % ed.docs.length);
    }
    function findDoc(p) {
        for (var i = 0; i < ed.docs.length; i++) if (ed.docs[i].path === p) return i;
        return -1;
    }
    function moveTab(from, to) {
        to = Math.max(0, Math.min(ed.docs.length - 1, to));
        if (from === to || from < 0 || from >= ed.docs.length) return;
        var c = ed.cur;
        var a = ed.docs.slice();
        var d = a.splice(from, 1)[0];
        a.splice(to, 0, d);
        ed.docs = a;
        ed.curIdx = a.indexOf(c);
        ed.saveState();
    }
    function readFailed(d, p, r, opts) {
        if (String(r).indexOf("Doesn't exist") === 0 && !opts.skipMissing) {
            d.setContent({ text: "", encoding: "utf-8", bom: false, eol: "\n", mtime: 0, writable: true, useTabs: false, path: p }, {});
            d.isNew = true;
            ed.toast(ed.tx("Archivo nuevo: se creará al guardar", "New file: it will be created when saved"));
            return;
        }
        ed.dropDoc(d);
        if (!opts.skipMissing) ed.toast(r, true);
    }
    function askNotText(p, r, opts) {
        ed.askChoice(ed.tx("“%1” no parece un archivo de texto", "“%1” doesn't look like a text file").arg(ed.baseName(p)),
            r.tooBig ? ed.tx("Es muy grande (%1).", "It's very large (%1).").arg(ed.fmtSize(r.size))
                     : ed.tx("Contiene datos binarios; editarlo podría dañarlo.", "It contains binary data; editing it could damage it."),
            [ { label: ed.tx("Cancelar", "Cancel") },
              { label: ed.tx("Abrir igualmente", "Open anyway"), fn: function () { var o = Object.assign({}, opts); o.force = true; ed.openPath(p, o); } },
              { label: ed.tx("Abrir con el sistema", "Open with system"), primary: true, fn: function () { ed.openWithSystem(p); } } ]);
    }
    function readDone(d, p, opts, ok, r) {
        if (ed.docs.indexOf(d) < 0) return;
        if (!ok) { readFailed(d, p, r, opts); return; }
        if (r.binary || r.tooBig) {
            ed.dropDoc(d);
            if (!opts.skipMissing) askNotText(p, r, opts);
            return;
        }
        d.setContent(r, opts);
        if (!opts.noRecent) ed.addRecent(r.path);
        ed.saveState();
    }
    function openPath(p, opts) {
        opts = opts || {};
        if (!p) return;
        p = ed.expandPath(p, ed.home);
        if (p.length > 1) p = p.replace(/\/+$/, "");
        var i = ed.findDoc(p);
        if (i >= 0) { if (!opts.background) ed.activate(i); if (opts.line) ed.docs[i].gotoLine(opts.line, 1); return; }
        var d = (!opts.background && ed.isBlank(ed.cur) ? ed.cur : null) || ed.newDoc({});
        d.path = p;
        d.loading = true;
        if (!opts.background) ed.curIdx = ed.docs.indexOf(d);
        ed.call("read", { path: p, force: !!opts.force }, function (ok, r) { readDone(d, p, opts, ok, r); });
    }
    function dropDoc(d) {
        var i = ed.docs.indexOf(d);
        if (i < 0) return;
        var c = ed.cur;
        var a = ed.docs.slice();
        a.splice(i, 1);
        ed.docs = a;
        if (c === d) ed.curIdx = a.length ? Math.min(i, a.length - 1) : -1;
        else ed.curIdx = a.indexOf(c);
        d.destroy();
        ed.noteDirty();
    }
    function closeDoc(d, cb, force) {
        if (!d || ed.docs.indexOf(d) < 0) { if (cb) cb(true); return; }
        if (d.dirty && !force) {
            ed.activate(ed.docs.indexOf(d));
            ed.askChoice(ed.tx("¿Guardar los cambios de “%1”?", "Save changes to “%1”?").arg(d.title),
                ed.tx("Si no los guardas se perderán.", "Your changes will be lost if you don't save them."),
                [ { label: ed.tx("Cancelar", "Cancel"), fn: function () { if (cb) cb(false); } },
                  { label: ed.tx("No guardar", "Don't save"), danger: true, fn: function () { ed.closeDoc(d, cb, true); } },
                  { label: ed.tx("Guardar", "Save"), primary: true, fn: function () {
                        ed.saveDoc(d, function (ok) { if (ok) ed.closeDoc(d, cb, true); else if (cb) cb(false); });
                  } } ]);
            return;
        }
        if (!d.untitled) {
            ed.closedStack = ed.closedStack.filter(function (x) { return x.p !== d.path; }).concat([{ p: d.path, c: d.area.cursorPosition, idx: ed.docs.indexOf(d) }]).slice(-25);
        }
        ed.dropDoc(d);
        ed.saveState();
        if (cb) cb(true);
    }
    function closeMany(list, cb) {
        list = list.slice();
        var step = function () {
            if (!list.length) { if (cb) cb(true); return; }
            ed.closeDoc(list.shift(), function (ok) { if (ok) step(); else if (cb) cb(false); });
        };
        step();
    }
    function reopenClosed() {
        if (!ed.closedStack.length) return;
        var a = ed.closedStack.slice();
        var it = a.pop();
        ed.closedStack = a;
        ed.openPath(it.p, { cursor: it.c });
        var i = ed.findDoc(it.p);
        if (i >= 0 && it.idx !== undefined) ed.moveTab(i, it.idx);
    }
    function takeQueue() {
        if (!ed.gs || !ed.stateLoaded || ed.inst !== 0) return;
        var q = ed.gs.textEditorQueue || [];
        if (!q.length) return;
        ed.gs.textEditorQueue = [];
        for (var i = 0; i < q.length; i++) ed.openPath(q[i], {});
    }
    function addRecent(p) {
        if (!p) return;
        ed.recent = [p].concat(ed.recent.filter(function (x) { return x !== p; })).slice(0, 20);
        ed.saveState();
    }
    function clearRecent() { ed.recent = []; ed.saveState(); }
    function stateObj() {
        var sess = [], ci = -1;
        for (var i = 0; i < ed.docs.length; i++) {
            var d = ed.docs[i];
            if (d.untitled || d.isNew) continue;
            if (d === ed.cur) ci = sess.length;
            sess.push({ p: d.path, c: d.area.cursorPosition, y: Math.round(d.flick.contentY) });
        }
        return { recent: ed.recent, wrap: ed.wrap, zoom: ed.zoom, tabSize: ed.tabSize, session: sess, cur: ci };
    }
}
