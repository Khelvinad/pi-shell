import QtQuick
import QtQuick.Window
import "../ui" as RcUi

Rectangle {
    id: fld
    readonly property var win: Window.window
    property alias text: fin.text
    property alias input: fin
    property string placeholder: ""
    property string glyph: ""
    default property alias extra: fldRight.data
    signal accepted()
    signal shiftAccepted()
    signal escaped()
    signal downPressed()
    signal edited(string t)
    implicitHeight: win.px(32)
    radius: win.rc(Math.min(win.px(8), height / 2))
    color: win.bgField
    border.width: 1
    border.color: fin.activeFocus ? win.cPrimary : win.ga(win.cMuted, win.alloyLine * 0.65)
    Glyph {
        id: fldIco
        visible: fld.glyph !== ""
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: fld.glyph
        size: win.px(17)
        color: fin.activeFocus ? win.cPrimary : win.cMuted
    }
    TextInput {
        id: fin
        anchors.left: fldIco.visible ? fldIco.right : parent.left
        anchors.leftMargin: fldIco.visible ? 6 : 14
        anchors.right: fldRight.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        color: win.cOnSurface
        font.family: win.fontB
        font.pixelSize: win.px(12.5)
        selectByMouse: true
        selectionColor: win.ga(win.cPrimary, 0.45)
        selectedTextColor: win.cOnSurface
        onAccepted: fld.accepted()
        onTextEdited: fld.edited(text)
        Keys.onPressed: (e) => {
            if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && (e.modifiers & Qt.ShiftModifier)) { fld.shiftAccepted(); e.accepted = true; }
        }
        Keys.onEscapePressed: (e) => { fld.escaped(); e.accepted = true; }
        Keys.onDownPressed: (e) => { fld.downPressed(); e.accepted = true; }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: fin.text === "" && fin.preeditText === ""
            text: fld.placeholder
            font: fin.font
            color: win.cMuted
            elide: Text.ElideRight; RcUi.Marquee {}
            width: fin.width
        }
    }
    Row {
        id: fldRight
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
    }
}
