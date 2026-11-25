.pragma library

function baseName(p) {
    if (!p) return "";
    if (p === "/") return "/";
    var s = p.replace(/\/+$/, "");
    return s.substring(s.lastIndexOf("/") + 1);
}

function dirName(p) {
    var s = (p || "").replace(/\/+$/, "");
    var i = s.lastIndexOf("/");
    return i <= 0 ? "/" : s.substring(0, i);
}

function prettyPath(p, home) {
    if (home && (p === home || (p || "").indexOf(home + "/") === 0)) return "~" + p.substring(home.length);
    return p;
}
