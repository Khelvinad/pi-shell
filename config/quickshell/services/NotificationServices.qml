import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import ".."

CoreServices {
    property alias notifClearTimer: notifClearTimer
    property alias notificationSoundWatchProcess: notificationSoundWatchProcess
    property alias notificationsBackend: notificationsBackend

    // Opt-in bounded archive, plain text summaries only; never retains bodies.
    FileView {
        id: alloyArchiveFile
        path: Quickshell.env("HOME") + "/.config/quickshell/alloy-notifications.json"
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }
    Timer {
        id: alloyArchiveSave
        interval: 750
        onTriggered: alloyArchiveFile.setText(JSON.stringify({version: 1, items: globalState.alloyArchive}))
    }
    function alloyClearArchive() {
        globalState.alloyArchive = [];
        alloyArchiveSave.restart();
    }
    Connections {
        target: globalState
        function onPrefsLoadedChanged() {
            if (!globalState.prefsLoaded || !globalState.alloyArchiveEnabled) return;
            try {
                var d = JSON.parse(alloyArchiveFile.text() || "{}");
                if (d.version === 1 && Array.isArray(d.items)) globalState.alloyArchive = d.items.filter(function(e) {
                    return e && typeof e.app === "string" && typeof e.summary === "string" && typeof e.time === "number" && isFinite(e.time);
                }).slice(0, 100).map(function(e) {
                    return {app: e.app.slice(0, 120), summary: e.summary.slice(0, 500), time: e.time};
                });
            } catch (e) {}
        }
    }

    Connections {
        target: notificationsBackend.trackedNotifications
        function onValuesChanged() { notifCapTimer.restart(); }
    }

    Timer {
        id: notifCapTimer
        interval: 600; repeat: false
        onTriggered: {
            var v = notificationsBackend.trackedNotifications.values.slice();
            var extra = v.length - 50;
            for (var i = 0; i < extra; i++) v[i].dismiss();
        }
    }

    Timer {
        id: notifClearTimer
        interval: 720; repeat: false
        onTriggered: {
            var v = globalState.notifClearSnapshot;
            globalState.notifClearSnapshot = [];
            globalState.dismissNotifications(v);
            globalState.notifClearing = false;
            globalState.notifExpanded = ({});
        }
    }

    NotificationsBackend {
        id: notificationsBackend
        dndEnabled: globalState.alloyEffectiveDnd
        soundPath: globalState.notificationSoundPath
        volume: globalState.notificationSoundVolume
        onNotificationTracked: (notification) => {
            if (!globalState.prefsLoaded || !globalState.alloyArchiveEnabled) return;
            globalState.alloyArchive = [{ app: String(notification.appName || notification.desktopEntry || "").slice(0, 120),
                summary: String(notification.summary || "").slice(0, 500), time: Date.now() }].concat(globalState.alloyArchive).slice(0, 100);
            alloyArchiveSave.restart();
        }
        onNotificationReceived: (notification) => {
            toastWindow.pushToast(
            notification.appName,
            notification.summary,
            notification.body,
            notification.urgency === NotificationUrgency.Critical
            );
        }
    }

    Process {
        id: notificationSoundListProcess
        command: ["bash", "-c",
        "SDIR=\"$HOME/.config/quickshell/notification-sound\"; mkdir -p \"$SDIR\"; " +
        "find \"$SDIR\" -maxdepth 1 -type f \\( -iname '*.mp3' -o -iname '*.wav' -o -iname '*.ogg' -o -iname '*.oga' -o -iname '*.flac' \\) | sort | while read -r f; do " +
        "  echo \"$f|$(basename \"$f\")\"; " +
        "done"
        ]
        running: false
        property var _acc: []
        stdout: SplitParser {
            onRead: (line) => {
                var parts = line.split("|");
                if (parts.length < 2) return;
                notificationSoundListProcess._acc.push({ path: parts[0], name: parts[1] });
            }
        }
        onRunningChanged: {
            if (running) { notificationSoundListProcess._acc = []; return; }
            globalState.notificationSoundList = notificationSoundListProcess._acc;
            notificationSoundListProcess._acc = [];
            globalState.notificationSoundLoaded = true;
        }
    }

    function reloadNotificationSounds() {
      globalState.notificationSoundList = [];
      globalState.notificationSoundLoaded = false;
      notificationSoundListProcess.running = true;
    }

    Timer {
        id: notificationSoundListInitTimer
        interval: 900; running: globalState.deferredLateReady; repeat: false
        onTriggered: reloadNotificationSounds()
    }

    Process {
        id: notificationSoundWatchProcess
        command: ["bash", "-c",
        // one inotifywait -m, killed by the kernel when quickshell dies (a bash loop outlived every restart)
        "SDIR=\"$HOME/.config/quickshell/notification-sound\"; mkdir -p \"$SDIR\"; " +
        "exec setpriv --pdeathsig TERM inotifywait -m -q -e create,delete,moved_to,moved_from,close_write \"$SDIR\" 2>/dev/null"
        ]
        running: false
        stdout: SplitParser { onRead: (line) => notificationSoundReloadTimer.restart() }
    }
    Timer { id: notificationSoundReloadTimer; interval: 300; repeat: false; onTriggered: reloadNotificationSounds() }

    function setNotificationSoundPath(path) {
      globalState.notificationSoundPath = path;
      savePrefs();
    }

    function setNotificationSoundVolume(v) {
      v = Math.max(0, Math.min(100, Math.round(v)));
      if (globalState.notificationSoundVolume === v) return;
      globalState.notificationSoundVolume = v;
      savePrefs();
    }

    function previewNotificationSound(path) {
      if (!path) return;
      Quickshell.execDetached(["mpv", "--no-video", "--really-quiet", "--volume=" + Math.round(globalState.notificationSoundVolume), path]);
    }
}
