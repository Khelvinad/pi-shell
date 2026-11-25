import QtQuick

Item {
    required property var fm

    function setClip(paths, cut) {
        if (!paths.length) return;
        fm.clipPaths = paths.slice();
        fm.clipCut = cut;
        fm.call("clip_set", { paths: paths });
        fm.toast((cut ? fm.tx("Cortado: ", "Cut: ") : fm.tx("Copiado: ", "Copied: ")) + (paths.length === 1 ? fm.baseName(paths[0]) : fm.countLabel(paths.length)));
    }
    function paste(dest) {
        if (!dest || dest === "trash://") return;
        fm.call("clip_get", {}, function (ok, d) {
            var sys = ok && d.paths ? d.paths : [];
            var same = sys.length === fm.clipPaths.length && sys.every(function (p) { return fm.clipPaths.indexOf(p) >= 0; });
            var useInternal = same || sys.length === 0;
            var src = useInternal ? fm.clipPaths : sys;
            var cut = useInternal && fm.clipCut;
            if (!src.length) { fm.toast(fm.tx("El portapapeles está vacío", "Clipboard is empty")); return; }
            fm.transfer(src, dest, cut);
            if (cut) { fm.clipPaths = []; fm.clipCut = false; }
        });
    }
    function touchedDirs(paths, dest) {
        var s = {};
        if (dest) s[dest] = 1;
        for (var i = 0; i < paths.length; i++) s[fm.dirName(paths[i])] = 1;
        for (var k in s) fm.dirChanged(k);
    }
    function transfer(paths, dest, move) {
        paths = paths.filter(function (p) { return p && !fm.inside(dest, p) && !(move && fm.dirName(p) === dest); });
        if (!paths.length) return;
        fm.call(move ? "move" : "copy", { paths: paths, dest: dest }, function (ok, d) {
            if (!ok) { if (d !== "cancelled") fm.toast(d, true); }
            else {
                if (d.errors && d.errors.length) fm.toast(d.errors.join("\n"), true);
                if (d.created && d.created.length) fm.pendingSel = { dir: dest, paths: d.created };
            }
            fm.touchedDirs(move ? paths : [], dest);
        });
    }
    function trashPaths(paths) {
        if (!paths.length) return;
        // phones / cameras / network shares have no trash: offer a permanent delete instead
        if (paths.every(function (p) { return fm.isRemotePath(p); })) { fm.deletePaths(paths); return; }
        fm.call("trash", { paths: paths }, function (ok, d) {
            if (!ok) fm.toast(d, true);
            else if (d.errors && d.errors.length) fm.toast(d.errors.join("\n"), true);
            else fm.toast(fm.tx("Movido a la papelera: ", "Moved to trash: ") + (paths.length === 1 ? fm.baseName(paths[0]) : fm.countLabel(paths.length)));
            fm.touchedDirs(paths, "");
            fm.dirChanged("trash://");
            fm.refreshPlaces();
        });
    }
    function deletePaths(paths) {
        if (!paths.length) return;
        fm.askConfirm(fm.tx("¿Eliminar definitivamente?", "Delete permanently?"),
                   (paths.length === 1 ? "«" + fm.baseName(paths[0]) + "»" : fm.countLabel(paths.length)) +
                   fm.tx(" se borrará sin pasar por la papelera. No se puede deshacer.", " will be removed without going to the trash. This cannot be undone."),
                   fm.tx("Eliminar", "Delete"), true, function () {
            fm.call("delete", { paths: paths }, function (ok, d) {
                if (!ok) { if (d !== "cancelled") fm.toast(d, true); }
                else if (d.errors && d.errors.length) fm.toast(d.errors.join("\n"), true);
                fm.touchedDirs(paths, "");
            });
        });
    }
    function restoreTrash(entries) {
        var ids = entries.map(function (e) { return e.tid; }).filter(function (t) { return !!t; });
        if (!ids.length) return;
        fm.call("trash_restore", { ids: ids }, function (ok, d) {
            if (!ok) fm.toast(d, true);
            else {
                if (d.errors && d.errors.length) fm.toast(d.errors.join("\n"), true);
                else fm.toast(fm.tx("Restaurado: ", "Restored: ") + fm.countLabel(d.restored.length));
                fm.touchedDirs(d.restored, "");
            }
            fm.dirChanged("trash://");
            fm.refreshPlaces();
        });
    }
    function purgeTrash(entries) {
        var all = entries === null;
        var ids = all ? null : entries.map(function (e) { return e.tid; });
        fm.askConfirm(all ? fm.tx("¿Vaciar la papelera?", "Empty the trash?") : fm.tx("¿Eliminar definitivamente?", "Delete permanently?"),
                   all ? fm.tx("Todos los elementos de la papelera se borrarán para siempre.", "Everything in the trash will be removed forever.")
                       : fm.countLabel(ids.length) + fm.tx(" se borrarán para siempre.", " will be removed forever."),
                   all ? fm.tx("Vaciar", "Empty") : fm.tx("Eliminar", "Delete"), true, function () {
            fm.call("trash_purge", all ? {} : { ids: ids }, function (ok, d) {
                if (!ok && d !== "cancelled") fm.toast(d, true);
                fm.dirChanged("trash://");
                fm.refreshPlaces();
            });
        });
    }
    function newFolder(dir) {
        if (!dir || dir === "trash://") return;
        fm.askInput(fm.tx("Nueva carpeta", "New folder"), fm.tx("Nueva carpeta", "New folder"), fm.tx("Crear", "Create"), function (v) {
            fm.call("mkdir", { dir: dir, name: v }, function (ok, d) {
                if (!ok) { fm.toast(d, true); return; }
                fm.pendingSel = { dir: dir, paths: [d.path] };
                fm.dirChanged(dir);
            });
        });
    }
    function newFile(dir) {
        if (!dir || dir === "trash://") return;
        fm.askInput(fm.tx("Nuevo archivo", "New file"), fm.tx("Nuevo archivo.txt", "New file.txt"), fm.tx("Crear", "Create"), function (v) {
            fm.call("touch", { dir: dir, name: v }, function (ok, d) {
                if (!ok) { fm.toast(d, true); return; }
                fm.pendingSel = { dir: dir, paths: [d.path] };
                fm.dirChanged(dir);
            });
        }, fm.stemLen(fm.tx("Nuevo archivo.txt", "New file.txt"), false));
    }
    function renamePath(e) {
        if (!e) return;
        fm.askInput(fm.tx("Renombrar", "Rename"), e.n, fm.tx("Renombrar", "Rename"), function (v) {
            if (v === e.n) return;
            fm.call("rename", { path: e.p, name: v }, function (ok, d) {
                if (!ok) { fm.toast(d, true); return; }
                var dir = fm.dirName(e.p);
                fm.pendingSel = { dir: dir, paths: [d.path] };
                fm.dirChanged(dir);
            });
        }, fm.stemLen(e.n, e.d));
    }
    function compressDlg(paths, dest) {
        if (!paths.length) return;
        var nm = paths.length === 1 ? fm.baseName(paths[0]) : fm.tx("Archivo", "Archive");
        if (paths.length === 1) nm = nm.substring(0, fm.stemLen(nm, false)) || nm;
        fm.dlgFormat = "zip";
        fm.askInput(fm.tx("Comprimir", "Compress"), nm, fm.tx("Comprimir", "Compress"), function (v) {
            fm.call("compress", { paths: paths, format: fm.dlgFormatUsed, name: v, dest: dest }, function (ok, d) {
                if (!ok) { if (d !== "cancelled") fm.toast(d, true); return; }
                fm.pendingSel = { dir: dest, paths: [d.path] };
                fm.dirChanged(dest);
            });
        });
        fm.dlgKind = "compress";
    }
    function extract(e, mode) {
        var dest = fm.dirName(e.p);
        fm.call("extract", { path: e.p, dest: dest, mode: mode }, function (ok, d) {
            if (!ok) { if (d !== "cancelled") fm.toast(d, true); return; }
            fm.pendingSel = { dir: dest, paths: [d.path] };
            fm.dirChanged(dest);
            fm.toast(fm.tx("Extraído en ", "Extracted to ") + fm.prettyPath(d.path));
        });
    }
    function mountDev(dv, thenGo) {
        if (dv.p) { if (thenGo) fm.navigate(dv.p); return; }
        fm.toast(fm.tx("Montando ", "Mounting ") + fm.devName(dv) + "…");
        fm.call("mount", { id: dv.id || dv.dev, dev: dv.dev }, function (ok, d) {
            if (!ok) { fm.toast(fm.devErrText(d, fm.devName(dv)), true); return; }
            fm.refreshPlaces();
            if (thenGo && d.path) fm.navigate(d.path);
            else if (thenGo && !d.path) fm.toast(fm.tx("Montado, pero no tiene ruta local", "Mounted, but it has no local path"), true);
        });
    }
    function unmountDev(dv, eject) {
        var root = dv.p;
        fm.call("unmount", { id: dv.id || dv.dev, dev: dv.dev, eject: !!eject && dv.canEject !== false }, function (ok, d) {
            if (!ok) { fm.toast(fm.devErrText(d, fm.devName(dv)), true); return; }
            if (root) fm.evacuate(root);
            fm.toast(eject ? fm.devName(dv) + fm.tx(" se puede retirar con seguridad", " can be safely removed")
                           : fm.tx("Desmontado: ", "Unmounted: ") + fm.devName(dv));
            fm.refreshPlaces();
        });
    }
    function ownDev(dv) {
        fm.askConfirm(fm.tx("¿Permitir escritura?", "Allow writing?"),
            fm.tx("«" + fm.devName(dv) + "» usa un sistema de archivos de Linux (" + dv.fs + ") cuyos archivos pertenecen a otro usuario. "
                  + "Te harás propietario de todo su contenido para poder modificarlo. Se pedirá tu contraseña.",
                  "“" + fm.devName(dv) + "” uses a Linux filesystem (" + dv.fs + ") owned by another user. "
                  + "You will become the owner of all its contents so you can modify them. Your password will be asked."),
            fm.tx("Hacerme propietario", "Take ownership"), false, function () {
                fm.call("own", { path: dv.p, recursive: true }, function (ok, d) {
                    if (!ok) { fm.toast(fm.devErrText(d, fm.devName(dv)), true); return; }
                    fm.toast(d.writable ? fm.tx("Ya puedes modificar ", "You can now modify ") + fm.devName(dv)
                                        : fm.tx("Sigue sin permisos de escritura", "Still not writable"), !d.writable);
                    fm.refreshPlaces();
                    fm.dirChanged(dv.p);
                });
            });
    }
    function handleDrop(d, dest, item) {
        if (!d.hasUrls) return;
        var ps = [];
        for (var i = 0; i < d.urls.length; i++) {
            var p = fm.urlToPath(d.urls[i]);
            if (p && !fm.inside(dest, p)) ps.push(p);
        }
        d.accept(Qt.CopyAction);
        if (!ps.length) return;
        if (dest === "trash://") { fm.trashPaths(ps); return; }
        var g = item.mapToItem(null, d.x, d.y);
        var allHere = ps.every(function (p) { return fm.dirName(p) === dest; });
        if (allHere) return;
        Qt.callLater(function () {
            fm.openMenu([
                { icon: "drive_file_move", label: fm.tx("Mover aquí", "Move here"), fn: function () { fm.transfer(ps, dest, true); } },
                { icon: "content_copy", label: fm.tx("Copiar aquí", "Copy here"), fn: function () { fm.transfer(ps, dest, false); } },
                { sep: true },
                { icon: "close", label: fm.tx("Cancelar", "Cancel"), fn: function () {} }
            ], g.x, g.y);
        });
    }
    function openFile(p, e) {
        if (fm.hasEditor() && fm.gs.textEditorPicking) {
            fm.gs.textEditorPicking = false;
            if (typeof fm.gs.openTextEditorPicked === "function") fm.gs.openTextEditorPicked(p); else fm.gs.openTextEditor(p);
            fm.closeWin();
            return;
        }
        if (fm.hasMusic() && fm.isAudioFile(p)) { fm.gs.openMusicPlayer([p]); return; }
        if (fm.hasEditor() && fm.isTextFile(p, e)) fm.gs.openTextEditor(p);
        else fm.openWithSystem(p);
    }
    function isTextFile(p, e) {
        var n = fm.baseName(p).toLowerCase();
        if (fm.textNames.indexOf(n) >= 0) return true;
        if (n.charAt(0) === "." && n.indexOf(".", 1) < 0) return true;
        var k = n.lastIndexOf(".");
        var ext = k > 0 ? n.substring(k + 1) : "";
        if (ext && fm.textExts.indexOf(ext) >= 0) return true;
        if (e && e.c === "code") return true;
        if (e && !ext && (e.c === "file" || e.c === "doc") && (e.s === undefined || e.s < 4000000)) return true;
        return false;
    }
}
