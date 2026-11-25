.pragma library
// App icon tile shapes and the glyph fit inside each: [scale, dx, dy] relative to the tile
var shapes = ["Circle", "Square", "Slanted", "Arch", "Fan", "Triangle", "Diamond", "ClamShell", "Pentagon",
    "Sunny", "VerySunny", "Cookie4Sided", "Cookie6Sided", "Cookie7Sided", "Cookie9Sided", "Cookie12Sided",
    "Clover8Leaf", "Burst", "SoftBurst", "SoftBoom", "Flower", "Bun"];

var fit = {
    Circle: [1, 0, 0], Square: [1.04, 0, 0], Slanted: [0.95, 0, 0], Arch: [0.95, 0, 0.03], Fan: [0.9, -0.03, 0.03],
    Triangle: [0.68, 0, 0.1], Diamond: [0.78, 0, 0], ClamShell: [0.95, 0, 0], Pentagon: [0.9, 0, 0.03],
    Sunny: [0.92, 0, 0], VerySunny: [0.84, 0, 0], Cookie4Sided: [0.96, 0, 0], Cookie6Sided: [0.95, 0, 0],
    Cookie7Sided: [0.93, 0, 0], Cookie9Sided: [0.93, 0, 0], Cookie12Sided: [0.93, 0, 0], Clover8Leaf: [0.88, 0, 0],
    Burst: [0.8, 0, 0], SoftBurst: [0.88, 0, 0], SoftBoom: [0.84, 0, 0], Flower: [0.88, 0, 0], Bun: [0.95, 0, 0]
};

function valid(s) { return shapes.indexOf(s) >= 0; }
function glyphFit(s) { return fit[s] || fit.Circle; }
