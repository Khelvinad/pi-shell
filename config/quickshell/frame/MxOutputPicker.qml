import QtQuick
import ".."
import "../ui"
import "MxOutputLogic.js" as Out

// Output device list over the Sound page; picking sets the default sink and moves playing streams
Rectangle {
    id: picker
    property bool open: false
    signal close()
    radius: m3.cWidget(20)
    color: m3.cardTile
    Spring { id: pickS; token: "spatialFast"; target: picker.open ? 1 : 0 }
    opacity: Math.max(0, Math.min(1, pickS.value))
    visible: opacity > 0.02
    scale: 0.94 + 0.06 * pickS.value
    transformOrigin: Item.Top
    MouseArea { anchors.fill: parent; onClicked: picker.close(); onWheel: (w) => w.accepted = true }

    Text {
        id: head
        x: 14; y: 12
        text: tr("mx_output_device")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
        color: m3.inkSurfaceVariant
    }
    ListView {
        id: list
        x: 8
        y: head.y + head.height + 8
        width: picker.width - 16
        height: picker.height - y - 8
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: globalState.audioOutputs
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool cur: Out.isCurrent(modelData, globalState.audioDefaultSink)
            readonly property real outerR: m3.cWidget(16)
            readonly property real innerR: m3.cCtl(6)
            width: list.width
            height: 50
            topLeftRadius: index === 0 ? outerR : innerR
            topRightRadius: topLeftRadius
            bottomLeftRadius: index === list.count - 1 ? outerR : innerR
            bottomRightRadius: bottomLeftRadius
            color: cur ? m3.primaryContainer : (rowMa.containsMouse ? m3.cardTileHi : m3.lift(m3.cardTile, 0.04))
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            opacity: Math.max(0, Math.min(1, pickS.value * 1.6 - index * 0.12))
            Spring { id: rowP; token: "spatialFast"; target: rowMa.pressed ? 0.97 : 1 }
            scale: rowP.value
            Rectangle {
                id: chip
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 34; height: 34
                radius: m3.cCtl(12)
                color: row.cur ? m3.primary : m3.secondaryContainer
                EIcon { anchors.centerIn: parent; name: Out.icon(row.modelData.kind); size: 18; color: row.cur ? m3.inkPrimary : m3.inkSecondaryContainer }
            }
            Column {
                x: chip.x + chip.width + 10
                anchors.verticalCenter: parent.verticalCenter
                width: check.x - x - 8
                spacing: 1
                Text {
                    width: parent.width
                    text: row.modelData.title
                    elide: Text.ElideRight
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
                    color: row.cur ? m3.inkPrimaryContainer : m3.inkSurface
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: row.modelData.card
                    elide: Text.ElideRight
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                    color: row.cur ? m3.inkPrimaryContainer : m3.inkSurfaceVariant
                    opacity: 0.85
                }
            }
            EIcon {
                id: check
                x: row.width - width - 12
                anchors.verticalCenter: parent.verticalCenter
                name: "check"; size: 20
                color: m3.inkPrimaryContainer
                Spring { id: checkS; token: "spatialFast"; target: row.cur ? 1 : 0 }
                scale: Math.max(0, checkS.value)
            }
            MouseArea {
                id: rowMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (!row.cur) setAudioOutput(row.modelData.sink, row.modelData.multi ? row.modelData.port : "");
                    picker.close();
                }
            }
        }
    }
    Text {
        anchors.centerIn: list
        visible: list.count === 0
        text: tr("mx_no_output")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
        color: m3.inkSurfaceVariant
    }
}
