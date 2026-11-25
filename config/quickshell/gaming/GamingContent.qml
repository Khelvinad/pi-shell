import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../gaming"
import "../panels"
import "../ui"

Item {
    id: gmRoot
    readonly property Item panelItem: gmPanel
    readonly property Item colItem: gmCol
    readonly property Item floatRowItem: gmFloatRow
    readonly property Item tabItem: gmTab
    readonly property Item bgItem: gmBg
    width: parent.width; height: parent.height
    x: gamingWindow.floatX + (gamingWindow.prog - 1) * (gamingWindow.margin + gamingWindow.panelW + 30) - (1 - gamingWindow.modeFade) * 40
    y: gamingWindow.floatY
    opacity: Math.min(1, gamingWindow.prog * 1.6) * gamingWindow.modeFade

    GamingBackdrop { id: gmBg }

    GrabbedBorder {
        readonly property Item tgt: gamingWindow.floatLayout ? gmPanel : gmBg
        grabTarget: tgt
        x: tgt.x; y: tgt.y
        width: tgt.width; height: tgt.height
    }

    Item {
        id: gmPanel
        x: gamingWindow.margin
        y: 12
        width: gamingWindow.panelW
        height: gmCol.implicitHeight + (gamingWindow.floatLayout ? 0 : 36)

        ColumnLayout {
            id: gmCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: gamingWindow.floatLayout ? 0 : 18
            spacing: gamingWindow.floatLayout ? 8 : 12

            GamingHeader { id: gamingHeader }

            GamingFloatRow { id: gmFloatRow }

            // docked: one column (monitor card, actions, settings card); float: metric cards only
            GamingHero { id: gmHero }

            GamingActions { id: gmActions }

            GridLayout {
                id: gmFloatMetrics
                readonly property var keys: globalState.gamingMetricKeys
                visible: gamingWindow.floatLayout && keys.length > 0
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8; rowSpacing: 8
                Repeater {
                    id: gmMetricRepeater
                    model: gmFloatMetrics.visible ? parent.keys : []
                    property color _card:     m3.surfaceContainerHigh
                    property color _primary:  m3.primary
                    property color _onSurf:   m3.inkSurface
                    property color _onSurfVar: m3.inkSurfaceVariant
                    property color _error:    m3.error
                    property color _accent:   m3.tertiary
                    property bool  _glass:    globalState.glassMode

                    delegate: GamingMetricCard { id: gmCard }
                }
            }

            GamingTuneCard { id: gmTune }
        }
    }

    Rectangle {
        id: gmFloatRec
        readonly property bool wanted: gamingWindow.floatLayout && globalState.recActive
        x: gmPanel.x + gmCol.x + gmCol.width - width
        y: gmPanel.y + gmCol.y + gmFloatRow.y
        height: gmFloatRow.height
        width: gmFloatRecRow.implicitWidth + 26
        radius: m3.cPanel(height / 2)
        color: ga(pal.surfaceElevated, gamingWindow.floatAlpha)
        opacity: wanted ? 1 : 0
        visible: opacity > 0.01
        scale: wanted ? 1 : 0.85
        Behavior on opacity { M3NumberAnim {} }
        Behavior on scale   { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }

        RowLayout {
            id: gmFloatRecRow
            anchors.centerIn: parent
            spacing: 8
            RecIndicator {
                size: 13
                running: gmFloatRec.wanted
            }
            Text {
                text: globalState.recSaving ? tr("rec_saving") : globalState.recFmt(globalState.recElapsedMs)
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
                color: globalState.recPaused ? pal.colorOnSurfVar : pal.colorOnSurface
            }
        }
    }

    GamingTab { id: gmTab }
}
