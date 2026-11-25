import QtQuick
import Quickshell.Io

// Area screenshot (grim + slurp), fired by selectCaptureTrigger
Item {
    id: screenshotBackend

    property int trigger: 0
    onTriggerChanged: screenshotSelectProcess.running = true

    Process {
        id: screenshotSelectProcess
        command: ["hyprctl", "dispatch",
            "hl.dsp.exec_cmd([[mkdir -p ~/screenshots; FILE=~/screenshots/$(date +%Y%m%d_%H%M%S).png; if grim -g \"$(slurp)\" \"$FILE\"; then notify-send \"Screenshot saved\" \"$FILE\" -t 2000; fi]])"]
        running: false
        onRunningChanged: console.log("[SS] running =", running)
        stdout: SplitParser {
            onRead: (line) => console.log("[SS] stdout:", line)
        }
        stderr: SplitParser {
            onRead: (line) => console.log("[SS] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[SS] hyprctl dispatch exited, exitCode =", exitCode, " exitStatus =", exitStatus);
        }
    }
}
