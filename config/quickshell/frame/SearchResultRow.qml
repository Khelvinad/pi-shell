import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../panels"

Item {
    id: srr
    property ListView list: null
    property Item guard: null
    property real blockRadius: m3.cBar(18)
    property bool pillHover: false
    property color hoverColor: pal.surfacePop
    property bool roundIcons: false
    signal launched()
    required property var modelData
    required property int index
    readonly property bool isHeader: !!modelData.isHeader
    readonly property bool inBlk: !!modelData.inBlock
    readonly property bool segFirst: inBlk ? !!modelData.segFirst : index === 0
    readonly property bool segLast: inBlk ? !!modelData.blockLast : (srr.list !== null && index === srr.list.count - 1)
    readonly property real rowH: isHeader ? 30 : 32
    readonly property real padTop: (inBlk && isHeader && index > 0) ? 6 : 0
    readonly property real gapAfter: isHeader ? 2 : (segLast ? (inBlk ? 6 : 0) : 2)
    readonly property real smallR: m3.cBar(4)
    readonly property real bigR: srr.blockRadius
    readonly property bool hov: !isHeader && itemHov.hovered
    readonly property real hovR: m3.cBar(srr.pillHover ? rowH / 2 : 12)
    property real topR: hov ? Math.max(hovR, segFirst ? bigR : 0) : (segFirst ? bigR : smallR)
    property real botR: hov ? Math.max(hovR, segLast ? bigR : 0) : (segLast ? bigR : smallR)
    Behavior on topR { M3SpringAnim { token: "spatialFast" } }
    Behavior on botR { M3SpringAnim { token: "spatialFast" } }
    width: srr.list.width
    height: padTop + rowH + gapAfter

    Rectangle {
        visible: !srr.isHeader
        y: srr.padTop
        width: parent.width
        height: srr.rowH
        topLeftRadius: srr.topR; topRightRadius: srr.topR
        bottomLeftRadius: srr.botR; bottomRightRadius: srr.botR
        color: globalState.glassMode ? ga(pal.alloyRaised, 0.87) : pal.alloyRaised
        Rectangle {
            anchors.fill: parent
            topLeftRadius: srr.topR; topRightRadius: srr.topR
            bottomLeftRadius: srr.botR; bottomRightRadius: srr.botR
            color: srr.hov ? srr.hoverColor : "transparent"
            Behavior on color { M3ColorAnim { ms: srr.pillHover ? m3.durFast : m3.durDefault } }
        }
    }

    Item {
        x: 0
        y: srr.padTop
        width: parent.width
        height: srr.rowH

        RowLayout {
            visible: !!modelData.isHeader
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 6
            Text {
                text: modelData.glyph || ""
                font.family: "Material Symbols Rounded"; font.pixelSize: 13
                color: pal.primary
            }
            Text {
                text: modelData.name.toUpperCase()
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Bold
                font.letterSpacing: 1.2
                color: pal.muted
            }
            Item { Layout.fillWidth: true }
        }

        RowLayout {
            visible: !modelData.isHeader
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            Item {
                width: 22; height: 22
                AppIcon {
                    anchors.fill: parent
                    visible: globalState.searchMode !== "files"
                    iconPath: modelData.icon || ""
                    name: modelData.name || ""
                    glyph: modelData.internal ? (modelData.glyph || "") : ""
                    tileRadius: m3.cBar(11)
                    letterColor: srr.list.appIconColor
                    letterBg: pal.surfaceElevated; letterRadius: m3.cBar(srr.roundIcons ? 11 : 6)
                }
                Rectangle {
                    anchors.fill: parent
                    visible: globalState.searchMode === "files"
                    radius: m3.cBar(srr.roundIcons ? 11 : 6)
                    color: modelData.icon ? "transparent" : pal.surfaceElevated
                    Text {
                        anchors.centerIn: parent
                        visible: !modelData.icon
                        text: "\ue873"
                        font.family: "Material Symbols Rounded"; font.pixelSize: 13
                        color: srr.list.appIconColor
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: modelData.name
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Medium
                color: srr.list.appTitleColor
                elide: Text.ElideRight; Marquee {}
                verticalAlignment: Text.AlignVCenter
            }
        }

        HoverHandler { id: itemHov; enabled: !modelData.isHeader }
        MouseArea {
            enabled: !modelData.isHeader
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onPressed: {
                topBarContent.searchBtn.topSearchInputHome.islandSearchCloseTimer.stop();
                srr.guard.clickGuard = true;
            }
            onReleased: srr.guard.clickGuard = false
            onClicked: {
                if (globalState.searchMode !== "files") globalState.launchApp(modelData);
                else if (modelData.filePath) Quickshell.execDetached(["env", "-u", "GALLIUM_THREAD", "-u", "mesa_glthread", "-u", "MALLOC_CONF", "kitty", "-e", "yazi", modelData.filePath]);
                topBarContent.searchBtn.topSearchInputHome.topSearchInput.text = "";
                leftPanelContent.leftLauncherCard.searchQuery = "";
                srr.launched();
            }
        }
    }
}
