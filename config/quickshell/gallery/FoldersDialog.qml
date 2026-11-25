import QtQuick
import "../appkit"
import "../ui" as RcUi

Rectangle {
    required property var gal
    anchors.fill: parent
    visible: gal.foldersOpen
    z: 90
    color: Qt.rgba(0, 0, 0, 0.45)
    MouseArea { anchors.fill: parent; onClicked: gal.foldersOpen = false }
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - gal.px(40), gal.px(520))
        height: fdCol.height + gal.px(40)
        radius: gal.rc(gal.px(24))
        color: gal.bgPop
        MouseArea { anchors.fill: parent }
        Column {
            id: fdCol
            x: gal.px(20); y: gal.px(20)
            width: parent.width - gal.px(40)
            spacing: gal.px(12)
            Text { text: gal.tx("Carpetas de la galería", "Gallery folders"); font.family: gal.fontA; font.pixelSize: gal.px(18); font.weight: Font.Bold; color: gal.cOnSurface }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: gal.tx("Se buscan fotos y vídeos en Imágenes, Vídeos, Descargas, Escritorio y Documentos (con sus subcarpetas). Puedes añadir más:",
                         "Photos and videos are searched in Pictures, Videos, Downloads, Desktop and Documents (with subfolders). You can add more:")
                font.family: gal.fontB; font.pixelSize: gal.px(12.5); color: gal.cOnSurfVar
            }
            Repeater {
                model: gal.extraRoots
                delegate: Rectangle {
                    id: er
                    required property string modelData
                    required property int index
                    width: fdCol.width; height: gal.px(40); radius: gal.rc(gal.px(12))
                    color: gal.trackCol
                    Glyph { x: gal.px(10); anchors.verticalCenter: parent.verticalCenter; text: "folder"; size: gal.px(18); color: gal.cPrimary }
                    Text { x: gal.px(38); width: parent.width - gal.px(86); anchors.verticalCenter: parent.verticalCenter; text: er.modelData; elide: Text.ElideMiddle; RcUi.Marquee {} font.family: gal.fontB; font.pixelSize: gal.px(13); color: gal.cOnSurface }
                    IconBtn {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        glyph: "close"; danger: true; width: gal.px(32); height: width
                        onClicked: { var l = gal.extraRoots.slice(); l.splice(er.index, 1); gal.extraRoots = l; gal.savePrefs(); gal.rescan(); }
                    }
                }
            }
            Rectangle {
                width: parent.width; height: gal.px(42); radius: gal.rc(height / 2)
                color: gal.ga(gal.cOnSurfVar, 0.08)
                border.width: fdInput.activeFocus ? 2 : 0; border.color: gal.cPrimary
                TextInput {
                    id: fdInput
                    anchors.fill: parent
                    anchors.leftMargin: gal.px(16); anchors.rightMargin: gal.px(16)
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: gal.fontB; font.pixelSize: gal.px(13)
                    color: gal.cOnSurface
                    selectByMouse: true
                    clip: true
                    onAccepted: fdAdd.add()
                    Text { visible: fdInput.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "~/Pictures/Camera"; font: fdInput.font; color: gal.cMuted }
                }
            }
            Row {
                anchors.right: parent.right
                spacing: gal.px(8)
                PillBtn { label: gal.tx("Cerrar", "Close"); onClicked: gal.foldersOpen = false }
                PillBtn {
                    id: fdAdd
                    glyph: "add"; label: gal.tx("Añadir", "Add"); primary: true
                    enabled: fdInput.text.trim() !== ""
                    function add() {
                        var p = fdInput.text.trim();
                        if (!p) return;
                        if (gal.extraRoots.indexOf(p) < 0) gal.extraRoots = gal.extraRoots.concat([p]);
                        fdInput.text = "";
                        gal.savePrefs();
                        gal.rescan();
                    }
                    onClicked: add()
                }
            }
        }
    }
}
