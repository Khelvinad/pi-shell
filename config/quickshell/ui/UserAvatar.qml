import QtQuick
import QtQuick.Effects

// Profile photo clipped to the accent shape; initial-letter fallback when there is no photo
Item {
    id: uav
    property string path: globalState.userAvatarPath
    property int rev: globalState.userAvatarRev
    property string name: globalState.userDisplayName
    property string shape: m3.accentShape
    property color fill: pal.primaryCont
    property color ink: pal.colorOnPrimaryCont
    readonly property bool hasImage: uavImg.status === Image.Ready
    implicitWidth: 96; implicitHeight: 96

    // Also the photo's mask: kept visible so the Canvas repaints on resize (a hidden one goes stale)
    MShape {
        id: uavMask
        anchors.fill: parent
        from: uav.shape; to: uav.shape; t: 1; inset: 1
        fill: uav.fill
        layer.enabled: true
    }
    Text {
        anchors.centerIn: parent
        visible: !uav.hasImage
        text: uav.name !== "" ? uav.name.charAt(0).toUpperCase() : "?"
        font.family: globalState.fontPrimary; font.pixelSize: Math.round(uav.height * 0.42); font.weight: Font.DemiBold
        color: uav.ink
    }
    Image {
        id: uavImg
        anchors.fill: parent
        source: uav.path !== "" ? "file://" + uav.path + "?rev=" + uav.rev : ""
        sourceSize: Qt.size(320, 320)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        visible: uav.hasImage
        source: uavImg
        maskEnabled: true
        maskSource: uavMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
