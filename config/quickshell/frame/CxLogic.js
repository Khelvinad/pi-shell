.pragma library
// Calendar helpers; calendarEvents["y-m-d", 0-based month] = [{ title, type, time?, yearly?, done? }]

var types = ["event", "reminder", "birthday", "holiday"];
var typeIcon = { event: "event", reminder: "notifications", birthday: "cake", holiday: "celebration" };
var typeTone = { event: "primary", reminder: "tertiary", birthday: "error", holiday: "secondary" };
// hero shape per weekday (Sunday first)
var dayShapes = ["Sunny", "Cookie9Sided", "Clover4Leaf", "Cookie7Sided", "SoftBurst", "Flower", "Cookie12Sided"];

function key(y, m, d) { return y + "-" + m + "-" + d; }
function parse(k) { var p = k.split("-"); return { y: parseInt(p[0], 10), m: parseInt(p[1], 10), d: parseInt(p[2], 10) }; }
function dayStart(y, m, d) { return new Date(y, m, d).getTime(); }
function daysBetween(a, b) { return Math.round((b - a) / 86400000); }
function daysIn(y, m) { return new Date(y, m + 1, 0).getDate(); }
function clamp01(v) { return Math.max(0, Math.min(1, v)); }

function isDone(ev, y) {
    if (ev.yearly) return (ev.doneYears || []).indexOf(y) >= 0;
    return !!ev.done;
}

// events shown on a day: own entries + earlier years' yearly ones, each with its storage key/index
function eventsOn(evs, y, m, d) {
    var out = [];
    var own = evs[key(y, m, d)] || [];
    for (var i = 0; i < own.length; i++) out.push(wrap(own[i], key(y, m, d), i, y));
    for (var k in evs) {
        var p = parse(k);
        if (p.m !== m || p.d !== d || p.y >= y) continue;
        var arr = evs[k];
        for (var j = 0; j < arr.length; j++) if (arr[j].yearly) out.push(wrap(arr[j], k, j, y));
    }
    out.sort(function (a, b) { return (a.time || "99") < (b.time || "99") ? -1 : (a.time || "99") > (b.time || "99") ? 1 : 0; });
    return out;
}
function wrap(ev, k, i, y) {
    var p = parse(k);
    return { title: ev.title, type: ev.type || "event", time: ev.time || "", yearly: !!ev.yearly, done: isDone(ev, y),
             key: k, index: i, years: y - p.y };
}

// per-day type lists for a month: { d: ["event", "birthday", ...] }
function monthMarks(evs, y, m) {
    var out = {};
    for (var k in evs) {
        var p = parse(k);
        if (p.m !== m) continue;
        var arr = evs[k];
        for (var i = 0; i < arr.length; i++) {
            if (p.y !== y && !(arr[i].yearly && p.y < y)) continue;
            (out[p.d] = out[p.d] || []).push(arr[i].type || "event");
        }
    }
    return out;
}

// upcoming occurrences from today for `span` days: [{ y, m, d, delta, ev }]
function upcoming(evs, today, span) {
    var t0 = dayStart(today.getFullYear(), today.getMonth(), today.getDate());
    var out = [];
    for (var k in evs) {
        var p = parse(k);
        var arr = evs[k];
        for (var i = 0; i < arr.length; i++) {
            var ev = arr[i];
            var y = p.y;
            if (ev.yearly) {
                y = today.getFullYear();
                if (dayStart(y, p.m, p.d) < t0) y++;
                if (y < p.y) y = p.y;
            }
            var delta = daysBetween(t0, dayStart(y, p.m, p.d));
            if (delta < 0 || delta > span) continue;
            out.push({ y: y, m: p.m, d: p.d, delta: delta, ev: wrap(ev, k, i, y) });
        }
    }
    out.sort(function (a, b) { return a.delta - b.delta || ((a.ev.time || "99") < (b.ev.time || "99") ? -1 : 1); });
    return out;
}

// 42 cells starting on the locale's first weekday: [{ y, m, d, inMonth }]
function matrix(y, m, firstDow) {
    var lead = (new Date(y, m, 1).getDay() - firstDow + 7) % 7;
    var start = new Date(y, m, 1 - lead);
    var out = [];
    for (var i = 0; i < 42; i++) {
        var dt = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
        out.push({ y: dt.getFullYear(), m: dt.getMonth(), d: dt.getDate(), dow: dt.getDay(), inMonth: dt.getMonth() === m });
    }
    return out;
}

