import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// One package from the font store search; installed packages unfold into their families
Rectangle {
    id: fsr
    property var item: ({})
    property bool first: false
    property bool last: false
    property bool expanded: false
    signal toggled()
    readonly property bool busy: fontStore.busyPkg === item.name
    readonly property var families: fontStore.pkgFamilies[item.name] || null
    readonly property bool isAur: item.repo === "aur"
    readonly property real outerR: m3.corner(20)
    Layout.fillWidth: true
    implicitHeight: fsrCol.implicitHeight + 20
    topLeftRadius: first ? outerR : m3.corner(4); topRightRadius: first ? outerR : m3.corner(4)
    bottomLeftRadius: last ? outerR : m3.corner(4); bottomRightRadius: last ? outerR : m3.corner(4)
    Spring { id: fsrH; target: fsrMa.containsMouse ? 1 : 0; token: "effectsFast" }
    color: m3.state(expanded ? m3.secondaryContainer : m3.glassy(m3.surfaceContainerHigh, 0.6), m3.inkSurface, 0.06 * fsrH.value)
    Behavior on color { ColorAnimation { duration: m3.themeSwitching ? 0 : 160 } }
    MouseArea {
        id: fsrMa
        anchors.fill: parent; hoverEnabled: true
        cursorShape: fsr.item.installed ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (fsr.item.installed) fsr.toggled()
    }
    ColumnLayout {
        id: fsrCol
        x: 14; y: 10; width: fsr.width - 28
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 40; Layout.preferredHeight: 40
                radius: m3.corner(fsr.item.installed ? 14 : 20)
                color: fsr.item.installed ? m3.primary : m3.surfaceContainerHighest
                EIcon { anchors.centerIn: parent; name: fsr.item.installed ? "download_done" : "font_download"; size: 22; color: fsr.item.installed ? m3.inkPrimary : m3.inkSurfaceVariant }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 2
                Item {
                    Layout.fillWidth: true
                    implicitHeight: fsrName.implicitHeight
                    EText {
                        id: fsrName
                        width: Math.min(implicitWidth, parent.width - fsrMeta.width - 8)
                        text: fsr.item.name; role: "titleSmall"; elide: Text.ElideRight
                        color: fsr.expanded ? m3.inkSecondaryContainer : m3.inkSurface
                    }
                    Row {
                        id: fsrMeta
                        x: fsrName.width + 8; spacing: 8
                        anchors.verticalCenter: fsrName.verticalCenter
                        Rectangle {
                            width: fsrBadge.implicitWidth + 14; height: 20; radius: m3.cCtl(10)
                            color: fsr.isAur ? m3.tertiaryContainer : m3.surfaceContainerHighest
                            EText { id: fsrBadge; anchors.centerIn: parent; role: "labelSmall"; text: fsr.isAur ? "AUR" : fsr.item.repo; color: fsr.isAur ? m3.inkTertiaryContainer : m3.inkSurfaceVariant }
                        }
                        EText { visible: fsr.isAur && fsr.item.votes > 0; anchors.verticalCenter: parent.verticalCenter; role: "labelSmall"; color: m3.inkSurfaceVariant; text: tr("fst_votes").arg(fsr.item.votes) }
                    }
                }
                EText {
                    Layout.fillWidth: true; role: "bodySmall"; color: m3.inkSurfaceVariant; elide: Text.ElideRight
                    text: fsr.busy && fontStore.logLine !== "" ? fontStore.logLine : fsr.item.desc
                }
            }
            ELoading { visible: fsr.busy; running: visible; size: 32 }
            EButton {
                visible: !fsr.busy && !fsr.item.installed
                enabled: fontStore.busyPkg === ""
                size: "xs"; variant: fsr.isAur ? "tonal" : "filled"; icon: "download"; text: tr("fst_install")
                onClicked: { fontStore.install(fsr.item); globalState.playUiClick(); }
            }
            EButton {
                visible: !fsr.busy && fsr.item.installed && fontStore.isStorePkg(fsr.item.name)
                enabled: fontStore.busyPkg === ""
                size: "xs"; variant: "outlined"; icon: "delete"; text: tr("fst_uninstall")
                onClicked: fontStore.uninstall(fsr.item.name)
            }
            EIconButton {
                visible: fsr.item.installed && !fsr.busy
                icon: fsr.expanded ? "expand_less" : "expand_more"
                onClicked: fsr.toggled()
            }
        }
        Flow {
            visible: fsr.expanded
            Layout.fillWidth: true
            spacing: 8
            EText { visible: fsr.families === null; role: "bodySmall"; color: m3.inkSurfaceVariant; text: "…" }
            EText { visible: fsr.families !== null && fsr.families.length === 0; role: "bodySmall"; color: m3.inkSurfaceVariant; text: tr("fst_no_text") }
            Repeater {
                model: fsr.expanded && fsr.families ? fsr.families : []
                EChip {
                    required property var modelData
                    readonly property bool added: fontStore.hasFamily(modelData.family)
                    text: modelData.family
                    icon: added ? "check" : "add"
                    selected: added
                    filter: false
                    onClicked: added ? fontStore.removeFamily(fontStore.keyOf(modelData.family)) : fontStore.addFamily(fsr.item.name, fsr.item.repo, modelData)
                }
            }
        }
    }
}
