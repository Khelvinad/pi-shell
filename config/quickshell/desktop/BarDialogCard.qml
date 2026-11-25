import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// One Bar Settings card: heading, preview and its control stacked
Rectangle {
    id: card
    property string title: ""
    default property alias content: cardBody.data
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.alignment: Qt.AlignTop
    implicitHeight: cardBody.implicitHeight + 46
    radius: m3.corner(16)
    color: desktopEditorMainMenu.cSection

    Text {
        x: 10; y: 10
        text: card.title
        font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.DemiBold
        color: desktopEditorMainMenu.cText
    }
    ColumnLayout {
        id: cardBody
        x: 10; y: 34
        width: parent.width - 20
        spacing: 8
    }
}
