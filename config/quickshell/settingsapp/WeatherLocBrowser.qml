import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Branching picker: Country > State > Municipality, with a breadcrumb to go back up
ColumnLayout {
    id: wlb
    property var logic
    readonly property var crumbs: [{ name: tr("wloc_countries") }].concat(logic.path)
    readonly property var here: logic.path.length ? logic.path[logic.path.length - 1] : null
    Layout.fillWidth: true
    spacing: 12

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Flow {
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                model: wlb.crumbs
                delegate: Row {
                    id: crumb
                    required property var modelData
                    required property int index
                    readonly property bool isLast: index === wlb.crumbs.length - 1
                    spacing: 4
                    EChip {
                        text: crumb.modelData.name
                        icon: crumb.index === 0 ? "public" : ""
                        filter: false
                        selected: crumb.isLast
                        onClicked: if (!crumb.isLast) wlb.logic.open(wlb.logic.path.slice(0, crumb.index))
                    }
                    EIcon {
                        visible: !crumb.isLast
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevron_right"; size: 18; color: m3.inkSurfaceVariant
                    }
                }
            }
        }
        EButton {
            visible: wlb.here !== null
            size: "xs"; variant: "tonal"
            icon: ""
            text: wlb.here ? tr("wloc_use").arg(wlb.here.name) : ""
            busy: wlb.here !== null && wlb.logic.resolvingGid === wlb.here.gid
            onClicked: wlb.logic.pick(wlb.here)
        }
    }

    WeatherLocList {
        logic: wlb.logic
        model: wlb.logic.items
        showSub: false
        loading: wlb.logic.listing
        onPicked: (it) => wlb.logic.enter(it)
    }
}
