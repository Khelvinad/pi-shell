import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Wayland
import ".."
import "../ui"
import "../panels"

PanelWindow {
    id: toastWindow
    WlrLayershell.namespace: "quickshell:toasts"
    color: "transparent"
    visible: toastModel.count > 0 || toastHideGrace.running
    Timer { id: toastHideGrace; interval: 600; repeat: false }
    Connections {
        target: toastModel
        function onCountChanged() { if (toastModel.count === 0) toastHideGrace.restart(); }
    }
    anchors.top:    true
    anchors.right:  true
    anchors.bottom: true
    implicitWidth: 320
    exclusiveZone: 0
    mask: Region { item: toastListView }

    property int _toastSeq: 0

    function pushToast(appName, summary, body, critical) {
        pushToastEx({ app: appName, summary: summary, body: body, critical: critical });
    }
    function pushToastEx(opts) {
        if (opts.tag) removeToastByTag(opts.tag);
        _toastSeq++;
        toastModel.append({
            toastUid: _toastSeq,
            toastAppName: opts.app || "",
            toastSummary: opts.summary || "",
            toastBody: opts.body || "",
            toastCritical: !!opts.critical,
            toastPersistent: !!opts.persistent,
            toastTag: opts.tag || "",
            toastIcon: opts.icon || "",
            toastTimeout: opts.timeout || 3000
        });
    }
    function removeToastByTag(tag) {
        for (var i = toastModel.count - 1; i >= 0; i--) {
            if (toastModel.get(i).toastTag === tag) toastModel.remove(i);
        }
    }
    function removeToastByUid(uid) {
        for (var i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).toastUid === uid) {
                toastModel.remove(i);
                return;
            }
        }
    }

    ListModel { id: toastModel }

    ToastList { id: toastListView;  }

    // column on the right edge
    RevealLayer { screenX: paletteReveal.screenW / paletteReveal.dpr - toastWindow.width }
}
