import QtQuick
import QtQuick.Window
import "../appkit"

Rectangle {
    id: dc
    readonly property var fm: Window.window
    property string title: ""
    property string glyph: ""
    default property alias body: dcCol.data
    width: parent ? parent.width : 280
    height: dcCol.height + fm.px(24)
    radius: fm.rc(18)
    color: fm.bgCont
    Column {
        id: dcCol
        x: fm.px(14)
        y: fm.px(12)
        width: dc.width - fm.px(28)
        spacing: 6
        Row {
            spacing: 6
            Glyph { text: dc.glyph; size: fm.px(16); color: fm.cPrimary; anchors.verticalCenter: parent.verticalCenter }
            Text {
                text: dc.title
                anchors.verticalCenter: parent.verticalCenter
                font.family: fm.fontA
                font.pixelSize: fm.px(13)
                font.weight: Font.DemiBold
                color: fm.cOnSurface
            }
        }
    }
}
