import QtQuick
import "../ui"

// Big shield in the accent shape; wavy ring while polkit checks, red tint after a wrong password
Item {
    id: pkb
    property bool busy: false
    property bool error: false
    property string appIcon: ""
    implicitWidth: 124; implicitHeight: 124

    EWavyCircular {
        anchors.fill: parent
        visible: pkb.busy
        indeterminate: true
        thickness: 6
        active: pal.primary
        track: m3.alpha(pal.primary, 0.15)
    }
    Spring { id: pkbSpin; target: pkb.busy ? 360 : 0; token: "spatialDefault"; eps: 0.05 }
    MShape {
        anchors.centerIn: parent
        width: 96; height: 96
        inset: 1.0
        from: m3.accentShape; to: m3.accentShape; t: 1
        rotation: pkbSpin.value
        fill: pkb.error ? pal.errorCont : pal.primaryCont
        Behavior on fill { M3ColorAnim {} }
    }
    EIcon {
        anchors.centerIn: parent
        name: pkb.error ? "gpp_bad" : "shield_lock"
        size: 48; filled: true
        color: pkb.error ? pal.colorOnErrorCont : pal.colorOnPrimaryCont
    }
    // Icon of the app that asked, when it has one
    Rectangle {
        visible: pkbImg.status === Image.Ready
        width: 40; height: 40; radius: 20
        x: parent.width - width - 6; y: parent.height - height - 6
        color: pal.surfaceHigh
        border.width: 3; border.color: pal.surfacePop
        Image {
            id: pkbImg
            anchors.centerIn: parent
            width: 24; height: 24
            source: pkb.appIcon
            sourceSize: Qt.size(48, 48)
            asynchronous: true
        }
    }
}
