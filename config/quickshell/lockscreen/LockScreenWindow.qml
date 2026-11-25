import QtQuick
import QtQuick.Effects
import QtQml.Models
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."
import "../lockscreen"
import "../panels"
import "../ui"

PanelWindow {
    id: lockScreen
    property alias lockAudioModule: lockContent.lockAudioModule
    property alias lockBigClockCanvas: lockContent.lockBigClockCanvas
    property alias lockClockStylePopup: lockContent.lockClockStylePopup
    property alias lockEdColors: lockContent.lockEdColors
    property alias lockNotifPill: lockContent.lockNotifPill
    property alias lockPwArea: lockContent.lockPwArea
    property alias lockSessionRow: lockContent.lockSessionRow
    WlrLayershell.namespace: "iridium-lockscreen"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors.top:    true
    anchors.bottom: true
    anchors.left:   true
    anchors.right:  true
    visible: true
    color:   "transparent"
    focusable: true
    exclusionMode: ExclusionMode.Ignore

    property bool revealReady: false
    Timer { id: lockRevealFallback; interval: 350; running: true; onTriggered: lockScreen.revealReady = true }

    Item {
        id: lockFadeRoot
        anchors.fill: parent
        opacity: (globalState.lockScreenActive && lockScreen.revealReady) ? 1 : 0
        Behavior on opacity { M3NumberAnim { duration: m3.durSlow } }

        Image {
            id: lockWallpaperSrc
            anchors.fill: parent
            opacity: 0
            onStatusChanged: if (status === Image.Ready || status === Image.Error) lockScreen.revealReady = true
            source: {
                var still = globalState.currentWallpaperStill !== "" ? globalState.currentWallpaperStill : globalState.currentWallpaper;
                return still !== "" ? "file://" + still : "";
            }
            sourceSize: Qt.size(Math.max(1, lockScreen.width), Math.max(1, lockScreen.height))
            fillMode: Image.PreserveAspectCrop
            smooth: true; asynchronous: true
            cache: false
        }
        MultiEffect {
            anchors.fill: parent
            source: lockWallpaperSrc
            autoPaddingEnabled: false
            blurEnabled: true
            blur: globalState.lockBlurLevel
            Behavior on blur { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
            blurMax: 128
            blurMultiplier: 1.5
        }

        Rectangle {
            anchors.fill: parent
            color: "#4D000000"
        }

        LockCavaVis { id: lockCavaVis }

        MouseArea {
            anchors.fill: parent
            z: 0
            onClicked: hiddenInput.forceActiveFocus()
        }

        HyprlandFocusGrab {
            id: lockFocusGrab
            windows: [lockScreen]
            active:  globalState.lockScreenActive
        }

        Process {
            id: pamAuthProcess
            property string attempt: ""
            property int gen: 0
            command: ["bash", "-c",
            "printf '%s' " + JSON.stringify(pamAuthProcess.attempt) +
            " | pamtester login " + JSON.stringify(globalState.lockUsername) +
            " authenticate 2>/dev/null && echo OK || echo FAIL"
            ]
            running: false
            stdout: SplitParser {
                onRead: (line) => {
                    if (pamAuthProcess.gen !== lockState._authGen) return;
                    var t = line.trim();
                    if      (t === "OK")   lockState.authSuccess();
                    else if (t === "FAIL") lockState.authFail();
                }
            }
        }

        Process {
            id: suAuthProcess
            property string attempt: ""
            property int gen: 0
            command: ["bash", "-c",
            "echo " + JSON.stringify(suAuthProcess.attempt) +
            " | su -c 'true' - " + JSON.stringify(globalState.lockUsername) +
            " 2>/dev/null && echo OK || echo FAIL"
            ]
            running: false
            stdout: SplitParser {
                onRead: (line) => {
                    if (suAuthProcess.gen !== lockState._authGen) return;
                    var t = line.trim();
                    if      (t === "OK")   lockState.authSuccess();
                    else if (t === "FAIL") lockState.authFailFinal();
                }
            }
        }

        LockState { id: lockState }

        ListModel { id: pwShapeModel }

        Timer { id: failResetTimer; interval: 2000; repeat: false; onTriggered: lockState.failed = false }

        TextInput {
            id: hiddenInput
            visible: false
            opacity: 0
            width: 1; height: 1
            focus: globalState.lockScreenActive
            activeFocusOnTab: false
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText

            Keys.onPressed: (event) => {
                if (!globalState.lockScreenActive) { event.accepted = false; return; }
                if (lockContent.editMode) {
                    if (event.key === Qt.Key_Escape) lockContent.editMode = false;
                    event.accepted = true; return;
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    lockState.submit(); event.accepted = true; return;
                }
                if (event.key === Qt.Key_Backspace) {
                    lockState.backspace(); event.accepted = true; return;
                }
                if (event.key === Qt.Key_Escape) {
                    event.accepted = true; return;
                }
                var txt = event.text;
                if (txt && txt.length === 1 && txt.charCodeAt(0) >= 32) {
                    lockState.addChar(txt);
                    event.accepted = true;
                }
            }
            onTextChanged: {
                if (text.length > 0) {
                    var last = text[text.length - 1];
                    if (last && last.charCodeAt(0) >= 32 && !lockContent.editMode) lockState.addChar(last);
                    Qt.callLater(function() { hiddenInput.text = ""; });
                }
            }
        }

        Connections {
            target: globalState
            function onLockScreenActiveChanged() {
                if (globalState.lockScreenActive) {
                    hiddenInput.forceActiveFocus();
                    globalState.lockMotiIdx = Math.floor(Math.random() * 10);
                } else {
                    globalState.powerMenuOpen = false;
                }
            }
        }

        LockContentLayer { id: lockContent;  }
    }

    Component.onCompleted: hiddenInput.forceActiveFocus()
}
