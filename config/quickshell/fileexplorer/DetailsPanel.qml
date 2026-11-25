import QtQuick
import QtQuick.Controls
import "../appkit"
import "../ui" as RcUi

Rectangle {
    id: details
    required property var fm
    visible: fm.showDetails
    anchors.right: parent.right
    anchors.rightMargin: fm.px(12)
    width: fm.px(324)
    height: parent.height - fm.px(12) - (fm.picking ? fm.px(60) : 0)
    radius: fm.rc(fm.px(28))
    color: fm.bgPane

    property var pane: fm.activePane
    readonly property bool multi: !!pane && pane.selCount > 1
    readonly property var entry: pane ? pane.detailEntry : null
    readonly property string target: !pane ? "" : (multi ? "" : (entry ? entry.p : (pane.isTrash ? "" : pane.path)))
    property var props: null
    property var meta: []
    property real duSize: -1
    property int duFiles: 0
    property int duDirs: 0
    property bool duBusy: false
    property int duId: -1
    property int editMode: 0
    property bool recursive: false
    property bool applying: false
    property int tok: 0
    readonly property var heroEntry: entry ? entry : (props ? { n: props.name, p: props.path, d: props.dir, c: props.cat, l: props.link, b: false, s: props.size, m: props.mtime, e: "", h: false } : null)
    readonly property int curMode: props ? (props.mode & 511) : 0

    onTargetChanged: loadTimer.restart()
    onMultiChanged: loadTimer.restart()
    onVisibleChanged: if (visible) loadTimer.restart()
    Connections {
        target: details.pane
        ignoreUnknownSignals: true
        function onSelVerChanged() { if (details.multi) loadTimer.restart(); }
    }
    Connections {
        target: fm
        function onDirChanged(p) {
            if (details.visible && details.target !== "" && !details.duBusy && (p === details.target || p === fm.dirName(details.target)))
                loadTimer.restart();
        }
    }
    Timer { id: loadTimer; interval: 170; onTriggered: details.load() }

    DetailsOps { id: detOps; fm: details.fm; details: details }
    function load() { return detOps.load(); }
    function startDu(ps, t) { return detOps.startDu(ps, t); }
    function applyPerm() { return detOps.applyPerm(); }
    function bit(b) { return (editMode & b) !== 0; }
    function flip(b) { editMode = editMode ^ b; }
    function symbolic(m) {
        var s = "", c = "rwxrwxrwx";
        for (var i = 0; i < 9; i++) s += (m & (256 >> i)) ? c.charAt(i) : "-";
        return s;
    }
    readonly property var genRows: buildRows()
    function buildRows() { return detOps.buildRows(); }

    Flickable {
        RcUi.RoundClip { target: detFlick }
        id: detFlick
        anchors.fill: parent
        anchors.margins: 12
        anchors.leftMargin: 12
        interactive: false
        clip: true
        contentHeight: detCol.height
        ScrollBar.vertical: AppScrollBar {}
        Column {
            id: detCol
            width: detFlick.width
            spacing: 10

            Item {
                width: parent.width
                height: fm.px(32)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: fm.tx("Propiedades", "Properties")
                    font.family: fm.fontA
                    font.pixelSize: fm.px(14)
                    font.weight: Font.DemiBold
                    color: fm.cOnSurface
                }
                AppIconBtn {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "close"
                    onClicked: fm.showDetails = false
                }
            }

            Text {
                visible: !details.multi && !details.props
                width: parent.width
                topPadding: 30
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: details.pane && details.pane.isTrash ? fm.tx("Selecciona un elemento de la papelera", "Select an item in the trash")
                                                           : fm.tx("Sin selección", "Nothing selected")
                font.family: fm.fontB
                font.pixelSize: fm.px(12)
                color: fm.cMuted
            }

            DetailsHero { id: detHero; fm: details.fm; details: details }

            Column {
                visible: details.multi || !!details.props
                width: parent.width
                spacing: 2
                Text {
                    width: parent.width
                    text: details.multi ? details.pane.selCount + fm.tx(" elementos seleccionados", " items selected") : (details.props ? details.props.name : "")
                    wrapMode: Text.WrapAnywhere
                    font.family: fm.fontA
                    font.pixelSize: fm.px(15)
                    font.weight: Font.DemiBold
                    color: fm.cOnSurface
                }
                Text {
                    visible: !details.multi && !!details.heroEntry
                    width: parent.width
                    text: details.heroEntry ? fm.typeLabel(details.heroEntry) : ""
                    elide: Text.ElideRight; RcUi.Marquee {}
                    font.family: fm.fontB
                    font.pixelSize: fm.px(11.5)
                    color: fm.cOnSurfVar
                }
            }

            DCard {
                visible: details.multi || !!details.props
                title: fm.tx("General", "General")
                glyph: "info"
                Repeater {
                    model: details.genRows
                    delegate: KV {
                        required property var modelData
                        k: modelData.k
                        v: modelData.v
                        monoVal: !!modelData.mono
                    }
                }
            }

            PermCard { id: permCard; fm: details.fm; details: details }

            DCard {
                visible: details.meta.length > 0 && !details.multi
                title: fm.tx("Metadatos", "Metadata")
                glyph: "tune"
                Repeater {
                    model: details.meta
                    delegate: KV {
                        required property var modelData
                        k: fm.metaLabel(String(modelData[0]))
                        v: String(modelData[1])
                    }
                }
            }

            StorageCard { id: storeCard; fm: details.fm; details: details }
            Item { width: 1; height: 8 }
        }
    }
    WheelCatcher { flick: detFlick }
}
