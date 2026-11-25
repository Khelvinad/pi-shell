import QtQuick

// Bar module slot: state layer + tonal container while its menu is open
Item {
    id: ebs
    property bool active: false
    property bool hovered: false
    property bool pressed: false
    property color activeColor: m3.glassy(m3.secondaryContainer, 0.75)
    property real restRadius: m3.cBar(Math.min(width, height) / 2)
    z: -1
    // pills bars: the layers cover the module's pill (same geometry as bar/BarPill.qml)
    readonly property Item grp: parent && parent.parent ? parent.parent : null
    readonly property bool pills: !!(grp && grp.pillsOn)
    readonly property bool pv: !!(grp && grp.pillsVert)
    readonly property real pt: pills ? grp.pillThick : 0
    readonly property real plen: pills ? Math.max(pt, (pv ? height : width) + grp.pillPad * 2) : 0
    readonly property real lx: !pills ? 0 : pv ? (width - pt) / 2 : (width - plen) / 2
    readonly property real ly: !pills ? 0 : pv ? (height - plen) / 2 : (height - pt) / 2
    readonly property real lw: !pills ? width : pv ? pt : plen
    readonly property real lh: !pills ? height : pv ? plen : pt
    Spring { id: ebsR; token: "spatialFast"; eps: 0.05; target: ebs.pills ? Math.min(ebs.lw, ebs.lh) / 2 : ebs.pressed ? m3.cBar(6) : (ebs.active ? m3.cBar(9) : ebs.restRadius) }
    Spring { id: ebsA; token: "effectsFast"; target: ebs.active ? 1 : 0 }
    Rectangle { x: ebs.lx; y: ebs.ly; width: ebs.lw; height: ebs.lh; radius: Math.max(0, ebsR.value); color: ebs.activeColor; opacity: Math.max(0, Math.min(1, ebsA.value)) }
    StateLayer { x: ebs.lx; y: ebs.ly; width: ebs.lw; height: ebs.lh; radius: Math.max(0, ebsR.value); color: m3.inkSurface; hovered: ebs.hovered; pressed: ebs.pressed }
}
