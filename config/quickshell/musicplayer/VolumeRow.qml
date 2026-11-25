import QtQuick
import QtQuick.Window

Item {
    id: vr
    property var mp: null
    property bool collapsible: false
    readonly property real fullW: mp.px(150)
    readonly property bool engaged: vrHov.hovered || vrMa.pressed
    readonly property bool open: !collapsible || engaged || vrLinger.running
    onEngagedChanged: if (!engaged) vrLinger.restart()
    Timer { id: vrLinger; interval: 280 }
    Spring { mp: vr.mp; id: vrOpen; token: "spatialDefault"; eps: 0.002; target: vr.open ? 1 : 0 }
    readonly property real f: Math.max(0, vrOpen.value)
    HoverHandler { id: vrHov }
    width: vrBtn.width + (fullW - vrBtn.width) * f
    height: mp.px(44)
    IconBtn {
        id: vrBtn
        mp: vr.mp
        x: vr.collapsible ? vr.width - width : 0
        anchors.verticalCenter: parent.verticalCenter
        glyph: mp.muted || mp.volume === 0 ? "volume_off" : mp.volume < 0.4 ? "volume_down" : "volume_up"
        tip: mp.muted ? mp.tx("Activar sonido (M)", "Unmute (M)") : mp.tx("Silenciar (M)", "Mute (M)")
        onClicked: mp.muted = !mp.muted
    }
    Item {
        id: vrBody
        x: vr.collapsible ? 0 : vrBtn.width
        width: vr.width - vrBtn.width
        height: parent.height
        clip: true
        visible: vr.f > 0.01
        opacity: Math.min(1, vr.f)
        Item {
            x: vr.collapsible ? vrBody.width - width : 0
            width: vr.fullW - vrBtn.width
            height: parent.height
            Item {
                id: vrTrack
                x: vr.collapsible ? 0 : mp.px(8)
                width: parent.width - vrPct.width - mp.px(16)
                anchors.verticalCenter: parent.verticalCenter
                height: mp.px(44)
                readonly property real v: mp.muted ? 0 : mp.volume
                readonly property real trackH: mp.px(16)
                readonly property real gap: mp.px(5)
                readonly property real hx: 2 + v * (width - 4)
                Spring { mp: vr.mp; id: vrHw; token: "spatialFast"; eps: 0.02; target: vrMa.pressed ? 2 : 4 }
                readonly property real hwPx: mp.px(vrHw.value)
                Rectangle {
                    x: 0; y: (parent.height - vrTrack.trackH) / 2; height: vrTrack.trackH
                    width: Math.max(0, vrTrack.hx - vrTrack.hwPx / 2 - vrTrack.gap)
                    visible: width > 0.5
                    color: mp.muted ? mp.m3Outline : mp.cPrimary
                    topLeftRadius: mp.rc(height / 2); bottomLeftRadius: mp.rc(height / 2)
                    topRightRadius: mp.rc(Math.min(2, width / 2)); bottomRightRadius: mp.rc(Math.min(2, width / 2))
                }
                Rectangle {
                    x: vrTrack.hx + vrTrack.hwPx / 2 + vrTrack.gap; y: (parent.height - vrTrack.trackH) / 2; height: vrTrack.trackH
                    width: Math.max(0, vrTrack.width - x)
                    visible: width > 0.5
                    color: mp.m3SecCont
                    topRightRadius: mp.rc(height / 2); bottomRightRadius: mp.rc(height / 2)
                    topLeftRadius: mp.rc(Math.min(2, width / 2)); bottomLeftRadius: mp.rc(Math.min(2, width / 2))
                }
                Rectangle {
                    width: vrTrack.hwPx; height: mp.px(40); radius: mp.rc(width / 2)
                    x: vrTrack.hx - width / 2; y: (parent.height - height) / 2
                    color: mp.muted ? mp.m3Outline : mp.cPrimary
                }
                MouseArea {
                    id: vrMa
                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    function set(mx) { mp.setVolume((mx - 2) / Math.max(1, vrTrack.width - 4)); }
                    onPressed: (m) => set(m.x)
                    onPositionChanged: (m) => { if (pressed) set(m.x); }
                    onWheel: (w) => { w.accepted = false; }
                }
            }
            T {
                id: vrPct
                mp: vr.mp
                x: vrTrack.x + vrTrack.width + mp.px(8)
                anchors.verticalCenter: parent.verticalCenter
                width: mp.px(36)
                horizontalAlignment: Text.AlignRight
                role: "labelMedium"
                text: Math.round((mp.muted ? 0 : mp.volume) * 100) + "%"
                color: mp.cOnSurfVar
            }
        }
    }
}
