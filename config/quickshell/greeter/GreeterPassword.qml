import QtQuick
import QtQuick.Shapes
import QtQuick.Layouts
import "ui"
import "ui/SvgPaths.js" as SvgPaths

// Password pill + submit segment in the lockscreen look, with a hidden TextInput so paste / IME work
Item {
    id: gpw
    property alias input: pwInput
    property bool checking: false
    property bool failed: false
    property string status: ""          // overrides the label (e.g. "Starting session…")
    property bool capsLock: false
    signal submitted(string password)
    signal typed()

    implicitHeight: pwBarOuter.implicitHeight
    property real shakeOffset: 0
    readonly property bool typing: pwInput.text.length > 0
    readonly property real gap: 2
    readonly property real innerRadius: m3.cLock(4)
    readonly property real goW: (width - 4) / 5

    function clear() { pwInput.text = ""; shapeModel.clear(); }
    function shake() { shakeSeq.restart(); }
    function submit() {
        if (checking || pwInput.text.length === 0) return;
        gpw.submitted(pwInput.text);
    }

    ListModel { id: shapeModel }

    TextInput {
        id: pwInput
        width: 1; height: 1; opacity: 0
        echoMode: TextInput.Password
        focus: true
        readOnly: gpw.checking
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText | Qt.ImhNoAutoUppercase
        property int _len: 0
        onTextChanged: {
            var n = text.length;
            if (n === 0) shapeModel.clear();
            while (shapeModel.count > n) shapeModel.remove(shapeModel.count - 1);
            while (shapeModel.count < n) shapeModel.append({ shapeIdx: Math.floor(Math.random() * 1000) });
            if (n > _len) gpw.typed();
            _len = n;
        }
        Keys.onReturnPressed: gpw.submit()
        Keys.onEnterPressed: gpw.submit()
        Keys.onEscapePressed: gpw.clear()
    }

    SequentialAnimation {
        id: shakeSeq
        PropertyAnimation { target: gpw; property: "shakeOffset"; to: -14; duration: 60 }
        PropertyAnimation { target: gpw; property: "shakeOffset"; to:  14; duration: 60 }
        PropertyAnimation { target: gpw; property: "shakeOffset"; to: -10; duration: 50 }
        PropertyAnimation { target: gpw; property: "shakeOffset"; to:  10; duration: 50 }
        PropertyAnimation { target: gpw; property: "shakeOffset"; to:  -6; duration: 40 }
        PropertyAnimation { target: gpw; property: "shakeOffset"; to:   6; duration: 40 }
        PropertyAnimation { target: gpw; property: "shakeOffset"; to:   0; duration: 30 }
    }

    Rectangle {
        id: pwBarOuter
        anchors.bottom: parent.bottom
        x: gpw.shakeOffset
        width: Math.max(0, gpw.width - gpw.goW - gpw.gap)
        clip: true
        implicitHeight: pwBarCol.implicitHeight + 20
        topLeftRadius:     m3.cLock(Math.min(12, height / 2))
        bottomLeftRadius:  m3.cLock(Math.min(12, height / 2))
        topRightRadius:    gpw.innerRadius
        bottomRightRadius: gpw.innerRadius
        color: {
            var c = gpw.failed ? pal.errorCont : pal.surface;
            return globalState.glassMode ? ga(c, 0.87) : c;
        }
        border.color: gpw.checking ? pal.primary : gpw.failed ? pal.error : pal.muted
        border.width: (gpw.checking || gpw.failed) ? 1.5 : 1
        Behavior on color        { M3ColorAnim {} }
        Behavior on border.color { M3ColorAnim {} }

        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: pwInput.forceActiveFocus() }

        ColumnLayout {
            id: pwBarCol
            anchors.fill: parent; anchors.margins: 10; spacing: 6

            RowLayout {
                Layout.fillWidth: true; spacing: 6
                EIcon {
                    name: gpw.capsLock && !gpw.failed ? "keyboard_capslock" : "lock"
                    size: 13
                    color: gpw.failed ? pal.error : gpw.capsLock ? pal.tertiary : pal.muted
                    Behavior on color { M3ColorAnim {} }
                }
                Text {
                    text: gpw.status !== "" ? gpw.status
                        : gpw.failed   ? tr("gr_incorrect")
                        : gpw.checking ? tr("gr_verifying")
                        : gpw.capsLock ? tr("gr_caps")
                        : tr("gr_password")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale); font.weight: Font.Medium
                    color: gpw.failed ? pal.error : gpw.capsLock ? pal.tertiary : pal.muted
                    Behavior on color { M3ColorAnim {} }
                }
                Item { Layout.fillWidth: true }
                ELoading { size: 16; visible: gpw.checking; running: gpw.checking; color: pal.primary }
            }

            Item {
                id: pwShapesArea
                Layout.fillWidth: true
                height: 30
                clip: true
                // same shape alphabet as the lockscreen
                readonly property var shapeDefs: [
                    { rot: 0,  scaleAmt: 1.0,  path: "M50,5 A45,45 0 1,0 50,95 A45,45 0 1,0 50,5 Z" },
                    { rot: 0,  scaleAmt: 1.0,  path: "M32,10 L68,10 Q90,10 90,32 L90,68 Q90,90 68,90 L32,90 Q10,90 10,68 L10,32 Q10,10 32,10 Z" },
                    { rot: 0,  scaleAmt: 1.0,  path: SvgPaths.arch },
                    { rot: 0,  scaleAmt: 1.0,  path: "M15,73 L15,25 Q15,15 24.97,15.71 A70,70 0 0,1 84.29,75.04 Q85,85 75,85 L27,85 Q15,85 15,73 Z" },
                    { rot: 45, scaleAmt: 1.0,  path: "M35,15 L65,15 A35,35 0 0,1 65,85 L35,85 A35,35 0 0,1 35,15 Z" },
                    { rot: 0,  scaleAmt: 1.18, path: "M59.15,25.84 L82.42,66.16 Q91.57,82.00 73.28,82.00 L26.72,82.00 Q8.43,82.00 17.58,66.16 L40.85,25.84 Q50.00,10.00 59.15,25.84 Z" },
                    { rot: 0,  scaleAmt: 1.18, path: "M62.88,16.88 L83.12,37.12 Q96.00,50.00 83.12,62.88 L62.88,83.12 Q50.00,96.00 37.12,83.12 L16.88,62.88 Q4.00,50.00 16.88,37.12 L37.12,16.88 Q50.00,4.00 62.88,16.88 Z" },
                    { rot: 0,  scaleAmt: 1.0,  path: SvgPaths.pentagon },
                    { rot: 90, scaleAmt: 1.3,  path: "M55.60,9.60 L72.40,20.40 Q78.00,24.00 78.00,34.40 L78.00,65.60 Q78.00,76.00 72.40,79.60 L55.60,90.40 Q50.00,94.00 44.40,90.40 L27.60,79.60 Q22.00,76.00 22.00,65.60 L22.00,34.40 Q22.00,24.00 27.60,20.40 L44.40,9.60 Q50.00,6.00 55.60,9.60 Z" },
                    { rot: 0,  scaleAmt: 1.2,  path: SvgPaths.flower },
                    { rot: 0,  scaleAmt: 1.0,  path: "M55.73,12.07 L63.36,22.84 Q69.09,30.91 77.16,36.64 L87.93,44.27 Q96.00,50.00 87.93,55.73 L77.16,63.36 Q69.09,69.09 63.36,77.16 L55.73,87.93 Q50.00,96.00 44.27,87.93 L36.64,77.16 Q30.91,69.09 22.84,63.36 L12.07,55.73 Q4.00,50.00 12.07,44.27 L22.84,36.64 Q30.91,30.91 36.64,22.84 L44.27,12.07 Q50.00,4.00 55.73,12.07 Z" },
                    { rot: 0,  scaleAmt: 1.18, path: "M59.15,25.84 L82.42,66.16 Q91.57,82.00 73.28,82.00 Q50,74 26.72,82.00 Q8.43,82.00 17.58,66.16 L40.85,25.84 Q50.00,10.00 59.15,25.84 Z" }
                ]

                Text {
                    anchors.centerIn: parent
                    visible: !gpw.typing
                    text: tr("gr_type_pw")
                    font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale)
                    color: pal.colorOnSurfVar
                }

                Row {
                    x: Math.min((parent.width - width) / 2, parent.width - width)
                    y: (parent.height - height) / 2
                    spacing: 2
                    visible: gpw.typing
                    Behavior on x { M3SpringAnim { token: "spatialFast" } }
                    Repeater {
                        id: shapesRep
                        model: shapeModel
                        property color _primary: pal.primary
                        Item {
                            id: slot
                            required property int index
                            required property int shapeIdx
                            width: 22; height: 22
                            readonly property bool isActive: index === shapeModel.count - 1
                            readonly property var shapeDef: pwShapesArea.shapeDefs[shapeIdx % pwShapesArea.shapeDefs.length]
                            readonly property real targetScale: ((isActive ? 30 : 21) / 100) * shapeDef.scaleAmt
                            property real appearScale: 0
                            NumberAnimation {
                                id: appearAnim; target: slot; property: "appearScale"; from: 0; to: 1; duration: 260
                                easing.type: Easing.BezierSpline; easing.bezierCurve: m3.springCurveFast
                            }
                            Component.onCompleted: appearAnim.start()
                            Shape {
                                anchors.centerIn: parent
                                width: 100; height: 100
                                rotation: slot.shapeDef.rot
                                scale: slot.targetScale * slot.appearScale
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    strokeWidth: -1; strokeColor: "transparent"
                                    fillColor: shapesRep._primary
                                    PathSvg { path: slot.shapeDef.path }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "⌫ Backspace   ↵ Enter"
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(9 * globalState.fontScale); color: pal.mutedDeep
                opacity: gpw.typing ? 1.0 : 0.0
                Behavior on opacity { M3NumberAnim {} }
            }
        }
    }

    // Connected trailing segment: tonal while empty, primary once there's something to submit
    Rectangle {
        id: goBtn
        anchors.bottom: parent.bottom
        x: pwBarOuter.x + pwBarOuter.width + gpw.gap
        width: gpw.goW
        height: pwBarOuter.height
        topLeftRadius:     goHov.hovered ? m3.cLock(height / 2) : gpw.innerRadius
        bottomLeftRadius:  goHov.hovered ? m3.cLock(height / 2) : gpw.innerRadius
        topRightRadius:    m3.cLock(height / 2)
        bottomRightRadius: m3.cLock(height / 2)
        Behavior on topLeftRadius    { M3SpringAnim { token: "spatialFast" } }
        Behavior on bottomLeftRadius { M3SpringAnim { token: "spatialFast" } }
        readonly property bool armed: gpw.typing && !gpw.checking
        color: {
            var c = armed ? pal.primary : (goHov.hovered ? pal.surfaceVar : containerDark(pal.secondaryCont));
            return (globalState.glassMode && !armed) ? ga(c, 0.6) : c;
        }
        Behavior on color { M3ColorAnim {} }
        FadeIcon {
            anchors.centerIn: parent
            text: "arrow_forward"
            font.family: m3.symbols; font.pixelSize: 24
            color: goBtn.armed ? pal.colorOnPrimary : pal.colorOnSurfVar
            scale: goHov.hovered ? 1.12 : 1
            Behavior on scale { M3SpringAnim { token: "spatialFast"; epsilon: 0.002 } }
        }
        HoverHandler { id: goHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: { gpw.submit(); pwInput.forceActiveFocus(); } }
    }
}
