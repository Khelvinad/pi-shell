import QtQuick
import ".."
import "../ui"

// Profile photo on the left, greeting + name on the right, centred over the session row
Item {
    id: luh
    readonly property real av: 104
    readonly property real gap: 20
    readonly property real textW: Math.min(width - av - gap, Math.max(greet.implicitWidth, nameText.implicitWidth))
    readonly property real textH: greet.implicitHeight + 2 + nameText.implicitHeight
    readonly property real rowX: (width - (av + gap + textW)) / 2

    width: lockPwArea.width
    height: Math.max(av, textH)
    x: lockContent.modulesCX - width / 2
    y: lockContent.modulesCY - lockContent.stackH / 2
    opacity: lockContent.blurDragging || lockNotifPill.expanded ? 0 : 1
    Behavior on opacity { M3NumberAnim { duration: m3.durFast } }

    property int hour: new Date().getHours()
    Timer {
        interval: 60000; repeat: true
        running: globalState.lockScreenActive
        onTriggered: luh.hour = new Date().getHours()
    }

    UserAvatar {
        width: luh.av; height: luh.av
        x: luh.rowX
        y: (luh.height - height) / 2
    }

    Item {
        width: luh.textW
        height: luh.textH
        x: luh.rowX + luh.av + luh.gap
        y: (luh.height - height) / 2
        EText {
            id: greet
            width: Math.min(implicitWidth, parent.width)
            text: tr(luh.hour < 12 ? "greet_morning" : luh.hour < 19 ? "greet_afternoon" : "greet_evening")
            role: "titleLarge"
            color: pal.colorOnSurfVar
            elide: Text.ElideRight
        }
        EText {
            id: nameText
            width: Math.min(implicitWidth, parent.width)
            y: greet.implicitHeight + 2
            text: globalState.userDisplayName
            role: "displaySmall"
            emph: true
            color: pal.colorOnSurface
            elide: Text.ElideRight
        }
    }
}
