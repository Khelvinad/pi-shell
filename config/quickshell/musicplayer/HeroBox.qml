import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: hb
    property var mp: null
    property string kicker: ""
    property string title: ""
    property string linkText: ""
    property string desc: ""
    property string meta: ""
    property var arts: []
    property string glyph: "album"
    property bool round: false
    property bool showEdit: true
    property bool canPlay: true
    property string editTip: ""
    property string artTip: ""
    signal playClicked()
    signal shuffleClicked()
    signal editClicked()
    signal artClicked()
    signal linkClicked()
    signal moreClicked(real x, real y)
    width: parent ? parent.width : 0
    height: hbBox.height + mp.px(24)
    Rectangle {
        id: hbBox
        x: mp.px(16); y: mp.px(12)
        width: parent.width - mp.px(32)
        height: Math.max(hbArt.height, hbCol.height) + mp.px(48)
        radius: mp.rc(mp.px(32))
        color: mp.m3Low
        Mosaic {
            id: hbArt
            mp: hb.mp
            x: mp.px(24); y: mp.px(24)
            width: Math.min(mp.px(216), hb.width * 0.3)
            height: width
            r: mp.px(28)
            shape: hb.round ? "Cookie12Sided" : ""
            arts: hb.arts
            glyph: hb.glyph
            HoverHandler { id: hbArtHov; enabled: hb.artTip !== ""; cursorShape: Qt.PointingHandCursor }
            TapHandler { enabled: hb.artTip !== ""; onTapped: hb.artClicked() }
            Rectangle {
                anchors.fill: parent
                radius: parent.r
                color: Qt.rgba(0, 0, 0, 0.45)
                visible: hbArtHov.hovered
                Column {
                    anchors.centerIn: parent
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: "add_photo_alternate"; size: mp.px(32); color: "white" }
                    T { mp: hb.mp; role: "labelLarge"; text: hb.artTip; color: "white" }
                }
            }
        }
        Column {
            id: hbCol
            anchors.left: hbArt.right; anchors.leftMargin: mp.px(28)
            anchors.right: parent.right; anchors.rightMargin: mp.px(24)
            anchors.bottom: hbArt.bottom
            spacing: mp.px(6)
            T {
                mp: hb.mp
                role: "labelLarge"
                emph: true
                text: hb.kicker
                color: mp.cPrimary
                font.letterSpacing: 1.2
            }
            T {
                mp: hb.mp
                width: parent.width
                role: hb.title.length > 28 ? "headlineLarge" : "displaySmall"
                emph: true
                text: hb.title
                wrapMode: Text.WordWrap
                maximumLineCount: 2
            }
            T {
                mp: hb.mp
                visible: hb.linkText !== ""
                role: "titleMedium"
                text: hb.linkText
                color: hbLinkHov.hovered ? mp.cPrimary : mp.cOnSurface
                font.underline: hbLinkHov.hovered
                HoverHandler { id: hbLinkHov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: hb.linkClicked() }
            }
            T {
                mp: hb.mp
                visible: hb.desc !== ""
                width: parent.width
                role: "bodyMedium"
                text: hb.desc
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                color: mp.cOnSurfVar
            }
            T {
                mp: hb.mp
                width: parent.width
                role: "bodyMedium"
                text: hb.meta
                color: mp.cOnSurfVar
            }
            Item { width: 1; height: mp.px(8) }
            Row {
                spacing: mp.px(8)
                PillBtn { mp: hb.mp; glyph: "play_arrow"; label: mp.tx("Reproducir", "Play"); primary: true; enabled: hb.canPlay; implicitHeight: mp.px(56); onClicked: hb.playClicked() }
                PillBtn { mp: hb.mp; glyph: "shuffle"; label: mp.tx("Aleatorio", "Shuffle"); enabled: hb.canPlay; implicitHeight: mp.px(56); onClicked: hb.shuffleClicked() }
                IconBtn { mp: hb.mp; visible: hb.showEdit; anchors.verticalCenter: parent.verticalCenter; variant: "tonal"; implicitWidth: mp.px(56); implicitHeight: mp.px(56); glyph: "edit"; tip: hb.editTip; onClicked: hb.editClicked() }
                IconBtn {
                    mp: hb.mp
                    anchors.verticalCenter: parent.verticalCenter
                    variant: "outlined"
                    implicitWidth: mp.px(56); implicitHeight: mp.px(56)
                    glyph: "more_horiz"
                    onClicked: { var g = mapToItem(mp.rootBg, 0, height + 4); hb.moreClicked(g.x, g.y); }
                }
            }
        }
    }
}
