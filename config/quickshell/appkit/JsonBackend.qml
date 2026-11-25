import QtQuick
import Quickshell.Io

// Line-delimited JSON RPC to a python backend; restarts it if it exits
Item {
    id: be
    required property url script
    property var routedEvents: []
    signal event(var o)
    signal replied(int id)
    signal failed(string error)
    signal stopped()
    signal restarted()

    property int  _rid: 0
    property bool _ready: false
    property var  _queue: []
    property var  _cbs: ({})
    property var  _evs: ({})

    function _path() {
        var u = script.toString();
        return u.indexOf("file://") === 0 ? decodeURIComponent(u.substring(7)) : u;
    }
    function call(cmd, args, cb, onEv) {
        var id = ++_rid;
        if (cb) _cbs[id] = cb;
        if (onEv) _evs[id] = onEv;
        var line = JSON.stringify({ id: id, cmd: cmd, args: args || {} }) + "\n";
        if (_ready) proc.write(line); else _queue.push(line);
        return id;
    }
    function cancel(id) { if (id > 0) call("cancel", { job: id }); }
    function _onLine(l) {
        var o;
        try { o = JSON.parse(l); } catch (e) { return; }
        if (o.event !== undefined) {
            if (routedEvents.indexOf(o.event) >= 0) { event(o); return; }
            var f = _evs[o.id];
            if (f) f(o);
            return;
        }
        var cb = _cbs[o.id];
        delete _cbs[o.id];
        delete _evs[o.id];
        replied(o.id);
        if (cb) cb(o.ok, o.ok ? o.data : o.error);
        else if (!o.ok && o.error !== "cancelled") failed(o.error);
    }

    Process {
        id: proc
        command: ["python3", "-u", be._path()]
        running: true
        stdinEnabled: true
        stdout: SplitParser { onRead: (data) => be._onLine(data) }
        stderr: SplitParser { onRead: (data) => console.warn("[" + be._path().split("/").pop() + "] " + data) }
        onStarted: {
            be._ready = true;
            var q = be._queue;
            be._queue = [];
            for (var i = 0; i < q.length; i++) proc.write(q[i]);
        }
        onExited: (code, status) => {
            be._ready = false;
            var cbs = be._cbs;
            be._cbs = ({});
            be._evs = ({});
            be.stopped();
            for (var k in cbs) { try { cbs[k](false, "backend reiniciado"); } catch (e) {} }
            restart.start();
        }
    }
    Timer { id: restart; interval: 900; onTriggered: { proc.running = true; be.restarted(); } }
}
