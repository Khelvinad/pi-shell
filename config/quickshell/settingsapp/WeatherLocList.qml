import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import ".."
import "../ui"

// Place list for the weather location picker (search results or one tree level)
Item {
    id: wll
    property var model: []
    property bool loading: false
    property string emptyText: ""
    property var logic
    property bool showSub: true
    signal picked(var it)
    Layout.fillWidth: true
    implicitHeight: 340

    readonly property var levelIcons: ["public", "map", "location_city"]
    readonly property string curGid: globalState.weatherLocManual ? String(globalState.weatherLoc.gid) : ""

    ELoading { anchors.centerIn: parent; visible: wll.loading && wll.model.length === 0; running: visible }
    EText {
        anchors.centerIn: parent
        visible: !wll.loading && wll.model.length === 0 && wll.emptyText !== ""
        role: "bodyLarge"; color: m3.inkSurfaceVariant
        text: wll.emptyText
    }
    ListView {
        RoundClip { target: wllView }
        id: wllView
        anchors.fill: parent
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: wll.model
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: EListItem {
            id: wllRow
            required property var modelData
            required property int index
            width: wllView.width - 10
            rowH: wll.showSub && modelData.sub !== "" ? 60 : 52
            first: index === 0
            last: index === wllView.count - 1
            selected: modelData.gid === wll.curGid
            icon: wll.levelIcons[modelData.level] || "place"
            title: modelData.name
            subtitle: wll.showSub ? modelData.sub : ""
            onClicked: wll.picked(modelData)
            ELoading { size: 24; visible: wll.logic.resolvingGid === wllRow.modelData.gid; running: visible }
            EIcon { visible: wllRow.selected; name: "check"; size: 20; color: m3.inkSecondaryContainer }
            EIcon { visible: wllRow.modelData.kids; name: "chevron_right"; size: 22; color: m3.inkSurfaceVariant }
        }
    }
}
