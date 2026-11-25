import QtQuick
import Quickshell
import Quickshell.Io

// Calendar events: load/save, edits, and notifications for timed events
WallpaperServices {
    property alias calEventsLoader: calEventsLoader
    property var calNotified: ({})

    Process {
        id: calEventsLoader
        command: ["bash", "-c",
        "f=\"$HOME/.config/quickshell/calendar-events.json\"; [ -f \"$f\" ] || exit 0; cat \"$f\""
        ]
        running: false
        property string _buf: ""
        stdout: SplitParser { onRead: (line) => { calEventsLoader._buf += line; } }
        onRunningChanged: {
            if (running) return;
            var raw = calEventsLoader._buf.trim();
            calEventsLoader._buf = "";
            if (!raw) return;
            try {
                var data = JSON.parse(raw);
                if (data && typeof data === "object") globalState.calendarEvents = data;
            } catch (e) {}
        }
    }

    Process {
        id: calEventsSaver
        command: ["bash", "-c",
        "d=\"$HOME/.config/quickshell\"; mkdir -p \"$d\" && cat > \"$d/calendar-events.json.tmp\" && mv \"$d/calendar-events.json.tmp\" \"$d/calendar-events.json\""
        ]
        running: false
        stdinEnabled: true
        property bool _busy: false
        property string _pending: ""
        onRunningChanged: {
            if (running) return;
            calEventsSaver._busy = false;
            calEventsSaver.stdinEnabled = true;
            if (calEventsSaver._pending !== "") {
                var p = calEventsSaver._pending;
                calEventsSaver._pending = "";
                calEventsSaver._doSave(p);
            }
        }
        function _doSave(json) {
            if (calEventsSaver._busy) { calEventsSaver._pending = json; return; }
            calEventsSaver._busy = true;
            calEventsSaver.running = true;
            calEventsSaver.write(json);
            calEventsSaver.stdinEnabled = false;
        }
    }

    function saveCalendarEvents() {
        calEventsSaver._doSave(JSON.stringify(globalState.calendarEvents));
    }

    function _calEdit(dateKey, fn) {
        var evs = Object.assign({}, globalState.calendarEvents);
        var arr = evs[dateKey] ? evs[dateKey].slice() : [];
        fn(arr);
        if (arr.length > 0) evs[dateKey] = arr; else delete evs[dateKey];
        globalState.calendarEvents = evs;
        saveCalendarEvents();
    }

    // extra: optional { time: "HH:MM", yearly: bool }
    function addCalendarEvent(dateKey, title, type, extra) {
        if (!title || title.trim() === "") return;
        var ev = Object.assign({ title: title.trim(), type: type }, extra || {});
        if (!ev.time) delete ev.time;
        if (!ev.yearly) delete ev.yearly;
        _calEdit(dateKey, function (arr) { arr.push(ev); });
    }

    function updateCalendarEvent(dateKey, index, patch) {
        _calEdit(dateKey, function (arr) {
            if (!arr[index]) return;
            var ev = Object.assign({}, arr[index], patch);
            if (!ev.time) delete ev.time;
            if (!ev.yearly) { delete ev.yearly; delete ev.doneYears; }
            arr[index] = ev;
        });
    }

    function removeCalendarEvent(dateKey, index) {
        if (!globalState.calendarEvents[dateKey]) return;
        _calEdit(dateKey, function (arr) { arr.splice(index, 1); });
    }

    // yearly events keep one "done" per year
    function toggleCalendarDone(dateKey, index, year) {
        var ev = (globalState.calendarEvents[dateKey] || [])[index];
        if (!ev) return;
        if (ev.yearly) {
            var ys = (ev.doneYears || []).slice();
            var i = ys.indexOf(year);
            if (i >= 0) ys.splice(i, 1); else ys.push(year);
            updateCalendarEvent(dateKey, index, { doneYears: ys });
        } else updateCalendarEvent(dateKey, index, { done: !ev.done });
    }

    function allCalendarEventsSorted() {
        var out = [];
        var evs = globalState.calendarEvents;
        for (var key in evs) {
            var parts = key.split("-");
            var dateObj = new Date(parseInt(parts[0], 10), parseInt(parts[1], 10), parseInt(parts[2], 10));
            var arr = evs[key];
            for (var i = 0; i < arr.length; i++) {
                out.push({
                    dateKey: key,
                    indexInDay: i,
                    dateLabel: dateObj.toLocaleDateString(Qt.locale(localeCode()), "d MMM"),
                    title: arr[i].title,
                    type: arr[i].type,
                    _sortTime: dateObj.getTime()
                });
            }
        }
        out.sort(function(a, b) { return a._sortTime - b._sortTime; });
        return out;
    }

    // timed events of today (own or yearly) notify once when their minute arrives
    function calCheckReminders() {
        var now = new Date();
        var y = now.getFullYear(), m = now.getMonth(), d = now.getDate();
        var nowMin = now.getHours() * 60 + now.getMinutes();
        var evs = globalState.calendarEvents;
        for (var k in evs) {
            var p = k.split("-");
            if (parseInt(p[1], 10) !== m || parseInt(p[2], 10) !== d) continue;
            var ky = parseInt(p[0], 10);
            var arr = evs[k];
            for (var i = 0; i < arr.length; i++) {
                var ev = arr[i];
                if (!ev.time || (ky !== y && !(ev.yearly && ky < y))) continue;
                var t = ev.time.split(":");
                var due = parseInt(t[0], 10) * 60 + parseInt(t[1], 10);
                var id = y + "|" + k + "|" + ev.time + "|" + ev.title;
                if (nowMin < due || nowMin - due > 2 || calNotified[id]) continue;
                calNotified[id] = true;
                Quickshell.execDetached(["notify-send", "-a", tr("cx_app"), "-i", "x-office-calendar",
                                         ev.title, tr("cal_type_" + (ev.type || "event")) + " · " + ev.time]);
            }
        }
    }
    Timer {
        interval: 20000; repeat: true; running: true
        onTriggered: calCheckReminders()
    }

    // Country holidays: holidays.py caches a week; re-asked on start, on changes (debounced) and every 6 h
    property var _holidayItems: []
    function _buildHolidayMap() {
        var map = {}, obs = globalState.calObservances;
        for (var i = 0; i < _holidayItems.length; i++) {
            var h = _holidayItems[i];
            if (!obs && h.k === "observance") continue;
            var k = h.y + "-" + h.m + "-" + h.d;
            (map[k] = map[k] || []).push({ n: h.n, k: h.k, note: h.note || "" });
        }
        var rank = { "public": 0, "regional": 1, "observance": 2 };
        for (var kk in map) map[kk].sort(function (a, b) { return rank[a.k] - rank[b.k]; });
        globalState.holidayMap = map;
    }
    function refreshHolidays(force) {
        if (!globalState.prefsLoaded) return;
        if (!globalState.calHolidays) {
            holidayProc._pending = false;
            _holidayItems = [];
            globalState.holidayMap = {};
            globalState.holidayStatus = "off";
            return;
        }
        if (holidayProc.running) { holidayProc._pending = true; holidayProc._force = holidayProc._force || !!force; return; }
        if (globalState.holidayStatus !== "ok") globalState.holidayStatus = "loading";
        holidayProc._buf = "";
        holidayProc.command = ["bash", "-c", "exec python3 \"" + scriptsDir + "/holidays.py\" \"$@\"", "qs-holidays",
                               globalState.holidayQueryCc, globalState.language || "en", force ? "force" : ""];
        holidayProc.running = true;
    }
    Process {
        id: holidayProc
        running: false
        property string _buf: ""
        property bool _pending: false
        property bool _force: false
        stdout: SplitParser { onRead: (line) => { holidayProc._buf += line; } }
        onRunningChanged: {
            if (running) return;
            var raw = holidayProc._buf.trim();
            holidayProc._buf = "";
            if (holidayProc._pending) {
                holidayProc._pending = false;
                var f = holidayProc._force;
                holidayProc._force = false;
                refreshHolidays(f);
                return;
            }
            if (!globalState.calHolidays) return;
            var d = null;
            try { d = JSON.parse(raw); } catch (e) {}
            if (d && d.ok && Array.isArray(d.items)) {
                _holidayItems = d.items;
                globalState.holidayCc = d.cc || "";
                globalState.holidayCountry = d.name || d.cc || "";
                globalState.holidaySrc = d.src || "";
                _buildHolidayMap();
                globalState.holidayStatus = "ok";
            } else {
                // another country failed: don't keep showing the previous one's days
                if (d && d.cc && d.cc !== globalState.holidayCc) { _holidayItems = []; globalState.holidayMap = {}; }
                if (d && d.cc) { globalState.holidayCc = d.cc; globalState.holidayCountry = d.name || d.cc; }
                // keep what we had if a refresh fails; only report when there's nothing to show
                if (_holidayItems.length === 0) globalState.holidayStatus = d && d.err === "nocountry" ? "nocountry" : "error";
                holidayRetry.restart();
            }
        }
    }
    Timer { id: holidayRetry; interval: 300000; onTriggered: refreshHolidays(false) }
    Timer { id: holidayDebounce; interval: 700; onTriggered: refreshHolidays(false) }
    Timer { interval: 6 * 3600 * 1000; repeat: true; running: globalState.calHolidays; onTriggered: refreshHolidays(false) }
    Connections {
        target: globalState
        function onPrefsLoadedChanged() { if (globalState.prefsLoaded) holidayDebounce.restart(); }
        function onHolidayQueryCcChanged() { holidayDebounce.restart(); }
        function onLanguageChanged() { holidayDebounce.restart(); }
        function onCalHolidaysChanged() { holidayDebounce.restart(); }
        function onCalObservancesChanged() { _buildHolidayMap(); }
    }
}
