import QtQuick
import "../appkit"
import "../ui" as RcUi

Column {
    required property var fm
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: 30 + (fm.details.visible ? fm.details.width + 12 : 0)
    anchors.bottomMargin: 30
    spacing: 8
    z: 20
    Repeater {
        model: fm.jobsModel
        delegate: Rectangle {
            id: jc
            required property int jid
            required property string kind
            required property string label
            required property real done
            required property real total
            required property string cur
            property bool ready: false
            Timer { interval: 450; running: true; onTriggered: jc.ready = true }
            visible: ready
            width: fm.px(310)
            height: visible ? jcCol.height + 24 : 0
            radius: fm.rc(20)
            color: fm.bgPop
            border.width: 1
            border.color: fm.lineCol
            Glyph {
                id: jcIco
                x: 14
                y: 14
                text: jc.kind === "copy" ? "content_copy" : jc.kind === "move" ? "drive_file_move"
                    : jc.kind === "delete" ? "delete_forever" : jc.kind === "compress" ? "folder_zip" : "unarchive"
                size: fm.px(20)
                color: fm.cPrimary
            }
            Column {
                id: jcCol
                x: jcIco.x + jcIco.width + 10
                y: 12
                width: jc.width - x - 46
                spacing: 4
                Text {
                    width: parent.width
                    text: fm.jobVerb(jc.kind) + (jc.label ? "  ·  " + jc.label : "")
                    elide: Text.ElideMiddle; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(12.5)
                    font.weight: Font.DemiBold
                    color: fm.cOnSurface
                }
                Text {
                    width: parent.width
                    visible: jc.cur !== ""
                    text: jc.cur
                    elide: Text.ElideMiddle; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11)
                    color: fm.cMuted
                }
                Rectangle {
                    width: parent.width
                    height: 5
                    radius: fm.rc(3)
                    color: fm.trackCol
                    clip: true
                    Rectangle {
                        id: jcBar
                        readonly property bool det: jc.total > 0
                        height: parent.height
                        radius: fm.rc(3)
                        color: fm.cPrimary
                        width: det ? parent.width * Math.min(1, jc.done / jc.total) : parent.width * 0.3
                        Behavior on width { enabled: jcBar.det; NumberAnimation { duration: 200 } }
                        SequentialAnimation on x {
                            running: !jcBar.det && jc.visible
                            loops: Animation.Infinite
                            NumberAnimation { from: -jcBar.width; to: jcBar.parent.width; duration: 1100; easing.type: Easing.InOutQuad }
                        }
                    }
                }
                Text {
                    text: jc.total > 0 ? (jc.kind === "delete" ? Math.round(jc.done) + " / " + Math.round(jc.total)
                                         : fm.fmtSize(jc.done) + " / " + fm.fmtSize(jc.total)) + "  ·  " + Math.round(100 * jc.done / jc.total) + "%"
                                       : fm.tx("Preparando…", "Preparing…")
                    font.family: fm.fontB
                    font.pixelSize: fm.px(10.5)
                    color: fm.cOnSurfVar
                }
            }
            AppIconBtn {
                anchors.right: parent.right
                anchors.rightMargin: 8
                y: 8
                glyph: "close"
                danger: true
                tip: fm.tx("Cancelar", "Cancel")
                onClicked: fm.cancel(jc.jid)
            }
        }
    }
}
