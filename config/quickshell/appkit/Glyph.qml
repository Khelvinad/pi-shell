import QtQuick
import QtQuick.Window

Text {
    property real size: 18
    font.family: "Material Symbols Rounded"
    font.pixelSize: size
    color: Window.window && Window.window.cOnSurfVar !== undefined ? Window.window.cOnSurfVar : "#CAC4D0"
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
