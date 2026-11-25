import QtQuick
import QtQuick.Window
import ".."
import "../ui"

Item {
    id: plxContent
    property alias plxImgA: plxImgA
    property alias plxImgB: plxImgB
    property alias plxSnap: plxSnap
    width:  parallaxLayer.scrW * parallaxLayer.zoom
    height: parallaxLayer.scrH * parallaxLayer.zoom
    x: (parallaxLayer.width  - width)  / 2 + parallaxLayer.offX
    y: (parallaxLayer.height - height) / 2 + parallaxLayer.offY
    Behavior on width  { M3SpringAnim { token: "spatialDefault" } }
    Behavior on height { M3SpringAnim { token: "spatialDefault" } }

    property Image front: plxImgA
    property Image back:  plxImgB
    property string shownSrc: ""
    readonly property bool settledShown: shownSrc !== "" && !back.want && !plxFade.running

    function load(path) {
        var src = path === "" ? "" : "file://" + path;
        if (shownSrc === src && src !== "") return;
        shownSrc = src;
        snapFrames = 0;
        back.want = true;
        back.opacity = 0;
        back.source = src;
        if (back.status === Image.Ready) imageReady(back);
    }
    function imageReady(img) {
        if (img !== back || !img.want) return;
        img.want = false;
        img.z = 1; front.z = 0;
        plxFade.target = img;
        plxFade.restart();
        var old = front;
        front = back; back = old;
        plxClearTimer.restart();
    }

    Image {
        id: plxImgA
        property bool want: false
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false; smooth: true; mipmap: false
        sourceSize.width:  Math.round(parallaxLayer.scrW * Math.max(1, parallaxLayer.zoom))
        sourceSize.height: Math.round(parallaxLayer.scrH * Math.max(1, parallaxLayer.zoom))
        onStatusChanged: if (status === Image.Ready) plxContent.imageReady(plxImgA)
    }
    Image {
        id: plxImgB
        property bool want: false
        anchors.fill: parent
        opacity: 0
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: false; smooth: true; mipmap: false
        sourceSize.width:  Math.round(parallaxLayer.scrW * Math.max(1, parallaxLayer.zoom))
        sourceSize.height: Math.round(parallaxLayer.scrH * Math.max(1, parallaxLayer.zoom))
        onStatusChanged: if (status === Image.Ready) plxContent.imageReady(plxImgB)
    }
    ShaderEffectSource {
        id: plxSnap
        anchors.fill: parent
        z: -1
        live: false
        hideSource: false
        smooth: true
    }
    readonly property var qwin: Window.window
    property int snapFrames: 0
    function releaseFront() {
        var f = plxContent.front;
        if (plxContent.back.want || f.status !== Image.Ready || plxSnap.sourceItem !== f) return;
        f.source = "";
        f.opacity = 0;
    }
    Connections {
        target: plxContent.qwin
        enabled: plxContent.snapFrames > 0
        function onFrameSwapped() {
            plxContent.snapFrames -= 1;
            if (plxContent.snapFrames <= 0) plxContent.releaseFront();
            else plxContent.qwin.update();
        }
    }
    NumberAnimation { id: plxFade; property: "opacity"; from: 0; to: 1; duration: parallaxLayer.wpTrans.busy ? 0 : 350; easing.type: Easing.BezierSpline; easing.bezierCurve: m3.emphasizedDecelerate }
    Timer {
        id: plxClearTimer
        interval: 400
        onTriggered: {
            plxContent.back.source = ""; plxContent.back.opacity = 0;
            if (plxContent.front.status === Image.Ready && !plxContent.back.want) {
                plxSnap.sourceItem = plxContent.front;
                plxSnap.scheduleUpdate();
                plxContent.snapFrames = 3;
                if (plxContent.qwin) plxContent.qwin.update();
            }
        }
    }
    readonly property string sizeKey: Math.round(width) + "x" + Math.round(height)
    onSizeKeyChanged: plxResizeTimer.restart()
    Timer {
        id: plxResizeTimer
        interval: 300
        onTriggered: if (parallaxLayer.active && plxContent.shownSrc !== "") {
            plxContent.shownSrc = "";
            plxContent.load(globalState.currentWallpaper);
        }
    }
}
