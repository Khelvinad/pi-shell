import QtQuick
import Quickshell
import ".."
import "../widgets"

// Free-size digital clock: the face switches vertical/horizontal from the widget's shape
DesktopWidgetFrame {
    id: digiClockWidgetRoot
    dwOn: globalState.digiClockWidgetEnabled
    resizable: true
    readonly property bool ownShadow: true
    readonly property bool live: visible && dwOn && !globalState.lockScreenActive && !globalState.wpFullscreenActive
    x: globalState.digiClockWidgetX
    y: globalState.digiClockWidgetY
    width:  globalState.digiClockWidgetW
    height: globalState.digiClockWidgetH
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: { if (!globalState.desktopEditMode) desktopWidgetMenu.openFor(digiClockWidgetRoot, "digiclock"); }
    }
    Loader {
        anchors.fill: parent
        anchors.margins: desktopWidgetLayer.widgetGap
        active: digiClockWidgetRoot.visible
        sourceComponent: Component {
            DigiClockFace {
                showDate: globalState.digiClockShowDate
                live: digiClockWidgetRoot.live
            }
        }
    }
}
