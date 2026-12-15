import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../panels"

Rectangle {
    id: shotBar
    visible: shot.phase === "edit"
    readonly property real gap: 12
    readonly property bool roomBelow: shot.sy + shot.sh + gap + height + 8 <= shot.height
    readonly property bool roomAbove: shot.sy - gap - height - 8 >= 0
    x: Math.max(8, Math.min(shot.width - width - 8, shot.sx + shot.sw / 2 - width / 2))
    y: roomBelow ? shot.sy + shot.sh + gap
    : (roomAbove ? shot.sy - gap - height : shot.sy + shot.sh - height - gap)
    width: shotBarRow.implicitWidth + 16
    height: 52
    radius: m3.cPanel(12)
    color: globalState.alloyGlassEnabled ? ga(pal.alloyHigh, Math.max(0.92, globalState.alloyGlassOpacity)) : pal.alloyHigh
    border.width: 1
    border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength)
    opacity: visible ? 1 : 0
    property real slide: 0
    transform: Translate { y: shotBar.slide }
    onVisibleChanged: if (visible) shotBarIn.restart()
    NumberAnimation { id: shotBarIn; target: shotBar; property: "slide"; from: -10; to: 0; duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
    MouseArea { anchors.fill: parent }

    Row {
        id: shotBarRow
        anchors.centerIn: parent
        spacing: 4

        Item {
            width: 88; height: 36
            Rectangle { anchors.fill: parent; radius: 18; color: ga(pal.colorOnSurface, 0.07) }
            Row {
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: [ { key: "screenshot", label: "SS" }, { key: "record", label: "REC" } ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool selected: globalState.shotMode === modelData.key
                        width: modelData.key === "record" ? 42 : 38
                        height: 30
                        radius: 15
                        color: selected ? pal.primary : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: globalState.fontSecondary
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: parent.selected ? pal.colorOnPrimary : pal.colorOnSurface
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: globalState.shotMode = modelData.key
                        }
                    }
                }
            }
        }

        Rectangle { width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: ga(pal.colorOnSurface, 0.15) }

        ShotBtn { visible: globalState.shotMode === "screenshot"; glyph: ""; active: globalState.shotTool === "pen"; onClicked: { shot.commitText(); globalState.shotTool = "pen"; } }
        ShotBtn { visible: globalState.shotMode === "screenshot"; glyph: ""; active: globalState.shotTool === "text"; onClicked: globalState.shotTool = "text" }

        Rectangle { visible: globalState.shotMode === "screenshot"; width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: ga(pal.colorOnSurface, 0.15) }

        Repeater {
            model: globalState.shotColors
            delegate: Item {
                visible: globalState.shotMode === "screenshot"
                required property var modelData
                required property int index
                readonly property bool sel: globalState.shotColorIdx === index
                width: 28; height: 36
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.sel ? 24 : 18; height: width; radius: m3.cPanel(width / 2)
                    Behavior on width { M3SpringAnim { token: "spatialFast" } }
                    color: parent.modelData
                    border.width: parent.sel ? 2 : 1
                    border.color: parent.sel ? pal.primary : ga(pal.colorOnSurface, 0.3)
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: { globalState.shotColorIdx = index; if (shot.editingText) shotTextInput.forceActiveFocus(); }
                }
            }
        }

        Rectangle { visible: globalState.shotMode === "screenshot"; width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: ga(pal.colorOnSurface, 0.15) }

        Repeater {
            model: 3
            delegate: Item {
                visible: globalState.shotMode === "screenshot"
                required property int index
                readonly property bool sel: globalState.shotSizeIdx === index
                width: 30; height: 36
                Rectangle {
                    anchors.centerIn: parent
                    width: 28; height: 28; radius: m3.cPanel(14)
                    color: parent.sel ? ga(pal.primary, 0.22) : "transparent"
                    Rectangle {
                        anchors.centerIn: parent
                        width: [5, 9, 14][index]; height: width; radius: m3.cPanel(width / 2)
                        color: shot.curColor
                        border.width: 1
                        border.color: ga(pal.colorOnSurface, 0.3)
                    }
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: { globalState.shotSizeIdx = index; if (shot.editingText) shotTextInput.forceActiveFocus(); }
                }
            }
        }

        Rectangle { visible: globalState.shotMode === "screenshot"; width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: ga(pal.colorOnSurface, 0.15) }

        ShotBtn { visible: globalState.shotMode === "screenshot"; glyph: ""; opacity: shot.history.length || shot.editingText ? 1 : 0.4; onClicked: shot.undo() }
        ShotBtn { visible: globalState.shotMode === "screenshot"; glyph: ""; onClicked: shot.reselect() }
        ShotBtn { visible: globalState.shotMode === "screenshot"; glyph: ""; onClicked: shot.finish(false) }
        ShotBtn { visible: globalState.shotMode === "screenshot"; glyph: ""; accent: true; onClicked: shot.finish(true) }

        ShotBtn { visible: globalState.shotMode === "record"; glyph: globalState.recMic ? "" : ""; active: globalState.recMic; onClicked: globalState.recMic = !globalState.recMic }
        Rectangle {
            visible: globalState.shotMode === "record"
            width: fullLabel.implicitWidth + 24; height: 36; radius: 18
            color: ga(pal.colorOnSurface, 0.08)
            border.width: 1
            border.color: ga(pal.colorOnSurface, 0.12)
            Text {
                id: fullLabel
                anchors.centerIn: parent
                text: "FULL"
                font.family: globalState.fontSecondary
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: pal.colorOnSurface
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shot.selectFullScreen() }
        }
        Rectangle {
            visible: globalState.shotMode === "record"
            width: recLabel.implicitWidth + 24; height: 36; radius: 18
            color: pal.error
            Text {
                id: recLabel
                anchors.centerIn: parent
                text: "●  REC"
                font.family: globalState.fontSecondary
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: pal.colorOnError
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: shot.startRecording() }
        }

        ShotBtn { glyph: ""; onClicked: shot.cancel() }
    }
}
