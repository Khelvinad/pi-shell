const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const scope = {};
vm.createContext(scope);
vm.runInContext(fs.readFileSync("config/quickshell/state/AlloyRules.js", "utf8").replace(/^\.pragma library\s*/, ""), scope);
const r = {trigger:"recording",condition:"battery",action:"quiet",enabled:true};
const state = {recording:true,powerKnown:true,plugged:false};
assert.equal(scope.evaluate([r],state,false).quiet,true);
assert.equal(scope.evaluate([r],{...state,plugged:true},false).quiet,false);
assert.equal(scope.evaluate([r],{...state,powerKnown:false},false).quiet,false);
assert.equal(scope.evaluate([r],state,true).quiet,false);
assert.equal(scope.evaluate([{...r,enabled:false}],state,false).quiet,false);
assert.equal(scope.sanitize([r,r,{...r,action:"exec"}]).length,1);
assert.equal(scope.evaluate([{trigger:"always",condition:"any",action:"economyWave"}],{},false).economyWave,true);
for (const trigger of ["camera","microphone","media"]) {
    const rule = {trigger,condition:"any",action:"quiet"};
    assert.equal(scope.evaluate([rule],{[trigger]:true},false).quiet,true);
    assert.equal(scope.evaluate([rule],{[trigger]:false},false).quiet,false);
}
console.log("Alloy automation policy tests passed.");
