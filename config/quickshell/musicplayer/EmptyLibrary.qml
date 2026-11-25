import QtQuick
import "../appkit"

Item {
    id: emptyLib
    required property var mp
    required property var mainArea
    anchors.fill: parent
    visible: mp.tracks.length === 0 && ["home", "explore", "songs", "albums", "artists"].indexOf(mp.view) >= 0
    Column {
        anchors.centerIn: parent
        width: Math.min(mp.px(460), parent.width - mp.px(48))
        spacing: mp.px(14)
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: mp.px(104); height: mp.px(104)
            AutoShape {
                mp: mainArea.mp
                anchors.fill: parent
                visible: !mp.scanning && mp.inited
                fill: mp.cPrimCont
                seq: ["Cookie9Sided", "Flower", "Sunny", "Clover4Leaf"]
                interval: 2000
                Glyph { anchors.centerIn: parent; text: "library_music"; size: mp.px(40); color: mp.m3OnPrimCont }
            }
            MorphLoader { mp: mainArea.mp; anchors.centerIn: parent; size: mp.px(60); fillColor: mp.cPrimary; visible: mp.scanning || !mp.inited; running: visible }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: mp.scanning || !mp.inited ? mp.tx("Buscando música…", "Looking for music…") : mp.tx("Tu biblioteca está vacía", "Your library is empty")
            font.family: mp.fontA; font.pixelSize: mp.px(20); font.weight: Font.DemiBold
            color: mp.cOnSurface
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: mp.scanning ? (mp.scanTotal ? mp.scanDone + " / " + mp.scanTotal : "")
                : mp.tx("Añade canciones desde el explorador o arrastrándolas a esta ventana. También se leen automáticamente las de ", "Add songs from the file picker or by dragging them onto this window. Songs in ")
                  + mp.libDirs.map(mp.prettyPath).join(", ") + mp.tx(".", " are read automatically.")
            font.family: mp.fontB; font.pixelSize: mp.px(14)
            color: mp.cOnSurfVar
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: mp.px(8)
            visible: !mp.scanning && mp.inited
            PillBtn { mp: mainArea.mp; glyph: "library_add"; label: mp.tx("Añadir música", "Add music"); primary: true; implicitHeight: mp.px(40); onClicked: mp.impShow() }
            PillBtn { mp: mainArea.mp; glyph: "create_new_folder"; label: mp.tx("Añadir carpeta", "Add folder"); implicitHeight: mp.px(40); onClicked: mp.addLibDir() }
        }
    }
}
