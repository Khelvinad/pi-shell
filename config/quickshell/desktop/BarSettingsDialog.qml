import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"
import "../settings"

// Floating Plasma-like "Bar Settings", docked left for a left bar, else right; hidden under the explorer
Rectangle {
    id: dlg
    readonly property bool open: globalState.barEditEdge !== "" && globalState.editExplorer !== "modules"
    property string edge: ""
    readonly property string side: edge === "left" ? "left" : "right"
    readonly property real gap: 12
    onOpenChanged: if (open) edge = globalState.barEditEdge
    Connections {
        target: globalState
        function onBarEditEdgeChanged() { if (globalState.barEditEdge !== "") dlg.edge = globalState.barEditEdge; }
    }
    onWidthChanged: desktopWidgetLayer.editBarDialogW = width
    onHeightChanged: desktopWidgetLayer.editBarDialogH = height
    Component.onCompleted: { desktopWidgetLayer.editBarDialogW = width; desktopWidgetLayer.editBarDialogH = height; }

    width: 540
    height: dlgCol.implicitHeight + 28
    x: side === "left" ? editBarEdges.sLeft + gap : parent.width - editBarEdges.sRight - gap - width
    y: editBarEdges.sTop + (parent.height - editBarEdges.sTop - editBarEdges.sBottom - height) / 2
    readonly property bool pickingEdge: globalState.barPickPosition || globalState.barMoveFrom !== ""
    opacity: (open ? (pickingEdge ? 0.15 : 1) : 0) * desktopWidgetLayer.editEnterOpacity
    Behavior on opacity { NumberAnimation { duration: 160 } }
    visible: opacity > 0.01 && edge !== ""
    radius: m3.cWidget(24)
    color: desktopEditorMainMenu.color
    border.width: 1
    border.color: ga(desktopEditorMainMenu.cOn, 0.35)
    MouseArea { anchors.fill: parent; enabled: !dlg.pickingEdge }

    ColumnLayout {
        id: dlgCol
        x: 14; y: 14
        width: parent.width - 28
        spacing: 12

        BarDialogHeader { edge: dlg.edge }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            BarDialogCard {
                title: tr("bar_position")
                BarMiniScreen { Layout.fillWidth: true; focusEdge: dlg.edge }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: tr("edge_" + dlg.edge)
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                    color: desktopEditorMainMenu.cText
                }
                EditorChip {
                    Layout.fillWidth: true
                    on: globalState.barPickPosition
                    label: tr("bar_set_position")
                    accent: desktopEditorMainMenu.cOn; textColor: desktopEditorMainMenu.cText; offColor: desktopEditorMainMenu.cOff
                    fontFamily: globalState.fontSecondary; fontScale: globalState.fontScale
                    onClicked: globalState.barPickPosition = !globalState.barPickPosition
                }
            }
            BarDialogCard {
                title: tr("bar_style")
                BarMiniScreen { Layout.fillWidth: true; focusEdge: dlg.edge }
                BarDialogChoice {
                    options: [{ value: "full", label: tr("bar_style_full") }, { value: "island", label: tr("shell_mode_island") }, { value: "pills", label: tr("bar_style_pills") }]
                    current: barStyleOf(dlg.edge)
                    onPicked: (v) => setBarStyle(dlg.edge, v)
                }
            }
            BarDialogCard {
                title: tr("bar_visibility")
                BarMiniScreen { Layout.fillWidth: true; focusEdge: dlg.edge }
                BarDialogChoice {
                    options: [{ value: "always", label: tr("bar_vis_always") }, { value: "auto", label: tr("bar_vis_auto") }]
                    current: barAutoHideOf(dlg.edge) ? "auto" : "always"
                    onPicked: (v) => setBarAutoHide(dlg.edge, v === "auto")
                }
            }
        }

        BarHeightSpin { edge: dlg.edge }

        BarGapSpin {}

        BarDialogFooter { edge: dlg.edge }
    }
}
