import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

Item {
    id: topSearchInputHome
    property alias islandSearchCloseTimer: islandSearchCloseTimer
    property alias topSearchInput: topSearchInput
    Layout.fillWidth: true
    Layout.fillHeight: true
    // placeholder while the shared input is typing in another bar's search pill
    Text {
        anchors.fill: parent
        visible: topSearchInput.parent !== topSearchInputHome
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: globalState.searchMode === "files" ? tr("search_files") : tr("search_apps")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(16 * globalState.fontScale)
        color: pal.muted
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { globalState.notchSearchOpen = false; Qt.callLater(searchBtn.focusField); } }
    }
    TextInput {
        id: topSearchInput
        anchors.fill: parent
        TapHandler {
            onTapped: {
                if (!globalState.islandSearchOpen && !globalState.notchSearchOpen)
                searchBtn.openVertical();
            }
        }
        verticalAlignment: TextInput.AlignVCenter
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Medium
        color: pal.colorOnSurface
        selectionColor: pal.toggleOn
        clip: true
        onTextChanged: {
            leftPanelContent.leftLauncherCard.searchQuery = text;
            if (globalState.searchMode === "files") globalState.runFileSearch(text);
        }
        onActiveFocusChanged: {
            if (activeFocus && searchBtn.movingInput) return;
            if (activeFocus) {
                if (!globalState.notchSearchOpen) notchSearchPopup.trigger = null;
                if (unifiedFrame.islandMode && !(globalState.notchSearchOpen && notchSearchPopup.fromExtra)) {
                    islandSearchCloseTimer.stop();
                    globalState.islandControlOpen = false;
                    globalState.islandSearchOpen = true;
                } else {
                    islandSearchCloseTimer.stop();
                    globalState.closeOthers("notchSearch");
                    globalState.notchControlOpen = false;
                    globalState.notchSearchOpen = true;
                }
            } else {
                islandSearchCloseTimer.restart();
            }
        }
        Timer {
            id: islandSearchCloseTimer
            interval: 250
            repeat: false
            onTriggered: { globalState.islandSearchOpen = false; globalState.notchSearchOpen = false; }
        }
        Keys.onEscapePressed: {
            topSearchInput.text = "";
            leftPanelContent.leftLauncherCard.searchQuery = "";
            globalState.calendarMenuOpen = false;
            globalState.islandSearchOpen = false;
            globalState.notchSearchOpen = false;
        }
        Keys.onReturnPressed: {
            if (globalState.searchMode === "files") {
                var files = globalState.fileSearchResults;
                if (files.length > 0) {
                    if (files[0].filePath) Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "kitty", "-e", "yazi", files[0].filePath]);
                    topSearchInput.text = "";
                    leftPanelContent.leftLauncherCard.searchQuery = "";
                    globalState.calendarMenuOpen = false;
                    globalState.islandSearchOpen = false;
                    globalState.notchSearchOpen = false;
                }
            } else {
                var apps = leftPanelContent.leftLauncherCard.filteredApps;
                var firstApp = null;
                for (var ai = 0; ai < apps.length; ai++) {
                    if (!apps[ai].isHeader) { firstApp = apps[ai]; break; }
                }
                if (firstApp) {
                    globalState.launchApp(firstApp);
                    topSearchInput.text = "";
                    leftPanelContent.leftLauncherCard.searchQuery = "";
                    globalState.calendarMenuOpen = false;
                    globalState.islandSearchOpen = false;
                    globalState.notchSearchOpen = false;
                }
            }
        }
        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            text: topSearchInput.text.length === 0
            ? (globalState.searchMode === "files" ? tr("search_files")
            : tr("search_apps"))
            : ""
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(16 * globalState.fontScale)
            color: pal.muted
        }
    }
}
