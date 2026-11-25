import QtQuick
import "../ui"

// Polkit password prompt (services/PolkitServices), only while a request is open
WindowLoader {
    active: polkitServices.windowWanted
    source: Qt.resolvedUrl("PolkitWindow.qml")
}
