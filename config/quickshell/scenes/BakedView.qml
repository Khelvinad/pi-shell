import QtQuick

// Bounded layer baked whole: the texture covers all the camera can reveal; only its quad moves
Item {
    id: view
    property var fld: null
    readonly property real reachX: fld.boundX * fld.depth
    readonly property real reachY: fld.boundY * fld.depth
    readonly property real bx: Math.floor(-fld.originX - reachX) - 2
    readonly property real by: Math.floor(-fld.originY - reachY) - 2
    Item {
        x: view.fld.ox; y: view.fld.oy
        SceneBake {
            x: view.bx; y: view.by
            fld: view.fld
            boxX: view.bx; boxY: view.by
            boxW: Math.ceil(view.width + 2 * view.reachX) + 4
            boxH: Math.ceil(view.height + 2 * view.reachY) + 4
        }
    }
}
