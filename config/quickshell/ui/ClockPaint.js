.pragma library

var GEAR_HANDS = [0.44, 0.115, 0.65, 0.095, 0.66, 0.075, 0.06, "round"];
var CIRCLE_HANDS = [0.52, 0.15, 0.78, 0.045, 0.84, 0.07, 0.08, ""];

function gearRadius(a, gearR) {
    var c = Math.cos(6 * a);
    return gearR * 0.88 + gearR * 0.14 * c * c;
}

function angles(h, m, s) {
    return [((h + m / 60) / 12) * Math.PI * 2 - Math.PI / 2, (m / 60) * Math.PI * 2 - Math.PI / 2, (s / 60) * Math.PI * 2 - Math.PI / 2];
}

function hand(ctx, cx, cy, ang, len, color, w, cap) {
    ctx.beginPath();
    ctx.moveTo(cx, cy);
    ctx.lineTo(cx + Math.cos(ang) * len, cy + Math.sin(ang) * len);
    ctx.strokeStyle = color;
    ctx.lineWidth = w;
    if (cap) ctx.lineCap = cap;
    ctx.stroke();
}

function dot(ctx, x, y, r, color) {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = color;
    ctx.fill();
}

// k: hour len/width, minute len/width, second orbit/radius, center radius, line cap; c: [hands, accent]
function hands(ctx, cx, cy, R, ang, k, c) {
    hand(ctx, cx, cy, ang[0], R * k[0], c[0], R * k[1], k[7]);
    hand(ctx, cx, cy, ang[1], R * k[2], c[1], R * k[3], k[7]);
    dot(ctx, cx + Math.cos(ang[2]) * R * k[4], cy + Math.sin(ang[2]) * R * k[4], R * k[5], c[0]);
    dot(ctx, cx, cy, R * k[6], c[1]);
}
