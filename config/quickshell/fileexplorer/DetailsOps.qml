import QtQuick

Item {
    required property var fm
    required property var details

    function load() {
        if (!visible) return;
        var t = ++details.tok;
        if (details.duBusy && details.duId > 0) fm.cancel(details.duId);
        details.duBusy = false; details.duSize = -1; details.duFiles = 0; details.duDirs = 0;
        details.meta = [];
        if (details.multi) { details.props = null; details.startDu(details.pane.targetPaths(), t); return; }
        if (!details.target) { details.props = null; return; }
        var p = details.target;
        fm.call("props", { path: p }, function (ok, d) {
            if (t !== details.tok) return;
            if (!ok) { details.props = null; return; }
            details.props = d;
            details.editMode = d.mode & 511;
            details.recursive = false;
            if (d.dir) details.startDu([p], t);
            else fm.call("meta", { path: p }, function (ok2, m) { if (t === details.tok) details.meta = ok2 ? m.pairs : []; });
        });
    }
    function startDu(ps, t) {
        if (!ps.length) return;
        details.duBusy = true;
        details.duSize = 0;
        var id = -1;
        id = fm.call("du", { paths: ps }, function (ok, d) {
            if (t !== details.tok) return;
            details.duBusy = false;
            if (ok) { details.duSize = d.size; details.duFiles = d.files; details.duDirs = d.dirs; }
        }, function (ev) {
            if (t !== details.tok) return;
            details.duSize = ev.size; details.duFiles = ev.files; details.duDirs = ev.dirs;
        });
        details.duId = id;
    }
    function applyPerm() {
        if (!details.props) return;
        var p = details.props.path;
        var t = details.tok;
        details.applying = true;
        fm.call("chmod", { path: p, mode: (details.props.mode & 3584) | details.editMode, recursive: details.recursive && details.props.dir }, function (ok, d) {
            details.applying = false;
            if (!ok) { fm.toast(d, true); return; }
            fm.toast(fm.tx("Permisos actualizados", "Permissions updated") + (d.errors ? "  ·  " + d.errors + fm.tx(" sin cambiar", " unchanged") : ""));
            fm.dirChanged(fm.dirName(p));
            if (t === details.tok) details.load();
        });
    }
    function buildRows() {
        var r = [];
        function tx(a, b) { return fm.tx(a, b); }
        if (details.multi) {
            r.push({ k: tx("Elementos", "Items"), v: String(details.pane.selCount) });
            r.push({ k: tx("Tamaño total", "Total size"), v: (details.duSize < 0 ? "…" : fm.fmtSize(details.duSize)) + (details.duBusy ? "  …" : "") });
            r.push({ k: tx("Contenido", "Contents"), v: details.duFiles + tx(" archivos, ", " files, ") + details.duDirs + tx(" carpetas", " folders") });
            return r;
        }
        var p = details.props;
        if (!p) return r;
        r.push({ k: tx("Ruta", "Path"), v: p.path });
        if (p.link) r.push({ k: tx("Enlace a", "Link to"), v: p.target });
        if (p.dir) {
            r.push({ k: tx("Tamaño", "Size"), v: (details.duSize < 0 ? "…" : fm.fmtSize(details.duSize)) + (details.duBusy ? fm.tx("  calculando…", "  measuring…") : "") });
            r.push({ k: tx("Contenido", "Contents"), v: details.duFiles + tx(" archivos, ", " files, ") + details.duDirs + tx(" carpetas", " folders") });
        } else {
            r.push({ k: tx("Tamaño", "Size"), v: fm.fmtSize(p.size) + (p.size >= 1024 ? "  (" + Number(p.size).toLocaleString(Qt.locale(), "f", 0) + " B)" : "") });
        }
        if (p.mime) r.push({ k: "MIME", v: p.mime });
        if (details.entry && details.entry.orig) {
            r.push({ k: tx("Ubicación original", "Original location"), v: details.entry.orig });
            r.push({ k: tx("Eliminado", "Deleted"), v: fm.fmtDate(details.entry.del, true) });
        }
        r.push({ k: tx("Creado", "Created"), v: p.btime > 0 ? fm.fmtDate(p.btime, true) : tx("No disponible", "Not available") });
        r.push({ k: tx("Modificado", "Modified"), v: fm.fmtDate(p.mtime, true) });
        r.push({ k: tx("Último acceso", "Accessed"), v: fm.fmtDate(p.atime, true) });
        r.push({ k: tx("Cambio de atributos", "Changed"), v: fm.fmtDate(p.ctime, true) });
        r.push({ k: tx("Propietario", "Owner"), v: p.owner + " : " + p.group });
        r.push({ k: tx("Acceso", "Access"), v: (p.readable ? tx("lectura", "read") : "") + (p.writable ? (p.readable ? " · " : "") + tx("escritura", "write") : "") || tx("ninguno", "none") });
        r.push({ k: "Inodo", v: String(p.inode), mono: true });
        return r;
    }
}
