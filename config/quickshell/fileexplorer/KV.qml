import QtQuick
import QtQuick.Window

Item {
    id: kv
    readonly property var fm: Window.window
    property string k: ""
    property string v: ""
    property bool monoVal: false
    width: parent ? parent.width : 260
    height: Math.max(kvK.height, kvV.height) + 2
    Text {
        id: kvK
        width: Math.round(kv.width * 0.36)
        text: kv.k
        wrapMode: Text.Wrap
        font.family: fm.fontB
        font.pixelSize: fm.px(11)
        color: fm.cMuted
    }
    TextEdit {
        id: kvV
        x: kvK.width + 8
        width: kv.width - x
        text: kv.v
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.WrapAnywhere
        font.family: kv.monoVal ? fm.mono : fm.fontB
        font.pixelSize: fm.px(11.5)
        color: fm.cOnSurface
        selectionColor: fm.ga(fm.cPrimary, 0.45)
        selectedTextColor: fm.cOnSurface
    }
}
