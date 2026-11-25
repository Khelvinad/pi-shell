import QtQuick
import "../ui"

WindowLoader {
    id: powerConfirmLoader
    active: globalState.powerConfirmAction !== "" || powerConfirmHold.running
    source: Qt.resolvedUrl("PowerConfirmWindow.qml")
}
