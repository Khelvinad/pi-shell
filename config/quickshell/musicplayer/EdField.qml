import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import "../ui" as RcUi

Rectangle {
    id: ef
    property var mp: null
    property string key: ""
    property string label: ""
    property bool numeric: false
    property bool touched: false
    property alias text: efIn.text
    Layout.minimumWidth: mp.px(120)
    Layout.preferredWidth: 10
    implicitHeight: mp.px(56)
    color: mp.m3Highest
    topLeftRadius: mp.rc(mp.px(4)); topRightRadius: mp.rc(mp.px(4))
    Component.onCompleted: { mp.edFieldItems[key] = ef; load(); }
    function load() {
        var v = mp.edVals[ef.key];
        ef.touched = false;
        efIn.text = v === mp.mixedVal || v === undefined ? "" : v;
    }
    Connections { target: mp; function onEdRevChanged() { ef.load(); } }
    Spring { mp: ef.mp; id: efS; token: "effectsFast"; target: efMa.containsMouse && !efIn.activeFocus ? 0.08 : 0 }
    Rectangle { anchors.fill: parent; topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius; color: mp.cOnSurface; opacity: Math.max(0, efS.value) }
    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: efIn.activeFocus ? 2 : 1
        color: efIn.activeFocus ? mp.cPrimary : mp.cOnSurfVar
    }
    T {
        mp: ef.mp
        x: mp.px(16); y: mp.px(7)
        width: parent.width - mp.px(32)
        role: "bodySmall"
        text: ef.label
        color: efIn.activeFocus ? mp.cPrimary : mp.cOnSurfVar
    }
    MouseArea { id: efMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: efIn.forceActiveFocus() }
    TextInput {
        id: efIn
        x: mp.px(16); y: mp.px(26)
        width: parent.width - mp.px(16) - (efClr.visible ? mp.px(40) : mp.px(16))
        clip: true
        color: mp.cOnSurface
        font.family: mp.fontB
        font.pixelSize: mp.px(16)
        selectByMouse: true
        selectionColor: mp.ga(mp.cPrimary, 0.45)
        selectedTextColor: mp.cOnSurface
        validator: ef.numeric ? mp.numRx : null
        onTextEdited: ef.touched = true
        onAccepted: mp.edSave()
        Keys.onEscapePressed: (e) => { mp.edOpen = false; e.accepted = true; }
        Text {
            visible: efIn.text === "" && mp.edVals[ef.key] === mp.mixedVal && !ef.touched
            text: mp.tx("Varios valores (no se cambian)", "Multiple values (kept)")
            font: efIn.font
            color: mp.cOnSurfVar
            elide: Text.ElideRight; RcUi.Marquee {}
            width: efIn.width
        }
    }
    IconBtn {
        id: efClr
        mp: ef.mp
        anchors.right: parent.right; anchors.rightMargin: mp.px(4)
        anchors.verticalCenter: parent.verticalCenter
        visible: efIn.text !== "" && efIn.activeFocus
        implicitWidth: mp.px(32); implicitHeight: mp.px(32); gsize: mp.px(18)
        glyph: "close"
        onClicked: { efIn.text = ""; ef.touched = true; }
    }
}
