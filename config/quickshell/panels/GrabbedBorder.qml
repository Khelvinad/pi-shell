import QtQuick
import QtQuick.Effects

// Border outside an item of any shape: grows the item's grabbed alpha and cuts the item out
Item {
    id: gb
    property Item grabTarget: null
    property int regrabInterval: 700
    readonly property real thick: globalState.panelBorderW
    readonly property real alphaMin: 0.09
    property url grabUrl: ""
    property var _grab: null
    visible: thick > 0 && grabUrl.toString() !== ""

    function regrab() {
        var t = gb.grabTarget;
        if (!t || thick <= 0 || !t.visible || t.width < 1 || t.height < 1) return;
        t.grabToImage(function(r) { gb._grab = r; gb.grabUrl = r.url; });
    }
    onGrabTargetChanged: { grabUrl = ""; _grab = null; gbDebounce.restart(); }
    onThickChanged: gbDebounce.restart()
    onWidthChanged: gbDebounce.restart()
    onHeightChanged: gbDebounce.restart()
    Component.onCompleted: gbDebounce.restart()
    Connections {
        target: gb.grabTarget
        ignoreUnknownSignals: true
        function onVisibleChanged() { if (gb.grabTarget && gb.grabTarget.visible) gbDebounce.restart(); }
    }
    Timer { id: gbDebounce; interval: 80; repeat: false; onTriggered: gb.regrab() }
    Timer {
        interval: gb.regrabInterval
        repeat: true
        running: gb.thick > 0 && gb.grabTarget !== null && gb.grabTarget.visible
        onTriggered: gb.regrab()
    }

    Item {
        id: gbGrown
        x: -gb.thick; y: -gb.thick
        width: gb.width + gb.thick * 2; height: gb.height + gb.thick * 2
        visible: false
        layer.enabled: gb.thick > 0
        Repeater {
            model: gb.thick > 0 ? 24 : 0
            delegate: Image {
                required property int index
                readonly property real ang: index * Math.PI / 12
                x: gb.thick + Math.cos(ang) * gb.thick
                y: gb.thick + Math.sin(ang) * gb.thick
                width: gb.width; height: gb.height
                source: gb.grabUrl
                cache: true; smooth: true
            }
        }
    }
    Item {
        id: gbHole
        x: -gb.thick; y: -gb.thick
        width: gbGrown.width; height: gbGrown.height
        visible: false
        layer.enabled: gb.thick > 0
        Image {
            x: gb.thick; y: gb.thick
            width: gb.width; height: gb.height
            source: gb.grabUrl
            cache: true; smooth: true
        }
    }
    Item {
        x: -gb.thick; y: -gb.thick
        width: gbGrown.width; height: gbGrown.height
        layer.enabled: gb.thick > 0
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            maskEnabled: true
            maskInverted: true
            maskSource: gbHole
            maskThresholdMin: gb.alphaMin
            maskSpreadAtMin: 0.08
        }
        Rectangle {
            anchors.fill: parent
            color: globalState.panelBorderColor
            layer.enabled: gb.thick > 0
            layer.effect: MultiEffect {
                autoPaddingEnabled: false
                maskEnabled: true
                maskSource: gbGrown
                maskThresholdMin: gb.alphaMin
                maskSpreadAtMin: 0.08
            }
        }
    }
}
