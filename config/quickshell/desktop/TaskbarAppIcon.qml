import QtQuick
import ".."
import "../panels"

// Icon for a taskbar app key: system app glyph, desktop icon, or its initial
Item {
    id: appIcon
    property string appKey: ""
    readonly property string glyph: taskbarGlyph(appKey)
    readonly property string iconPath: glyph !== "" ? "" : taskbarIconPath(appKey)
    width: 28; height: 28

    AppIcon {
        anchors.fill: parent
        anchors.margins: tiled ? 1 : 0
        glyph: appIcon.glyph
        iconPath: appIcon.iconPath
        name: taskbarAppName(appIcon.appKey)
        letterColor: desktopEditorMainMenu.cOn
    }
}
