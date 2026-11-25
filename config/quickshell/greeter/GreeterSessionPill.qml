import QtQuick
import "ui"

// Session picker pill; sessions without Hyprland get a tertiary hint (the shell theme only lives there)
Item {
    id: gsp
    property var session: null
    property bool open: false
    property int count: 0
    signal clicked()
    implicitHeight: 40 + (hint.visible ? hint.height + 6 : 0)
    Behavior on implicitHeight { M3SpringAnim { token: "spatialFast" } }

    readonly property bool foreign: session !== null && !session.iridium

    Rectangle {
        id: pill
        width: parent.width
        height: 40
        radius: m3.cLock(height / 2)
        color: {
            var c = gsp.open ? pal.primary : (pillHov.hovered ? pal.surfaceVar : containerDark(pal.secondaryCont));
            return (globalState.glassMode && !gsp.open) ? ga(c, 0.6) : c;
        }
        Behavior on color { M3ColorAnim {} }
        opacity: gsp.count > 1 ? 1 : 0.55

        Row {
            anchors.centerIn: parent
            spacing: 8
            EIcon {
                name: gsp.foreign ? "desktop_windows" : "dashboard"
                size: 18; filled: gsp.open
                color: gsp.open ? pal.colorOnPrimary : pal.colorOnSurfVar
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: gsp.session ? gsp.session.name : tr("gr_session")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: gsp.open ? pal.colorOnPrimary : pal.colorOnSurface
                anchors.verticalCenter: parent.verticalCenter
            }
            EIcon {
                name: "expand_more"; size: 18
                rotation: gsp.open ? 180 : 0
                Behavior on rotation { M3SpringAnim { token: "spatialFast" } }
                color: gsp.open ? pal.colorOnPrimary : pal.colorOnSurfVar
                anchors.verticalCenter: parent.verticalCenter
                visible: gsp.count > 1
            }
        }
        HoverHandler { id: pillHov; cursorShape: gsp.count > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor }
        TapHandler { enabled: gsp.count > 1; onTapped: gsp.clicked() }
    }

    Row {
        id: hint
        anchors.top: pill.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        visible: opacity > 0.01
        opacity: gsp.foreign ? 1 : 0
        Behavior on opacity { M3NumberAnim {} }
        EIcon { name: "info"; size: 14; color: pal.tertiary; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text: tr("gr_no_shell")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(10 * globalState.fontScale)
            color: pal.tertiary
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
