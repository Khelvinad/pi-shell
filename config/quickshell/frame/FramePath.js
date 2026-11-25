.pragma library

function _geometry(p) {
    var g = { W: p.W, H: p.H, lW: p.lW, rW: p.rW, bLX: p.bLX, bRX: p.bRX, flL: p.flL, flR: p.flR };
    var fTop = p.bab ? p.bH : p.tH, fBot = p.bab ? p.tH : p.bH;
    var rT = (!p.bab || p.bH > 0.5) ? p.cR : 0, rB = (p.bab || p.bH > 0.5) ? p.cR : 0;
    var tIsl = p.isl && !p.bab, bIsl = p.isl && p.bab;
    var bw = p.bRX - p.bLX, bs = p.bs || (p.bab ? "bottom" : "top");
    g.fTop = fTop; g.fBot = fBot;
    g.tBD = (bs === "top" && bw > 0) ? p.depth : 0;
    g.bBD = (bs === "bottom" && bw > 0) ? p.depth : 0;
    g.lBD = (bs === "left" && bw > 0) ? p.depth : 0;
    g.rBD = (bs === "right" && bw > 0) ? p.depth : 0;
    g.tLJ = Math.min(p.joinR, g.tBD / 2, Math.max(0, bw) / 2) * (1 - p.flL);
    g.tRJ = Math.min(p.joinR, g.tBD / 2, Math.max(0, bw) / 2) * (1 - p.flR);
    g.bLJ = Math.min(p.joinR, g.bBD / 2) * (1 - p.flL);
    g.bRJ = Math.min(p.joinR, g.bBD / 2) * (1 - p.flR);
    g.sJ = Math.min(p.joinR, (g.lBD + g.rBD) / 2, Math.max(0, bw) / 2);
    g.tLCE = bs === "top" ? p.depth * p.flL : 0; g.tRCE = bs === "top" ? p.depth * p.flR : 0;
    g.bLCE = bs === "bottom" ? p.depth * p.flL : 0; g.bRCE = bs === "bottom" ? p.depth * p.flR : 0;
    var sideL = Math.min(p.cR, Math.max(0, p.lW - p.eb));
    var sideR = Math.min(p.cR, Math.max(0, p.rW - p.eb));
    g.tLOR = tIsl ? sideL : Math.max(rT, sideL);
    g.tROR = tIsl ? sideR : Math.max(rT, sideR);
    g.bLOR = bIsl ? sideL : Math.max(rB, sideL);
    g.bROR = bIsl ? sideR : Math.max(rB, sideR);
    var iLX = p.W / 2 - p.half, iRX = p.W / 2 + p.half;
    g.tSY = tIsl ? 0 : (fTop + g.tLCE);
    g.tEY = tIsl ? 0 : (fTop + g.tRCE);
    g.tNJ = tIsl ? Math.min(p.notchR, fTop / 2) : 0;
    g.tNLX = tIsl ? iLX : (p.lW + g.tLOR);
    g.tNRX = tIsl ? iRX : (p.W - p.rW - g.tROR);
    g.bRY = bIsl ? p.H : (p.H - fBot - g.bRCE);
    g.bLY = bIsl ? p.H : (p.H - fBot - g.bLCE);
    g.bNJ = bIsl ? Math.min(p.notchR, fBot / 2) : 0;
    g.bNLX = bIsl ? iLX : (p.lW + g.bLOR);
    g.bNRX = bIsl ? iRX : (p.W - p.rW - g.bROR);
    return g;
}

