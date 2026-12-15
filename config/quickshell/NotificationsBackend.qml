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
    property var snoozedUntil: ({})
    function snooze(items) {
        var next = Object.assign({}, snoozedUntil);
        var end = Date.now() + 10 * 60000;
        items.forEach(function(n) { if (n && n.id !== undefined) next[String(n.id)] = end; });
        snoozedUntil = next;
        snoozeTimer.restart();
    }
    function expireSnooze() {
        var next = {}, now = Date.now();
        Object.keys(snoozedUntil).forEach(function(k) { if (snoozedUntil[k] > now) next[k] = snoozedUntil[k]; });
        snoozedUntil = next;
        if (Object.keys(next).length) snoozeTimer.restart();
    }
    Timer {
        id: snoozeTimer
        interval: {
            var times = Object.values(notificationsBackend.snoozedUntil);
            return times.length ? Math.max(1, Math.min.apply(null, times) - Date.now()) : 600000;
        }
        repeat: false
        onTriggered: notificationsBackend.expireSnooze()
    }
    Connections {
        target: notificationsBackend.trackedNotifications
        function onValuesChanged() {
            var next = {}, asleep = {};
            var values = notificationsBackend.trackedNotifications.values;
            for (var i = 0; i < values.length; ++i) {
                var key = String(values[i].id);
                if (notificationsBackend.receiptTimes[key] !== undefined)
                    next[key] = notificationsBackend.receiptTimes[key];
                if (notificationsBackend.snoozedUntil[key] !== undefined)
                    asleep[key] = notificationsBackend.snoozedUntil[key];
            }
            notificationsBackend.receiptTimes = next;
            notificationsBackend.snoozedUntil = asleep;
            if (!Object.keys(asleep).length) snoozeTimer.stop();
        }
    }
    signal notificationReceived(var notification)
    signal notificationTracked(var notification)

    onNotification: (notification) => {
        notification.tracked = true;
        var next = Object.assign({}, receiptTimes);
        next[String(notification.id)] = Date.now();
        receiptTimes = next;
        notificationsBackend.notificationTracked(notification);
        if (dndEnabled) return;
        var file = soundPath !== "" ? soundPath : "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga";
        Quickshell.execDetached(["mpv", "--no-video", "--really-quiet", "--volume=" + Math.round(volume), file]);
        notificationsBackend.notificationReceived(notification);
    }
}
