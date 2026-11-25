import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import ".."
import "../ui"

// Explorer docked on the left in edit mode: desktop widgets, or modules for the bar being edited
Rectangle {
    id: dock
    readonly property string mode: globalState.editExplorer
    readonly property bool open: mode !== ""
    readonly property bool modules: mode === "modules"
    readonly property string barEdge: globalState.barEditEdge !== "" ? globalState.barEditEdge : globalState.topBarPosition
    readonly property real dockW: 360
    property string query: ""
    onModeChanged: { query = ""; searchField.text = ""; if (mode !== "") searchField.forceActiveFocus(); }

    width: dockW
    // closed = fully off screen, even with a bar on the left edge
    x: open ? editBarEdges.sLeft + 12 : -dockW - 24
    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    y: editBarEdges.sTop + 12
    height: parent.height - editBarEdges.sTop - editBarEdges.sBottom - 24
    visible: x + width > 0
    radius: m3.cWidget(22)
    color: desktopEditorMainMenu.color
    MouseArea { anchors.fill: parent }
    Connections {
        target: globalState
        function onBarEditEdgeChanged() { if (globalState.barEditEdge === "" && dock.modules) globalState.editExplorer = ""; }
    }

    readonly property var entries: {
        var q = query.toLowerCase(), out = [];
        if (modules) {
            desktopEditorMainMenu.barModuleList.forEach(function (m) {
                out.push({ id: m.key, icon: m.icon, label: m.label, on: barModuleOn(m.key, dock.barEdge) });
            });
        } else {
            desktopEditorPopup.widgetList.forEach(function (w) {
                out.push({ id: w.enabledProp, icon: desktopEditorMainMenu.widgetIcons[w.enabledProp] || "", label: desktopWidgetMenu.titleFor(w.type), on: !!globalState[w.enabledProp] });
            });
        }
        return out.filter(function (e) { return q === "" || e.label.toLowerCase().indexOf(q) !== -1; });
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: dock.modules ? tr("explorer_modules_title") : tr("explorer_widgets_title")
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(18 * globalState.fontScale); font.weight: Font.Bold
                    color: desktopEditorMainMenu.cText
                }
                Text {
                    visible: dock.modules
                    text: tr("explorer_for_bar").arg(barTitle(dock.barEdge))
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                    color: desktopEditorMainMenu.cOn
                }
            }
            PressIconButton {
                size: 32; cornerRadius: m3.cCtl(16); icon: ""; iconSize: 19
                iconColor: desktopEditorMainMenu.cSub; idleColor: "transparent"; hoverColor: ga(desktopEditorMainMenu.cOn, 0.18)
                onClicked: globalState.editExplorer = ""
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: tr("explorer_search")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
            color: desktopEditorMainMenu.cText
            placeholderTextColor: desktopEditorMainMenu.cMuted
            background: Rectangle { radius: m3.corner(14); color: desktopEditorMainMenu.cOff; border.width: searchField.activeFocus ? 2 : 0; border.color: desktopEditorMainMenu.cOn }
            onTextChanged: dock.query = text
            Keys.onEscapePressed: { if (text !== "") text = ""; else globalState.editExplorer = ""; }
        }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: dock.modules ? tr("explorer_modules_hint") : tr("explorer_widgets_hint")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: desktopEditorMainMenu.cMuted
        }

        GridView {
            RoundClip { target: grid }
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: Math.floor(width / 3)
            cellHeight: 104
            model: dock.entries
            boundsBehavior: Flickable.StopAtBounds
            delegate: EditorExplorerTile {
                width: grid.cellWidth - 6; height: grid.cellHeight - 6
                entry: modelData
                onActivated: {
                    if (dock.modules) toggleBarModuleOn(modelData.id, dock.barEdge);
                    else desktopEditorPopup.toggleDesktopWidget(modelData.id);
                }
            }
        }
    }
}
