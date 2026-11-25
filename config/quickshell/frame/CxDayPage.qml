import QtQuick
import ".."
import "../ui"
import "CxLogic.js" as Cx

// Selected day: prev/next header, holiday tiles, the day's events and the composer
WxPage {
    id: dp
    property bool vert: false
    property Item cal: null
    property var now: new Date()

    readonly property var evs: cal ? Cx.eventsOn(globalState.calendarEvents, cal.selY, cal.selM, cal.selD) : []
    readonly property var hols: cal ? Cx.holidaysOn(globalState.holidayMap, cal.selY, cal.selM, cal.selD) : []
    readonly property int delta: cal ? Cx.daysBetween(Cx.dayStart(now.getFullYear(), now.getMonth(), now.getDate()), Cx.dayStart(cal.selY, cal.selM, cal.selD)) : 0
    property var editing: null
    property alias composer: composer

    function stopEdit() { editing = null; composer.reset(); }
    Connections {
        target: dp.cal
        function onSelKeyChanged() { if (dp.editing) dp.stopEdit(); }
    }
    onShownChanged: if (!shown && editing) stopEdit()

    Item {
        id: head
        width: dp.width
        height: 40
        opacity: dp.st(0)
        CxIconBtn { id: prevBtn; anchors.verticalCenter: parent.verticalCenter; icon: "chevron_left"; onClicked: if (dp.cal) dp.cal.shiftDay(-1) }
        Column {
            x: prevBtn.width + 10
            width: nextBtn.x - x - 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Text {
                width: parent.width
                text: dp.cal ? new Date(dp.cal.selY, dp.cal.selM, dp.cal.selD).toLocaleDateString(Qt.locale(localeCode()), "dddd d MMMM") : ""
                font.family: globalState.fontPrimary; font.pixelSize: Math.round(16 * globalState.fontScale); font.weight: Font.Bold
                font.capitalization: Font.Capitalize
                color: m3.inkSurface
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: (dp.cal ? [dp.cal.relDay(dp.delta)].concat(dp.hols.length ? [tr("cx_hol_kind_" + dp.hols[0].k)] : [])
                                 .concat([dp.cal.countText(dp.evs.length)]).join(" · ") : "")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(11 * globalState.fontScale); font.weight: Font.Medium
                color: dp.delta === 0 ? m3.primary : dp.hols.length && dp.hols[0].k === "public" ? m3.tertiary : m3.inkSurfaceVariant
                elide: Text.ElideRight
            }
        }
        CxIconBtn { id: nextBtn; x: head.width - width; anchors.verticalCenter: parent.verticalCenter; icon: "chevron_right"; onClicked: if (dp.cal) dp.cal.shiftDay(1) }
    }

    Item {
        id: listBox
        y: head.height + 10
        width: dp.width
        height: composer.y - y - 10
        clip: true
        ListView {
            id: list
            anchors.fill: parent
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: dp.evs
            header: Column {
                width: list.width
                spacing: 4
                bottomPadding: dp.hols.length ? 8 : 0
                Repeater {
                    model: dp.hols
                    CxHolidayBanner {
                        required property var modelData
                        required property int index
                        width: list.width
                        h: modelData
                        compact: dp.hols.length > 1 || dp.evs.length > 1
                        reveal: dp.st(1 + index * 0.6)
                    }
                }
            }
            delegate: CxEventRow {
                required property var modelData
                ev: modelData
                width: list.width
                count: dp.evs.length
                reveal: dp.st(1 + index * 0.6)
                editing: !!dp.editing && dp.editing.key === modelData.key && dp.editing.index === modelData.index
                onEdit: {
                    if (editing) { dp.stopEdit(); return; }
                    dp.editing = { key: modelData.key, index: modelData.index };
                    composer.load(modelData);
                    list.positionViewAtIndex(index, ListView.Contain);
                    composer.focusField();
                }
                onToggleDone: toggleCalendarDone(modelData.key, modelData.index, dp.cal.selY)
                onRemove: { if (editing) dp.stopEdit(); removeCalendarEvent(modelData.key, modelData.index); }
            }
        }
        Column {
            anchors.centerIn: parent
            visible: dp.evs.length === 0 && dp.hols.length === 0
            opacity: dp.st(1)
            spacing: 8
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(64, listBox.height - 40); height: width
                MShape {
                    anchors.fill: parent
                    from: dp.cal ? Cx.dayShapes[new Date(dp.cal.selY, dp.cal.selM, dp.cal.selD).getDay()] : "Sunny"; to: from
                    fill: m3.cardTileHi
                    inset: 1
                    rotation: (1 - dp.prog) * -90
                }
                EIcon { anchors.centerIn: parent; name: "event_available"; size: Math.round(parent.width * 0.45); color: m3.primary }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tr("cx_no_events")
                font.family: globalState.fontSecondary; font.pixelSize: Math.round(12 * globalState.fontScale); font.weight: Font.Medium
                color: m3.inkSurfaceVariant
            }
        }
    }

    CxComposer {
        id: composer
        y: dp.height - height
        width: dp.width
        height: implicitHeight
        opacity: dp.st(2)
        editing: dp.editing
        onCancel: dp.stopEdit()
        onSubmit: (title, type, time, yearly) => {
            if (!dp.cal) return;
            if (dp.editing) {
                updateCalendarEvent(dp.editing.key, dp.editing.index, { title: title, type: type, time: time, yearly: yearly });
                dp.stopEdit();
            } else {
                addCalendarEvent(dp.cal.selKey, title, type, { time: time, yearly: yearly });
                composer.reset();
                list.positionViewAtEnd();
            }
        }
    }
}
