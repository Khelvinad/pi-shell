import QtQuick
import QtQuick.Shapes

// Per-pass containers keep draw order across cells; cells borrow pooled SceneSlots
Item {
    id: slots
    property int passes: 1
    property bool async: true
    property bool curve: false
    property var tracker: null
    property int poolCap: 96
    property var pool: []
    property int used: 0
    Repeater { id: layers; model: slots.passes; Item {} }
    Component { id: slotComp; SceneSlot {} }

    function place(i, j, cell, groups, shown) {
        var out = [];
        for (var k = 0; k < groups.length; k++) {
            var g = groups[k], host = layers.itemAt(g.p), s = pool.pop();
            if (s) s.parent = host;
            else s = slotComp.createObject(host, { asynchronous: async, curve: curve, tracker: tracker });
            s.x = i * cell; s.y = j * cell;
            s.col = g.c; s.sw = g.sw; s.open = !!g.open;
            paint(s, g.g);
            s.svg = g.d;
            s.visible = shown;
            out.push(s);
        }
        used += out.length;
        return out;
    }
    function paint(s, gr) {
        s.gtype = gr ? gr.t : "";
        if (!gr) return;
        s.gx1 = gr.x1; s.gy1 = gr.y1; s.gx2 = gr.x2 || 0; s.gy2 = gr.y2 || 0; s.gr = gr.r || 1; s.gfx = gr.fx || 0; s.gfy = gr.fy || 0;
        for (var i = 0; i < 4; i++) {
            var st = gr.s[Math.min(i, gr.s.length - 1)];
            s["p" + i] = i < gr.s.length ? st[0] : 1;
            s["c" + i] = st[1];
        }
    }
    function show(h, on) { for (var k = 0; k < h.length; k++) h[k].visible = on; }
    function free(h) {
        used -= h.length;
        for (var k = 0; k < h.length; k++) {
            var s = h[k];
            s.visible = false; s.svg = "";
            if (pool.length < poolCap) pool.push(s); else s.destroy();
        }
    }
    function processing(h) {
        for (var k = 0; k < h.length; k++) if (h[k].status !== Shape.Ready) return true;
        return false;
    }
    function drain() { while (pool.length) pool.pop().destroy(); }
}
