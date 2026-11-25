import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Fullscreen frozen capture: click picks, Shift+click saves it as a preset and keeps picking
PanelWindow {
    id: cpWin
    screen: {
        var sc = Quickshell.screens;
        for (var i = 0; i < sc.length; i++) if (sc[i].name === colorPicker.monitor) return sc[i];
        return sc.length ? sc[0] : null;
    }
    WlrLayershell.namespace: "iridium-colorpick"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors.top: true; anchors.bottom: true; anchors.left: true; anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    color: "black"

    Item {
        id: cp
        anchors.fill: parent
        focus: true
        readonly property string src: "file://" + colorPicker.frozen + "?" + colorPicker.nonce
        readonly property real k: frozenImg.implicitWidth > 0 ? frozenImg.implicitWidth / Math.max(1, width) : 1
        property int px: 0
        property int py: 0
        property real mx: width / 2
        property real my: height / 2
        property string flash: ""
        readonly property real hole: 110

        function aim(x, y) {
            mx = x; my = y;
            px = Math.max(0, Math.min(frozenImg.implicitWidth - 1, Math.floor(x * k)));
            py = Math.max(0, Math.min(frozenImg.implicitHeight - 1, Math.floor(y * k)));
        }
        function nudge(dx, dy) {
            px = Math.max(0, Math.min(frozenImg.implicitWidth - 1, px + dx));
            py = Math.max(0, Math.min(frozenImg.implicitHeight - 1, py + dy));
            mx = (px + 0.5) / k; my = (py + 0.5) / k;
        }
        function keepCurrent() {
            colorPicker.keep(sampler.hex);
            flash = tr("cp_added");
            flashTimer.restart();
        }

        Keys.onPressed: (e) => {
            var step = (e.modifiers & Qt.ShiftModifier) ? 10 : 1;
            if (e.key === Qt.Key_Escape) colorPicker.cancel();
            else if (e.key === Qt.Key_Left) nudge(-step, 0);
            else if (e.key === Qt.Key_Right) nudge(step, 0);
            else if (e.key === Qt.Key_Up) nudge(0, -step);
            else if (e.key === Qt.Key_Down) nudge(0, step);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                if (e.modifiers & Qt.ShiftModifier) keepCurrent(); else colorPicker.finish(sampler.hex);
            } else return;
            e.accepted = true;
        }
        Component.onCompleted: forceActiveFocus()

        Image {
            id: frozenImg
            anchors.fill: parent
            source: cp.src
            cache: true
            fillMode: Image.Stretch
            onStatusChanged: if (status === Image.Ready) cp.aim(cp.mx, cp.my)
        }
        PixelSampler { id: sampler; src: frozenImg.status === Image.Ready ? cp.src : ""; px: cp.px; py: cp.py; imgW: frozenImg.implicitWidth; imgH: frozenImg.implicitHeight }
        Rectangle {
            readonly property real band: 2 * Math.hypot(cp.width, cp.height)
            x: cp.mx - cp.hole - band; y: cp.my - cp.hole - band
            width: 2 * (cp.hole + band); height: width; radius: width / 2
            color: "transparent"
            border.width: band; border.color: Qt.rgba(0, 0, 0, 0.6)
        }
        Rectangle {
            x: cp.mx - cp.hole; y: cp.my - cp.hole
            width: 2 * cp.hole; height: width; radius: cp.hole
            color: "transparent"
            border.width: 3; border.color: sampler.hex
            Rectangle { anchors.fill: parent; anchors.margins: -2; radius: width / 2; color: "transparent"; border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.8) }
        }
        Timer { id: flashTimer; interval: 1400; onTriggered: cp.flash = "" }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.CrossCursor
            onPositionChanged: (m) => cp.aim(m.x, m.y)
            onClicked: (m) => {
                if (m.button === Qt.RightButton) colorPicker.cancel();
                else if (m.modifiers & Qt.ShiftModifier) cp.keepCurrent();
                else colorPicker.finish(sampler.hex);
            }
        }

        PickLoupe {
            id: loupe
            visible: frozenImg.status === Image.Ready
            block: sampler.block; hex: sampler.hex
            readonly property real gap: cp.hole + 18
            x: cp.mx + gap + width > cp.width ? cp.mx - gap - width : cp.mx + gap
            y: Math.max(8, Math.min(cp.height - height - 8, cp.my - height / 2))
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 40
            width: hint.implicitWidth + 36; height: 40; radius: m3.cPanel(20)
            color: cp.flash !== "" ? pal.primary : (globalState.glassMode ? ga(pal.surfaceHigh, 0.92) : pal.surfaceHigh)
            Text {
                id: hint
                anchors.centerIn: parent
                text: cp.flash !== "" ? cp.flash : tr("cp_hint")
                color: cp.flash !== "" ? pal.colorOnPrimary : pal.colorOnSurface
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            }
        }
    }
}
