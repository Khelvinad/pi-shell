import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "ui"

// One per screen: user's blurred wallpaper; the primary screen also has the lockscreen-style UI
PanelWindow {
    id: gw
    property bool primary: false
    WlrLayershell.namespace: "iridium-greeter"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: primary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: pal.surfaceLowest

    // Wallpaper missing (fresh install, or the session never exported one): tonal surface gradient
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: pal.surfaceElevated }
            GradientStop { position: 1; color: pal.surfaceLowest }
        }
    }
    Image {
        id: wpSrc
        anchors.fill: parent
        source: greeter.wallpaper !== "" ? "file://" + greeter.wallpaper : ""
        sourceSize: Qt.size(Math.max(1, gw.width), Math.max(1, gw.height))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wpSrc
        visible: wpSrc.status === Image.Ready
        opacity: visible ? 1 : 0
        Behavior on opacity { M3NumberAnim { duration: m3.durSlow } }
        autoPaddingEnabled: false
        blurEnabled: globalState.lockBlurLevel > 0.001
        blur: globalState.lockBlurLevel
        blurMax: 128
        blurMultiplier: 1.5
    }
    Rectangle { anchors.fill: parent; color: "#4D000000" }

    Item {
        id: content
        visible: gw.primary
        anchors.fill: parent
        anchors.margins: 48
        opacity: greeter.revealed ? (globalState.glassMode ? 0.92 : 1.0) : 0
        scale: greeter.revealed ? 1 : 0.97
        Behavior on opacity { M3NumberAnim { duration: m3.durSlow } }
        Behavior on scale   { M3SpringAnim { token: "spatialDefault" } }

        readonly property bool horizontal: globalState.lockLayout === "horizontal"
        readonly property real pwW: Math.max(320, Math.min(560, width * 0.42))
        readonly property real modGap: 14

        MouseArea { anchors.fill: parent; onClicked: { greeter.menuOpen = false; greeter.sessionMenuOpen = false; pwArea.input.forceActiveFocus(); } }

        Item {
            id: group
            anchors.centerIn: parent
            width: content.horizontal ? clock.width + hGap + modules.width : Math.max(clock.width, modules.width)
            height: content.horizontal ? Math.max(clock.height, modules.height) : clock.height + 32 + modules.height
            readonly property real hGap: 56 + clock.width * 0.12

            GreeterClock {
                id: clock
                size: content.horizontal ? Math.min(546, content.height - 40, (content.width - content.pwW - 56) / 1.12 - 40)
                                         : Math.min(420, content.height - modules.height - 72)
                x: content.horizontal ? 0 : (group.width - width) / 2
                y: content.horizontal ? (group.height - height) / 2 : 0
            }

            Column {
                id: modules
                width: content.pwW
                spacing: content.modGap
                x: content.horizontal ? clock.width + group.hGap : (group.width - width) / 2
                y: content.horizontal ? (group.height - height) / 2 : clock.height + 32

                GreeterUserHeader {
                    anchors.horizontalCenter: parent.horizontalCenter
                    displayName: greeter.displayName
                    avatar: greeter.avatarPath
                }
                Item { width: 1; height: 10 }
                GreeterSessionRow {
                    id: sessionRow
                    width: Math.round(content.pwW * 0.82)
                    anchors.horizontalCenter: parent.horizontalCenter
                    userCount: greeter.users.length
                    menuOpen: greeter.menuOpen
                    onUsersClicked: { greeter.sessionMenuOpen = false; greeter.menuOpen = !greeter.menuOpen; }
                }
                GreeterPassword {
                    id: pwArea
                    width: content.pwW
                    checking: greeter.phase === "checking" || greeter.phase === "starting"
                    failed: greeter.phase === "failed" || greeter.phase === "error"
                    status: greeter.phase === "starting" ? tr("gr_starting")
                          : greeter.phase === "error" ? tr("gr_failed") : ""
                    capsLock: greeter.capsLock
                    onSubmitted: (pw) => greeter.login(pw)
                    onTyped: { if (greeter.phase === "failed" || greeter.phase === "error") greeter.phase = "idle"; greeter.checkCaps(); }
                    Component.onCompleted: input.forceActiveFocus()
                }
                GreeterSessionPill {
                    id: sessionPill
                    width: sessionRow.width
                    anchors.horizontalCenter: parent.horizontalCenter
                    session: greeter.session
                    count: greeter.sessions.length
                    open: greeter.sessionMenuOpen
                    onClicked: { greeter.menuOpen = false; greeter.sessionMenuOpen = !greeter.sessionMenuOpen; }
                }
            }
        }

        EMenu {
            id: userMenu
            open: greeter.menuOpen
            menuWidth: Math.max(240, sessionRow.width / 3 + 120)
            itemH: 44
            // right-aligned under the Users chip (plain bindings: mapToItem() wouldn't follow layout changes)
            x: group.x + modules.x + sessionRow.x + sessionRow.width - width
            y: group.y + modules.y + sessionRow.y + sessionRow.height + 8
            selectedKey: greeter.user
            groups: [greeter.users.map(function (u) { return ["person", u.real, u.real !== u.name ? u.name : "", u.name]; })]
            onTriggered: (key) => { greeter.selectUser(key); pwArea.input.forceActiveFocus(); }
            onCloseRequested: greeter.menuOpen = false
        }

        EMenu {
            id: sessionMenu
            open: greeter.sessionMenuOpen
            menuWidth: Math.max(260, sessionPill.width)
            itemH: 44
            readonly property real pillX: group.x + modules.x + sessionPill.x
            readonly property real pillY: group.y + modules.y + sessionPill.y
            // drops below the pill; flips above it when the screen edge is closer than the menu
            fromBottom: pillY + 40 + 8 + height > content.height
            x: pillX + (sessionPill.width - width) / 2
            y: fromBottom ? pillY - height - 8 : pillY + 40 + 8
            selectedKey: greeter.sessionId
            groups: [greeter.sessions.map(function (s) {
                return [s.iridium ? "dashboard" : "desktop_windows", s.name, /start-hyprland/.test(s.exec) ? "IridiumShell" : (s.type === "x11" ? "X11" : ""), s.id];
            })]
            onTriggered: (key) => { greeter.selectSession(key); pwArea.input.forceActiveFocus(); }
            onCloseRequested: greeter.sessionMenuOpen = false
        }

        Connections {
            target: greeter
            function onLoginFailed() { pwArea.clear(); pwArea.shake(); pwArea.input.forceActiveFocus(); }
            function onUserChanged() { pwArea.clear(); pwArea.input.forceActiveFocus(); }
        }
    }
}
