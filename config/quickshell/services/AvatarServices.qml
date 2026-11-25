import QtQuick
import Quickshell
import Quickshell.Io

// Profile photo: crops an image square into ~/.face, or a staged file for a new account
Item {
    id: avs
    visible: false
    property bool busy: avProc.running
    property string lastError: ""
    readonly property string stagedFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-new-account-face.png"
    property string stagedPath: ""
    property int stagedRev: 0
    property bool _toStage: false

    readonly property string _script:
        "set -u; DEST=\"${4:-$HOME/.face}\"; MODE=\"$1\"; SRC=\"${2:-}\"\n" +
        "if [ \"$MODE\" = clear ]; then rm -f \"$DEST\"; echo OK; exit 0; fi\n" +
        "if [ \"$MODE\" = pick ]; then\n" +
        "  command -v zenity >/dev/null 2>&1 || { echo NOPICKER; exit 0; }\n" +
        "  SRC=$(zenity --file-selection --title=\"$3\" --filename=\"$HOME/Pictures/\" " +
        "--file-filter=\"$3 | *.png *.jpg *.jpeg *.webp *.gif *.bmp *.PNG *.JPG *.JPEG *.WEBP\" 2>/dev/null) || { echo CANCEL; exit 0; }\n" +
        "fi\n" +
        "[ -f \"$SRC\" ] || { echo FAIL; exit 0; }\n" +
        "if command -v magick >/dev/null 2>&1; then\n" +
        "  magick \"$SRC[0]\" -auto-orient -resize '512x512^' -gravity center -extent 512x512 \"png:$DEST.tmp\" 2>/dev/null || { rm -f \"$DEST.tmp\"; echo FAIL; exit 0; }\n" +
        "else cp -f \"$SRC\" \"$DEST.tmp\" || { echo FAIL; exit 0; }; fi\n" +
        "mv -f \"$DEST.tmp\" \"$DEST\" && echo OK\n"

    function _run(args, stage) {
        if (avProc.running) return;
        lastError = "";
        _toStage = !!stage;
        avProc.command = ["bash", "-c", _script, "qs-avatar"].concat(args, stage ? [stagedFile] : []);
        avProc.running = true;
    }
    function _src(path) { return decodeURIComponent(String(path).replace(/^file:\/\//, "")); }
    function pick() { _run(["pick", "", tr("acc_pick_title")]); }
    function setFrom(path) { _run(["set", _src(path), ""]); }
    function clear() { _run(["clear"]); }
    function stagePick() { _run(["pick", "", tr("acc_pick_title")], true); }
    function stageFrom(path) { _run(["set", _src(path), ""], true); }
    function clearStaged() { _run(["clear", "", ""], true); }

    Process {
        id: avProc
        stdout: SplitParser {
            onRead: (line) => {
                var t = line.trim();
                if (t === "OK" && avs._toStage) { avs.stagedPath = avProc.command[4] === "clear" ? "" : avs.stagedFile; avs.stagedRev++; }
                else if (t === "OK") globalState.userAvatarRev++;
                else if (t === "NOPICKER") avs.lastError = tr("acc_no_picker");
                else if (t === "FAIL") avs.lastError = tr("acc_failed");
            }
        }
    }
}
