import QtQuick
import Quickshell.Io

Item {
    id: btCtl
    property alias btScanStopTimer: btScanStopTimer
    property alias btCtlProcess: btCtlProcess
    required property var networkBackend
    Process {
        id: btCtlProcess
        command: ["stdbuf", "-oL", "bluetoothctl"]
        running: false
        stdinEnabled: true

        property bool _seedingPaired: false
        property bool _seedingConnected: false

        function modelForMac(mac) {
            for (var i = 0; i < networkBackend.btPairedModel.count; i++) {
                if (networkBackend.btPairedModel.get(i).mac === mac)
                    return networkBackend.btPairedModel;
            }
            for (var j = 0; j < networkBackend.btAvailableModel.count; j++) {
                if (networkBackend.btAvailableModel.get(j).mac === mac)
                    return networkBackend.btAvailableModel;
            }
            return null;
        }
        function indexInModel(model, mac) {
            for (var i = 0; i < model.count; i++) {
                if (model.get(i).mac === mac)
                    return i;
            }
            return -1;
        }
        function upsertDevice(mac, name, pairedHint) {
            var existing = modelForMac(mac);
            if (existing) {
                var idx = indexInModel(existing, mac);
                if (name && name !== mac)
                    existing.setProperty(idx, "name", name);
                return {
                    model: existing,
                    index: idx
                };
            }
            var target = pairedHint ? networkBackend.btPairedModel : networkBackend.btAvailableModel;
            target.append({
                mac: mac,
                name: (name && name !== mac) ? name : mac,
                paired: !!pairedHint,
                connected: false
            });
            return {
                model: target,
                index: target.count - 1
            };
        }
        function removeDevice(mac) {
            var m = modelForMac(mac);
            if (!m)
                return;
            var idx = indexInModel(m, mac);
            if (idx !== -1)
                m.remove(idx);
        }
        function moveToModel(mac, toPaired) {
            var fromModel = modelForMac(mac);
            if (!fromModel) {
                upsertDevice(mac, "", toPaired);
                return;
            }
            var idx = indexInModel(fromModel, mac);
            if (idx === -1)
                return;
            var toModel = toPaired ? networkBackend.btPairedModel : networkBackend.btAvailableModel;
            if (fromModel === toModel) {
                fromModel.setProperty(idx, "paired", toPaired);
                return;
            }
            var item = fromModel.get(idx);
            var copy = {
                mac: item.mac,
                name: item.name,
                paired: toPaired,
                connected: item.connected
            };
            if (indexInModel(toModel, mac) === -1)
                toModel.append(copy);
            fromModel.remove(idx);
        }
        function setProp(mac, prop, value) {
            if (prop === "paired") {
                moveToModel(mac, value);
                return;
            }
            var i = upsertDevice(mac, "", false);
            i.model.setProperty(i.index, prop, value);
        }
        // Only replace the name if the new one is better than the MAC
        function setNameIfBetter(mac, candidateName) {
            if (!candidateName || candidateName === mac)
                return;
            var m = modelForMac(mac);
            if (!m) {
                upsertDevice(mac, candidateName, false);
                return;
            }
            var idx = indexInModel(m, mac);
            var current = m.get(idx).name;
            if (!current || current === mac)
                m.setProperty(idx, "name", candidateName);
        }

        function cleanLine(rawLine) {
            console.log("[BT] stdout raw:", JSON.stringify(rawLine));
            var segments = rawLine.replace(/\x1b\[[0-9;]*[a-zA-Z]/g, "").split("\r");
            var line = segments[segments.length - 1].trim();
            if (line !== rawLine.trim())
                console.log("[BT] stdout clean:", JSON.stringify(line));
            return line;
        }
        function askPrompt(type, text) {
            var gs = networkBackend.globalState;
            gs.btPromptType = type;
            gs.btPromptText = text;
            if (type !== "confirm") {
                gs.btPasswordDraft = "";
                networkBackend.btPromptNeedsFocus();
            }
        }
        function pairFailed(line) {
            var gs = networkBackend.globalState;
            gs.btPromptType = "";
            if (line.indexOf("AlreadyExists") === -1 || !gs.btPendingMac) {
                gs.btPendingMac = "";
                return;
            }
            var mac = gs.btPendingMac;
            console.log("[BT] pair failed with AlreadyExists — it was already paired, resyncing:", mac);
            setProp(mac, "paired", true);
            gs.btPendingMac = "";
            btCtlProcess.write("connect " + mac + "\n");
        }
        function pairSucceeded() {
            var gs = networkBackend.globalState;
            gs.btPromptType = "";
            if (!gs.btPendingMac) return;
            setProp(gs.btPendingMac, "paired", true);
            btCtlProcess.write("trust " + gs.btPendingMac + "\n");
            btCtlProcess.write("connect " + gs.btPendingMac + "\n");
        }
        function agentLine(line) {
            if (line.indexOf("Confirm passkey") !== -1) {
                var pm = line.match(/Confirm passkey (\d+)/);
                askPrompt("confirm", pm ? pm[1] : "");
            } else if (line.indexOf("Enter PIN code") !== -1) askPrompt("pin", "");
            else if (line.indexOf("Enter passkey") !== -1) askPrompt("passkey", "");
            else if (line.indexOf("Pairing successful") !== -1) pairSucceeded();
            else if (line.indexOf("Failed to pair") !== -1) pairFailed(line);
            else if (line.indexOf("Connection successful") !== -1 || line.indexOf("Failed to connect") !== -1)
                networkBackend.globalState.btPendingMac = "";
            else return false;
            return true;
        }
        function routeAudio(mac) {
            var route = networkBackend.btAudioRouteProcess;
            route.mac = mac;
            route.running = false;
            route.running = true;
        }
        function changeEvent(mac, rest) {
            if (rest.indexOf("Paired: yes") === 0) setProp(mac, "paired", true);
            else if (rest.indexOf("Paired: no") === 0) setProp(mac, "paired", false);
            else if (rest.indexOf("Connected: yes") === 0) {
                setProp(mac, "connected", true);
                networkBackend.globalState.btPendingMac = "";
                routeAudio(mac);
            } else if (rest.indexOf("Connected: no") === 0) {
                setProp(mac, "connected", false);
                routeAudio("");
            } else if (rest.indexOf("Name: ") === 0) setNameIfBetter(mac, rest.substring(6));
            else if (rest.indexOf("Alias: ") === 0) setNameIfBetter(mac, rest.substring(7));
        }
        function deviceEvent(m) {
            console.log("[BT] matched Device event:", m[1], m[2], m[3] || "");
            var rest = (m[3] || "").trim();
            if (m[1] === "DEL") removeDevice(m[2]);
            else if (m[1] === "NEW") upsertDevice(m[2], rest, false);
            else changeEvent(m[2], rest);
        }
        function seedLine(m2) {
            var seedPaired = btCtlProcess._seedingPaired || btCtlProcess._seedingConnected;
            var res = upsertDevice(m2[1], (m2[2] || "").trim(), seedPaired);
            if (btCtlProcess._seedingPaired)
                res.model.setProperty(res.index, "paired", true);
            if (btCtlProcess._seedingConnected)
                res.model.setProperty(res.index, "connected", true);
        }
        function handleLine(rawLine) {
            var line = cleanLine(rawLine);
            if (/^hci\d+ added$/.test(line)) {
                console.log("[BT] adapter re-detected (hci added), resyncing devices");
                btSeedPairedTimer.restart();
                return;
            }
            if (agentLine(line)) return;
            var m = line.match(/^\[(NEW|CHG|DEL)\]\s+Device\s+([0-9A-Fa-f:]{17})(?:\s+(.*))?$/);
            if (m) { deviceEvent(m); return; }
            var m2 = line.match(/^Device\s+([0-9A-Fa-f:]{17})\s*(.*)$/);
            if (m2) seedLine(m2);
        }

        stdout: SplitParser {
            onRead: line => btCtlProcess.handleLine(line)
        }
        stderr: SplitParser {
            onRead: line => console.log("[BT] stderr:", line)
        }

        onExited: (exitCode, exitStatus) => {
            console.log("[BT] bluetoothctl exited. exitCode =", exitCode, "exitStatus =", exitStatus);
        }

        onRunningChanged: {
            console.log("[BT] running =", running);
            if (running) {
                networkBackend.btPairedModel.clear();
                networkBackend.btAvailableModel.clear();
                networkBackend.globalState.btPromptType = "";
                networkBackend.globalState.btPendingMac = "";
                console.log("[BT] enviando: agent KeyboardOnly / default-agent / power on");
                write("agent KeyboardOnly\n");
                write("default-agent\n");
                write("power on\n");
                btSeedPairedTimer.restart();
            } else {
                networkBackend.globalState.btScanning = false;
                networkBackend.globalState.btPromptType = "";
                networkBackend.globalState.btPendingMac = "";
                _seedingPaired = false;
                _seedingConnected = false;
            }
        }
    }

    Timer {
        id: btSeedPairedTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (!btCtlProcess.running) {
                console.log("[BT] seedPaired: process not running, aborting");
                return;
            }
            console.log("[BT] enviando: devices Paired");
            btCtlProcess._seedingPaired = true;
            btCtlProcess.write("devices Paired\n");
            btSeedConnectedTimer.restart();
        }
    }
    Timer {
        id: btSeedConnectedTimer
        interval: 400
        repeat: false
        onTriggered: {
            if (!btCtlProcess.running) {
                console.log("[BT] seedConnected: process not running, aborting");
                return;
            }
            console.log("[BT] enviando: devices Connected");
            btCtlProcess._seedingPaired = false;
            btCtlProcess._seedingConnected = true;
            btCtlProcess.write("devices Connected\n");
            btSeedScanTimer.restart();
        }
    }
    Timer {
        id: btSeedScanTimer
        interval: 400
        repeat: false
        onTriggered: {
            if (!btCtlProcess.running) {
                console.log("[BT] seedScan: process not running, aborting");
                return;
            }
            console.log("[BT] enviando: scan on");
            btCtlProcess._seedingConnected = false;
            btCtlProcess.write("scan on\n");
            networkBackend.globalState.btScanning = true;
        }
    }
    Timer {
        id: btScanStopTimer
        interval: 300
        repeat: false
        onTriggered: {
            console.log("[BT] deteniendo btCtlProcess (running = false)");
            btCtlProcess.running = false;
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: networkBackend.netProcess.running = true
    }

}
