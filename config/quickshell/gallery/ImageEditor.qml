import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import "../appkit"

Rectangle {
    id: imgEditor
    required property var gal
    property alias ieTextInput: ieArea.ieTextInput
    property alias iePage: ieArea.iePage
    property alias ieTop: ieTop
    property alias ieTools: ieTools
    anchors.fill: parent
    visible: gal.imgEdit !== null
    z: 70
    color: gal.light ? "#202020" : "#0c0c0c"

    RowLayout {
        id: ieTop
        x: gal.px(12); width: parent.width - gal.px(24)
        height: gal.px(64)
        spacing: gal.px(8)
        IconBtn { onDark: true; glyph: "close"; onClicked: gal.closeImageEditor() }
        Text {
            Layout.fillWidth: true
            text: gal.tx("Editar imagen", "Edit image")
            font.family: gal.fontA; font.pixelSize: gal.px(17); font.weight: Font.Bold
            color: "white"
        }
        IconBtn { onDark: true; glyph: "undo"; enabled: gal.ieHistory.length > 0 || gal.ieEditingText; onClicked: gal.ieUndo() }
        PillBtn {
            glyph: "save"; label: gal.tx("Guardar", "Save"); primary: true
            enabled: !gal.ieBusy
            onClicked: gal.saveMenu = !gal.saveMenu
        }
    }

    ImageCanvas { id: ieArea; gal: imgEditor.gal; imgEditor: imgEditor }

    ImageTools { id: ieTools; gal: imgEditor.gal; imgEditor: imgEditor }

    Rectangle {
        anchors.fill: parent
        visible: gal.ieBusy
        color: Qt.rgba(0, 0, 0, 0.5)
        MouseArea { anchors.fill: parent }
        BusyIndicator { anchors.centerIn: parent; running: gal.ieBusy }
    }
}
