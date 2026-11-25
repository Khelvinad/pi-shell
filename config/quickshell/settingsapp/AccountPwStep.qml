import QtQuick
import QtQuick.Layouts
import "../ui"

// Reveals its field (height + fade) once the previous step is done
Item {
    id: aps
    property bool shown: true
    default property alias content: apsBox.data
    Layout.fillWidth: true
    Layout.preferredHeight: shown ? 52 : 0
    Layout.topMargin: shown ? 0 : -16
    Behavior on Layout.preferredHeight { M3SpringAnim { token: "spatialDefault" } }
    Behavior on Layout.topMargin { M3SpringAnim { token: "spatialDefault" } }
    opacity: shown ? 1 : 0
    Behavior on opacity { M3NumberAnim {} }
    visible: shown || opacity > 0.01
    clip: true
    Item {
        id: apsBox
        width: parent.width; height: 52
        y: aps.shown ? 0 : -12
        Behavior on y { M3SpringAnim { token: "spatialDefault" } }
    }
}
