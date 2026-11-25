import QtQuick
import "../i18n/apps.js" as AppStrings
import "../appkit"

Item {
    required property var fm

    function metaLabel(en) {
        if (fm.lang === "en") return en;
        var entry = AppStrings.metaLabels[en];
        return (entry && entry[fm.lang]) || en;
    }
    function fmtDate(t, full) {
        if (!t) return "—";
        var d = new Date(t * 1000), now = new Date();
        var tf = fm.h24 ? (full ? "HH:mm:ss" : "HH:mm") : (full ? "h:mm:ss AP" : "h:mm AP");
        var sod = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime() / 1000;
        if (!full) {
            if (t >= sod) return fm.tx("Hoy", "Today") + " " + Qt.formatTime(d, tf);
            if (t >= sod - 86400) return fm.tx("Ayer", "Yesterday") + " " + Qt.formatTime(d, tf);
        }
        return Qt.formatDateTime(d, (fm.lang === "es" ? "dd/MM/yyyy " : "yyyy-MM-dd ") + tf);
    }
    function catIcon(e) {
        if (!e) return "draft";
        if (e.b) return "link_off";
        if (e.d) return fm.placeIcons[e.p] || (e.l ? "folder_special" : "folder");
        switch (e.c) {
        case "image": return "image";
        case "video": return "movie";
        case "audio": return "music_note";
        case "archive": return "folder_zip";
        case "pdf": return "picture_as_pdf";
        case "doc": return "description";
        case "code": return "code";
        case "exec": return "terminal";
        }
        return "draft";
    }
    function catColor(c) {
        switch (c) {
        case "dir": return fm.cPrimary;
        case "image": return fm.cTertiary;
        case "video": return fm.cAccent;
        case "audio": return fm.cPositive;
        case "archive": return Qt.tint(fm.cPrimary, fm.ga(fm.cTertiary, 0.55));
        case "pdf": return fm.cError;
        case "code": return fm.cAccent;
        case "exec": return fm.cPositive;
        }
        return fm.cOnSurfVar;
    }
    function catName(c) {
        switch (c) {
        case "dir": return fm.tx("Carpeta", "Folder");
        case "image": return fm.tx("Imagen", "Image");
        case "video": return fm.tx("Vídeo", "Video");
        case "audio": return fm.tx("Audio", "Audio");
        case "archive": return fm.tx("Comprimido", "Archive");
        case "pdf": return "PDF";
        case "doc": return fm.tx("Documento", "Document");
        case "code": return fm.tx("Código", "Source");
        case "exec": return fm.tx("Ejecutable", "Executable");
        }
        return fm.tx("Archivo", "File");
    }
    function typeLabel(e) {
        if (e.d) return e.l ? fm.tx("Enlace a carpeta", "Folder link") : fm.tx("Carpeta", "Folder");
        var b = fm.catName(e.c);
        if (e.c === "pdf" || !e.e) return b;
        return b + " " + e.e.toUpperCase();
    }
    function subLabel(e) {
        if (e.d) return e.k === undefined ? fm.tx("Carpeta", "Folder") : (e.k < 0 ? "—" : fm.countLabel(e.k));
        return fm.fmtSize(e.s);
    }
    function thumbFor(e) {
        if (!fm.wantsThumb(e)) return "";
        var key = e.p + ":" + e.m;
        var t = fm.thumbs[key];
        if (t !== undefined) return t;
        if (!fm._thumbPending[key]) {
            fm._thumbPending[key] = true;
            var p = e.p;
            // deferred: calling the backend from a binding would make it depend on _rid (loop)
            Qt.callLater(function () {
                fm.call("thumb", { path: p }, function (ok, d) {
                    var m = Object.assign({}, fm.thumbs);
                    m[key] = ok ? "file://" + d.path : "";
                    fm.thumbs = m;
                });
            });
        }
        return "";
    }
}
