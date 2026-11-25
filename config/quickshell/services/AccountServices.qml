import QtQuick
import Quickshell
import Quickshell.Io

// Accounts: own password, admin membership, create and remove (pkexec scripts)
Item {
    id: acs
    visible: false
    readonly property string _dir: Quickshell.env("HOME") + "/.config/quickshell/scripts/"
    property var users: []
    property string adminGroup: "wheel"
    readonly property int adminCount: users.filter(function(u) { return u.admin; }).length

    property bool pwBusy: pwProc.running
    property var pwResult: null              // {ok, error: auth|weak|other, msg}
    property string busyUser: ""             // user an admin action is running for
    property string actionError: ""
    property string actionErrorUser: ""

    // New account: state of the running scripts/account_create.sh
    readonly property bool createBusy: createProc.running
    property string createStep: ""           // user|password|folders|avatar|shell|paths|links|theme
    property var createResult: null          // {ok, name, error, warnings}
    property var _createWarn: []
    property string _createErr: ""
    property string _createName: ""
    function nameTaken(name) { return !!_user(name); }

    function createUser(o) {
        if (createProc.running || actProc.running || !_nameRe.test(o.name) || /[:,\n]/.test(o.real)) return;
        createResult = null; createStep = ""; _createWarn = []; _createErr = ""; _createName = o.name;
        createProc.command = ["pkexec", "/usr/bin/bash", acs._dir + "account_create.sh", o.name, o.real,
            o.admin ? "1" : "0", o.inject ? "1" : "0", o.avatar || ""];
        createProc.running = true;
        createProc.write(o.password + "\n");
    }

    function refresh() { if (!listProc.running) listProc.running = true; }

    function changePassword(current, next) {
        if (pwProc.running) return;
        pwResult = null;
        pwProc.running = true;
        pwProc.write(JSON.stringify({ current: current, new: next }) + "\n");
    }

    readonly property var _nameRe: /^[a-z_][a-z0-9_-]*\$?$/
    function _user(name) {
        for (var i = 0; i < users.length; i++) if (users[i].name === name) return users[i];
        return null;
    }
    // Never act on yourself, and never leave the system without an admin
    function canManage(name) { var u = _user(name); return !!u && !u.self; }
    function canDemote(name) { var u = _user(name); return canManage(name) && u.admin && adminCount > 1; }

    function _root(name, cmd) {
        if (actProc.running || !_nameRe.test(name)) return;
        busyUser = name; actionError = ""; actionErrorUser = "";
        actProc.command = ["pkexec"].concat(cmd);
        actProc.running = true;
    }
    function setAdmin(name, on) {
        if (!canManage(name) || adminGroup === "" || (!on && !canDemote(name))) return;
        _root(name, ["gpasswd", on ? "-a" : "-d", name, adminGroup]);
    }
    function deleteUser(name, removeFiles) {
        if (!canManage(name)) return;
        _root(name, ["/usr/bin/bash", "-c",
            "userdel " + (removeFiles ? "-r " : "") + "-- \"$1\" || exit $?; rm -rf -- \"/var/lib/iridium-greeter/users/$1\"",
            "qs-userdel", name]);
    }

    Process {
        id: listProc
        command: ["python3", acs._dir + "account_users.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(this.text);
                    acs.users = d.users || [];
                    acs.adminGroup = d.adminGroup || "";
                } catch (e) {}
            }
        }
    }

    Process {
        id: pwProc
        command: ["python3", acs._dir + "account_passwd.py"]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: (line) => {
                try { acs.pwResult = JSON.parse(line); }
                catch (e) { acs.pwResult = { ok: false, error: "other", msg: line }; }
            }
        }
        onExited: if (acs.pwResult === null) acs.pwResult = { ok: false, error: "other", msg: "" }
    }

    Process {
        id: createProc
        stdinEnabled: true
        stdout: SplitParser {
            onRead: (line) => {
                var m = /^(STEP|WARN|ERR|DONE)\s?(\S*)\s?(.*)$/.exec(line.trim());
                if (!m) return;
                if (m[1] === "STEP") acs.createStep = m[2];
                else if (m[1] === "WARN") acs._createWarn = acs._createWarn.concat([(m[2] + " " + m[3]).trim()]);
                else if (m[1] === "ERR") acs._createErr = m[2];
            }
        }
        onExited: (code) => {
            var err = code === 126 ? "cancelled" : code === 127 ? "denied" : code !== 0 ? (acs._createErr || "other") : "";
            acs.createResult = { ok: code === 0, name: acs._createName, error: err, warnings: acs._createWarn };
            acs.createStep = "";
            acs.refresh();
        }
    }

    Process {
        id: actProc
        stderr: StdioCollector { id: actErr }
        onExited: (code) => {
            if (code === 126) acs.actionError = tr("acc_err_cancelled");
            else if (code === 127) acs.actionError = tr("acc_err_denied");
            else if (code !== 0) acs.actionError = (actErr.text.trim().split("\n").pop() || tr("acc_failed"));
            acs.actionErrorUser = code === 0 ? "" : acs.busyUser;
            acs.busyUser = "";
            acs.refresh();
        }
    }
}
