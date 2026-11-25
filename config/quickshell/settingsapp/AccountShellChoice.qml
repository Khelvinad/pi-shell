import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// New account: copy this shell (recommended, the prominent card) or start clean (compact row)
ColumnLayout {
    id: asc
    property bool inject: true
    readonly property var apps: ["Quickshell", "Hyprland", "Cava", "Fastfetch", "Kitty", "MangoHud", "Matugen", "PipeWire", "Yazi", ".bashrc"]
    Layout.fillWidth: true
    spacing: 8

    Rectangle {
        id: ascRec
        Layout.fillWidth: true
        implicitHeight: ascRecCol.implicitHeight + 40
        radius: m3.corner(28)
        color: asc.inject ? m3.primaryContainer : m3.glassy(m3.surfaceContainerHigh, 0.6)
        border.width: 2
        border.color: asc.inject ? m3.primary : m3.alpha(m3.primary, 0.45)
        Behavior on color { M3ColorAnim {} }
        readonly property color ink: asc.inject ? m3.inkPrimaryContainer : m3.inkSurface
        scale: ascRecMa.pressed ? 0.985 : 1
        Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
        MouseArea { id: ascRecMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: asc.inject = true }

        ColumnLayout {
            id: ascRecCol
            x: 20; y: 20; width: parent.width - 40
            spacing: 14
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                Item {
                    Layout.preferredWidth: 56; Layout.preferredHeight: 56
                    Layout.alignment: Qt.AlignTop
                    MShape {
                        anchors.fill: parent; inset: 1
                        from: "Cookie9Sided"; to: "Cookie9Sided"
                        fill: asc.inject ? m3.primary : m3.secondaryContainer
                        rot: asc.inject ? 40 : 0
                        Behavior on rot { M3SpringAnim { token: "spatialDefault" } }
                    }
                    EIcon { anchors.centerIn: parent; name: "auto_awesome"; size: 28; color: asc.inject ? m3.inkPrimary : m3.inkSecondaryContainer }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Rectangle {
                        implicitWidth: ascBadge.implicitWidth + 30; implicitHeight: 24
                        radius: m3.cCtl(12)
                        color: asc.inject ? m3.primary : m3.tertiaryContainer
                        EIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "star"; size: 14; color: ascBadge.color }
                        EText { id: ascBadge; x: 24; anchors.verticalCenter: parent.verticalCenter; role: "labelMedium"; emph: true; text: tr("acc_new_recommended"); color: asc.inject ? m3.inkPrimary : m3.inkTertiaryContainer }
                    }
                    EText { role: "titleLarge"; emph: true; text: tr("acc_new_inject"); color: ascRec.ink; Layout.fillWidth: true; wrapMode: Text.WordWrap }
                    EText { role: "bodyMedium"; text: tr("acc_new_inject_d"); color: ascRec.ink; opacity: 0.85; Layout.fillWidth: true; wrapMode: Text.WordWrap }
                }
                ERadio { checked: asc.inject; Layout.alignment: Qt.AlignTop; onPicked: asc.inject = true }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: asc.apps
                    Rectangle {
                        required property string modelData
                        width: ascChip.implicitWidth + 20; height: 28
                        radius: m3.cCtl(14)
                        color: asc.inject ? m3.alpha(m3.surface, 0.55) : m3.glassy(m3.surfaceContainerHighest, 0.7)
                        EText { id: ascChip; anchors.centerIn: parent; role: "labelLarge"; text: parent.modelData; color: ascRec.ink }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                EIcon { name: "folder_off"; size: 20; color: ascRec.ink; opacity: 0.8; Layout.alignment: Qt.AlignTop }
                EText { role: "bodySmall"; text: tr("acc_new_inject_media"); color: ascRec.ink; opacity: 0.8; Layout.fillWidth: true; wrapMode: Text.WordWrap }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 60
        radius: m3.corner(20)
        color: !asc.inject ? m3.secondaryContainer : "transparent"
        border.width: 1; border.color: m3.outlineVariant
        Behavior on color { M3ColorAnim {} }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: asc.inject = false }
        RowLayout {
            x: 18; width: parent.width - 32
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14
            EIcon { name: "restart_alt"; size: 20; color: m3.inkSurfaceVariant }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                EText { role: "titleSmall"; text: tr("acc_new_clean"); color: m3.inkSurfaceVariant; Layout.fillWidth: true; elide: Text.ElideRight }
                EText { role: "bodySmall"; text: tr("acc_new_clean_d"); color: m3.inkSurfaceVariant; Layout.fillWidth: true; elide: Text.ElideRight }
            }
            ERadio { checked: !asc.inject; onPicked: asc.inject = false }
        }
    }
}
