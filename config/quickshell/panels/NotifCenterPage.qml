import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import ".."
import "../panels"
import "../ui"

Item {
    id: notifPage
    visible: opacity > 0.01
    Behavior on opacity { M3NumberAnim {} }

    property var _notifs: {
        var v = notificationsBackend.trackedNotifications.values.slice();
        v.reverse();
        var snoozed = notificationsBackend.snoozedUntil;
        return v.filter(function(n) { return snoozed[String(n.id)] === undefined; });
    }
    property string query: ""
    property bool archiveView: false
    Connections {
        target: globalState
        function onAlloyArchiveEnabledChanged() {
            if (!globalState.alloyArchiveEnabled) notifPage.archiveView = false;
        }
    }
    readonly property var archiveRows: globalState.alloyArchive.filter(function(e) {
        var q = query.trim().toLowerCase();
        return !q || (e.app + " " + e.summary).toLowerCase().indexOf(q) >= 0;
    })
    property var _filtered: {
        var q = query.trim().toLowerCase();
        if (!q) return _notifs;
        return _notifs.filter(function(n) {
            return [n.appName, n.summary, n.body].some(function(v) { return String(v || "").toLowerCase().indexOf(q) >= 0; });
        });
    }
    readonly property int snoozedCount: Object.keys(notificationsBackend.snoozedUntil).length
    property bool groupByApp: false
    property var _groups: groupByApp ? globalState.groupNotifications(_filtered) : _filtered.map(function(n, i) {
        return {key: "entry:" + String(n.id !== undefined ? n.id : i), appName: n.appName || n.desktopEntry || "", items: [n]};
    })
    function _delayedCall(delayMs, fn) {
        var t = notifDelayTimerComp.createObject(notifPage, { interval: Math.max(0, delayMs) });
        if (!t) { fn(); return; }
        t.triggered.connect(function () { fn(); t.destroy(); });
        t.start();
    }
    Component {
        id: notifDelayTimerComp
        Timer { repeat: false }
    }

    Rectangle {
        id: notifCard
        anchors.fill: parent
        radius: m3.cPanel(14)
        color: globalState.alloyGlassEnabled ? ga(pal.alloySurface, globalState.alloyGlassOpacity) : pal.alloySurface
        border.width: 1
        border.color: ga(pal.alloyOutline, globalState.alloyOutlineStrength)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                spacing: 8
                Text {
                    text: "\ue7f4"; font.family: "Material Symbols Rounded"; font.pixelSize: 15
                    color: pal.primary; opacity: globalState.glassMode ? 0.88 : 1.0
                }
                Text {
                    text: tr("notifications"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                    color: pal.colorOnSurfVar; opacity: globalState.glassMode ? 0.88 : 1.0
                }
                Text {
                    visible: notifPage._notifs.length > 0
                    text: notifPage._notifs.length + " " + tr("notifications_lbl")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); color: pal.muted
                }
                Item { Layout.fillWidth: true }
                EIconButton { icon: "\ue8b5"; toggleable: true; visible: globalState.alloyArchiveEnabled; checked: notifPage.archiveView; onClicked: notifPage.archiveView = !notifPage.archiveView }
                EIconButton { icon: "\ue8ef"; toggleable: true; visible: !notifPage.archiveView; checked: notifPage.groupByApp; onClicked: notifPage.groupByApp = !notifPage.groupByApp }
                Rectangle {
                    id: clearAllBtn
                    visible: !notifPage.archiveView && notifPage._notifs.length > 0
                    width: clearAllRow.implicitWidth + 32; height: 40; radius: m3.cPanel(20)
                    color: {
                        var c = containerDark(pal.secondaryCont);
                        return (globalState.glassMode && true) ? ga(c, 0.78) : c;
                    }
                    Behavior on color { M3ColorAnim {} }
                    Rectangle { anchors.fill: parent; radius: parent.radius; color: pal.colorOnSurface; opacity: clearAllBtnMa.pressed ? 0.12 : (clearAllHov.hovered ? 0.08 : 0); Behavior on opacity { NumberAnimation { duration: m3.durFast } } }
                    RowLayout {
                        id: clearAllRow
                        anchors.centerIn: parent
                        spacing: 4
                        Text { text: "\ue16c"; font.family: "Material Symbols Rounded"; font.pixelSize: 13; color: pal.primary }
                        Text { text: tr("clear_all"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium; color: pal.colorOnSurface }
                    }
                    HoverHandler { id: clearAllHov }
                    MouseArea { id: clearAllBtnMa;
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: globalState.clearAllNotifications()
                    }
                }
            }

            EButton {
                Layout.fillWidth: true
                visible: !notifPage.archiveView && notifPage.snoozedCount > 0
                text: "Show " + notifPage.snoozedCount + " snoozed"
                onClicked: notificationsBackend.snoozedUntil = ({})
            }
            TextField {
                Layout.fillWidth: true
                visible: notifPage.archiveView || notifPage._notifs.length > 0
                placeholderText: notifPage.archiveView ? "Filter saved history" : "Filter notifications"
                font.family: globalState.fontSecondary
                color: pal.alloyText
                placeholderTextColor: pal.alloySecondaryText
                onTextChanged: notifPage.query = text
                background: Rectangle {
                    radius: m3.cPanel(8)
                    color: pal.alloyRaised
                    border.width: 1
                    border.color: pal.alloyOutline
                }
            }
            Text {
                Layout.fillWidth: true
                visible: !notifPage.archiveView && notifPage._notifs.length > 0 && notifPage._filtered.length === 0
                text: "No matching notifications"
                color: pal.alloySecondaryText
                font.family: globalState.fontSecondary
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ScrollView {
                    RoundClip { target: notifScroll; itemRadius: (it, e) => it.topR !== undefined ? (e === "bottom" ? it.botR : it.topR) : (it.outerR !== undefined ? it.outerR : 0) }
                    id: notifScroll
                    anchors.fill: parent
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    visible: !notifPage.archiveView && (notifPage._notifs.length > 0 || globalState.recActive)

                    ColumnLayout {
                        id: notifListCol
                        width: parent.width
                        spacing: 8

                        RecNotifCard {
                            Layout.fillWidth: true
                            visible: globalState.recActive
                            outerR: m3.cPanel(28)
                            cardColor: globalState.glassMode ? ga(pal.notifCard, 0.6) : pal.notifCard
                        }

                        Repeater {
                            id: notifRepeater
                            model: notifPage._groups
                            delegate: NotifGroupCard {
                                clipFlick: notifScroll.contentItem
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                items: modelData.items
                                appName: modelData.appName
                                expanded: !!globalState.notifExpanded[modelData.key]
                                clearing: globalState.notifClearing
                                clearDelay: Math.min(index * 60, 360)
                                isFirst: index === 0
                                isLast: index === notifRepeater.count - 1
                                edgeRadius: m3.cPanel(10)
                                cardColor: globalState.alloyGlassEnabled ? ga(pal.alloyRaised, globalState.alloyGlassOpacity) : pal.alloyRaised
                                maxRadius: m3.cPanel(8)
                                hoverColor: pal.alloyRaised
                                textColor: pal.alloyText
                                subColor: pal.alloySecondaryText
                                mutedColor: pal.alloySecondaryText
                                timeline: true
                                receiptTimes: notificationsBackend.receiptTimes
                                accentColor: pal.primary
                                accentTextColor: pal.colorOnPrimary
                                errorColor: pal.error
                                onToggleExpand: { globalState.toggleNotifGroup(modelData.key); }
                                onDismissNotif: (n) => globalState.dismissNotifications([n])
                                onDismissGroup: (list) => globalState.dismissNotifications(list)
                                onSnoozeGroup: (list) => notificationsBackend.snooze(list)
                            }
                        }
                    }
                }

                ListView {
                    anchors.fill: parent
                    visible: notifPage.archiveView
                    clip: true
                    spacing: 6
                    model: notifPage.archiveView ? notifPage.archiveRows : []
                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width
                        height: archiveCol.implicitHeight + 18
                        radius: m3.cPanel(8)
                        color: pal.alloyRaised
                        Column {
                            id: archiveCol
                            x: 9; y: 9; width: parent.width - 18; spacing: 4
                            Text { width: parent.width; text: modelData.app + " · " + Qt.formatDateTime(new Date(modelData.time), "MMM d HH:mm"); color: pal.alloySecondaryText; font.family: globalState.fontSecondary; elide: Text.ElideRight; textFormat: Text.PlainText }
                            Text { width: parent.width; text: modelData.summary; color: pal.alloyText; font.family: globalState.fontPrimary; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: notifPage.archiveView && notifPage.archiveRows.length === 0
                    text: "No saved notifications"
                    color: pal.alloySecondaryText
                    font.family: globalState.fontSecondary
                }
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: !notifPage.archiveView && notifPage._notifs.length === 0 && !globalState.recActive
                    spacing: 10

                    NotifDinoCanvas { id: notifDinoCanvas }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: tr("nothing_here")
                        font.family: globalState.fontSecondary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Medium; color: pal.muted
                    }
                }
            }
        }
    }
}
