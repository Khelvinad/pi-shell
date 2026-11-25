import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: millerBox
    property alias plist: plist
    property alias mlist: mlist
    required property var fm
    required property var pane
    anchors.fill: parent
    visible: pane.miller
    readonly property real w1: width < fm.px(600) ? 0 : Math.round(width * 0.22)
    readonly property real w2: w1 === 0 ? Math.round(width * 0.5) : Math.round(width * 0.40)

    Rectangle {
        id: mcol1
        visible: millerBox.w1 > 0
        width: Math.max(0, millerBox.w1 - 6)
        height: parent.height
        radius: fm.rc(16)
        color: fm.ga(fm.cOnSurfVar, 0.03)
        ListView {
            RcUi.RoundClip { target: plist }
            id: plist
            anchors.fill: parent
            anchors.margins: 4
            interactive: false
            clip: true
            model: millerBox.visible ? pane.parentItems : null
            ScrollBar.vertical: AppScrollBar {}
            delegate: MRow {
                required property var modelData
                width: plist.width
                entry: modelData
                isCur: modelData.p === pane.path
                focused: false
                clickable: true
                onClicked: { pane.activate(); if (modelData.d) pane.go(modelData.p); else pane.go(pane.parentPath, { focus: modelData.p }); }
            }
        }
        WheelCatcher { flick: plist }
        Glyph {
            anchors.centerIn: parent
            visible: pane.parentPath === ""
            text: pane.isTrash ? "delete" : "hard_drive"
            size: fm.px(40)
            color: fm.ga(fm.cOnSurfVar, 0.25)
        }
    }

    Rectangle {
        id: mcol2
        x: millerBox.w1
        width: millerBox.w2 - 6
        height: parent.height
        radius: fm.rc(16)
        color: fm.ga(fm.cOnSurfVar, pane.active ? 0.06 : 0.04)
        border.width: pane.keysFocused ? 1 : 0
        border.color: fm.ga(fm.cPrimary, 0.25)
        ListView {
            RcUi.RoundClip { target: mlist }
            id: mlist
            anchors.fill: parent
            anchors.margins: 4
            interactive: false
            clip: true
            cacheBuffer: 400
            model: millerBox.visible ? pane.items : null
            ScrollBar.vertical: AppScrollBar {}
            delegate: Item {
                id: md
                required property var modelData
                required property int index
                width: mlist.width
                height: fm.px(30)
                MRow {
                    anchors.fill: parent
                    entry: md.modelData
                    isCur: pane.cur === md.index
                    sel: pane.selVer >= 0 && pane.selMap[md.modelData.p] === true
                    focused: pane.keysFocused
                    dropHover: mdIn.dropHover
                    cut: fm.clipCut && fm.clipPaths.indexOf(md.modelData.p) >= 0
                }
                EntryInput { id: mdIn; owner: pane; entry: md.modelData; index: md.index }
            }
            BandArea { view: mlist; owner: pane; mode: 1; rowH: fm.px(30) }
        }
        WheelCatcher { flick: mlist }
    }

    MillerPreview { id: mcol3; fm: millerBox.fm; pane: millerBox.pane }
}
