import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Pager inside the window preview when an app has several windows: arrows, dots and "n / m"
RowLayout {
    id: pager
    readonly property int count: windowPreviewPopup.groupAddresses.length
    visible: count > 1
    Layout.preferredHeight: 26
    spacing: 8

    PressIconButton {
        size: 26; cornerRadius: m3.cCtl(13); icon: ""; iconSize: 18
        iconColor: pal.colorOnSurfVar; idleColor: "transparent"; hoverColor: pal.surfacePop
        onClicked: windowPreviewPopup.setPage(windowPreviewPopup.groupIndex - 1)
    }
    Item { Layout.fillWidth: true }
    Row {
        spacing: 5
        Repeater {
            model: pager.count
            Rectangle {
                required property int index
                readonly property bool cur: index === windowPreviewPopup.groupIndex
                anchors.verticalCenter: parent.verticalCenter
                width: cur ? 16 : 7; height: 7; radius: 3.5
                color: cur ? pal.primary : ga(pal.colorOnSurfVar, 0.45)
                Behavior on width { NumberAnimation { duration: 140 } }
                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: windowPreviewPopup.setPage(parent.index) }
            }
        }
    }
    Text {
        text: (windowPreviewPopup.groupIndex + 1) + " / " + pager.count
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
        color: pal.colorOnSurfVar
    }
    Item { Layout.fillWidth: true }
    PressIconButton {
        size: 26; cornerRadius: m3.cCtl(13); icon: ""; iconSize: 18
        iconColor: pal.colorOnSurfVar; idleColor: "transparent"; hoverColor: pal.surfacePop
        onClicked: windowPreviewPopup.setPage(windowPreviewPopup.groupIndex + 1)
    }
}
