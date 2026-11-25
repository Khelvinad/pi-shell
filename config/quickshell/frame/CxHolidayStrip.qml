import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Chips for the shown month's holidays under the grid; click selects that day
Item {
    id: strip
    property Item cal: null
    property int vy: 2000
    property int vm: 0
    readonly property var items: Cx.monthHolidayList(globalState.holidayMap, vy, vm)
    readonly property bool loading: globalState.holidayStatus === "loading"
    clip: true

    function fillOf(k, sel) {
        if (sel) return m3.primary;
        return k === "public" ? m3.tertiaryContainer : m3.cardTile;
    }
    function inkOf(k, sel) {
        if (sel) return m3.inkPrimary;
        return k === "public" ? m3.inkTertiaryContainer : k === "regional" ? m3.secondary : m3.inkSurface;
    }

    Flickable {
        id: fl
        anchors.fill: parent
        contentWidth: row.implicitWidth
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentWidth > width
        Row {
            id: row
            height: fl.height
            spacing: 6
            Repeater {
                model: strip.items
                Rectangle {
                    id: chip
                    required property var modelData
                    required property int index
                    readonly property bool sel: !!strip.cal && strip.cal.selY === modelData.y && strip.cal.selM === modelData.m && strip.cal.selD === modelData.d
                    readonly property bool past: Cx.dayStart(modelData.y, modelData.m, modelData.d) < Cx.dayStart(new Date().getFullYear(), new Date().getMonth(), new Date().getDate())
                    height: row.height
                    width: Math.min(220, chipRow.implicitWidth + 14)
                    radius: height / 2
                    color: strip.fillOf(modelData.k, sel)
                    border.width: modelData.k === "regional" && !sel ? 1 : 0
                    border.color: m3.secondary
                    opacity: past && !sel ? 0.6 : 1
                    Behavior on color { M3ColorAnim { ms: m3.durFast } }
                    StateLayer { anchors.fill: parent; radius: parent.radius; color: strip.inkOf(chip.modelData.k, chip.sel); hovered: chipMa.containsMouse; pressed: chipMa.pressed }
                    Row {
                        id: chipRow
                        x: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: chip.height - 8; height: width
                            radius: width / 2
                            color: chip.sel ? m3.inkPrimary : chip.modelData.k === "public" ? m3.tertiary : m3.cardTileHi
                            Text {
                                anchors.centerIn: parent
                                text: chip.modelData.d
                                font.family: globalState.fontPrimary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Bold
                                font.features: { "tnum": 1 }
                                color: chip.sel ? m3.primary : chip.modelData.k === "public" ? m3.inkTertiary : m3.inkSurface
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 220 - chip.height - 18)
                            text: chip.modelData.n
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                            color: strip.inkOf(chip.modelData.k, chip.sel)
                        }
                    }
                    MouseArea {
                        id: chipMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (strip.cal) strip.cal.select(chip.modelData.y, chip.modelData.m, chip.modelData.d)
                        onWheel: (w) => {
                            if (fl.interactive) fl.contentX = Math.max(0, Math.min(fl.contentWidth - fl.width, fl.contentX - (w.angleDelta.y || w.angleDelta.x) * 0.6));
                            else w.accepted = false;
                        }
                    }
                }
            }
        }
    }

    // nothing this month / still loading
    Row {
        visible: strip.items.length === 0
        anchors.verticalCenter: parent.verticalCenter
        x: 4
        spacing: 8
        EIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: strip.loading ? "progress_activity" : globalState.holidayStatus === "error" ? "cloud_off" : "flag"
            size: 16
            color: m3.inkSurfaceVariant
            RotationAnimation on rotation { running: strip.loading; loops: Animation.Infinite; from: 0; to: 360; duration: 1000 }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, strip.width - 30)
            elide: Text.ElideRight
            text: strip.loading ? tr("cx_hol_loading")
                : globalState.holidayStatus === "error" || globalState.holidayStatus === "nocountry" ? tr("cx_hol_state_" + globalState.holidayStatus)
                : tr("cx_hol_none_month") + (globalState.holidayCountry !== "" ? " · " + globalState.holidayCountry : "")
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
            color: m3.inkSurfaceVariant
        }
    }
}
