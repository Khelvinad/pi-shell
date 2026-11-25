import QtQuick

Rectangle {
    required property var ls
    anchors.fill: parent
    visible: ls.confirmKind !== ""
    color: Qt.rgba(0, 0, 0, ls.light ? 0.25 : 0.5)
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {}; onClicked: ls.confirmKind = "" }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - ls.px(48), ls.px(420))
        height: cfCol.implicitHeight + ls.px(44)
        radius: ls.rc(26)
        color: ls.cPop
        border.width: 1; border.color: ls.cLine
        MouseArea { anchors.fill: parent }
        Column {
            id: cfCol
            x: ls.px(22); y: ls.px(22); width: parent.width - ls.px(44)
            spacing: ls.px(14)
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: ls.tx("¿Descartar los cambios?", "Discard changes?")
                font.family: ls.fA; font.pixelSize: ls.px(16); font.weight: Font.DemiBold; color: ls.cText
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: ls.confirmKind === "source" ? ls.tx("Al cambiar de fuente se pierde lo que no hayas guardado.", "Switching source loses what you haven't saved.")
                                                  : ls.tx("Hay cambios sin guardar en la letra o en el audio.", "There are unsaved changes to the lyrics or audio.")
                font.family: ls.fB; font.pixelSize: ls.px(12); color: ls.cVar
            }
            Row {
                anchors.right: parent.right
                spacing: ls.px(8)
                Pill { label: ls.tx("Seguir editando", "Keep editing"); onClicked: { ls.confirmKind = ""; ls.forceActiveFocus(); } }
                Pill { label: ls.tx("Descartar", "Discard"); primary: true; danger: true; onClicked: ls.confirmYes() }
            }
        }
    }
}
