import QtQuick
import QtQuick.Window

Item {
    id: ei
    readonly property var fm: Window.window
    property var owner: null
    property var entry: null
    property int index: -1
    readonly property bool hovered: eiHov.hovered
    readonly property bool dropHover: eiDrop.containsDrag
    anchors.fill: parent

    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
    Drag.proposedAction: Qt.MoveAction
    Drag.onDragFinished: (action) => eiMa.endDrag()

    HoverHandler { id: eiHov }
    MouseArea {
        id: eiMa
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        property bool deferSelect: false
        property bool dragStarted: false
        property point pressPos: Qt.point(0, 0)
        function endDrag() {
            if (!dragStarted) return;
            dragStarted = false;
            ei.Drag.active = false;
            if (ei.owner) ei.owner.dragging = false;
        }
        onPressed: (m) => {
            var pn = ei.owner;
            pn.activate();
            pressPos = Qt.point(m.x, m.y);
            dragStarted = false;
            var ctrl = (m.modifiers & Qt.ControlModifier) !== 0;
            var shift = (m.modifiers & Qt.ShiftModifier) !== 0;
            if (m.button === Qt.MiddleButton) {
                if (ei.entry.d && !pn.isTrash) fm.openTab(ei.entry.p, false);
                return;
            }
            if (m.button === Qt.RightButton) {
                if (!pn.isSel(ei.entry.p)) {
                    if (pn.miller) { pn.clearSel(); pn.cur = ei.index; } else pn.selectOnly(ei.index);
                }
                var g = eiMa.mapToItem(null, m.x, m.y);
                fm.entryMenu(pn, g.x, g.y);
                return;
            }
            deferSelect = false;
            if (ctrl) pn.toggleSel(ei.index);
            else if (shift) { if (pn.anchor < 0) pn.anchor = pn.cur; pn.rangeSel(ei.index, false); }
            else if (pn.isSel(ei.entry.p) && pn.selCount > 1) deferSelect = true;
            else if (pn.miller) { if (pn.selCount) pn.clearSel(); pn.cur = ei.index; pn.anchor = ei.index; }
            else pn.selectOnly(ei.index);
        }
        onPositionChanged: (m) => {
            if (!pressed || dragStarted || !(m.buttons & Qt.LeftButton) || !ei.owner || ei.owner.isTrash) return;
            if (Math.abs(m.x - pressPos.x) + Math.abs(m.y - pressPos.y) < 10) return;
            dragStarted = true;
            deferSelect = false;
            var ps = ei.owner.isSel(ei.entry.p) ? ei.owner.targetPaths() : [ei.entry.p];
            ei.Drag.mimeData = fm.mimeFor(ps);
            ei.owner.dragging = true;
            ei.Drag.active = true;
        }
        onReleased: (m) => {
            if (dragStarted) { endDrag(); return; }
            if (deferSelect) {
                if (ei.owner.miller) { ei.owner.clearSel(); ei.owner.cur = ei.index; } else ei.owner.selectOnly(ei.index);
            }
            deferSelect = false;
        }
        onCanceled: endDrag()
        onDoubleClicked: (m) => { if (m.button === Qt.LeftButton) ei.owner.openEntry(ei.entry); }
    }
    DropArea {
        id: eiDrop
        anchors.fill: parent
        enabled: !!ei.entry && !!ei.owner && ei.entry.d && !ei.owner.isTrash
        onEntered: (d) => { if (!d.hasUrls || (ei.owner.isSel(ei.entry.p) && ei.owner.dragging)) d.accepted = false; }
        onDropped: (d) => fm.handleDrop(d, ei.entry.p, eiDrop)
    }
}
