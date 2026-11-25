pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed

    function askInput(title, value, ok, cb) {
        ed.dlgTitle = title; ed.dlgText = ""; ed.dlgValue = value; ed.dlgOk = ok; ed.dlgDanger = false; ed.dlgCb = cb; ed.dlgKind = "input";
    }
    function askConfirm(title, text, ok, danger, cb) {
        ed.dlgTitle = title; ed.dlgText = text; ed.dlgValue = ""; ed.dlgOk = ok; ed.dlgDanger = danger; ed.dlgCb = cb; ed.dlgKind = "confirm";
    }
    function askChoice(title, text, buttons) {
        ed.dlgTitle = title; ed.dlgText = text; ed.dlgButtons = buttons; ed.dlgDanger = false; ed.dlgCb = null; ed.dlgKind = "choice";
    }
    function acceptDlg(v) {
        var cb = ed.dlgCb, kind = ed.dlgKind;
        if (kind === "saveas") { ed.acceptSaveAs(v); return; }
        ed.dlgKind = ""; ed.dlgCb = null;
        if (kind === "input") { v = (v || "").trim(); if (!v) { ed.refocus(); return; } }
        if (cb) cb(v);
        Qt.callLater(ed.refocus);
    }
    function pickChoice(b) {
        ed.dlgKind = "";
        if (b && b.fn) b.fn();
        Qt.callLater(ed.refocus);
    }
    function closeDlg() {
        var kind = ed.dlgKind, cb = ed.dlgCb;
        ed.dlgKind = ""; ed.dlgCb = null;
        if (kind === "choice") {
            var b = ed.dlgButtons.length ? ed.dlgButtons[0] : null;
            if (b && b.fn && !b.primary && !b.danger) b.fn();
        }
        if (kind === "saveas" && ed.saCb) { var c = ed.saCb; ed.saCb = null; c(false); }
        Qt.callLater(ed.refocus);
    }
    function openSaveAs(d, cb) {
        if (!d) return;
        ed.saDoc = d; ed.saCb = cb || null;
        var dir = d.untitled ? (ed.recent.length ? ed.dirName(ed.recent[0]) : ed.home) : ed.dirName(d.path);
        var name = d.untitled ? d.untitledName.replace(/\s+/g, "_").toLowerCase() + ".txt" : ed.baseName(d.path);
        ed.dlgTitle = ed.tx("Guardar como", "Save as");
        ed.dlgText = ""; ed.dlgOk = ed.tx("Guardar", "Save"); ed.dlgDanger = false;
        ed.dlgValue = name;
        ed.dlgKind = "saveas";
        ed.saGo(dir);
    }
    function saGo(p) {
        ed.call("ls", { path: p }, function (ok, r) {
            if (!ok) { ed.toast(r, true); return; }
            ed.saDir = r.path;
            ed.saItems = r.items;
        });
    }
    function acceptSaveAs(v) {
        v = (v || "").trim();
        if (!v) return;
        var full = ed.expandPath(v, ed.saDir);
        if (full.charAt(full.length - 1) === "/") { ed.saGo(full); ed.dlgField.text = ""; return; }
        var d = ed.saDoc, cb = ed.saCb;
        ed.call("stat", { paths: [full] }, function (ok, m) {
            var s = ok ? m[full] : null;
            if (s && s.exists && s.dir) { ed.saGo(full); ed.dlgField.text = ""; return; }
            ed.saCb = null;
            ed.dlgKind = "";
            var go = function () { ed.writeDoc(d, full, cb); };
            if (s && s.exists && full !== d.path)
                ed.askChoice(ed.tx("“%1” ya existe", "“%1” already exists").arg(ed.baseName(full)),
                             ed.tx("¿Quieres reemplazarlo?", "Do you want to replace it?"),
                             [ { label: ed.tx("Cancelar", "Cancel"), fn: function () { if (cb) cb(false); } },
                               { label: ed.tx("Reemplazar", "Replace"), danger: true, primary: true, fn: go } ]);
            else go();
        });
    }
    function dlgEnter() {
        if (ed.dlgKind === "confirm") ed.acceptDlg("");
        else if (ed.dlgKind === "choice") {
            for (var i = 0; i < ed.dlgButtons.length; i++) if (ed.dlgButtons[i].primary) { ed.pickChoice(ed.dlgButtons[i]); return; }
        }
    }
}
