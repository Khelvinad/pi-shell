import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Footer button for Bar Settings, with an optional tooltip when disabled
Rectangle {
    id: btn
    property string icon: ""
    property string label: ""
    property color tint: desktopEditorMainMenu.cOn
    property bool filled: false
    property string tip: ""
    property bool active: true
    signal clicked()
    Layout.preferredHeight: 36
    Layout.preferredWidth: btnRow.implicitWidth + 24
    radius: 18
    opacity: active ? 1 : 0.4
    color: filled ? (btnMa.containsMouse ? Qt.lighter(desktopEditorMainMenu.cOn, 1.1) : desktopEditorMainMenu.cOn)
                  : (btnMa.containsMouse && active ? ga(tint, 0.2) : ga(tint, 0.1))
    Row {
        id: btnRow
        anchors.centerIn: parent
        spacing: 6
        Text { text: btn.icon; font.family: "Material Symbols Rounded"; font.pixelSize: 17; color: btn.tint; anchors.verticalCenter: parent.verticalCenter }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: btn.label
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: btn.tint
        }
    }
    MouseArea {
        id: btnMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.active ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (btn.active) btn.clicked()
    }
    Rectangle {
        visible: btn.tip !== "" && btnMa.containsMouse
        anchors.bottom: parent.top; anchors.bottomMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        width: tipText.implicitWidth + 16; height: 26
        radius: 13
        color: pal.surfaceVar
        Text { id: tipText; anchors.centerIn: parent; text: btn.tip; font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); color: pal.colorOnSurface }
    }
}
