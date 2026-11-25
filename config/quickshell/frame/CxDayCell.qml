import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// One day of the month grid: number, event dots, holiday marks (public tile, regional outline, observance spark)
Item {
    id: cell
    property var info: ({ y: 2000, m: 0, d: 1, dow: 0, inMonth: true })
    property var marks: []
    property bool today: false
    property bool selected: false
    property string holiday: ""     // "" | public | regional | observance
    property real reveal: 1
    signal picked()
    signal opened()

    function tone(t) {
        var k = Cx.typeTone[t] || "primary";
        return k === "tertiary" ? m3.tertiary : k === "error" ? m3.error : k === "secondary" ? m3.secondary : m3.primary;
    }

    opacity: reveal * (info.inMonth ? 1 : 0.38)
    transform: Translate { y: (1 - cell.reveal) * 10 }
    readonly property real dot: Math.min(width, height) - 6

    Spring { id: cellP; token: "spatialFast"; target: cellMa.pressed ? 0.86 : 1 }
    Item {
        anchors.centerIn: parent
        width: cell.dot; height: cell.dot
        scale: cellP.value
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            visible: (cell.holiday === "public" || cell.holiday === "regional") && !cell.today && !cell.selected
            radius: m3.cCtl(width * 0.32)
            color: cell.holiday === "public" ? m3.tertiaryContainer : "transparent"
            border.width: cell.holiday === "regional" ? 1.5 : 0
            border.color: m3.secondary
        }
        Rectangle {
            visible: cell.holiday === "observance"
            x: parent.width * 0.78 - width / 2
            y: parent.height * 0.2 - height / 2
            width: 5; height: 5
            radius: 1
            rotation: 45
            color: cell.selected ? m3.inkPrimary : m3.secondary
        }
        Loader {
            anchors.fill: parent
            active: cell.today
            sourceComponent: MShape {
                from: Cx.dayShapes[cell.info.dow]; to: from
                inset: 1
                fill: cell.selected ? "transparent" : m3.tertiaryContainer
                stroke: cell.selected ? "transparent" : m3.tertiary
                strokeWidth: 1.5
            }
        }
        StateLayer { anchors.fill: parent; radius: width / 2; color: m3.inkSurface; hovered: cellMa.containsMouse && !cell.selected; pressed: cellMa.pressed }
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: cell.marks.length ? -3 : 0
            text: cell.info.d
            font.family: globalState.fontPrimary
            font.pixelSize: Math.round(Math.min(15, cell.dot * 0.4) * globalState.fontScale)
            font.weight: cell.today || cell.selected || cell.holiday === "public" ? Font.Bold : Font.Medium
            font.features: { "tnum": 1 }
            color: cell.selected ? m3.inkPrimary : cell.today ? m3.inkTertiaryContainer
                 : cell.holiday === "public" ? m3.inkTertiaryContainer : cell.holiday === "regional" ? m3.secondary
                 : (cell.info.dow === 0 || cell.info.dow === 6) ? m3.inkSurfaceVariant : m3.inkSurface
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.max(3, cell.dot * 0.14)
            spacing: 2
            Repeater {
                model: cell.marks.slice(0, 3)
                Rectangle {
                    required property var modelData
                    width: 4; height: 4; radius: 2
                    color: cell.selected ? m3.inkPrimary : cell.tone(modelData)
                }
            }
        }
    }
    MouseArea {
        id: cellMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: cell.picked()
        onDoubleClicked: cell.opened()
        onWheel: (w) => w.accepted = false
    }
}
