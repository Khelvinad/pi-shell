.pragma library

// Expands ~ and file:// and resolves . and .. against base
function expandPath(t, base, home) {
    t = (t || "").trim();
    if (t === "") return base;
    if (t === "~") return home;
    if (t.indexOf("~/") === 0) return home + t.substring(1);
    if (t.indexOf("file://") === 0) {
        try { t = decodeURIComponent(t.substring(7)); } catch (e) { t = t.substring(7); }
    }
    if (t.charAt(0) !== "/") t = (base === "/" ? "" : base) + "/" + t;
    var out = [];
    t.split("/").forEach(function (seg) {
        if (seg === "" || seg === ".") return;
        if (seg === "..") out.pop(); else out.push(seg);
    });
    return "/" + out.join("/") + (t.length > 1 && t.charAt(t.length - 1) === "/" ? "/" : "");
}

function escHtml(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\t/g, "    ").replace(/ /g, "&nbsp;");
}

function fileIcon(name) {
    var n = name.toLowerCase(), k = n.lastIndexOf(".");
    var e = k > 0 ? n.substring(k + 1) : "";
    if (["md", "markdown", "txt", "rst", "org", "tex", "log"].indexOf(e) >= 0) return "description";
    if (["json", "yaml", "yml", "toml", "ini", "conf", "cfg", "xml", "csv"].indexOf(e) >= 0) return "data_object";
    if (["sh", "bash", "zsh", "fish"].indexOf(e) >= 0) return "terminal";
    if (["html", "htm", "css", "scss"].indexOf(e) >= 0) return "html";
    if (e !== "") return "code";
    return "draft";
}
