import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Bar Settings footer: Delete Bar, Clone Bar and Exit Edit Mode
RowLayout {
    id: ftr
    property string edge: ""
    readonly property bool canDelete: barCount() > 1
    readonly property bool canClone: firstFreeBarEdge() !== ""
    Layout.fillWidth: true
    spacing: 6

    BarDialogButton {
        icon: ""; label: tr("bar_delete")
        tint: pal.error
        active: ftr.canDelete
        tip: ftr.canDelete ? "" : tr("bar_last_one")
        onClicked: removeBar(ftr.edge)
    }
    BarDialogButton {
        icon: ""; label: tr("bar_clone")
        tint: desktopEditorMainMenu.cOn
        active: ftr.canClone
        tip: ftr.canClone ? "" : tr("bar_no_free_edge")
        onClicked: cloneBar(ftr.edge)
    }
    Item { Layout.fillWidth: true }
    BarDialogButton {
        icon: ""; label: tr("desktop_editor_exit")
        tint: desktopEditorMainMenu.cOnTxt
        filled: true
        onClicked: globalState.toggleDesktopEditMode()
    }
}
