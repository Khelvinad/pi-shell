import QtQuick
import ".."
import "../ui"
import "WxLogic.js" as Wx

// Weather / monitor hero: condition shape in its tonal container with the icon; kick(deg) spins + pops it
Item {
    id: hero
    property string cat: "none"
    property bool night: false
    property real size: 120
    // Optional overrides (the monitor bulge drives the hero by load level instead of weather)
    property string shapeName: ""
    property string toneName: ""
    property string iconName: ""
    width: size; height: size

    readonly property string tone: toneName !== "" ? toneName : Wx.tone(cat, night)
    readonly property color fill: tone === "tertiary" ? m3.tertiaryContainer : tone === "error" ? m3.errorContainer
    : tone === "primary" ? m3.primaryContainer : m3.secondaryContainer
    readonly property color ink: tone === "tertiary" ? m3.inkTertiaryContainer : tone === "error" ? m3.inkErrorContainer
    : tone === "primary" ? m3.inkPrimaryContainer : m3.inkSecondaryContainer

    readonly property string want: shapeName !== "" ? shapeName : Wx.shape(cat, night)
    property string shapeFrom: want
    property string shapeTo: want
    onWantChanged: { shapeFrom = shapeTo; shapeTo = want; heroMorph.snap(0); heroMorph.target = 1; }

    function kick(deg) {
        heroSpin.target = heroSpin.target + deg;
        heroPop.snap(0.86); heroPop.target = 1;
    }

    Spring { id: heroMorph; token: "spatialSlow"; target: 1 }
    Spring { id: heroSpin;  token: "spatialSlow"; target: 0 }
    Spring { id: heroPop;   token: "spatialFast"; target: 1 }

    // Rotation is an item transform (no canvas repaint); only the morph repaints
    MShape {
        id: heroShape
        anchors.fill: parent
        from: hero.shapeFrom
        to: hero.shapeTo
        t: heroMorph.value
        inset: 0.98
        fill: hero.fill
        rotation: heroSpin.value
        scale: heroPop.value
    }
    EIcon {
        anchors.centerIn: parent
        name: hero.iconName !== "" ? hero.iconName : Wx.icon(hero.cat, hero.night)
        size: Math.round(hero.size * 0.44)
        color: hero.ink
        scale: 0.6 + 0.4 * heroPop.value
        rotation: (heroSpin.value % 360) * 0.08
    }
    TapHandler { onTapped: hero.kick(120) }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
