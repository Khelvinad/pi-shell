import QtQuick
import Quickshell
import Quickshell.Io
import "network"

Item {
    id: networkBackend
    property alias btAudioRouteProcess: btProcs.btAudioRouteProcess
    property alias btCtlProcess: btCtl.btCtlProcess
    property alias btScanStopTimer: btCtl.btScanStopTimer
    property alias netBluetoothRadioProcess: btProcs.netBluetoothRadioProcess
    property alias netBluetoothRadioWatchdog: btProcs.netBluetoothRadioWatchdog
    property alias netProcess: wifiProcs.netProcess
    property alias netWifiConnectProcess: wifiProcs.netWifiConnectProcess
    property alias netWifiDisconnectProcess: wifiProcs.netWifiDisconnectProcess
    property alias netWifiForgetProcess: wifiProcs.netWifiForgetProcess
    property alias netWifiRadioProcess: wifiProcs.netWifiRadioProcess
    property alias netWifiRadioWatchdog: wifiProcs.netWifiRadioWatchdog
    property alias netWifiScanProcess: wifiProcs.netWifiScanProcess

    property var globalState: null
    property var wifiNetworksModel: null
    property var btPairedModel: null
    property var btAvailableModel: null

    property alias btCtlProcRef: btCtl.btCtlProcess
    property alias wifiScanProcRef: wifiProcs.netWifiScanProcess

    function stopBtScan() {
        btScanStopTimer.restart();
    }

    signal btPromptNeedsFocus

    WifiProcesses {
        id: wifiProcs
        networkBackend: networkBackend
    }

    BtProcesses {
        id: btProcs
        networkBackend: networkBackend
    }

    BtController {
        id: btCtl
        networkBackend: networkBackend
    }
    function btSetEnabled(enabled) {
        console.log("[BT] btSetEnabled()", enabled);
        if (globalState.btRadioBusy) {
            console.log("[BT] btSetEnabled() ignored, a change is already in progress");
            return;
        }
        // Instant feedback until the real confirmation arrives
        globalState.btPendingOn = enabled ? 1 : 0;
        globalState.btRadioBusy = true;
        netBluetoothRadioProcess.running = false;
        netBluetoothRadioProcess.enabling = enabled;
        netBluetoothRadioProcess.running = true;
        netBluetoothRadioWatchdog.restart();
    }
    function btConnectOrDisconnect(mac, isPaired, isConnected) {
        if (isConnected) {
            btCtlProcess.write("disconnect " + mac + "\n");
        } else if (isPaired) {
            globalState.btPendingMac = mac;
            btCtlProcess.write("connect " + mac + "\n");
        } else {
            globalState.btPendingMac = mac;
            btCtlProcess.write("pair " + mac + "\n");
        }
    }
    function btSubmitPrompt(text) {
        if (globalState.btPromptType === "confirm") {
            btCtlProcess.write("yes\n");
        } else {
            btCtlProcess.write(text + "\n");
        }
        globalState.btPromptType = "";
        globalState.btPasswordDraft = "";
    }
    function btCancelPrompt() {
        if (globalState.btPromptType === "confirm")
            btCtlProcess.write("no\n");
        globalState.btPromptType = "";
        globalState.btPasswordDraft = "";
    }

    function wifiSetEnabled(enabled) {
        console.log("[WIFI] wifiSetEnabled()", enabled);
        if (globalState.wifiRadioBusy) {
            console.log("[WIFI] wifiSetEnabled() ignored, a change is already in progress");
            return;
        }
        globalState.wifiPendingOn = enabled ? 1 : 0;
        globalState.wifiRadioBusy = true;
        netWifiRadioProcess.running = false;
        netWifiRadioProcess.enabling = enabled;
        netWifiRadioProcess.running = true;
        netWifiRadioWatchdog.restart();
    }
    function wifiScanNetworks() {
        console.log("[WIFI] wifiScanNetworks() globalState.netWifiEnabled =", globalState.netWifiEnabled);
        if (!globalState.netWifiEnabled) {
            console.log("[WIFI] escaneo abortado: globalState.netWifiEnabled es false");
            return;
        }
        globalState.wifiScanning = true;
        netWifiScanProcess.running = false;
        netWifiScanProcess.running = true;
    }
    function wifiConnect(ssid, password) {
        console.log("[WIFI] wifiConnect()", ssid, "pw?", password !== "");
        globalState.wifiConnectError = "";
        globalState.wifiConnectingSsid = ssid;
        netWifiConnectProcess.running = false;
        netWifiConnectProcess.ssid = ssid;
        netWifiConnectProcess.password = password || "";
        netWifiConnectProcess.running = true;
        console.log("[WIFI] netWifiConnectProcess.running =", netWifiConnectProcess.running, "command =", JSON.stringify(netWifiConnectProcess.command));
    }
    function wifiDisconnect(ssid) {
        console.log("[WIFI] wifiDisconnect()", ssid);
        globalState.wifiConnectingSsid = ssid;
        netWifiDisconnectProcess.running = false;
        netWifiDisconnectProcess.ssid = ssid;
        netWifiDisconnectProcess.running = true;
    }
    function wifiForgetNetwork(ssid) {
        console.log("[WIFI] wifiForgetNetwork()", ssid);
        globalState.wifiConnectingSsid = ssid;
        netWifiForgetProcess.running = false;
        netWifiForgetProcess.ssid = ssid;
        netWifiForgetProcess.running = true;
    }
}
