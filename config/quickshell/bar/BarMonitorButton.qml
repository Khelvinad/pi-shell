import QtQuick
import QtQuick.Layouts
import Quickshell
import QtQuick.Shapes
import ".."
import "../ui"

// Bar module: CPU liquid pill; hover/click opens the monitor card bulge, scroll rotates its pages
Item {
    id: monBtn
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    property alias btnHover: monBtnHover
    visible: globalState.barModules.monitor
    Layout.alignment: Qt.AlignCenter
    // CPU liquid pill: fills with load, spinning M3E flower speeds up with it, error tone above 75 %
    readonly property real cpu: Math.max(0, Math.min(100, globalState.cpuPercent))
    readonly property bool isHighLoad: cpu > 75
    readonly property bool open: monBulgePopup.isOpen && monBulgePopup.anchorItem === monBtn
    implicitWidth: vert ? 28 : (isHighLoad ? 92 : 82)
    implicitHeight: vert ? (isHighLoad ? 64 : 56) : 28
    Behavior on implicitWidth { M3SpringAnim { token: "spatialDefault" } }
    Behavior on implicitHeight { M3SpringAnim { token: "spatialDefault" } }
    // pills bars: the liquid pill itself is the module's pill (bar/BarPill.qml geometry)
    readonly property bool pills: !!(parent && parent.pillsOn)
    readonly property bool ownPills: pills
    readonly property real pThick: pills ? parent.pillThick : 0
    readonly property real pPad: pills ? parent.pillPad : 0

    Rectangle {
        id: pill
        x: !monBtn.pills ? 0 : monBtn.vert ? (monBtn.width - monBtn.pThick) / 2 : -monBtn.pPad
        y: !monBtn.pills ? 0 : monBtn.vert ? -monBtn.pPad : (monBtn.height - monBtn.pThick) / 2
        width: !monBtn.pills ? monBtn.width : monBtn.vert ? monBtn.pThick : monBtn.width + monBtn.pPad * 2
        height: !monBtn.pills ? monBtn.height : monBtn.vert ? monBtn.height + monBtn.pPad * 2 : monBtn.pThick
        radius: monBtn.pills ? Math.min(width, height) / 2 : m3.cBar(Math.min(width, height) / 2)
        clip: true
        color: {
            if (monBtn.pills && !monBtn.isHighLoad) return ga(pal.surface, currentFrameOpacity());
            var c = monBtn.isHighLoad ? m3.errorContainer : m3.surfaceContainerHigh; return globalState.glassMode ? ga(c, 0.75) : c;
        }
        Behavior on color { M3ColorAnim {} }
        border.width: monBtn.open ? 1.5 : 0
        border.color: monBtn.isHighLoad ? m3.error : m3.primary

        Spring { id: fillS; token: "spatialDefault"; eps: 0.0005; target: monBtn.cpu / 100 }
        Rectangle {
            id: liquid
            readonly property real f: Math.max(0, Math.min(1, fillS.value))
            x: 0
            y: monBtn.vert ? pill.height - height : 0
            // starts as a bubble under the flower and stretches out with the load
            width: monBtn.vert ? pill.width : pill.height + (pill.width - pill.height) * f
            height: monBtn.vert ? pill.width + (pill.height - pill.width) * f : pill.height
            radius: pill.radius
            color: monBtn.isHighLoad ? m3.error : m3.primaryContainer
            Behavior on color { M3ColorAnim {} }
        }
        StateLayer {
            anchors.fill: parent
            radius: pill.radius
            color: monBtn.isHighLoad ? m3.inkErrorContainer : m3.inkSurface
            hovered: monBtnHover.hovered; pressed: false
        }

        // the flower sits in the liquid bubble (left / bottom end); the number follows it
        Grid {
            readonly property real inset: (Math.min(pill.width, pill.height) - 15) / 2
            x: monBtn.vert ? (pill.width - width) / 2 : inset
            y: monBtn.vert ? pill.height - height - inset : (pill.height - height) / 2
            columns: monBtn.vert ? 1 : 2
            layoutDirection: Qt.LeftToRight
            spacing: monBtn.vert ? 5 : 9
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            Item {
                id: flowerIcon
                width: 15; height: 15
                // vertical: number above, flower at the bottom (inside the bubble) → swap the two rows
                transform: Translate { y: monBtn.vert ? pctText.height + 5 : 0 }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: 0
                        strokeColor: "transparent"
                        // the flower always sits on the liquid bubble → use the bubble's ink
                        fillColor: monBtn.isHighLoad ? m3.inkError : m3.inkPrimaryContainer
                        Behavior on fillColor { M3ColorAnim {} }
                        PathSvg {
                            path: "M 7.5 0.5 C 9.1 0.5 9.5 3.7 10.7 4.5 C 11.9 5.3 14.5 6.1 14.5 7.5 C 14.5 8.9 11.9 9.7 10.7 10.5 C 9.5 11.3 9.1 14.5 7.5 14.5 C 5.9 14.5 5.5 11.3 4.3 10.5 C 3.1 9.7 0.5 8.9 0.5 7.5 C 0.5 6.1 3.1 5.3 4.3 4.5 C 5.5 3.7 5.9 0.5 7.5 0.5 Z"
                        }
                    }
                }
                // 25 fps spin from real elapsed time (late ticks keep the speed); paused when the bar is hidden
                Timer {
                    interval: 40
                    repeat: true
                    running: monBtn.visible && !globalState.lockScreenActive && !globalState.frameEffectivelyHidden && !globalState.wpFullscreenActive
                    property double last: 0
                    onRunningChanged: last = 0
                    onTriggered: {
                        const now = Date.now();
                        const dt = last > 0 ? Math.min(0.2, (now - last) / 1000) : 0.04;
                        last = now;
                        const rpm = 14 + monBtn.cpu * 1.5;
                        flowerIcon.rotation = (flowerIcon.rotation + rpm * 6 * dt) % 360;
                    }
                }
            }
            Text {
                id: pctText
                transform: Translate { y: monBtn.vert ? -(flowerIcon.height + 5) : 0 }
                text: Math.round(monBtn.cpu) + (monBtn.vert ? "" : "%")
                font.family: globalState.fontSecondary
                font.pixelSize: Math.round((monBtn.vert ? (monBtn.cpu >= 99.5 ? 8 : 10) : 15) * globalState.fontScale)
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                // high load: ink over the liquid once it reaches the number (~55 %), else over the empty track
                color: monBtn.isHighLoad ? m3.inkError : (monBtn.cpu >= 55 ? m3.inkPrimaryContainer : m3.inkSurface)
                Behavior on color { M3ColorAnim {} }
            }
        }
    }

    HoverHandler {
        id: monBtnHover
        onHoveredChanged: {
            if (globalState.desktopEditMode) return;
            if (hovered) { monBulgePopup.trigger = monBtn; monBulgePopup.show(); }
            else monBulgePopup.scheduleClose();
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property real acc: 0
        property double last: 0
        onClicked: if (!globalState.desktopEditMode) { monBulgePopup.trigger = monBtn; monBulgePopup.show(); }
        // Scroll rotates the bulge card's pages (opening it first if needed)
        onWheel: (w) => {
            if (globalState.desktopEditMode) return;
            monBulgePopup.trigger = monBtn;
            if (!monBulgePopup.isOpen) { monBulgePopup.show(); acc = 0; return; }
            acc += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
            var now = Date.now();
            if (Math.abs(acc) >= 120 && now - last > 180) { monBulgePopup.step(acc < 0 ? 1 : -1); last = now; acc = 0; }
        }
    }
}
