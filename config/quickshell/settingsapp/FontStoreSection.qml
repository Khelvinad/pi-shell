import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import ".."
import "../ui"

// Settings → Type: search, install and add text fonts from pacman and the AUR
ESection {
    id: fss
    title: tr("fst_title")
    subtitle: tr("fst_desc")
    icon: "\ue167"
    readonly property var sources: [
        { v: "all", t: tr("fst_src_all") }, { v: "repo", t: tr("fst_src_repo") }, { v: "aur", t: tr("fst_src_aur") }
    ]
    function _initial() { if (visible && !fontStore.searched && !fontStore.searching) fontStore.search(""); }
    onVisibleChanged: _initial()
    Component.onCompleted: _initial()

    Timer { id: fssDebounce; interval: 550; onTriggered: fontStore.search(fssInput.text.trim()) }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 52
        radius: m3.corner(26)
        color: m3.glassy(m3.surfaceContainerHighest, 0.6)
        border.width: fssInput.activeFocus ? 2 : 0
        border.color: m3.primary
        EIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; name: "search"; color: m3.inkSurfaceVariant }
        TextInput {
            id: fssInput
            x: 52; width: parent.width - 52 - 96
            anchors.verticalCenter: parent.verticalCenter
            color: m3.inkSurface; font.family: m3.fontBody; font.pixelSize: Math.round(15 * m3.fs)
            selectByMouse: true; clip: true
            selectionColor: m3.primary; selectedTextColor: m3.inkPrimary
            onTextChanged: fssDebounce.restart()
            onAccepted: { fssDebounce.stop(); fontStore.search(text.trim()); }
            EText {
                anchors.verticalCenter: parent.verticalCenter
                visible: parent.text === ""
                role: "bodyLarge"; color: m3.inkSurfaceVariant
                text: tr("fst_search_ph")
            }
        }
        MorphLoader {
            anchors.right: parent.right; anchors.rightMargin: 52
            anchors.verticalCenter: parent.verticalCenter
            size: 22; fillColor: m3.primary
            visible: running; running: fontStore.searching
        }
        EIconButton {
            anchors.right: parent.right; anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            visible: fssInput.text !== ""
            icon: "close"
            onClicked: fssInput.text = ""
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: fss.sources
            EChip {
                required property var modelData
                text: modelData.t
                selected: fontStore.source === modelData.v
                onClicked: fontStore.search(fssInput.text.trim(), modelData.v)
            }
        }
        Item { Layout.fillWidth: true }
        EText {
            visible: fontStore.searched
            role: "labelMedium"; color: m3.inkSurfaceVariant
            text: tr("fst_count").arg(fontStore.results.length).arg(fontStore.total)
        }
    }

    Rectangle {
        visible: fontStore.source !== "repo" || fontStore.notice !== ""
        Layout.fillWidth: true
        implicitHeight: fssNote.implicitHeight + 20
        radius: m3.corner(16)
        color: fontStore.notice !== "" && fontStore.noticeErr ? m3.errorContainer : m3.glassy(m3.surfaceContainerHighest, 0.6)
        RowLayout {
            id: fssNote
            x: 14; y: 10; width: parent.width - 28
            spacing: 10
            EIcon { name: fontStore.notice !== "" ? (fontStore.noticeErr ? "error" : "check_circle") : "shield"; size: 20; color: fontStore.noticeErr && fontStore.notice !== "" ? m3.inkErrorContainer : m3.primary }
            EText {
                Layout.fillWidth: true; wrapMode: Text.WordWrap; role: "bodySmall"
                color: fontStore.notice !== "" && fontStore.noticeErr ? m3.inkErrorContainer : m3.inkSurfaceVariant
                text: fontStore.notice !== "" ? fontStore.notice
                    : (fontStore.aurError !== "" ? tr("fst_aur_error").arg(fontStore.aurError) : tr("fst_aur_note"))
            }
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: 420
        EmptyHint {
            anchors.centerIn: parent
            visible: fontStore.searched && !fontStore.searching && fontStore.results.length === 0
            text: tr("fst_no_results")
            key: fssInput.text
        }
        ListView {
            RoundClip { target: fssList }
            id: fssList
            anchors.fill: parent
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: fontStore.results
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: FontStoreRow {
                required property var modelData
                required property int index
                width: fssList.width - 10
                item: modelData
                first: index === 0
                last: index === fssList.count - 1
                expanded: fontStore.expandedPkg === modelData.name
                onToggled: {
                    fontStore.expandedPkg = expanded ? "" : modelData.name;
                    if (fontStore.expandedPkg !== "") fontStore.loadFamilies(modelData.name);
                }
            }
        }
    }

    FontStoreMine { }
}
