import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."
import "../ui"

// Kitty font role: catalog font or kitty default, and size (~/.config/kitty/font.conf, live reload)
ColumnLayout {
    id: tfp
    Layout.fillWidth: true
    spacing: 10
    property string family: ""
    property var mono: []
    property real size: 11
    property bool loaded: false
    readonly property real minSize: 8
    readonly property real maxSize: 20
    readonly property string py: "exec python3 -I \"" + scriptsDir + "/termfont.py\" \"$@\""

    function snap(v) { return Math.round(minSize + v * (maxSize - minSize)); }
    function refresh() { if (!listProc.running) listProc.running = true; }
    function apply(fam, sz) {
        family = fam; size = sz;
        setProc.command = ["bash", "-c", py, "qs-termfont", "set", fam, String(sz)];
        setProc.running = true;
    }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()
    Connections {
        target: fontStore
        function onBusyPkgChanged() { if (fontStore.busyPkg === "") tfp.refresh(); }
    }

    Process {
        id: listProc
        command: ["bash", "-c", tfp.py, "qs-termfont", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(this.text);
                    tfp.mono = d.mono || []; tfp.family = d.family; tfp.size = d.size; tfp.loaded = true;
                } catch (e) {}
            }
        }
    }
    Process {
        id: setProc
        stdout: StdioCollector {
            onStreamFinished: { try { if (!JSON.parse(this.text).ok) tfp.refresh(); } catch (e) { tfp.refresh(); } }
        }
    }

    ESettingRow {
        icon: "\ueb8e"
        label: tr("font_terminal")
        desc: tr("font_terminal_desc")
    }
    SegmentedPill {
        id: tfpPill
        readonly property var opts: [{ value: "", label: tr("font_terminal_default"), font: globalState.fontSecondary }].concat(
            globalState.fontCatalog.map(function (f) {
                var r = globalState.fontResolved[f.key];
                return { value: r.family, label: f.label, font: r.family, enabled: r.available && tfp.mono.indexOf(r.family) >= 0 };
            }))
        Layout.fillWidth: true
        segHeight: 28
        columns: Math.ceil(opts.length / Math.ceil(opts.length / 4))
        fontSize: 13
        options: opts
        current: tfp.family
        onPicked: (v) => { tfp.apply(v, tfp.size); globalState.playUiClick(); }
        trackColor: fontSettingsBlock.cTrackBg
        selectedColor: fontSettingsBlock.cSel
        textColor: fontSettingsBlock.cIdleTxt
        selectedTextColor: fontSettingsBlock.cOnSel
    }
    ESettingRow {
        label: tr("font_terminal_size"); desc: tfp.size + " pt"
        ESlider {
            Layout.preferredWidth: 260
            height: 36; trackH: 16; handleHOverride: 32
            steps: tfp.maxSize - tfp.minSize
            value: (tfp.size - tfp.minSize) / (tfp.maxSize - tfp.minSize)
            bubbleText: tfp.snap(value) + ""
            onMoved: (v) => tfp.size = tfp.snap(v)
            onReleased: (v) => tfp.apply(tfp.family, tfp.snap(v))
        }
    }
}
