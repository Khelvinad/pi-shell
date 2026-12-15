import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// App search for any bar: long field on horizontal bars, round button opening the bulge on vertical ones
Rectangle {
    id: searchLauncher
    readonly property string hostEdge: parent && parent.barEdge !== undefined ? parent.barEdge : unifiedFrame.barEdge
    readonly property bool vert: hostEdge === "left" || hostEdge === "right"
    readonly property bool active: globalState.notchSearchOpen && notchSearchPopup.anchorItem === searchLauncher
    readonly property bool pills: !!(parent && parent.pillsOn)
    readonly property bool holdsInput: topBarContent.searchBtn.topSearchInputHome.topSearchInput.parent === inputSlot
    property alias inputSlot: inputSlot
    visible: globalState.barModules.search
    implicitWidth: vert ? 28 : 170; implicitHeight: 28
    radius: m3.cBar(vert && active ? 9 : 14)
    Behavior on radius { M3SpringAnim { token: "spatialFast" } }
    Layout.alignment: Qt.AlignCenter
    color: {
        if (pills) return "transparent";
        var c = (active && vert) ? pal.primaryCont : pal.alloyRaised;
        return globalState.glassMode ? ga(c, 0.6) : c;
    }
    border.width: pills ? 0 : 1
    border.color: ga(pal.alloyOutline, 0.55)
    Behavior on color { M3ColorAnim {} }

    function open() {
        if (globalState.desktopEditMode) return;
        if (searchLauncher.active && vert) globalState.notchSearchOpen = false;
        else if (!searchLauncher.active) topBarContent.searchBtn.openFrom(searchLauncher);
    }
    MouseArea {
        anchors.fill: parent
        enabled: !searchLauncher.holdsInput
        cursorShape: searchLauncher.vert ? Qt.PointingHandCursor : Qt.IBeamCursor
        onClicked: searchLauncher.open()
    }

    Text {
        visible: searchLauncher.vert
        anchors.centerIn: parent
        text: ""
        font.family: "Material Symbols Rounded"; font.pixelSize: 15
        color: searchLauncher.active ? pal.primary : pal.colorOnSurfVar
    }

    RowLayout {
        visible: !searchLauncher.vert
        anchors.fill: parent
        anchors.leftMargin: 8; anchors.rightMargin: 4
        spacing: 6
        Text {
            text: ""
            font.family: "Material Symbols Rounded"; font.pixelSize: 15
            color: searchLauncher.active ? pal.primary : pal.colorOnSurfVar
        }
        Item {
            id: inputSlot
            Layout.fillWidth: true
            Layout.fillHeight: true
            Text {
                anchors.fill: parent
                visible: !searchLauncher.holdsInput
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: globalState.searchMode === "files" ? tr("search_files") : tr("search_apps")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
                color: pal.muted
            }
        }
        Rectangle {
            Layout.preferredWidth: 22; Layout.preferredHeight: 22
            radius: globalState.searchMode === "files" ? m3.cCtl(7) : height / 2
            color: (globalState.searchMode === "files" || slFilesHov.hovered) ? pal.primary : containerDark(pal.secondaryCont)
            Behavior on color { M3ColorAnim {} }
            Text {
                anchors.centerIn: parent
                text: ""
                font.family: "Material Symbols Rounded"; font.pixelSize: 13
                color: (globalState.searchMode === "files" || slFilesHov.hovered) ? pal.colorOnPrimary : pal.primary
            }
            HoverHandler { id: slFilesHov }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    globalState.searchMode = (globalState.searchMode === "files") ? "apps" : "files";
                    var inp = topBarContent.searchBtn.topSearchInputHome.topSearchInput;
                    if (globalState.searchMode === "files") globalState.runFileSearch(inp.text);
                    if (searchLauncher.active) inp.forceActiveFocus(); else searchLauncher.open();
                }
            }
        }
    }
}
