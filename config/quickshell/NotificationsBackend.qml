import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification server (freedesktop D-Bus); emits notificationReceived for toasts
NotificationServer {
    id: notificationsBackend

    keepOnReload:   true
    bodySupported:  true
    bodyMarkupSupported: true
    imageSupported: true
    actionsSupported: true
    actionIconsSupported: false
    persistenceSupported: true

    property bool dndEnabled: false
    property string soundPath: ""
    property real volume: 100

    // Bound timestamp metadata to the live tracked set. No notification bodies
    // are written to disk. Reloaded notifications without timestamps omit them.
    property var receiptTimes: ({})
    Connections {
        target: notificationsBackend.trackedNotifications
        function onValuesChanged() {
            var next = {};
            var values = notificationsBackend.trackedNotifications.values;
            for (var i = 0; i < values.length; ++i) {
                var key = String(values[i].id);
                if (notificationsBackend.receiptTimes[key] !== undefined)
                    next[key] = notificationsBackend.receiptTimes[key];
            }
            notificationsBackend.receiptTimes = next;
        }
    }
    signal notificationReceived(var notification)

    onNotification: (notification) => {
        notification.tracked = true;
        var next = Object.assign({}, receiptTimes);
        next[String(notification.id)] = Date.now();
        receiptTimes = next;
        if (dndEnabled) return;
        var file = soundPath !== "" ? soundPath : "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga";
        Quickshell.execDetached(["mpv", "--no-video", "--really-quiet", "--volume=" + Math.round(volume), file]);
        notificationsBackend.notificationReceived(notification);
    }
}
