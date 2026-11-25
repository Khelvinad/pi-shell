import QtQuick
import "../ui"

WindowLoader {
    id: wallpaperPickerLoader
    active: globalState.wallpaperPickerOpen || globalState.wallpaperPickerAlive
    source: Qt.resolvedUrl("WallpaperPickerWindow.qml")
}
