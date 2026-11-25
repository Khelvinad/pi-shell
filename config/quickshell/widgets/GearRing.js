.pragma library

function gapAngle(p, rBase) {
    return (p > 0 && p < 1) ? Math.min(0.45, 10 / Math.max(1, rBase)) : 0;
}

function stroke(ctx, color, lw) {
    ctx.strokeStyle = color.toString();
    ctx.lineWidth = lw;
    ctx.lineCap = "round";
    ctx.stroke();
}

function trackArc(ctx, cx, cy, r, start, sweep, steps, color, lw) {
    if (sweep <= 0.001) return;
    var n = Math.max(2, Math.round(steps * (sweep / (Math.PI * 2))));
    ctx.beginPath();
    for (var i = 0; i <= n; i++) {
        var a = start + (i / n) * sweep;
        var x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r;
        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    stroke(ctx, color, lw);
}

function gearStroke(ctx, cx, cy, upTo, steps, radiusAt, color, lw) {
    ctx.beginPath();
    for (var j = 0; j <= upTo; j++) {
        var aPos = (j / steps) * Math.PI * 2 - Math.PI / 2;
        var r = radiusAt(aPos);
        var x = cx + Math.cos(aPos) * r, y = cy + Math.sin(aPos) * r;
        if (j === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    stroke(ctx, color, lw);
}

function asymRadius(a, gearR) {
    var c = Math.cos(6 * a);
    return gearR * 0.88 + gearR * 0.10 * c * c + gearR * 0.05 * Math.cos(a);
}

function gearPath(ctx, cx, cy, gearR) {
    var cxAdj = cx - gearR * 0.05 / 2;
    ctx.beginPath();
    for (var i = 0; i <= 720; i++) {
        var a = (i / 720) * Math.PI * 2, r = asymRadius(a, gearR);
        if (i === 0) ctx.moveTo(cxAdj + Math.cos(a) * r, cy + Math.sin(a) * r);
        else ctx.lineTo(cxAdj + Math.cos(a) * r, cy + Math.sin(a) * r);
    }
    ctx.closePath();
}

function maskGear(ctx, cx, cy, gearR) {
    gearPath(ctx, cx, cy, gearR);
    ctx.fillStyle = "#FFFFFF";
    ctx.fill();
}

function progressRing(ctx, cx, cy, gearR, pct, rot, ringOffset, lw, track, active) {
    var rBase = gearR * 0.88, p = Math.min(1, pct), gap = gapAngle(pct, rBase);
    var start = -Math.PI / 2, end = start + Math.PI * 2 * p;
    var bgStart = pct > 0 ? end + gap : start;
    var bgSweep = pct > 0 ? (Math.PI * 2 - Math.PI * 2 * p) - gap * 2 : Math.PI * 2;
    trackArc(ctx, cx, cy, rBase + ringOffset, bgStart, bgSweep, 720, track, lw);
    if (pct <= 0) return;
    gearStroke(ctx, cx, cy, Math.round(720 * p), 720, function (a) { return asymRadius(a + rot, gearR) + ringOffset; }, active, lw);
}
