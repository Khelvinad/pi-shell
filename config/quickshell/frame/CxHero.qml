import QtQuick
import ".."
import "../ui"

// Calendar hero: weekday shape with today's number; primary with events, tertiary when free
Item {
    id: hero
    property real size: 120
    property int day: 1
    property string monthText: ""
    property string shapeName: "Sunny"
    property bool busy: false
    signal tapped()
    width: size; height: size

    readonly property color fill: busy ? m3.primaryContainer : m3.tertiaryContainer
    readonly property color ink: busy ? m3.inkPrimaryContainer : m3.inkTertiaryContainer
    property string shapeFrom: shapeName
    property string shapeTo: shapeName
    onShapeNameChanged: { shapeFrom = shapeTo; shapeTo = shapeName; heroMorph.snap(0); heroMorph.target = 1; }

    function kick(deg) {
        heroSpin.target = heroSpin.target + deg;
        heroPop.snap(0.86); heroPop.target = 1;
    }

    Spring { id: heroMorph; token: "spatialSlow"; target: 1 }
    Spring { id: heroSpin;  token: "spatialSlow"; target: 0 }
    Spring { id: heroPop;   token: "spatialFast"; target: 1 }

    MShape {
        anchors.fill: parent
        from: hero.shapeFrom
        to: hero.shapeTo
        t: heroMorph.value
        inset: 0.98
        fill: hero.fill
        rotation: heroSpin.value
        scale: heroPop.value
        Behavior on fill { M3ColorAnim {} }
    }
    Column {
        anchors.centerIn: parent
        scale: 0.6 + 0.4 * heroPop.value
        rotation: (heroSpin.value % 360) * 0.06
        spacing: -hero.size * 0.02
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: hero.monthText
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(hero.size * 0.12); font.weight: Font.Bold
            font.capitalization: Font.AllUppercase; font.letterSpacing: 1.2
            color: hero.ink
            opacity: 0.8
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: hero.day
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(hero.size * 0.42); font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: hero.ink
        }
    }
    TapHandler { onTapped: { hero.kick(120); hero.tapped(); } }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
