import QtQuick
import QtQuick.Window

Item {
    id: sh
    readonly property var fm: Window.window
    property string label: ""
    default property alias extra: shRight.data
    width: parent ? parent.width : 200
    height: fm.px(40)
    // Group label styled like the Settings rail sections
    Text {
        x: fm.px(28)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: fm.px(8)
        text: sh.label
        font.family: fm.fontB
        font.pixelSize: fm.px(11)
        font.weight: Font.Bold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.0
        color: fm.cPrimary
    }
    Row {
        id: shRight
        anchors.right: parent.right
        anchors.rightMargin: fm.px(18)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
    }
}
