import QtQuick
import QtQuick.Window
import "../appkit"

Item {
    id: sr
    property var mp: null
    required property var modelData
    required property int index
    property bool showCover: true
    property bool showAlbum: true
    readonly property bool isCur: mp.view === "queue" ? index === mp.qIndex : modelData.p === mp.curPath
    readonly property bool sel: mp.isSel(index)
    readonly property bool first: index === 0
    readonly property bool last: index === mp.curItems.length - 1
    height: mp.px(66)
    Spring { mp: sr.mp; id: srSel; token: "spatialFast"; eps: 0.002; target: sr.sel || sr.isCur ? 1 : 0 }
    Spring { mp: sr.mp; id: srHovS; token: "effectsFast"; target: srHov.hovered ? 1 : 0 }
    Rectangle {
        id: srBg
        x: mp.px(16)
        width: parent.width - mp.px(32)
        height: parent.height - mp.px(2)
        readonly property real r: mp.rc(mp.px(4) + mp.px(18) * Math.max(0, Math.min(1, srSel.value)))
        topLeftRadius: sr.first ? Math.max(r, mp.rc(mp.px(24))) : r
        topRightRadius: sr.first ? Math.max(r, mp.rc(mp.px(24))) : r
        bottomLeftRadius: sr.last ? Math.max(r, mp.rc(mp.px(24))) : r
        bottomRightRadius: sr.last ? Math.max(r, mp.rc(mp.px(24))) : r
        color: sr.sel ? mp.m3SecCont : (sr.isCur ? mp.mixc(mp.m3Low, mp.cPrimary, 0.12) : mp.m3Low)
        Behavior on color { ColorAnimation { duration: mp.themeSwitching ? 0 : 160 } }
        Rectangle {
            anchors.fill: parent
            topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius; bottomRightRadius: parent.bottomRightRadius
            color: mp.cOnSurface
            opacity: 0.08 * Math.max(0, srHovS.value)
        }

        Row {
            x: mp.px(12)
            width: parent.width - mp.px(16)
            height: parent.height
            Item {
                width: mp.px(40)
                height: parent.height
                T {
                    mp: sr.mp
                    anchors.centerIn: parent
                    visible: !srHov.hovered && !sr.isCur
                    role: "labelLarge"
                    text: mp.view === "album" ? (sr.modelData.n || "–") : sr.index + 1
                    color: mp.cOnSurfVar
                }
                EqBars { mp: sr.mp; anchors.centerIn: parent; visible: sr.isCur && !srHov.hovered; live: mp.playing }
                IconBtn {
                    mp: sr.mp
                    anchors.centerIn: parent
                    visible: srHov.hovered
                    variant: "filled"
                    implicitWidth: mp.px(36); implicitHeight: mp.px(36); gsize: mp.px(22)
                    glyph: sr.isCur && mp.playing ? "pause" : "play_arrow"
                    onClicked: { if (sr.isCur) mp.togglePlay(); else mp.playFromView(sr.index); }
                }
            }
            Item {
                width: sr.showCover ? mp.px(60) : mp.px(4)
                height: parent.height
                Cover {
                    mp: sr.mp
                    visible: sr.showCover
                    x: mp.px(4)
                    anchors.verticalCenter: parent.verticalCenter
                    width: mp.px(44); height: width; r: mp.px(12)
                    src: sr.modelData.art || ""
                }
            }
            Column {
                width: parent.width - mp.px(40) - (sr.showCover ? mp.px(60) : mp.px(4)) - (sr.showAlbum ? parent.width * 0.28 : 0) - mp.px(152)
                anchors.verticalCenter: parent.verticalCenter
                T {
                    mp: sr.mp
                    width: parent.width
                    role: "bodyLarge"
                    emph: sr.isCur
                    text: sr.modelData.t
                    color: sr.sel ? mp.m3OnSecCont : (sr.isCur ? mp.cPrimary : mp.cOnSurface)
                }
                Row {
                    width: parent.width
                    spacing: mp.px(6)
                    Rectangle {
                        visible: !!sr.modelData.lyr
                        anchors.verticalCenter: parent.verticalCenter
                        width: mp.px(18); height: mp.px(16); radius: mp.rc(mp.px(5))
                        color: mp.ga(mp.cOnSurfVar, 0.16)
                        Glyph { anchors.centerIn: parent; text: "lyrics"; size: mp.px(12) }
                    }
                    T {
                        mp: sr.mp
                        width: parent.width - (sr.modelData.lyr ? mp.px(24) : 0)
                        role: "bodyMedium"
                        text: mp.artistOf(sr.modelData) + (!sr.showAlbum && sr.modelData.al && mp.view !== "album" ? "  ·  " + sr.modelData.al : "")
                        color: mp.cOnSurfVar
                    }
                }
            }
            T {
                mp: sr.mp
                visible: sr.showAlbum
                width: parent.width * 0.28
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: mp.px(10)
                role: "bodyMedium"
                text: sr.modelData.al || ""
                color: srAlHov.hovered ? mp.cPrimary : mp.cOnSurfVar
                font.underline: srAlHov.hovered
                HoverHandler { id: srAlHov; enabled: !!sr.modelData.al; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: !!sr.modelData.al; onTapped: mp.go("album", mp.albumKeyOf(sr.modelData)) }
            }
            Item {
                width: mp.px(44)
                height: parent.height
                IconBtn {
                    mp: sr.mp
                    anchors.centerIn: parent
                    gsize: mp.px(20)
                    readonly property bool liked: mp.isLiked(sr.modelData.p)
                    opacity: liked || srHov.hovered || sr.sel ? 1 : 0
                    glyph: "favorite"
                    glyphColor: liked ? mp.cTertiary : mp.cOnSurfVar
                    tip: liked ? mp.tx("Quitar de «Me gusta»", "Remove from Liked") : mp.tx("Me gusta", "Like")
                    onClicked: mp.likePaths([sr.modelData.p])
                }
            }
            T {
                mp: sr.mp
                width: mp.px(64)
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                rightPadding: mp.px(8)
                role: "labelLarge"
                text: mp.fmtTime(sr.modelData.dur)
                color: mp.cOnSurfVar
            }
            Item {
                width: mp.px(44)
                height: parent.height
                IconBtn {
                    mp: sr.mp
                    anchors.centerIn: parent
                    opacity: srHov.hovered || sr.sel ? 1 : 0
                    glyph: "more_vert"
                    tip: mp.tx("Más opciones", "More options")
                    onClicked: { var g = mapToItem(mp.rootBg, 0, height); mp.songMenu(sr.index, g.x - mp.px(200), g.y); }
                }
            }
        }
        HoverHandler { id: srHov }
        MouseArea {
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => {
                mp.refocus();
                if (m.button === Qt.RightButton) { var g = mapToItem(mp.rootBg, m.x, m.y); mp.songMenu(sr.index, g.x, g.y); }
                else mp.clickSel(sr.index, m.modifiers);
            }
            onDoubleClicked: (m) => { if (m.button === Qt.LeftButton) mp.playFromView(sr.index); }
        }
    }
}
