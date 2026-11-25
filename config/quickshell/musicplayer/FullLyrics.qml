import QtQuick
import QtQuick.Effects
import "../appkit"

Rectangle {
    id: lyrFs
    property alias fsCavaCv: fsCavaSrc.fsCavaCv
    property alias fsWheel: fsWheel
    required property var mp
    anchors.fill: parent
    z: 100
    color: "transparent"
    opacity: 1 - mp.uiVis
    visible: opacity > 0.01

    property bool chrome: true
    function poke() { chrome = true; fsIdle.restart(); }
    Timer { id: fsIdle; interval: 2600; onTriggered: lyrFs.chrome = false }
    Connections {
        target: mp
        function onLyrFullChanged() {
            if (!mp.lyrFull) return;
            lyrFs.poke();
            fsWheel.recent = false;
            fsCavaCv.smoothVals = [];
            fsCavaCv.wasSilent = false;
            fsCavaCv.requestPaint();
            Qt.callLater(function () { fsLyr.follow(true); });
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: lyrFs.chrome ? Qt.ArrowCursor : Qt.BlankCursor
        onPositionChanged: lyrFs.poke()
        onPressed: lyrFs.poke()
        onWheel: (w) => {}
    }

    readonly property color activeCol: Qt.lighter(mp.cPrimary, 1.08)
    readonly property real cavaPad: mp.px(220)
    readonly property real cavaMaxH: height * mp.fsCavaHeight
    readonly property bool cavaOn: mp.fsCavaOn && visible
    readonly property int  cavaDs: 8
    FullLyricsCava { id: fsCavaSrc; mp: lyrFs.mp; lyrFs: lyrFs }
    MultiEffect {
        id: fsCavaBlur1
        source: fsCavaSrc
        x: fsCavaSrc.x; y: fsCavaSrc.y
        width: fsCavaSrc.width; height: fsCavaSrc.height
        visible: false
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1.0
        blurMultiplier: 2.0
        layer.enabled: lyrFs.cavaOn
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, Math.round(width / 12)), Math.max(1, Math.round(height / 12)))
    }
    MultiEffect {
        source: fsCavaBlur1
        x: fsCavaSrc.x; y: fsCavaSrc.y
        width: fsCavaSrc.width; height: fsCavaSrc.height
        visible: lyrFs.cavaOn
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1.0
        blurMultiplier: 2.5
        colorization: 1.0
        colorizationColor: lyrFs.activeCol
        brightness: 0.12
        opacity: Math.min(1, 0.34 * mp.fsCavaIntensity)
    }
    MultiEffect {
        source: fsCavaBlur1
        x: fsCavaSrc.x; y: fsCavaSrc.y
        width: fsCavaSrc.width; height: fsCavaSrc.height
        visible: lyrFs.cavaOn
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1.0
        blurMultiplier: 1.2
        colorization: 1.0
        colorizationColor: lyrFs.activeCol
        opacity: Math.min(1, 0.22 * mp.fsCavaIntensity)
    }

    FullLyricsList { id: fsLyr; mp: lyrFs.mp; lyrFs: lyrFs }
    WheelCatcher {
        id: fsWheel
        flick: fsLyr
        visible: fsLyr.visible
        property bool recent: false
        onWheeled: { fsWheel.recent = true; fsRecent.restart(); lyrFs.poke(); }
        Timer { id: fsRecent; interval: 4000; onTriggered: fsWheel.recent = false }
    }

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width - mp.px(64), mp.px(560))
        visible: !fsLyr.visible
        spacing: mp.px(14)
        Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "lyrics"; size: mp.px(56); color: mp.cMutedDeep }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: mp.cur ? mp.tx("Esta canción no tiene letra", "This song has no lyrics") : mp.tx("Nada sonando", "Nothing playing")
            font.family: mp.fontA; font.pixelSize: mp.px(22); font.weight: Font.DemiBold; color: mp.cMuted
        }
        PillBtn {
            mp: lyrFs.mp
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !!mp.cur
            glyph: mp.npFetching ? "hourglass_top" : "travel_explore"
            label: mp.tx("Buscar en línea", "Find online")
            enabled: !mp.npFetching && mp.hasMutagen
            onClicked: mp.quickFetchLyrics()
        }
    }

    Rectangle {
        anchors.top: parent.top; anchors.right: parent.right
        anchors.margins: mp.px(22)
        z: 60
        width: mp.px(46); height: mp.px(46); radius: mp.rc(mp.px(23))
        color: mp.ga(mp.cSurfHigh, 0.55)
        opacity: lyrFs.chrome ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260 } }
        IconBtn {
        mp: lyrFs.mp
        anchors.fill: parent
        implicitWidth: mp.px(46); implicitHeight: mp.px(46); radius: mp.rc(mp.px(23)); gsize: mp.px(26)
        glyph: "fullscreen_exit"
        tip: mp.tx("Salir de pantalla completa (Esc)", "Exit full screen (Esc)")
        onClicked: mp.setLyrFull(false)
        }
    }
}
