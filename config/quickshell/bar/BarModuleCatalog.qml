import QtQuick
import ".."

// Components for every module that can also live on extra bars, so each bar builds its own copy
Item {
    id: moduleCatalog
    visible: false

    function comp(key) {
        switch (key) {
            case "control":       return cControl;
            case "search":        return cSearch;
            case "audio":         return cAudio;
            case "clock":         return cClock;
            case "settings":      return cSettings;
            case "workspaces":    return cWorkspaces;
            case "windows":       return cWindows;
            case "gaming":        return cGaming;
            case "clipboard":     return cClip;
            case "privacy":       return cPrivacy;
            case "notifications": return cNotif;
            case "wifi":          return cWifi;
            case "bluetooth":     return cBluetooth;
            case "battery":       return cBattery;
            case "session":       return cSession;
            case "weather":       return cWeather;
            case "monitor":       return cMonitor;
        }
        return null;
    }

    Component { id: cControl;    BarControlLauncher {} }
    Component { id: cSearch;     BarSearchLauncher {} }
    Component { id: cAudio;      IslandAudioModule {} }
    Component { id: cClock;      IslandClockModule {} }
    Component { id: cSettings;   BarSettingsButton {} }
    Component { id: cWorkspaces; WorkspacesModule {} }
    Component { id: cWindows;    OpenWindowsModule {} }
    Component { id: cGaming;     BarGamingButton {} }
    Component { id: cClip;       BarClipButton {} }
    Component { id: cPrivacy;    BarPrivacyButton {} }
    Component { id: cNotif;      BarNotifButton {} }
    Component { id: cWifi;       BarWifiButton {} }
    Component { id: cBluetooth;  BarBluetoothButton {} }
    Component { id: cBattery;    BarBatteryButton {} }
    Component { id: cSession;    BarSessionButton {} }
    Component { id: cWeather;    BarWeatherButton {} }
    Component { id: cMonitor;    BarMonitorButton {} }
}
