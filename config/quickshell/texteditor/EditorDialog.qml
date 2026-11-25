pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "../appkit"

Rectangle {
    id: dlgLayer
    required property var ed
    property alias dlgField: dlgField
    anchors.fill: parent
    visible: ed.dlgKind !== ""
    z: 80
    color: Qt.rgba(0, 0, 0, ed.light ? 0.22 : 0.42)
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {} }
    Rectangle {
        id: dlgCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, ed.px(ed.dlgKind === "saveas" ? 560 : 460))
        height: dlgCol.height + 44
        radius: ed.rc(28)
        color: ed.bgPop
        border.width: 1
        border.color: ed.lineCol
        MouseArea { anchors.fill: parent }
        Column {
            id: dlgCol
            x: 22
            y: 22
            width: dlgCard.width - 44
            spacing: 14
            Row {
                spacing: 10
                width: parent.width
                Rectangle {
                    id: dlgIco
                    width: ed.px(36)
                    height: width
                    radius: ed.rc(width / 2)
                    color: ed.ga(ed.dlgDanger ? ed.cError : ed.cPrimary, 0.18)
                    Glyph {
                        anchors.centerIn: parent
                        text: ed.dlgKind === "saveas" ? "save_as" : ed.dlgKind === "choice" ? "help" : ed.dlgKind === "confirm" ? (ed.dlgDanger ? "warning" : "help") : "edit"
                        size: ed.px(19)
                        color: ed.dlgDanger ? ed.cError : ed.cPrimary
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - dlgIco.width - 10
                    text: ed.dlgTitle
                    wrapMode: Text.Wrap
                    font.family: ed.fontA
                    font.pixelSize: ed.px(16)
                    font.weight: Font.DemiBold
                    color: ed.cOnSurface
                }
            }
            Text {
                visible: ed.dlgText !== ""
                width: parent.width
                text: ed.dlgText
                wrapMode: Text.Wrap
                font.family: ed.fontB
                font.pixelSize: ed.px(12.5)
                color: ed.cOnSurfVar
            }

            SaveAsNav { id: saNav; ed: dlgLayer.ed }
            SaveAsList { id: saListBox; ed: dlgLayer.ed; dlgLayer: dlgLayer }

            AppField {
                id: dlgField
                visible: ed.dlgKind === "input" || ed.dlgKind === "saveas"
                width: parent.width
                height: ed.px(38)
                glyph: ed.dlgKind === "saveas" ? "draft" : ""
                placeholder: ed.dlgKind === "saveas" ? ed.tx("Nombre del archivo (o ruta)", "File name (or path)") : ""
                onAccepted: ed.acceptDlg(dlgField.text)
                onEscaped: ed.closeDlg()
            }
            Item {
                width: parent.width
                height: dlgBtns.height
                Row {
                    id: dlgBtns
                    anchors.right: parent.right
                    spacing: 8
                    AppPillBtn { visible: ed.dlgKind !== "choice"; label: ed.tx("Cancelar", "Cancel"); onClicked: ed.closeDlg() }
                    AppPillBtn {
                        visible: ed.dlgKind !== "choice"
                        label: ed.dlgOk
                        primary: true
                        danger: ed.dlgDanger
                        onClicked: ed.acceptDlg(dlgField.text)
                    }
                    Repeater {
                        model: ed.dlgKind === "choice" ? ed.dlgButtons : []
                        delegate: AppPillBtn {
                            required property var modelData
                            label: modelData.label
                            primary: !!modelData.primary
                            danger: !!modelData.danger
                            onClicked: ed.pickChoice(modelData)
                        }
                    }
                }
            }
        }
    }
}
