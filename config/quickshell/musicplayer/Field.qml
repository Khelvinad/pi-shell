import QtQuick
import QtQuick.Window
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: fld
    property var mp: null
    property alias text: fin.text
    property alias input: fin
    property string placeholder: ""
    property string glyph: ""
    default property alias extra: fldRight.data
    signal accepted()
    signal escaped()
    signal edited(string t)
    implicitHeight: mp.px(48)
    radius: mp.rc(height / 2)
    color: mp.m3Highest
    border.width: fin.activeFocus ? 2 : 0
    border.color: mp.cPrimary
    Spring { mp: fld.mp; id: fldS; token: "effectsFast"; target: fldMa.containsMouse && !fin.activeFocus ? 0.08 : 0 }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: mp.cOnSurface; opacity: Math.max(0, fldS.value) }
    Glyph {
        id: fldIco
        visible: fld.glyph !== ""
        anchors.left: parent.left
        anchors.leftMargin: mp.px(16)
        anchors.verticalCenter: parent.verticalCenter
        text: fld.glyph
        size: mp.px(22)
        color: fin.activeFocus ? mp.cPrimary : mp.cOnSurfVar
    }
    TextInput {
        id: fin
        anchors.left: fldIco.visible ? fldIco.right : parent.left
        anchors.leftMargin: fldIco.visible ? mp.px(12) : mp.px(20)
        anchors.right: fldRight.left
        anchors.rightMargin: mp.px(6)
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        color: mp.cOnSurface
        font.family: mp.fontB
        font.pixelSize: mp.px(16)
        selectByMouse: true
        selectionColor: mp.ga(mp.cPrimary, 0.45)
        selectedTextColor: mp.cOnSurface
        onAccepted: fld.accepted()
        onTextEdited: fld.edited(text)
        Keys.onEscapePressed: (e) => { fld.escaped(); e.accepted = true; }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: fin.text === "" && fin.preeditText === ""
            text: fld.placeholder
            font: fin.font
            color: mp.cOnSurfVar
            elide: Text.ElideRight; RcUi.Marquee {}
            width: fin.width
        }
    }
    Row {
        id: fldRight
        anchors.right: parent.right
        anchors.rightMargin: mp.px(6)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
    }
    MouseArea { id: fldMa; anchors.fill: parent; z: -1; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: fin.forceActiveFocus() }
}
