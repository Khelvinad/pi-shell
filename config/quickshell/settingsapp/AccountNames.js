.pragma library
// User-name helpers for the new-account form

function slug(real) {
    var s = String(real || "").toLowerCase();
    if (s.normalize) s = s.normalize("NFD").replace(/[̀-ͯ]/g, "");
    s = s.replace(/ñ/g, "n").replace(/\s+/g, "").replace(/[^a-z0-9_-]/g, "");
    s = s.replace(/^[^a-z_]+/, "");
    return s.substring(0, 32);
}

// "" when valid, else an i18n key
function problem(name, taken) {
    if (name === "") return "acc_new_err_empty";
    if (!/^[a-z_][a-z0-9_-]{0,31}$/.test(name)) return "acc_new_err_chars";
    if (taken || ["root", "bin", "daemon", "nobody", "greeter", "admin"].indexOf(name) >= 0) return "acc_new_err_taken";
    return "";
}
