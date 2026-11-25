import QtQuick

Item {
    required property var fm

    function openMenu(items, x, y) {
        // drop duplicate separators / those at the ends
        var out = [];
        for (var i = 0; i < items.length; i++) {
            var it = items[i];
            if (it.sep && (out.length === 0 || out[out.length - 1].sep)) continue;
            out.push(it);
        }
        while (out.length && out[out.length - 1].sep) out.pop();
        fm.menuItems = out;
        fm.menuX = x; fm.menuY = y;
        fm.menuOpen = true;
    }
    function runMenu(it) {
        fm.menuOpen = false;
        if (it && it.fn && !it.disabled) it.fn();
        Qt.callLater(fm.refocus);
    }
    function trashEntryMenu(ts, x, y) {
        fm.openMenu([
            { icon: "restore_from_trash", label: fm.tx("Restaurar", "Restore"), fn: function () { fm.restoreTrash(ts); } },
            { sep: true },
            { icon: "delete_forever", label: fm.tx("Eliminar definitivamente", "Delete permanently"), key: "Supr", danger: true, fn: function () { fm.purgeTrash(ts); } }
        ], x, y);
    }
    function openWithItems(m, ts, one) {
        if (one && !one.d && fm.hasEditor()) {
            if (fm.isTextFile(one.p, one)) m.push({ icon: "open_in_new", label: fm.tx("Abrir con la aplicación del sistema", "Open with system app"), fn: function () { fm.openWithSystem(one.p); } });
            else m.push({ icon: "edit_note", label: fm.tx("Abrir en el editor de texto", "Open in text editor"), fn: function () { fm.openInEditor(one.p); } });
        }
        if (fm.hasMusic()) {
            var afiles = ts.filter(function (e) { return e.d || fm.isAudioFile(e.p); }).map(function (e) { return e.p; });
            if (afiles.length) m.push({ icon: "library_music", label: fm.tx("Reproducir en Música", "Play in Music"), fn: function () { fm.gs.openMusicPlayer(afiles); } });
        }
        if (!one && fm.hasEditor()) {
            var tfiles = ts.filter(function (e) { return !e.d; });
            if (tfiles.length) m.push({ icon: "edit_note", label: fm.tx("Abrir en el editor de texto", "Open in text editor"), fn: function () { tfiles.slice(0, 30).forEach(function (e) { fm.openInEditor(e.p); }); } });
        }
    }
    function openItems(m, pane, ts, one, other) {
        if (one) m.push({ icon: one.d ? "folder_open" : "open_in_new", label: fm.tx("Abrir", "Open"), key: "Enter", fn: function () { pane.openEntry(one); } });
        openWithItems(m, ts, one);
        if (one && one.d) {
            m.push({ icon: "tab", label: fm.tx("Abrir en pestaña nueva", "Open in new tab"), fn: function () { fm.openTab(one.p); } });
            if (other) m.push({ icon: "vertical_split", label: fm.tx("Abrir en el otro panel", "Open in other pane"), fn: function () { other.go(one.p); } });
            m.push({ icon: "terminal", label: fm.tx("Abrir terminal aquí", "Open terminal here"), fn: function () { fm.openTerminal(one.p); } });
        }
        if (pane.deepActive && one) m.push({ icon: "folder_open", label: fm.tx("Abrir ubicación", "Open location"), fn: function () { pane.go(fm.dirName(one.p), { focus: one.p }); } });
    }
    function clipItems(m, pane, ps, one, other) {
        var here = pane.deepActive ? fm.dirName(ps[0]) : pane.path;
        m.push({ icon: "content_cut", label: fm.tx("Cortar", "Cut"), key: "Ctrl+X", fn: function () { fm.setClip(ps, true); } });
        m.push({ icon: "content_copy", label: fm.tx("Copiar", "Copy"), key: "Ctrl+C", fn: function () { fm.setClip(ps, false); } });
        if (one && one.d) m.push({ icon: "content_paste", label: fm.tx("Pegar dentro", "Paste into"), fn: function () { fm.paste(one.p); } });
        m.push({ icon: "file_copy", label: fm.tx("Duplicar", "Duplicate"), fn: function () { fm.transfer(ps, here, false); } });
        if (other && !other.isTrash) {
            m.push({ icon: "arrow_split", label: fm.tx("Copiar al otro panel", "Copy to other pane"), key: "F5", fn: function () { fm.transfer(ps, other.path, false); } });
            m.push({ icon: "drive_file_move", label: fm.tx("Mover al otro panel", "Move to other pane"), key: "F6", fn: function () { fm.transfer(ps, other.path, true); } });
        }
    }
    function fileItems(m, pane, ps, one) {
        if (one) m.push({ icon: "edit", label: fm.tx("Renombrar", "Rename"), key: "F2", fn: function () { fm.renamePath(one); } });
        m.push({ icon: "folder_zip", label: fm.tx("Comprimir…", "Compress…"), fn: function () { fm.compressDlg(ps, pane.deepActive ? fm.dirName(ps[0]) : pane.path); } });
        if (one && one.c === "archive") {
            m.push({ icon: "unarchive", label: fm.tx("Extraer aquí", "Extract here"), fn: function () { fm.extract(one, "here"); } });
            m.push({ icon: "drive_folder_upload", label: fm.tx("Extraer en carpeta", "Extract to folder"), fn: function () { fm.extract(one, "folder"); } });
        }
    }
    function infoItems(m, ps, one) {
        if (one && one.d) {
            if (fm.isFavorite(one.p)) m.push({ icon: "star", label: fm.tx("Quitar de favoritos", "Remove from favorites"), fn: function () { fm.removeFavorite(one.p); } });
            else m.push({ icon: "star", label: fm.tx("Añadir a favoritos", "Add to favorites"), fn: function () { fm.addFavorite(one.p); } });
        }
        m.push({ icon: "link", label: fm.tx("Copiar ruta", "Copy path"), key: "Ctrl+Shift+C", fn: function () { fm.copyText(ps.join("\n")); } });
        m.push({ icon: "info", label: fm.tx("Propiedades", "Properties"), key: "Alt+Enter", fn: function () { fm.showDetails = true; } });
        m.push({ sep: true });
        m.push({ icon: "delete", label: fm.tx("Mover a la papelera", "Move to trash"), key: "Supr", danger: true, fn: function () { fm.trashPaths(ps); } });
        m.push({ icon: "delete_forever", label: fm.tx("Eliminar definitivamente", "Delete permanently"), key: "Shift+Supr", danger: true, fn: function () { fm.deletePaths(ps); } });
    }
    function entryMenu(pane, x, y) {
        var ts = pane.targets();
        if (!ts.length) { fm.bgMenu(pane, x, y); return; }
        if (pane.isTrash) { trashEntryMenu(ts, x, y); return; }
        var one = ts.length === 1 ? ts[0] : null;
        var ps = ts.map(function (e) { return e.p; });
        var other = pane.host.dual ? pane.host.otherOf(pane) : null;
        var m = [];
        openItems(m, pane, ts, one, other);
        m.push({ sep: true });
        clipItems(m, pane, ps, one, other);
        m.push({ sep: true });
        fileItems(m, pane, ps, one);
        m.push({ sep: true });
        infoItems(m, ps, one);
        fm.openMenu(m, x, y);
    }
    function bgMenu(pane, x, y) {
        var m = [];
        if (pane.isTrash) {
            m.push({ icon: "restore_from_trash", label: fm.tx("Restaurar todo", "Restore all"), disabled: pane.raw.length === 0, fn: function () { fm.restoreTrash(pane.raw); } });
            m.push({ icon: "delete_forever", label: fm.tx("Vaciar papelera", "Empty trash"), danger: true, disabled: pane.raw.length === 0, fn: function () { fm.purgeTrash(null); } });
            fm.openMenu(m, x, y);
            return;
        }
        var dir = pane.path;
        m.push({ icon: "create_new_folder", label: fm.tx("Nueva carpeta", "New folder"), key: "Ctrl+Shift+N", disabled: !pane.writable, fn: function () { fm.newFolder(dir); } });
        m.push({ icon: "note_add", label: fm.tx("Nuevo archivo", "New file"), key: "Ctrl+Alt+N", disabled: !pane.writable, fn: function () { fm.newFile(dir); } });
        m.push({ icon: "content_paste", label: fm.tx("Pegar", "Paste"), key: "Ctrl+V", disabled: !pane.writable, fn: function () { fm.paste(dir); } });
        m.push({ sep: true });
        m.push({ icon: "select_all", label: fm.tx("Seleccionar todo", "Select all"), key: "Ctrl+A", fn: function () { pane.selectAll(); } });
        m.push({ icon: fm.showHidden ? "visibility_off" : "visibility", label: fm.showHidden ? fm.tx("Ocultar archivos ocultos", "Hide hidden files") : fm.tx("Mostrar archivos ocultos", "Show hidden files"), key: "Ctrl+H", fn: function () { fm.showHidden = !fm.showHidden; } });
        m.push({ sep: true });
        m.push({ icon: "terminal", label: fm.tx("Abrir terminal aquí", "Open terminal here"), fn: function () { fm.openTerminal(dir); } });
        if (!fm.isFavorite(dir)) m.push({ icon: "star", label: fm.tx("Añadir a favoritos", "Add to favorites"), fn: function () { fm.addFavorite(dir); } });
        m.push({ icon: "link", label: fm.tx("Copiar ruta", "Copy path"), fn: function () { fm.copyText(dir); } });
        m.push({ icon: "info", label: fm.tx("Propiedades de la carpeta", "Folder properties"), fn: function () { pane.clearSel(); fm.showDetails = true; } });
        fm.openMenu(m, x, y);
    }
    function sortMenu(x, y) {
        function opt(k, icon, label) {
            return { icon: fm.sortKey === k ? "radio_button_checked" : "radio_button_unchecked", label: label,
                     fn: function () { if (fm.sortKey === k) fm.sortAsc = !fm.sortAsc; else { fm.sortKey = k; fm.sortAsc = k === "name" || k === "type"; } } };
        }
        fm.openMenu([
            opt("name", "", fm.tx("Nombre", "Name")),
            opt("size", "", fm.tx("Tamaño", "Size")),
            opt("mtime", "", fm.tx("Fecha de modificación", "Modified")),
            opt("type", "", fm.tx("Tipo", "Type")),
            { sep: true },
            { icon: fm.sortAsc ? "arrow_upward" : "arrow_downward", label: fm.sortAsc ? fm.tx("Ascendente", "Ascending") : fm.tx("Descendente", "Descending"), fn: function () { fm.sortAsc = !fm.sortAsc; } },
            { icon: fm.foldersFirst ? "check_box" : "check_box_outline_blank", label: fm.tx("Carpetas primero", "Folders first"), fn: function () { fm.foldersFirst = !fm.foldersFirst; } }
        ], x, y);
    }
    function placeMenu(p, x, y, fav) {
        var m = [
            { icon: "folder_open", label: fm.tx("Abrir", "Open"), fn: function () { fm.navigate(p); } },
            { icon: "tab", label: fm.tx("Abrir en pestaña nueva", "Open in new tab"), fn: function () { fm.openTab(p); } }
        ];
        if (fm.curPage && fm.curPage.dual) m.push({ icon: "vertical_split", label: fm.tx("Abrir en el otro panel", "Open in other pane"), fn: function () { fm.curPage.otherOf(fm.activePane).go(p); } });
        m.push({ icon: "terminal", label: fm.tx("Abrir terminal aquí", "Open terminal here"), fn: function () { fm.openTerminal(p); } });
        m.push({ sep: true });
        m.push({ icon: "content_paste", label: fm.tx("Pegar aquí", "Paste here"), fn: function () { fm.paste(p); } });
        m.push({ icon: "link", label: fm.tx("Copiar ruta", "Copy path"), fn: function () { fm.copyText(p); } });
        m.push({ sep: true });
        if (fav || fm.isFavorite(p)) m.push({ icon: "star", label: fm.tx("Quitar de favoritos", "Remove from favorites"), danger: true, fn: function () { fm.removeFavorite(p); } });
        else m.push({ icon: "star", label: fm.tx("Añadir a favoritos", "Add to favorites"), fn: function () { fm.addFavorite(p); } });
        fm.openMenu(m, x, y);
    }
    function devMenu(dv, x, y) {
        var m = [];
        if (dv.p) {
            m.push({ icon: "folder_open", label: fm.tx("Abrir", "Open"), fn: function () { fm.navigate(dv.p); } });
            m.push({ icon: "tab", label: fm.tx("Abrir en pestaña nueva", "Open in new tab"), fn: function () { fm.openTab(dv.p); } });
            if (dv.writable === false && /^(ext[234]|btrfs|xfs|f2fs|jfs|reiserfs|nilfs2)$/.test(dv.fs || ""))
                m.push({ icon: "edit_document", label: fm.tx("Permitir escritura…", "Allow writing…"), fn: function () { fm.ownDev(dv); } });
            if (dv.p !== "/" && (dv.canUnmount !== false || dv.canEject)) {
                m.push({ sep: true });
                if (dv.canUnmount !== false) m.push({ icon: "eject", label: fm.tx("Desmontar", "Unmount"), fn: function () { fm.unmountDev(dv, false); } });
                if (dv.canEject) m.push({ icon: "usb_off", label: fm.tx("Expulsar con seguridad", "Safely eject"), fn: function () { fm.unmountDev(dv, true); } });
            }
        } else if (dv.canMount !== false) {
            m.push({ icon: "power", label: fm.tx("Montar", "Mount"), fn: function () { fm.mountDev(dv, false); } });
            m.push({ icon: "folder_open", label: fm.tx("Montar y abrir", "Mount and open"), fn: function () { fm.mountDev(dv, true); } });
            if (dv.canEject) m.push({ icon: "usb_off", label: fm.tx("Expulsar", "Eject"), fn: function () { fm.unmountDev(dv, true); } });
        }
        var info = [dv.drive, dv.dev || (dv.uri && dv.uri.indexOf("file:") !== 0 ? dv.uri : ""), dv.fs,
                    dv.size ? fm.fmtSize(dv.size) : ""].filter(function (s) { return !!s; });
        if (dv.p && dv.writable === false) info.push(fm.tx("solo lectura", "read-only"));
        if (info.length) { m.push({ sep: true }); m.push({ icon: "info", label: info.join("  ·  "), disabled: true }); }
        fm.openMenu(m, x, y);
    }
    function acceptDlg(v) {
        var cb = fm.dlgCb;
        var kind = fm.dlgKind;
        fm.dlgFormatUsed = fm.dlgFormat;
        fm.dlgKind = ""; fm.dlgCb = null;
        if (kind !== "confirm") {
            v = (v || "").trim();
            if (!v) { fm.refocus(); return; }
        }
        if (cb) cb(v);
        Qt.callLater(fm.refocus);
    }
}
