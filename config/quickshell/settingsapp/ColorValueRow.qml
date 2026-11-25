import QtQuick
import QtQuick.Layouts
import Quickshell
import "../ui"

// Label + value (optionally editable) + copy button
Rectangle {
    id: cvr
    property string label: ""
    property string value: ""
    property bool editable: false
    property bool copied: false
    signal submitted(string text)
    Layout.fillWidth: true
    implicitHeight: 52
    radius: m3.corner(26)
    color: m3.glassy(m3.surfaceContainerHighest, 0.6)
    border.width: field.activeFocus ? 2 : 0
    border.color: m3.primary

    Timer { id: copiedTimer; interval: 1200; onTriggered: cvr.copied = false }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18; anchors.rightMargin: 6
        spacing: 12
        EText { text: cvr.label; role: "labelLarge"; color: m3.inkSurfaceVariant; Layout.preferredWidth: 38 }
        TextInput {
            id: field
            Layout.fillWidth: true
            text: cvr.value
            readOnly: !cvr.editable
            color: m3.inkSurface; font.family: m3.fontBody; font.pixelSize: Math.round(16 * m3.fs); font.weight: Font.Medium
            selectByMouse: true; clip: true
            selectionColor: m3.primary; selectedTextColor: m3.inkPrimary
            onEditingFinished: { cvr.submitted(text); text = Qt.binding(function () { return cvr.value; }); }
        }
        EText { visible: cvr.copied; text: tr("cp_copied"); role: "labelMedium"; color: m3.primary }
        EIconButton {
            icon: cvr.copied ? "check" : "content_copy"
            onClicked: { Quickshell.execDetached(["wl-copy", cvr.value]); cvr.copied = true; copiedTimer.restart(); }
        }
    }
}
