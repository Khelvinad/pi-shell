.pragma library
.import "LandscapeGen.js" as Landscape
// Built-in shape scenes; each one is chosen through its snapshot file in ~/Wallpapers

var scenes = {
    sunset: { file: "iridium-scene-sunset.png", gen: Landscape, seed: 11, palette: "#3B2447" }
};
function idFromPath(path) {
    var name = (path || "").split("/").pop();
    for (var id in scenes) if (scenes[id].file === name) return id;
    return "";
}
function get(id) { return scenes[id] || null; }
function seedsEnv() {
    return Object.keys(scenes).filter(function(id) { return !!scenes[id].palette; })
        .map(function(id) { return scenes[id].file + "=" + scenes[id].palette; }).join(" ");
}
