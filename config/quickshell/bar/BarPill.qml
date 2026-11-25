import QtQuick

// Pill behind one bar module on a "pills" bar; the module's group says whether pills are on and their size
Rectangle {
    id: pill
    objectName: "barPill"
    readonly property Item mod: parent
    readonly property Item group: mod ? mod.parent : null
    readonly property bool on: !!(group && group.pillsOn) && mod.visible && !mod.ownPills && mod.width > 3 && mod.height > 3
    readonly property bool vert: !!(group && group.pillsVert)
    readonly property real thick: group && group.pillThick ? group.pillThick : 40
    readonly property real pad: group && group.pillPad !== undefined ? group.pillPad : 8
    readonly property real len: Math.max(thick, (vert ? mod.height : mod.width) + pad * 2)
    z: -1
    visible: on
    width: vert ? thick : len
    height: vert ? len : thick
    x: mod ? (mod.width - width) / 2 : 0
    y: mod ? (mod.height - height) / 2 : 0
    radius: Math.min(width, height) / 2
    color: pal.surface
    opacity: currentFrameOpacity()
    border.width: globalState.panelBorderW
    border.color: globalState.panelBorderColor
}
