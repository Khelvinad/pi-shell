import QtQuick

// Repeating layer: one period baked into a texture and drawn as a few tiled quads
Item {
    id: view
    property var fld: null
    readonly property real tw: fld.layerData.wrapX * fld.cell
    readonly property real th: fld.layerData.wrapY * fld.cell
    readonly property int nx: Math.ceil(width / tw) + 1
    readonly property int ny: Math.ceil(height / th) + 1
    readonly property real bx: ((fld.ox % tw) + tw) % tw - tw
    readonly property real by: ((fld.oy % th) + th) % th - th
    SceneBake {
        id: bake
        fld: view.fld
        boxW: view.tw; boxH: view.th
        quality: typeof view.fld.layerData.bake === "number" ? view.fld.layerData.bake : 1
        showTexture: false
    }
    Repeater {
        model: view.nx * view.ny
        ShaderEffect {
            required property int index
            property variant source: bake.texture
            x: view.bx + (index % view.nx) * view.tw
            y: view.by + Math.floor(index / view.nx) * view.th
            width: view.tw; height: view.th
        }
    }
}
