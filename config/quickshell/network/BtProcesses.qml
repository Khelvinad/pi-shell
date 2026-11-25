import QtQuick
import Quickshell.Io

Item {
    id: btProcs
    property alias netBluetoothRadioWatchdog: netBluetoothRadioWatchdog
    property alias netBluetoothRadioProcess: netBluetoothRadioProcess
    property alias btAudioRouteProcess: btAudioRouteProcess
    required property var networkBackend
    Process {
        id: btProcess
        command: ["bash", "-c", "command -v bluetoothctl >/dev/null 2>&1 || { printf 'none\\tno'; exit 0; }; " + "ctl=$(bluetoothctl show 2>/dev/null); " + "if [ -z \"$ctl\" ]; then printf 'none\\tno'; exit 0; fi; " + "pw=$(printf '%s\\n' \"$ctl\" | awk -F': ' '/Powered:/{print $2}'); " + "printf 'hw\\t%s' \"${pw:-no}\""]
        running: true
        stdout: SplitParser {
            onRead: line => {
                var parts = line.split("\t");
                if (parts.length >= 2) {
                    networkBackend.globalState.netBluetoothHw = parts[0].trim() === "hw";
                    networkBackend.globalState.netBluetoothEnabled = parts[1].trim() === "yes";
                    networkBackend.globalState.btRadioBusy = false;
                    networkBackend.globalState.btPendingOn = -1;
                }
            }
        }
    }
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: btProcess.running = true
    }

    Process {
        id: netBluetoothRadioProcess
        property bool enabling: true
        command: ["bash", "-c", "bluetoothctl power " + (netBluetoothRadioProcess.enabling ? "on" : "off") + " >/dev/null 2>&1; " + "printf 'BT_RADIO_CODE:%s\\n' \"$?\""]
        running: false
        stdout: SplitParser {
            onRead: line => {
                console.log("[BT-RADIO] stdout:", line);
                var m = line.match(/^BT_RADIO_CODE:(\d+)$/);
                if (!m)
                    return;
                console.log("[BT-RADIO] result code =", m[1], "enabling =", netBluetoothRadioProcess.enabling);
                btProcess.running = true;
                if (netBluetoothRadioProcess.enabling) {
                    if (networkBackend.globalState.btDevicesViewOpen) {
                        btCtlProcess.running = false;
                        btCtlProcess.running = true;
                    }
                } else {
                    networkBackend.btPairedModel.clear();
                    networkBackend.btAvailableModel.clear();
                }
            }
        }
        stderr: SplitParser {
            onRead: line => console.log("[BT-RADIO] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[BT-RADIO] process exited. exitCode =", exitCode, "exitStatus =", exitStatus);
            networkBackend.globalState.btRadioBusy = false;
            netBluetoothRadioWatchdog.stop();
            btProcess.running = true;
        }
    }

    Timer {
        id: netBluetoothRadioWatchdog
        interval: 8000
        repeat: false
        onTriggered: {
            if (netBluetoothRadioProcess.running)
                netBluetoothRadioProcess.running = false;
        }
    }

    Process {
        id: btAudioRouteProcess
        property string mac: ""
        command: ["bash", "-c", "command -v pw-dump >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 && command -v pw-link >/dev/null 2>&1 || exit 0; " + "MAC=" + JSON.stringify(btAudioRouteProcess.mac) + "; " + "TARGET_ID=\"\"; TARGET_NAME=\"\"; DUMP=\"\"; " +
            // Wait for bluetooth first; ALSA is only the last resort
            "for i in 1 2 3 4 5 6 7 8; do " + "  DUMP=$(pw-dump 2>/dev/null); " + "  if [ -n \"$MAC\" ]; then " + "    TARGET_ID=$(echo \"$DUMP\" | jq -r --arg a \"$MAC\" '.[] | select(.info.props.\"media.class\"==\"Audio/Sink\" and (.info.props.\"api.bluez5.address\"==$a)) | .id' | head -1); " + "  fi; " + "  [ -z \"$TARGET_ID\" ] && TARGET_ID=$(echo \"$DUMP\" | jq -r '.[] | select(.info.props.\"media.class\"==\"Audio/Sink\" and (.info.props.\"api.bluez5.address\"!=null)) | .id' | head -1); " + "  [ -n \"$TARGET_ID\" ] && break; " +
            "  [ -z \"$MAC\" ] && [ \"$i\" -ge 2 ] && break; " + "  sleep 0.5; " + "done; " + "if [ -z \"$TARGET_ID\" ]; then " + "  DUMP=$(pw-dump 2>/dev/null); " +
            "  TARGET_ID=$(echo \"$DUMP\" | jq -r '[.[] | select(.info.props.\"media.class\"==\"Audio/Sink\" and (.info.props.\"api.alsa.path\"!=null))] | sort_by(-((.info.props.\"priority.session\"|tonumber?) // 0)) | .[0].id // empty'); " + "fi; " + "if [ -z \"$TARGET_ID\" ]; then echo 'AUDIO_ROUTE:no-sink-found'; exit 0; fi; " + "TARGET_NAME=$(echo \"$DUMP\" | jq -r --arg id \"$TARGET_ID\" '.[] | select(.type==\"PipeWire:Interface:Node\" and (.id|tostring)==$id) | .info.props.\"node.name\"' | head -1); " +
            // The EQ smart filter follows the default sink, so making the device default is all the routing needed
            "rm -f \"$HOME/.cache/qs-eq-hw-sink\" \"$HOME/.cache/qs-eq-hw-sink-name\"; " +
            "[ -n \"$TARGET_NAME\" ] && pactl set-default-sink \"$TARGET_NAME\" >/dev/null 2>&1 && pactl set-sink-mute \"$TARGET_NAME\" 0 >/dev/null 2>&1; " +
            "echo \"AUDIO_ROUTE:default=$TARGET_NAME\""]
        running: false
        stdout: SplitParser {
            onRead: line => console.log("[BT-AUDIO-ROUTE]", line)
        }
        stderr: SplitParser {
            onRead: line => console.log("[BT-AUDIO-ROUTE] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[BT-AUDIO-ROUTE] process exited. exitCode =", exitCode, "exitStatus =", exitStatus);
        }
    }

    Process {
        id: btDiagProcess
        command: ["bash", "-c", "echo '[BT-DIAG] ---- bluetooth diagnostics ----'; " + "echo \"[BT-DIAG] which bluetoothctl: $(command -v bluetoothctl || echo NO_ENCONTRADO)\"; " + "echo \"[BT-DIAG] which stdbuf: $(command -v stdbuf || echo NO_ENCONTRADO)\"; " + "bluetoothctl --version 2>&1 | sed 's/^/[BT-DIAG] version: /'; " + "echo \"[BT-DIAG] systemctl is-active bluetooth: $(systemctl is-active bluetooth 2>&1)\"; " + "echo \"[BT-DIAG] usuario en grupo lp/bluetooth? $(groups 2>&1)\"; " + "echo '[BT-DIAG] rfkill (soft/hard block is a VERY common cause):'; rfkill list bluetooth 2>&1 | sed 's/^/[BT-DIAG]   /'; " + "echo '[BT-DIAG] bluetoothctl list:'; bluetoothctl list 2>&1 | sed 's/^/[BT-DIAG]   /'; " + "echo '[BT-DIAG] bluetoothctl show:'; bluetoothctl show 2>&1 | sed 's/^/[BT-DIAG]   /'; " + "echo '[BT-DIAG] ---- end of diagnostics ----'"]
        running: true
        stdout: SplitParser {
            onRead: line => console.log(line)
        }
        stderr: SplitParser {
            onRead: line => console.log("[BT-DIAG] stderr:", line)
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: false
        onTriggered: {
            btAudioRouteProcess.mac = "";
            btAudioRouteProcess.running = false;
            btAudioRouteProcess.running = true;
        }
    }
}
