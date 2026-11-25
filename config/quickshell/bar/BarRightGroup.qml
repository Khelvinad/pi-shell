import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

RowLayout {
    id: barGroupRight
    property alias battBtn: battBtn
    property alias btBtn: btBtn
    property alias clipBtn: clipBtn
    property alias gamingBtn: gamingBtn
    property alias notifBtn: notifBtn
    property alias privBtn: privBtn
    property alias sessionBtnWrap: sessionBtnWrap
    property alias wifiBtn: wifiBtn
    property alias weatherBtn: weatherBtn
    property alias monBtn: monBtn
    visible: !unifiedFrame.islandMode
    readonly property bool pillsOn: globalState.shellMode === "pills"
    readonly property real pillThick: globalState.pillThickU(globalState.barSize)
    readonly property real pillPad: globalState.pillPadU(globalState.barSize)
    spacing: globalState.pillSpacing(globalState.barSize, pillsOn)
    Behavior on x {
        enabled: !globalState.desktopZoomBusy && unifiedFrame.startupSettled && !globalState.desktopEditMode
        M3SpringAnim { token: "spatialFast" }
    }

    BarGamingButton { id: gamingBtn }

    BarNotifButton { id: notifBtn }

    BarPrivacyButton { id: privBtn }

    BarClipButton { id: clipBtn }

    BarWifiButton { id: wifiBtn }

    BarBluetoothButton { id: btBtn }

    BarBatteryButton { id: battBtn }

    BarSessionButton { id: sessionBtnWrap }

    BarWeatherButton { id: weatherBtn }

    BarMonitorButton { id: monBtn }
}