function _pen(W, H) {
    var out = [];
    var cx0 = 0, cy0 = 0;
    function n(v) { return (isFinite(v) ? v : 0).toFixed(2); }
    function same(a, b, edge) { return Math.abs(a - edge) < 0.5 && Math.abs(b - edge) < 0.5; }
    function onEdge(x, y) {
        return W !== undefined && (same(cx0, x, 0) || same(cx0, x, W) || same(cy0, y, 0) || same(cy0, y, H));
    }
    var P = { out: out };
    P.M = function (x, y) { out.push("M" + n(x) + " " + n(y)); cx0 = x; cy0 = y; };
    P.L = function (x, y) {
        if (onEdge(x, y)) { P.M(x, y); return; }
        out.push("L" + n(x) + " " + n(y)); cx0 = x; cy0 = y;
    };
    P.Q = function (cx, cy, x, y) { out.push("Q" + n(cx) + " " + n(cy) + " " + n(x) + " " + n(y)); cx0 = x; cy0 = y; };
    P.A = function (r, x, y) {
        if (r > 0.01) { out.push("A" + n(r) + " " + n(r) + " 0 0 1 " + n(x) + " " + n(y)); cx0 = x; cy0 = y; }
        else P.L(x, y);
    };
    return P;
}

function _topEdge(g, P) {
    var t = g.fTop;
    P.M(g.lW + g.tLOR, g.tSY);
    P.L(g.tNLX - g.tNJ, g.tSY);
    P.Q(g.tNLX, g.tSY, g.tNLX, g.tSY + g.tNJ);
    P.L(g.tNLX, t + g.tLCE - g.tNJ);
    P.Q(g.tNLX, t + g.tLCE, g.tNLX + g.tNJ, t + g.tLCE);
    P.L(g.bLX - g.tLJ, t + g.tLCE);
    P.Q(g.bLX, t + g.tLCE, g.bLX, t + g.tLCE + g.tLJ);
    P.L(g.bLX, t + g.tBD - g.tLJ);
    P.Q(g.bLX, t + g.tBD, g.bLX + g.tLJ, t + g.tBD);
    P.L(g.bRX - g.tRJ, t + g.tBD);
    P.Q(g.bRX, t + g.tBD, g.bRX, t + g.tBD - g.tRJ);
    P.L(g.bRX, t + g.tRCE + g.tRJ);
    P.Q(g.bRX, t + g.tRCE, g.bRX + g.tRJ, t + g.tRCE);
    P.L(g.tNRX - g.tNJ, t + g.tRCE);
    P.Q(g.tNRX, t + g.tRCE, g.tNRX, t + g.tRCE - g.tNJ);
    P.L(g.tNRX, g.tEY + g.tNJ);
    P.Q(g.tNRX, g.tEY, g.tNRX + g.tNJ, g.tEY);
    var R = g.W - g.rW, rTop = g.rBD > 0 && g.flL > 0.5, rBot = g.rBD > 0 && g.flR > 0.5;
    if (rTop) P.L(R - g.rBD, g.tEY);
    else { P.L(R - g.tROR, g.tEY); P.A(g.tROR, R, g.tEY + g.tROR); }
    if (g.rBD > 0) {
        var d = g.rBD, j = g.sJ;
        if (!rTop) { P.L(R, g.bLX - j); P.Q(R, g.bLX, R - j, g.bLX); P.L(R - d + j, g.bLX); P.Q(R - d, g.bLX, R - d, g.bLX + j); }
        if (rBot) P.L(R - d, g.bRY);
        else { P.L(R - d, g.bRX - j); P.Q(R - d, g.bRX, R - d + j, g.bRX); P.L(R - j, g.bRX); P.Q(R, g.bRX, R, g.bRX + j); }
    }
    if (!rBot) { P.L(R, g.bRY - g.bROR); P.A(g.bROR, R - g.bROR, g.bRY); }
}

