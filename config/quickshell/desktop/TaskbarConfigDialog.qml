import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import ".."
import "../ui"

// Taskbar settings dock (edit mode): pinned apps, reorder, remove, reset, add apps
Rectangle {
    id: tcd
    readonly property bool open: globalState.taskbarConfigOpen && globalState.desktopEditMode
    property string query: ""
    readonly property real dockW: 400
    width: dockW
    x: parent.width - editBarEdges.sRight - 12 - width + (open ? 0 : width + 24)
    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    y: editBarEdges.sTop + 12
    height: parent.height - editBarEdges.sTop - editBarEdges.sBottom - 24
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 160 } }
    visible: opacity > 0.01
    z: 40
    radius: m3.cWidget(24)
    color: desktopEditorMainMenu.color
    border.width: 1
    border.color: ga(desktopEditorMainMenu.cOn, 0.35)
    onOpenChanged: if (open) { query = ""; searchField.text = ""; searchField.forceActiveFocus(); }
    MouseArea { anchors.fill: parent }

    readonly property var results: {
        var q = query.toLowerCase(), out = [], seen = {};
        if (q === "") return out;
        globalState.internalApps.concat(globalState.appList).forEach(function (a) {
            var key = taskbarPinKeyForApp(a);
            if (!key || seen[key] || a.name.toLowerCase().indexOf(q) === -1) return;
            seen[key] = true;
            out.push({ key: key, name: a.name });
        });
        return out.slice(0, 40);
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                color: desktopEditorMainMenu.cOn
                Text { anchors.centerIn: parent; text: ""; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: desktopEditorMainMenu.cOnTxt }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text { text: tr("taskbar_settings"); font.family: globalState.fontPrimary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Bold; color: desktopEditorMainMenu.cText }
                Text { text: tr("taskbar_pinned_apps"); font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); color: desktopEditorMainMenu.cOn }
            }
            PressIconButton {
                size: 34; cornerRadius: m3.cCtl(17); icon: ""; iconSize: 19
                iconColor: desktopEditorMainMenu.cSub; idleColor: "transparent"; hoverColor: ga(desktopEditorMainMenu.cOn, 0.18)
                onClicked: globalState.taskbarConfigOpen = false
            }
        }

        Text {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: tr("taskbar_settings_hint")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: desktopEditorMainMenu.cMuted
        }

        // hover effect: classic zoom, or a wave that lifts the icon under the pointer and its neighbours
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: fxCol.implicitHeight + 24
            radius: m3.corner(16)
            color: desktopEditorMainMenu.cSection
            ColumnLayout {
                id: fxCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: 12
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text { text: "\ue176"; font.family: "Material Symbols Rounded"; font.pixelSize: 20; color: desktopEditorMainMenu.cOn }
                    Text { Layout.fillWidth: true; text: tr("taskbar_hover_fx"); elide: Text.ElideRight; Marquee {} font.family: globalState.fontPrimary; font.pixelSize: Math.round(13 * globalState.fontScale); font.weight: Font.DemiBold; color: desktopEditorMainMenu.cText }
                }
                SegmentedPill {
                    Layout.fillWidth: true
                    fontSize: Math.round(11 * globalState.fontScale)
                    options: [{ value: "zoom", label: tr("taskbar_fx_zoom") }, { value: "wave", label: tr("taskbar_fx_wave") }]
                    current: globalState.taskbarHoverFx
                    onPicked: (v) => { globalState.taskbarHoverFx = v; savePrefs(); }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    readonly property bool live: globalState.taskbarHoverFx === "wave"
                    enabled: live
                    opacity: live ? 1 : 0.4
                    Behavior on opacity { M3NumberAnim { duration: m3.durFast } }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { Layout.fillWidth: true; text: tr("taskbar_wave_lift"); elide: Text.ElideRight; Marquee {} font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium; color: desktopEditorMainMenu.cSub }
                        Text { text: Math.round((globalState.taskbarWaveLift - 4) / 24 * 100) + " %"; font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium; color: desktopEditorMainMenu.cText }
                    }
                    ESlider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        height: 22
                        value: (globalState.taskbarWaveLift - 4) / 24
                        trackH: 14
                        handleHOverride: 20
                        activeColor: desktopEditorMainMenu.cOn
                        inactiveColor: desktopEditorMainMenu.cOff
                        showBubble: false
                        function setF(f, save) { globalState.taskbarWaveLift = Math.round(4 + Math.max(0, Math.min(1, f)) * 24); if (save) savePrefs(); }
                        onPressedAt: (v) => setF(v, false)
                        onDragged: (v) => { if (pressed) setF(v, false); }
                        onReleasedAt: (v) => setF(v, true)
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        Text { Layout.fillWidth: true; text: tr("taskbar_wave_reach"); elide: Text.ElideRight; Marquee {} font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium; color: desktopEditorMainMenu.cSub }
                        Text { text: "± " + globalState.taskbarWaveReach; font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium; color: desktopEditorMainMenu.cText }
                    }
                    ESlider {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        height: 22
                        value: (globalState.taskbarWaveReach - 1) / 3
                        trackH: 14
                        handleHOverride: 20
                        activeColor: desktopEditorMainMenu.cOn
                        inactiveColor: desktopEditorMainMenu.cOff
                        steps: 3
                        showBubble: false
                        function setF(f, save) { globalState.taskbarWaveReach = 1 + Math.round(Math.max(0, Math.min(1, f)) * 3); if (save) savePrefs(); }
                        onPressedAt: (v) => setF(v, false)
                        onDragged: (v) => { if (pressed) setF(v, false); }
                        onReleasedAt: (v) => setF(v, true)
                    }
                }
            }
        }

        ListView {
            RoundClip { target: pinList }
            id: pinList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 260)
            clip: true
            spacing: 4
            model: globalState.pinnedApps
            boundsBehavior: Flickable.StopAtBounds
            delegate: TaskbarPinRow { width: pinList.width; appKey: modelData; index: model.index; count: pinList.count }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                visible: globalState.pinnedApps.length === 0
                text: tr("taskbar_no_pins")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale)
                color: desktopEditorMainMenu.cMuted
            }
            Item { Layout.fillWidth: true; visible: globalState.pinnedApps.length > 0 }
            BarDialogButton {
                icon: ""; label: tr("taskbar_reset_pins")
                tint: desktopEditorMainMenu.cOn
                onClicked: taskbarResetPins()
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: ga(desktopEditorMainMenu.cSub, 0.2) }

        TextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: tr("taskbar_search_apps")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
            color: desktopEditorMainMenu.cText
            placeholderTextColor: desktopEditorMainMenu.cMuted
            background: Rectangle { radius: m3.corner(14); color: desktopEditorMainMenu.cOff; border.width: searchField.activeFocus ? 2 : 0; border.color: desktopEditorMainMenu.cOn }
            onTextChanged: tcd.query = text
            Keys.onEscapePressed: { if (text !== "") text = ""; else globalState.taskbarConfigOpen = false; }
        }

        ListView {
            RoundClip { target: resList }
            id: resList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: tcd.results
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                width: resList.width; height: 40
                radius: m3.corner(12)
                readonly property bool pinned: taskbarIsPinned(modelData.key)
                color: resMa.containsMouse ? desktopEditorMainMenu.cSectionHov : desktopEditorMainMenu.cOff
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8; anchors.rightMargin: 10
                    spacing: 10
                    TaskbarAppIcon { appKey: modelData.key; Layout.preferredWidth: 26; Layout.preferredHeight: 26 }
                    Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideRight; Marquee {} font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); color: desktopEditorMainMenu.cText }
                    Text { text: parent.parent.pinned ? "" : ""; font.family: "Material Symbols Rounded"; font.pixelSize: 18; color: desktopEditorMainMenu.cOn }
                }
                MouseArea { id: resMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: taskbarTogglePin(modelData.key) }
            }
        }
    }
}
