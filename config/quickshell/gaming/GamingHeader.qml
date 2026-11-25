import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "../ui"
import "../panels"

// Gaming panel header: spinning hero, title + clock / game, status pill, float / close buttons
RowLayout {
    id: gamingHeader
    visible: gamingWindow.modOn("status")
    Layout.fillWidth: true
    Layout.preferredHeight: 52
    spacing: 10

    Item {
        id: hero
        Layout.preferredWidth: 48; Layout.preferredHeight: 48
        Spring { id: heroSpin; token: "spatialSlow"; target: 0 }
        Spring { id: heroPop; token: "spatialFast"; target: 1 }
        Connections {
            target: gamingWindow
            function onShownChanged() { if (gamingWindow.shown) { heroSpin.target += 180; heroPop.snap(0.7); heroPop.target = 1; } }
        }
        MShape {
            anchors.fill: parent
            from: "Cookie9Sided"; to: "Cookie9Sided"
            inset: 0.98
            fill: m3.primaryContainer
            rotation: heroSpin.value
            scale: heroPop.value
        }
        EIcon { anchors.centerIn: parent; name: "sports_esports"; size: 24; color: m3.inkPrimaryContainer }
        TapHandler { onTapped: { heroSpin.target += 120; heroPop.snap(0.8); heroPop.target = 1; } }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        Text {
            text: tr("gm_title")
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(19 * globalState.fontScale); font.weight: Font.Bold
            color: m3.inkSurface
        }
        Text {
            id: gmClock
            Layout.fillWidth: true
            property string time: ""
            text: time + (globalState.gamingFpsGame !== "" ? "  ·  " + globalState.gamingFpsGame : "")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
            elide: Text.ElideRight; Marquee {}
            Timer {
                interval: 5000; repeat: true; running: gamingWindow.shown; triggeredOnStart: true
                onTriggered: gmClock.time = Qt.formatTime(new Date(), globalState.clockFormat24h ? "HH:mm" : "h:mm AP")
            }
        }
    }
    Rectangle {
        id: gmStatusPill
        readonly property int notifCount: notificationsBackend.trackedNotifications.values.length
        readonly property bool wifiUp: globalState.netWifi !== ""
        readonly property bool ethUp: !wifiUp && globalState.netEthCount > 0
        readonly property bool btConn: globalState.btConnectedNames.length > 0
        implicitWidth: gmStatusRow.implicitWidth + 24
        implicitHeight: 40
        radius: 20
        color: m3.surfaceContainerHighest
        Row {
            id: gmStatusRow
            anchors.centerIn: parent
            spacing: 10
            FadeIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: gmStatusPill.ethUp ? "lan" : globalState.wifiIcon
                font.family: m3.symbols; font.pixelSize: 18
                color: (gmStatusPill.wifiUp || gmStatusPill.ethUp) ? m3.primary : m3.outline
            }
            FadeIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: !globalState.netBluetoothEnabled ? "bluetooth_disabled" : (gmStatusPill.btConn ? "bluetooth_connected" : "bluetooth")
                font.family: m3.symbols; font.pixelSize: 18
                color: gmStatusPill.btConn ? m3.primary : (globalState.netBluetoothEnabled ? m3.inkSurfaceVariant : m3.outline)
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                height: 26
                width: nRow.implicitWidth + 14
                radius: 13
                color: gmStatusPill.notifCount > 0 ? m3.primary : "transparent"
                Behavior on color { M3ColorAnim {} }
                Row {
                    id: nRow
                    anchors.centerIn: parent
                    spacing: 3
                    EIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: globalState.dndEnabled ? "notifications_off" : "notifications"
                        size: 16
                        color: gmStatusPill.notifCount > 0 ? m3.inkPrimary : m3.outline
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: gmStatusPill.notifCount > 99 ? "99+" : gmStatusPill.notifCount
                        font.family: globalState.fontPrimary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                        color: gmStatusPill.notifCount > 0 ? m3.inkPrimary : m3.outline
                    }
                }
            }
        }
    }
    Rectangle {
        Layout.preferredWidth: 40; Layout.preferredHeight: 40
        Spring { id: fR; token: "spatialFast"; target: fMa.pressed ? 8 : (fHov.hovered ? 12 : 20) }
        radius: fR.value
        color: m3.secondaryContainer
        StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSecondaryContainer; hovered: fHov.hovered; pressed: fMa.pressed }
        EIcon { anchors.centerIn: parent; name: "picture_in_picture"; size: 20; color: m3.inkSecondaryContainer }
        HoverHandler { id: fHov }
        MouseArea { id: fMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: globalState.setGamingFloating(true) }
    }
    ClipIconButton {
        width: 40; height: 40
        glyph: "close"
        iconColor: m3.inkSurfaceVariant; activeColor: m3.primary; hoverColor: m3.surfaceContainerHighest
        onClicked: globalState.toggleGaming()
    }
}
