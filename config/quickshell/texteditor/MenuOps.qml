pragma ComponentBehavior: Bound
import QtQuick

Item {
    required property var ed

    function cleanItems(items) {
        var out = [];
        for (var i = 0; i < items.length; i++) {
            var it = items[i];
            if (it.sep && (out.length === 0 || out[out.length - 1].sep)) continue;
            out.push(it);
        }
        while (out.length && out[out.length - 1].sep) out.pop();
        return out;
    }
    function menuWidth(items, minW) {
        var w = 0;
        for (var i = 0; i < items.length; i++) {
            if (items[i].sep) continue;
            ed.uiMetrics.text = items[i].label || "";
            var lw = ed.uiMetrics.advanceWidth;
            ed.uiMetrics.text = items[i].key || "";
            var kw = Math.min(ed.px(190), ed.uiMetrics.advanceWidth * 0.86);
            w = Math.max(w, lw + kw + ed.px(84) + (items[i].sub ? ed.px(18) : 0));
        }
        return Math.max(minW, Math.min(ed.px(520), w));
    }
    function openMenu(items, x, y, src) {
        ed.hideTip();
        ed.menuSource = src || "";
        ed.menuItems = ed.cleanItems(items);
        ed.menuW = ed.menuWidth(ed.menuItems, ed.px(236));
        ed.menuX = x; ed.menuY = y;
        ed.subOpen = false; ed.subOwner = null;
        ed.menuOpen = true;
    }
    function openSub(items, item) {
        var g = item.mapToItem(ed.rootBg, 0, 0);
        ed.subItems = ed.cleanItems(items);
        ed.subW = ed.menuWidth(ed.subItems, ed.px(260));
        ed.subX = g.x + item.width + 2;
        ed.subAltX = g.x - ed.subW - 2;
        ed.subY = g.y - 6;
        ed.subOwner = item;
        ed.subOpen = true;
    }
    function closeMenu() { ed.menuOpen = false; ed.subOpen = false; ed.subOwner = null; ed.menuSource = ""; }
    function runMenu(it) {
        if (!it || it.disabled || it.sub) return;
        ed.closeMenu();
        if (it.fn) it.fn();
        Qt.callLater(ed.refocus);
    }
    function recentItems() {
        var m = [];
        if (!ed.recent.length) m.push({ icon: "history", label: ed.tx("Sin archivos recientes", "No recent files"), disabled: true });
        for (var i = 0; i < Math.min(15, ed.recent.length); i++) {
            (function (p) {
                m.push({ icon: ed.fileIcon(p), label: ed.baseName(p), key: ed.prettyPath(ed.dirName(p)), fn: function () { ed.openPath(p, {}); } });
            })(ed.recent[i]);
        }
        m.push({ sep: true });
        m.push({ icon: "folder_open", label: ed.tx("Explorar en Archivos…", "Browse in Files…"),
                 fn: function () { ed.openViaExplorer(ed.recent.length ? ed.dirName(ed.recent[0]) : ""); } });
        if (ed.recent.length) m.push({ icon: "delete_sweep", label: ed.tx("Limpiar la lista", "Clear list"), fn: function () { ed.clearRecent(); } });
        return m;
    }
    function fileMenu(x, y) {
        var c = ed.cur;
        ed.openMenu([
            { icon: "note_add", label: ed.tx("Nuevo", "New"), key: "Ctrl+N", fn: function () { ed.newTab(); } },
            { icon: "folder_open", label: ed.tx("Abrir…", "Open…"), key: "Ctrl+O", fn: function () { ed.openViaExplorer(""); } },
            { icon: "history", label: ed.tx("Abrir reciente", "Open recent"), sub: ed.recentItems() },
            { icon: "input", label: ed.tx("Abrir ruta…", "Open path…"), fn: function () { ed.askOpenPath(); } },
            { sep: true },
            { icon: "save", label: ed.tx("Guardar", "Save"), key: "Ctrl+S", disabled: !c, fn: function () { ed.saveDoc(ed.cur, null); } },
            { icon: "save_as", label: ed.tx("Guardar como…", "Save as…"), key: "Ctrl+Shift+S", disabled: !c, fn: function () { ed.openSaveAs(ed.cur, null); } },
            { icon: "done_all", label: ed.tx("Guardar todo", "Save all"), key: "Ctrl+Alt+S", disabled: !ed.dirtyCount, fn: function () { ed.saveAll(); } },
            { sep: true },
            { icon: "refresh", label: ed.tx("Recargar desde el disco", "Reload from disk"), disabled: !c || c.untitled || c.isNew, fn: function () { ed.reloadDoc(ed.cur); } },
            { icon: "folder", label: ed.tx("Mostrar en Archivos", "Show in Files"), disabled: !c || c.untitled, fn: function () { ed.showInExplorer(ed.cur.path); } },
            { icon: "tab_close", label: ed.tx("Cerrar pestaña", "Close tab"), key: "Ctrl+W", disabled: !c, fn: function () { ed.closeDoc(ed.cur, null); } },
            { sep: true },
            { icon: "logout", label: ed.tx("Guardar y salir", "Save and exit"), key: "Ctrl+Shift+Q", fn: function () { ed.requestExit(true); } },
            { icon: "close", label: ed.tx("Salir", "Exit"), key: "Ctrl+Q", danger: true, fn: function () { ed.requestExit(false); } }
        ], x, y, "file");
    }
    function tabMenu(d, x, y) {
        var i = ed.docs.indexOf(d);
        ed.openMenu([
            { icon: "add", label: ed.tx("Nueva pestaña", "New tab"), key: "Ctrl+T", fn: function () { ed.newTab(); } },
            { sep: true },
            { icon: "close", label: ed.tx("Cerrar", "Close"), key: "Ctrl+W", fn: function () { ed.closeDoc(d, null); } },
            { icon: "tab_close", label: ed.tx("Cerrar las demás", "Close others"), disabled: ed.docs.length < 2,
              fn: function () { ed.closeMany(ed.docs.filter(function (x) { return x !== d; }), null); } },
            { icon: "tab_close_right", label: ed.tx("Cerrar las de la derecha", "Close tabs to the right"), disabled: i >= ed.docs.length - 1,
              fn: function () { ed.closeMany(ed.docs.slice(ed.docs.indexOf(d) + 1), null); } },
            { sep: true },
            { icon: "content_copy", label: ed.tx("Copiar ruta", "Copy path"), disabled: d.untitled, fn: function () { ed.copyText(d.path); } },
            { icon: "folder", label: ed.tx("Mostrar en Archivos", "Show in Files"), disabled: d.untitled, fn: function () { ed.showInExplorer(d.path); } },
            { icon: "refresh", label: ed.tx("Recargar", "Reload"), disabled: d.untitled || d.isNew, fn: function () { ed.reloadDoc(d); } },
            { sep: true },
            { icon: "undo", label: ed.tx("Reabrir pestaña cerrada", "Reopen closed tab"), key: "Ctrl+Shift+T", disabled: !ed.closedStack.length, fn: function () { ed.reopenClosed(); } }
        ], x, y);
    }
    function editMenu(d, x, y) {
        var a = d.area, has = a.selectionEnd > a.selectionStart;
        ed.openMenu([
            { icon: "content_cut", label: ed.tx("Cortar", "Cut"), key: "Ctrl+X", disabled: !has, fn: function () { a.cut(); } },
            { icon: "content_copy", label: ed.tx("Copiar", "Copy"), key: "Ctrl+C", disabled: !has, fn: function () { a.copy(); } },
            { icon: "content_paste", label: ed.tx("Pegar", "Paste"), key: "Ctrl+V", disabled: !a.canPaste, fn: function () { a.paste(); } },
            { sep: true },
            { icon: "undo", label: ed.tx("Deshacer", "Undo"), key: "Ctrl+Z", disabled: !a.canUndo, fn: function () { d.undo(); } },
            { icon: "redo", label: ed.tx("Rehacer", "Redo"), key: "Ctrl+Shift+Z", disabled: !a.canRedo, fn: function () { d.redo(); } },
            { sep: true },
            { icon: "format_line_spacing", label: ed.tx("Seleccionar línea", "Select line"), key: "Ctrl+L", fn: function () { d.selectLineCmd(); } },
            { icon: "select_all", label: ed.tx("Seleccionar todo", "Select all"), key: "Ctrl+A", fn: function () { a.selectAll(); } },
            { icon: "content_copy", label: ed.tx("Duplicar línea", "Duplicate line"), key: "Ctrl+Shift+D", fn: function () { d.duplicateLines(); } },
            { icon: "backspace", label: ed.tx("Eliminar línea", "Delete line"), key: "Ctrl+Shift+K", danger: true, fn: function () { d.deleteLines(); } },
            { sep: true },
            { icon: "search", label: has ? ed.tx("Buscar la selección", "Find selection") : ed.tx("Buscar", "Find"), key: "Ctrl+F", fn: function () { ed.openSearch(); } },
            { icon: "move_down", label: ed.tx("Ir a la línea…", "Go to line…"), key: "Ctrl+G", fn: function () { ed.askGoto(); } }
        ], x, y);
    }
    function askGoto() {
        if (!ed.cur) return;
        ed.askInput(ed.tx("Ir a la línea", "Go to line") + " (1–" + ed.cur.lineTotal + ")", String(ed.cur.curLine + 1), ed.tx("Ir", "Go"), function (v) {
            var p = v.split(/[:,\s]+/);
            var l = parseInt(p[0], 10), c = parseInt(p[1] || "1", 10);
            if (!isNaN(l) && ed.cur) ed.cur.gotoLine(l, isNaN(c) ? 1 : c);
        });
    }
}
