import QtQuick
import QtQuick.Window
import "../ui" as RcUi

Text {
    property var mp: null
    property string role: "bodyMedium"
    property bool emph: false
    readonly property var spec: mp.typeScale[role] || mp.typeScale.bodyMedium
    color: mp.cOnSurface
    font.family: role.indexOf("display") === 0 || role.indexOf("headline") === 0 || role.indexOf("title") === 0 ? mp.fontA : mp.fontB
    font.pixelSize: mp.px(spec[0])
    font.weight: mp.tw(role, emph)
    lineHeightMode: Text.FixedHeight
    lineHeight: mp.px(spec[1])
    wrapMode: Text.NoWrap
    elide: Text.ElideRight; RcUi.Marquee {}
}
