import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Edit-mode toolbar button: icon and label, checkable, optional menu arrow
Rectangle {
    id: tbb
    property string icon: ""
    property string label: ""
    property bool checked: false
    property bool filled: false
    property bool menu: false
    property bool active: true
    signal clicked()
    Layout.preferredHeight: 32
    Layout.preferredWidth: tbbRow.implicitWidth + 22
    radius: 16
    opacity: active ? 1 : 0.4
    color: filled ? pal.primary
         : checked ? ga(pal.primary, 0.24)
         : (tbbMa.containsMouse && active ? ga(pal.primary, 0.12) : "transparent")
    Behavior on color { M3ColorAnim { ms: m3.durFast } }
    Row {
        id: tbbRow
        anchors.centerIn: parent
        spacing: 6
        Text { text: tbb.icon; font.family: "Material Symbols Rounded"; font.pixelSize: 17; color: tbb.filled ? pal.colorOnPrimary : pal.primary; anchors.verticalCenter: parent.verticalCenter }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tbb.label
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
            color: tbb.filled ? pal.colorOnPrimary : pal.colorOnSurface
        }
        Text { visible: tbb.menu; text: ""; font.family: "Material Symbols Rounded"; font.pixelSize: 17; color: pal.colorOnSurfVar; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
        id: tbbMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: tbb.active ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (tbb.active) tbb.clicked()
    }
}
