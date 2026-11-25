pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed

    function saveDoc(d, cb) {
        if (!d) { if (cb) cb(false); return; }
        if (d.untitled) { ed.activate(ed.docs.indexOf(d)); ed.openSaveAs(d, cb); return; }
        ed.writeDoc(d, d.path, cb);
    }
    function writeDoc(d, path, cb) {
        var text = d.area.text;
        d.saving = true;
        ed.call("write", { path: path, text: text, encoding: d.encoding, bom: d.bom, eol: d.eol, mkdirs: true }, function (ok, r) {
            d.saving = false;
            if (!ok) {
                ed.toast(r, true);
                if (String(r).indexOf("Permiso") === 0 && ed.docs.indexOf(d) >= 0)
                    ed.askChoice(ed.tx("No se pudo guardar", "Couldn't save"), String(r),
                        [ { label: ed.tx("Cancelar", "Cancel"), fn: function () { if (cb) cb(false); } },
                          { label: ed.tx("Guardar como…", "Save as…"), primary: true, fn: function () { ed.openSaveAs(d, cb); } } ]);
                else if (cb) cb(false);
                return;
            }
            var renamed = d.path !== r.path;
            d.path = r.path;
            d.savedText = text;
            d.encoding = r.encoding;
            d.mtime = r.mtime;
            d.metaDirty = false;
            d.isNew = false;
            d.changedOnDisk = false;
            d.missing = false;
            d.writable = true;
            d.recheck();
            ed.addRecent(r.path);
            ed.toast(ed.tx("Guardado: ", "Saved: ") + ed.baseName(r.path));
            if (renamed && ed.showSearch) ed.runSearch(false);
            if (cb) cb(true);
        });
    }
    function saveAllThen(cb) {
        var list = ed.docs.filter(function (d) { return d.dirty; });
        var step = function () {
            if (!list.length) { if (cb) cb(true); return; }
            ed.saveDoc(list.shift(), function (ok) { if (ok) step(); else if (cb) cb(false); });
        };
        step();
    }
    function saveAll() {
        if (!ed.dirtyCount) { ed.toast(ed.tx("No hay cambios sin guardar", "Nothing to save")); return; }
        ed.saveAllThen(null);
    }
    function reloadDoc(d) {
        if (!d || d.untitled) return;
        var go = function () {
            ed.call("read", { path: d.path, force: true }, function (ok, r) {
                if (!ok) { ed.toast(r, true); return; }
                if (ed.docs.indexOf(d) >= 0) d.setContent(r, { cursor: d.area.cursorPosition, y: d.flick.contentY });
            });
        };
        if (d.dirty) ed.askConfirm(ed.tx("¿Recargar “%1”?", "Reload “%1”?").arg(d.title),
                                ed.tx("Se descartarán los cambios sin guardar.", "Unsaved changes will be discarded."),
                                ed.tx("Recargar", "Reload"), true, go);
        else go();
    }
    function checkDisk() {
        var ps = [];
        for (var i = 0; i < ed.docs.length; i++) if (!ed.docs[i].untitled && !ed.docs[i].isNew && !ed.docs[i].loading) ps.push(ed.docs[i].path);
        if (!ps.length) return;
        ed.call("stat", { paths: ps }, function (ok, m) {
            if (!ok) return;
            for (var i = 0; i < ed.docs.length; i++) {
                var d = ed.docs[i], s = m[d.path];
                if (!s || d.saving || d.loading) continue;
                if (!s.exists) { d.missing = true; continue; }
                d.missing = false;
                if (Math.abs(s.mtime - d.mtime) > 0.0005) {
                    if (!d.dirty) {
                        (function (dd) {
                            ed.call("read", { path: dd.path, force: true }, function (ok2, r) {
                                if (ok2 && ed.docs.indexOf(dd) >= 0 && !dd.dirty)
                                    dd.setContent(r, { cursor: dd.area.cursorPosition, y: dd.flick.contentY });
                            });
                        })(d);
                    } else d.changedOnDisk = true;
                    d.mtime = s.mtime;
                }
            }
        });
    }
    function openViaExplorer(dir) {
        if (ed.gs && typeof ed.gs.openFileExplorer === "function") {
            if (ed.gs.textEditorPickTarget !== undefined) ed.gs.textEditorPickTarget = ed.inst;
            if (ed.gs.textEditorPicking !== undefined) ed.gs.textEditorPicking = true;
            ed.gs.openFileExplorer(dir || (ed.cur && !ed.cur.untitled ? ed.dirName(ed.cur.path) : (ed.recent.length ? ed.dirName(ed.recent[0]) : "")));
        } else ed.askOpenPath();
    }
    function showInExplorer(p) {
        if (ed.gs && typeof ed.gs.openFileExplorer === "function") ed.gs.openFileExplorer(p ? ed.dirName(p) : "");
    }
    function askOpenPath() {
        ed.askInput(ed.tx("Abrir ruta", "Open path"), ed.cur && !ed.cur.untitled ? ed.prettyPath(ed.dirName(ed.cur.path)) + "/" : "~/",
                 ed.tx("Abrir", "Open"), function (v) { ed.openPath(v, {}); });
    }
    function requestExit(save) {
        if (ed.dlgKind !== "") return;
        if (save) { ed.saveAllThen(function (ok) { if (ok) ed.finishExit(); }); return; }
        var n = ed.dirtyCount;
        if (!n) { ed.finishExit(); return; }
        ed.askChoice(n === 1 ? ed.tx("Hay 1 archivo sin guardar", "There is 1 unsaved file")
                          : ed.tx("Hay %1 archivos sin guardar", "There are %1 unsaved files").arg(n),
                  ed.tx("¿Quieres guardarlos antes de salir?", "Do you want to save them before leaving?"),
                  [ { label: ed.tx("Cancelar", "Cancel") },
                    { label: ed.tx("Salir sin guardar", "Quit without saving"), danger: true, fn: function () { ed.finishExit(); } },
                    { label: ed.tx("Guardar todo y salir", "Save all and quit"), primary: true, fn: function () { ed.requestExit(true); } } ]);
    }
    function finishExit() {
        if (ed.inst !== 0) { ed.exitPending = true; ed.hideWindow(); return; }
        ed.stateTimer.stop();
        ed.exitPending = true;
        if (ed.gs && ed.gs.textEditorDirty !== undefined) ed.gs.textEditorDirty = false;
        ed.call("state_save", { state: ed.stateObj() }, function () { if (ed.exitPending) ed.unloadTimer.start(); });
        ed.unloadFallback.start();
        ed.hideWindow();
    }
}
