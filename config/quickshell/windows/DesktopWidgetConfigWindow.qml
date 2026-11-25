import QtQuick
import "../ui"

WindowLoader {
    active: globalState.desktopEditMode
    source: Qt.resolvedUrl("DesktopWidgetConfigPanel.qml")
}
