import QtQuick
import QtQuick.Layouts
import Quickshell
import "ui"

// Same geometry as lockscreen/LockSessionRow.qml: power bar (2/3) + user picker slot (1/3)
Item {
    id: gsr
    property int userCount: 1
    property bool menuOpen: false
    signal usersClicked()
    height: 40
    readonly property int gap: 2
    readonly property real innerRadius: m3.cLock(4)

    Rectangle {
        id: powerBar
        width:  (gsr.width - gsr.gap) * 2 / 3
        height: gsr.height
        topLeftRadius:     m3.cLock(height / 2)
        bottomLeftRadius:  m3.cLock(height / 2)
        topRightRadius:    gsr.innerRadius
        bottomRightRadius: gsr.innerRadius
        color: globalState.glassMode ? ga(containerDark(pal.secondaryCont), 0.6) : containerDark(pal.secondaryCont)

        RowLayout {
            anchors.centerIn: parent
            // Never wider than the bar: buttons shrink and their labels marquee
            width: Math.min(implicitWidth, parent.width - 8)
            spacing: 4
            BumpCtl { id: pwrBump; px: 6 }
            Repeater {
                model: [
                    { icon: "bedtime",        label: tr("gr_suspend"), key: "suspend",  cmd: ["systemctl", "suspend"] },
                    { icon: "restart_alt",    label: tr("restart"),    key: "restart",  cmd: ["systemctl", "reboot"] },
                    { icon: "power_settings_new", label: tr("shutdown"), key: "shutdown", cmd: ["systemctl", "poweroff"] },
                ]
                EButton {
                    required property var modelData
                    required property int index
                    size: "xxs"
                    icon: modelData.icon
                    text: modelData.label
                    fontFamily: globalState.fontSecondary
                    variant: modelData.key === "suspend" ? "tonal" : "error"
                    widthOffset: pwrBump.dw(index, 3)
                    Layout.preferredWidth: implicitWidth
                    Layout.maximumWidth: implicitWidth
                    Layout.minimumWidth: height
                    Layout.fillWidth: true
                    onPressedChanged: if (pressed) pwrBump.bump(index)
                    onClicked: Quickshell.execDetached(modelData.cmd)
                }
            }
        }
    }

    Rectangle {
        id: usersChip
        x: powerBar.width + gsr.gap
        width: gsr.width - powerBar.width - gsr.gap
        height: gsr.height
        topLeftRadius:     gsr.innerRadius
        bottomLeftRadius:  gsr.innerRadius
        topRightRadius:    m3.cLock(height / 2)
        bottomRightRadius: m3.cLock(height / 2)
        readonly property bool active: gsr.menuOpen
        color: {
            var c = active ? pal.primary : (chipHov.hovered ? pal.surfaceVar : containerDark(pal.secondaryCont));
            return (globalState.glassMode && !active) ? ga(c, 0.6) : c;
        }
        Behavior on color { M3ColorAnim {} }
        opacity: gsr.userCount > 1 ? 1 : 0.55
        Row {
            anchors.centerIn: parent
            spacing: 6
            EIcon {
                name: "group"; size: 18; filled: usersChip.active
                color: usersChip.active ? pal.colorOnPrimary : pal.colorOnSurfVar
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: tr("gr_users")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: usersChip.active ? pal.colorOnPrimary : pal.colorOnSurfVar
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        HoverHandler { id: chipHov; cursorShape: gsr.userCount > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor }
        TapHandler { enabled: gsr.userCount > 1; onTapped: gsr.usersClicked() }
    }
}
