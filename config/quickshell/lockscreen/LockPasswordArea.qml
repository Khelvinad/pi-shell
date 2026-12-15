import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../ui/PwShapes.js" as PwShapes

Item {
    id: lockPwArea
    property alias lockEditBtn: lockEditBtn
    property alias pwBarOuter: pwBarOuter
    property alias pwShapesArea: pwShapesArea
    property alias shakeSeq: shakeSeq
    x: lockContent.modulesCX - width / 2
    opacity: lockContent.blurDragging ? 0 : 1
    Behavior on opacity { M3NumberAnim { duration: m3.durFast } }
    y: lockSessionRow.y + lockSessionRow.height + lockContent.modGap
    implicitWidth:  Math.max(320, Math.min(560, lockContent.width * 0.42))
    implicitHeight: pwBarOuter.implicitHeight

    property real shakeOffset: 0

    readonly property bool absorbByEdit: lockContent.editMode
    readonly property bool absorbByPw:   !absorbByEdit && lockContent.typing
    property real gap:         (absorbByPw || absorbByEdit) ? 0 : 2
    property real innerRadius: m3.cLock((absorbByPw || absorbByEdit) ? pwBarOuter.height / 2 : 4)
    property real editW:       absorbByPw ? 0 : absorbByEdit ? implicitWidth : (implicitWidth - 4) / 5
    Behavior on gap         { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }
    Behavior on innerRadius { M3SpringAnim { token: "spatialDefault" } }
    Behavior on editW       { NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate } }

    Rectangle {
        id: lockEditBtn
        anchors.bottom: parent.bottom
        x: pwBarOuter.x + pwBarOuter.width + lockPwArea.gap
        width: lockPwArea.editW
        height: pwBarOuter.height
        topLeftRadius:     lockPwArea.innerRadius
        bottomLeftRadius:  lockPwArea.innerRadius
        topRightRadius:    m3.cLock(height / 2)
        bottomRightRadius: m3.cLock(height / 2)
        clip: true
        opacity: lockPwArea.absorbByPw || lockContent.editorDragging ? 0 : 1
        visible: width > 0.5
        Behavior on opacity { M3NumberAnim {} }
        color: {
            var c = lockContent.editMode ? lockEdColors.cPrimary
            : (lockEditBtnHov.hovered ? pal.surfaceVar : containerDark(pal.secondaryCont));
            return (globalState.glassMode && !lockContent.editMode) ? ga(c, 0.6) : c;
        }
        Behavior on color { M3ColorAnim {} }
        FadeIcon {
            anchors.centerIn: parent
            text: lockContent.editMode ? "\ue5ca" : "\ue3c9"
            font.family: "Material Symbols Rounded"; font.pixelSize: 22
            color: lockContent.editMode ? lockEdColors.cOnPrimary : lockEdColors.cOnSurfVar
            scale: lockEditBtnHov.hovered ? 1.12 : 1
            Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
        }
        HoverHandler { id: lockEditBtnHov }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            enabled: !lockPwArea.absorbByPw
            onClicked: {
                lockContent.editMode = !lockContent.editMode;
                lockNotifPill.expanded = false;
                lockClockStylePopup.shown = false;
                hiddenInput.forceActiveFocus();
            }
        }
    }

    SequentialAnimation {
        id: shakeSeq
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to: -14; duration: 60 }
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to:  14; duration: 60 }
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to: -10; duration: 50 }
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to:  10; duration: 50 }
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to:  -6; duration: 40 }
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to:   6; duration: 40 }
        PropertyAnimation { target: lockPwArea; property: "shakeOffset"; to:   0; duration: 30 }
    }

    Rectangle {
        id: pwBarOuter
        anchors.bottom: parent.bottom
        x: lockPwArea.shakeOffset
        width: Math.max(0, lockPwArea.implicitWidth - lockPwArea.editW - lockPwArea.gap)
        clip: true
        visible: width > 0.5
        opacity: lockPwArea.absorbByEdit ? 0 : 1
        Behavior on opacity { M3NumberAnim {} }
        implicitHeight: pwBarCol.implicitHeight + 20
        topLeftRadius:     m3.cLock(Math.min(12, height / 2))
        bottomLeftRadius:  m3.cLock(Math.min(12, height / 2))
        topRightRadius:    lockPwArea.innerRadius
        bottomRightRadius: lockPwArea.innerRadius
        color: {
            var c = lockState.failed ? pal.errorCont : pal.alloySurface;
            return globalState.alloyGlassEnabled ? ga(c, Math.max(0.87, globalState.alloyGlassOpacity)) : c;
        }
        border.color: lockState.checking ? pal.primary
        : lockState.failed   ? pal.error
        :                      ga(pal.alloyOutline, globalState.alloyOutlineStrength)
        border.width: (lockState.checking || lockState.failed) ? 1.5 : 1
        Behavior on color        { M3ColorAnim {} }
        Behavior on border.color { M3ColorAnim {} }

        ColumnLayout {
            id: pwBarCol
            anchors.fill: parent; anchors.margins: 10; spacing: 6

            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Text {
                    text: "\ue899"; font.family: "Material Symbols Rounded"; font.pixelSize: 13
                    color: lockState.failed ? pal.error : pal.muted
                    Behavior on color { M3ColorAnim {} }
                }
                Text {
                    text: lockState.failed   ? "Incorrect password" :
                    lockState.checking ? "Verifying\u2026"    : "Password"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
                    color: lockState.failed ? pal.error : pal.muted
                    Behavior on color { M3ColorAnim {} }
                }
                Item { Layout.fillWidth: true }
                ELoading {
                    size: 16
                    visible: lockState.checking
                    running: lockState.checking
                    color: pal.primary
                }
            }

            Item {
                id: pwShapesArea
                Layout.fillWidth: true
                height: 30
                clip: true

                readonly property var shapeDefs: PwShapes.defs

                function shapeForIndex(idx) {
                    var n = shapeDefs.length;
                    return shapeDefs[((idx % n) + n) % n];
                }

                Text {
                    anchors.centerIn: parent
                    visible: lockState.passwordChars.length === 0
                    text: "Type your password\u2026"
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
                    color: pal.colorOnSurfVar
                }

                Row {
                    id: pwShapesRow
                    x: Math.min((parent.width - width) / 2, parent.width - width)
                    y: (parent.height - height) / 2
                    spacing: 2
                    visible: lockState.passwordChars.length > 0

                    Behavior on x {
                        M3SpringAnim { token: "spatialFast" }
                    }

                    Repeater {
                        id: pwShapesRepeater
                        model: pwShapeModel

                        property color _primary: pal.primary

                        Item {
                            id: pwSlot
                            width: 22; height: 22

                            readonly property bool isActive: index === lockState.passwordChars.length - 1
                            readonly property var  shapeDef: pwShapesArea.shapeDefs[((shapeIdx % pwShapesArea.shapeDefs.length) + pwShapesArea.shapeDefs.length) % pwShapesArea.shapeDefs.length]

                            readonly property real shapeSize: isActive ? 30 : 21
                            readonly property real targetScale: (shapeSize / 100) * shapeDef.scaleAmt

                            property real appearScale: 0
                            NumberAnimation {
                                id: appearAnim
                                target: pwSlot
                                property: "appearScale"
                                from: 0; to: 1
                                duration: 260
                                easing.type: Easing.BezierSpline; easing.bezierCurve: m3.springCurveFast

                            }
                            Component.onCompleted: appearAnim.start()

                            Shape {
                                id: pwShape
                                anchors.centerIn: parent
                                width: 100; height: 100
                                rotation: pwSlot.shapeDef.rot
                                scale: pwSlot.targetScale * pwSlot.appearScale
                                antialiasing: true
                                layer.enabled: true
                                layer.samples: 4
                                layer.smooth: true

                                ShapePath {
                                    strokeWidth: -1
                                    strokeColor: "transparent"
                                    fillColor: pwShapesRepeater._primary
                                    joinStyle: ShapePath.RoundJoin
                                    capStyle: ShapePath.RoundCap
                                    PathSvg { path: pwSlot.shapeDef.path }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "\u232b Backspace   \u21b5 Enter"
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale); color: pal.mutedDeep
                opacity: lockState.passwordChars.length > 0 ? 1.0 : 0.0
                Behavior on opacity { M3NumberAnim {} }
            }
        }
    }
}
