import QtQuick
import "ui"

// Lockscreen-style header (lockscreen/LockUserHeader.qml): shaped photo, greeting + name
Row {
    id: guh
    property string displayName: ""
    property string avatar: ""          // file path, may not exist
    spacing: 20

    property int hour: new Date().getHours()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: guh.hour = new Date().getHours() }
    readonly property string greeting: tr(hour < 12 ? "greet_morning" : hour < 19 ? "greet_afternoon" : "greet_evening")

    UserAvatar {
        width: 104; height: 104
        anchors.verticalCenter: parent.verticalCenter
        path: guh.avatar
        rev: 0
        name: guh.displayName
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        EText {
            text: guh.greeting
            role: "titleLarge"
            color: pal.colorOnSurfVar
        }
        EText {
            text: guh.displayName
            role: "displaySmall"
            emph: true
            color: pal.deskOnSurface
        }
    }
}
