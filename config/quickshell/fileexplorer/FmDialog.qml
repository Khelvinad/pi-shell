import QtQuick
import "../appkit"

Rectangle {
    property alias dlgField: dlgField
    required property var fm
    anchors.fill: parent
    visible: fm.dlgKind !== ""
    z: 80
    color: Qt.rgba(0, 0, 0, fm.light ? 0.22 : 0.42)
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {} }
    Rectangle {
        id: dlgCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, fm.px(440))
        height: dlgCol.height + 44
        radius: fm.rc(28)
        color: fm.bgPop
        border.width: 1
        border.color: fm.lineCol
        MouseArea { anchors.fill: parent }
        Column {
            id: dlgCol
            x: 22
            y: 22
            width: dlgCard.width - 44
            spacing: 14
            Row {
                spacing: 10
                Rectangle {
                    width: fm.px(36)
                    height: width
                    radius: fm.rc(width / 2)
                    color: fm.ga(fm.dlgDanger ? fm.cError : fm.cPrimary, 0.18)
                    Glyph {
                        anchors.centerIn: parent
                        text: fm.dlgKind === "compress" ? "folder_zip" : fm.dlgKind === "confirm" ? (fm.dlgDanger ? "warning" : "help") : "edit"
                        size: fm.px(19)
                        color: fm.dlgDanger ? fm.cError : fm.cPrimary
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: fm.dlgTitle
                    font.family: fm.fontA
                    font.pixelSize: fm.px(16)
                    font.weight: Font.DemiBold
                    color: fm.cOnSurface
                }
            }
            Text {
                visible: fm.dlgText !== ""
                width: parent.width
                text: fm.dlgText
                wrapMode: Text.Wrap
                font.family: fm.fontB
                font.pixelSize: fm.px(12.5)
                color: fm.cOnSurfVar
            }
            AppField {
                id: dlgField
                visible: fm.dlgKind === "input" || fm.dlgKind === "compress"
                width: parent.width
                height: fm.px(38)
                onAccepted: fm.acceptDlg(dlgField.text)
                onEscaped: fm.closeDlg()
            }
            Seg {
                visible: fm.dlgKind === "compress"
                width: parent.width
                current: fm.dlgFormat
                options: [
                    { value: "zip", label: "ZIP", icon: "folder_zip" },
                    { value: "tar.gz", label: "TAR.GZ", icon: "inventory_2" },
                    { value: "7z", label: "7Z", icon: "compress" }
                ]
                onPicked: (v) => fm.dlgFormat = v
            }
            Item {
                width: parent.width
                height: dlgBtns.height
                Row {
                    id: dlgBtns
                    anchors.right: parent.right
                    spacing: 8
                    AppPillBtn { label: fm.tx("Cancelar", "Cancel"); onClicked: fm.closeDlg() }
                    AppPillBtn {
                        label: fm.dlgOk
                        primary: true
                        danger: fm.dlgDanger
                        onClicked: fm.acceptDlg(dlgField.text)
                    }
                }
            }
        }
    }
}
