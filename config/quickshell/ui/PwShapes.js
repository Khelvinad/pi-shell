.pragma library
.import "SvgPaths.js" as SvgPaths
// Password "dots": the lockscreen's shapes (100x100 paths) + a shuffled bag that never repeats back to back

var defs = [
    { name: "Circle",         rot: 0,  scaleAmt: 1.0,  path: "M50,5 A45,45 0 1,0 50,95 A45,45 0 1,0 50,5 Z" },
    { name: "Square",         rot: 0,  scaleAmt: 1.0,  path: "M32,10 L68,10 Q90,10 90,32 L90,68 Q90,90 68,90 L32,90 Q10,90 10,68 L10,32 Q10,10 32,10 Z" },
    { name: "Arch",           rot: 0,  scaleAmt: 1.0,  path: SvgPaths.arch },
    { name: "Fan",            rot: 0,  scaleAmt: 1.0,  path: "M15,73 L15,25 Q15,15 24.97,15.71 A70,70 0 0,1 84.29,75.04 Q85,85 75,85 L27,85 Q15,85 15,73 Z" },
    { name: "Pill",           rot: 45, scaleAmt: 1.0,  path: "M35,15 L65,15 A35,35 0 0,1 65,85 L35,85 A35,35 0 0,1 35,15 Z" },
    { name: "Triangle",       rot: 0,  scaleAmt: 1.18, path: "M59.15,25.84 L82.42,66.16 Q91.57,82.00 73.28,82.00 L26.72,82.00 Q8.43,82.00 17.58,66.16 L40.85,25.84 Q50.00,10.00 59.15,25.84 Z" },
    { name: "Diamond",        rot: 0,  scaleAmt: 1.18, path: "M62.88,16.88 L83.12,37.12 Q96.00,50.00 83.12,62.88 L62.88,83.12 Q50.00,96.00 37.12,83.12 L16.88,62.88 Q4.00,50.00 16.88,37.12 L37.12,16.88 Q50.00,4.00 62.88,16.88 Z" },
    { name: "Pentagon",       rot: 0,  scaleAmt: 1.0,  path: SvgPaths.pentagon },
    { name: "Gem",            rot: 90, scaleAmt: 1.3,  path: "M55.60,9.60 L72.40,20.40 Q78.00,24.00 78.00,34.40 L78.00,65.60 Q78.00,76.00 72.40,79.60 L55.60,90.40 Q50.00,94.00 44.40,90.40 L27.60,79.60 Q22.00,76.00 22.00,65.60 L22.00,34.40 Q22.00,24.00 27.60,20.40 L44.40,9.60 Q50.00,6.00 55.60,9.60 Z" },
    { name: "Flower",         rot: 0,  scaleAmt: 1.2,  path: SvgPaths.flower },
    { name: "4-Sided Cookie", rot: 0,  scaleAmt: 1.0,  path: "M55.73,12.07 L63.36,22.84 Q69.09,30.91 77.16,36.64 L87.93,44.27 Q96.00,50.00 87.93,55.73 L77.16,63.36 Q69.09,69.09 63.36,77.16 L55.73,87.93 Q50.00,96.00 44.27,87.93 L36.64,77.16 Q30.91,69.09 22.84,63.36 L12.07,55.73 Q4.00,50.00 12.07,44.27 L22.84,36.64 Q30.91,30.91 36.64,22.84 L44.27,12.07 Q50.00,4.00 55.73,12.07 Z" },
    { name: "Arrow",          rot: 0,  scaleAmt: 1.18, path: "M59.15,25.84 L82.42,66.16 Q91.57,82.00 73.28,82.00 Q50,74 26.72,82.00 Q8.43,82.00 17.58,66.16 L40.85,25.84 Q50.00,10.00 59.15,25.84 Z" }
];

// state: { bag: [], last: -1 } kept by the caller; returns the next shape index
function draw(state) {
    var n = defs.length, bag = state.bag.slice();
    if (bag.length === 0) {
        for (var i = 0; i < n; i++) bag.push(i);
        for (var j = bag.length - 1; j > 0; j--) {
            var k = Math.floor(Math.random() * (j + 1));
            var t = bag[j]; bag[j] = bag[k]; bag[k] = t;
        }
        if (n > 1 && bag[bag.length - 1] === state.last) {
            var w = Math.floor(Math.random() * (bag.length - 1));
            var u = bag[bag.length - 1]; bag[bag.length - 1] = bag[w]; bag[w] = u;
        }
    }
    var idx = bag.pop();
    state.bag = bag; state.last = idx;
    return idx;
}
