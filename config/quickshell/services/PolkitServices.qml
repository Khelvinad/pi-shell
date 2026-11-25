import QtQuick
import Quickshell
import Quickshell.Services.Polkit

// The shell is the polkit agent; retries while another agent still holds the session
Item {
    id: pks
    visible: false
    readonly property var agent: agentLoader.item
    readonly property bool registered: !!agent && agent.isRegistered
    readonly property var pkFlow: agent && agent.isActive ? agent.flow : null
    // polkit first; `sudo` password requests (portal/qs-askpass) reuse the same window
    readonly property var flow: pkFlow || sudoFlow
    readonly property bool active: flow !== null && !flow.isCompleted
    readonly property bool windowWanted: active || pkHold.running
    onActiveChanged: if (!active) pkHold.restart(); else pkHold.stop()
    Timer { id: pkHold; interval: 360 }
    onRegisteredChanged: console.info("[polkit] shell agent registered:", registered)
    property string errorText: ""
    property int failures: 0
    signal failed()

    function identityName(id) { return id ? (id.string || ("" + id.id)) : ""; }
    function submit(text) { if (flow && flow.isResponseRequired) { errorText = ""; flow.submit(text); } }
    function cancel() { if (flow) flow.cancelAuthenticationRequest(); }
    function selectIdentity(id) { if (flow && id && flow.selectedIdentity !== id) { errorText = ""; flow.selectedIdentity = id; } }

    // Prefer the signed-in user when several admins can authorize
    onFlowChanged: {
        errorText = ""; failures = 0;
        if (!flow) return;
        var ids = flow.identities || [];
        for (var i = 0; i < ids.length; i++)
            if (!ids[i].isGroup && identityName(ids[i]) === globalState.lockUsername) { selectIdentity(ids[i]); break; }
    }
    Connections {
        target: pks.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() { pks.failures++; pks.errorText = tr("pk_wrong"); pks.failed(); }
        function onSupplementaryMessageChanged() {
            if (pks.flow && pks.flow.supplementaryIsError && pks.flow.supplementaryMessage !== "") pks.errorText = pks.flow.supplementaryMessage;
        }
    }

    // ── sudo askpass requests (shell.qml IpcHandler "askpass"), one at a time ──
    property var sudoFlow: null
    property var sudoQueue: []
    Component { id: sudoFlowComp; SudoFlow {} }
    function askpass(id, cmd, app, prompt) {
        if (askpassAlive(id)) return;
        sudoQueue = sudoQueue.concat([{ reqId: id, cmd: cmd, app: app, prompt: prompt }]);
        _nextSudo();
    }
    function askpassAlive(id) {
        if (sudoFlow && sudoFlow.reqId === id && !sudoFlow.isCompleted) return true;
        return sudoQueue.some(function (r) { return r.reqId === id; });
    }
    function askpassCancel(id) {
        if (sudoFlow && sudoFlow.reqId === id) sudoFlow.cancelAuthenticationRequest();
        else sudoQueue = sudoQueue.filter(function (r) { return r.reqId !== id; });
    }
    function _nextSudo() {
        if (sudoFlow || !sudoQueue.length) return;
        var r = sudoQueue[0];
        sudoQueue = sudoQueue.slice(1);
        r.user = globalState.lockUsername;
        var f = sudoFlowComp.createObject(pks, r);
        f.finished.connect(function () {
            if (pks.sudoFlow === f) pks.sudoFlow = null;
            Qt.callLater(function () { f.destroy(); pks._nextSudo(); });
        });
        sudoFlow = f;
    }

    Loader {
        id: agentLoader
        active: !Quickshell.env("QS_NO_POLKIT")
        sourceComponent: Component { PolkitAgent {} }
    }
    Timer {
        interval: 30000; repeat: true
        running: agentLoader.active && !pks.registered && !pks.pkFlow
        onTriggered: { agentLoader.active = false; agentLoader.active = true; }
    }
}
