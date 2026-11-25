import QtQuick
import Quickshell.Io

Item {
    id: wifiProcs
    property alias netWifiScanProcess: netWifiScanProcess
    property alias netWifiRadioWatchdog: netWifiRadioWatchdog
    property alias netWifiRadioProcess: netWifiRadioProcess
    property alias netWifiForgetProcess: netWifiForgetProcess
    property alias netWifiDisconnectProcess: netWifiDisconnectProcess
    property alias netWifiConnectProcess: netWifiConnectProcess
    property alias netProcess: netProcess
    required property var networkBackend
    Process {
        id: netProcess
        command: ["bash", "-c", "eth=$(nmcli -t -f type,state dev 2>/dev/null | awk -F: '$1==\"ethernet\" && $2==\"connected\"{found=1} END{print found+0}'); " + "wifi_hw=$(nmcli -t -f wifi radio 2>/dev/null | head -1); " + "wifi_act=$(nmcli -t -f active,signal,ssid dev wifi list --rescan no 2>/dev/null | awk '/^yes:/{sig=$0; sub(/^yes:/,\"\",sig); sub(/:.*/,\"\",sig); ss=$0; sub(/^yes:[0-9]*:/,\"\",ss); gsub(/\\\\:/,\":\",ss); print sig \"\\t\" ss; exit}'); " + "wifi_sig=${wifi_act%%$'\\t'*}; wifi_ssid=${wifi_act#*$'\\t'}; " + "conn=$(nmcli networking connectivity 2>/dev/null); " + "ip=$(ip route get 1.1.1.1 2>/dev/null | awk '/src/{print $7;exit}'); " + "printf '%s\\t%s\\t%s\\t%s\\t%s\\t%s' \"$eth\" \"${wifi_hw:-none}\" \"${wifi_ssid:-}\" \"${ip:-}\" \"${wifi_sig:--1}\" \"${conn:-unknown}\""]
        running: true
        stdout: SplitParser {
            onRead: line => {
                var parts = line.split("\t");
                if (parts.length >= 4) {
                    networkBackend.globalState.netEthCount = parseInt(parts[0]) || 0;
                    networkBackend.globalState.netWifiEnabled = parts[1].trim() === "enabled";
                    networkBackend.globalState.netWifiHw = parts[1].trim() !== "none";
                    networkBackend.globalState.netWifi = parts[2];
                    networkBackend.globalState.netIP = parts[3];
                    var sig = parseInt(parts[4]);
                    networkBackend.globalState.netWifiSignal = (parts[2] !== "" && !isNaN(sig)) ? sig : -1;
                    networkBackend.globalState.netConnectivity = parts.length >= 6 && parts[5].trim() !== "" ? parts[5].trim() : "unknown";
                    networkBackend.globalState.wifiRadioBusy = false;
                    networkBackend.globalState.wifiPendingOn = -1;
                }
            }
        }
    }
    Process {
        id: netWifiRadioProcess
        property bool enabling: true
        command: ["bash", "-c", "nmcli radio wifi " + (netWifiRadioProcess.enabling ? "on" : "off") + " >/dev/null 2>&1; " + "printf 'WIFI_RADIO_CODE:%s\\n' \"$?\""]
        running: false
        stdout: SplitParser {
            onRead: line => {
                console.log("[WIFI-RADIO] stdout:", line);
                var m = line.match(/^WIFI_RADIO_CODE:(\d+)$/);
                if (!m)
                    return;
                console.log("[WIFI-RADIO] result code =", m[1], "enabling =", netWifiRadioProcess.enabling);
                netProcess.running = true;
            }
        }
        stderr: SplitParser {
            onRead: line => console.log("[WIFI-RADIO] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[WIFI-RADIO] process exited. exitCode =", exitCode, "exitStatus =", exitStatus);
            networkBackend.globalState.wifiRadioBusy = false;
            netWifiRadioWatchdog.stop();
            netProcess.running = true;
        }
    }

    Timer {
        id: netWifiRadioWatchdog
        interval: 8000
        repeat: false
        onTriggered: {
            if (netWifiRadioProcess.running)
                netWifiRadioProcess.running = false;
        }
    }

    // Scan: SSID goes last so a ':' in it can't break parsing

    Process {
        id: netWifiScanProcess
        command: ["bash", "-c", "nmcli -t -f NAME connection show 2>/dev/null | while IFS= read -r n; do printf 'SAVED:%s\\n' \"$n\"; done; " + "nmcli dev wifi rescan >/dev/null 2>&1; sleep 1.5; " + "nmcli -t -f SIGNAL,SECURITY,IN-USE,SSID dev wifi list 2>/dev/null | while IFS= read -r n; do printf 'NET:%s\\n' \"$n\"; done"]
        running: false
        property var _savedProfiles: ({})

        function indexOfSsid(ssid) {
            for (var i = 0; i < networkBackend.wifiNetworksModel.count; i++) {
                if (networkBackend.wifiNetworksModel.get(i).ssid === ssid)
                    return i;
            }
            return -1;
        }
        function upsert(ssid, strength, secured, inUse, saved) {
            var i = indexOfSsid(ssid);
            if (i === -1) {
                networkBackend.wifiNetworksModel.append({
                    ssid: ssid,
                    strength: strength,
                    secured: secured,
                    inUse: inUse,
                    saved: saved
                });
                return;
            }
            var existing = networkBackend.wifiNetworksModel.get(i);
            if (strength > existing.strength)
                networkBackend.wifiNetworksModel.setProperty(i, "strength", strength);
            networkBackend.wifiNetworksModel.setProperty(i, "secured", secured);
            if (inUse)
                networkBackend.wifiNetworksModel.setProperty(i, "inUse", true);
            if (saved)
                networkBackend.wifiNetworksModel.setProperty(i, "saved", true);
        }

        onRunningChanged: {
            console.log("[WIFI-SCAN] running =", running);
            if (running) {
                networkBackend.wifiNetworksModel.clear();
                _savedProfiles = ({});
                networkBackend.globalState.wifiScanning = true;
            }
        }
        stdout: SplitParser {
            onRead: line => {
                console.log("[WIFI-SCAN] stdout raw:", JSON.stringify(line));
                if (line.indexOf("SAVED:") === 0) {
                    var name = line.substring(6).trim();
                    if (name)
                        netWifiScanProcess._savedProfiles[name] = true;
                    return;
                }
                if (line.indexOf("NET:") !== 0)
                    return;
                var netLine = line.substring(4);
                var parts = netLine.split(":");
                if (parts.length < 4) {
                    console.log("[WIFI-SCAN] line dropped, fewer than 4 fields:", parts.length);
                    return;
                }
                var strength = parseInt(parts[0]) || 0;
                var secBits = parts[1];
                var inUse = parts[2].trim() === "*";
                var ssid = parts.slice(3).join(":").trim();
                if (!ssid) {
                    console.log("[WIFI-SCAN] line dropped, empty SSID");
                    return;
                }
                var secured = secBits.trim() !== "" && secBits.trim() !== "--";
                var saved = netWifiScanProcess._savedProfiles[ssid] === true;
                console.log("[WIFI-SCAN] red parseada:", ssid, "strength=", strength, "secured=", secured, "inUse=", inUse, "saved=", saved);
                netWifiScanProcess.upsert(ssid, strength, secured, inUse, saved);
            }
        }
        stderr: SplitParser {
            onRead: line => console.log("[WIFI-SCAN] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[WIFI-SCAN] process exited. exitCode =", exitCode, "exitStatus =", exitStatus, "networks found =", networkBackend.wifiNetworksModel.count);
            networkBackend.globalState.wifiScanning = false;
            var arr = [];
            for (var i = 0; i < networkBackend.wifiNetworksModel.count; i++) {
                var it = networkBackend.wifiNetworksModel.get(i);
                arr.push({
                    ssid: it.ssid,
                    strength: it.strength,
                    secured: it.secured,
                    inUse: it.inUse,
                    saved: it.saved
                });
            }
            arr.sort(function (a, b) {
                if (a.inUse !== b.inUse)
                    return a.inUse ? -1 : 1;
                return b.strength - a.strength;
            });
            networkBackend.wifiNetworksModel.clear();
            for (var j = 0; j < arr.length; j++)
                networkBackend.wifiNetworksModel.append(arr[j]);
        }
    }

    Process {
        id: netWifiConnectProcess
        property string ssid: ""
        property string password: ""
        property string _output: ""
        command: ["bash", "-c", "out=$(nmcli dev wifi connect " + JSON.stringify(netWifiConnectProcess.ssid) + (netWifiConnectProcess.password !== "" ? (" password " + JSON.stringify(netWifiConnectProcess.password)) : "") + " 2>&1); ec=$?; printf '%s\\n' \"$out\"; printf 'WIFI_RESULT_CODE:%s\\n' \"$ec\""]
        running: false
        onRunningChanged: {
            console.log("[WIFI-CONNECT] running =", running, "ssid =", ssid);
            if (running)
                _output = "";
        }
        stdout: SplitParser {
            onRead: line => {
                console.log("[WIFI-CONNECT] stdout:", line);
                var m = line.match(/^WIFI_RESULT_CODE:(\d+)$/);
                if (!m) {
                    netWifiConnectProcess._output += line + "\n";
                    return;
                }
                var code = parseInt(m[1]);
                var out = netWifiConnectProcess._output;
                var ssid = netWifiConnectProcess.ssid;
                console.log("[WIFI-CONNECT] result code =", code, "for", ssid);
                networkBackend.globalState.wifiConnectingSsid = "";
                if (code === 0) {
                    networkBackend.globalState.wifiConnectError = "";
                    networkBackend.globalState.wifiScanNetworks();
                } else if (/secrets were required|no key available|802-11-wireless-security|key-mgmt/i.test(out)) {
                    networkBackend.globalState.wifiConnectError = networkBackend.globalState.tr("wifi_wrong_password");
                    networkBackend.globalState.wifiRequestPassword(ssid);
                } else {
                    networkBackend.globalState.wifiConnectError = networkBackend.globalState.tr("wifi_connect_failed");
                }
            }
        }
        stderr: SplitParser {
            onRead: line => console.log("[WIFI-CONNECT] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[WIFI-CONNECT] process exited. exitCode =", exitCode, "exitStatus =", exitStatus);
        }
    }

    Process {
        id: netWifiDisconnectProcess
        property string ssid: ""
        command: ["bash", "-c", "nmcli con down id " + JSON.stringify(netWifiDisconnectProcess.ssid) + " >/dev/null 2>&1; ec=$?; " + "if [ \"$ec\" != \"0\" ]; then " + "dev=$(nmcli -t -f DEVICE,TYPE dev status 2>/dev/null | awk -F: '$2==\"wifi\"{print $1; exit}'); " + "if [ -n \"$dev\" ]; then nmcli dev disconnect \"$dev\" >/dev/null 2>&1; ec=$?; fi; " + "fi; " + "printf 'WIFI_DISCONNECT_CODE:%s\\n' \"$ec\""]
        running: false
        stdout: SplitParser {
            onRead: line => {
                console.log("[WIFI-DISCONNECT] stdout:", line);
                var m = line.match(/^WIFI_DISCONNECT_CODE:(\d+)$/);
                if (!m)
                    return;
                console.log("[WIFI-DISCONNECT] result code =", m[1]);
                networkBackend.globalState.wifiConnectingSsid = "";
                networkBackend.globalState.wifiScanNetworks();
            }
        }
        stderr: SplitParser {
            onRead: line => console.log("[WIFI-DISCONNECT] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[WIFI-DISCONNECT] process exited. exitCode =", exitCode, "exitStatus =", exitStatus);
        }
    }

    Process {
        id: netWifiForgetProcess
        property string ssid: ""
        command: ["bash", "-c", "nmcli con delete id " + JSON.stringify(netWifiForgetProcess.ssid) + " >/dev/null 2>&1; ec=$?; " + "printf 'WIFI_FORGET_CODE:%s\\n' \"$ec\""]
        running: false
        stdout: SplitParser {
            onRead: line => {
                console.log("[WIFI-FORGET] stdout:", line);
                var m = line.match(/^WIFI_FORGET_CODE:(\d+)$/);
                if (!m)
                    return;
                console.log("[WIFI-FORGET] result code =", m[1]);
                networkBackend.globalState.wifiConnectingSsid = "";
                networkBackend.globalState.wifiScanNetworks();
            }
        }
        stderr: SplitParser {
            onRead: line => console.log("[WIFI-FORGET] stderr:", line)
        }
        onExited: (exitCode, exitStatus) => {
            console.log("[WIFI-FORGET] process exited. exitCode =", exitCode, "exitStatus =", exitStatus);
        }
    }
}
