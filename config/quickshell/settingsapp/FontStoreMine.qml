import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Families added from the store, each previewed in its own face
ColumnLayout {
    id: fsm
    Layout.fillWidth: true
    spacing: 2
    visible: globalState.userFonts.length > 0

    EText { Layout.bottomMargin: 6; Layout.topMargin: 6; role: "titleSmall"; text: tr("fst_mine"); color: m3.primary }

    Repeater {
        model: globalState.userFonts
        Rectangle {
            id: fsmRow
            required property var modelData
            required property int index
            readonly property var res: globalState.fontResolved[modelData.key] || ({ family: modelData.family, available: false })
            readonly property real outerR: m3.corner(20)
            readonly property bool isFirst: index === 0
            readonly property bool isLast: index === globalState.userFonts.length - 1
            Layout.fillWidth: true
            implicitHeight: 64
            topLeftRadius: isFirst ? outerR : m3.corner(4); topRightRadius: isFirst ? outerR : m3.corner(4)
            bottomLeftRadius: isLast ? outerR : m3.corner(4); bottomRightRadius: isLast ? outerR : m3.corner(4)
            color: m3.glassy(m3.surfaceContainerHigh, 0.6)
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 10
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 0
                    Text {
                        Layout.fillWidth: true; elide: Text.ElideRight; Marquee {}
                        text: fsmRow.modelData.family
                        font.family: fsmRow.res.family; font.pixelSize: Math.round(18 * m3.fs)
                        color: m3.inkSurface
                    }
                    EText {
                        Layout.fillWidth: true; elide: Text.ElideRight; role: "bodySmall"; color: m3.inkSurfaceVariant
                        text: fsmRow.res.available ? fsmRow.modelData.pkg : tr("fst_not_loaded")
                    }
                }
                EButton {
                    size: "xs"; variant: globalState.fontPrimaryKey === fsmRow.modelData.key ? "filled" : "tonal"
                    enabled: fsmRow.res.available
                    text: tr("fst_use_primary")
                    onClicked: setFont("primary", fsmRow.modelData.key)
                }
                EButton {
                    size: "xs"; variant: globalState.fontSecondaryKey === fsmRow.modelData.key ? "filled" : "tonal"
                    enabled: fsmRow.res.available
                    text: tr("fst_use_secondary")
                    onClicked: setFont("secondary", fsmRow.modelData.key)
                }
                EIconButton { icon: "close"; onClicked: fontStore.removeFamily(fsmRow.modelData.key) }
            }
        }
    }
}
