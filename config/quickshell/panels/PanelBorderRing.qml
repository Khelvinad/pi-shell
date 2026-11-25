import QtQuick

// Border outside a rounded rectangle sibling, with the color of Hyprland's window borders
Rectangle {
    required property Rectangle target
    readonly property real thick: globalState.panelBorderW
    visible: thick > 0
    x: target.x - thick; y: target.y - thick
    width: target.width + thick * 2; height: target.height + thick * 2
    radius: target.radius > 0 ? target.radius + thick : 0
    opacity: target.opacity
    color: "transparent"
    border.width: thick
    border.color: globalState.panelBorderColor
}
