//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import "ui"
import "theme"
import "i18n"

// Login greeter under greetd: rebuilds the shell's ui/ + theme/ context from each user's exported theme
ShellRoot {
    id: root
    readonly property string dataDir: Quickshell.env("IRIDIUM_GREETER_DATA") || "/var/lib/iridium-greeter"

    GreeterState { id: globalState }
    GreeterRoles { id: greeterRoles }
    ShellPalette { id: pal; gs: globalState; roles: greeterRoles }
    M3Theme { id: m3; gs: globalState; colors: pal }
    M3Shapes { id: m3shp }
    I18n { id: i18n; language: globalState.language }
    function tr(key) { return i18n.tr(key); }
    function ga(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function containerDark(c) { return globalState.colorMode === "light" ? c : Qt.darker(c, 1.85); }

    QtObject {
        id: greeter
        property var users: []               // [{ name, real }]
        property string user: ""
        property string lastUser: ""
        property bool menuOpen: false
        property bool sessionMenuOpen: false
        // [{ type: "wayland"|"x11", id: "wayland/hyprland.desktop", name, exec, desktops, iridium }]
        property var sessions: []
        property string sessionId: ""
        property string savedSessionId: ""     // users's last session (sessions/<user>), "" = none yet
        readonly property var session: {
            for (var i = 0; i < sessions.length; i++) if (sessions[i].id === sessionId) return sessions[i];
            return null;
        }
        property bool revealed: false
        property bool capsLock: false
        // idle | checking | failed | starting | error
        property string phase: "idle"
        property string _pw: ""
        signal loginFailed()

        readonly property string userDir: user !== "" ? root.dataDir + "/users/" + user : ""
        readonly property string wallpaper: user !== "" && themeFile.loaded ? userDir + "/wallpaper.jpg" : ""
        readonly property string avatarPath: userDir !== "" ? userDir + "/avatar" : ""
        readonly property string displayName: {
            for (var i = 0; i < users.length; i++) if (users[i].name === user) return users[i].real;
            return user;
        }

        function pickInitial() {
            if (users.length === 0) return;
            var want = lastUser;
            for (var i = 0; i < users.length; i++) if (users[i].name === want) { selectUser(want); return; }
            selectUser(users[0].name);
        }
        // the user's last session, else the one that starts the shell (start-hyprland), else the first
        function resolveSession() {
            if (sessions.length === 0) return;
            var i;
            for (i = 0; i < sessions.length; i++) if (sessions[i].id === savedSessionId) { sessionId = savedSessionId; return; }
            for (i = 0; i < sessions.length; i++) if (/start-hyprland/.test(sessions[i].exec)) { sessionId = sessions[i].id; return; }
            for (i = 0; i < sessions.length; i++) if (sessions[i].iridium) { sessionId = sessions[i].id; return; }
            sessionId = sessions[0].id;
        }
        function selectSession(id) { sessionMenuOpen = false; sessionId = id; }
        function selectUser(name) {
            menuOpen = false;
            sessionMenuOpen = false;
            if (name === user) return;
            if (phase === "checking") Greetd.cancelSession();
            phase = "idle";
            user = name;
        }
        function login(pw) {
            if (user === "" || phase === "checking" || phase === "starting") return;
            _pw = pw;
            phase = "checking";
            Greetd.createSession(user);
        }
        function fail(kind) {
            _pw = "";
            phase = kind;
            loginFailed();          // Quickshell cancels the greetd session itself
        }
        function checkCaps() { if (!capsProc.running) capsProc.running = true; }
    }

    // users: regular accounts from /etc/passwd
    FileView {
        id: passwdFile
        path: "/etc/passwd"
        onLoaded: {
            var out = [];
            text().split("\n").forEach(function (l) {
                var f = l.split(":");
                if (f.length < 7) return;
                var uid = parseInt(f[2]);
                if (isNaN(uid) || uid < 1000 || uid >= 60000) return;
                if (/(nologin|false)$/.test(f[6])) return;
                var real = (f[4] || "").split(",")[0].trim();
                out.push({ name: f[0], real: real !== "" ? real : f[0] });
            });
            greeter.users = out;
            greeter.pickInitial();
        }
    }
    FileView {
        id: lastUserFile
        path: root.dataDir + "/last-user"
        onLoaded: { greeter.lastUser = text().trim(); greeter.pickInitial(); }
        onLoadFailed: greeter.pickInitial()
    }

    // sessions: runnable /usr/share/wayland-sessions (+ xsessions when startx exists)
    Process {
        id: sessionScan
        running: true
        property var _acc: []
        command: ["bash", "-c",
            "for t in wayland x11; do\n" +
            "  if [ $t = wayland ]; then d=/usr/share/wayland-sessions; else d=/usr/share/xsessions; command -v startx >/dev/null || continue; fi\n" +
            "  for f in \"$d\"/*.desktop; do [ -f \"$f\" ] || continue\n" +
            "    awk -v t=$t -v id=\"$t/${f##*/}\" -F= '/^\\[/{sec=$0;next} sec!=\"[Desktop Entry]\"{next}" +
            " $1==\"Name\"&&name==\"\"{name=substr($0,6)} $1==\"Exec\"{ex=substr($0,6)} $1==\"TryExec\"{te=substr($0,9)}" +
            " $1==\"DesktopNames\"{dn=substr($0,14)} ($1==\"NoDisplay\"||$1==\"Hidden\")&&$2==\"true\"{hide=1}" +
            " END{if(!hide&&ex!=\"\")printf \"%s\\037%s\\037%s\\037%s\\037%s\\037%s\\n\",t,id,name,ex,dn,te}' \"$f\"\n" +
            "  done\n" +
            "done | while IFS=$'\\037' read -r t id name ex dn te; do\n" +
            "  bin=${te:-${ex%% *}}; command -v \"$bin\" >/dev/null 2>&1 || continue\n" +
            "  printf '%s\\037%s\\037%s\\037%s\\037%s\\n' \"$t\" \"$id\" \"$name\" \"$ex\" \"$dn\"\n" +
            "done"]
        stdout: SplitParser {
            onRead: (line) => {
                var f = line.split("\u001f");
                if (f.length < 5) return;
                sessionScan._acc.push({ type: f[0], id: f[1], name: f[2] || f[1], exec: f[3], desktops: f[4],
                                        iridium: /(^|;)Hyprland(;|$)/.test(f[4]) || /start-hyprland/.test(f[3]) });
            }
        }
        onExited: { greeter.sessions = _acc; greeter.resolveSession(); }
    }
    FileView {
        id: lastSessionFile
        path: greeter.user !== "" ? root.dataDir + "/sessions/" + greeter.user : ""
        onLoaded: { greeter.savedSessionId = text().trim(); greeter.resolveSession(); }
        onLoadFailed: { greeter.savedSessionId = ""; greeter.resolveSession(); }
    }

    // per-user theme exported by that user's last session
    FileView {
        id: themeFile
        property bool loaded: false
        path: greeter.userDir !== "" ? greeter.userDir + "/theme.json" : ""
        onPathChanged: loaded = false
        onLoaded: {
            try {
                var t = JSON.parse(text());
                globalState.apply(t.gs);
                greeterRoles.apply(t.palette);
                loaded = true;
            } catch (e) { console.warn("[greeter] bad theme.json:", e); }
            revealTimer.restart();
        }
        onLoadFailed: { globalState.reset(); greeterRoles.reset(); revealTimer.restart(); }
    }
    // fade the UI in once the first theme is applied (or known missing): no palette flash
    Timer { id: revealTimer; interval: 60; onTriggered: greeter.revealed = true }
    Timer { interval: 1500; running: true; onTriggered: greeter.revealed = true }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(echoResponse ? "" : greeter._pw);
        }
        function onAuthFailure(message) { greeter.fail("failed"); }
        function onError(error) { console.warn("[greeter] greetd:", error); greeter.fail("error"); }
        function onReadyToLaunch() {
            greeter._pw = "";
            greeter.phase = "starting";
            lastUserWriter.running = true;
        }
    }
    Process {
        // remember who logged in last + their session (the greeter owns dataDir), then hand over
        id: lastUserWriter
        command: ["sh", "-c", "printf '%s\\n' \"$1\" > \"$2/last-user.tmp\" && mv -f \"$2/last-user.tmp\" \"$2/last-user\"; " +
                  "mkdir -p \"$2/sessions\" && printf '%s\\n' \"$3\" > \"$2/sessions/$1\"; true",
                  "sh", greeter.user, root.dataDir, greeter.sessionId]
        onExited: root.launchSession()
    }
    function launchSession() {
        var s = greeter.session || { type: "wayland", id: "wayland/hyprland.desktop", exec: "start-hyprland", desktops: "Hyprland" };
        var exec = s.exec.replace(/%[a-zA-Z]/g, "").trim();
        // greetd runs argv through sh, so pass plain words (nested sh -c loses quoting); startx needs /usr/bin/env
        var words = exec.split(/\s+/);
        var cmd = s.type === "x11" ? ["startx", "/usr/bin/env"].concat(words) : words;
        var desktops = s.desktops.replace(/;+$/, "").replace(/;/g, ":");
        var name = s.id.replace(/^.*\//, "").replace(/\.desktop$/, "");
        Greetd.launch(cmd, ["XDG_SESSION_TYPE=" + (s.type === "x11" ? "x11" : "wayland"),
                            "XDG_CURRENT_DESKTOP=" + (desktops !== "" ? desktops : name),
                            "XDG_SESSION_DESKTOP=" + name], true);
    }
    Process {
        id: capsProc
        command: ["sh", "-c", "hyprctl devices -j 2>/dev/null | jq -r '[.keyboards[] | select(.main)][0].capsLock // false'"]
        stdout: SplitParser { onRead: (line) => greeter.capsLock = line.trim() === "true" }
    }

    Variants {
        model: Quickshell.screens
        GreeterWindow {
            required property var modelData
            screen: modelData
            primary: modelData === Quickshell.screens[0]
        }
    }
}
