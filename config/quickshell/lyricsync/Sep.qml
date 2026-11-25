import QtQuick
import QtQuick.Window

Item {
    readonly property var ls: { for (var p = parent; p; p = p.parent) if (p.lsRef) return p.lsRef; return Window.window ? Window.window.lyricSync : null; }
    width: ls.px(13); height: ls.px(22)
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    Rectangle { anchors.centerIn: parent; width: 1; height: parent.height; color: ls.cLine }
}
