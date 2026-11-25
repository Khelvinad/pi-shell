import QtQuick
import "../ui"

// Live screen-recording notification card (toasts and notification panels)
Item {
    id: rnc
    property color cardColor: pal.notifCard
    property color textColor: pal.colorOnSurface
    property color subColor: pal.colorOnSurfVar
    property color mutedColor: pal.muted
    property color accentColor: pal.primary
    property color errorColor: pal.error
    property real outerR: m3.cPanel(18)
    property real innerR: m3.cPanel(4)
    property int sideW: 0
    property int splitGap: 2
    property string sideGlyph: ""
    property bool live: visible
    signal sideClicked()

    readonly property int pad: 10
    readonly property int iconSize: 32
    readonly property int gap: 10
    readonly property real leftW: sideW > 0 ? Math.max(0, width - sideW - splitGap) : width
    implicitHeight: Math.max(iconSize, rncBody.height) + pad * 2

    Rectangle {
        width: rnc.leftW; height: rnc.height
        topLeftRadius: rnc.outerR; bottomLeftRadius: rnc.outerR
        topRightRadius: rnc.sideW > 0 ? rnc.innerR : rnc.outerR
        bottomRightRadius: rnc.sideW > 0 ? rnc.innerR : rnc.outerR
        color: rnc.cardColor
    }

    Item {
        visible: rnc.sideW > 0
        x: rnc.width - width
        width: rnc.sideW; height: rnc.height
        Spring { id: rncSideR; token: "spatialFast"; eps: 0.05; target: rncSideMa.pressed ? m3.cPanel(2) : (rncSideHov.hovered ? m3.cPanel(10) : rnc.innerR) }
        Rectangle {
            anchors.fill: parent
            topLeftRadius: rncSideR.value; bottomLeftRadius: rncSideR.value
            topRightRadius: rnc.outerR; bottomRightRadius: rnc.outerR
            color: rnc.cardColor
        }
        Rectangle {
            anchors.fill: parent
            topLeftRadius: rncSideR.value; bottomLeftRadius: rncSideR.value
            topRightRadius: rnc.outerR; bottomRightRadius: rnc.outerR
            color: rnc.textColor
            opacity: rncSideMa.pressed ? 0.12 : (rncSideHov.hovered ? 0.08 : 0)
        }
        Text {
            anchors.centerIn: parent
            text: rnc.sideGlyph; font.family: "Material Symbols Rounded"; font.pixelSize: 18
            color: rnc.textColor
        }
        HoverHandler { id: rncSideHov }
        MouseArea { id: rncSideMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: rnc.sideClicked() }
    }

    Item {
        x: rnc.pad; y: rnc.pad
        width: rnc.iconSize; height: rnc.iconSize
        RecIndicator { anchors.fill: parent; size: rnc.iconSize; running: rnc.live }
        Text {
            anchors.centerIn: parent
            text: ""; font.family: "Material Symbols Rounded"; font.pixelSize: 15
            color: "#FFFFFF"
        }
    }

    Column {
        id: rncBody
        x: rnc.pad + rnc.iconSize + rnc.gap
        y: rnc.pad
        width: Math.max(0, rnc.leftW - x - rnc.pad)
        spacing: 2
        Text {
            width: parent.width
            text: tr("screen_record")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale); font.weight: Font.Medium
            color: rnc.mutedColor
            elide: Text.ElideRight; Marquee {}
        }
        Text {
            width: parent.width
            text: globalState.recSaving ? tr("rec_saving")
                : (globalState.recPaused ? tr("rec_paused") : tr("rec_recording")) + " · " + globalState.recFmt(globalState.recElapsedMs)
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            color: globalState.recPaused ? rnc.subColor : rnc.textColor
            elide: Text.ElideRight; Marquee {}
        }
        Row {
            spacing: 4
            topPadding: 2
            enabled: !globalState.recSaving
            opacity: enabled ? 1 : 0.4
            ClipIconButton {
                enabled: globalState.recMicCtl
                opacity: enabled ? 1 : 0.4
                glyph: globalState.recMicLive ? "" : ""
                active: globalState.recMicLive
                iconColor: rnc.subColor; activeColor: rnc.accentColor; hoverColor: ga(rnc.subColor, 0.14)
                onClicked: globalState.recToggleMic()
            }
            ClipIconButton {
                glyph: globalState.recPaused ? "" : ""
                active: globalState.recPaused
                iconColor: rnc.subColor; activeColor: rnc.accentColor; hoverColor: ga(rnc.subColor, 0.14)
                onClicked: globalState.recTogglePause()
            }
            ClipIconButton {
                glyph: ""
                iconColor: rnc.errorColor; activeColor: rnc.errorColor; hoverColor: ga(rnc.errorColor, 0.18)
                onClicked: globalState.recStop()
            }
        }
    }
}
