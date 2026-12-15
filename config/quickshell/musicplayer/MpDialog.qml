import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Item {
    id: dlgLayer
    required property var mp
    anchors.fill: parent
    z: 130
    property string k: ""
    Spring { mp: dlgLayer.mp; id: dlgO; token: "effectsDefault"; target: mp.dlgKind !== "" ? 1 : 0 }
    Spring { mp: dlgLayer.mp; id: dlgS; token: "spatialDefault"; eps: 0.002; target: mp.dlgKind !== "" ? 1 : 0 }
    visible: dlgO.value > 0.01
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: (mp.glass ? 0.2 : 0.38) * Math.max(0, Math.min(1, dlgO.value)) }
    MouseArea { anchors.fill: parent; enabled: mp.dlgKind !== ""; acceptedButtons: Qt.AllButtons; onWheel: (w) => {}; onClicked: mp.closeDlg() }
    Rectangle {
        id: dlgCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, mp.px(dlgLayer.k === "libdirs" ? 540 : 460))
        height: dlgCol.height + mp.px(48)
        radius: mp.rc(mp.px(12))
        color: mp.alloySurface(mp.m3High)
        border.width: 1; border.color: mp.ga(mp.cMuted, mp.alloyLine * 0.65)
        scale: 0.82 + 0.18 * dlgS.value
        opacity: Math.min(1, Math.max(0, dlgO.value))
        enabled: mp.dlgKind !== ""
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Column {
            id: dlgCol
            x: mp.px(24); y: mp.px(24)
            width: dlgCard.width - mp.px(48)
            spacing: mp.px(16)
            ShapeView {
                mp: dlgLayer.mp
                anchors.horizontalCenter: parent.horizontalCenter
                width: mp.px(56); height: mp.px(56)
                from: "Sunny"; to: "Sunny"; rot: 20 * dlgS.value
                fill: mp.dlgDanger ? mp.m3ErrCont : mp.m3SecCont
                Glyph {
                    anchors.centerIn: parent
                    text: dlgLayer.k === "addto" ? "playlist_add" : dlgLayer.k === "libdirs" ? "folder_managed"
                        : dlgLayer.k === "confirm" ? (mp.dlgDanger ? "warning" : "help") : "edit"
                    size: mp.px(24)
                    color: mp.dlgDanger ? mp.m3OnErrCont : mp.m3OnSecCont
                }
            }
            T {
                mp: dlgLayer.mp
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                role: "headlineSmall"
                emph: true
                wrapMode: Text.WordWrap
                text: dlgLayer.k === "libdirs" ? mp.tx("Carpetas de la biblioteca", "Library folders") : mp.dlgTitle
            }
            T {
                mp: dlgLayer.mp
                visible: text !== ""
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                role: "bodyMedium"
                wrapMode: Text.WordWrap
                color: mp.cOnSurfVar
                text: dlgLayer.k === "libdirs" ? mp.tx("La música de estas carpetas (y sus subcarpetas) aparece en la biblioteca. Lo que importes se copia a la primera.", "Music in these folders (and subfolders) shows in the library. Imports are copied into the first one.")
                    : dlgLayer.k === "addto" ? mp.songsLabel(mp.dlgPaths.length) : mp.dlgText
            }
            Field {
                id: dlgField
                mp: dlgLayer.mp
                visible: dlgLayer.k === "input"
                width: parent.width
                height: mp.px(56)
                onAccepted: mp.acceptDlg(dlgField.text)
                onEscaped: mp.closeDlg()
            }

            Column {
                visible: dlgLayer.k === "addto"
                width: parent.width
                spacing: mp.px(2)
                Item {
                    width: parent.width; height: mp.px(60)
                    Spring { mp: dlgLayer.mp; id: dlgNewH; token: "effectsFast"; target: dlgNewMa.containsMouse ? 1 : 0 }
                    Rectangle {
                        anchors.fill: parent
                        topLeftRadius: mp.rc(mp.px(20)); topRightRadius: mp.rc(mp.px(20)); bottomLeftRadius: mp.rc(mp.px(4)); bottomRightRadius: mp.rc(mp.px(4))
                        color: mp.m3TerCont
                        Rectangle { anchors.fill: parent; topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius; bottomLeftRadius: parent.bottomLeftRadius; bottomRightRadius: parent.bottomRightRadius; color: mp.m3OnTerCont; opacity: 0.08 * Math.max(0, dlgNewH.value) }
                    }
                    ShapeView {
                        id: dlgNewIco
                        mp: dlgLayer.mp
                        x: mp.px(10); anchors.verticalCenter: parent.verticalCenter
                        width: mp.px(40); height: width
                        from: "Cookie9Sided"; to: "Cookie9Sided"; rot: 30 * dlgNewH.value
                        fill: mp.m3OnTerCont
                        Glyph { anchors.centerIn: parent; text: "add"; size: mp.px(22); color: mp.m3TerCont }
                    }
                    T {
                        mp: dlgLayer.mp
                        anchors.left: dlgNewIco.right; anchors.leftMargin: mp.px(14)
                        anchors.verticalCenter: parent.verticalCenter
                        role: "titleMedium"
                        text: mp.tx("Nueva lista…", "New playlist…")
                        color: mp.m3OnTerCont
                    }
                    MouseArea { id: dlgNewMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { var ps = mp.dlgPaths; mp.dlgKind = ""; mp.newPlaylistDlg(ps); } }
                }
                Item {
                    width: parent.width
                    height: dlgPlList.height
                    ListView {
                        RcUi.RoundClip { target: dlgPlList }
                        id: dlgPlList
                        width: parent.width
                        height: Math.min(contentHeight, mp.px(320))
                        clip: true
                        interactive: false
                        spacing: mp.px(2)
                        boundsBehavior: Flickable.StopAtBounds
                        model: { var _p = mp.plRev; return mp.playlists.slice(); }
                        ScrollBar.vertical: AppScrollBar {}
                        delegate: Item {
                            id: dpl
                            required property var modelData
                            required property int index
                            width: dlgPlList.width; height: mp.px(60)
                            readonly property real rb: mp.rc(index === dlgPlList.count - 1 ? mp.px(20) : mp.px(4))
                            Spring { mp: dlgLayer.mp; id: dplH; token: "effectsFast"; target: dplMa.containsMouse ? 1 : 0 }
                            Rectangle {
                                anchors.fill: parent
                                topLeftRadius: mp.rc(mp.px(4)); topRightRadius: mp.rc(mp.px(4)); bottomLeftRadius: dpl.rb; bottomRightRadius: dpl.rb
                                color: mp.m3Cont
                                Rectangle { anchors.fill: parent; topLeftRadius: parent.topLeftRadius; topRightRadius: parent.topRightRadius; bottomLeftRadius: parent.bottomLeftRadius; bottomRightRadius: parent.bottomRightRadius; color: mp.cOnSurface; opacity: 0.08 * Math.max(0, dplH.value) }
                            }
                            Mosaic {
                                id: dplArt
                                mp: dlgLayer.mp
                                x: mp.px(10); anchors.verticalCenter: parent.verticalCenter
                                width: mp.px(40); height: width; r: mp.px(12)
                                glyph: dpl.modelData.fav ? "favorite" : "queue_music"
                                arts: mp.plArts(dpl.modelData)
                            }
                            T {
                                mp: dlgLayer.mp
                                anchors.left: dplArt.right; anchors.leftMargin: mp.px(14)
                                anchors.right: dplCount.left; anchors.rightMargin: mp.px(8)
                                anchors.verticalCenter: parent.verticalCenter
                                role: "bodyLarge"
                                text: dpl.modelData.name
                            }
                            T {
                                id: dplCount
                                mp: dlgLayer.mp
                                anchors.right: parent.right; anchors.rightMargin: mp.px(16)
                                anchors.verticalCenter: parent.verticalCenter
                                role: "labelLarge"
                                text: dpl.modelData.tracks.length
                                color: mp.cOnSurfVar
                            }
                            MouseArea { id: dplMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { var ps = mp.dlgPaths; mp.closeDlg(); mp.addToPlaylist(dpl.modelData.id, ps); } }
                        }
                    }
                    WheelCatcher { flick: dlgPlList }
                }
            }

            Column {
                visible: dlgLayer.k === "libdirs"
                width: parent.width
                spacing: mp.px(2)
                Repeater {
                    id: ldrRep
                    model: mp.libDirs
                    delegate: Rectangle {
                        id: ldr
                        required property string modelData
                        required property int index
                        readonly property real rt: mp.rc(index === 0 ? mp.px(20) : mp.px(4))
                        readonly property real rb: mp.rc(index === mp.libDirs.length - 1 ? mp.px(20) : mp.px(4))
                        width: parent.width; height: mp.px(56)
                        topLeftRadius: rt; topRightRadius: rt; bottomLeftRadius: rb; bottomRightRadius: rb
                        color: ldr.index === 0 ? mp.m3SecCont : mp.m3Cont
                        Glyph { id: ldrIco; x: mp.px(16); anchors.verticalCenter: parent.verticalCenter; text: ldr.index === 0 ? "folder_special" : "folder"; size: mp.px(22); color: ldr.index === 0 ? mp.m3OnSecCont : mp.cPrimary }
                        Column {
                            anchors.left: ldrIco.right; anchors.leftMargin: mp.px(14)
                            anchors.right: ldrDel.left; anchors.rightMargin: mp.px(6)
                            anchors.verticalCenter: parent.verticalCenter
                            T { mp: dlgLayer.mp; width: parent.width; role: "bodyLarge"; elide: Text.ElideMiddle; RcUi.Marquee {} text: mp.prettyPath(ldr.modelData); color: ldr.index === 0 ? mp.m3OnSecCont : mp.cOnSurface }
                            T { mp: dlgLayer.mp; visible: ldr.index === 0; role: "labelMedium"; text: mp.tx("Destino de importación", "Import target"); color: mp.m3OnSecCont }
                        }
                        IconBtn {
                            id: ldrDel
                            mp: dlgLayer.mp
                            anchors.right: parent.right; anchors.rightMargin: mp.px(8)
                            anchors.verticalCenter: parent.verticalCenter
                            glyph: "close"; danger: true
                            visible: mp.libDirs.length > 1
                            tip: mp.tx("Quitar carpeta", "Remove folder")
                            onClicked: mp.setLibDirs(mp.libDirs.filter(function (d, i) { return i !== ldr.index; }))
                        }
                    }
                }
                T {
                    mp: dlgLayer.mp
                    visible: mp.extraFiles.length > 0
                    topPadding: mp.px(6)
                    role: "bodySmall"
                    text: mp.extraFiles.length + mp.tx(" archivos añadidos desde otras ubicaciones", " files added from other locations")
                    color: mp.cOnSurfVar
                }
            }

            Item {
                width: parent.width
                height: dlgBtns.height
                Row {
                    visible: dlgLayer.k === "libdirs"
                    spacing: mp.px(8)
                    PillBtn { mp: dlgLayer.mp; glyph: "create_new_folder"; label: mp.tx("Añadir carpeta", "Add folder"); onClicked: mp.addLibDir() }
                    PillBtn { mp: dlgLayer.mp; glyph: "refresh"; variant: "outlined"; label: mp.tx("Reescanear todo", "Full rescan"); enabled: !mp.scanning; onClicked: { mp.closeDlg(); mp.rescan(true); } }
                }
                Row {
                    id: dlgBtns
                    anchors.right: parent.right
                    spacing: mp.px(8)
                    PillBtn { mp: dlgLayer.mp; variant: "text"; label: dlgLayer.k === "libdirs" || dlgLayer.k === "addto" ? mp.tx("Cerrar", "Close") : mp.tx("Cancelar", "Cancel"); onClicked: mp.closeDlg() }
                    PillBtn {
                        mp: dlgLayer.mp
                        visible: dlgLayer.k === "input" || dlgLayer.k === "confirm"
                        label: mp.dlgOk
                        primary: true
                        danger: mp.dlgDanger
                        onClicked: mp.acceptDlg(dlgField.text)
                    }
                }
            }
        }
    }
    Connections {
        target: mp
        function onDlgKindChanged() {
            if (mp.dlgKind !== "") dlgLayer.k = mp.dlgKind;
            if (mp.dlgKind === "input") {
                dlgField.text = mp.dlgValue;
                Qt.callLater(function () { dlgField.input.forceActiveFocus(); dlgField.input.selectAll(); });
            }
        }
    }
    Shortcut { sequences: ["Return", "Enter"]; enabled: mp.dlgKind === "confirm"; onActivated: mp.acceptDlg("") }
}
