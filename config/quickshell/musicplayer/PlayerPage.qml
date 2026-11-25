import QtQuick
import QtQuick.Controls
import "../appkit"

Rectangle {
    id: playerPage
    property alias ppTop: ppTop
    required property var mp
    x: 0
    y: (1 - mp.ppProg) * height
    width: parent.width
    height: parent.height - mp.barH
    z: 40
    visible: y < height - 1 && mp.uiVis > 0.01
    color: "transparent"
    opacity: Math.min(1, mp.ppProg * 2.5) * mp.uiVis
    readonly property real leftW: Math.min(mp.px(560), width * 0.42)
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => {} }

    NpTopBar { id: ppTop; mp: playerPage.mp; playerPage: playerPage }

    NpArtPane { id: ppLeft; mp: playerPage.mp; playerPage: playerPage }

    Rectangle {
        id: ppRight
        x: ppLeft.width
        y: ppTop.height
        width: parent.width - ppLeft.width - mp.px(28)
        height: parent.height - ppTop.height - mp.px(16)
        radius: mp.rc(mp.px(32))
        color: mp.bgPane
        clip: true
        TabStrip {
            id: ppTabs
            mp: playerPage.mp
            width: parent.width
            current: mp.panelTab
            options: [
                { value: "queue", label: mp.tx("A continuación", "Up next") },
                { value: "lyrics", label: mp.tx("Letra", "Lyrics") },
                { value: "related", label: mp.tx("Relacionado", "Related") },
                { value: "info", label: "Info" }
            ]
            onPicked: (v) => mp.panelTab = v
        }
        Item {
            id: npTab
            anchors.top: ppTabs.bottom
            anchors.topMargin: mp.px(6)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: mp.px(10)
            x: mp.px(12)
            width: parent.width - mp.px(24)
            clip: true

            NpQueueTab { id: qHead; mp: playerPage.mp; playerPage: playerPage }

            NpLyricsTab { id: lyrListBox; mp: playerPage.mp; playerPage: playerPage }

            NpRelatedTab { id: relFlick; mp: playerPage.mp; playerPage: playerPage }
            WheelCatcher { flick: relFlick; visible: relFlick.visible }

            NpInfoTab { id: infoFlick; mp: playerPage.mp; playerPage: playerPage }
            WheelCatcher { flick: infoFlick; visible: infoFlick.visible }

        }
    }
}
