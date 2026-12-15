import QtQuick
import QtQuick.Controls
import ".."
import "../ui"

// Clipboard text history (newest first, capped), with a limit chip and a two-step "clear all"
WxPage {
    id: hp
    readonly property var items: globalState.clipHistory.filter(function(e) { return !filter.text.trim() || e.t.toLowerCase().indexOf(filter.text.trim().toLowerCase()) >= 0; })
    readonly property real filterH: 34
    readonly property real barH: 32
    readonly property real rowH: 58
    readonly property real gap: 3
    readonly property real listH: Math.max(0, items.length * (rowH + gap) - gap) + filterH + 6
    property real now: Date.now()
    Timer { interval: 30000; repeat: true; running: hp.shown && clipBulgePopup.isOpen; triggeredOnStart: true; onTriggered: hp.now = Date.now() }

    Item {
        id: bar
        width: hp.width
        height: hp.barH
        opacity: hp.st(0)

        Rectangle {
            id: limitChip
            height: hp.barH
            width: limRow.implicitWidth + 24
            radius: limMa.pressed ? m3.cCtl(8) : hp.barH / 2
            Behavior on radius { M3SpringAnim { token: "spatialFast" } }
            color: m3.secondaryContainer
            StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSecondaryContainer; hovered: limMa.containsMouse; pressed: limMa.pressed }
            Row {
                id: limRow
                anchors.centerIn: parent
                spacing: 6
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: "history"; size: 17; color: m3.inkSecondaryContainer }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: hp.items.length + " / " + globalState.clipHistoryLimit
                    font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.Bold
                    color: m3.inkSecondaryContainer
                }
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: "unfold_more"; size: 16; color: m3.inkSecondaryContainer }
            }
            MouseArea {
                id: limMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    var opts = [10, 25, 50, 100];
                    var i = opts.indexOf(globalState.clipHistoryLimit);
                    clipSetHistoryLimit(opts[(i + 1) % opts.length]);
                }
            }
        }
        Text {
            anchors.left: limitChip.right; anchors.leftMargin: 10
            anchors.right: clearBtn.left; anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: tr("clip_text_only")
            elide: Text.ElideRight
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
            color: m3.inkSurfaceVariant
        }
        // two-step clear: first click arms (turns red, 3 s), second clears
        Rectangle {
            id: clearBtn
            property bool armed: false
            visible: globalState.clipHistory.length > 0
            anchors.right: parent.right
            height: hp.barH
            width: clrRow.implicitWidth + 24
            Behavior on width { M3SpringAnim { token: "spatialFast" } }
            radius: armed ? m3.cCtl(10) : hp.barH / 2
            Behavior on radius { M3SpringAnim { token: "spatialFast" } }
            color: armed ? m3.error : "transparent"
            border.width: armed ? 0 : 1
            border.color: m3.outlineVariant
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            clip: true
            StateLayer { anchors.fill: parent; radius: parent.radius; color: clearBtn.armed ? m3.inkError : m3.inkSurface; hovered: clrMa.containsMouse; pressed: clrMa.pressed }
            Row {
                id: clrRow
                anchors.centerIn: parent
                spacing: 6
                EIcon { anchors.verticalCenter: parent.verticalCenter; name: clearBtn.armed ? "delete_forever" : "delete_sweep"; size: 17; color: clearBtn.armed ? m3.inkError : m3.inkSurfaceVariant }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: tr(clearBtn.armed ? "clip_clear_confirm" : "clip_clear_all")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Bold
                    color: clearBtn.armed ? m3.inkError : m3.inkSurfaceVariant
                }
            }
            Timer { id: disarm; interval: 3000; onTriggered: clearBtn.armed = false }
            MouseArea {
                id: clrMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (!clearBtn.armed) { clearBtn.armed = true; disarm.restart(); return; }
                    disarm.stop(); clearBtn.armed = false; clipHistClear();
                }
            }
        }
    }

    TextField {
        id: filter
        x: 0; y: hp.barH + 4; width: hp.width; height: hp.filterH
        placeholderText: "Search clipboard"
        font.family: globalState.fontSecondary
        color: pal.alloyText
        background: Rectangle { radius: m3.cCtl(8); color: pal.alloyRaised; border.width: 1; border.color: pal.alloyOutline }
    }
    ListView {
        id: list
        RoundClip { target: list }
        y: hp.barH + hp.filterH + 10
        width: hp.width
        height: hp.height - y
        clip: true
        spacing: hp.gap
        boundsBehavior: Flickable.StopAtBounds
        model: hp.items
        ScrollBar.vertical: ScrollBar { policy: list.contentHeight > list.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
        delegate: ClipHistoryRow {
            required property var modelData
            width: list.width
            entry: modelData
            count: hp.items.length
            now: hp.now
            reveal: hp.st(Math.min(index, 6) + 1)
            onCopy: (t) => clipHistCopy(t)
            onRemove: (t) => clipHistRemove(t)
            onPin: (t) => clipHistTogglePin(t)
        }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 } }
        displaced: Transition { NumberAnimation { property: "y"; duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    }

    Column {
        visible: hp.items.length === 0
        y: hp.barH + hp.filterH + 10 + Math.max(0, (hp.height - hp.barH - hp.filterH - 10 - height) / 2)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        opacity: hp.st(1)
        EIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "history_toggle_off"; size: 30; color: m3.inkSurfaceVariant }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: filter.text.trim() ? "No matching entries" : tr("clip_history_empty")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
    }
}
