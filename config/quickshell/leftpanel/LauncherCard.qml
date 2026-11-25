import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."
import "AppSearch.js" as AppSearch

Item {
    id: leftLauncherCard
    visible: false
    width: 0; height: 0
    property string searchQuery: ""

    property var sortedApps: null
    function refresh() {
        sortedApps = null;
        filteredApps = getFilteredApps();
    }
    function getFilteredApps() {
        var q = leftLauncherCard.searchQuery.toLowerCase().trim();
        var usage = function (a) { return globalState.appUsageCount(a); };
        if (!sortedApps) sortedApps = AppSearch.sortByUsage(globalState.appList.concat(globalState.internalApps), usage);
        var all = sortedApps;
        if (q.length === 0)
        return AppSearch.blocks(all, globalState.internalApps, globalState.appList, usage,
        [tr("launcher_most_used"), tr("launcher_system"), tr("launcher_all_apps")]);
        return AppSearch.rank(all, q);
    }

    property var filteredApps: []
    Component.onCompleted: refresh()
    readonly property bool blockMode: globalState.searchMode !== "files" && searchQuery.trim().length === 0

    onSearchQueryChanged: filteredApps = leftLauncherCard.getFilteredApps()
    Connections {
        target: globalState
        function onAppListChanged() {
            leftLauncherCard.refresh()
        }
        function onAppListLoadedChanged() {
            leftLauncherCard.refresh()
        }
        function onAppUsageChanged() {
            leftLauncherCard.refresh()
        }
        function onInternalAppsChanged() {
            leftLauncherCard.refresh()
        }
        function onLanguageChanged() {
            leftLauncherCard.refresh()
        }
    }

    property bool showLoading: globalState.searchMode === "apps" && globalState.appListLoading && globalState.appList.length === 0
    property bool showEmpty: globalState.searchMode === "apps" && !globalState.appListLoading && globalState.appList.length === 0 && !globalState.appListLoaded
    property bool showEmptyFiles: globalState.searchMode === "files" && leftLauncherCard.searchQuery.trim().length >= 2 && globalState.fileSearchResults.length === 0
}