function isoWeek(dt) {
    var d = new Date(Date.UTC(dt.getFullYear(), dt.getMonth(), dt.getDate()));
    var n = d.getUTCDay() || 7;
    d.setUTCDate(d.getUTCDate() + 4 - n);
    var y0 = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
    return Math.ceil(((d - y0) / 86400000 + 1) / 7);
}
function dayOfYear(dt) { return daysBetween(dayStart(dt.getFullYear(), 0, 1), dayStart(dt.getFullYear(), dt.getMonth(), dt.getDate())) + 1; }

function timeText(hhmm, h24) {
    if (!hhmm) return "";
    var p = hhmm.split(":"), h = parseInt(p[0], 10), mm = p[1];
    if (h24) return (h < 10 ? "0" : "") + h + ":" + mm;
    return (h % 12 === 0 ? 12 : h % 12) + ":" + mm + (h < 12 ? " AM" : " PM");
}
function minutesOf(hhmm) { if (!hhmm) return -1; var p = hhmm.split(":"); return parseInt(p[0], 10) * 60 + parseInt(p[1], 10); }
function hhmm(min) { min = ((min % 1440) + 1440) % 1440; var h = Math.floor(min / 60), m = min % 60; return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m; }

// country holidays: "y-m-d" → [{ n, k: public|regional|observance, note }] (globalState.holidayMap)
var holidayIcon = { "public": "flag", regional: "location_on", observance: "local_florist" };
var holidayRank = { "public": 0, regional: 1, observance: 2 };

function holidaysOn(map, y, m, d) { return (map && map[key(y, m, d)]) || []; }
// strongest kind of a day ("" when none)
function holidayKind(list) { return list && list.length ? list[0].k : ""; }

// { d: kind } for one month
function monthHolidays(map, y, m) {
    var out = {};
    var n = daysIn(y, m);
    for (var d = 1; d <= n; d++) {
        var l = map[key(y, m, d)];
        if (l && l.length) out[d] = l[0].k;
    }
    return out;
}

// one month's holidays as rows: [{ y, m, d, n, k, note }] sorted by day, strongest kind first
function monthHolidayList(map, y, m) {
    var out = [];
    var n = daysIn(y, m);
    for (var d = 1; d <= n; d++) {
        var l = map[key(y, m, d)] || [];
        for (var i = 0; i < l.length; i++) out.push({ y: y, m: m, d: d, n: l[i].n, k: l[i].k, note: l[i].note });
    }
    return out;
}

// whole year grouped for the holidays page: [{ y, m, d, n, k, note, delta }]
function yearHolidays(map, y, today) {
    var t0 = dayStart(today.getFullYear(), today.getMonth(), today.getDate());
    var out = [];
    for (var m = 0; m < 12; m++) {
        var l = monthHolidayList(map, y, m);
        for (var i = 0; i < l.length; i++) { l[i].delta = daysBetween(t0, dayStart(y, m, l[i].d)); out.push(l[i]); }
    }
    return out;
}

// next holidays from today (today included): [{ y, m, d, delta, n, k, note }]
function upcomingHolidays(map, today, span, kinds) {
    var out = [];
    for (var i = 0; i <= span; i++) {
        var dt = new Date(today.getFullYear(), today.getMonth(), today.getDate() + i);
        var l = map[key(dt.getFullYear(), dt.getMonth(), dt.getDate())];
        if (!l) continue;
        for (var j = 0; j < l.length; j++) {
            if (kinds && kinds.indexOf(l[j].k) < 0) continue;
            out.push({ y: dt.getFullYear(), m: dt.getMonth(), d: dt.getDate(), delta: i, n: l[j].n, k: l[j].k, note: l[j].note });
        }
    }
    return out;
}

// tone per holiday kind: public = tertiary (the calendar's "day off" colour), others secondary
function holidayTone(k) { return k === "public" ? "tertiary" : k === "regional" ? "secondary" : "neutral"; }
