import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../settings"

Item {
    id: settingsConnectionsPage
    property alias connWifiPromptField: connWifiGroup.connWifiPromptField
    property alias connBtColors: connBtGroup.connBtColors
    property alias connBtDeviceDelegateComponent: connBtGroup.connBtDeviceDelegateComponent
    property alias connBtPromptField: connBtGroup.connBtPromptField
    anchors.fill: parent
    visible: settingsPopup.activeSection === "connections"

    function _shown() {
        globalState.wifiConnectError = "";
        globalState.wifiScanNetworks();
        networkBackend.btCtlProcRef.running = true;
    }
    function _hidden() {
        globalState.wifiPasswordSsid   = "";
        globalState.wifiPasswordDraft  = "";
        globalState.wifiConnectingSsid = "";
        if (!globalState.wifiViewOpen) networkBackend.wifiScanProcRef.running = false;
        if (!globalState.btDevicesViewOpen) {
            if (networkBackend.btCtlProcRef.running) networkBackend.btCtlProcRef.write("scan off\n");
            networkBackend.stopBtScan();
        }
    }
    onVisibleChanged: visible ? _shown() : _hidden()
    // Lazy page (SettingsPageSlot): born visible and destroyed on leave, so visibility edges never fire
    Component.onCompleted: if (visible) _shown()
    Component.onDestruction: _hidden()

    Connections {
        target: globalState
        function onWifiPasswordSsidChanged() {
            if (globalState.wifiPasswordSsid !== "" && settingsWindow.winOpen) connPromptFocusTimer.restart();
        }
        function onBtPromptTypeChanged() {
            if (globalState.btPromptType !== "" && settingsWindow.winOpen) connPromptFocusTimer.restart();
        }
    }
    Timer {
        id: connPromptFocusTimer
        interval: 80; repeat: false
        onTriggered: {
            settingsWindow.requestActivate();
            if (globalState.wifiPasswordSsid !== "") {
                connWifiPromptField.forceActiveFocus();
            } else if (globalState.btPromptType !== "" && globalState.btPromptType !== "confirm") {
                connBtPromptField.forceActiveFocus();
            }
        }
    }

    ScrollView {
        RoundClip { target: connectionsScrollView }
        id: connectionsScrollView
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.leftMargin: 24; anchors.topMargin: 24; anchors.bottomMargin: 24
        width: parent.width - 36
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: connectionsScrollView.availableWidth
            spacing: 8

            ConnectionsNetStatusCard { id: connectionsNetStatusCard }

            ConnectionsWifiGroup { id: connWifiGroup;  }

            ConnectionsBtGroup { id: connBtGroup;  }
        }
    }
}
