.pragma library
// Pure bounded rules. Actions are temporary derived policy, never shell commands.
var triggers = ["recording", "gaming", "lowBattery", "focus", "always", "camera", "microphone", "media"];
var conditions = ["any", "ac", "battery"];
var actions = ["quiet", "economyWave"];

function sanitize(input) {
    if (!Array.isArray(input)) return [];
    var out = [];
    for (var i = 0; i < input.length && out.length < 24; ++i) {
        var r = input[i];
        if (!r || triggers.indexOf(r.trigger) < 0 || conditions.indexOf(r.condition) < 0 || actions.indexOf(r.action) < 0) continue;
        if (out.some(function(o) { return o.trigger === r.trigger && o.condition === r.condition && o.action === r.action; })) continue;
        out.push({trigger: r.trigger, condition: r.condition, action: r.action, enabled: r.enabled !== false});
    }
    return out;
}
function evaluate(input, state, paused) {
    var result = {quiet: false, economyWave: false};
    if (paused) return result;
    sanitize(input).forEach(function(r) {
        if (!r.enabled || (r.trigger !== "always" && state[r.trigger] !== true)) return;
        if (r.condition === "ac" && (!state.powerKnown || !state.plugged)) return;
        if (r.condition === "battery" && (!state.powerKnown || state.plugged)) return;
        result[r.action] = true;
    });
    return result;
}
