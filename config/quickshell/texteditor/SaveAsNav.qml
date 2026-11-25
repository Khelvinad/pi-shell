pragma ComponentBehavior: Bound
import QtQuick
import "../appkit"
import "../ui" as RcUi

Item {
    required property var ed
    visible: ed.dlgKind === "saveas"
    width: parent.width
    height: ed.px(34)
    AppIconBtn {
        id: saUp
        anchors.verticalCenter: parent.verticalCenter
        glyph: "arrow_upward"
        tip: ed.tx("Carpeta superior", "Parent folder")
        enabled: ed.saDir !== "/"
        onClicked: ed.saGo(ed.dirName(ed.saDir))
    }
    AppIconBtn {
        id: saHome
        anchors.left: saUp.right
        anchors.verticalCenter: parent.verticalCenter
        glyph: "home"
        tip: ed.tx("Carpeta personal", "Home")
        onClicked: ed.saGo(ed.home)
    }
    Rectangle {
        anchors.left: saHome.right
        anchors.leftMargin: 6
        anchors.right: saHid.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        height: ed.px(30)
        radius: ed.rc(height / 2)
        color: ed.bgField
        Text {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            verticalAlignment: Text.AlignVCenter
            text: ed.prettyPath(ed.saDir)
            elide: Text.ElideLeft; RcUi.Marquee {}
            font.family: ed.fontB
            font.pixelSize: ed.px(12)
            color: ed.cOnSurfVar
        }
    }
    AppIconBtn {
        id: saHid
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        glyph: ed.saHidden ? "visibility" : "visibility_off"
        active: ed.saHidden
        tip: ed.tx("Mostrar ocultos", "Show hidden")
        onClicked: ed.saHidden = !ed.saHidden
    }
}
