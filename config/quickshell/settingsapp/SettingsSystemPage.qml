import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import ".."
import "../ui"

// Settings: about page (hardware, software and session cards)
Item {
    id: settingsSystemPage
    anchors.fill: parent
    visible: settingsPopup.activeSection === "system"
    readonly property bool wide: width >= 760

    function refreshAll() {
        if (!fetchProcess.running) fetchProcess.running = true;
    }
    onVisibleChanged: if (visible) refreshAll()
    Component.onCompleted: if (visible) refreshAll()

    ScrollView {
        RoundClip { target: systemScrollView }
        id: systemScrollView
        anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.leftMargin: 24; anchors.topMargin: 24; anchors.bottomMargin: 24
        width: parent.width - 36
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: systemScrollView.availableWidth
            spacing: 16

            SystemHeroCard {}

            GridLayout {
                Layout.fillWidth: true
                columns: settingsSystemPage.wide ? 2 : 1
                columnSpacing: 16
                rowSpacing: 16

                SystemHardwareCard { Layout.columnSpan: settingsSystemPage.wide ? 2 : 1 }
                SystemSoftwareCard {}
                SystemSessionCard {}
            }
        }
    }
}
