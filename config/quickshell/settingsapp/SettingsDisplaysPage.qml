import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import ".."
import "../ui"

// Settings: displays page (monitor modes, scale, position)
Item {
    id: settingsDisplaysPage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "displays"
    readonly property int pillCols: Math.max(3, Math.min(7, Math.floor((width - 150) / 100)))

    SystemDisplayLogic { id: sysDisplay }
    property alias displayLogic: sysDisplay

    function refreshAll() {
        sysDisplay.refresh();
        if (!fetchProcess.running) fetchProcess.running = true;
    }
    onVisibleChanged: if (visible) refreshAll()
    Component.onCompleted: if (visible) refreshAll()

    ScrollView {
        RoundClip { target: displaysScrollView }
        id: displaysScrollView
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.leftMargin: 24; anchors.topMargin: 24; anchors.bottomMargin: 24
        width: parent.width - 36
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: displaysScrollView.availableWidth
            spacing: 16
            SystemDisplayCard {
                Layout.fillHeight: false
                logic: sysDisplay
                cols: settingsDisplaysPage.pillCols
            }
        }
    }
}
