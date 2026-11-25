import QtQuick

ShapeView {
    id: as
    property var seq: ["Cookie9Sided", "Sunny", "Clover4Leaf", "Pentagon", "Flower", "Gem", "Heart", "SoftBurst"]
    property int idx: 0
    property int interval: 1800
    property real spinStep: 45
    property bool running: true
    property string morphToken: "spatialSlow"
    from: seq[(idx + seq.length - 1) % seq.length]
    to: seq[idx]
    t: am.value
    rot: ar.value
    Spring { id: am; mp: as.mp; target: 1; token: as.morphToken }
    Spring { id: ar; mp: as.mp; target: 0; token: as.morphToken; eps: 0.01 }
    Timer {
        interval: as.interval; repeat: true; running: as.running && as.visible
        onTriggered: { as.idx = (as.idx + 1) % as.seq.length; am.snap(0); am.target = 1; ar.target += as.spinStep }
    }
}
