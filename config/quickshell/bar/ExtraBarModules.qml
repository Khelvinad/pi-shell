import QtQuick
import ".."

// This bar's own module copies: created from its start/center/end lists, reused and reordered on change
Item {
    id: mods
    property Item bar: null
    readonly property string barEdge: bar ? bar.edge : ""
    property var instances: ({})
    property string _sig: ""
    visible: false
    Component { id: barPillComp; BarPill {} }

    function sync() {
        var cfg = bar ? bar.cfg : null;
        var lists = cfg ? { start: cfg.start, center: cfg.center, end: cfg.end } : { start: [], center: [], end: [] };
        var sig = JSON.stringify(lists);
        if (sig === _sig) return;
        _sig = sig;
        var want = {}, zones = ["start", "center", "end"], k;
        zones.forEach(function (z) { lists[z].forEach(function (key) { want[key] = z; }); });
        for (k in instances) if (!want[k]) { instances[k].destroy(); delete instances[k]; }
        for (k in want) {
            if (instances[k]) continue;
            var c = moduleCatalog.comp(k);
            if (c) { instances[k] = c.createObject(mods); barPillComp.createObject(instances[k]); }
        }
        for (k in instances) instances[k].parent = mods;
        zones.forEach(function (z) {
            lists[z].forEach(function (key) { if (mods.instances[key]) mods.instances[key].parent = mods.bar.groupFor(z); });
        });
        instancesChanged();
    }
    function items() {
        var out = [];
        for (var k in instances) out.push({ key: k, item: instances[k] });
        return out;
    }
    Connections {
        target: mods.bar
        function onCfgChanged() { mods.sync(); }
    }
    Component.onCompleted: Qt.callLater(sync)
}
