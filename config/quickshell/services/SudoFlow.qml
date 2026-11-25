import QtQuick
import Quickshell
import Quickshell.Io

// A sudo askpass request shaped like polkit's AuthFlow; the password is checked before reaching sudo
Item {
    id: sf
    visible: false
    property string reqId: ""
    property string cmd: ""
    property string app: ""
    property string prompt: ""
    property string user: ""
    signal finished()
    signal authenticationFailed()

    readonly property string fifo: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-askpass/" + reqId
    // "sudo -A pacman -S foo" → "pacman -S foo"
    readonly property string shownCmd: {
        var w = cmd.trim().split(/\s+/);
        if (w.length && /(^|\/)sudo$/.test(w[0])) {
            w.shift();
            while (w.length && w[0].charAt(0) === "-") {
                var o = w.shift();
                if (/^-[ugphCDrtT]$/.test(o) && w.length) w.shift();
            }
        }
        var t = w.join(" ");
        return t.length > 280 ? t.substring(0, 277) + "…" : t;
    }

    // AuthFlow-compatible surface
    readonly property string message: (app ? tr("pk_sudo_app").replace("%1", app) : tr("pk_sudo")) + (shownCmd ? "\n\n" + shownCmd : "")
    readonly property string actionId: "sudo" + (app ? " · " + app : "")
    readonly property string iconName: app
    readonly property var me: ({ string: user, displayName: (globalState.lockRealName || user), isGroup: false })
    readonly property var identities: [me]
    property var selectedIdentity: me
    property bool isResponseRequired: true
    property bool isCompleted: false
    readonly property bool responseVisible: false
    readonly property string inputPrompt: ""
    readonly property string supplementaryMessage: ""
    readonly property bool supplementaryIsError: false

    property string _pw: ""
    function submit(text) {
        if (!isResponseRequired || isCompleted) return;
        isResponseRequired = false;
        _pw = text;
        check.running = true;
    }
    function cancelAuthenticationRequest() {
        if (isCompleted) return;
        Quickshell.execDetached(["python3", Quickshell.shellDir + "/portal/askpass_reply.py", "--cancel", fifo]);
        isCompleted = true;
        finished();
    }

    Process {
        id: check
        command: ["python3", Quickshell.shellDir + "/portal/askpass_reply.py", sf.fifo]
        stdinEnabled: true
        onStarted: { write(sf._pw + "\n"); sf._pw = ""; }
        onExited: (code) => {
            if (sf.isCompleted) return;
            if (code === 0) { sf.isCompleted = true; sf.finished(); }
            else { sf.isResponseRequired = true; sf.authenticationFailed(); }
        }
    }
}
