import QtQuick
import QtQuick.Layouts
import ".."
import "../ui"

// Bar Settings header: title with the bar's name, "Add Modules…" (opens the module explorer) and close
RowLayout {
    id: hdr
    property string edge: ""
    Layout.fillWidth: true
    spacing: 8

    Rectangle {
        Layout.preferredWidth: 36; Layout.preferredHeight: 36
        radius: 18
        color: desktopEditorMainMenu.cOn
        Text {
            anchors.centerIn: parent
            text: ({ top: "", bottom: "", left: "", right: "" })[hdr.edge] || ""
            font.family: "Material Symbols Rounded"; font.pixelSize: 20
            color: desktopEditorMainMenu.cOnTxt
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        Text {
            text: tr("bar_settings_title")
            font.family: globalState.fontPrimary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Bold
            color: desktopEditorMainMenu.cText
        }
        Text {
            text: barTitle(hdr.edge)
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: desktopEditorMainMenu.cOn
        }
    }
    Rectangle {
        id: addModulesBtn
        Layout.preferredHeight: 34
        Layout.preferredWidth: addModRow.implicitWidth + 24
        radius: 17
        color: globalState.editExplorer === "modules" ? ga(desktopEditorMainMenu.cOn, 0.24)
             : (addModMa.containsMouse ? ga(desktopEditorMainMenu.cOn, 0.18) : desktopEditorMainMenu.cOff)
        Row {
            id: addModRow
            anchors.centerIn: parent
            spacing: 4
            Text { text: "\ue145"; font.family: "Material Symbols Rounded"; font.pixelSize: 17; color: desktopEditorMainMenu.cOn; anchors.verticalCenter: parent.verticalCenter }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tr("bar_add_modules")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: desktopEditorMainMenu.cText
            }
        }
        MouseArea {
            id: addModMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: globalState.editExplorer = globalState.editExplorer === "modules" ? "" : "modules"
        }
    }
    PressIconButton {
        size: 34; cornerRadius: m3.cCtl(17)
        icon: ""; iconSize: 19
        iconColor: desktopEditorMainMenu.cSub
        hoverColor: ga(desktopEditorMainMenu.cOn, 0.18); idleColor: "transparent"
        onClicked: { globalState.barPickPosition = false; globalState.barEditEdge = ""; }
    }
}
