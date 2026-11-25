import QtQuick

// One sliding copy of a Marquee host's text (same font, baseline and color)
Text {
    required property Item host
    readonly property Text t: host.t
    y: 0
    height: t.height
    text: t.text
    textFormat: t.textFormat
    font: t.font
    color: host.c0
    style: t.style
    styleColor: t.styleColor
    verticalAlignment: t.verticalAlignment
    topPadding: t.topPadding
    bottomPadding: t.bottomPadding
    lineHeight: t.lineHeight
    lineHeightMode: t.lineHeightMode
    renderType: t.renderType
    wrapMode: Text.NoWrap
}
