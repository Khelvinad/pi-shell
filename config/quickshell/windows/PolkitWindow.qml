import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."
import "../ui"

// Full-screen polkit prompt: shield, what needs permission, who signs, password
PanelWindow {
    id: pkWin
    screen: {
        var n = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        var sc = Quickshell.screens;
        for (var i = 0; i < sc.length; i++) if (sc[i].name === n) return sc[i];
        return sc.length ? sc[0] : null;
    }
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: polkitServices.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    readonly property var flow: polkitServices.flow
    readonly property bool shown: polkitServices.active
    // Snapshot so the closing animation keeps its text after the flow is gone
    property string message: ""
    property string actionId: ""
    property string appIcon: ""
    property var identities: []
    function snap() {
        if (!flow) return;
        message = flow.message || "";
        actionId = flow.actionId || "";
        appIcon = flow.iconName ? Quickshell.iconPath(flow.iconName, true) : "";
        identities = (flow.identities || []).filter(function(i) { return !i.isGroup; });
    }
    onFlowChanged: snap()
    Component.onCompleted: snap()

    readonly property var who: flow && flow.selectedIdentity ? flow.selectedIdentity : null
    readonly property string whoName: who ? polkitServices.identityName(who) : globalState.lockUsername
    readonly property var whoAccount: {
        var l = accountServices.users;
        for (var i = 0; i < l.length; i++) if (l[i].name === whoName) return l[i];
        return null;
    }
    property bool sent: false
    readonly property bool waiting: sent && !!flow && !flow.isResponseRequired && !flow.isCompleted
    onWaitingChanged: if (!waiting) sent = false

    function submit() {
        if (!flow || !flow.isResponseRequired || pkField.text === "") return;
        sent = true;
        polkitServices.submit(pkField.text);
    }
    Connections {
        target: polkitServices
        function onFailed() { pkWin.sent = false; pkField.clear(); pkField.shake(); pkField.focusIn(); }
    }
    Connections {
        target: pkWin.flow
        ignoreUnknownSignals: true
        function onIsResponseRequiredChanged() { if (pkWin.flow && pkWin.flow.isResponseRequired) pkField.focusIn(); }
    }

    property bool armed: false
    Timer { interval: 34; running: true; onTriggered: { pkWin.armed = true; pkField.focusIn(); } }
    Spring { id: pkProg; target: (pkWin.shown && pkWin.armed) ? 1 : 0; token: pkWin.shown ? "spatialDefault" : "effectsDefault"; eps: 0.002 }
    Spring { id: pkFade; target: (pkWin.shown && pkWin.armed) ? 1 : 0; token: "effectsDefault" }

    Item {
        anchors.fill: parent
        Keys.onEscapePressed: polkitServices.cancel()

        Rectangle { anchors.fill: parent; color: "#66000000"; opacity: Math.min(1, pkFade.value) }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: pkField.focusIn() }

        Rectangle {
            id: pkCard
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 460)
            height: pkCol.implicitHeight + 56
            radius: m3.cPanel(14)
            color: globalState.alloyGlassEnabled ? ga(pal.alloyPop, Math.max(0.92, globalState.alloyGlassOpacity)) : pal.alloyPop
            border.width: 1
            border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength)
            opacity: Math.min(1, pkFade.value)
            scale: 0.9 + 0.1 * pkProg.value
            enabled: pkWin.shown
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: pkField.focusIn() }

            ColumnLayout {
                id: pkCol
                x: 28; y: 28; width: parent.width - 56
                spacing: 14

                PolkitBadge {
                    Layout.alignment: Qt.AlignHCenter
                    busy: pkWin.waiting
                    appIcon: pkWin.appIcon
                    error: polkitServices.errorText !== ""
                }
                EText {
                    Layout.fillWidth: true; Layout.topMargin: 4
                    horizontalAlignment: Text.AlignHCenter
                    role: "headlineSmall"; emph: true
                    text: tr("pk_title"); wrapMode: Text.WordWrap
                }
                EText {
                    Layout.fillWidth: true; Layout.topMargin: -6
                    horizontalAlignment: Text.AlignHCenter
                    role: "bodyMedium"; color: pal.colorOnSurfVar
                    text: pkWin.message !== "" ? pkWin.message : tr("pk_body")
                    wrapMode: Text.WordWrap
                }

                PolkitWho {
                    Layout.fillWidth: true; Layout.topMargin: 6
                    name: pkWin.whoName
                    realName: pkWin.who && pkWin.who.displayName !== pkWin.whoName ? pkWin.who.displayName
                        : (pkWin.whoName === globalState.lockUsername ? globalState.lockRealName : "")
                    avatar: pkWin.whoName === globalState.lockUsername ? globalState.userAvatarPath : (pkWin.whoAccount ? pkWin.whoAccount.avatar : "")
                    identities: pkWin.identities
                    onPicked: (id) => { polkitServices.selectIdentity(id); pkField.clear(); pkField.focusIn(); }
                }

                EPasswordField {
                    id: pkField
                    placeholder: pkWin.flow && pkWin.flow.responseVisible ? (pkWin.flow.inputPrompt || "") : tr("pk_password")
                    plain: !!pkWin.flow && pkWin.flow.responseVisible
                    icon: "key"
                    fieldColor: pal.surfaceDeep
                    error: polkitServices.errorText !== "" && text === ""
                    showNext: false
                    enabled: !pkWin.waiting
                    onAccepted: pkWin.submit()
                }
                EText {
                    Layout.fillWidth: true; Layout.topMargin: -4
                    horizontalAlignment: Text.AlignHCenter
                    role: "bodySmall"; wrapMode: Text.WordWrap
                    readonly property string info: pkWin.flow && !pkWin.flow.supplementaryIsError ? (pkWin.flow.supplementaryMessage || "") : ""
                    visible: text !== ""
                    color: polkitServices.errorText !== "" ? pal.error : pal.colorOnSurfVar
                    text: pkWin.waiting ? tr("pk_checking") : (polkitServices.errorText !== "" ? polkitServices.errorText : info)
                }

                RowLayout {
                    Layout.fillWidth: true; Layout.topMargin: 2
                    spacing: 8
                    EButton {
                        Layout.fillWidth: true
                        fixedWidth: (pkCol.width - 8) / 2
                        size: "m"; variant: "tonal"; icon: "close"
                        text: tr("pk_cancel")
                        fontFamily: globalState.fontSecondary
                        onClicked: polkitServices.cancel()
                    }
                    EButton {
                        Layout.fillWidth: true
                        fixedWidth: (pkCol.width - 8) / 2
                        size: "m"; icon: "lock_open"
                        text: tr("pk_auth")
                        busy: pkWin.waiting
                        fontFamily: globalState.fontSecondary
                        enabled: pkField.text !== "" && !pkWin.waiting
                        opacity: enabled || busy ? 1 : 0.5
                        onClicked: pkWin.submit()
                    }
                }
                EText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    visible: pkWin.actionId !== ""
                    role: "labelSmall"; color: pal.muted
                    text: pkWin.actionId; elide: Text.ElideMiddle
                }
            }
        }
    }
}
