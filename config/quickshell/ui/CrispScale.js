.pragma library
// On-screen scale of an item (own and ancestors' scale × DPR), to size layer / Canvas textures sharply
function of(item) {
    var s = 1;
    for (var it = item; it; it = it.parent) {
        if (typeof it.scale === "number" && it.scale > 0) s *= it.scale;
    }
    var dpr = 1;
    try { if (item && item.Window && item.Window.window) dpr = item.Window.window.devicePixelRatio || 1; } catch (e) {}
    // exact ratio: the texture maps 1:1 onto screen pixels (no resampling blur)
    return Math.max(1, s * dpr);
}
