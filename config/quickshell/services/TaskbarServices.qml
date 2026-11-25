import QtQuick

// Taskbar: pinned apps (our system apps by default), one entry per app grouping its windows, launching
TerminalPaletteServices {
    function taskbarKeyFor(cls, title) {
        var id = globalState.internalAppForClient(cls, title);
        return id ? "qs:" + id : (cls || "");
    }
    function taskbarInternalId(key) { return key.indexOf("qs:") === 0 ? key.slice(3) : ""; }

    function taskbarPinMatches(pin, cls, title) {
        if (taskbarInternalId(pin) !== "") return taskbarKeyFor(cls, title) === pin;
        if (!cls || globalState.internalAppForClient(cls, title) !== "") return false;
        if (globalState._norm(pin) === globalState._norm(cls)) return true;
        var a = globalState.appEntryForCls(pin);
        return !!a && a === globalState.appEntryForCls(cls);
    }

    function taskbarGroups(clients, pins) {
        var groups = [], byKey = {};
        pins.forEach(function (p) { var g = { key: p, pinned: true, windows: [] }; groups.push(g); byKey[p] = g; });
        clients.forEach(function (c) {
            var g = null;
            for (var i = 0; i < pins.length && !g; i++) if (taskbarPinMatches(pins[i], c.cls, c.title)) g = byKey[pins[i]];
            if (!g) {
                var k = taskbarKeyFor(c.cls, c.title);
                g = byKey[k];
                if (!g) { g = { key: k, pinned: false, windows: [] }; groups.push(g); byKey[k] = g; }
            }
            g.windows.push(c);
        });
        return groups;
    }

    function taskbarAppName(key) {
        var id = taskbarInternalId(key);
        if (id !== "") {
            for (var i = 0; i < globalState.internalApps.length; i++) if (globalState.internalApps[i].internal === id) return globalState.internalApps[i].name;
            return id;
        }
        var e = globalState.appEntryForCls(key);
        return e ? e.name : key;
    }
    function taskbarIconPath(key) { return taskbarInternalId(key) !== "" ? "" : globalState.windowIconFor(key); }
    function taskbarGlyph(key) { var id = taskbarInternalId(key); return id !== "" ? globalState.internalAppGlyph(id) : ""; }

    function taskbarLaunch(key) {
        var id = taskbarInternalId(key);
        if (id !== "") { globalState.openInternalApp(id); return; }
        var e = globalState.appEntryForCls(key);
        if (e) globalState.launchApp(e);
    }

    function taskbarIsPinned(key) { return globalState.pinnedApps.indexOf(key) !== -1; }
    function _setPins(list) { globalState.pinnedApps = list; savePrefs(); }
    function taskbarPin(key) { if (key && !taskbarIsPinned(key)) _setPins(globalState.pinnedApps.concat([key])); }
    function taskbarUnpin(key) { _setPins(globalState.pinnedApps.filter(function (k) { return k !== key; })); }
    function taskbarTogglePin(key) { if (taskbarIsPinned(key)) taskbarUnpin(key); else taskbarPin(key); }
    function taskbarResetPins() { _setPins(globalState.taskbarSystemPins.slice()); }
    function taskbarMovePin(key, dir) {
        var l = globalState.pinnedApps.slice(), i = l.indexOf(key), j = i + dir;
        if (i === -1 || j < 0 || j >= l.length) return;
        l[i] = l[j]; l[j] = key;
        _setPins(l);
    }
    function taskbarPinKeyForApp(app) {
        if (app.internal) return "qs:" + app.internal;
        return app.wmclass || app.desktopId || app.name;
    }
}
