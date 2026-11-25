import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"

Item {
    id: powerMenuPopup
    property Item trigger: null
    readonly property Item anchorItem: trigger || barModuleAnchor("session")
    property alias powerPopupHover: powerPopupHover
    property bool isOpen: globalState.powerMenuOpen
    readonly property real bulgeW: (pwrPopupRow.implicitWidth + 16) * unifiedFrame.bulgeScale
    readonly property real natDepth: pwrPopupRow.implicitHeight + 16
    x: barEdges.bulgeRect.x
    width: barEdges.bulgeRect.width
    height: barEdges.bulgeRect.height
    opacity: isOpen ? 1 : 0
    Behavior on opacity { BulgeFade { opening: powerMenuPopup.isOpen } }
    visible: opacity > 0.01
    enabled: isOpen
    y: barEdges.bulgeRect.y
    z: 1000
    clip: true

    HoverHandler { id: powerPopupHover }

    onIsOpenChanged: unifiedFrame.setBulgeUnder(powerMenuPopup, powerMenuPopup.anchorItem, isOpen ? natDepth * unifiedFrame.bulgeScale : 0)
    function reposition() { if (isOpen) unifiedFrame.setBulgeUnder(powerMenuPopup, anchorItem, natDepth * unifiedFrame.bulgeScale); }
    onAnchorItemChanged: reposition()
    onNatDepthChanged: reposition()
    onBulgeWChanged: reposition()

    // Lock hero on the left spanning every row, the other four in a 2x2 grid (one column on vertical bars)
    RowLayout {
        id: pwrPopupRow
        anchors.centerIn: parent
        scale: unifiedFrame.bulgeScale
        spacing: 4
        // Horizontal bars: taller rows and slimmer side buttons, the saved width goes to the hero
        readonly property bool horiz: !powerMenuPopup.anchorItem.vert
        readonly property real sidePad: 4
        readonly property real rowH: 44

        // Hero: the accent shape chosen in Settings → Shapes instead of a rounded rectangle
        Item {
            id: pwrHero
            Layout.fillHeight: true
            // hero gets only what the slimmer side buttons give up, so the bulge width stays the same
            Layout.preferredWidth: Math.max(Math.max(heroLabel.implicitWidth, 28) + 24, 64) + (pwrPopupRow.horiz ? 2 * 2 * (12 - pwrPopupRow.sidePad) : 0)
            implicitHeight: 64
            opacity: globalState.glassMode ? 0.92 : 1.0
            readonly property real side: Math.min(width, height)
            readonly property color ink: m3.inkPrimary
            // Press squishes, hover gives the shape a small expressive turn
            Spring { id: heroScale; token: "spatialFast"; eps: 0.002; target: heroMa.pressed ? 0.9 : 1 }
            Spring { id: heroRot; token: "spatialDefault"; eps: 0.05; target: heroMa.containsMouse ? 18 : 0 }
            Spring { id: heroSl; token: "effectsFast"; target: heroMa.pressed ? 0.12 : (heroMa.containsMouse ? 0.08 : 0) }

            Item {
                anchors.centerIn: parent
                width: pwrHero.side; height: pwrHero.side
                scale: heroScale.value
                MShape {
                    anchors.fill: parent
                    inset: 1
                    from: m3.accentShape; to: m3.accentShape; t: 1
                    fill: m3.primary
                    rotation: heroRot.value
                }
                MShape {
                    anchors.fill: parent
                    inset: 1
                    from: m3.accentShape; to: m3.accentShape; t: 1
                    fill: pwrHero.ink
                    rotation: heroRot.value
                    opacity: Math.max(0, heroSl.value)
                    visible: opacity > 0.001
                }
            }
            Column {
                id: pwrHeroCol
                anchors.centerIn: parent
                spacing: 4
                scale: heroScale.value
                EIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "\ue897"
                    size: pwrPopupRow.horiz ? 28 : 24
                    color: pwrHero.ink
                }
                Text {
                    id: heroLabel
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: tr("lock")
                    width: Math.min(implicitWidth, Math.max(0, pwrHero.side * 0.72))
                    elide: Text.ElideRight
                    font.family: globalState.fontSecondary
                    font.pixelSize: Math.round(12 * m3.fs)
                    font.weight: Font.Medium
                    color: pwrHero.ink
                    Marquee {}
                }
            }
            MouseArea {
                id: heroMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: globalState.requestPowerAction("lock")
            }
        }

        GridLayout {
            columns: powerMenuPopup.anchorItem.vert ? 1 : 2
            uniformCellWidths: true
            rowSpacing: 4
            columnSpacing: 4
            Repeater {
                model: [
                { icon: "\uef44", label: tr("sleep"),    key: "sleep" },
                { icon: "\ue9ba", label: tr("logout"),   key: "logout" },
                { icon: "\ue8b3", label: tr("restart"),  key: "restart" },
                { icon: "\ue8ac", label: tr("shutdown"), key: "shutdown" },
                ]
                EButton {
                    required property var modelData
                    size: "xs"
                    icon: modelData.icon
                    text: modelData.label
                    fontFamily: globalState.fontSecondary
                    heightOverride: pwrPopupRow.horiz ? pwrPopupRow.rowH : -1
                    padX: pwrPopupRow.horiz ? pwrPopupRow.sidePad : -1
                    variant: (modelData.key === "sleep" || modelData.key === "logout") ? "tonal" : "error"
                    Layout.fillWidth: true
                    Layout.preferredWidth: implicitWidth
                    Layout.minimumWidth: implicitWidth
                    opacity: globalState.glassMode ? 0.92 : 1.0
                    onClicked: globalState.requestPowerAction(modelData.key)
                }
            }
        }
    }
}