function _bottomEdge(g, P) {
    var b = g.H - g.fBot;
    P.L(g.bNRX + g.bNJ, g.bRY);
    P.Q(g.bNRX, g.bRY, g.bNRX, g.bRY - g.bNJ);
    P.L(g.bNRX, b - g.bRCE + g.bNJ);
    P.Q(g.bNRX, b - g.bRCE, g.bNRX - g.bNJ, b - g.bRCE);
    P.L(g.bRX + g.bRJ, b - g.bRCE);
    P.Q(g.bRX, b - g.bRCE, g.bRX, b - g.bRCE - g.bRJ);
    P.L(g.bRX, b - g.bBD + g.bRJ);
    P.Q(g.bRX, b - g.bBD, g.bRX - g.bRJ, b - g.bBD);
    P.L(g.bLX + g.bLJ, b - g.bBD);
    P.Q(g.bLX, b - g.bBD, g.bLX, b - g.bBD + g.bLJ);
    P.L(g.bLX, b - g.bLCE - g.bLJ);
    P.Q(g.bLX, b - g.bLCE, g.bLX - g.bLJ, b - g.bLCE);
    P.L(g.bNLX + g.bNJ, b - g.bLCE);
    P.Q(g.bNLX, b - g.bLCE, g.bNLX, b - g.bLCE + g.bNJ);
    P.L(g.bNLX, g.bLY - g.bNJ);
    P.Q(g.bNLX, g.bLY, g.bNLX - g.bNJ, g.bLY);
    var L = g.lW, lBot = g.lBD > 0 && g.flR > 0.5, lTop = g.lBD > 0 && g.flL > 0.5;
    if (lBot) P.L(L + g.lBD, g.bLY);
    else { P.L(L + g.bLOR, g.bLY); P.A(g.bLOR, L, g.bLY - g.bLOR); }
    if (g.lBD > 0) {
        var d = g.lBD, j = g.sJ;
        if (!lBot) { P.L(L, g.bRX + j); P.Q(L, g.bRX, L + j, g.bRX); P.L(L + d - j, g.bRX); P.Q(L + d, g.bRX, L + d, g.bRX - j); }
        if (lTop) P.L(L + d, g.tSY);
        else { P.L(L + d, g.bLX + j); P.Q(L + d, g.bLX, L + d - j, g.bLX); P.L(L + j, g.bLX); P.Q(L, g.bLX, L, g.bLX - j); }
    }
    if (!lTop) { P.L(g.lW, g.tSY + g.tLOR); P.A(g.tLOR, g.lW + g.tLOR, g.tSY); }
}

// Pills bars: the bulge is a detached rounded rect (p.isle = {x, y, w, h, r} in frame coords)
function _island(p, P) {
    var i = p.isle;
    if (!i || !(i.w > 0.5) || !(i.h > 0.5)) return;
    var r = Math.max(0, Math.min(i.r, i.w / 2, i.h / 2)), x = i.x, y = i.y, w = i.w, h = i.h;
    P.M(x + r, y);
    P.L(x + w - r, y); P.A(r, x + w, y + r);
    P.L(x + w, y + h - r); P.A(r, x + w - r, y + h);
    P.L(x + r, y + h); P.A(r, x, y + h - r);
    P.L(x, y + r); P.A(r, x + r, y);
    P.out.push("Z");
}

function shadowPath(p) {
    var g = _geometry(p), P = _pen();
    P.M(0, 0); P.L(p.W, 0); P.L(p.W, p.H); P.L(0, p.H); P.out.push("Z");
    _topEdge(g, P);
    _bottomEdge(g, P);
    P.out.push("Z");
    _island(p, P);
    return P.out.join(" ");
}

function borderPath(p) {
    var g = _geometry(p), P = _pen(p.W, p.H);
    if (!(p.bRX - p.bLX > 0.5) || !(p.depth > 0.5)) {
        g.bLX = g.bRX = p.bab ? (g.bNLX + g.bNRX) / 2 : (g.tNLX + g.tNRX) / 2;
        g.tBD = g.bBD = g.lBD = g.rBD = g.tLJ = g.tRJ = g.bLJ = g.bRJ = 0;
    }
    _topEdge(g, P);
    _bottomEdge(g, P);
    var I = _pen();
    _island(p, I);
    return P.out.concat(I.out).join(" ");
}
