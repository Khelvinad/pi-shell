import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "../panels"
import "../ui"

// Taskbar strip: one entry per app (pinned apps first); several windows of an app share it with pager dots
Item {
    id: openWindowsClip
    property alias openWindowsRow: openWindowsRow
    anchors.fill: parent
    visible: globalState.barModules.windows
    clip: false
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
        x: openWindowsModule.vert ? (parent.width - width) / 2 : -overhang
        spacing: openWindowsModule.pills ? globalState.barModuleGap : 12
        columns: openWindowsModule.vert ? 1 : 99
        // wave hover effect: pointer position along the strip (NaN when away); each slot works out its own lift
        HoverHandler { id: waveHov; enabled: globalState.taskbarHoverFx === "wave" }
        readonly property real waveAt: waveHov.enabled && waveHov.hovered ? (openWindowsModule.vert ? waveHov.point.position.y : waveHov.point.position.x) : NaN

        Repeater {
            id: openWindowsRepeater
            property var groupsByKey: ({})
            model: ListModel { id: slotKeys }
            function build() {
                var ws = globalState.activeWorkspace;
                return taskbarGroups(globalState.openClients.filter(function (c) { return c.workspace === ws; }), globalState.pinnedApps);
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
