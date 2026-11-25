import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Steps of a running account creation (from account_create.sh STEP lines), then the result
ColumnLayout {
    id: acp
    property bool inject: true
    property string name: ""
    signal finished()
    readonly property var res: accountServices.createResult
    readonly property bool ok: !accountServices.createBusy && !!res && res.ok
    // [label key, script steps it covers]
    readonly property var steps: [["acc_step_auth", [""]], ["acc_step_user", ["user", "password"]],
        ["acc_step_folders", ["folders", "avatar"]]].concat(inject
        ? [["acc_step_shell", ["shell", "paths"]], ["acc_step_links", ["links", "theme"]]] : [])
    readonly property int current: {
        if (ok) return steps.length;
        for (var i = 0; i < steps.length; i++) if (steps[i][1].indexOf(accountServices.createStep) >= 0) return i;
        return 0;
    }
    Layout.fillWidth: true
    spacing: 10

    Repeater {
        model: acp.steps
        RowLayout {
            required property var modelData
            required property int index
            readonly property bool doneStep: index < acp.current
            readonly property bool active: index === acp.current
            Layout.fillWidth: true
            spacing: 14
            Item {
                Layout.preferredWidth: 32; Layout.preferredHeight: 32
                MShape { anchors.fill: parent; inset: 1; from: "Cookie9Sided"; to: "Cookie9Sided"; fill: parent.parent.doneStep ? m3.primary : m3.surfaceContainerHighest; visible: !parent.parent.active }
                EIcon { anchors.centerIn: parent; visible: parent.parent.doneStep; name: "check"; size: 18; color: m3.inkPrimary }
                ELoading { anchors.centerIn: parent; size: 32; visible: parent.parent.active; running: visible }
            }
            EText {
                Layout.fillWidth: true
                role: parent.active ? "titleMedium" : "bodyLarge"; emph: parent.active
                color: parent.doneStep || parent.active ? m3.inkSurface : m3.inkSurfaceVariant
                text: tr(parent.modelData[0])
                elide: Text.ElideRight
            }
        }
    }

    ColumnLayout {
        visible: acp.ok
        Layout.fillWidth: true; Layout.topMargin: 6
        spacing: 8
        EText {
            Layout.fillWidth: true; role: "titleMedium"; emph: true; color: m3.primary; wrapMode: Text.WordWrap
            text: tr(acp.inject ? "acc_new_done_inject" : "acc_new_done").arg("@" + (acp.res ? acp.res.name : acp.name))
        }
        EText {
            visible: !!acp.res && acp.res.warnings.length > 0
            Layout.fillWidth: true; role: "bodySmall"; color: m3.inkSurfaceVariant; wrapMode: Text.WordWrap
            text: tr("acc_new_warnings") + " " + (acp.res ? acp.res.warnings.join(", ") : "")
        }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            EButton { size: "s"; icon: "check"; text: tr("acc_new_finish"); onClicked: acp.finished() }
        }
    }
}
