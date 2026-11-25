import QtQuick
import "../widgets"

Item {
    id: lpf
    // "left"/"right" when the widget is tall and docked to that screen side: text hugs that edge
    property string edge: ""
    readonly property int hAlign: edge === "left" ? Text.AlignLeft : edge === "right" ? Text.AlignRight : Text.AlignHCenter
    readonly property string now: globalState.lyricNow()
    readonly property string sub: globalState.lyricSubNow()
    readonly property bool hasSub: sub !== ""
    readonly property string shown: now !== "" ? now
        : (!globalState.mediaHasLyrics ? (globalState.mediaTitle !== "" ? globalState.mediaTitle : tr("no_media_playing"))
        : (!globalState.mediaLyricsSynced ? globalState.mediaTitle : "♪"))
    readonly property string small: hasSub ? sub
        : globalState.mediaLyricsSynced ? globalState.lyricAt(1)
        : globalState.mediaHasLyrics ? tr("lyrics_unsynced") : globalState.mediaArtist
    // nothing to show below (last line, no artist...): the main line takes the whole box, centred vertically
    readonly property bool solo: small === ""
    readonly property real gap: height * 0.04
    readonly property real smallH: height * 0.3
    readonly property real mainPx: Math.max(10, (height - smallH - gap) * 0.62)

    // Own light drop shadow, like the digital clock, drawn per line inside LyricFitFlip
    LyricFitFlip {
        id: lpMain
        width: parent.width
        height: lpf.solo ? parent.height : parent.height - lpf.smallH - lpf.gap
        text: lpf.shown
        fontSize: lpf.mainPx
        minSize: Math.max(9, lpf.mainPx * 0.2)
        align: lpf.hAlign
        valign: lpf.solo ? Text.AlignVCenter : Text.AlignBottom
        color: pal.deskOnSurface
        shadow: true
    }
    LyricFitFlip {
        y: parent.height - lpf.smallH
        width: parent.width
        height: lpf.smallH
        text: lpf.small
        fontFamily: lpf.hasSub ? globalState.fontSecondary : globalState.fontPrimary
        fontSize: lpf.smallH * 0.42
        weight: lpf.hasSub ? Font.Medium : Font.DemiBold
        italic: lpf.hasSub
        minSize: 7
        align: lpf.hAlign
        valign: Text.AlignTop
        color: lpf.hasSub ? pal.deskPrimary : pal.deskOnSurface
        opacity: lpf.hasSub ? 0.95 : 0.7
        shadow: true
    }
}
