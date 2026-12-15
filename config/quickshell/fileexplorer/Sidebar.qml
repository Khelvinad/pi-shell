import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: sidebar
    required property var fm
    width: fm.sideW
    height: parent.height
    color: fm.bgSide

    // Extended FAB on top of the nav column (Music's "New playlist")
    Rectangle {
        id: fab
        readonly property bool can: !!fm.activePane && !fm.activePane.isTrash && !fm.activePane.deepActive && fm.activePane.path !== ""
        x: fm.px(12)
        y: fm.px(4)
        width: Math.min(sidebar.width - fm.px(24), fabTxt.implicitWidth + fm.px(74))
        height: fm.px(56)
        radius: fm.rc(fm.px(9))
        border.width: 1; border.color: fm.ga(fm.cMuted, fm.alloyLine * 0.55)
        color: fm.m3TerCont
        opacity: can ? 1 : 0.5
        Rectangle { anchors.fill: parent; radius: parent.radius; color: fm.m3OnTerCont; opacity: fabMa.pressed ? 0.12 : (fabMa.containsMouse ? 0.08 : 0) }
        Row {
            id: fabRow
            anchors.centerIn: parent
            spacing: fm.px(12)
            Glyph { anchors.verticalCenter: parent.verticalCenter; text: "create_new_folder"; size: fm.px(22); color: fm.m3OnTerCont }
            Text {
                id: fabTxt
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, sidebar.width - fm.px(98))
                text: fm.tx("Nueva carpeta", "New folder")
                elide: Text.ElideRight
                font.family: fm.fontB
                font.pixelSize: fm.px(14)
                font.weight: Font.DemiBold
                color: fm.m3OnTerCont
            }
        }
        MouseArea {
            id: fabMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: fab.can
            cursorShape: Qt.PointingHandCursor
            onClicked: fm.newFolder(fm.activePane.path)
        }
    }

    Flickable {
        RcUi.RoundClip { target: sideFlick }
        id: sideFlick
        anchors.fill: parent
        anchors.topMargin: fab.y + fab.height + fm.px(8)
        anchors.bottomMargin: fm.px(12)
        interactive: false
        clip: true
        contentHeight: sideCol.height
        ScrollBar.vertical: AppScrollBar {}
        Column {
            id: sideCol
            width: sideFlick.width

            SideHeader { label: fm.tx("Lugares", "Places") }
            Repeater {
                model: fm.places
                delegate: SideRow {
                    required property var modelData
                    glyph: modelData.icon
                    label: modelData.p === fm.home ? fm.tx("Carpeta personal", "Home") : modelData.n
                    path: modelData.p
                    active: !!fm.activePane && fm.activePane.path === modelData.p
                    onClicked: fm.navigate(modelData.p)
                    onMiddleClicked: fm.openTab(modelData.p, false)
                    onRightClicked: (x, y) => fm.placeMenu(modelData.p, x, y, false)
                }
            }
            SideRow {
                glyph: "delete"
                label: fm.tx("Papelera", "Trash")
                path: "trash://"
                badge: fm.trashCount > 0 ? String(fm.trashCount) : ""
                active: !!fm.activePane && fm.activePane.isTrash
                onClicked: fm.navigate("trash://")
                onMiddleClicked: fm.openTab("trash://", false)
                onRightClicked: (x, y) => fm.openMenu([
                    { icon: "delete", label: fm.tx("Abrir papelera", "Open trash"), fn: function () { fm.navigate("trash://"); } },
                    { sep: true },
                    { icon: "delete_forever", label: fm.tx("Vaciar papelera", "Empty trash"), danger: true, disabled: fm.trashCount === 0, fn: function () { fm.purgeTrash(null); } }
                ], x, y)
            }

            Item {
                width: sideCol.width
                height: favHead.height
                SideHeader {
                    id: favHead
                    label: fm.tx("Favoritos", "Favorites")
                    AppIconBtn {
                        width: fm.px(24); height: fm.px(24); gsize: fm.px(16)
                        glyph: "add"
                        tip: fm.tx("Añadir la carpeta actual", "Add current folder")
                        enabled: !!fm.activePane && !fm.activePane.isTrash && !fm.isFavorite(fm.activePane.path)
                        onClicked: fm.addFavorite(fm.activePane.path)
                    }
                }
                DropArea {
                    id: favDrop
                    anchors.fill: parent
                    onEntered: (d) => { if (!d.hasUrls) d.accepted = false; }
                    onDropped: (d) => {
                        for (var i = 0; i < d.urls.length; i++) { var p = fm.urlToPath(d.urls[i]); if (p) fm.addFavorite(p); }
                        d.accept(Qt.CopyAction);
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: fm.px(12)
                    anchors.rightMargin: fm.px(12)
                    radius: fm.rc(height / 2)
                    color: favDrop.containsDrag ? fm.selStrong : "transparent"
                }
            }
            Repeater {
                model: fm.favorites
                delegate: SideRow {
                    required property var modelData
                    glyph: fm.placeIcons[modelData.p] || "star"
                    glyphColor: fm.cTertiary
                    label: modelData.n
                    path: modelData.p
                    active: !!fm.activePane && fm.activePane.path === modelData.p
                    onClicked: fm.navigate(modelData.p)
                    onMiddleClicked: fm.openTab(modelData.p, false)
                    onRightClicked: (x, y) => fm.placeMenu(modelData.p, x, y, true)
                }
            }
            Text {
                visible: fm.favorites.length === 0
                x: fm.px(28)
                width: sideCol.width - fm.px(44)
                topPadding: 2
                bottomPadding: 6
                text: fm.tx("Arrastra carpetas aquí o pulsa +", "Drop folders here or press +")
                wrapMode: Text.Wrap
                font.family: fm.fontB
                font.pixelSize: fm.px(11)
                color: fm.cMuted
            }

            SideHeader { label: fm.tx("Dispositivos", "Devices"); visible: fm.devices.length > 0 }
            Repeater {
                model: fm.devices
                delegate: SideRow {
                    id: devRow
                    required property var modelData
                    glyph: fm.devGlyph(modelData)
                    label: fm.devName(modelData)
                    path: modelData.p || ""
                    usage: (modelData.p && modelData.total > 0) ? 1 - modelData.free / modelData.total : -1
                    badge: modelData.p ? (modelData.writable === false ? fm.tx("solo lectura", "read-only") : "") : (modelData.size ? fm.fmtSize(modelData.size) : "")
                    glyphColor: modelData.p ? fm.cOnSurfVar : fm.cMuted
                    active: !!modelData.p && !!fm.activePane && fm.activePane.path === modelData.p
                    onClicked: { if (modelData.p) fm.navigate(modelData.p); else fm.mountDev(modelData, true); }
                    onMiddleClicked: if (modelData.p) fm.openTab(modelData.p, false)
                    onRightClicked: (x, y) => fm.devMenu(modelData, x, y)
                    AppIconBtn {
                        visible: !!devRow.modelData.p && devRow.modelData.p !== "/" && devRow.modelData.rm
                                 && (devRow.modelData.canEject || devRow.modelData.canUnmount !== false)
                        width: fm.px(24); height: fm.px(24); gsize: fm.px(15)
                        glyph: "eject"
                        tip: devRow.modelData.canEject ? fm.tx("Expulsar con seguridad", "Safely eject") : fm.tx("Desmontar", "Unmount")
                        onClicked: fm.unmountDev(devRow.modelData, !!devRow.modelData.canEject)
                    }
                }
            }

            SideHeader { label: fm.tx("Carpetas", "Folders") }
            Repeater {
                model: fm.treeModel
                delegate: SideRow {
                    required property int index
                    required property string p
                    required property string n
                    required property int depth
                    required property bool open
                    required property bool sub
                    required property string icon
                    glyph: icon
                    label: n
                    path: p
                    indent: depth * fm.px(13)
                    chevron: sub ? (open ? 1 : 0) : -1
                    active: !!fm.activePane && fm.activePane.path === p
                    onClicked: fm.navigate(p)
                    onToggled: fm.treeToggle(index)
                    onMiddleClicked: fm.openTab(p, false)
                    onRightClicked: (x, y) => fm.placeMenu(p, x, y, false)
                }
            }
            Item { width: 1; height: 12 }
        }
    }
    WheelCatcher { flick: sideFlick }
}
