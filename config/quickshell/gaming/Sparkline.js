.pragma library

function area(ctx, v, xs, step, yOf, baseY, gradTop, c0, c1) {
    ctx.beginPath();
    ctx.moveTo(xs, baseY);
    for (var i = 0; i < v.length; i++) ctx.lineTo(xs + i * step, yOf(Math.max(0, v[i])));
    ctx.lineTo(xs + (v.length - 1) * step, baseY);
    ctx.closePath();
    var g = ctx.createLinearGradient(0, gradTop, 0, baseY);
    g.addColorStop(0, c0);
    g.addColorStop(1, c1);
    ctx.fillStyle = g;
    ctx.fill();
}

function line(ctx, v, xs, step, yOf, color) {
    ctx.beginPath();
    for (var j = 0; j < v.length; j++) {
        var px = xs + j * step, py = yOf(Math.max(0, v[j]));
        if (j === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
    }
    ctx.lineWidth = 2;
    ctx.lineJoin = "round";
    ctx.strokeStyle = color;
    ctx.stroke();
}
