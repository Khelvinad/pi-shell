import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Settings > Power: fixed idle rules and a "check now" probe of what would hold the action back
ColumnLayout {
    id: idleCheck
    Layout.fillWidth: true
    spacing: 6
    readonly property var d: globalState.idleDiag

    function detail() {
        if (!d) return "";
        var parts = [];
        if (d.fullscreen.length) parts.push(tr("idle_diag_fs") + ": " + d.fullscreen.join(", "));
        if (d.media.length) parts.push(tr("idle_diag_media") + ": " + d.media.join(", "));
        if (d.inhibitors.length) parts.push(tr("idle_diag_inhib") + ": " + d.inhibitors.join(", "));
        if (d.pacman) parts.push(tr("idle_block_updates"));
        return parts.join("\n");
    }

    Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: tr("idle_always_d")
        font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
        color: pal.mutedDeep
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: !idleCheck.d ? tr("idle_check_d")
                    : idleCheck.d.reason ? tr("idle_check_held") + " " + tr("idle_block_" + idleCheck.d.reason)
                    : tr("idle_check_free")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: idleCheck.d && idleCheck.d.reason ? pal.primary : pal.colorOnSurfVar
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                wrapMode: Text.WordWrap
                text: idleCheck.detail()
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
                color: pal.mutedDeep
            }
        }
        EButton {
            size: "xs"
            variant: "tonal"
            icon: "search"
            text: tr("idle_check")
            fontFamily: globalState.fontSecondary
            onClicked: globalState.idleDiagNonce++
        }
    }
}
