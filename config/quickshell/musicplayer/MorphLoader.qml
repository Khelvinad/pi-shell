import QtQuick
import QtQuick.Window

Item {
    id: ml
    property var mp: null
    property real size: 48
    property color fillColor: mp.cPrimary
    property bool running: visible
    property bool contained: false
    property color containerColor: mp.cPrimCont
    width: size; height: size
    readonly property var seq: ["SoftBurst", "Cookie9Sided", "Pentagon", "Pill", "Sunny", "Cookie4Sided", "Oval"]
    property int idx: 0
    property real spin: 0
    Spring { mp: ml.mp; id: mlM; target: 1; stiffness: 200; dampingRatio: 0.6 }
    Spring { mp: ml.mp; id: mlR; target: 0; stiffness: 200; dampingRatio: 0.6; eps: 0.01 }
    NumberAnimation on spin { from: 0; to: 360; duration: 4666; loops: Animation.Infinite; running: ml.running && ml.visible }
    Timer {
        interval: 650; repeat: true; running: ml.running && ml.visible
        onTriggered: { ml.idx = (ml.idx + 1) % ml.seq.length; mlM.snap(0); mlM.target = 1; mlR.target += 90; }
    }
    Rectangle { anchors.fill: parent; radius: mp.rc(width / 2); color: ml.containerColor; visible: ml.contained }
    ShapeView {
        mp: ml.mp
        anchors.centerIn: parent
        width: ml.size * (ml.contained ? 0.72 : 0.84); height: width
        from: ml.seq[(ml.idx + ml.seq.length - 1) % ml.seq.length]; to: ml.seq[ml.idx]
        t: mlM.value; rot: ml.spin + mlR.value; fill: ml.fillColor; inset: 0.95
    }
}
