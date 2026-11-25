import QtQuick
import Quickshell
import "wp-trans.js" as WpTrans

// awww transition preferences and the flags every wallpaper switch passes to awww
AppearanceServices {
    function wpTransConfig() {
        return {
            type: globalState.wpTransType, angle: globalState.wpTransAngle,
            posX: globalState.wpTransPosX, posY: globalState.wpTransPosY,
            duration: globalState.wpTransDuration, bezier: globalState.wpTransBezier,
            fps: globalState.wpTransFps, wave: globalState.wpTransWave
        };
    }
    // Previous pick of the "random" type, so two switches in a row never use the same effect
    property string _wpTransLastPick: ""
    // Resolves the config (random picks a type other than the previous one) and remembers the pick
    function wpTransResolve(c) {
        var r = WpTrans.resolve(c, Math.random, _wpTransLastPick);
        if (c.type === "random") _wpTransLastPick = r.pick;
        return r;
    }
    // Random is resolved here instead of by awww, which would also pick simple and allow repeats
    function wpTransFlags(fpsVar) {
        var c = wpTransConfig();
        return c.type === "random" ? WpTrans.resolvedArgs(wpTransResolve(c), c, fpsVar) : WpTrans.cliArgs(c, fpsVar);
    }
    function wpTransSleep(fpsVar) { return WpTrans.sleepExpr(wpTransConfig(), fpsVar); }

    function setWpTrans(key, value, save) {
        globalState[key] = value;
        if (save !== false) savePrefs();
    }

    function wpTransSelectCurve(i) {
        if (i < 0 || i >= globalState.wpTransCurves.length) return;
        globalState.wpTransCurve = i;
        savePrefs();
    }
    function _wpTransSetCurves(list, idx, save) {
        globalState.wpTransCurves = list;
        globalState.wpTransCurve = Math.max(0, Math.min(list.length - 1, idx));
        if (save) savePrefs();
    }
    function wpTransEditCurve(b, save) {
        var list = WpTrans.cloneCurves(globalState.wpTransCurves), i = globalState.wpTransCurve;
        list[i].b = WpTrans.clampBezier(b).map(function (v) { return Math.round(v * 1000) / 1000; });
        _wpTransSetCurves(list, i, save);
    }
    function wpTransRenameCurve(name) {
        name = name.trim();
        if (name === "") return;
        var list = WpTrans.cloneCurves(globalState.wpTransCurves);
        list[globalState.wpTransCurve].name = name;
        _wpTransSetCurves(list, globalState.wpTransCurve, true);
    }
    function wpTransAddCurve(baseName) {
        var list = WpTrans.cloneCurves(globalState.wpTransCurves), n = 1, names = list.map(function (c) { return c.name; });
        while (names.indexOf(baseName + " " + n) !== -1) n++;
        list.push({ name: baseName + " " + n, b: globalState.wpTransBezier.slice() });
        _wpTransSetCurves(list, list.length - 1, true);
    }
    function wpTransDeleteCurve(i) {
        if (globalState.wpTransCurves.length <= 1) return;
        var list = WpTrans.cloneCurves(globalState.wpTransCurves);
        list.splice(i, 1);
        var cur = globalState.wpTransCurve;
        _wpTransSetCurves(list, i < cur ? cur - 1 : Math.min(cur, list.length - 1), true);
    }
    function wpTransResetCurves() {
        _wpTransSetCurves(WpTrans.cloneCurves(WpTrans.defaultCurves), 0, true);
    }
}
