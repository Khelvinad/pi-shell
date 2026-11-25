import QtQuick
import "../ui"

WindowLoader {
    id: recRegionLoader
    active: globalState.recRegionPicking
    source: Qt.resolvedUrl("RecRegionPickerWindow.qml")
}
