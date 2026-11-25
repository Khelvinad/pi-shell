import QtQuick
import QtQuick.Controls
import ".."
import "../ui"
import "CxLogic.js" as Cx

// New / edit event composer: title, type, time, yearly, save; typing holds the bulge open
Item {
    id: comp
    property var editing: null          // { key, index } while an event is being edited
    signal submit(string title, string type, string time, bool yearly)
    signal cancel()
    implicitHeight: 44 + 8 + 36

    property int typeIdx: 0
    property alias time: timeChip.value
    property alias text: field.text
    property bool yearly: false
    readonly property string type: Cx.types[typeIdx]
    readonly property var typeModel: Cx.types.map(function (t) { return { icon: Cx.typeIcon[t], label: tr("cal_type_" + t) }; })

    function load(ev) {
        field.text = ev.title;
        comp.typeIdx = Math.max(0, Cx.types.indexOf(ev.type));
        comp.time = ev.time || "";
        comp.yearly = !!ev.yearly;
    }
    function reset() { field.text = ""; comp.time = ""; comp.yearly = false; comp.typeIdx = 0; }
    function send() {
        if (field.text.trim() === "") { shake.snap(10); shake.target = 0; return; }
        comp.submit(field.text.trim(), comp.type, comp.time, comp.yearly);
        sendPop.snap(0.75); sendPop.target = 1;
    }
    function focusField() { field.forceActiveFocus(); focusTimer.restart(); }
    onTypeIdxChanged: { var t = Cx.types[comp.typeIdx]; if (!comp.editing) comp.yearly = t === "birthday" || t === "holiday"; }

    Spring { id: shake; token: "spatialFast"; target: 0 }
    Timer { id: focusTimer; interval: 120; onTriggered: field.forceActiveFocus() }
    Connections {
        target: globalState
        function onCalEventInputFocusedChanged() { if (!globalState.calEventInputFocused && field.activeFocus) field.focus = false; }
    }

    Rectangle {
        id: fieldBox
        width: (comp.editing ? cancelBtn.x : sendBtn.x) - 8
        height: 44
        radius: 22
        color: m3.cardTile
        border.width: field.activeFocus ? 2 : 0
        border.color: m3.primary
        transform: Translate { x: shake.value * Math.sin(shake.value * 1.6) }
        EIcon {
            id: lead
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            name: comp.editing ? "edit" : "add_circle"
            size: 20
            color: field.activeFocus ? m3.primary : m3.inkSurfaceVariant
        }
        TextField {
            id: field
            x: lead.x + lead.width + 6
            width: parent.width - x - 12
            anchors.verticalCenter: parent.verticalCenter
            background: null
            padding: 0
            placeholderText: comp.editing ? tr("cx_editing") : tr("cx_title_ph")
            placeholderTextColor: m3.alpha(m3.inkSurfaceVariant, 0.8)
            font.family: globalState.fontSecondary; font.pixelSize: Math.round(13 * globalState.fontScale)
            color: m3.inkSurface
            selectionColor: m3.primary
            selectedTextColor: m3.inkPrimary
            selectByMouse: true
            onActiveFocusChanged: {
                globalState.calEventInputFocused = activeFocus;
                if (activeFocus) focusTimer.restart();
            }
            Keys.onReturnPressed: comp.send()
            Keys.onEnterPressed: comp.send()
            Keys.onEscapePressed: { if (comp.editing) comp.cancel(); field.focus = false; }
        }
    }
    CxIconBtn {
        id: cancelBtn
        Spring { id: cancelW; token: "spatialFast"; target: comp.editing ? 1 : 0 }
        x: sendBtn.x - (44 + 6) * cancelW.value
        visible: cancelW.value > 0.02
        opacity: cancelW.value
        size: 44
        icon: "close"
        onClicked: comp.cancel()
    }
    CxIconBtn {
        id: sendBtn
        x: comp.width - width
        size: 44
        primary: true
        icon: comp.editing ? "check" : "arrow_upward"
        Spring { id: sendPop; token: "spatialFast"; target: 1 }
        scale: sendPop.value
        onClicked: comp.send()
    }

    Item {
        y: 52
        width: comp.width
        height: 36
        WxTabs {
            id: typeTabs
            width: Math.max(150, parent.width - timeChip.width - yearBtn.width - 16)
            height: 36
            iconW: 38
            model: comp.typeModel
            current: comp.typeIdx
            onPick: (i) => comp.typeIdx = i
        }
        CxTimeChip {
            id: timeChip
            x: typeTabs.width + 8
        }
        Rectangle {
            id: yearBtn
            x: parent.width - width
            width: 36; height: 36
            radius: comp.yearly ? m3.cCtl(12) : 18
            Behavior on radius { M3NumberAnim { duration: m3.durFast } }
            color: comp.yearly ? m3.tertiaryContainer : "transparent"
            border.width: comp.yearly ? 0 : 1
            border.color: m3.outlineVariant
            Behavior on color { M3ColorAnim { ms: m3.durFast } }
            StateLayer { anchors.fill: parent; radius: parent.radius; color: m3.inkSurface; hovered: yearMa.containsMouse; pressed: yearMa.pressed }
            EIcon { anchors.centerIn: parent; name: "event_repeat"; size: 18; color: comp.yearly ? m3.inkTertiaryContainer : m3.inkSurfaceVariant }
            MouseArea { id: yearMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: comp.yearly = !comp.yearly }
        }
    }
}
