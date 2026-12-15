import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../panels"
import "../ui"

// Taskbar strip: one entry per app (pinned apps first); several windows of an app share it with pager dots
Flickable {
    id: openWindowsClip
    property alias openWindowsRow: openWindowsRow
    x: openWindowsModule.vert ? 0 : openWindowsModule.folderSize + 8
    y: openWindowsModule.vert ? openWindowsModule.folderSize + 8 : 0
    width: Math.max(0, parent.width - x)
    height: Math.max(0, parent.height - y)
    contentWidth: openWindowsRow.implicitWidth
    contentHeight: openWindowsRow.implicitHeight
    flickableDirection: openWindowsModule.vert ? Flickable.VerticalFlick : Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    visible: globalState.barModules.windows && openWindowsModule.expanded
    clip: true
    Connections {
        target: globalState
        function onOpenClientsChanged() { openWindowsRepeater.rebuild(); }
        function onActiveWorkspaceChanged() { openWindowsRepeater.rebuild(); }
        function onPinnedAppsChanged() { openWindowsRepeater.rebuild(); }
        function onAppListChanged() { openWindowsRepeater.rebuild(); }
    }

    Grid {
        id: openWindowsRow
        readonly property real overhang: openWindowsModule.pills ? (openWindowsModule.pillThick - 28) / 2 : 0
        y: openWindowsModule.vert ? -overhang : (parent.height - height) / 2
        x: openWindowsModule.vert ? (parent.width - width) / 2 : 0
        width: implicitWidth
        spacing: openWindowsModule.pills ? globalState.barModuleGap : 3
        columns: openWindowsModule.vert ? 1 : 99
        // wave hover effect: pointer position along the strip (NaN when away); each slot works out its own lift
        HoverHandler { id: waveHov; enabled: globalState.taskbarHoverFx === "wave" }
        readonly property real waveAt: waveHov.enabled && waveHov.hovered ? (openWindowsModule.vert ? waveHov.point.position.y : waveHov.point.position.x) : NaN

        Repeater {
            id: openWindowsRepeater
            property var groupsByKey: ({})
            model: ListModel { id: slotKeys }
            function build() {
                // Show live windows from every workspace in the folder drawer.
                // Clicking an entry still focuses its specific window through the taskbar preview.
                var clients = globalState.openClients.slice();
                clients.sort(function (a, b) {
                    var aActive = a.address === globalState.activeWindowAddress;
                    var bActive = b.address === globalState.activeWindowAddress;
                    if (aActive !== bActive) return aActive ? -1 : 1;
                    var aHere = a.workspace === globalState.activeWorkspace;
                    var bHere = b.workspace === globalState.activeWorkspace;
                    if (aHere !== bHere) return aHere ? -1 : 1;
                    return (a.workspace || 0) - (b.workspace || 0);
                });
                return taskbarGroups(clients, globalState.pinnedApps);
            }
            // sync by key (remove / move / insert) instead of replacing the model: replacing recreated every slot
            function rebuild() {
                var groups = build(), map = {}, keys = groups.map(function (g) { map[g.key] = g; return g.key; });
                groupsByKey = map;
                for (var r = slotKeys.count - 1; r >= 0; r--) if (!map[slotKeys.get(r).slotKey]) slotKeys.remove(r);
                for (var i = 0; i < keys.length; i++) {
                    if (i < slotKeys.count && slotKeys.get(i).slotKey === keys[i]) continue;
                    var j = -1;
                    for (var m = i + 1; m < slotKeys.count; m++) if (slotKeys.get(m).slotKey === keys[i]) { j = m; break; }
                    if (j >= 0) slotKeys.move(j, i, 1);
                    else slotKeys.insert(i, { slotKey: keys[i] });
                }
            }
            Component.onCompleted: rebuild()
            delegate: TaskbarSlot { groups: openWindowsRepeater.groupsByKey; vert: openWindowsModule.vert; pills: openWindowsModule.pills; pillThick: openWindowsModule.pillThick; contentK: openWindowsModule.contentK; edge: openWindowsModule.hostEdge; waveAt: openWindowsRow.waveAt; waveGap: openWindowsRow.spacing }
        }
    }
}
