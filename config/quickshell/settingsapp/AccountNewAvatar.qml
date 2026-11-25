import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Photo for the account being created: click or drop an image (staged until the account exists)
Item {
    id: ana
    property string name: ""
    readonly property bool hot: anaHov.hovered || anaDrop.containsDrag
    readonly property bool hasImage: anaAv.hasImage
    Layout.preferredWidth: 112; Layout.preferredHeight: 112
    Layout.alignment: Qt.AlignTop

    UserAvatar {
        id: anaAv
        anchors.centerIn: parent
        width: 104; height: 104
        path: avatarServices.stagedPath
        rev: avatarServices.stagedRev
        name: ana.name
        fill: m3.tertiaryContainer; ink: m3.inkTertiaryContainer
        scale: ana.hot ? 1.04 : 1
        Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
    }
    MShape {
        anchors.fill: anaAv
        from: m3.accentShape; to: m3.accentShape; t: 1; inset: 1
        fill: "#73000000"
        opacity: ana.hot || avatarServices.busy ? 1 : 0
        Behavior on opacity { M3NumberAnim {} }
    }
    EIcon {
        anchors.centerIn: parent
        visible: !avatarServices.busy
        opacity: ana.hot ? 1 : 0
        Behavior on opacity { M3NumberAnim {} }
        name: "add_a_photo"; size: 30; color: "white"
    }
    ELoading { anchors.centerIn: parent; size: 30; visible: avatarServices.busy; running: avatarServices.busy; color: "white" }
    Rectangle {
        visible: ana.hasImage && !avatarServices.busy
        anchors.right: parent.right; anchors.top: parent.top
        width: 30; height: 30; radius: m3.cCtl(15)
        color: m3.surfaceContainerHighest
        border.width: 2; border.color: m3.surfaceContainerLow
        EIcon { anchors.centerIn: parent; name: "close"; size: 16; color: m3.inkSurface }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: avatarServices.clearStaged() }
    }
    HoverHandler { id: anaHov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: avatarServices.stagePick() }
    DropArea {
        id: anaDrop
        anchors.fill: parent
        onEntered: (drag) => { if (!drag.hasUrls) drag.accepted = false; }
        onDropped: (drop) => { if (drop.hasUrls) avatarServices.stageFrom(drop.urls[0]); }
    }
}
