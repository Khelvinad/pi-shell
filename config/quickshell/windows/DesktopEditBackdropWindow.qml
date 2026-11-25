import QtQuick
import "../ui"

// Only exists while the desktop edit mode is active
WindowLoader {
    active: globalState.desktopEditMode && !globalState.lockScreenActive
    source: Qt.resolvedUrl("../desktop/DesktopEditBackdrop.qml")
}
