import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import ".."
import "../panels"
import "../ui"

ScrollView {
    id: controlNotifList
    property alias cpNotifRepeater: cpNotifRepeater
    anchors.fill: parent
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    ColumnLayout {
        id: cpNotifListCol
        width: parent.width
        spacing: 6

        RecNotifCard {
            Layout.fillWidth: true
            visible: globalState.recActive
            outerR: m3.cPanel(implicitHeight / 2)
            cardColor: globalState.alloyGlassEnabled ? ga(pal.alloyRaised, globalState.alloyGlassOpacity) : pal.alloyRaised
        }

        Repeater {
            id: cpNotifRepeater
            model: cpNotifCard._notifs
            delegate: NotifGroupCard {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                items: [modelData]
                appName: modelData.appName || modelData.desktopEntry || ""
                clipFlick: controlNotifList.contentItem
                isFirst: index === 0
                isLast: index === cpNotifRepeater.count - 1
                timeline: true
                receiptTimes: notificationsBackend.receiptTimes
                maxRadius: m3.cPanel(8)
                edgeRadius: m3.cPanel(10)
                cardColor: globalState.alloyGlassEnabled ? ga(pal.alloyRaised, globalState.alloyGlassOpacity) : pal.alloyRaised
                hoverColor: pal.alloyHigh
                textColor: pal.alloyText
                subColor: pal.alloySecondaryText
                mutedColor: pal.alloySecondaryText
                accentColor: pal.primary
                accentTextColor: pal.colorOnPrimary
                errorColor: pal.error
                onDismissNotif: (n) => globalState.dismissNotifications([n])
                onDismissGroup: (list) => globalState.dismissNotifications(list)
                onSnoozeGroup: (list) => notificationsBackend.snooze(list)
            }
        }
    }
}
