import QtQuick
import "../ui"

WindowLoader {
    id: shotLoader
    active: globalState.shotPicking
    source: Qt.resolvedUrl("ScreenshotOverlayWindow.qml")
}
