import QtQuick
import QtQuick.Layouts
import "../ui"
import "../colorpick/ColorMath.js" as CM

// Preset seed swatches (own ones deletable on hover) and the "+" opening the color editor
Flow {
    id: psw
    property bool editorOpen: false
    Layout.fillWidth: true
    spacing: 10
    Repeater {
        model: globalState.presetPalettes
        delegate: Item {
            id: sdSw
            required property var modelData
            readonly property bool sel: globalState.presetPaletteKey === modelData.key
            readonly property string seed: presetRoles.seedOf(modelData)
            property bool removing: false
            width: 44; height: 44
            Spring { id: sdSwM; target: sdSw.sel ? 1 : 0; token: "spatialFast"; eps: 0.002 }
            Spring { id: sdHov; target: sdSw.modelData.custom && !sdSw.removing && (swMa.containsMouse || delMa.containsMouse) ? 1 : 0; token: "effectsFast"; eps: 0.01 }
            Spring {
                id: sdGone
                target: sdSw.removing ? 0 : 1; token: "spatialFast"; eps: 0.01
                onValueChanged: if (sdSw.removing && value < 0.08) colorPalettes.removePreset(sdSw.modelData.key)
            }
            Item {
                anchors.fill: parent
                scale: Math.max(0, sdGone.value)
                opacity: Math.max(0, Math.min(1, sdGone.value))
                MShape {
                    anchors.fill: parent
                    from: "Circle"; to: m3.accentShape
                    t: sdSwM.value; rot: 40 * sdSwM.value
                    inset: 0.78 + 0.16 * sdSwM.value
                    fill: sdSw.seed
                }
                EIcon {
                    anchors.centerIn: parent
                    opacity: Math.max(0, Math.min(1, sdSwM.value))
                    name: "check"; size: 18
                    color: CM.inkOn(sdSw.seed)
                }
            }
            MouseArea {
                id: swMa
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (m) => {
                    if (m.button === Qt.RightButton) { if (sdSw.modelData.custom) sdSw.removing = true; }
                    else setPresetPalette(sdSw.modelData.key);
                }
            }
            Rectangle {
                visible: sdHov.value > 0.01
                x: parent.width - width + 2; y: -2
                width: 20; height: 20; radius: 10
                scale: 0.5 + 0.5 * Math.max(0, sdHov.value)
                opacity: Math.max(0, Math.min(1, sdHov.value))
                color: m3.error
                border.width: 2; border.color: m3.surfaceContainerLow
                EIcon { anchors.centerIn: parent; name: "close"; size: 14; color: m3.inkError }
                MouseArea { id: delMa; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sdSw.removing = true }
            }
        }
    }
    Item {
        id: addSw
        width: 44; height: 44
        readonly property color gray: m3.dark ? "#5C5C5C" : "#BDBDBD"
        Spring { id: addM; target: psw.editorOpen ? 1 : 0; token: "spatialFast"; eps: 0.002 }
        MShape {
            anchors.fill: parent
            from: "Circle"; to: m3.accentShape
            t: addM.value; rot: 40 * addM.value
            inset: 0.78 + 0.16 * addM.value
            fill: addSw.gray
        }
        EIcon { anchors.centerIn: parent; name: "add"; size: 22; rotation: 45 * addM.value; color: m3.dark ? "#F2F2F2" : "#2B2B2B" }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: psw.editorOpen = !psw.editorOpen }
    }
}
